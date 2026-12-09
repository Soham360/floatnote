const hostName = "com.floatnote.bridge";
let opening = false;

chrome.action.onClicked.addListener(async () => {
  if (opening) return;
  opening = true;

  try {
    const { migrated } = await chrome.storage.local.get("migrated");
    let previousNote = null;
    if (!migrated) {
      try {
        previousNote = await getPreviousNote();
      } catch (error) {
        console.warn("Could not read the old Floatnote scratchpad", error);
      }
    }
    const reply = await chrome.runtime.sendNativeMessage(hostName, {
      command: "show",
      previousNote: previousNote?.text ?? null,
    });
    if (!reply?.ok) throw new Error(reply?.error || "The Mac helper did not respond.");
    if (previousNote && !migrated) await chrome.storage.local.set({ migrated: true });
  } catch (error) {
    console.warn("Could not open the Floatnote Mac panel", error);
    await showSetup();
  } finally {
    opening = false;
  }
});

async function getPreviousNote() {
  const url = chrome.runtime.getURL("migration.html");
  const contexts = await chrome.runtime.getContexts({
    contextTypes: ["OFFSCREEN_DOCUMENT"],
    documentUrls: [url],
  });
  if (contexts.length === 0) {
    await chrome.offscreen.createDocument({
      url: "migration.html",
      reasons: ["LOCAL_STORAGE"],
      justification: "Copy the previous Floatnote scratchpad into the Mac app on first use.",
    });
  }
  try {
    return await chrome.runtime.sendMessage({ target: "previousNote" });
  } finally {
    await chrome.offscreen.closeDocument().catch(console.warn);
  }
}

async function showSetup() {
  const url = chrome.runtime.getURL("setup.html");
  const [context] = await chrome.runtime.getContexts({ contextTypes: ["TAB"], documentUrls: [url] });
  if (!context) {
    await chrome.tabs.create({ url });
    return;
  }
  await chrome.tabs.update(context.tabId, { active: true });
  await chrome.windows.update(context.windowId, { focused: true });
}

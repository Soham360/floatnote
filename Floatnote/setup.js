const extensionId = document.querySelector("#extension-id");
const copyButton = document.querySelector("#copy");
extensionId.value = chrome.runtime.id;
copyButton.addEventListener("click", async () => {
  try {
    await navigator.clipboard.writeText(extensionId.value);
    copyButton.textContent = "Copied";
  } catch {
    extensionId.select();
    copyButton.textContent = "Press ⌘C to copy";
  }
});

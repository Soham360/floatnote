const storageKey = "floatnote.text";
const home = document.querySelector("#home");
const scratchpad = document.querySelector("#scratchpad");
const note = document.querySelector("#note");
const floatButton = document.querySelector("#float");
const dockButton = document.querySelector("#dock");
const floatingMessage = document.querySelector("#floating-message");
const saveStatus = document.querySelector("#save-status");
const errorStatus = document.querySelector("#error");
const pictureInPicture = window.documentPictureInPicture;
let floatingWindow;

// Keep the icon URL valid when the editor moves to the floating document.
const brandIcon = document.querySelector(".brand img");
brandIcon.src = chrome.runtime.getURL("icons/48.png");

try {
  note.value = localStorage.getItem(storageKey) ?? "";
} catch {
  saveStatus.textContent = "Storage unavailable";
}

note.addEventListener("input", () => {
  try {
    localStorage.setItem(storageKey, note.value);
    saveStatus.textContent = "Saved on this device";
  } catch {
    saveStatus.textContent = "Could not save. Export a copy.";
  }
});

window.addEventListener("storage", (event) => {
  if (event.key === storageKey) note.value = event.newValue ?? "";
});

document.querySelector("#export").addEventListener("click", () => {
  const file = new Blob([note.value], { type: "text/plain;charset=utf-8" });
  const url = URL.createObjectURL(file);
  const link = note.ownerDocument.createElement("a");
  link.href = url;
  link.download = "Floatnote.txt";
  note.ownerDocument.body.append(link);
  link.click();
  link.remove();
  setTimeout(() => URL.revokeObjectURL(url), 30_000);
});

if (!pictureInPicture) {
  floatButton.disabled = true;
  showError("Floating notes need a Brave version with Document Picture-in-Picture enabled.");
}

floatButton.addEventListener("click", async () => {
  errorStatus.hidden = true;
  floatButton.disabled = true;

  try {
    const selection = [note.selectionStart, note.selectionEnd, note.selectionDirection];
    floatingWindow = await pictureInPicture.requestWindow({ width: 370, height: 365 });
    floatingWindow.addEventListener("pagehide", restoreEditor, { once: true });

    const floatingDocument = floatingWindow.document;
    floatingDocument.title = document.title;
    floatingDocument.documentElement.lang = document.documentElement.lang;

    const stylesheet = floatingDocument.createElement("link");
    stylesheet.rel = "stylesheet";
    stylesheet.href = chrome.runtime.getURL("notes.css");
    floatingDocument.head.append(stylesheet);
    floatingDocument.body.classList.add("floating");
    floatingDocument.body.append(scratchpad);

    floatingMessage.hidden = false;
    note.focus();
    note.setSelectionRange(...selection);
  } catch (error) {
    floatingWindow?.close();
    showError("Brave couldn't open the floating window. Try clicking Float note again.");
    console.warn("Could not open Picture-in-Picture", error);
  } finally {
    floatButton.disabled = false;
  }
});

dockButton.addEventListener("click", () => floatingWindow?.close());

function restoreEditor() {
  const selection = [note.selectionStart, note.selectionEnd, note.selectionDirection];
  home.prepend(scratchpad);
  floatingMessage.hidden = true;
  floatingWindow = null;
  note.setSelectionRange(...selection);
}

function showError(message) {
  errorStatus.textContent = message;
  errorStatus.hidden = false;
}

chrome.runtime.onMessage.addListener((message, sender, sendResponse) => {
  if (message.target === "previousNote" && sender.id === chrome.runtime.id) {
    sendResponse({ text: localStorage.getItem("floatnote.text") });
  }
});

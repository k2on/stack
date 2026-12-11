addEventListener("stack:out", e => chrome.runtime.sendMessage(e.detail));
chrome.runtime.onMessage.addListener(message => dispatchEvent(new CustomEvent("stack:in", { detail: message })));

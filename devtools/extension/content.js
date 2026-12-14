addEventListener("devtools:out", e => chrome.runtime.sendMessage(e.detail));
chrome.runtime.onMessage.addListener(message => dispatchEvent(new CustomEvent("devtools:in", { detail: message })));

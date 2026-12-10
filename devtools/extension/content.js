addEventListener("stack:db", e => chrome.runtime.sendMessage(e.detail));
chrome.runtime.onMessage.addListener(() => dispatchEvent(new Event("stack:pull")));

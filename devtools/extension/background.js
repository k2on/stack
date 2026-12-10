const panels = new Map();

chrome.runtime.onConnect.addListener(port => {
  const tabId = Number(port.name);
  panels.set(tabId, port);
  port.onMessage.addListener(() => chrome.tabs.sendMessage(tabId, "pull").catch(() => {}));
  port.onDisconnect.addListener(() => panels.delete(tabId));
});

chrome.runtime.onMessage.addListener((patch, sender) => {
  panels.get(sender.tab?.id)?.postMessage(patch);
});

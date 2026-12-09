const panels = new Map();

chrome.runtime.onConnect.addListener(port => {
  const tabId = Number(port.name);
  panels.set(tabId, port);
  port.onDisconnect.addListener(() => panels.delete(tabId));
});

chrome.runtime.onMessage.addListener((log, sender) => {
  panels.get(sender.tab?.id)?.postMessage(log);
});

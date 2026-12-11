const panels = new Map();

chrome.runtime.onConnect.addListener(port => {
  const tabId = Number(port.name);
  panels.set(tabId, port);
  port.onMessage.addListener(message => chrome.tabs.sendMessage(tabId, message).catch(() => {}));
  port.onDisconnect.addListener(() => panels.delete(tabId));
});

chrome.runtime.onMessage.addListener((message, sender) => {
  panels.get(sender.tab?.id)?.postMessage(message);
});

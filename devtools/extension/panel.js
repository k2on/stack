// app.js (devtools/panel.nim compiled with nim js) defines globalThis.devtools.
const { receive, reset, pull } = globalThis.devtools;

const theme = t => { if (t === "light" || t === "dark") document.documentElement.style.colorScheme = t; };
theme(chrome.devtools.panels.themeName);
chrome.devtools.panels.onThemeChanged?.addListener(theme);

const draw = html => { document.body.innerHTML = html; };
const show = message => draw(receive(message));
const connect = () => {
  const p = chrome.runtime.connect({ name: String(chrome.devtools.inspectedWindow.tabId) });
  p.onMessage.addListener(show);
  p.onDisconnect.addListener(() => setTimeout(() => { port = connect(); }, 100));
  p.postMessage(pull());
  return p;
};

draw(reset());
let port = connect();
chrome.devtools.network.onNavigated.addListener(() => { draw(reset()); port.postMessage(pull()); });

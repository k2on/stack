import init, { receive, reset } from "./app.js";

await init();

const theme = t => { if (t === "light" || t === "dark") document.documentElement.style.colorScheme = t; };
theme(chrome.devtools.panels.themeName);
chrome.devtools.panels.onThemeChanged?.addListener(theme);

const draw = html => { document.body.innerHTML = html; };
const show = patch => { if (patch) draw(receive(patch)); };
const connect = () => {
  const p = chrome.runtime.connect({ name: String(chrome.devtools.inspectedWindow.tabId) });
  p.onMessage.addListener(show);
  p.onDisconnect.addListener(() => setTimeout(() => { port = connect(); }, 100));
  p.postMessage("pull");
  return p;
};

draw(reset());
let port = connect();
chrome.devtools.network.onNavigated.addListener(() => { draw(reset()); port.postMessage("pull"); });

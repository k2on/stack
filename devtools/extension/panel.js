import init, { render } from "./app.js";

await init();

const theme = t => { if (t === "light" || t === "dark") document.documentElement.style.colorScheme = t; };
theme(chrome.devtools.panels.themeName);
chrome.devtools.panels.onThemeChanged?.addListener(theme);
const show = log => { document.body.innerHTML = render(log ?? ""); };

chrome.devtools.inspectedWindow.eval("window.__STACK_DB__", show);
chrome.devtools.network.onNavigated.addListener(() => show(""));

(function connect() {
  const port = chrome.runtime.connect({ name: String(chrome.devtools.inspectedWindow.tabId) });
  port.onMessage.addListener(show);
  port.onDisconnect.addListener(() => setTimeout(connect, 100));
})();

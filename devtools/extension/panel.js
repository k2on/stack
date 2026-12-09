import init, { render } from "./app.js";

await init();

const theme = t => { if (t === "light" || t === "dark") document.documentElement.style.colorScheme = t; };
theme(chrome.devtools.panels.themeName);
chrome.devtools.panels.onThemeChanged?.addListener(theme);

// Within one page load the log only grows, so keep the longest one we've seen.
let current = "";
const draw = () => { document.body.innerHTML = render(current); };
const show = log => { if (log && log.length >= current.length) { current = log; draw(); } };
const reset = () => { current = ""; draw(); refresh(); };
const refresh = () => chrome.devtools.inspectedWindow.eval("window.__STACK_DB__", show);

chrome.devtools.network.onNavigated.addListener(reset);

(function connect() {
  const port = chrome.runtime.connect({ name: String(chrome.devtools.inspectedWindow.tabId) });
  port.onMessage.addListener(show);
  port.onDisconnect.addListener(() => setTimeout(connect, 100));
  refresh();
})();
draw();

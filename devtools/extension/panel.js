import init, { receive, reset } from "./app.js";

await init();

const theme = t => { if (t === "light" || t === "dark") document.documentElement.style.colorScheme = t; };
theme(chrome.devtools.panels.themeName);
chrome.devtools.panels.onThemeChanged?.addListener(theme);

const draw = html => { document.body.innerHTML = html; };
const show = patch => { if (patch) draw(receive(patch)); };
const refresh = () => chrome.devtools.inspectedWindow.eval("window.__STACK_DB__", show);

draw(reset());
chrome.devtools.network.onNavigated.addListener(() => { draw(reset()); refresh(); });

(function connect() {
  const port = chrome.runtime.connect({ name: String(chrome.devtools.inspectedWindow.tabId) });
  port.onMessage.addListener(show);
  port.onDisconnect.addListener(() => setTimeout(connect, 100));
  refresh();
})();

import init, { render } from "./app.js";

await init();
setInterval(() => {
  chrome.devtools.inspectedWindow.eval("window.__STACK_DB__", log => {
    document.body.innerHTML = render(log ?? "");
  });
}, 500);

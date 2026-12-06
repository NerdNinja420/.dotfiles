// Loaded into the workbench by custom-ui-style.external.imports. VSCodium restores the sidebar
// from the last session and draws it before neo-tree (src/neo-tree) can close it, so it flashes
// open at startup. Until that close (or 3 s, should the extension not load), it is hidden here.
(() => {
  const style = document.createElement("style");
  style.textContent = ".part.sidebar { visibility: hidden !important; }";
  document.head.append(style);
  const done = () => style.remove();
  setTimeout(done, 3000);
  const wait = setInterval(() => {
    const slot = document.querySelector(".part.sidebar")?.closest(".split-view-view");
    if (!slot) return;
    clearInterval(wait);
    const hidden = () => !slot.classList.contains("visible");
    if (hidden()) return done();
    new MutationObserver((_, observer) => {
      if (!hidden()) return;
      observer.disconnect();
      done();
    }).observe(slot, { attributes: true, attributeFilter: ["class"] });
  }, 20);
})();

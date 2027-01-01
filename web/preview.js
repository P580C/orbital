// orbital's browser preview: what preview.css can't do by itself. Runs after norns-web.js.
(() => {
  const root = document.documentElement;
  document.querySelector('meta[name="theme-color"]').content = "#ffffff";

  // a white screen, whatever norns-web's Look menu remembered
  const tint = document.querySelector("#v-screen");
  tint.value = "white";
  tint.dispatchEvent(new Event("change"));

  // the biggest screen that fits and gives every norns pixel the same whole number of display
  // pixels; the sizes mirror preview.css
  function fit() {
    const w = innerWidth, h = innerHeight, dpr = devicePixelRatio || 1;
    const side = h < 480 && w > h;
    const height = (s) => s / 2 + 2 * Math.max(64, s * 0.13) + 2 * Math.max(24, s * 0.06);
    const enc = (s) => Math.max(64, s * 0.13);
    const fits = (s) => side
      ? s / 2 <= h - 32 && s + 3 * enc(s) + 60 <= w - 32
      : s <= Math.min(w - 32, 1024) && height(s) <= h - 48;
    let n = Math.floor((w * dpr) / 128);
    while (n > 1 && !fits((n * 128) / dpr)) n--;
    root.dataset.layout = side ? "side" : "stacked";
    root.style.setProperty("--s", `${(Math.max(1, n) * 128) / dpr}px`);
  }
  addEventListener("resize", fit);
  fit();

  // browsers only allow sound after a press, so the first press of a control or a keyboard key
  // starts it (a touch counts once it lifts, a mouse press straight away)
  const sound = document.querySelector("#sound");
  const start = () => { if (sound.getAttribute("aria-pressed") !== "true") sound.click(); };
  addEventListener("pointerdown", (e) => { if (e.pointerType === "mouse") start(); }, true);
  addEventListener("pointerup", start, true);
  // the focus ring is for tabbing: don't leave it on a control that was clicked
  addEventListener("click", (e) => { if (e.detail) document.activeElement.blur(); });
  addEventListener("keydown", (e) => {
    if (e.key === "?") e.stopImmediatePropagation(); // norns-web's help, which isn't on this page
    else if (e.key !== "Escape") start();
  }, true);
})();

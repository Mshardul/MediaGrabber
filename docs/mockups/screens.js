(() => {
  const KEY = "mg-mockups-look";
  const SIZE_KEY = "mg-mockups-size";
  const root = document.documentElement;

  const buttons = () => document.querySelectorAll("[data-set-palette]");

  function read() {
    try {
      return JSON.parse(localStorage.getItem(KEY));
    } catch (error) {
      console.warn("Saved theme choice could not be read", error);
      return null;
    }
  }

  function apply(theme, palette) {
    root.dataset.theme = theme;
    root.dataset.palette = palette;
    buttons().forEach((button) => {
      const on = button.dataset.setTheme === theme && button.dataset.setPalette === palette;
      button.setAttribute("aria-pressed", String(on));
    });
  }

  function choose(theme, palette) {
    apply(theme, palette);
    try {
      localStorage.setItem(KEY, JSON.stringify({ theme, palette }));
    } catch (error) {
      console.warn("Theme choice could not be saved", error);
    }
  }

  // Applied before the body is parsed, so a page never flashes the default look.
  const saved = read();
  if (saved?.theme && saved?.palette) apply(saved.theme, saved.palette);

  // A window keeps the size it was drawn for until a size is chosen.
  function applySize(size) {
    document.querySelectorAll("[data-set-size]").forEach((button) => {
      button.setAttribute("aria-pressed", String(button.dataset.setSize === size));
    });
    document.querySelectorAll(".window").forEach((win) => {
      win.dataset.drawn ??= win.classList.contains("narrow") ? "compact" : win.classList.contains("wide") ? "wide" : "regular";
      const target = size === "drawn" ? win.dataset.drawn : size;
      win.classList.toggle("narrow", target === "compact");
      win.classList.toggle("wide", target === "wide");
    });
  }

  function chooseSize(size) {
    applySize(size);
    try {
      localStorage.setItem(SIZE_KEY, size);
    } catch (error) {
      console.warn("Size choice could not be saved", error);
    }
  }

  document.addEventListener("DOMContentLoaded", () => {
    document.querySelectorAll("[data-set-size]").forEach((button) => {
      button.addEventListener("click", () => chooseSize(button.dataset.setSize));
    });
    applySize(localStorage.getItem(SIZE_KEY) || "drawn");
    buttons().forEach((button) => {
      button.addEventListener("click", () => {
        choose(button.dataset.setTheme, button.dataset.setPalette);
      });
    });
    apply(root.dataset.theme, root.dataset.palette);
  });
})();

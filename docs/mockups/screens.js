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
    showSubjects();
    try {
      localStorage.setItem(KEY, JSON.stringify({ theme, palette }));
    } catch (error) {
      console.warn("Theme choice could not be saved", error);
    }
  }

  // Applied before the body is parsed, so a page never flashes the default look.
  const saved = read();
  if (saved?.theme && saved?.palette) apply(saved.theme, saved.palette);

  function showSubjects() {
    document.querySelectorAll("[data-scroll-here]").forEach((subject) => {
      const pane = subject.closest(".prefs-rows");
      pane.scrollTop += subject.getBoundingClientRect().top - pane.getBoundingClientRect().top;
    });
  }

  function applySize(size) {
    document.querySelectorAll("[data-set-size]").forEach((button) => {
      button.setAttribute("aria-pressed", String(button.dataset.setSize === size));
    });
    document.querySelectorAll(".window").forEach((win) => {
      win.classList.toggle("narrow", size === "compact");
      win.classList.toggle("wide", size === "wide");
    });
    showSubjects();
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
    const savedSize = localStorage.getItem(SIZE_KEY);
    const known = [...document.querySelectorAll("[data-set-size]")].some((button) => button.dataset.setSize === savedSize);
    applySize(known ? savedSize : "regular");
    buttons().forEach((button) => {
      button.addEventListener("click", () => {
        choose(button.dataset.setTheme, button.dataset.setPalette);
      });
    });
    apply(root.dataset.theme, root.dataset.palette);
    document.fonts.ready.then(showSubjects);
  });
})();

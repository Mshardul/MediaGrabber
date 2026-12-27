const KEY = "mg-theme";
const NAMES = { aurora: "Aurora", tapedeck: "Tape Deck" };

function savedTheme() {
  try {
    return localStorage.getItem(KEY);
  } catch (error) {
    console.warn("The saved theme could not be read.", error);
    return null;
  }
}

function save(theme) {
  try {
    localStorage.setItem(KEY, theme);
  } catch (error) {
    console.warn("The theme could not be saved.", error);
  }
}

export function initTheme(button, label) {
  const root = document.documentElement;
  const apply = (theme) => {
    root.dataset.theme = theme;
    label.textContent = NAMES[theme];
    button.setAttribute("aria-label", `Theme: ${NAMES[theme]}`);
  };
  const saved = savedTheme();
  if (Object.hasOwn(NAMES, saved)) apply(saved);
  button.classList.add("ready");
  button.addEventListener("click", () => {
    const next = root.dataset.theme === "aurora" ? "tapedeck" : "aurora";
    apply(next);
    save(next);
  });
}

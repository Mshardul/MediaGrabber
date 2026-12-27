function followPointer(hero, win) {
  hero.addEventListener("pointermove", (event) => {
    const box = hero.getBoundingClientRect();
    const x = (event.clientX - box.left) / box.width - 0.5;
    const y = (event.clientY - box.top) / box.height - 0.5;
    win.style.setProperty("--ry", `${-6 + x * 10}deg`);
    win.style.setProperty("--rx", `${3 - y * 8}deg`);
    hero.style.setProperty("--px", x);
    hero.style.setProperty("--py", y);
  });
  hero.addEventListener("pointerleave", () => {
    win.style.removeProperty("--ry");
    win.style.removeProperty("--rx");
    hero.style.removeProperty("--px");
    hero.style.removeProperty("--py");
  });
}

function glow() {
  window.addEventListener("pointermove", (event) => {
    document.documentElement.style.setProperty("--mx", `${event.clientX}px`);
    document.documentElement.style.setProperty("--my", `${event.clientY}px`);
  });
}

function watch(elements, threshold, onChange) {
  if (!("IntersectionObserver" in window)) {
    elements.forEach((element) => element.classList.add("in"));
    return;
  }
  const observer = new IntersectionObserver((entries) => entries.forEach((entry) => onChange(entry, observer)), {
    threshold,
  });
  elements.forEach((element) => observer.observe(element));
}

export function initMotion(root) {
  if (!window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
    const hero = root.querySelector(".hero");
    const win = root.querySelector(".win");
    if (hero && win) followPointer(hero, win);
    glow();
  }
  // Leaving the view drops the class, so the next visit plays once more.
  watch(root.querySelectorAll("[data-motion]"), 0.25, (entry) => {
    entry.target.classList.toggle("in", entry.isIntersecting);
  });
  watch(root.querySelectorAll(".step"), 0.6, (entry, observer) => {
    if (!entry.isIntersecting) return;
    entry.target.classList.add("in");
    observer.unobserve(entry.target);
  });
}

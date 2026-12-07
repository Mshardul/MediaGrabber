// The orb moves aside, then the answer leaves its middle; choosing the open question again sends it back.
(() => {
  const all = (selector, root = document) => [...root.querySelectorAll(selector)];

  const centre = (element) => {
    const box = element.getBoundingClientRect();
    return [box.left + box.width / 2, box.top + box.height / 2];
  };

  function aim(scene, card) {
    const [orbX, orbY] = centre(scene.querySelector(".orb"));
    all(".piece", card).forEach((piece) => {
      const [x, y] = centre(piece);
      piece.style.setProperty("--from-x", `${orbX - x}px`);
      piece.style.setProperty("--from-y", `${orbY - y}px`);
    });
  }

  function show(scene, key) {
    const orb = scene.querySelector(".orb");
    clearTimeout(scene.timer);
    scene.classList.remove("fly");
    scene.classList.toggle("out", Boolean(key));
    scene.dataset.open = key;
    all("[data-ask]", scene).forEach((ask) => {
      const chosen = ask.dataset.ask === key;
      ask.setAttribute("aria-pressed", String(chosen));
      ask.classList.toggle("btn-main", chosen);
      ask.classList.toggle("btn-standard", !chosen);
    });
    all("[data-answer]", scene).forEach((card) => card.classList.remove("is-open"));
    orb.dataset.mood = key ? "searching" : scene.dataset.mood;
    if (!key) return;
    scene.timer = setTimeout(() => {
      orb.dataset.mood = "waiting";
      const card = scene.querySelector(`[data-answer="${key}"]`);
      card.classList.add("is-open");
      aim(scene, card);
      scene.classList.add("fly");
    }, 450);
  }

  const scenes = all("[data-help]");
  scenes.forEach((scene) => {
    all("[data-answer]", scene).forEach((card) => card.classList.toggle("is-open", card.dataset.answer === scene.dataset.open));
    all("[data-ask]", scene).forEach((ask) => {
      ask.addEventListener("click", () => show(scene, scene.dataset.open === ask.dataset.ask ? "" : ask.dataset.ask));
    });
  });
})();

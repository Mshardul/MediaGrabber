// Every step's hold in milliseconds; the whole story stays within five seconds.
const STEPS = [
  ["ready", 500],
  ["pick", 1300],
  ["grab", 500],
  ["downloading", 2100],
];

export function initHeroStory(panel, replayButton) {
  if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
  let timer;
  const play = (index) => {
    if (index === STEPS.length) {
      delete panel.dataset.step;
      replayButton.hidden = false;
      return;
    }
    const [name, hold] = STEPS[index];
    panel.dataset.step = name;
    timer = setTimeout(play, hold, index + 1);
  };
  replayButton.addEventListener("click", () => {
    clearTimeout(timer);
    replayButton.hidden = true;
    play(0);
  });
  play(0);
}

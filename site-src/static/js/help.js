export function initHelp(document) {
  const openNamed = () => {
    const entry = document.getElementById(location.hash.slice(1));
    if (!(entry instanceof HTMLDetailsElement)) return;
    entry.open = true;
    entry.scrollIntoView();
  };
  window.addEventListener("hashchange", openNamed);
  openNamed();
}

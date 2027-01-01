// The index shows one column per level: page, tab, screen.
const index = document.querySelector(".doc-index");

function pick(item) {
  for (const sibling of item.parentElement.children) sibling.classList.toggle("picked", sibling === item);
  const depth = Number(item.parentElement.dataset.depth || 0);
  // Columns to the right belong to the previous choice.
  for (const column of index.querySelectorAll("[data-under]")) {
    if (Number(column.dataset.depth) > depth) column.hidden = true;
  }
  const next = index.querySelector(`[data-under="${item.dataset.pick}"]`);
  next.hidden = false;
  const first = next.querySelector("[data-pick]");
  if (first) pick(first);
}

for (const item of index.querySelectorAll("[data-pick]")) {
  item.querySelector("button").addEventListener("click", () => pick(item));
  item.addEventListener("mouseenter", () => pick(item));
}
pick(index.querySelector("[data-pick]"));

async function copy(status, url) {
  try {
    await navigator.clipboard.writeText(url);
    status.textContent = "Link copied. Open it on your Mac.";
  } catch (error) {
    console.warn("The link could not be copied.", error);
    status.textContent = `Open this address on your Mac: ${url}`;
  }
}

async function send(status, url) {
  status.textContent = "";
  if (navigator.share) {
    try {
      await navigator.share({ url });
      return;
    } catch (error) {
      if (error.name === "AbortError") return;
      console.warn("The link could not be shared.", error);
    }
  }
  await copy(status, url);
}

export function initShare(button, status, url) {
  button.classList.add("ready");
  button.addEventListener("click", () => send(status, url));
}

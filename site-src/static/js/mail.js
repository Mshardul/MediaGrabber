// Put together here so address harvesters reading the page do not find it.
export function initMail(links) {
  const address = ["shardullingwal94", "gmail.com"].join("@");
  for (const link of links) link.href = `mailto:${address}`;
}

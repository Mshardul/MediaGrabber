import { initHelp } from "./help.js";
import { initHeroStory } from "./hero-story.js";
import { initMail } from "./mail.js";
import { initMenu } from "./menu.js";
import { initMotion } from "./motion.js";
import { initShare } from "./share.js";
import { initTheme } from "./theme.js";

initTheme(document.getElementById("themeSwitch"), document.getElementById("themeName"));
initMenu(document.getElementById("menu"));
initMotion(document);
initHelp(document);
initMail(document.querySelectorAll("[data-mail]"));

const send = document.getElementById("sendToMac");
if (send) initShare(send, document.getElementById("shareStatus"), location.origin + location.pathname);
const heroWindow = document.getElementById("win");
if (heroWindow) initHeroStory(heroWindow, document.getElementById("replay"));

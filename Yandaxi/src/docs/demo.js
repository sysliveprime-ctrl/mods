"use strict";

const $ = id => document.getElementById(id);
const requestedLanguage = new URLSearchParams(location.search).get("lang");
const browserLanguage = /^ru(?:-|$)/i.test(navigator.language || "") ? "ru" : "en";
const language = ["ru", "en"].includes(requestedLanguage) ? requestedLanguage : browserLanguage;
const copy = demoCopy[language];
const route = copy.route;
const steps = new Map(route.map(step => [step[0], step]));
const tripScreens = ["pickup", "stop", "board", "drive"];
const fares = { comfort: { name: copy.comfort, base: 32 }, economy: { name: copy.economy, base: 24 } };
const visited = [];
const zones = $("zones");
const options = $("options");
const picker = $("step");
const screen = $("screen");
const phone = $("phone");
const bell = $("bell");

let page = "home";
let sound = false;
let tariff = "comfort";
let rideTariff = tariff;
let paidTariff = null;
let screenVersion = 0;

function notify(message = "") {
  $("notice").textContent = message;
  $("notice").hidden = !message;
}

function ring() {
  bell.currentTime = 0;
  bell.play().catch(error => {
    if (error.name !== "AbortError") notify(copy.soundError);
  });
}

function toggleSound() {
  sound = !sound;
  if (!sound) bell.pause();
  $("audio").setAttribute("aria-pressed", String(sound));
  const toggle = zones.querySelector(`[aria-label="${copy.orderAlerts}"]`);
  if (toggle) {
    toggle.setAttribute("aria-pressed", String(sound));
    toggle.classList.toggle("toggle-off", !sound);
  }
  notify(sound ? copy.soundOn : copy.soundOff);
  if (sound && page === "offer") ring();
}

function go(target, { preview = false, back = false } = {}) {
  if (target === page) return;
  if (!back) visited.push(page);
  if (!back && (target === "offer" || (preview && [...tripScreens, "exit"].includes(target)))) {
    rideTariff = tariff;
  }
  if (target === "receipt" && ((!back && page === "exit") || !paidTariff)) paidTariff = rideTariff;
  bell.pause();
  notify();
  page = target;
  render();
  if (page === "offer" && sound) ring();
}

function previous() {
  if (visited.length) go(visited.pop(), { back: true });
}

function restart() {
  visited.length = 0;
  paidTariff = null;
  rideTariff = tariff;
  page = "home";
  bell.pause();
  render();
  notify(copy.restarted);
}

function cancelOrder(message = copy.canceled) {
  visited.length = 0;
  page = "home";
  bell.pause();
  render();
  notify(message);
}

function primaryAction() {
  const following = route[route.findIndex(step => step[0] === page) + 1]?.[0];
  if (page === "income") go(paidTariff ? "receipt" : "offer");
  else if (page === "profile") go("home");
  else go(following);
}

function button(label, action, pressed) {
  const control = document.createElement("button");
  control.type = "button";
  control.setAttribute("aria-label", label);
  if (pressed !== undefined) control.setAttribute("aria-pressed", String(pressed));
  control.addEventListener("click", () => action());
  return control;
}

function option(label, action, pressed) {
  const control = button(label, action, pressed);
  control.textContent = label;
  options.append(control);
}

function zone(label, [x, y, width, height], action, pressed, toggle) {
  const control = button(label, action, pressed);
  Object.assign(control.style, {
    left: x / 4.1 + "%", top: y / 8.38 + "%",
    width: width / 4.1 + "%", height: height / 8.38 + "%",
  });
  if (toggle) {
    const [left, top, toggleWidth, toggleHeight] = toggle;
    control.classList.toggle("toggle-off", !pressed);
    control.style.setProperty("--toggle-left", left / width * 100 + "%");
    control.style.setProperty("--toggle-top", top / height * 100 + "%");
    control.style.setProperty("--toggle-width", toggleWidth / width * 100 + "%");
    control.style.setProperty("--toggle-height", toggleHeight / height * 100 + "%");
  }
  zones.append(control);
}

function changeTariff(nextTariff) {
  tariff = nextTariff;
  render();
  notify(copy.fareChanged.replace("{fare}", fares[tariff].name));
}

function drawOptions() {
  options.replaceChildren();
  if (page === "offer") {
    option(copy.skip, () => cancelOrder(copy.skipped));
  } else if (tripScreens.includes(page)) {
    option(copy.cancel, cancelOrder);
  } else if (page === "profile") {
    for (const id of ["economy", "comfort"]) {
      const fare = fares[id];
      option(fare.name + " · $" + fare.base, () => changeTariff(id), tariff === id);
    }
    option(copy.playAlert, ring);
  }
  options.hidden = !options.childElementCount;
}

function drawZones(action) {
  zones.replaceChildren();
  if (page === "home") {
    zone(action, [98, 527, 214, 89], primaryAction);
    zone(copy.openEarnings, [163, 76, 151, 73], () => go("income"));
    zone(copy.openProfile, [314, 76, 69, 73], () => go("profile"));
  } else if (page === "offer") {
    zone(action, [24, 714, 362, 86], primaryAction);
  } else if (tripScreens.includes(page)) {
    zone(action, [28, 677, 354, 72], primaryAction);
    zone(copy.cancel, [70, 752, 270, 56], cancelOrder);
  } else if (page === "exit") {
    zone(action, [28, 677, 354, 72], primaryAction);
  } else if (page === "receipt") {
    zone(copy.goHome, [25, 713, 360, 79], () => go("home"));
  } else if (page === "income" && paidTariff) {
    zone(action, [25, 384, 360, 94], primaryAction);
  } else if (page === "profile") {
    ["economy", "comfort"].forEach((id, i) => {
      const fare = fares[id];
      zone(fare.name + " · $" + fare.base, [44 + i * 161, 292, 161, 65], () => changeTariff(id), tariff === id);
    });
    zone(copy.orderAlerts, [43, 493, 324, 64], toggleSound, sound, [263, 24, 54, 32]);
    zone(copy.playAlert, [43, 563, 324, 64], ring);
  }
  if (["home", "income", "profile"].includes(page)) {
    [copy.home, copy.earnings, copy.profile].forEach((label, i) => {
      const target = ["home", "income", "profile"][i];
      if (page !== target) zone(label, [20 + 123 * i, 721, 122, 85], () => go(target));
    });
  }
}

function getFrame() {
  if (page === "home" || page === "income") {
    if (!paidTariff) return page === "home" ? "home" : "empty";
    return (paidTariff === "economy" ? "eco-" : "") + (page === "home" ? "paid" : "income");
  }
  const frameTariff = page === "profile" ? tariff : page === "receipt" ? paidTariff : rideTariff;
  const frame = page === "profile" && !paidTariff ? "new" : page;
  return (frameTariff === "economy" ? "eco-" : "") + frame;
}

async function drawScreen(title, action) {
  const src = (language === "en" ? "../img/en/" : "../img/") + getFrame() + ".png?v=5";
  const version = ++screenVersion;
  const message = $("screen-message");
  phone.setAttribute("aria-busy", "true");
  zones.hidden = true;
  message.hidden = true;
  try {
    if (screen.getAttribute("src") !== src || !screen.naturalWidth) {
      const image = new Image();
      image.src = src;
      await image.decode();
      if (version !== screenVersion) return;
      screen.src = src;
    }
    screen.alt = copy.screenAlt.replace("{title}", title);
    screen.style.visibility = "";
    zones.hidden = false;
    drawZones(action);
  } catch {
    if (version !== screenVersion) return;
    screen.style.visibility = "hidden";
    message.textContent = copy.screenError;
    message.hidden = false;
  } finally {
    if (version === screenVersion) phone.removeAttribute("aria-busy");
  }
}

function render() {
  const [, title, description, defaultAction] = steps.get(page);
  let descriptionText = description;
  let action = defaultAction;
  if (page === "receipt") {
    descriptionText = copy.receipt.replace("{total}", String(fares[paidTariff].base + 2));
  } else if (page === "income" && !paidTariff) {
    descriptionText = copy.noTrips;
    action = copy.goOnline;
  }
  const focus = document.activeElement;
  const focusGroup = focus.parentElement === options ? options : focus.parentElement === zones ? zones : null;
  const focusLabel = focus.getAttribute("aria-label");
  $("title").textContent = title;
  $("copy").textContent = descriptionText;
  $("action").textContent = action;
  $("prev").disabled = !visited.length;
  picker.value = page;
  const shownTariff = page === "receipt" ? paidTariff
    : ["offer", ...tripScreens, "exit"].includes(page) ? rideTariff : tariff;
  $("tariff").textContent = fares[shownTariff].name + " · $" + fares[shownTariff].base;
  $("tariff").hidden = page === "income";
  drawOptions();
  const restoreFocus = () => {
    if (focusGroup && document.activeElement === document.body) {
      const replacement = !focusGroup.hidden && [...focusGroup.children].find(control => control.getAttribute("aria-label") === focusLabel);
      (replacement || $("next")).focus({ preventScroll: true });
    }
  };
  if (focusGroup === options) restoreFocus();
  drawScreen(title, action).then(restoreFocus);
}

document.documentElement.lang = language;
document.querySelector(".brand").href = language === "ru" ? "../ru/" : "../";
document.title = copy.pageTitle;
document.querySelector('meta[name="description"]').content = copy.pageDescription;
for (const element of document.querySelectorAll("[data-copy-text]")) {
  element.textContent = copy[element.dataset.copyText];
}
for (const element of document.querySelectorAll("[data-copy-label]")) {
  const label = copy[element.dataset.copyLabel];
  element.setAttribute("aria-label", label);
  if (element.hasAttribute("title")) element.title = label;
}

route.forEach(([id, title]) => picker.add(new Option(title, id)));
picker.addEventListener("change", () => go(picker.value, { preview: true }));
$("next").addEventListener("click", primaryAction);
$("prev").addEventListener("click", previous);
$("restart").addEventListener("click", restart);
$("audio").addEventListener("click", toggleSound);
document.addEventListener("keydown", event => {
  if (event.altKey || event.ctrlKey || event.metaKey || event.shiftKey || event.target.closest("select")) return;
  if (event.key === "ArrowRight") primaryAction();
  else if (event.key === "ArrowLeft") previous();
  else return;
  event.preventDefault();
});

$("controls").hidden = false;
render();

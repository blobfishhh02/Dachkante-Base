const calm = matchMedia("(prefers-reduced-motion: reduce)").matches;

// Videos laufen nur, solange man sie sieht. Wer weniger Bewegung will, sieht das Standbild.
const watcher = new IntersectionObserver(list => list.forEach(e => {
  e.target.dataset.seen = e.isIntersecting ? "1" : "";
  if (e.isIntersecting && !calm) e.target.play().catch(() => {});
  else e.target.pause();
}), { threshold: 0.2 });
document.querySelectorAll("video.auto").forEach(v => watcher.observe(v));

// Laufband doppelt, damit es nahtlos umlaeuft.
const tape = document.querySelector(".tape div");
tape.innerHTML += tape.innerHTML;

const WEAPONS = {
  hook: ["Grappling Hook", "Aim at a wall, hold, and swing. Or zip straight to whatever you're looking at.", "75 m reach"],
  deagle: ["Desert Eagle", "Seven rounds, quick to fire. Keep your aim for the second shot.", "2 hits to kill"],
  sniper: ["Sniper", "Scope in, or don't: no-scopes and quickscopes pay extra.", "1 hit to kill"],
  knife: ["Knife", "Slash, stab, or get behind them. And inspect it, obviously.", "Backstab: instant kill"],
};
const tabs = [...document.querySelectorAll(".slots button")];
const clip = document.getElementById("clip");
const gun = document.getElementById("gun");

function pick(key) {
  const [name, text, stat] = WEAPONS[key];
  tabs.forEach(t => t.setAttribute("aria-selected", t.dataset.w === key));
  document.getElementById("name").textContent = name;
  document.getElementById("text").textContent = text;
  document.getElementById("stat").textContent = stat;
  gun.hidden = key === "hook";
  if (!gun.hidden) gun.src = `gun-${key}.png`;
  clip.poster = key + ".jpg";
  clip.src = key + ".mp4";
  if (!calm && clip.dataset.seen) clip.play().catch(() => {});
}
tabs.forEach(t => t.addEventListener("click", () => pick(t.dataset.w)));
addEventListener("keydown", e => {
  const tab = tabs[Number(e.key) - 1];
  if (tab && !e.ctrlKey && !e.metaKey && !e.altKey) {
    pick(tab.dataset.w);
    document.getElementById("loadout").scrollIntoView();
  }
});

// Kombo-Anzeige wie im Spiel: jeder neue Abschnitt ist ein Trick.
const TRICKS = [["Swing", 25], ["Wall Run", 60], ["Double Jump", 30], ["Super Jump", 120], ["Wall Kick", 70]];
const box = document.querySelector(".combo");
let points = 0, count = 0, timer;
const reached = new IntersectionObserver(list => list.forEach(e => {
  if (!e.isIntersecting) return;
  reached.unobserve(e.target);
  const [name, value] = TRICKS[count % TRICKS.length];
  count += 1;
  points += value;
  document.getElementById("trick").textContent = name;
  document.getElementById("points").textContent = points;
  document.getElementById("factor").textContent = "×" + Math.min(count, 8);
  box.classList.add("on");
  clearTimeout(timer);
  timer = setTimeout(() => box.classList.remove("on"), 2600);
}), { threshold: 0.25 });
document.querySelectorAll("section").forEach(s => reached.observe(s));

fetch("version.json", { cache: "no-store" }).then(r => r.json()).then(v => {
  const date = new Date(v.build * 1000).toLocaleDateString("en-GB", { day: "numeric", month: "long" });
  document.querySelectorAll(".info").forEach(el => {
    el.textContent = `Windows, 64-bit · ${Math.round(v.size / 1048576)} MB · updated ${date}`;
  });
}).catch(() => {});

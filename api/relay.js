// Relay fuer den Online-Mehrspieler von Ledgefire (Vercel Function mit WebSocket).
// Er rechnet nichts vom Spiel, sondern reicht nur Pakete zwischen dem Host und seinen Gaesten weiter.
// Gegenstueck im Spiel: scripts/relay_peer.gd.
//
// Die Raeume liegen im Speicher dieser einen Instanz. Bei wenig Betrieb landen alle auf derselben;
// wenn nicht, versucht das Spiel es einfach noch einmal. Vercel trennt jede Verbindung nach fuenf
// Minuten, deshalb verbindet das Spiel vorher neu und uebernimmt mit seinem Schluessel den Platz.
//
// Binaernachricht: beliebig viele Pakete hintereinander, je
//   int32 Gegenueber | uint8 Modus | uint8 Kanal | uint32 Laenge | Daten   (alles little-endian)
// Vom Spiel zum Relay ist "Gegenueber" das Ziel, vom Relay zum Spiel der Absender.
import { createServer } from "node:http";
import { randomInt, randomUUID } from "node:crypto";
import { WebSocketServer } from "ws";

const HOST = 1;
const MAX_GUESTS = 5;            // einer mehr als noetig: den weist das Spiel selbst ab
const MAX_ROOMS = 200;
const MAX_QUEUE = 512 * 1024;
const HEADER = 10;
const GRACE = 12000;             // so lange darf jemand kurz weg sein
const HEARTBEAT = 20000;

const rooms = new Map();         // Code -> Map(Nummer -> {ws, token, queue, queued, timer})

function send(member, data) {
  if (member.ws?.readyState === 1) return member.ws.send(data);
  member.queued += data.length;
  if (member.queued <= MAX_QUEUE) member.queue.push(data);
}

// Jemandem sagen, dass Schluss ist. Auflegen soll er selbst, sonst verwirft Godot die Nachricht.
function dismiss(ws, message) {
  if (ws?.readyState !== 1) return;
  ws.send(JSON.stringify(message));
  setTimeout(() => ws.close(), 3000);
}

// Jemanden aus dem Raum nehmen. Geht der Host, ist der Raum zu Ende.
function remove(code, id, tellHost = true) {
  const room = rooms.get(code);
  const member = room?.get(id);
  if (!member) return;
  clearTimeout(member.timer);
  room.delete(id);
  dismiss(member.ws, { t: "end" });
  if (id === HOST) {
    for (const guest of [...room.keys()]) remove(code, guest, false);
    rooms.delete(code);
  } else if (tellHost && room.has(HOST)) {
    send(room.get(HOST), JSON.stringify({ t: "leave", id }));
  }
}

function forward(room, from, message) {
  const outbox = new Map();      // Empfaenger -> Pakete
  for (let at = 0; at + HEADER <= message.length;) {
    const target = message.readInt32LE(at);
    const end = at + HEADER + message.readUInt32LE(at + 6);
    if (end > message.length) break;
    const packet = Buffer.from(message.subarray(at, end));
    packet.writeInt32LE(from, 0);
    // Gaeste erreichen nur den Host. Beim Host: 0 = alle, negativ = alle ausser diesem.
    const to = from !== HOST ? [HOST] : target > 0 ? [target] :
      [...room.keys()].filter((id) => id !== HOST && id !== -target);
    for (const id of to) {
      if (!outbox.has(id)) outbox.set(id, []);
      outbox.get(id).push(packet);
    }
    at = end;
  }
  for (const [id, packets] of outbox) {
    const member = room.get(id);
    if (member) send(member, Buffer.concat(packets));
  }
}

function accept(ws, url) {
  const query = new URL(url, "http://relay").searchParams;
  const code = query.get("room") ?? "";
  const hosting = query.get("role") === "host";
  const token = query.get("token");
  ws.on("error", () => {});
  ws.alive = true;
  ws.on("pong", () => { ws.alive = true; });
  if (!/^[A-HJ-NP-Z2-9]{5}$/.test(code)) return dismiss(ws, { t: "error", reason: "That room code doesn't work." });

  let room = rooms.get(code);
  let id = HOST;
  let member;
  if (token) {
    // Wieder da: den alten Platz uebernehmen.
    id = Number(query.get("id"));
    member = room?.get(id);
    if (member?.token !== token) return dismiss(ws, { t: "error", reason: "gone" });
    const old = member.ws;
    clearTimeout(member.timer);
    member.ws = ws;
    ws.send(JSON.stringify({ t: "welcome", id, token }));
    for (const data of member.queue) ws.send(data);
    member.queue = [];
    member.queued = 0;
    if (old) dismiss(old, { t: "moved" });
  } else {
    let reason = "";
    if (hosting && room) reason = "That room code is taken. Try again.";
    else if (hosting && rooms.size >= MAX_ROOMS) reason = "The online server is full.";
    else if (!hosting && !room) reason = "No game with that code.";
    else if (!hosting && room.size > MAX_GUESTS) reason = "That game is full.";
    if (reason) return dismiss(ws, { t: "error", reason });
    if (hosting) rooms.set(code, (room = new Map()));
    while (!hosting && (id === HOST || room.has(id))) id = randomInt(2, 1_000_000_000);
    member = { ws, token: randomUUID(), queue: [], queued: 0, timer: null };
    room.set(id, member);
    ws.send(JSON.stringify({ t: "welcome", id, token: member.token }));
    if (!hosting) send(room.get(HOST), JSON.stringify({ t: "join", id }));
  }

  ws.on("message", (message, binary) => {
    if (rooms.get(code)?.get(id) !== member) return;
    if (binary) return forward(room, id, message);
    const text = message.toString();
    if (text === "ping") return ws.send("pong");
    let data;
    try { data = JSON.parse(text); } catch { return; }
    if (data.t === "bye") remove(code, id);
    else if (data.t === "kick" && id === HOST && data.id !== HOST) remove(code, data.id, false);
  });

  ws.on("close", () => {
    if (rooms.get(code)?.get(id) !== member || member.ws !== ws) return;
    member.ws = null;
    member.timer = setTimeout(() => remove(code, id), GRACE);
  });
}

const server = createServer((request, response) => {
  response.writeHead(200, { "Content-Type": "text/plain", "Cache-Control": "no-store" });
  response.end("Ledgefire relay");
});
const wss = new WebSocketServer({ server, maxPayload: 256 * 1024 });
wss.on("connection", (ws, request) => accept(ws, request.url));

// Tote Verbindungen (Funkloch) erkennen.
setInterval(() => {
  for (const ws of wss.clients) {
    if (!ws.alive) ws.terminate();
    else { ws.alive = false; ws.ping(); }
  }
}, HEARTBEAT).unref();

export default server;

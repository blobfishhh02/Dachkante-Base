// Relay fuer den Online-Mehrspieler von Ledgefire (Cloudflare Worker mit einem Durable Object je Raum).
// Er rechnet nichts vom Spiel, sondern reicht nur Pakete zwischen dem Host und seinen Gaesten weiter.
// Gegenstueck im Spiel: scripts/relay_peer.gd.
//
// Binaernachricht: beliebig viele Pakete hintereinander, je
//   int32 Gegenueber | uint8 Modus | uint8 Kanal | uint32 Laenge | Daten   (alles little-endian)
// Vom Spiel zum Relay ist "Gegenueber" das Ziel, vom Relay zum Spiel der Absender.
import { DurableObject } from "cloudflare:workers";

const HOST = 1;
const MAX_GUESTS = 5;            // einer mehr als noetig: den weist das Spiel selbst ab
const MAX_MESSAGE = 256 * 1024;
const HEADER = 10;

export default {
  async fetch(request, env) {
    const match = new URL(request.url).pathname.match(/^\/room\/([A-HJ-NP-Z2-9]{5})$/);
    if (!match) return new Response("Ledgefire relay");
    if (request.headers.get("Upgrade") !== "websocket") return new Response("WebSocket only", { status: 426 });
    return env.ROOMS.get(env.ROOMS.idFromName(match[1])).fetch(request);
  },
};

export class Room extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    // Lebenszeichen beantworten, ohne das Objekt dafuer zu wecken.
    ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("ping", "pong"));
  }

  // Alle, die noch dazugehoeren: Nummer -> Verbindung.
  members() {
    const map = new Map();
    for (const ws of this.ctx.getWebSockets()) {
      const id = ws.deserializeAttachment()?.id;
      if (id) map.set(id, ws);
    }
    return map;
  }

  async fetch(request) {
    const hosting = new URL(request.url).searchParams.has("host");
    const members = this.members();
    const [client, server] = Object.values(new WebSocketPair());
    this.ctx.acceptWebSocket(server);
    let reason = "";
    if (hosting && members.has(HOST)) reason = "That room code is taken. Try again.";
    else if (!hosting && !members.has(HOST)) reason = "No game with that code.";
    else if (!hosting && members.size > MAX_GUESTS) reason = "That game is full.";
    if (reason) {
      // Nicht selbst schliessen: Godot verwirft sonst die Begruendung. Ohne Nummer gehoert er nicht dazu,
      // und das Spiel legt nach der Meldung selbst auf.
      server.send(JSON.stringify({ t: "error", reason }));
    } else {
      let id = HOST;
      while (!hosting && (id === HOST || members.has(id))) id = 2 + Math.floor(Math.random() * 1e9);
      server.serializeAttachment({ id });
      server.send(JSON.stringify({ t: "welcome", id }));
      if (!hosting) members.get(HOST).send(JSON.stringify({ t: "join", id }));
    }
    return new Response(null, { status: 101, webSocket: client });
  }

  webSocketMessage(ws, message) {
    const id = ws.deserializeAttachment()?.id;
    if (!id) return;
    if (typeof message === "string") {
      // Nur der Host darf jemanden hinauswerfen.
      let data;
      try { data = JSON.parse(message); } catch { return; }
      if (id === HOST && data.t === "kick" && data.id !== HOST) {
        const guest = this.members().get(data.id);
        if (guest) this.drop(guest, "kicked");
      }
      return;
    }
    if (message.byteLength > MAX_MESSAGE) return this.drop(ws, "too big");
    const members = this.members();
    const view = new DataView(message);
    const outbox = new Map();       // Empfaenger -> Pakete
    for (let at = 0; at + HEADER <= message.byteLength;) {
      const target = view.getInt32(at, true);
      const end = at + HEADER + view.getUint32(at + 6, true);
      if (end > message.byteLength) break;
      const packet = new Uint8Array(message.slice(at, end));
      new DataView(packet.buffer).setInt32(0, id, true);
      // Gaeste erreichen nur den Host. Beim Host: 0 = alle, negativ = alle ausser diesem.
      const to = id !== HOST ? [HOST] : target > 0 ? [target] :
        [...members.keys()].filter((other) => other !== HOST && other !== -target);
      for (const other of to) {
        if (!outbox.has(other)) outbox.set(other, []);
        outbox.get(other).push(packet);
      }
      at = end;
    }
    for (const [other, packets] of outbox) {
      const joined = new Uint8Array(packets.reduce((sum, p) => sum + p.length, 0));
      let at = 0;
      for (const p of packets) { joined.set(p, at); at += p.length; }
      members.get(other)?.send(joined);
    }
  }

  webSocketClose(ws) {
    this.drop(ws, "closed");
  }

  webSocketError(ws) {
    this.drop(ws, "error");
  }

  // Jemanden aus dem Raum nehmen. Geht der Host, ist der Raum zu Ende.
  drop(ws, why) {
    const id = ws.deserializeAttachment()?.id;
    ws.serializeAttachment({ id: 0 });
    try { ws.close(1000, why); } catch { /* schon zu */ }
    if (!id) return;
    const members = this.members();
    if (id === HOST) {
      for (const guest of members.values()) this.drop(guest, "host left");
    } else {
      members.get(HOST)?.send(JSON.stringify({ t: "leave", id }));
    }
  }
}

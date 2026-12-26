# Ledgefire

A first-person parkour game with a grappling hook, wall runs, double jumps and a four-player
deathmatch. Built with Godot 4.8; the models are made with Blender 5.3.

![The sky islands](web/islands.jpg)

## Play in the browser (phones too)

The same build step also exports a browser version to `play/`; the website links to it. On phones and
tablets it shows touch controls (`scripts/touch.gd`): stick on the left, swipe to look, buttons on the
right. Multiplayer in the browser goes through the relay (see below). If the web
export fails, the downloads are still published and the reason is in `web-check.txt`.

## Download and updates

Every push to `main` makes Vercel run `ci/build.sh`: it exports the Windows and Linux (Kubuntu) versions and publishes
it together with the download page in `web/`. The game compares its own build with `version.json`
on that page at every start, downloads the new `Ledgefire.pck` if they differ and restarts
(`scripts/updater.gd`). Run from the project in Godot, the updater does nothing.

If Godot itself is upgraded, change `VERSION` in `ci/build.sh`; players then have to download the
game once more.

## Running from source

Open `project.godot` in Godot 4.8 and press F5.

## Maps

Pick **City** or **Sky Islands** in Practice and before hosting. In multiplayer the host's map is
used. City: `blender/section_01.py`, Sky Islands: `blender/section_02.py`, settings for both in
`scripts/maps.gd`.

## Controls (rebindable in Settings)

| Key | Action |
|---|---|
| WASD | Move |
| Shift | Walk |
| Space | Jump, double jump, jump off the rope |
| Left mouse | Swing |
| Right mouse | Zip to target |
| Ctrl | Slide, ground pound in the air |
| E | Dash |
| 1 / 2 / 3 / 4 | Hook / Desert Eagle / Sniper / Knife |
| Left / right mouse with a weapon | Shoot or slash / scope or heavy stab |
| Q (hold) | Swing while holding a weapon |
| R | Reload |
| F | Inspect weapon |
| Tab | Scoreboard |
| Backspace | Restart (single player) |
| Esc | Pause |

## Multiplayer (deathmatch, up to 4 players)

**Online (also phones and browsers):** one player clicks **Host Game** and tells the others the
five-character room code; they enter it and click **Join**. Browser and desktop players can play
together. The match runs on the host's device, so it stands still while the host has the game in the
background.

**Local network (desktop only):** one player clicks **Host Game**, the others enter the host's
address and click **Join**.
- Same PC (to try it out): start the game twice, address `127.0.0.1`.
- Same Wi-Fi: the address shown in the host's menu. Windows may ask for firewall access.
- Over the internet: the host forwards UDP port 24545, or everyone uses a VPN.

The host picks the round length (3, 5 or 10 minutes); whoever has the **most points** when the time
is up wins. A kill gives 100 points plus your current trick combo, with
bonuses for headshots, quickscopes, 360s and so on. Staying on the ground for 3.5 seconds without a
kill, or dying, loses the combo. The Desert Eagle needs two hits, the sniper one.

Enemies you can see have a colored outline; pick the color (or turn it off) under **Settings >
General**. Their name shows only while you have a clear line of sight.

## Online relay

`api/relay.js` is a Vercel Function that only passes WebSocket messages between the host and its
guests (`scripts/relay_peer.gd` is the other end). It is deployed with the website. Rooms live in
the memory of the running instance: with little traffic everyone reaches the same one, otherwise the
game retries. Vercel cuts connections after five minutes, so the game reconnects shortly before.

To run it locally, start `api/relay.js` with Node (it exports the server, so call `.listen(8787)`),
then start the game with `-- --relay=ws://127.0.0.1:8787`.

## Power-ups

Pink and cyan pads sit on the City rooftops and on the small stepping islands. Step on one to take
what floats above it; it recharges after 20 seconds and offers the next one.

- **X-Ray** (10 s): other players glow red through walls.
- **Silent Aim** (10 s or 2 kills): shots hit the enemy you can see, without aiming exactly.
- **Flight** (15 s): fly where you look, Space up, Ctrl down.

## Characters

`blender/characters.py` builds the player characters as one mesh on a skeleton with hands and fingers
(run `blender -b --python blender/characters.py`). `scripts/body_pose.gd` puts both hands on the
weapon with inverse kinematics, `scripts/avatar.gd` hangs the hit zones on the bones.

## Weapon skins

Skins 1 to 9 are color patterns for every weapon. After them each weapon has 25 skins with their own
model and effects: models in `blender/skins_*.py`, effects in `scripts/skins/`.

## Code

Code comments, node names and file names are in German.

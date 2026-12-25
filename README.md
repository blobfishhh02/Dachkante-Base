# Dachkante

Ein Parkour-Spiel in Ego-Perspektive: mit Greifhaken, Wallrun und Doppelsprung durch die Stadt.
Gebaut mit Godot 4.8, die Modelle mit Blender 5.3.

![Die Stadt](previews/1_uebersicht.png)

## Maps

Im Übungsmodus und vor dem Hosten wählt man zwischen **Stadt** und **Himmelsinseln** (schwebende
Inseln mit Ruinen, Stegen und Felsen zum Dranhängen; wer in die Wolken fällt, ist raus). Im
Mehrspieler gilt die Map des Hosts. Modell: `blender/section_02.py`, alles Weitere zur Map steht
in `scripts/maps.gd`.

## Starten

`project.godot` in Godot 4.8 öffnen und F5 drücken.

## Steuerung (in den Einstellungen änderbar)

| Taste | Aktion |
|---|---|
| WASD | Laufen |
| Shift | Gehen |
| Leertaste | Sprung, Doppelsprung, vom Seil abspringen |
| Linke Maustaste | Schwingen |
| Rechte Maustaste | Zip zum Ziel |
| Strg | Rutschen, in der Luft Stampfer |
| E | Dash |
| 1 / 2 / 3 / 4 | Haken / Desert Eagle / Sniper / Messer |
| Linke / rechte Maustaste mit Waffe | Schießen oder Stechen / Zielfernrohr oder starker Stich |
| Q (halten) | Schwingen, während man eine Waffe hält |
| R | Nachladen |
| F | Waffe ansehen |
| Tab | Punktestand |
| Rücktaste | Neustart (Einzelspieler) |
| Esc | Pause |

## Mehrspieler (Deathmatch, bis zu 4 Spieler)

Im Hauptmenü **Mehrspieler** wählen. Einer klickt **Spiel hosten**, die anderen tragen seine Adresse ein und klicken **Beitreten**.

- Gleicher PC (zum Ausprobieren): das Spiel zweimal starten, Adresse `127.0.0.1`.
- Gleiches WLAN: die Adresse, die im Menü beim Host steht. Windows fragt beim Hosten eventuell nach einer Firewall-Freigabe.
- Über das Internet: Der Host muss UDP-Port 24545 im Router weiterleiten, oder alle nutzen ein virtuelles Netzwerk (VPN).

Unter **Charakter** wählst du deine Figur (Astronaut, Hacker, Pinguin, Roboter, Ninja, Wissenschaftler). Die anderen sehen sie, du siehst ihre Arme.

Gewonnen hat, wer zuerst **5000 Punkte** hat. Ein Kill bringt 100 Punkte plus deine aktuelle Trick-Kombo (Trickpunkte mal Anzahl, höchstens ×10), Kopfschuss, Quickscope, 360 und Co. geben Zuschläge. Wer ohne Kill 3,5 Sekunden am Boden bleibt oder stirbt, verliert die Kombo. Treffer meldet jeder Rechner selbst, das ist für Runden unter Freunden gedacht.

## Modelle neu erzeugen

Die Stadt entsteht aus `blender/section_01.py`, der Arm aus `blender/hand.py`, zum Beispiel:

```
blender --background --factory-startup --python blender/section_01.py
```

# Läuft doch!

Ihr seid die Aushilfen auf der schlimmsten Kirmes Deutschlands. Schafft die Quote oder fliegt.

Chaotisches Koop-Spiel aus der Ego-Perspektive, gebaut mit Godot 4.8 und Blender. **Testversion.**

![Notaus ohne Bügel](bilder/3-notaus-ohne-buegel.jpg)

## Worum geht's

- Gäste ins Kettenkarussell setzen (oder stopfen), Bügel zu, Hebel hoch.
- Je schneller es dreht, desto mehr Geld. Dafür lockern sich Sitze und der Motor überhitzt.
- Lockere Sitze festschrauben, auch während der Fahrt am Sitz hängend.
- Bewusstlose Gäste kosten am Tagesende Strafe, wenn sie offen rumliegen. Es gibt Dixis.
- Ein Tag dauert 6 Minuten. Quote geschafft: nächster Tag. Sonst: gefeuert.

| | |
|---|---|
| ![Fahrt](bilder/2-fahrt.jpg) | ![Am Sitz hängen](bilder/7-am-sitz-haengen.jpg) |
| ![Motor überhitzt](bilder/8-motor-ueberhitzt.jpg) | ![Werkzeugbude](bilder/11-werkzeugbude.jpg) |

## Steuerung

| Taste | Aktion |
|---|---|
| WASD, Shift, Leertaste | laufen, rennen, springen / loslassen |
| E | benutzen, packen, abstellen |
| R | langsamer, Panzertape, zweite Aktion |
| Linksklick | werfen, Eimer auskippen |
| A / D am Sitz hängend | zum Nachbarsitz klettern |
| F, V, Esc | Taschenlampe, sprechen, Pause |

## Starten

1. [Godot 4.8](https://godotengine.org) öffnen, `project.godot` importieren.
2. F5 drücken.

EXE bauen: `godot --headless --path . --export-release Windows build/LaeuftDoch.exe` (Export-Vorlagen nötig, Ordner `build` vorher anlegen).

## Koop

- **Nur WLAN:** Der Host eröffnet das Spiel, die anderen geben seine IP ein (UDP-Port 24817).
- **Übers Internet:** per Raum-Code über einen Relay-Server. Dessen Adresse steht in `assets/server.json` und im Menü. Der Server selbst ist nicht in diesem Repo.

## Testen

`godot --headless --path . -- selftest` spielt die Mechanik automatisch durch.

## Aufbau

- `scripts/game.gd` Ablauf und Netzwerk, der Host entscheidet
- `scripts/carousel.gd` Karussell, Motor, Pult
- `scripts/actor.gd`, `ragdoll.gd`, `figure.gd` Gäste und Ragdolls
- `scripts/player.gd`, `hud.gd` Spieler und Anzeige
- `tools/toene.py` erzeugt einen Teil der Töne (läuft mit Blenders Python)

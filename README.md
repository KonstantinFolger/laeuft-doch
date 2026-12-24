# Läuft doch!

Ihr seid die Aushilfen auf der schlimmsten Kirmes Deutschlands. Schafft die Quote oder fliegt.

Chaotisches Koop-Spiel aus der Ego-Perspektive, gebaut mit Godot 4.8 und Blender. **Testversion.**

![Neuer Platz mit Drehwurm und Riesenrad](bilder/platz.png)

## Worum geht's

- Gäste ins Kettenkarussell setzen (oder stopfen), Bügel zu, Hebel hoch.
- Je schneller es dreht, desto mehr Geld. Dafür lockern sich Sitze und der Motor überhitzt. Riesenrad, Achterbahn und Geisterbahn fahren ebenfalls und haben eigene Pannen.
- Lockere Sitze festschrauben, auch während der Fahrt am Sitz hängend.
- Bewusstlose Gäste kosten am Tagesende Strafe, wenn sie offen rumliegen. Es gibt Dixis.
- Ein Tag dauert 6 Minuten. Quote geschafft: nächster Tag. Sonst: gefeuert.

| | |
|---|---|
| ![Achterbahn](bilder/achterbahn.png) | ![Acht Gasttypen](bilder/gaeste.png) |
| ![Steuerpult](bilder/pult.png) | ![Werkzeugbude](bilder/werkzeugbude.png) |

Echte Aufnahmen aus den Grafik-Etappen 3–5. Das danach überarbeitete HUD und die dezente Bodycam sind darin noch nicht enthalten.

## Steuerung

| Taste | Aktion |
|---|---|
| WASD, Shift, Leertaste | laufen, rennen, springen / loslassen |
| E | benutzen, packen, abstellen |
| R | langsamer, Panzertape, zweite Aktion |
| Linksklick | werfen, Eimer auskippen |
| A / D am Sitz hängend | zum Nachbarsitz klettern |
| F, V, Esc | Taschenlampe, sprechen, Pause |

## Kirmes am Hang / Dienstcarts

Neuer Rundkurs über Hügel, Wald, Bach und Schlamm. Ein Cart steht am Hauptplatz,
zwei am Betriebshof. Der Host entscheidet über Fahrzeuge und Ladung.

- **E** am Cart: einsteigen oder mitfahren; **WASD** lenkt/fährt, **Shift** bremst.
- **E / Leertaste** im Cart: aussteigen. Bei voller Fahrt kann man herausfliegen.
- Mit getragenem Gegenstand/Person die Ladefläche ansehen und **E** drücken.
  Ohne Ladung **E** an der Ladefläche zum Ausladen. Zu schnelle Kurven und Wurzeln
  können die Ladung abwerfen; im Schlamm kann der Cart festfahren.
- **E halten** am festgefahrenen oder umgekippten Cart: mit freien Händen schieben/aufrichten. Zu zweit schneller; nach Loslassen verliert man den Fortschritt. Schlamm mit kurzen Gasstößen statt dauerhaftem Vollgas durchfahren.
- Bernstein führt zum Hauptweg, Türkis zum Riesenrad, Violett durch den Wald, Orange auf riskante Abkürzungen. Die steile Hilde-Spur spart Zeit, die nasse Furt ist fahrbar.

- **Q** vom Fahrersitz oder neben einem freien Wagen aktiviert die Winde. Mit leeren Händen einen Baum oder großen Fels in bis zu 19 m Entfernung anvisieren, um den eigenen Wagen heranzuziehen. Einen zweiten Wagen anvisieren, um ihn zu bergen. Erneut **Q** löst das Seil. Bei blockiertem Zugweg schaltet die Winde ab.
- Die breite Lichterbrücke verbindet Drehwurm und Hof. Im Bach treiben auch Gäste und lose Ladung ein Stück flussabwärts. Die Strömung trägt dich ans Ufer, seitliches Steuern hilft.
- Für Koop müssen alle dieselbe Netzwerkversion verwenden (aktuell VERSION laut `scripts/game.gd`).

Die neuen Prüfungen laufen mit `-- routentest`, `-- bachtest` und `-- windentest`. Für die gemeinsame Bergungsprobe zuerst `-- talnethost` starten und in der zweiten Instanz `-- talnetjoin`.

Technische Tests: `-- maptest`, `-- carttest`, sowie in zwei Instanzen
`-- cartnethost` und `-- cartnetjoin`. Die visuelle Abnahme erfolgt auf einem Spieler-PC.

## Serviceaufträge

Pro Tag können zwei Ersatzteilkisten vom Betriebshof zu den im HUD benannten
Attraktionen gebracht werden. Sind beide früh abgeliefert, folgen bis zu zwei
freiwillige Zusatzaufträge (50 €; 10 € Staffelbonus bei zwei echten Trägern). Kiste mit E nehmen, auf den Cart laden, am Ziel
ausladen und am Service-Schild abgeben. Eine der ersten beiden Lieferungen bringt 75 € Zusatzgeld;
die Grundquote und das Fahrgeschäft bleiben gleich. Serviceziele wechseln zwischen
Geisterbahn, Achterbahn und Riesenrad. Im HUD steht auch, wer die Kiste trägt, ob sie auf einem Cart liegt oder am Hof abgeholt werden muss. `-- servicetest` prüft die Auftragstechnik, `-- dienstwegtest=1` und `=2` die echten Hilde-/Riesenrad-Lieferwege. Die zwei zusätzlichen Not-Dixis liegen
an der Hilde-Rampe und am Riesenrad. Freiwillige Kontrollgänge an laufenden
Nebenfahrgeschäften bringen 12 € und senken den Verschleiß. `-- logistiktest` und
`-- logistikhost` / `-- logistikjoin` prüfen die Erweiterungen.

## Starten

1. [Godot 4.8](https://godotengine.org) öffnen, `project.godot` importieren.
2. F5 drücken. Forward+ ist der Standard. Im Hauptmenü oder der Pause Grafikstufe und Bodycam wählen.

Die Stufe **Hoch** entspricht dem angestrebten Look der Fotoprobe. **Niedrig** schaltet Volumennebel, Spiegelrendering, Bodycam und den Großteil der Schatten ab.

EXE bauen: `godot --headless --path . --export-release Windows build/LaeuftDoch.exe` (Export-Vorlagen nötig, Ordner `build` vorher anlegen).

Der [Abnahmestand](ABNAHME.md) enthält bestätigte Schichtserien,
Exportpaket- und LAN-Prüfungen sowie die noch offenen Hardwaretests.

## Koop

- **Nur WLAN:** Der Host eröffnet das Spiel, die anderen geben seine IP ein (UDP-Port 24817).
- **Übers Internet:** per Raum-Code über einen Relay-Server. Dessen Adresse steht in `assets/server.json` und im Menü. Der Server selbst ist nicht in diesem Repo.

## Testen

`godot --headless --path . -- selftest` spielt die Mechanik automatisch durch.
Zusätzliche Grafikprüfungen: `oma-test`, `grafiktest`, `werkstatttest`, `parktest`, `uitest`.
Für eigene Kontrollbilder: `godot --path . -- shots=../spielbilder`.
Für Rendering-Zähler: `-- grafik-bilder=../grafikmessung` oder `-- park-bilder=../parkmessung`.
LAN-Koop: `-- nethost` und `-- netjoin` in zwei Instanzen. Für vier Instanzen `-- partyhost` und `-- partyjoin=1`, `=2`, `=3`. Drei-Instanzen-Wiederbeitritt: `-- reconnecthost` und `-- reconnectjoin=1`, `=2`. Teststand und Grenzen in `FORTSCHRITT.md` und `NACHTSCHICHT.md` (echte Solo-/2er-/3er-/4er-Schichten, GPU/Internet/Windows-Hardware nicht als getestet ausgegeben).

## Aufbau

- `scripts/game.gd` Ablauf und Netzwerk, der Host entscheidet
- `scripts/carousel.gd` Karussell, Motor, Pult
- `scripts/actor.gd`, `ragdoll.gd`, `figure.gd` Gäste und Ragdolls
- `scripts/player.gd`, `hud.gd` Spieler und Anzeige
- `tools/stiltest/`, `tools/figuren/`, `tools/kirmes/` reproduzierbare Blender-Modellquellen
- `tools/toene.py` erzeugt einen Teil der Töne (läuft mit Blenders Python)

### Grafik-Upgrade kontrollieren

Die neuen Oberflächen und die Beleuchtung sind Teil des Spiels, keine separate
Fotoszene. Die vier Grafikstufen bleiben umschaltbar. Niedrig nutzt vereinfachte
Fichten und weniger Oberflächendetail; Hoch/Ultra schalten lokale Schatten und
(Forward+) stellenweise Bodennebel hinzu. Die acht neuen Spielkameras lassen sich
mit `godot --path . -- look-bilder=./bilder-look` aufnehmen. `-- looktest` prüft
Materialzuweisung, Baum-LOD und Spiegelschichten.

### Grafik-PBR

Sechs CC0-PBR-Materialien von Poly Haven (Gras, Kiesweg, Matsch, Moosfels,
Kiefernrinde, verwittertes Holz); die Detailtexturen werden in Godot live
mit den bisherigen Weg-, Wasser- und Böschungsmasken gemischt. Hoch/Ultra
nutzt in der Nähe selbst modellierte dreidimensionale Nadelzweige,
detailliertere Felsen und abgerundete Holzbauteile; Mittel/Niedrig bleiben
bei der einfachen Geometrie. Die Kollisionen und Windenzugangspunkte sind
unverändert. Quellen und Lizenz stehen in `CREDITS.md`.

### Nebenfahrgeschäfte

Riesenrad, Wilde Hilde und Geisterbahn haben jeweils ein eigenes Pult (**E**
schneller, **R** langsamer). Automatisch einsteigende Gäste verdienen je nach
Tempo mehr oder weniger Fahrgeld; der Host rechnet Bewegung, Gäste, Verschleiß
und Geld. Bei zu hoher Belastung fliegen Gäste und echte greifbare Teile raus.
* Lose Sitze: E halten und Maus im Uhrzeigersinn kreisen. Am Knarzen loslassen;
  zu fest reißt die Schraube ab. Während der Fahrt Shift zum Festhalten.
* Riesenrad: E am Wartungsbock zieht den Bremshebel, W+E schiebt das Rad.
* Wilde Hilde: herausgefallenes Kettenteil einsammeln, einhängen und im Kreis spannen.
* Geisterbahn: R am Pult schaltet die Sicherung aus; Kabel farblich passend stecken.
  Falsche Zuordnung gibt einen Stromschlag und Rückwärtsgang.

Alle Reparaturen sind alleine möglich, gemeinsam geht es schneller. Panzertape,
Bratwurst, Kaugummi oder Dixi-Tür sind kurzlebiger Pfusch; schiefe Teile bleiben sichtbar.
Ausführliche Bedienung: [Werkstatt statt Minispiel](REPARATUR.md).
`-- reparaturtest`, `-- reparaturhost` / `-- reparaturjoin`, `-- fahrtest`,
`-- fahrhost` und `-- fahrjoin` testen die Mechaniken und LAN-Synchronisation.

### Gäste mit Macken

Die acht Gasttypen reagieren verschieden auf Wartezeit, Tempo, Übelkeit,
Körpergewicht und Ärger. Sprüche sind für Spieler in der Nähe sichtbar. Der
Anzugtyp kann Geld aus der Kasse klauen; packt ihn, bevor er verschwindet.
Touristen verlaufen sich und finden zurück, Junggesellen vertragen die
Fahrt und Wartezeit schlechter. Die Oma wird schneller sauer, der
Kraftsportler ist schwerer zu schleppen, der Metaller hält mehr aus.
`-- gasttest` sowie `-- gastnethost` / `-- gastnetjoin` prüfen die Mechaniken.

### Zufallsereignisse

Pro vollständigem Tag werden alle acht Ereignisse in wechselnder Reihenfolge
geplant: Stromausfall, TÜV, Junggesellenabschied, Wildschwein, Sturm,
Wartungsbonus, Tape-Kiste und Materialermüdung. Strom, TÜV und Tape haben
zusätzliche Interaktionspunkte. Alles entscheidet der Host. Die Sicherung
kann man am Betriebshof reparieren. Solo steht die Notsicherung am Drehwurm
sofort bereit, im Koop nach 12 Sekunden als Ausweichlösung. Das HUD empfiehlt
die voraussichtlich schnellere Sicherung (freie Aushilfe, Entfernung und
Freigabezeit). Beim TÜV nennt es den nächsten nicht transportierten K. O.
oder das Dixi-Ziel für den Träger. `-- eventtest` und `-- eventhost` /
`-- eventjoin` prüfen die Ereignisse und ihre Übertragung.

### Quatsch unter Freunden

Einen stehenden Mitspieler ansehen: **E** abklatschen, **R** packen,
**G** schubsen, **T** mit sichtbarem Panzertape kurz festsetzen. Tape kostet einen
Streifen, der Betroffene kann es mit **T** sofort abreißen (sonst nach fünf
Sekunden). Getragene Mitspieler lassen sich wie Gäste werfen, in die
Schubkarre und ins Karussell setzen; mit **Leertaste** können sie sich aus
dem freiwilligen Kurzzeit-Tragezustand befreien. Host prüft Reichweite,
Zustand und kurze Abklingzeit. `-- freundhost` / `-- freundjoin` prüfen
Abklatschen, Tape, Tragen, Schubkarre, Werfen und Schubsen im LAN.

### Nachtschicht: Fortschritt
Die Tagesquote passt sich der Teamgröße an. Die meisten Fahrgeschäfte müssen
bei kleinen Crews nacheinander bedient werden, also steigt ab Tag 3 das
Fahrgeld für Solo-, Zweier- und Dreiercrews; bei vier Aushilfen erst ab Tag 5.
Der Host legt die Zielquote vor jeder Schicht fest.

| Tag | Solo | 2 Spieler | 3 Spieler | 4 Spieler |
|---|---:|---:|---:|---:|
| 1 | 300 € | 400 € | 550 € | 650 € |
| 2 | 700 € | 800 € | 1.000 € | 1.100 € |
| 3 | 1.100 € | 1.225 € | 1.250 € | 1.275 € |
| 4 | 1.200 € | 1.450 € | 1.650 € | 1.850 € |
| 5 | 1.350 € | 1.600 € | 1.800 € | 2.000 € |

Anschließend +150 € pro Tag. Alle vier Crewgrößen haben die ersten fünf
Tage in vollständigen automatisierten Schichten mit echten Eingaben
gewonnen. Solo wurden außerdem sieben aufeinanderfolgende vollständige
Tage gewonnen; spätere Teamtage sind noch nicht ausgemessen. Nicht jede
chaotische Schicht ist garantiert machbar.
Billiggurte (95 €) und Schmierfett (140 €) sind dauerhafte, sichtbare
Upgrades bis zur Kündigung. Die Abrechnung zeigt Rücklagen, tatsächliche
Einnahmen jeder Nebenfahrt, Bonus, Geldbußen, Spielgeld und Auszeichnungen.

### Nachtschicht: Ton
Drehwurm, Riesenrad, Wilde Hilde, Geisterbahn, Buden, Hof und Eingang nutzen
die vorhandenen räumlichen Tonschleifen. Fahrgeschäfte und Carts reagieren akustisch
auf Tempo, der Bach ist räumlich hörbar. Deutsche Chef-Durchsagen werden
bei Schichtbeginn, Ereignissen und Feierabend vom Host ausgelöst, mit bewusst
blechener Roboterstimme. Push-to-talk mit V erfasst lokal nur während der Eingabe;
Bewegung und Nähe-Voice laufen im Koop gezielt über den Host.

### Nachtschicht: Einweisung und Einstellungen
Beim ersten Tag erscheinen kurze, zustandsabhängige Hinweise. F1 schaltet
sie an oder aus. Im Hauptmenü und der Pause lassen sich Musik, Effekte,
Sprachlautstärke, Maus, Sichtfeld und Kamerabewegung persistent einstellen.

Controller (Grundbelegung): linker Stick Bewegung, rechter Stick Blick,
A Sprung, X Benutzen, Y zweite Aktion, B Schubsen, LB Sprint/Bremse,
RB Werfen, Steuerkreuz Lampe/Winde/Tape/Sprechen, Start Pause.

### Spielprobe
`-- nachtprobe=600,20261224,2` spielt 600 Sekunden Spielzeit mit echten
Eingaben, ohne Teleports; der zweite Parameter ist der Zufallsseed und
der dritte die Zeitskalierung. `-- meshbudget` schätzt CPU-seitig sichtbare
Mesh-Dreiecke ab (keine GPU-Messung).

### Fiktives Kirmes-Glück
Hinter der Losbude steht der einarmige Bandit. Einsätze 10/25/50 € aus
der gemeinsamen **rein fiktiven Spielkasse**. Bei Klemmer draufhauen;
bei zu vielen Schlägen gibt's Alarm. Echte Walzen stoppen nacheinander; bei 777 leuchtet der Platz und Konfetti fliegt. Am Hütchentisch mit E starten,
einem Hütchen folgen, E wählen und bei Betrug G am Gast zum Schubsen.
Kurz vor Feierabend: J/N für den Münzwurf des Chefs. Automaten und
Hütchen dürfen netto nur die halbe Kasse leeren. Kein Echtgeld.

### Kirmesluft
Schachtel beim Drehwurm mit E nehmen, R entnimmt eine Kippe. R bei der
Kippe: anzünden oder ziehen; C schnippen, H einem nahen Kumpel im Blick
zustecken, E ablegen, Linksklick werfen. Kurz ruhige Reparaturhände,
danach Husten. Spielbrände mit Wassereimer löschen; TÜV-Strafe 20 €.

`-- nachttag=20261224,2` prüft einen ganzen Solotag mit echter Eingabe.
Für die Viererschicht: `-- nachtkooph=20261224,1` und drei lokale Instanzen
mit `-- nachtkoopj=20261224,1,1`, `...,2` und `...,3`. Der Host protokolliert
die tatsächlichen Tageseinnahmen, getrennt vom erfolgreichen Testablauf.

Mehrere echte Tage: `-- nachtserie=20261230,2,7` (Solo, Seed, Zeitfaktor, Zahl Tage, bis sieben).
Mehrspieler-Probe: `-- nachtcrew=20261225,1.25,4,0,4,1` für den Host und
dieselben Parameter mit Rolle 1, 2 und 3 für die Clients. Der letzte Parameter
1 wählt nur in dieser Dev-Probe eine andere Arbeitsteilung und echte Upgradekäufe;
0 oder weglassen nutzt die bisherige Bot-Strategie. Die normale Spielsteuerung
und das Host-Regelwerk sind identisch. Keine Positions- oder Geldinjektion im
gespielten Tageslauf. Wer gefeuert wird, beendet die Serie ehrlich vor Sollzahl.
Die Spielprobe prüft bei jedem Tagesende die Summe der echten Host-Abrechnung
und gibt deren SHA256 aus: alle LAN-Instanzen müssen dieselbe Abrechnung sehen.

Optionaler Quatsch-Tag für zwei Testinstanzen: `-- nachtcrew=20261225,1.5,2,0,1,2` (Host)
und `-- nachtcrew=20261225,1.5,2,1,1,2` (Client). Dev-Plan 2 spielt dieselbe
normale Schicht, nimmt sich Zeit für Abklatschen, Tape, Tragen/Selbstbefreiung,
Kirmesluft, Cartfahrt und die vorhandenen Spielgeldstände. Keine
Positions- oder Geldinjektion, kein Echtgeld. Die Quatschaktionen werden erst
bei tatsächlicher Bestätigung gezählt und der optionale Test meldet fehlende
Abdeckung ausdrücklich statt einen ungespielten Versuch als grün zu werten.
Die ersten beiden Pläne bleiben unverändert und die normalen Spieler sehen
keinen Dev-Schalter.

Die gezielten Automatentests laufen zusätzlich mit
`godot --headless --path . --script res://tools/kirmes/automat_test.gd`.

Aktuell: [Abnahme Reparaturen und Automat](ABNAHME-REPARATUR-AUTOMAT.md)
mit überprüften Crew-Schichten und bekannten Hardwaregrenzen.

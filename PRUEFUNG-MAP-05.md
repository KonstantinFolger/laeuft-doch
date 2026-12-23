# Läuft doch! · Prüfprotokoll map-05

Godot 4.8 stable mit Jolt auf Linux. Lokaler Branch weiter, Netzwerkversion 6. Das kumulative Bundle setzt den Commit 536b637d5b8e659df0c19a26745cb8b9db51e861 voraus. Kein Push. Der Stand von map-04 ist enthalten.

## Ergebnis

Der Headless-Import lief durch. 201 von 201 Einzelprüfungen in den unten aufgeführten Läufen waren erfolgreich. Der Testcode zählt einen zusammenhängenden Rasterlauf als eine Prüfung. Die LAN-Tests liefen paarweise in zwei lokalen Prozessen über 127.0.0.1. Die Abschaltmeldungen zu ObjectDB und weiterhin verwendeten Ressourcen treten auch nach bestandenen Prüfungen auf und sind nicht behoben.

Die bisherigen 116 Prüfungen wurden beibehalten, einschließlich der Dixi-Ziel- und Belegungsprüfung. Der neue Routentest folgt den Kurven mit Fahr- und Laufeingaben. Nur die jeweiligen Startpositionen werden vorgegeben. Im Cart wird mit Teilgas gefahren. Die acht Ausfahrten am Bach und acht Schleifwege verteilen sich auf vier Stellen und beide Ufer. Außerdem werden 27 feste Objekte am Sockel und 2360 Standorte per Strahl geprüft.

## Reproduktion

Im Projektordner zuerst `godot --headless --path . --import` aufrufen. Danach je Test `godot --headless --path . -- NAME`. Für routentest wurde `--fixed-fps 8 --quit-after 6000` vor dem Trennzeichen eingesetzt. Physik und Kollisionsformen entsprechen dem Spiel. Für die LAN-Paare zuerst den jeweiligen Host und anschließend den zugehörigen Client starten.

| Test | Bestanden |
|---|---:|
| selftest | 47 |
| maptest | 13 |
| carttest | 14 |
| servicetest | 7 |
| nethost | 11 |
| netjoin | 10 |
| cartnethost | 7 |
| cartnetjoin | 7 |
| routentest | 58 |
| bachtest | 6 |
| windentest | 7 |
| talnethost | 7 |
| talnetjoin | 7 |

## Grafik und Grenzen

Die acht mitgelieferten Bilder stammen aus map-04. Drei Serien zu je acht Ansichten wurden in Godot gerendert und betrachtet. In der letzten Serie lagen die Maxima der gemeldeten Primitive über alle Durchgänge bei 867.671 auf Hoch und 194.846 auf Niedrig. Gemessen wurde in OpenGL Compatibility mit llvmpipe bei 640 × 360, ohne eingeblendete Bedienoberfläche. Die Einzeldaten stehen in FORTSCHRITT-TAL.md. Beide geschützten Shader und die Funktion World._follow_camera wurden mit dem Basisstand verglichen und sind unverändert.

Keine FPS-Messung, kein Forward+ oder Vulkan auf echter GPU, kein Windows-Export, keine WAN- oder Relay-Verbindung und kein Drei- oder Vier-Spieler-Lauf. Die Kameraserien zeigen den Stand vor der Winde. Die Seilverbindung wurde über das Sichtbarkeitsflag und die Wirkung im Spiel geprüft. Es gab keine manuelle Komplettfahrt mit mehreren Menschen. Die Stichproben decken weder jeden Quadratmeter noch jede denkbare Kombination aus Beladung, Tempo, Unfall und Eingabe ab. Die Brücken sind feste Übergänge. Es gibt keine zusätzliche optionale Mechanik.

## Einzelprüfungen

### selftest

- Tag 1, Quote 300
- Pult: lever anvisierbar (lever)
- Pult: estop anvisierbar (estop)
- Pult: bars anvisierbar (bars)
- E am Hebel: Stufe 1
- R am Hebel: Stufe 0
- Gast gepackt
- Ragdoll haengt vor einem (0.04 m)
- Ziel mit Gast: stuff
- Gast sitzt
- Stufe 3 laeuft, Fahrgeld waechst (3.0 €)
- Bezahlt: Kasse 4
- Gast steigt aus
- Gast geht nach Hause
- Haengt am drehenden Sitz (Hoehe 1.8 m)
- Sitz waehrend der Fahrt repariert
- Zum Nachbarsitz geklettert (5)
- Losgelassen und geflogen
- Steht wieder
- Sitz vom Boden greifbar je Stufe: { 2: true, 3: true, 4: true, 5: true }
- Sitz 7 abgerissen, Gast fliegt
- Gast bewusstlos, 27 m geflogen, Hoehe 0.35
- Ragdoll haelt zusammen (0.98 m)
- Wird gezaehlt: 1
- Bewusstlosen gepackt
- Schleifen ist langsam (1.4 m/s)
- Freier Schleifweg zum Dixi: 24 Wegpunkte
- Ziel Dixi: dixi
- Im Dixi verschwunden
- Sitz haengt wieder, noch locker
- Panzertape drauf, noch 1
- Regler klemmt
- Wasser hilft (Hitze 0.31)
- Notaus ohne Buegel: 4 von 4 fliegen, steht nach 1 s: true
- liegt k. o.
- Wasser weckt auf
- Eingekauft, Kasse 590, Stufen bis 7
- Bewusstloser in der Schubkarre
- Ladung faehrt mit (1.7 m)
- Rennen kippt die Karre
- Sitz haut einen um
- Wuetender Gast schubst
- Pfuetze liegt da
- Tag geschafft: Kasse 480
- Tag 2, Quote 700, Turbo bleibt
- Gefeuert
- Neustart bei Tag 1 ohne Upgrades

### maptest

- Drehwurm und Hauptplatz unverändert
- Hügel +12 m, Wald +2 m, Senke -2 m
- Fünf befahrbare Verbindungen
- Riesenrad verlegt
- Schienenpfad angehoben
- Bodenkollision bei (-54.0, -5.0)
- Bodenkollision bei (42.0, -67.0)
- Bodenkollision bei (-39.0, -70.0)
- Bodenkollision bei (62.0, 6.0)
- Bodenkollision bei (8.0, -30.0)
- Bodenkollision bei (-21.0, -43.0)
- Tiefland und neue Außenbereiche erreichbar
- Spiegelungsschicht bleibt separat

### carttest

- Drei Carts im Spiel
- Cart-Räder liegen auf dem Gelände
- Server lehnt entferntes Einsteigen ab
- Einsteigen: Host ist Fahrer
- WASD fährt sichtbaren Cart
- Bremse hält an
- Aussteigen frei neben Cart
- Eimer sichtbar auf Ladefläche
- Ladung abnehmen
- Bewusstlosen transportieren
- Ladungsverlust
- Schlamm verursacht Festfahren
- Aus Schlamm geschoben
- Umkippen wirft Fahrer heraus

### servicetest

- Auftrag und Kiste beim Betriebshof
- Servicekiste passt auf Cart
- Kiste wieder aufgenommen
- Fernauslieferung zurückgewiesen
- Lieferung zahlt einmalig 75 €
- Nächster Auftrag an anderer Attraktion
- Keine Doppelzahlung

### nethost

- HOST: Mitspieler da
- HOST: Besucher ist Oma-Rig
- HOST: Gast packt Besucher
- HOST: Besucher sitzt
- HOST: Mitspieler haengt am Karussell
- HOST: Mitspieler fliegt als Ragdoll
- HOST: Mitspieler liegt k. o.
- HOST: traegt den Mitspieler
- HOST: Mitspieler ins Karussell gesetzt
- HOST: Sprachpakete gehoert
- HOST: Abmeldung erkannt

### netjoin

- GAST: verbunden, 2 Spieler
- GAST: sieht Besucher
- GAST: identisches Oma-Rig lokal
- GAST: Besucher haengt an der Hand (1.4 m)
- GAST: Besucher sitzt auch hier
- GAST: Karussell dreht auch hier (1.30)
- GAST: haengt
- GAST: fliegt
- GAST: wurde ins Karussell gesetzt
- GAST: im Sitz aufgewacht

### cartnethost

- CART HOST: Client verbunden
- CART HOST: Client als Fahrer
- CART HOST: Mitfahrer
- CART HOST: Fahrer-Eingabe bewegt Cart
- CART HOST: Fernausstieg
- CART HOST: frei nach Ausstieg
- SERVICE HOST: Lieferung vom Client verbucht

### cartnetjoin

- CART GAST: verbunden
- CART GAST: Fahrersitz bestätigt
- CART GAST: Host sitzt mit
- CART GAST: Hostposition repliziert
- CART GAST: Ausstieg
- SERVICE GAST: Auftrag repliziert
- SERVICE GAST: Auszahlung repliziert

### routentest

- Raster mit 2360 Strahlen, fehlende Treffer 0
- Auflage 28, Abstand -0.00 m
- Auflage 29, Abstand -0.00 m
- Auflage 30, Abstand -0.00 m
- Auflage 31, Abstand 0.00 m
- Auflage 32, Abstand -0.00 m
- Auflage 33, Abstand -0.00 m
- Auflage 34, Abstand 0.00 m
- Auflage 35, Abstand 0.00 m
- Auflage 36, Abstand 0.00 m
- Auflage 37, Abstand 0.00 m
- Auflage 38, Abstand -0.00 m
- Auflage 39, Abstand -0.00 m
- Auflage 40, Abstand 0.00 m
- Auflage 41, Abstand 0.00 m
- Auflage 42, Abstand -0.00 m
- Auflage 43, Abstand 0.00 m
- Auflage 44, Abstand 0.00 m
- Auflage 45, Abstand -0.00 m
- Auflage 46, Abstand 0.00 m
- Auflage 47, Abstand -0.00 m
- Auflage 63, Abstand 0.00 m
- Auflage 64, Abstand 0.00 m
- Auflage 65, Abstand -0.00 m
- Auflage 66, Abstand -0.00 m
- Auflage 67, Abstand -0.00 m
- Auflage 93, Abstand 0.00 m
- Auflage 94, Abstand -0.00 m
- Solo-Cart Straße 0
- Solo-Cart Straße 1
- Solo-Cart Straße 2
- Solo-Cart Straße 3
- Solo-Cart Straße 4
- Straße zu Fuß 0
- Straße zu Fuß 1
- Straße zu Fuß 2
- Straße zu Fuß 3
- Straße zu Fuß 4
- Fußweg 0
- Fußweg 1
- Fußweg 2
- Fußweg 3
- Cart vom Bach -78 / -1
- Gast vom Bach -78 / -1
- Cart vom Bach -78 / 1
- Gast vom Bach -78 / 1
- Cart vom Bach -49 / -1
- Gast vom Bach -49 / -1
- Cart vom Bach -49 / 1
- Gast vom Bach -49 / 1
- Cart vom Bach -20 / -1
- Gast vom Bach -20 / -1
- Cart vom Bach -20 / 1
- Gast vom Bach -20 / 1
- Cart vom Bach 7 / -1
- Gast vom Bach 7 / -1
- Cart vom Bach 7 / 1
- Gast vom Bach 7 / 1

### bachtest

- Spieler treibt nass bachabwärts
- Gast und Lieferkiste treiben
- Spieler wieder an Land
- Bewusstloser am Ufer
- Kiste am Ufer
- Keine Strömung auf dem Steg

### windentest

- Fernbedienung aus der Ferne abgelehnt
- Taste Q verbindet den Baum
- Eigenbergung und automatisches Lösen
- Fels zieht Wagen vom Stand
- Abbruch am Fels
- Zweiter Cart wird geborgen
- Selbstverbindung und ungültiger Haken abgewiesen

### talnethost

- Tal Host verbunden
- Host erkennt Client im Wasser
- Client am Ufer auf dem Host
- Gast und Ladung auf dem Host
- Unberechtigte Winde blieb aus
- Client darf lokale Winde nutzen
- Host sieht Bergung

### talnetjoin

- Tal Client verbunden
- Client erhält Strömung vom Host
- Client erreicht Ufer
- Gast und Ladung repliziert
- Fremde Fernbedienung abgelehnt
- Seil auf dem Client sichtbar
- Bergung am Client repliziert

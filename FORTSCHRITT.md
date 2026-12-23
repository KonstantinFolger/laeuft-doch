# Grafik-Überarbeitung · Fortschritt

Maßstab: freigegebener Stiltest `4877fa2` auf `origin/main` (`d00ca93`).
Branch `grafik`. Keine Änderung von Regeln, Preisen, Steuerung oder Netzwerkpaketen.
Lokale Commits und verifizierte Bundles; keine Veröffentlichung.

## Etappen

- [x] 1. Oma im echten Spiel: gewichtetes Skelett, alle zehn Posen, typbezogene Ragdoll.
  Import, Figurentest, Spiel-Selbsttest, LAN-Koop und vier sichtgeprüfte Spielaufnahmen grün.
- [x] 2. Licht, Himmel, Boden, Grafikstufen, Karussell (Forward+ Standard).
- [x] 3. Arbeitsplatz, Gegenstände, Ego-Hände.
- [x] 4. Acht Gast-Typen, vier Aushilfen, Gesichter, Ragdolls aller Typen (Tests grün, Bilder angesehen).
- [x] 5. Alle Buden, Riesenrad, Achterbahn, Geisterbahn, Umgebung.
- [x] 6. Effekte, HUD, Menüs; UI-Test 9/9, Selbsttest 47/47.
- [x] 7. Aufräumen, neue README-Bilder und Abschlussprüfungen. Windows-Export versucht; lokale Vorlagen fehlen.

## Inventar

### Karussell
- [x] Drehwurm mit Mast, Kranz, Ketten, zwölf Sitzen und Nummern bei Originalmaßen.
- [x] Bügel offen/zu, rotes Warnlicht, Tape-Reparatur.
- [x] Fehlender Sitz mit gerissenen Ketten; Fahrt-/Strom-Lauflichter.

### Arbeitsplatz und Gegenstände
- [x] Steuerpult (Tempo, Notaus, Bügelschalter, Anzeigen), Motor (Hitze, Glut, Rauch).
- [x] Wasserfass, drei Dixis (Tür, Belegung 0–2), Werkzeugbude und Preise aus SHOP.
- [x] Eimer leer/voll, Schubkarre leer/beladen, abgerissener Sitz, Panzertape-Modell/visuelle Reparatur.
- [x] Ego-Hände mit Fingern, Schraubenschlüssel, sichtbare getragene Dinge.

### Figuren
- [x] Oma aus der gemeinsamen Stiltest-Geometrie als echte Gastfigur mit 10 gewichteten Knochen und 5 Materialflächen.
- [x] Kraftsportler und Tourist als echte Spielfiguren plus Anzugtyp, Metaller, Junggeselle, Riesin und Maskottchen.
- [x] 26 Gäste aus Index mit unterschiedlichen Farben und Accessoires; vier Aushilfen mit Warnwesten.
- [x] Alle zehn Posen im Oma-Rig: WALK, SIT, FLY, WORK, STIFF, LIMP, CHEER, HANDS_UP, SLUMP, CARRY.
- [x] Posen und typbezogene Ragdolls für alle weiteren Typen; Gesichter normal, Angst, schlecht, wütend, K. o.
- [x] Oma-Ragdoll: 10 Körper, Handtasche am Unterarm, Gesamtmasse wie Bestand; kleinster und größter Gast im Figurentest.
- [x] Kleinste/breiteste Variante im Figurentest gezogen und Ragdoll zurückgesetzt; der Spiel-Selbsttest umfasst Oma, Kraftsportler und weitere Typen in den Interaktionen.

### Platz, Umgebung
- [x] Kasse, Bratwurst, Losbude, Glühwein, Zuckerwatte, Mandeln, Crêpes, Schießbude.
- [x] Geisterbahn, Riesenrad/Gondeln, Achterbahn Wilde Hilde mit Schienen, Stützen, Station, Wagen.
- [x] Wohnwagen, Betreiberauto, TÜV, Tor, Schilder, Zäune, Bänke und Kleinteile.
- [x] Boden/Pfützen, Himmel, Mond, Wald, Lichterketten, Wimpel, Straßenlampen.
- [x] Gemeinsames Licht statt überlagerter statischer und dynamischer Beleuchtung.
- [x] Niedrig/Mittel/Hoch/Ultra, sofort umschaltbar und gespeichert; Spiegelmasken für Hand/eigene Figur.
- [x] Draw Calls, Dreiecke und Lichtanzahl im Spiel dokumentiert; reale FPS nur am Nutzer-PC.

### Effekte, Anzeige und Aufräumen
- [x] Rauch, Funken, Wasser, Kotze, Pfützen, Regen, kaputte Lampe.
- [x] Dezente und abschaltbare Bodycam; Hauptmenü, Pause, HUD, Tagesabrechnung. HUD-Geometrie und Schalter technisch geprüft, visuelle Abnahme am Nutzer-PC.
- [x] Alle alten/verwaisten Grafikmodelle und Vorgänger-Reste nach Referenzprüfung entfernen; README-Bilder durch vorhandene neue Spielaufnahmen ersetzen.
- [x] Abschluss-Selbsttest 47/47 und LAN-Koop 21/21.
- [ ] Windows-Export und Start auf Windows (fehlende Export-Vorlagen); visuelle Abnahme am Nutzer-PC.

## Tests / bekannte Grenzen
- Etappe 1: GLB-Skinning mit zehn Gelenken, fünf Materialien und Vertexfarben.
  Die eigene Aushilfe verwendet bis Etappe 4 den bisherigen Aufbau; ihre Spiegel- und Handlayer bleiben unverändert.
- Die Fotoprobe bleibt unverändert. Gemeinsame Blender-Geometrie liefert sowohl die freigegebene Fotopose als auch die spielbare Oma.
- Alter Platz und alte Lichtführung bleiben bis Etappe 2 bewusst sichtbar. Figuren werden vom vorhandenen dynamischen Licht getroffen.
- Kein neues Netzwerkfeld oder Versionswechsel: alle Gäste nutzen lokal denselben Typ und die bestehende, indexbasierte Skalierung.

- Teststand Etappe 1: Selbsttest 46 OK, Oma-Test 26 OK (10 Posen sowie Ragdoll kleinster/größter Skalierung), Koop Host 11 OK, Join 10 OK. Jeweils ALLES OK. Das ist LAN/Loopback, nicht Internet oder echtes Mikrofon.
- Alle drei Standmodelle aus der Fotoprobe wurden aus der gemeinsamen Quelle erneut erzeugt und sind bytegleich zum freigegebenen Stand.
- Grafikmetrik Oma: ein skinned Mesh, 10 Knochen, fünf Oberflächen/Materialflächen statt 21. Kein Leistungsbenchmark auf einer realen GPU.

- Teststand Etappe 2: Import grün; Grafiktest 12 OK (vier Stufen, alte Anker, Bügel, Tape, gerissene Ketten, Spiegelmasken); Spiel-Selbsttest 46 OK. Echte Forward+-Bilder und Rendering-Metriken werden gerade erzeugt.
- Alte Parkteile werden jetzt ohne gebackene Lichtverstärkung beleuchtet; der Mast ist aus dem alten Parkmesh ausgeschnitten. Neue Bauteile nutzen die freigegebenen Modellierquellen. Die Schaukeln behalten die Originalhöhe und den Originalanker; der Sitz ist auf -5,10 m relativ zum Aufhängepunkt angepasst. Keine Änderungen an `game.gd`, Netzwerkformat oder Park-Kollisionen.
- Vier gespeicherte Stufen schalten Beleuchtungs-/Spiegeleffekte und Auflösung um. Reale Low-End-FPS weiterhin offen. Der Spielrenderer ist Forward+; Mobile als optionaler Startparameter ist nicht die Standardansicht.

- Teststand Etappe 3: Import erfolgreich, Werkstatttest 12 OK und Spiel-Selbsttest 46 OK. Echte Türen öffnen und schließen aus vorhandener Belegung, Bedienpunkte unverändert, Handlayer separat und Werkzeug beim Tragen verborgen. Keine neue Handlungsregel und kein Netzwerkfeld. Die Bildkontrolle folgt nach der auf Software-Vulkan laufenden Forward+-Probe.
- Neue Modellquellen: `tools/kirmes/arbeitsplatz.py`; der Werkzeugladen wird aus der gemeinsamen Stiltest-Quelle geladen. Alte Pult- und Werkzeugbudendreiecke sind aus dem Parkmesh ausgeschnitten, die Kollisionen unverändert.

- Visuelle Kontrolle Etappe 2: vier echte Forward+-Screenshots (640×360 Software-Vulkan) einschließlich Hoch und Niedrig erfolgreich; Drehwurm und Beleuchtung sichtbar, alter HUD/Bodycam noch wie vorgesehen bis Etappe 6. Erste Messung während Fahrt: Hoch 1626 Draw Calls, 2.120.316 Primitives, 36 sichtbare Lichter, 4 Schattenlichter; Niedrig 235 Draw Calls, 299.222 Primitives, 36 Lichter, 0 Schattenlichter. Das sind einzelne Frame-Zähler, keine FPS-Messung, die Kameraperspektive ist ähnlich aber Fahrtzustand variiert. Der erste größere Forward+-Lauf lief ins Zeitlimit; die kleinere reale Auflösung funktionierte.
- Visuelle Kontrolle Etappe 3: fünf echte Mobile-Spielbilder erstellt und angesehen. Dixi-Schilder nach außen gesetzt, Schlüssel verkleinert und tatsächliches Prop-Modell lokal im Hand-Layer dargestellt, statt eine zusätzliche Physikinstanz anzulegen. Werkstatttest erneut 12 OK; bei losgelassenen Dingen wird der vorherige Weltlayer wiederhergestellt.
- Etappe 4: acht Gäste-Rigs und Aushilfen-Rig aus gemeinsamem Blender-Baukasten, jeweils 10 Körperknochen und 3 skalierbare Gesichtsknochen. Gästematerialien höchstens fünf Flächen; Warnweste/Helm der Aushilfe separat eingefärbt. Spielerfarben aus der sortierten bestehenden Peer-Liste, Gast-Typ und Variante aus Index. Kein Paketformat und kein `VERSION`-Wechsel. Der bestehende Kotze-Effekt steuert lokal den Gesichtsausdruck des nächstliegenden Sitzgasts.
- Etappe 4 Tests: Import erfolgreich, Figurentest 141 OK (alle 8×10 Posen, 8×5 Gesichter, typbezogene Ragdolls und je zehn Körper; Grenzmaße gezogen), Werkstatttest 12 OK, Spiel-Selbsttest 46 OK, LAN-Koop Host 11 OK / Client 10 OK. Zwei echte Spielszenen der Figuren erstellt und angesehen. Vier Spieler gleichzeitig im Internet, Mikrofon und reale GPU-FPS nicht belegt.

- Etappe 5: neuer Park aus dem maßgeblichen Kollisionsdatensatz, 208 instanzierte Fichten, individuelle Verkaufsfenster und Produkte, neue Rad-/Gondel-/Wagen-/Tor-/Bolzenmodelle. Kollisionskörper und Schienenpfad unverändert. Sieben Parktests grün; fünf echte Mobile-Spielbilder erstellt und angesehen. Budenbeleuchtung ergänzt. Der bisherige Dixi-Selbsttest scheiterte zweimal auf dem direkten Schleifweg; der Test erhält einen kollisionsgeprüften Weg, die eigentlichen Dixi-Prüfungen bleiben unverändert. Der Nutzer prüft ab jetzt die Optik auf seinem PC; keine zusätzlichen aufwendigen Renderläufe.

- Etappe 5: nach kollisionsgeprüftem Schleifweg Selbsttest **47 OK** (zusätzliche Wegprüfung, alle ursprünglichen Prüfungen erhalten). Mobile-Einzelframes am Drehwurm und Eingang: 129/174 Draw Calls, 2.337.248/3.705.974 Primitives, 39 Lichter, 1 Schattenlicht. Danach 8 Budenlichter ergänzt. Kein FPS-Test; abschließende aktuelle Metriken können am Nutzer-PC mit `-- park-bilder=<Ordner>` erfasst werden.
- Etappe 6: dezenter optionaler Bodycam-Filter (auf Niedrig ganz aus), Kasse/Uhr als kleine Karte links oben, Bedienhinweise unten. Kirmesfarben in Menü, Pause und Abrechnung. Pfützen mit geschwungenem Rand, neue Spritzer, Rauchverlauf, Funken und Regenmenge nach Grafikstufe. UI-Test 9 OK, Gespräch über Bildabnahme am Nutzer-PC.

- Etappe 6: Selbsttest 47/47, UI-Test 9/9, Import erfolgreich. Das bekannte ObjectDB-Leck beim Beenden kann weiterhin vereinzelt auftreten.
- Etappe 7: 14 historische GLB-Dateien, sieben Texturen und sieben historische Shader, ungenutzte Vorgänger-Audiodateien sowie das nicht mehr funktionsfähige Vorher-Skript entfernt. Aktuelle Skript-/Szenenreferenzen geprüft; der historische Vorher-Look bleibt in Commit 4877fa2 verfügbar. README verwendet echte vorhandene Spielbilder der Etappen 3–5; neue Aufnahme aller Bereiche über `-- shots=<Ordner>`. Keine neuen aufwendigen Renderläufe nach Nutzeranweisung.

## Abschluss, offene Abnahme

- Frischer Godot-4.8-Import und Selbsttest 47/47: erfolgreich. Parktest 7/7; LAN-Host 11/11 und LAN-Client 10/10 erfolgreich. Netzwerkpakete und VERSION blieben unverändert.
- Windows-Export versucht: nicht möglich, weil die Export-Vorlagen für Godot 4.8 fehlen (windows_debug_x86_64.exe / windows_release_x86_64.exe). Keine Netzwerksperre umgangen. Auf einem Windows-PC die passenden Export-Vorlagen installieren und den bestehenden Windows-Preset verwenden. Kein EXE-Start verifiziert.
- Die finale visuelle Abnahme, tatsächliche FPS auf einer GPU, ein Spiel mit drei bis vier echten PCs übers Internet, echte Mikrofone, Wiederverbindung und die längere manuelle Ragdoll-/Kollisionsprüfung sind offen. Keine fertige Windows-EXE und kein Video behauptet. Auf Wunsch des Nutzers keine weiteren aufwendigen Renderläufe.
- Kein Push und keine Veröffentlichung. Alle neuen Modelle sind mit den Generatoren im Repo reproduzierbar; keine Datei über 100 MB.

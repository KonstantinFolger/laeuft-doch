# Bildquellen · Stiltest

Der historische Vorher-Vergleich (Commit 4877fa2) verwendete die bereits im Projekt enthaltenen Modelle und Materialien. Die aktive Spielwelt nutzt die neuen Eigenproduktionen. Die Nutzungsrechte des Bestands bleiben
unberührt. Es werden keine fremden Bilder, Schriften oder Modelle mitgeliefert.

Für Lichtführung und Lesbarkeit wurden die Screenshots auf den offiziellen
Steam-Seiten von [R.E.P.O.](https://store.steampowered.com/app/3241660/)
und [How to Fish](https://store.steampowered.com/app/4001890/) angesehen.
Kein Material daraus ist Bestandteil der Szenen oder der Generatoren.

## Eigene Arbeiten

Die Modelle unter `stiltest/modelle/`, die eigenen Blockbuchstaben und die
Shader für Himmel, Stoff, Holz und Asphalt wurden für „Läuft doch!“ neu erstellt.
Die Blender-Quellen liegen unter `tools/stiltest/`. Die Oberflächen nutzen
selbst gesetzte Materialwerte und berechnete Muster. Preise und Ziffern im Test
zeichnet Godot mit seiner eingebauten Standardschrift.

**Lizenz** · Eigenproduktion für dieses Projekt. Die neuen Bestandteile
können im Spiel verwendet und bearbeitet werden. Keine zusätzliche
Drittlizenz. Für den Bestand wird hier keine neue Lizenz erteilt.

## Spielbare Oma (Grafik-Etappe 1)

Eigenproduktion aus derselben Modellierquelle wie der freigegebene Stiltest.
Gewichtetes Blender-Skelett, Vertexfarben und das GLB werden mit
`tools/figuren/oma_rig.py` erzeugt. Die statischen Stiltest-Modelle bleiben bytegleich.

## Drehwurm und Licht (Grafik-Etappe 2)

Originale freigegebene Geometrie, gemeinsam genutzt aus `assets/models/kirmes/`.
Die spielmaßgerechten Sitzvarianten und die gerissenen Ketten sind Eigenproduktion
in `tools/stiltest/karussell.py`. Der Himmel, Boden und Materialrauschen liegen
in `shaders/kirmes/`, von Foto- und Spielszene gemeinsam verwendet.

## Arbeitsplatz und Werkzeuge (Grafik-Etappe 3)

Alle neuen Arbeitsplatz-, Sanitär-, Werkzeug- und Ego-Handmodelle wurden
für dieses Projekt mit `tools/kirmes/arbeitsplatz.py` erzeugt. Die Werkzeugbude
verwendet unverändert den freigegebenen Blender-Baukasten und die Originalpreise
aus dem Spiel. Keine fremden Modelle oder Markenlogos.

## Gäste und Aushilfen (Grafik-Etappe 4)

Eigenproduktion: Oma, Kraftsportler und Tourist verwenden die gemeinsamen
Modellierquellen des freigegebenen Stiltests. Die zusätzlichen Gäste und
Aushilfen sind aus `tools/figuren/varianten.py` und `rig_baukasten.py`
regenerierbar. Anatomische Profile werden beim Export mit erzeugt.
Vertexfarben, Gesichtsgewichte und die Zeichenformen sind selbst erstellt.

## Platz und Fahrgeschäfte (Grafik-Etappe 5)

Selbst modelliert mit `tools/kirmes/park.py` aus den vorhandenen Spielmaßen
in `assets/park.json`: Verkaufsbuden und Waren, Geisterbahn, Wilde Hilde,
Riesenrad, Gondeln, Betreiberfahrzeuge, Zäune, Kleinteile und Fichten.
Alle Modelle und Materialien sind Eigenproduktion.

## Anzeige und Effekte

Eigene Godot-Oberfläche, prozedurale Partikel, Licht und Pfützen; keine zusätzlichen Fremdassets. Die Anzeige nutzt Systemschriften mit Godot-Fallback.

## Map 2.0 und Dienstcarts

Gelände und Wege sind aus eigener prozeduraler Geometrie, das Cart-Modell aus `tools/kirmes/cart.py` reproduzierbar. Keine Fremdassets.

## Bachtal

Felsformen, Holz, Bewuchs, Geländer und Winde entstehen im Spiel aus den Geometriefunktionen in `scripts/ufer.gd`, `scripts/world.gd` und `scripts/dienstcart.gd`. Die beiden Materialkarten erzeugt `tools/kirmes/boden.py` mit NumPy und Pillow. Die Blender-Quelle für das in Abschnitte aufgeteilte Parkmodell ist `tools/kirmes/park.py`. Alle neuen Grafiken und Materialien sind eigene Arbeit.

## Grafik-Upgrade

Die gemalte Geisterbahnfront (`assets/grafik/geisterfassade.svg`), die
reproduzierbaren Materialkarten aus `tools/kirmes/oberflaechen.py`,
Nadelbaum- und Felsgeometrie, Laternen und alle neuen Shader sind Eigenproduktion.
Keine Fremdmodelle, Texturen, Markenlogos oder fremde Figuren.

## Fotografische PBR-Materialien (Grafik-PBR)

CC0-1.0, Poly Haven, 1K-Diffuse-, OpenGL-Normal- und Rauheitskarten.
Die externen Dateien sind ausschließlich Texturen, keine fremden Spielmodelle.
- [Sparse Grass](https://polyhaven.com/a/sparse_grass)
- [Forest Ground 04](https://polyhaven.com/a/forest_ground_04)
- [Mud Forest](https://polyhaven.com/a/mud_forest)
- [Mossy Rock](https://polyhaven.com/a/mossy_rock)
- [Pine Bark](https://polyhaven.com/a/pine_bark)
- [Weathered Planks](https://polyhaven.com/a/weathered_planks)

Lizenz: <https://polyhaven.com/license>. Quelle, konkrete Original-URLs und
MD5-Prüfsummen stehen in `assets/grafik/pbr/QUELLEN.json`. Die RGB-Normaldaten
werden als RG plus Rauheit im B-Kanal gepackt (`tools/kirmes/polyhaven_materialien.py`).

## Nachtschicht: Wald

Blattwerk, Grashalme, Ufer-Schaum, runde Lichter und Glühwürmchen sind neu
selbst erzeugte Geometrie und Shader (`scripts/ufer.gd`, `scripts/world.gd`,
`scripts/gelande.gd`, `shaders/kirmes/gluehwuermchen.gdshader`).

## Nachtschicht: Orte

Eigenproduktion: Szenendekor, Werbe- und Hinweistafeln, Wartungskisten,
Fässer, Reifen und Fluter werden prozedural in `scripts/zonenbild.gd` erstellt.

## Nachtschicht: Nebenfahrten

Zusätzlicher Spukwagen, Bedienpulte und physische Ersatzteile aus eigenen
Godot-Meshes (`scripts/nebenfahrten.gd`, `scripts/prop.gd`). Die vorhandenen
Gondeln und Achterbahnwagen werden weiterverwendet.

## Nachtschicht: Ereignisse

Wildschwein, Hauptsicherung, Tape-Kiste und Prüferdarstellung aus eigener
Godot-Geometrie und vorhandenen eigenen Figuren, keine Fremdmodelle.

## Nachtschicht: Mitspielerquatsch

Eigene Tape-Bänder aus Godot-Geometrie und bestehendes eigenes Figurenrig.

## Nachtschicht: Fortschritt

Billiggurte und Schmierfett-Dosen aus eigener Godot-Geometrie.

## Nachtschicht: Ton

Alle neuen Musikstücke und Effekt-Wellenformen sind Eigenkompositionen bzw.
Eigenproduktion durch `tools/nachtton.py` (NumPy/SciPy). Die neu geschriebenen
deutschen Durchsagetexte wurden mit [eSpeak NG](https://github.com/espeak-ng/espeak-ng)
synthetisiert und selbst mit Lautsprecherfilter und Echo bearbeitet. Es wurde
kein vorhandener fremder Sound aufgenommen oder aus einem Spiel übernommen.
eSpeak NG selbst (GPL-3+) wird nicht mitgeliefert.

## Nachtschicht: Grafikfeedback A

Neue Becher, Schalen, Verpackungen, Werkstattkram und Kugellampen sind
eigene Godot-Geometrie. Dichte Vegetation und Ufer-Shader bleiben prozedural.
Keine neuen Fremdtexturen oder Modelle.

## Nachtschicht: fiktives Spielgeld

Automat, Hütchentisch, Hütchen und Kugel aus selbst erstellter
Godot-Geometrie (`scripts/spielglueck.gd`), eigener vorhandener Figurenrig.

## Nachtschicht: fiktive Rauchpause

Eigene Schachtel, Kippen, Müllbehälter und stilisierte Spielbrand-/Atem-
Partikel aus Godot-Geometrie. Eigene Geräuschwellenformen aus
`tools/nachtton.py`, keine fremden Marken oder Soundaufnahmen.

### Rauch-Optik
Eigene weiche RGBA-Texturen `assets/textures/rauch/` aus dem deterministischen
Skript `tools/kirmes/rauchtexturen.py`. Zwei selbst modellierte Griffposen
(`hand_kippe.glb`, `hand_schachtel.glb`), Blender-Quelle
`tools/kirmes/rauchhaende.py`. Keine zusätzlichen Fremdassets.

## Kasse Kaputt – Automat
- Gehäuse, Chromrahmen, Schrammen, Aufkleber und Kaugummi: eigene Blender-Geometrie (`tools/kirmes/automat.py`).
- Gemalte Walzensymbole: selbst gezeichnete Textur (`tools/kirmes/automat_symbole.py`), keine fremden Bilder.
- Gewinn, Niete und Chefreaktion: ausschließlich Ausschnitte/Retime der bereits im Spiel vorhandenen `musik_buden.wav`, `horn.wav` und `chef_pa9.wav` (`tools/kirmes/automat_audio.py`), keine neuen fremden Aufnahmen.

## Werkstattmechanik
Eigene prozedurale Spielgeometrie für Ersatzschrauben, Bratwurst, Kaugummi,
Dixi-Tür, Pfuschdarstellungen, Bremshebel, Spannrad und Kabelanschlüsse in
`scripts/prop.gd`, `scripts/carousel.gd` und `scripts/reparieren.gd`.
Vorhandene Projektgeräusche werden wiederverwendet; keine neuen Fremdassets.

## Kartenüberarbeitung (Netzversion 32)
Fernwald-Untergrund, Geisterbahnfront, Randdekoration, Wegweiser, Übergänge,
Wurzeln und Brückenplanken aus eigener prozeduraler Geometrie in
`scripts/fernland.gd`, `scripts/wegweisung.gd`, `scripts/streckenuebergaenge.gd`
und den Welt-/Zonenskripten. Existierende PBR-Texturen werden wiederverwendet;
keine zusätzlichen Fremdassets.

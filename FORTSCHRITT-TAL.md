# Kirmes am Bach
Ausgangspunkt ist map-03 (aa92db9), lokaler Branch weiter. Die kumulativen Bundles setzen 536b637 voraus.

1. Übergänge, Wege und Kollisionen prüfen und reparieren.
2. Gelände, Material, Bepflanzung und Licht bauen. Acht Ansichten und Fahrproben prüfen.
3. Strömung und Bergung am Cart im Einzelspiel und LAN erproben.

## Erste Durchfahrt

- Godot 4.8 Import und maptest mit 13 Prüfungen bestanden. Drei ausgeleuchtete Holzquerungen mit Geländern und Geisterfries an der Südwand. Die Spielgeometrie und die Blender-Quelle der versetzten Hindernisse stimmen überein.
- Der neue routentest fährt und läuft mit Jolt. Dabei blieben die Auffahrt und der steile Fußweg am Rand des Hofplateaus hängen. Die Anfahrt auf die schmale Holzbrücke trifft bei schräger Einfahrt den ersten Pfosten. Diese Passagen brauchen neue Höhenprofile und eine längere Gerade.

## Boden und Wege
- Feste Höhenprofile, Serpentine, gerader Brückenkopf, Stellflächen am Hof und korrigierter Bachverlauf am Hauptplatz. 25/25 Jolt-Proben ohne Bewuchs bestanden.
- Gemeinsame Dreiecke im Halbmeterraster. Wegekanten, Kies und Schmutz liegen im Bodenmaterial, sodass kein Straßenstreifen mehr unter dem Terrain verschwinden kann. Normalen und Materialmasken stammen aus tools/kirmes/boden.py.

## Erste Sichtprüfung
- Die ersten acht Godot-PNGs zeigten einen verdeckten Blick auf die Schlammwiese, fast einfarbiges Wasser und stellenweise zu blassen Boden. In Runde zwei laufen eigene Normalen im Wasser, Schotter ist dunkler, die Kiefern haben einen gezackten Rand. Zusätzliche Lichterketten weisen zur Fußbrücke.
- Erste Messung auf Hoch mit OpenGL über alle Durchgänge bis 5.531.271 Primitive, sichtbar bis 719.443. Zu viel für das Ziel. Das Terrain wird daher in Teilnetzen gezeichnet. Die gemeinsame Kollision ist davon unabhängig.
- Jolt meldete eine zu große kombinierte Form. Separater Boden und statische Körper je Waldzelle beheben das. Alle sechs Strahlproben und der gesamte maptest sind wieder grün.

## Zweite Sichtprüfung
- Die Schlammwiese und das Riesenrad sind jetzt zusammen im Bild. Am Bach ist die Wasseroberfläche erkennbar, wirkte aber zu blau. Einige Schilder waren von der Anfahrt aus leer. Für die Schlussrunde wurden die Wasserfarbe und Lampen überarbeitet, ein Leitpfostenband an der Auffahrt sowie Rückseitentexte ergänzt.
- In Runde zwei sank das Maximum auf 2.895.525 Primitive über alle Durchgänge. Für die Schlussrunde trennt das Blender-Skript das Parkmodell in 24-m-Abschnitte, damit der Renderer verdeckte Bereiche aussortieren und per LOD vereinfachen kann.
- Das erweiterte Raster fand auf 2360 Strahlen keine fehlenden Treffer. Die Sockelprüfung entdeckte eine um 21 cm zu hohe Laterne westlich des Hofs, deren Fundament jetzt eben ist.

## Schlussbilder map-04

Drei vollständige Aufnahmerunden mit Godot 4.8, Mesa llvmpipe, OpenGL Compatibility, 640 × 360. Die Kameras laufen mit `-- talbilder=<Ordner>`. Bei einem Ordnernamen mit Endung final werden auch alle acht Messungen auf Niedrig durchgeführt. Der Zähler RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME erfasst die eingereichten Primitive einschließlich zusätzlicher Durchgänge. Das ist keine FPS-Messung oder Garantie für die Standardkonfiguration Forward+.

| Ansicht | Hoch gesamt | Hoch sichtbar | Niedrig gesamt |
|---|---:|---:|---:|
| Hügel | 786343 | 276798 | 194846 |
| Bach | 547071 | 217402 | 145413 |
| Brücke | 723511 | 272992 | 166138 |
| Schlamm | 539859 | 161217 | 126654 |
| Wald | 507120 | 181379 | 140904 |
| Geisterbahn | 549406 | 159164 | 130286 |
| Senke | 646162 | 196626 | 141676 |
| Hof | 867671 | 255879 | 180821 |

Die finale Bildprüfung zeigt die Leitpfosten am Abhang und den Blick auf Drehwurm und Riesenrad. Die Vegetation ist stilisiert, der Wald im Mondschatten dunkel. Die 30 Bewegungsprüfungen (fünf Straßen im Cart und zu Fuß, vier Fußwege, acht Bachausfahrten und acht Schleifwege) bestanden mit Bewuchs. Die Laterne sitzt nach der Korrektur im Kontrolllauf bündig auf dem Fundament. Das Raster prüft Stichproben, keine beliebigen Fahrmanöver. Die Brücken sind feste Übergänge über den im Höhenfeld ausgesparten Bach.

## Strömung

- Der Schlusslauf von map-04 bestand 58/58 Prüfungen einschließlich aller 27 Auflagepunkte, 2360 Strahlen und 30 Bewegungsproben.
- Der Host erkennt Spieler, freie Gäste und Ladung im Wasser und gibt die Drift und den Uferausstieg vor. Gehaltene und verladene Objekte bleiben beim Träger oder Cart. Der neue bachtest bestand alle sechs Prüfungen einschließlich eines bewusstlosen Gasts und einer Servicekiste. Netzwerkversion 6.

## Bergung

- Die Winde nutzt nur registrierte Felsen, Bäume und andere Dienstcarts. Der Host prüft Nähe, Belegung, freie Sicht und Reichweite und berechnet die Bewegung mit der normalen Cart-Kollision. Im Solotest zog der Baum den Wagen rund fünf Meter aus dem Schlamm. Alle sieben Prüfungen einschließlich Fels, zweitem Cart und ungültigen Haken bestanden.
- LAN über zwei Godot-Prozesse auf demselben Rechner bestand 7 Host- und 7 Clientprüfungen für Flussfahrt, Gast, Kiste, Ablehnung einer Fernbedienung aus der Ferne und anschließende Bergung. Keine optionale dritte Mechanik.

## Abschluss map-05
- 201/201 Prüfungen bestanden. 116 bisherige, 58 zu Gelände und Wegen, sechs zum Bach, sieben zur Winde und vierzehn zum neuen LAN-Ablauf. Testnamen und Einzelresultate in PRUEFUNG-MAP-05.md.
- Shader und Spiegelaktualisierung mit dem Ausgangsstand verglichen. Die bekannten Meldungen zu ObjectDB und belegten Ressourcen beim Beenden bleiben offen. Keine gemessenen FPS, kein Export und keine Internet- oder Vier-Spieler-Prüfung.

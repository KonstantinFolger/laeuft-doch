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

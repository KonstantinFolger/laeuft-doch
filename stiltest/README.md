# Stiltest · Läuft doch!

Die Fotoprobe liegt außerhalb des Spielablaufs. F5 und die normalen
Spielbefehle starten das echte Spiel mit dem neuen Look.

## Ansehen

Aus dem Projektordner einmal die Modelle importieren, dann die freigegebene Fotoprobe starten.

```sh
godot --headless --path . --import
godot --path . --rendering-method forward_plus res://stiltest/stiltest.tscn
```

Die Tasten **1–4** zeigen Platz, Gäste, Karussell und Werkzeugbude.
Mit **Esc** schließen. Die Szene ist ein statischer Bildtest. Das Karussell
und die Waren sind hier keine Bedienelemente.

Für die Fotos in 16:9 das Grafikfenster geöffnet lassen. Die Szene speichert
vier PNGs und beendet sich. Hinter `--` kann zusätzlich `motiv=platz`,
`motiv=gaeste`, `motiv=karussell` oder `motiv=bude` stehen.

```sh
godot --path . --rendering-method forward_plus --resolution 1920x1080 --fixed-fps 30 res://stiltest/stiltest.tscn -- bilder=../vergleich
```

Das historische Vorher-Motiv ist weiterhin im freigegebenen Stiltest-Commit
`4877fa2` enthalten; es wurde aus dem aktuellen Spiel entfernt, weil die
damaligen Modell- und Lichtdateien ersetzt sind. Die Nachher-Fotoprobe bleibt
als Referenz erhalten. Die realen Spielszenen lassen sich mit
`godot --path . -- shots=../spielbilder` aufnehmen.

## Beleuchtung

Die neue Szene nutzt Forward+ für Volumennebel, weiche Schatten, SSAO und
indirektes Licht im Bildraum (SSIL). Für die Pfützen rendert sie bei jedem
Kameraschnitt eine verkleinerte, an der Bodenfläche gespiegelte Ansicht.
Bei einem bewegten Spiel müsste deren Aktualisierung neu abgestimmt werden.

`-- sparsam` am Ende des neuen Szenenbefehls lässt diese Effekte und MSAA
weg. Bei Mobile ist das automatisch der Fall. Farben, Leuchten und normaler
Nebel bleiben erhalten. Das ist eine Vorschau für schwächere Hardware,
keine globale Grafikeinstellung und keine Messung der Bildrate.

## Modellquellen

Die GLBs sind enthalten. Zum Ändern mit Blender 4.3.2 aus dem Projektordner
die Generatoren starten. Sie überschreiben ausschließlich ihre eigenen GLBs.

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/stiltest/bauen.py
godot --headless --path . --import
```

Für eine einzelne Gruppe `-- karussell`, `-- bude`, `-- gaeste` oder `-- schmuck` an den Blender-Aufruf anhängen. Die echten Spielsitze werden mit `-- spielkarussell` aus derselben Quelle gebaut. Mast, Kranz und Festschmuck liegen gemeinsam unter `assets/models/kirmes/`; die Fotoansicht benutzt sie direkt.
Alle Maßangaben sind in Metern. Lokales -Y in Blender zeigt nach +Z in Godot.
Das Sitzmodell hat seinen Ursprung zwischen den oberen Kettengelenken.
Für die Studie liegt der Kranz 45 cm tiefer als im Spiel. Die Gäste sind
Standmodelle ohne Rig. Das echte Spiel verwendet unabhängig davon gewichtete Figuren und typbezogene Ragdolls.

## Prüfungen

```sh
godot --headless --path . --import
godot --headless --path . --script res://stiltest/test_kamera.gd -- sparsam
godot --headless --path . -- selftest
```

Der Kameratest prüft die drei Gäste, die vier Ansichten, das Schließen per
Escape sowie deaktivierte teure Effekte im Sparmodus. Die acht GLBs wurden
mit den mitgelieferten Blender-Generatoren bytegenau reproduziert. Das
ursprüngliche Spiel hat den Selbsttest bestanden. Die grafische Mobile-
Sparprobe auf llvmpipe lief in ein 180-Sekunden-Zeitlimit, daher keine
Aussage zur realen Low-End-Bildrate. Die Fotoprobe ist bewusst
statisch; Bildrate auf schwachen PCs, animierte Figuren, deren Ragdolls,
Netzwerk und Windows-Export wurden durch diesen Stiltest nicht validiert.

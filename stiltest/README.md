# Stiltest · Läuft doch!

Die Fotoprobe liegt außerhalb des Spielablaufs. F5 und die normalen
Spielbefehle starten das unveränderte Spiel.

## Ansehen

Aus dem Projektordner einmal die Modelle importieren, dann eine der beiden
Szenen starten.

```sh
godot --headless --path . --import
godot --path . --rendering-method forward_plus res://stiltest/stiltest.tscn
godot --path . --rendering-method mobile res://stiltest/vorher.tscn
```

Die Tasten **1–4** zeigen Platz, Gäste, Karussell und Werkzeugbude.
Mit **Esc** schließen. Die Szene ist ein statischer Bildtest. Das Karussell
und die Waren sind hier keine Bedienelemente.

Für die Fotos in 16:9 das Grafikfenster geöffnet lassen. Die Szene speichert
vier PNGs und beendet sich. Hinter `--` kann zusätzlich `motiv=platz`,
`motiv=gaeste`, `motiv=karussell` oder `motiv=bude` stehen.

```sh
godot --path . --rendering-method forward_plus --resolution 1920x1080 --fixed-fps 30 res://stiltest/stiltest.tscn -- bilder=../vergleich
godot --path . --rendering-method mobile --resolution 1920x1080 --fixed-fps 30 res://stiltest/vorher.tscn -- bilder=../vergleich
```

„Vorher“ ist eine Nachstellung mit Bestandsmodellen und -beleuchtung bei
Abendlicht. Damit beide Motive auf ein Bild passen, steht die Werkzeugbude
neben dem Karussell. Das Fass an dieser Stelle ist ausgeblendet. Die drei
Gäste stehen auf festen Marken. Bei den Detailansichten 3 und 4 ist das
neue Trio ausgeblendet, damit die Kamera nicht im Hut des Touristen steckt.
Beide Ansichten lassen HUD und Bodycam aus.
Für die ursprünglichen Spielszenen bleibt `godot --path . -- shots=../spielbilder`
mit vorher angelegtem Zielordner verfügbar.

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
Standmodelle ohne Rig. Weder Sitzpositionen noch Ragdolls des Spiels werden
auf diese Proportionen umgestellt.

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

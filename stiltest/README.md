# Stiltest · Läuft doch!

Die Fotoprobe liegt außerhalb des Spielablaufs. F5 und die normalen
Spielbefehle starten das unveränderte Spiel.

## Vergleich mit dem Bestand

Einmal aus dem Projektordner importieren, dann den Bildvergleich starten.

```sh
godot --headless --path . --import
godot --path . --rendering-method mobile res://stiltest/vorher.tscn
```

Die Tasten **1–4** zeigen Platz, Gäste, Karussell und Werkzeugbude.
Mit **Esc** schließen. Für vier PNGs das Szenenkommando um
`-- bilder=../vergleich` ergänzen. Optional wählt etwa `motiv=gaeste`
nur eine der vier Ansichten. Die Aufnahme braucht ein Grafikfenster.

„Vorher“ ist eine Nachstellung mit Bestandsmodellen und -beleuchtung bei
Abendlicht. Damit beide Motive auf ein Bild passen, steht die Werkzeugbude
neben dem Karussell. Das Fass an dieser Stelle ist ausgeblendet. Die drei
Gäste stehen auf festen Marken. Beide Ansichten lassen HUD und Bodycam aus.
Für die ursprünglichen Spielszenen bleibt `godot --path . -- shots=../spielbilder`
mit vorher angelegtem Zielordner verfügbar.

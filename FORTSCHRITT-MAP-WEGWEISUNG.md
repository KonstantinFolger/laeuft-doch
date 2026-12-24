# Wegweisung

- 12 eindeutig markierte, beidseitig lesbare Wegweiser; Hauptweg Bernstein, Rad Türkis, Wald Violett, riskante Spur/Furt Orange. Richtungspfeile sind Geometrie, Weglängen werden über die Routenknoten mit Höhenunterschieden berechnet (gerundet). Die Hangspur wird nicht als kürzer angepriesen, wenn sie länger ist.
- Sattel-Treffpunkt mit hohem Schild und eigener warmer Rundlampe; Markierung der Fußbrücke, Wackelbrücke und der Hilde-Zufahrt.
- Niedrige reflektierende Wegpfosten in MultiMesh-Gruppen, sieben zusätzliche schattenlose lokale Lichtquellen; am Stromnetz geschaltet, keine Änderung der globalen Belichtung.
- Keine Kollisionen, Bedienpunkte, neuen Assets, Spielregeln oder Netzwerkdaten. Straßenränder, Böschungsneigung und bekannte Kollisionsobjekte werden vor Placement geprüft. Die Seilwinde etc. bleiben unangetastet.

## Prüfung

Godot 4.8 headless, `godot --headless --path . --script tools/kirmes/wegweisung_test.gd`: 12 Wegweiser, 54 Reflektoren, 7 Lampen; keine Fehler auf Basis be48f3c mit dem neuen Baukastenskript. Nach Einbau des endgültigen Geländes erneut ausführen (der Wegweiser liest `CART_SHORTCUTS` zur Laufzeit). Keine GPU-Aufnahme oder echte Koop-Verbindung in diesem Teilbranch geprüft.

Integration in Welt: nach Gelände, vorhandenen Schildern und Dekoration `var wegweisung := preload("res://scripts/wegweisung.gd").new(); add_child(wegweisung); wegweisung.build(self)` einfügen. Root übernimmt den Einbau, keine Doppelinstanz erzeugen.

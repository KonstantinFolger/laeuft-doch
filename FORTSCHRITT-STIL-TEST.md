# Fortschritt · Stiltest

- Fertig ist die separate Godot-Fotoprobe mit vier Vergleichskameras:
  „Drehwurm“, beleuchtete Werkzeugbude und Oma mit Handtasche, Kraftsportler
  mit Fahrkarte sowie Tourist mit Kamera. Dazu Festbeleuchtung, neue
  Bodenreflexionen, Stoff-, Lack- und Holzmaterialien sowie Portrait-DOF.
- Acht GLBs sind mit Blender 4.3.2 aus den eingecheckten Quellen bytegenau
  reproduzierbar. Indizes und Koordinaten wurden geprüft. Keine fremden
  Assets oder Dateien über 100 MB hinzugefügt.
- Godot 4.8: Import erfolgreich, vier echte Forward+-Nachher-Bilder gerendert
  und visuell mit den vier Mobile-Vorher-Aufnahmen sowie den Steam-Referenzen
  verglichen. Vorher und Nachher sind getrennte statische Szenen mit denselben
  Kameras. Die Aufnahmen zeigen keinen neuen spielbaren Modus.
- Der Kamera-/Sparmodus-Test besteht: 1–4, Esc, drei Gäste, keine zusätzlichen
  Spiegel-Viewports, SSAO, SSIL oder Volumennebel im Sparmodus. Die grafische
  Mobile-Sparprobe auf Software-Vulkan (llvmpipe) startete, lieferte aber
  innerhalb von 180 Sekunden kein Bild. Die reale Low-End-Leistung ist
  deshalb noch unbestätigt.
- Der normale Spiel-Selbsttest besteht mit 46 OK-Prüfungen und
  `ERGEBNIS: ALLES OK` (Exit 0; die Cloud-Umgebung konnte das optionale
  Benutzer-Logfile nicht schreiben). Kein Spielskript oder Netzwerkcode
  wurde verändert. Eine Bildratenmessung auf tatsächlicher schwacher
  Hardware, Windows-Export, Internet-Koop und animierte/Ragdoll-Figuren
  bleiben für spätere Phasen offen.
- Basis: `origin/main` bei `d00ca93`. F5, Spiel und Netzwerk sind unverändert.
  [Start und Modellquellen](stiltest/README.md).
- Nächster Schritt: Freigabe des Looks durch den Nutzer abwarten. Erst danach
  weitere Spielmodelle, Animationen, Gameplay und Netzwerk bearbeiten.

# Map 2.0 – Kirmes am Hang

Basis: 536b637 (inklusive Spiegelungsfix 68363b7), Branch weiter.
Keine Veröffentlichung; jedes Bundle ab 536b637.

## Etappe 1 – Gelände und neuer Platz
- [x] Ca. 180 × 125 m, Betriebshof, Hauptplatz, Waldviertel, Hügel und Senke.
- [x] Straßenrundkurs, Abzweige, Fußwege, Wackelbrücke, Wurzelweg, Schlammbereich.
- [x] Bestehende Fahrgeschäfte und Buden auf neue Plateaus verschoben, Hauptplatz und seine Mechanik erhalten.
- [x] Gemeinsame Höhenfunktion: Bodenmesh und Kollision, Höhen und Bounds bei Gegenständen und Ragdolls.
- [x] Spiegelungs-/Bodycam-Fix bleibt auf dem Hauptplatz unverändert. Kein Shader-Rollback.
- [x] Import und 13 Geländeprüfungen erfolgreich.
- [x] Spiel-Selbsttest 47/47. Neue Map wird aufgrund inkompatibler Koordinaten als Version 2 gekennzeichnet.
- [ ] Manuelle grafische Abnahme/Leistung auf Nutzer-PC.

## Etappe 2 – Carts
- [x] Drei Carts, Fahren und Mitfahren, Host entscheidet.
- [x] Ladung (Werkzeuge/Gäste), Absetzen, Ladungsverlust.
- [x] Festfahren in Schlamm, Schieben, Umkippen, riskante Geschwindigkeit/Kurven und Wurzelweg.
- [x] Carttest 13/13, LAN-Host 6/6 und LAN-Gast 5/5. Version 3 wegen Cart-Netzwerkzustand.
- [x] Selbsttest nach Cart-Integration 47/47.


## Etappe 3 – Serviceaufträge
- [x] Pro Tag bis zwei optionale Lieferungen für je 75 €: Ersatzteilkiste vom Betriebshof zu Geisterbahn, Wilder Hilde oder Riesenrad. Zielanzeige im HUD und Schild vor Ort.
- [x] Kiste mit eigenem Blender-Modell und normaler Prop-Physik; auf Carts verladbar, Ladung kann verlorengehen.
- [x] Host prüft Auftrag, Entfernung und getragene Kiste. Doppelte Auszahlung nicht möglich; nächste Lieferung wechselt Ziel. Netzwerkversion 4.
- [x] Servicetest 7/7; erweiterter LAN-Koop-Test Host 7/7, Client 7/7 inklusive Auftrag und Auszahlung. Keine echten Internet- oder Vier-Spieler-Tests.
- [x] Finale Spielprüfung 47/47, ursprünglicher LAN-Koop-Test 21/21, Carttest nach finaler Kollisionsanpassung 14/14. Alle Karte-/Cart-/Serviceprüfungen erfolgreich.
- [ ] Optische Abnahme am Nutzer-PC, echte Internetverbindung und reale FPS. Fahrgeschäfte außer Drehwurm sind derzeit weiterhin nicht eigenständig bedienbar.
- Keine neuen Renderläufe, kein Push, Spiegelshader/Bodycam-Fix unverändert.

Bekannte Grenze: gelegentliche ObjectDB-/Ressourcenwarnungen beim Schließen (auch im vorherigen Stand), keine Testfehler. Windows-EXE in dieser Etappe nicht exportiert.

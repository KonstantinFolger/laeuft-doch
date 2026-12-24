# Abnahme: Reparieren und Kasse Kaputt (VERSION 31)

Basis: main `c1b2859`. Keine Änderung an `assets/server.json`, `rauch.gdshader`,
Pfützen-, Glitzer- oder Bodycam-Shadern. Nichts veröffentlicht.

## Neu
- Schrauben werden mit E + Maus im Kreis angezogen; Knarzen, sichtbare Schraube und Griffkraft,
  zu früh loslassen führt zu kurzlebigem Pfusch, zu viel Spannung lässt die Schraube tatsächlich fliegen.
- Im Fahrtbetrieb festhalten und Kollegen an den Beinen sichern; T zum Festhalten von lockeren Teilen.
  Tape, Wurst, Kaugummi und Dixi-Tür mit unterschiedlicher Haltedauer und physischen Folgen.
- Riesenrad mit Hebel und Rad schieben (zu zweit schneller, solo geklemmter Hebel und Anlauf),
  Hilde mit losem Kettenteil einhängen/spannen, Spuk mit Sicherung und farblich passenden Steckern.
  Host validiert Reichweite, Hände, Rate, Zustand und die physischen Ergebnisse.
- Seltener größere Störungen durch reduzierten Verschleiß und Sperrzeit bei Sitzpannen.
- Rundes selbst modelliertes Automatengehäuse mit gemalten Walzen, Chrom, Kratzern,
  Kaugummi, Aufklebern und schiefem Schild. Hostgesteuerte gestaffelte Stopps, 777 mit längerer
  letzter Walze, Münzen, Konfetti und Licht über den Platz. Klemmen mit Rauch und Dellen.
  Einsatzgrenzen, Multiplikatoren, Erwartungswert und Auszahlungszeit unverändert.
  Gewinntöne/Niete/Ansager aus vorhandenen Projekt-Aufnahmen geschnitten; neue Chefzeile als Text,
  nicht neu eingesprochen. Shader-Fix des Nutzers bleibt in Verwendung.

## Geprüfte Schichten
Tatsächliche automatisierte Spielereingaben, keine Geld-/Positionsinjektion zur Abrechnung.
Seed 20261225, Spielfaktor ×2, alle acht Zufallsereignisse pro Tag; bei Mehrspielerschichten
getrennte lokale Godot-Instanzen und identische Host-Abrechnung auf allen Clients.

| Crew | Tag | Einnahmen | Service | Abzüge* | Quote | Restkasse |
|---|---:|---:|---:|---:|---:|---:|
| Solo | 1 | 791 € | 0 € | 30 € | 300 € | +461 € |
| Solo | 2 | 712 € | 0 € | 33 € | 700 € | +440 € |
| 2 | 1 | 692 € | 75 € | 30 € | 400 € | +337 € |
| 3 | 1 | 986 € | 75 € | 30 € | 550 € | +481 € |
| 4 | 1 | 1.038 € | 75 € | 30 € | 650 € | +433 € |

*Solo Tag 2 enthält zusätzlich die 461 € Rücklage von Tag 1. Keine offenen KOs, TÜV- oder Glücksspielverluste in diesen Läufen; alle Quoten wurden geschafft. Quoten nicht vorsorglich verändert. Im Vierer-Tag sechs echte Sitzreparaturen, zweimal Bremsreparatur, zweimal Kette gespannt und einmal Kabelreparatur mit echten Client-Eingaben. In der Dreier-Wiederholung u. a. vier Sitzreparaturen, drei Bremsen und eine Kabelreparatur.

## Prüfungen (359 gezielte Prüfungen, zusätzlich vollständige Schichtproben)
- `reparaturtest fahrtest rauchtest glueckstest politurtest`: 120/120.
- `selftest`: 49/49; `maptest parktest grafiktest werkstatttest carttest servicetest`: 74/74.
- `--script res://tools/kirmes/automat_test.gd`: 18/18 (RNG-Regeln, 777, Dellen, Rauch, FX-Ende).
- LAN jeweils echte Host-/Clientprozesse: `reparaturhost/join` 9/9; `glueckhost/join` 11/11;
  `fahrhost/join` 20/20; `rauchhost/join` 11/11; `nethost/netjoin` 22/22 nach Fehlerbehebung;
  `freundhost/join` 17/17; Dreier-`reconnecthost/join=1,2` 8/8 (letztere beiden Gruppen auf einem
  getrennten lokalen Testport; nur Portkonstante in der Testkopie geändert, ausgeliefertes Spiel weiter 24817).
- Ein erster allgemeiner Netztest hatte einen nativen Godot-Audiomixer-Absturz beim Abmelden.
  Sprachgenerator wird nun vor Entsorgung des Spielerobjekts gestoppt. Wiederholung auf anderem lokalen
  Testport sowie danach am originalen Port 24817 beide vollständig grün, einschließlich tatsächlicher Sprachpakete und Abmeldung.
- Erster Dreier-Test war wegen schnellerer Client-Testzeit vor Host-Abrechnung abgelaufen. Dev-Zeitlimit
  verlängert, vollständige Crew am Abrechnungspunkt ausdrücklich verlangt; Wiederholung 3/3 Spieler gewinnt.
- Godot 4.8 abschließender Import mit temporärem XDG-Verzeichnis ohne Fehler. Getestete erfolgreiche Logs
  ohne ERROR/WARNING. Vorangegangener Import im Workspace hatte einen editorinternen Snapshot-Pfadfehler, nicht im Spiel.
- `git diff --check` sauber; Server-Konfiguration und Shader bytegleich zu main.

## Grenzen
Keine echte GPU-/Forward+-Bildrate oder Bildabnahme, kein echtes Mikrofon/Internet-Relay, kein Windows-Start.
Modelle und Walzentexturen in neutraler Blender-Ansicht geprüft, keine fingierten Godot-Screenshots.
Spätere Mehrspieler-Tage und manuelle Menschenspieler bleiben ungetestet; keine pauschale Balance-Garantie.
Map-Review und dessen neue Umbauten sind getrennte Arbeit, nicht Teil dieses geprüften Bundles.

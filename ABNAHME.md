# Läuft doch! – Abnahme der Nachtschicht

Stand: Branch `nachts-kochen`, Basis `fe78530` (grafik-pbr-fix).
Netzwerkversion: `laeuft-doch-29`. Es wurde nichts nach `main` oder zu
GitHub gepusht. Die kumulativen Bundles enthalten jeweils alle Änderungen
ab der genannten Basis. Die technischen Details, Messungen und auch
fehlgeschlagenen Spieltage stehen in [NACHTSCHICHT.md](NACHTSCHICHT.md).

## Neu

- Wald mit dichtem Gras und Blattwerk, schmalerer transparenter Bachkante,
  Licht, Nebel, Glühwürmchen, runden Lampen und belebten Buden/Hof.
  Riesenrad, Wilde Hilde, Geisterbahn, Eingang und übrige Orte ausgestattet.
- Drei weitere Fahrgeschäfte mit eigenen Pannen, tatsächlichen Fahrgeldern
  und Reparaturschritten; Cart, Winde, Bach und alle Routen geprüft.
- Acht Gäste-Grundtypen mit Varianten, Macken und Verhalten; acht
  Zwischenfälle je voller Schicht in wechselnder Reihenfolge.
- Mitspieler abklatschen, schubsen, festtapen, tragen und befreien;
  fiktive Kirmesluft mit Spielbränden sowie ausschließlich fiktive
  Spielgeldstände und Chef-Münzwurf über die gemeinsame Kasse.
- Steigende, für die Crewgröße abgestimmte Quoten, sichtbare Upgrades,
  Auszeichnungen und autoritative, auf allen Clients identische Abrechnung.
- Einweisung, Einstellungen, HUD mit Wartungs-, Dixi- und
  Sicherungshinweisen, Host-Routing, Push-to-talk und vorhandene
  räumliche Tonmaterialien mit Roboter-Durchsage.

## Tatsächlich gespielte chronologische Serien

| Crew | Erfolgreiche vollständige Tage | Restkasse der bezeugten Gewinnserie |
|---|---:|---|
| Solo | 7 | 360 / 341 / 147 / 264 / 276 / 619 / 446 € |
| Zweier | 5 | 308 / 232 / 268 / 413 / 742 € |
| Dreier | 5 | 286 / 139 / 159 / 37 / 81 € |
| Vierer | 5 | 324 / 441 / 514 / 122 / 6 € |

Die Eingaben kommen in den vollständigen Spielproben über die normale
Spielsteuerung, ohne geschenktes Geld oder Teleports. Sie sind automatisiert
und kein Ersatz für menschliche Spieltester. Ein anstrengender oder
unvorsichtiger Tag kann tatsächlich scheitern, insbesondere nach dem
freiwilligen Münzwurf. Neue Crew- und Kassenregeln sind hostgesteuert.

Letzte alternative Viererserie (anderer Seed20261226) gewann die ersten
drei Tage (+387/+488/+149 €), wurde an Tag 4 aber tatsächlich gekündigt
(−342 €). Neun offen liegende Gäste über die vier Schichten, wiederholte
TÜV-Strafen und Bestechung waren echte Spielkonsequenzen. Alle vier Prozesse
sahen dieselben Abrechnungen. Das ist kein garantierter Sieg und kein
heimlicher Quotenumbau. Ein weiterer Solo-Einzeltag mit Seed20270103 gewann
mit +420 €.

## Geprüft

- Godot-4.8-Import, Selftest und lokale echte Zwei-/Drei-/Vier-Instanzen-LAN,
  Wiederbeitritt während Schicht und Abrechnung, Host-Kassenzeilen,
  bestehende Sprach-Testpakete und Bewegungen, Gast-Sitz- und Ragdollsync.
- Map-/Park-/Wald-/Kart-/Bach-/Winden-/Serviceprüfung, fünf Cart-Straßen,
  fünf Straßen zu Fuß und vier Fußwege, reale Bach-Ausstiege für Gast/Cart;
  Geometrie, Materialien, Grafikstufen und HUD-Geometrie. Kein GPU-Benchmark.
- Die drei Schutzshader und `World._follow_camera` sind exakt auf
  Basisstand fe78530 erhalten. Keine neuen Dateien über 100 MB,
  CC0-Texturen und Quellen in [CREDITS.md](CREDITS.md).
- **52.919.924 Byte großes PCK** mit dem Windows-Exportpreset auf Godot 4.8
erstellt (Spielcode aus `b9efd7e`, danach ausschließlich Dokumentation).
Aus einem leeren Verzeichnis tatsächlich gestartet: Maptest + Selftest
62/62 und zwei separate LAN-Instanzen aus dem Paket 22/22 grün. Logs
ohne ERROR/WARNING/Leaks. Danach auch eine echte vollständige
Vierer-Schicht (+419 €) und Solo-Schicht (+446 €) direkt aus demselben
Ressourcenpaket gespielt, mit vier identischen Host-Receipts bei der
Viererschicht. Dreier-Reconnect und 74 UI-/Rauch-/Spielgeld-Checks aus dem
Paket ebenfalls grün. Unabhängiger frischer Checkout aus Basis + Bundle32,
neu importiert, Maptest + Selftest 62/62 bestanden. Der abschließende
Dokumentationsnachtrag verändert keinen Spielcode. SHA256 des geprüften PCK:
`a322688e570dfe8e0de2ff300e3676a8658580e5890e62874d7c5ed892dcec9f`.

## Noch offen / nicht als getestet ausgegeben

- Echte Forward+-Kontrollbilder, Flimmern in Bewegung, Bildqualität und FPS
  auf einer Grafikkarte. Hier war keine geeignete GPU-/Displayumgebung
  vorhanden; Material-/Geometrieprüfungen sind keine Screenshots.
- Echter Internet-Koop über den externen Relay-Server, Mikrofone,
  Controller-Hardware und vier menschliche Spieler.
- Tatsächlicher Windows-EXE-Export und Start auf Windows. Die benötigte
  Godot-Export-Vorlage war hier nicht vorhanden. Keine Umgehung der
  Netzwerksperre, kein angeblicher EXE-Test.
- Solo nach Tag 7 und Teamtage nach Tag 5 sind nicht chronologisch
  ausgemessen. Der frühere Backlog Gestenrad, freier Charaktereditor und
  Replay/Foto wird nicht als erledigt ausgegeben; in der letzten
  Nachtschicht keine weiteren Spielsysteme außerhalb B/C angefangen.

## Start

Das neueste Bundle auf einem Checkout mit der Basis abholen, z. B.:

```sh
git fetch /pfad/zum/nacht-bundle nachts-kochen
git switch -c nachts-kochen FETCH_HEAD
```

(Falls der lokale Branch schon existiert, diesen fast-forwarden statt neu
anzulegen.) `project.godot` in Godot 4.8 öffnen und F5. Für LAN alle
dieselbe VERSION verwenden.

Das optionale `laeuft-doch-final.pck` ist **kein eigenständiges Windows-EXE**.
Mit einer passenden Godot-4.8-Engine kann es wie beim Headless-Test geladen
werden:

```sh
godot --main-pack laeuft-doch-final.pck
```

Eine eigenständige Windows-Anwendung wird wie im README beschrieben mit
installierten Windows-Exportvorlagen gebaut.

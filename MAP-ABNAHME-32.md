# Kartenüberarbeitung – Netzversion 32

Basis: main c1b2859, darüber die Reparatur-/Automatenrunde und vier Kartenbereiche.
Keine Veröffentlichung; `assets/server.json` und die freigegebenen Rauch-, Pfützen-,
Lack- und Bodycam-Shader bleiben unverändert.

- Fernwald: interpolierter Außenboden anstelle schwebender Baumgruppen; 208
  Baumstandorte geprüft. Geisterbahnfront neu plastisch aufgebaut, Zaun
  variiert, gerahmte Fahrgeschäftsränder und zusätzliche Kleinteile.
- Fahrwege: riskante steile Spur und nasse Furt, unregelmäßige Wurzelstufen;
  sichtbare Radschlupfstärke hostseitig, dosiertes Gas verhindert tiefes
  Festfahren; kurze Bergung mit E halten, mit zwei Mitspielern schneller.
  Wackelbrücke: 26 sichtbare Planken federn maximal 3,5 cm; tragende
  Bodenform bleibt unverändert. Kein willkürlicher Brückeneinsturz.
- Orientierung: 12 beidseitige Wegweiser, 43 reflektierende Randmarkierungen,
  7 zusätzliche lokale Lampen; Hinweise auf tatsächliche Routen.
- Hof/Logistik: optional bis zu vier Lieferungen, davon Zusatzlieferungen
  zu 50 € mit einmaligem 10-€-Staffelbonus; Kontrollgänge und zwei Not-Dixis
  als lokale Stationen. Grundquote bleibt gleich.

## Verifizierte Prüfungen

Godot 4.8 headless: Import und die 266 kombinierten Assertions aus
`maptest carttest servicetest logistiktest parktest zonentest waldtest looktest
bachtest windentest reparaturtest fahrtest rauchtest glueckstest selftest`
grün. Zusätzliche Einzelproben zu Fernwald, Wegweisung und Brücken-Auslenkung
grün. Netzversion 32; Cart- und Service-Koop, Tal-Koop, allgemeiner Koop sowie
Logistik-Koop (einschließlich Gastzustand, Belegungsanzeige und Türanimation)
in getrennten lokalen Prozessen grün.

Im zusammengeführten Spiel sind alle fünf bisherigen Cart-Straßen und beide neuen
Abkürzungen physisch gefahren; `kurzwegtest` ist 2/2 grün.

Physische Fahrtproben auf Terrainstand 5fa3768: Hügelspur 13,08 s (gleicher
Start und Ziel, normale Straße 16,82 s; ca. 22 % schneller), nasse Furt 22,15 s,
östliche Rundstrecke befahrbar. Vollgas kann festfahren; mit W-Gasstößen aus
der Senke entkommen (maximaler Bog 0,90).

Nicht abgenommen: optische Qualität auf echter GPU, reale Bildrate, Internet-
Relay, echte Mikrofone, Windows-Export. Keine Behauptung über Rendering-FPS.

# Nachtschicht – Läuft doch!

Basis: `fe78530` (grafik-pbr-fix, verifiziert aus dem Nutzer-Bundle). Branch `nachts-kochen`. Ende: 24.12.2026 11:34 Europe/Vienna. Glitzer-Fix, Pfützen und Bodycam unverändert lassen. Keine Pushs, keine zusätzlichen Agenten; weitere Etappen direkt nacheinander. Bundles ab `fe78530..nachts-kochen`, nummeriert `nacht-01`, `nacht-02`, etc.

## Reihenfolge
- [x] 1 Wald: Blattbüsche, dichter Bewuchs, Schaum am Ufer, runde Lampen, warmes Licht, Bodennebel, Glühwürmchen. Hoch Ziel 2,5 Mio. Dreiecke.
- [x] 2 Orte: Riesenrad, Achterbahn, Geisterbahn, Budengasse, Betriebshof, Eingang optisch aufwerten.
- [x] 3 Fahrgeschäfte: eigene Pannen, Reparaturen, Tempo/Geld/ausfliegende Teile/Gäste, Koop.
- [x] 4 Gasttypen/Reaktionen: Macken, Sprüche, klauen, verlaufen, ausflippen, kotzen.
- [x] 5 Mindestens acht echte Zufallsereignisse pro Spiel.
- [x] 6 Friendslop-Physik: Tragen, Werfen, Schubsen, Festtapen, Schubkarre.
- [x] 7 Spieltage, Quoten, sichtbare Upgrades, Abrechnung.
- [x] 8 Geräusche, Musik, Durchsagen.
- [x] 9 Menü, Einstellungen, 2min Einstieg, Animationen, Kamera/Partikel.
- [ ] Danach spielerischer QA-Zyklus: je 10 Minuten, Bilder, drei größte Schwächen beheben.

## Grenzen
Forward+ und echte GPU-Metriken am Cloud-PC bislang nicht verfügbar; lokale Display-Sockets gesperrt. Keine fiktiven Screenshots/FPS. LAN-Koop prüfen, wenn lokale Sockets erlaubt sind. Alle Inhalte CC0 oder selbst erstellt und dokumentiert. Tests nicht abschwächen.

## Etappe 01 – Wald
- Blattbüsche mit eigener Nahform, gebogene Grashalme und zusätzlicher Bewuchs ohne neue Kollisionskörper. Weicher Bachrand mit Schaum, runde Strom-Lichter, warmes Uferlicht, zusätzliche Nebelbänke, instanzierte Glühwürmchen.
- 95 Prüfungen grün: Wald 8, Selbsttest 47, Maptest 13, Bachtest 6, LAN-Host 11 / LAN-Client 10. Kein Netzwerkformat geändert.
- Forward+-Spielbilder und tatsächliches Dreiecksbudget nicht verifiziert (kein Grafikdisplay). Asset-Vergleich tatsächlich aus exportierten Spielmeshes.

## Etappe 02 – Orte
- Sechs eigenständig gestaltete Dekorzonen: Riesenrad mit warmen/kalten Flutern, Achterbahn mit Wartungskram, Geisterbahn mit grüner Fassade/Tafeln, alle acht Buden mit eigenen Angeboten und Lichtfarben, Betriebshof mit Werkzeugkisten/Reifen, Eingang mit Schildern und Flutern. Große neue Dekostücke nur außerhalb der Wege mit passender Kollision.
- 147 Prüfungen grün: Zonen 9, Selbsttest 47, Maptest 13, Routentest 58, Service 7, Vier-Spieler-LAN 13 (Host + 3 echte Clients). Keine neuen Benutzen-Punkte oder Paketänderungen.
- Neue Kameras: `-- zonen-bilder=<Ordner>`; echte GPU-Bilder noch nicht möglich. Die bekannten Ressourcenwarnungen am Ende einzelner Tests bleiben.

## Etappe 03 – Nebenfahrgeschäfte
- Riesenrad, Wilde Hilde und Geisterbahn fahren mit tatsächlichen Gästen, eigenem Bedienpult, drei Tempostufen, Einnahmen und unterschiedlichen hostgesteuerten Pannen. Riesenrad-Bremse lösen/resetten, Achterbahn-Kettenteil physisch bergen/einsetzen, Geisterbahn Sicherung ausschalten/tauschen. Schwere Ausfälle schleudern echte Ragdolls und greifbare Teile. Rücklauf zur Station statt Sofortausstieg beim Stoppen.
- Netzwerkversion 7; Host validiert Distanz/Spielerzustand und Reparaturfolge. 96 Prüfungen grün: Fahrtest 23, Selbsttest 47, Zwei-Spieler-Fahrtest 9, Viererparty 17 (zwei Clients steuern verschiedene Fahrgeschäfte, alle sehen Zustand).
- Echte GPU-Bilder noch nicht möglich. Gäste-/Pannenpositionen rechnerisch und in Koop geprüft.

## Etappe 04 – Gäste
- Acht individuelle Profile (Wartezeit, Übelkeit, Lastgewicht, Ärgerverhalten, Sprüche). Anzugtyp stiehlt echtes Geld und kann gepackt werden; Tourist verläuft sich und kommt zur Schlange zurück; JGA kotzt schon beim Warten; Nebenfahrtgäste reagieren ebenfalls auf zu hohes Tempo. Host-gesteuerte Sprechblasen für alle Spieler.
- Netzwerkversion 8. 78 Prüfungen grün: Gasttest 10, Selbsttest 47, Zwei-Spieler-Gasttest 4, Viererparty 17.
- Keine Kopien fremder Figuren oder Töne. Noch keine GPU-Abnahme.

## Etappe 05 – acht Ereignisse
- Acht unterschiedliche Ereignisse im gemischten Host-Deck: Stromausfall mit Sicherung, TÜV-Kontrolle, JGA-Ansturm, echtes Wildschwein, Sturm, Wartungsbonus, Tape-Kiste und Materialermüdung. Alle acht werden bis zum Tagende zeitlich eingeplant, mit konkreter Spielwirkung. Eventtest 14/14 grün, einschließlich tatsächlichem Wildschwein-Schubser und Windböe am Cart. Netzwerkversion 9.
- 84 Prüfungen grün: Eventtest 14, Selbsttest 47, Event-Koop Host/Client 6, Viererparty 17. Stromausfall und Reparatur durch echten Client synchronisiert. Bekannte ObjectDB-/Ressourcenwarnungen beim Schließen bleiben.

## Etappe 06 – Quatsch unter Freunden
- Wache Spieler gezielt abklatschen, packen, schubsen und mit sichtbarem Tape kurz festsetzen. Gehostete Reichweiten-/Zustands- und Cooldown-Prüfungen; Tape selbst nach 5 Sekunden oder sofort mit T lösbar; mit Sprung kann der frisch Getragene aussteigen. Ragdoll-Tragen/-Werfen, Karussell, Cart/Karre nutzen die bestehenden Physiksysteme.
- Netzwerkversion 10. 81 Prüfungen grün: Selbsttest 47, Freund-Host 9 / Client 8, Viererparty 17. Abklatschen, sichtbares Tape, Lösen, wacher Mitspieler, Schubkarre und echter Ragdollwurf/-schubser in zwei Instanzen getestet.

## Etappe 07 – Fortschritt
- Teamquoten aus Spielerzahl, moderaterer Anstieg ab Tag 3, zwei sichtbare spielwirksame Upgrades (Billiggurte und Schmierfett). Abrechnung trennt Nebenfahrten, Bonus, TÜV und vergibt echte Tagesauszeichnungen nach Spielerstatistik.
- Netzwerkversion 11. 90 Prüfungen grün: Fortschritt 10, Selbsttest 47, Werkstatt 12, Viererparty 21 (gemeinsame Quote und Fahrten). Langzeitbalance noch nicht praktisch abgenommen.

## Etappe 08 – Ton
- Sieben eigene Musikstücke, räumliche Musik in jedem Viertel, drehzahlabhängige Fahr- und Cartgeräusche, Bach, Tape, Kette, Sicherung, Wildschwein, Sturmböe. Zehn eigens getextete, auf Deutsch synthetisierte Chef-Durchsagen. Musik, Effekte und Mitspieler auf getrennten Audiobussen.
- Netzwerkversion 12. 86 Prüfungen grün: Ton 10, Selbsttest 47, Event-Koop 8 und Viererparty 21. WAVs auf Dauer, Pegel und Schleifennaht geprüft; kein echtes Lautsprecher-/Mikrofon-Abhören auf der Cloud. Testwarnungen beim Schließen bleiben.

## Etappe 09 – Politur und Einstieg
- Sieben zustandsabhängige Einweisungsschritte (Bewegen, Gast, Sitz, Bügel, Hebel, Abfahrt/Abrechnung, Pannen), abschaltbar mit F1. Hauptmenü und Pause mit separaten gespeicherten Reglern für Musik, Effekte, Stimmen, Sichtfeld, Mausempfindlichkeit und Kamerabewegung. Grundlegende Controller-Eingaben für Bewegung, Blick und Aktionen. Geschwindigkeitsabhängige Cart-Radpartikel und grafikstufenabhängige Spritzer.
- Netzwerkformat unverändert (Version 12). 106 Prüfungen grün: Einstellungen/Einweisung/UI 24, Selbsttest 47, Carttest 14, Viererparty 21. UI-Layout bei 1280×720 geprüft; physischer Controller und GPU-Bild noch nicht verifiziert.

## Verbesserungsrunde 01 – echte Spielzeit und Spielfluss
- Eingabe-Spielprobe ohne Teleports oder manipulierte Einnahmen: 601 Sekunden, zwölf Fahrten, erster Tag gescheitert (150 € Fahrgeld, 4 € vor Quote, acht Zwischenfälle). 23 Stürze unterwegs und viermal zu weit entfernte Sicherung. Kein menschliches Spielen oder GPU-Bild vorgetäuscht.
- Drei Schwachstellen behandelt: Bezahlte Gäste verlassen die Sitze zusammen, schnellere Solo-Besetzung und faire Solo-Einnahmen/Diebstahl/TÜV; vorsichtiges Gehen durch Kotze ist möglich, Sprint bleibt riskant; Solo-Notsicherung am Drehwurm mit eigener elfter Durchsage und sanfterem ersten Ereignis. Koop behält die Hauptsicherung am Hof.
- CPU-Geometrieabschätzung an acht Standorten korrigiert (MultiMesh-Quellgrenzen statt leerer Dummy-Renderer-AABB): auf Hoch maximal etwa 1,58 Mio. sichtbare Mesh-Dreiecke ohne GPU-Render-/Schatten-/Spiegelstatistik. Das Dreiecks- und Draw-Call-Ziel ist laut neuer Nutzeranweisung aufgehoben.
- Netzwerkversion 13. 143 Prüfungen grün: Fokus 66, Selbsttest 47, Event-Koop 9, Viererparty 21. Beim Schließen einzelne bekannte Ressourcen-/ENet-Warnungen. Vollständige Spielprobe nach den Fixes folgt nach den neu priorisierten Blöcken A–D.

## Neue Reihenfolge ab 00:32
- [x] A Grafik: subtileres Bachufer, dichte Wegrandflächen, wärmere Buden und Hof, runde Lampen, freie Budenkamera.
- [x] B Glücksspiel ausschließlich mit fiktiver Kirmeskasse.
- [x] C Fiktives Rauchen, Cartoonbrände und TÜV.
- [x] D Roboteransager-Spruch und seltene Versprecher.
- [ ] E Wiederholte vollständige Solo- und Koop-Tage; jeweils drei Schwächen verbessern.

## Block A – Grafikfeedback vom echten PC
- Bach: deutlich schmalerer, unterbrochener, dunklerer Schaum an den Kanten, transparent auslaufende Randzone, weniger glitzernde Spitzlichter. Pfützen-, Bodycam- und Material-Glitzerfix unverändert.
- Dichte zusammenhängende Wegrand- und Wiesenbüschel, Hoch mit größerer Nahdetailreichweite; Niedrig/Mittel dünnen nur visuelle Grasinstanzen aus. 13.181 Grasbüschel im gesamten Park, keine neuen Graskollisionen.
- Budentheken mit Bechern, Verpackungen und passenden kleinen Waren; zusätzliche Werkstattkisten, Reifen und Werkzeug am Betriebshof, 16 warme Lichtquellen in den überprüften Laufbereichen. Geisterbahnfront und Brückenpfosten mit 82 runden, stromabhängigen Kugellampen. Kontrollkamera 04-buden versetzt, freie Raycast-Linie zum Motiv.
- 184 Prüfungen grün: Fokus (Grafik A, Wald, Look, Zonen, Map, Service) 58, Selbsttest 47, kompletter Routentest 58 mit fünf Straßen zu Fuß/Cart, allen Fußwegen und Bachbergungen, Viererparty 21. Netzwerkformat unverändert. Tatsächlicher Forward+-Bildvergleich weiterhin auf Nutzer-PC nötig, nicht vorgetäuscht.

## Block B – fiktives Kirmes-Spielgeld
- Einarmiger Bandit hinter der Losbude: eigene abgerundete Maschine mit Hebel, drei Einsatzknöpfen (10/25/50 €), sichtbarem Namen und Ergebnis für alle, Klemmern, Schlägen und Automatenalarm. Erwartungswert 90 % des rein fiktiven Einsatzes.
- Hütchentisch mit zwielichtigem Gast, drei sichtbar vertauschten Hütchen und tatsächlicher Kugel-Permutation. Ein korrekter Tipp kann betrogen werden; G am Betrüger gibt den Einsatz einmalig zurück. Gemeinsame Kasse, keine Echtgeld-/Kauf-/Auszahlungsfunktion.
- Kurz vor Feierabend 12-sekündige Chef-Abstimmung (J/N), Mehrheit entscheidet, bei Gleichstand entscheidet der Chef. Auszahlung/Verlust auf tatsächliche Tageseinnahmen, getrennt in Abrechnung. Automaten/Hütchen können zusammen nur höchstens die Hälfte des Spielgelds netto verspielen; Gewinne vergrößern nicht künstlich die Verlustbasis. Echte Tagesauszeichnung für höchsten Einsatz.
- Netzwerkversion 14. 144 Prüfungen grün: Glücksspiel 20, Selbsttest 47, Politur/UI/Fortschritt/Map 47, echter Zwei-Spieler-Einsatz und Gleichstand 9, Viererparty 21.

## Block C – Kirmesluft, fiktive Rauchpause
- Eigene erfundene Schachtel „KIRMESLUFT“ mit begrenztem Inhalt und vier echten Physik-Kippen, sichtbar in Hand und Ego-Sicht. R nimmt/aktiviert einen Spielzug, kurzer Atemwolken-Effekt, kurz schnellere Reparaturen, danach Husten. C schnippt, H steckt einer nahen Aushilfe zu, normale E-/Linksklick-Physik bleibt. Verbrauchte Kippen können nicht wieder angezündet werden und räumen sich abseits der Hände auf.
- Drei abstrakte Spielbrandstellen (Müll, Ölfass, Zuckerwatte) mit lokalen Flammen, Licht und Knistern, über normalen Wassereimer löschbar. Cartoon-Knall im Bereich von Spielmotor und Spiel-Tank schleudert nahe Figuren physikalisch um, keine dauerhafte Sackgasse. TÜV zieht bei erwischter brennender Kippe 20 € einmal je Aushilfe ab. Ausschließlich fiktive Spielmechanik.
- Vielfältige Spielgeräusche neu selbst erzeugt (Klick, Atem, Husten, Knistern), Welt/Kamera-Layer der kleinen Props erhalten.
- Netzwerkversion 15. 148 Prüfungen grün: Rauchtest 24, Selbsttest 47, Werkstatt/UI/Cart/Map 49, echte Client-Host-Übergabe, Glut und Reparaturhilfe 7, Viererparty 21. Einzelne bisherige ObjectDB-Ressourcenwarnungen beim Schließen bleiben für E.

## Block D – Ansager im Angebot
- Die ursprüngliche deutsche Roboterstimme bleibt. 7,6 Sekunden nach der ersten Schichtbegrüßung genau einmal der gewünschte Spruch: „Der Ansager wurde eingespart. Ich war im Angebot.“ Mit Untertitel, Host für alle.
- Spätere TÜV-, Sturm- und Feierabenddurchsage können mit 5,5 % Wahrscheinlichkeit eine passende, verständliche Versprecher-Variante enthalten. Drei neue Varianten mit derselben Stimme, keine Veränderung der spielwichtigen Information.
- Netzwerkversion 16. Eigene neue Texte/Sprachsynthese mit dem bereits dokumentierten Generator.
- 87 Prüfungen grün: Ansager/Ton 16, Selbsttest 47, tatsächlicher Host-Client-Spruch 3, Viererparty 21.

## E01 – vollständige Solo- und Viererschicht
Echte Eingabe-Bots, keine Teleports während der Schicht, keine manipulierten Einnahmen. Solotag: 235 € verdient, 205 € vor 300er Quote, gescheitert. Vier echte LAN-Spielinstanzen: alle sahen dieselbe Abrechnung, 408 € verdient, 353 € vor 650er Quote, gescheitert; Riesenrad 192 €, Hilde/Spuk 0 €. Je acht Zwischenfälle, Solo-Einweisung vor 90 s fertig. Beide Tagestests beendet, nicht als bestandene Quote ausgegeben.

Drei größte Schwachstellen:
1. Besucherfluss: ab Fahrt 3 nur 1–3 Gäste. Alte Eingangsspur kreuzte tatsächlich eine Bank (3 Kollisionshits). Neue Spur frei (0), festhängende Boarding-Gäste neu einordnen, abseits verklemmte Abreisende freigeben, bezahlten Sitzstatus auch im Netz synchronisieren. Isolierter Flow-Test vor und nach Aussteigen jeweils 12 belegte Sitze.
2. Bedienung/Lesbarkeit: verfehlte Bügel und abgebrochene Reparaturen. Treffbereich der drei Pultknöpfe erweitert, exakt anvisierte Pulte vor durchlaufenden Gästen priorisiert, kurze Zielwackler beim Halten toleriert. Einweisung erklärt automatisches Einsteigen; Abrechnung mit 15 Zeilen scrollt, keine überdeckenden Menü-/HUD-Layer. Beitritt zur Abrechnung erhält Ergebniszustand; Abmeldung wird nach Transportabmeldung synchronisiert.
3. Nebenfahrten: zwei Koop-Rollen scheiterten an Zugängen. Tatsächlicher Rampentest zeigte eine echte Blockade durch das Hilde-Wartungspult **direkt am Rampenausgang**. Wartungspult neben den Gang versetzt, Kettenteil und aussteigende Gäste erscheinen auf statt unter der erhöhten Plattform. Neuer Rampentest läuft bis zum Pult und startet die Fahrt; Spukpult ebenso zu Fuß erreicht. Kleine Wegweiser; Probe plant blockierte Rasterzellen neu.

Netzwerkversion 17. Erst die nächste volle Runde zeigt, wie stark sich die echte Quote durch diese Fixes verbessert.
E01 Fix-Abnahme: 143 Prüfungen grün (19 gezielte Flow-/Pult-/Zugangs-/Layout-Prüfungen, 47 Selbsttest, 36 Fahr-/Map, 6 echter Beitritt zur Abrechnung/Weiterstart/Abmeldung, 21 Viererparty, 14 Politur). Dazu die fünf vollständig durchgelaufenen Tages-Spielinstanzen oben. Glitzer- und Pfützenshader unverändert.

## E02 – Fahrgast-Takt, Bedienung und weniger Sturz-Warteschleifen
Erneuter voller Tag mit derselben Seed, fünf echte Spielinstanzen (Solo und LAN-Crew mit vier Personen). Solo: 236 € verdient, 206 € vor 300er Quote, -94 € nach Quote. Crew: 601 € verdient, 571 € vor 650er Quote, -79 € nach Quote; erstmals alle drei Nebenfahrten aktiv (Riesenrad 154 €, Hilde 157 €, Geisterbahn 25 €). Alle Clients sahen dieselbe Kasse und Abrechnung. Noch fehlt Geld; der vorherige Runde-E01-Wert von 408 € brutto im Koop ist deutlich verbessert, keine bestandene Quote behauptet.

Drei größte Schwachstellen:
1. Trotz voller Schlange fuhr die Spielprobe durch einen alten Beladezeitstempel ab Fahrt 3 mit nur ein bis zwei Gästen. Probe wartet jetzt auf eine vernünftige Besetzung, zählt nur unbezahlte Gäste und steht für die Bedienung vor dem Pult. Anzeige zeigt jetzt zugleich bereitstehende und wartende Gäste. Erst nächste volle Runde quantifiziert die Wirkung.
2. Solospieler stürzte unterwegs zwölfmal, Host neunmal. Erster Solotag gibt Wartenden 25 % länger Geduld; wütende Gäste dürfen weiterhin umschubsen, aber nicht mehrere direkt hintereinander denselben Spieler zu Boden halten (10 s solo, 8 s Team pro Person). TÜV-Hinweis zeigt optionale Bestechung ohne offene Gäste; Sicherungs-/Tape-Hinweis nennt den Ort. Getrennte HUD-Spalten halten Bedienhinweis, Status, Warteschlange und Münzwurf bei 1280×720 auseinander.
3. Der Testfahrer stand am real erreichbaren Cart-Rand 1,69 m vom Mittelpunkt, der Test wollte trotz zulässigen Einsteigens aus 3,8 m noch näher heran. Das Cart steht nun in Ausfahrtrichtung; Probe steigt vom erreichbaren Rand ein, folgt den beschilderten Straßen mit sinnvollerer Wegwahl und plant bei fehlendem Fortschritt neu. Wirkliches Einsteigen vom Rand separat geprüft. Der Wheel-Weg nutzt vorhandenen Fußweg statt mehrfacher versuchter Flussquerung.

Kein veränderter Netzpaketaufbau, VERSION bleibt 17. Abnahme: 130 Prüfungen grün (62 Fokus Chaos/Gäste/UI/Politur/Cart, 47 Selbsttest, 21 echte Viererparty), zusätzlich fünf vollständige Tagesdurchläufe oben. Selbsttest inklusive Dixi beim ersten Versuch grün. Vereinzelte Ressourcenwarnungen beim Schließen bestehen noch. Schutzshader unverändert.

## E03 – erster bestandener Tag allein und zu viert
Gleiche Seed und vollständiger echter Eingabe-Durchlauf, kein Geld gesetzt, kein Teleport während der beiden Schichten. **Solo tatsächlich Tag 1 geschafft**, 651 € Fahr-/Bonuseinnahmen, 596 € nach Abzügen vor 300er Quote, 296 € bleiben übrig; sechs Fahrten, zwei Gäste versteckt, alle acht Zwischenfälle, Einweisung nach spätestens 90 s fertig. **Crew4 ebenfalls geschafft**: 779 € Einnahmen, 749 € vor 650er Quote, 99 € übrig. Alle drei Clients sahen dieselbe Abrechnung; vier Personen auch im Host-Ergebnissnapshot. Riesenrad 165 €, Hilde 113 €, Spuk/Service noch 0 €. Keine Quotenwerte gesenkt. Damit erstmals beide normalen Schichten gewonnen, spätere Tage separat messen.

Drei größte Schwachstellen:
1. Solo sieben Wegblockaden, Host fünf; Rolle 1 erstmals 63 m tatsächlich vom Hauptplatz zum Hof gefahren, danach 573-mal keinen Fußweg gefunden. Ein unter den Schaukeln platzierter alter Bankkörper stand im Wartungsring. Bank samt eigener GLB-Geometrie und Collider vom Punkt (-51,5; -14) zum Ruheplatz (-58; -17) versetzt. Reproduzierbare Blender-/Map-Quellen; gegenüber der vorigen GLB nur 2.387 von 7.497.116 Bytes geändert, Anzahl Meshes, Knoten und Materialien unverändert; in park.json nur Collider 67. Probe behandelt Pulte/Banken/Carts nicht mehr als begehbare Dächer und sucht auch vom gerundeten, ungünstigen Standpunkt echte benachbarte freie Zellen. Host prüft beim Cart-Ausstieg den Spielerkapselraum und wählt bei versperrter Seite eine freie Alternative. Dienstweg über reale Eingaben: 24/24 Sitzradialzugänge frei und echter Rundgang bis hinter den Drehwurm. Der frühere Cart-Ausstieg neben dem Pult kollidiert nachweislich, der neue setzt auf freie Seite. Kiste nach 63 m tatsächlicher Cart-Fahrt zum Betriebshof zu Fuß erreichbar. Erste Probe zeigte eine weitere echte Schwäche: Beim beladenen Cart überstimmte die Wahl der Ladefläche das anvisierte Cockpit. Nun sind beide Zielpunkte unterscheidbar. Zweite Probe lieferte die Kiste mit realen Eingaben (83 m Fußweg, insgesamt 71 m Cart-Distanz, 75 € Auszahlung), der Testfahrer musste den letzten Teil nach einem Fahrmanöver-Timeout tragen; keinen durchgehend gelungenen Cart-Ausflug behauptet.
2. Alle drei Clients meldeten 0 € Tageseinnahmen, obwohl Kasse und Resultat korrekt waren; die Einweisung hatte damit keinen echten Einnahmenwert. Host synchronisiert diesen Wert, Einweisung nennt sinnvoll besetzte Sitze vor dem Start und die vier Arbeitsplätze für Teams. Neuer Rejoin-Test prüft auch den Einnahmenwert.
3. Das bisherige Pausenmenü hielt selbst die Solouhr nicht an, sondern deaktivierte nur die Eingabe. Offline-Spiel hält nun die Szene tatsächlich an; Escape/Controller-Start und Einstellungen bleiben bedienbar. Im LAN/Internet läuft die gemeinsame Schicht unverändert weiter und das Menü sagt das.

Netzwerkversion 18 wegen geänderter Platzkollision und Einnahmenfeld. Testinfrastruktur kann jetzt aufeinanderfolgende vollständige Tage mit echter Abrechnung und Folgejob testen; bei Kündigung wird nicht automatisch Geld oder Fortschritt erfunden. Abnahme: 163 grüne Prüfungen in den gezielten und Regressionstestläufen (erste Servicefahrt fehlgeschlagen, nach Zielwahlkorrektur echte Lieferung und beide Cart-Ziele grün), inklusive Selbsttest 47 beim ersten Versuch, späterem Beitritt zur Abrechnung mit Einnahmenwert, Viererparty und tatsächlich weiterlaufender Koop-Uhr in Pause. Zusätzlich Windows-Exportpreset als PCK exportiert (51 MiB), aus einem leeren Verzeichnis allein mit dem exportierten Paket gestartet und 13 Mapprüfungen grün. Windows-EXE selbst bleibt mangels Windows-Exporttemplate und Windows/GPU ungetestet. Vereinzelte Ressourcenwarnungen beim Schließen in anderen Testprozessen bestehen weiter; verbose Selbsttest und beide verbose Hosttests diesmal ohne Leckwarnung. Schutzshader unverändert.

## E04 – zwei echte Tage hintereinander, faire Teamsteigerung
Andere Seed 20261225, vollständige Serien ohne Teleport/Geldsetzung im Tageslauf. Solo Tag 1: 766 € verdient, 436 € Rücklage nach Quote300. Tag 2: 717 € verdient, 33 € Diebstahl, mit echter Rücklage 420 € nach Quote700; allein am zweiten Tag 16 € zu wenig verdient, aber die vorherige Schicht hat ihren Sinn. Beide Solotage geschafft (14 Fahrten und 16 Ereignisse), **keine Wegblockade**.
Vierer-LAN Tag 1: 807 € verdient, 75 € echter Service, 20 € gestohlen, 212 € nach Quote650; alle drei Nebenfahrten aktiv. Tag 2: 955 € verdient, 75 € Service, 33 € Diebstahl, damit 1.209 € einschließlich Rücklage vor der bisherigen 1.450-€-Quote, **-241 € und gefeuert**. Alle vier blieben verbunden und alle Clients sahen dieselbe Abrechnung einschließlich Einnahmen. Nebenfahrten am Tag 2: 186/177/30 €. Keine offen liegenden K.O.s/Strafen. Eine abgeschlossene Serie ist keine bestandene Quote.

Drei größte Schwachstellen:
1. Die alte Teamformel multiplizierte schon steigende Soloziele, obwohl zusätzliche Fahrgeschäfte eine begrenzte parallele Kapazität haben. Tag-1-Quoten aller vier Teamgrößen (300/400/550/650) sowie alle Soloquoten unverändert; ab Tag 2 additive Teamzuschläge plus moderat wachsender Teamanteil. Neue Viererquote Tag 2: 1.100 €; mit dem **gemessenen** Spielablauf wären 109 € geblieben, keine nachträglich bestandene Schicht behauptet. In der Abrechnung ab Tag 2 steht die Rücklage vom Vortag, damit die Zahlen auch wirklich die Restkasse ergeben. Nächste Mehrtagesserie prüft diese Änderung.
2. Rolle 1 lieferte nun beide echten LAN-Servicekisten (je 75 €), am zweiten Tag beide 63-/59-m-Cartstrecken vollständig gefahren. Am ersten Tag beim Rangieren am Hof ein Timeout, letzte Strecke zu Fuß. Spielprobe rangiert mit Rückwärtsgang, langsamer an engen Kurven und am Ziel, misst Fortschritt entlang der tatsächlichen Strecke. Gezielte Probe danach vollständig bestanden: zwei echte Cartstrecken (117 m gemessene Cart-Distanz), danach nur 33 m Fußweg insgesamt, Auftrag ausgeliefert, 75 € tatsächlich bezahlt, keine Trouble-Meldung.
3. Einmal trotz Blick auf Tempohebel als Hängen erkannt, weil bewegte Schaukel den Pult-Zielwert überbot. Präzise anvisierte Pultknöpfe werden jetzt separat vor Schaukeln/Gästen ausgewählt; deutliche Schaukelziele bleiben greifbar. Wartungsbonus zeigt im HUD tatsächlich bezahlte Einnahmen als 0–30-€-Fortschritt, auch bei Clients. Tipp zur Nebenfahrtsreparatur verweist auf Wartungsschild statt alle Pannen gleich zu erklären.

Netzwerkversion 19 wegen erweitertem Ereigniszustand (Bonus-Startwert) und Teamquote. Test-CLI erlaubt nun auch echte Serien mit genau zwei oder drei Spielern. Abnahme: 141 grüne Prüfungen (57 Fokus, 47 Selbsttest beim ersten Versuch, 11 echter Host-Client-Strom-/Bonuszustand, 22 Viererparty, 4 Abrechnungslayout); plus 22 grüne Wiederholungs-Prüfungen derselben Viererparty nach einer gelegentlichen ENet-Abmeldewarnung im ersten Lauf. Wiederholung ohne Fehler/Leckwarnung. Die erste Warnung und sporadischen Ressourcenwarnungen anderer Testläufe bleiben offen, nicht als behoben ausgegeben. Zehn vollständige Basis-Tagesschichten der fünf Spielinstanzen oben; neue Quote muss in der nächsten tatsächlichen Serie noch gewonnen werden. Schutzshader unverändert.

## E05 – echte dritte Soloschicht, bestätigte neue Viererquote und Spuk-Balance
Solo mit Seed20261225 erneut vollständig, drei aufeinanderfolgende Tage ohne gesetztes Geld oder Teleport im Tageslauf: Tag1 864 € verdient, 519 € nach Quote300 (TÜV15, Diebstahl30); Tag2 806 €, 592 € nach Quote700; Tag3 833 €, 189 € nach Quote1200. 18 Fahrten und 24 Ereignisse über 1.092 Sekunden, keine offenen KOs in Abrechnung. **Alle drei Soloquoten bestanden, nicht gesenkt.**
Echte Viererinstanzen: Tag1 812 € verdient +75 € Service -30 € Diebstahl, 207 € nach Quote650. Tag2 938 € verdient +75 € Service +207 € Rücklage -22 € Diebstahl =1.198 € vor der neuen 1.100-€-Quote, **98 € Überschuss, neue Quote tatsächlich geschafft**. Alle vier bei beiden Abrechnungen, Clients identische Einnahmen/Kasse. Der dritte Teamtag wurde tatsächlich gestartet, aber bei ca. 181 Sekunden Spielzeit durch eine Executor-/Turn-Unterbrechung beendet; keine Abrechnung, kein behauptetes Ergebnis. Vorher schon unterbrochene erste Solo-Probe separat verwahrt. Zwei vollständige Teamtage und drei Solotage sind nachweisbar, Tag3 im nächsten Durchlauf wiederholen. Die Cart-Lieferrouten aus E04 in echtem LAN nun tatsächlich vollständig durchfahren; der Kurier lieferte an allen drei Tagen jeweils 75 € vor der Unterbrechung.

Drei größte Schwachstellen:
1. Geisterbahn-Einnahmen deutlich unter den anderen Fahrgeschäften (Tag1 22 €, Tag2 38 € gegenüber z.B. 177/159 €). Konkreter Konstruktionsfehler: über 110 m Hin-/Rückfahrt bei 1,4 m/s dauert rund 81 s; Verschleiß .015×.88 löst nach rund 76 s zwingend eine Panne aus, noch bevor eine normal gefahrene erste Runde ausgezahlt werden kann. Spukwagen fährt nun 1,65 m/s, Verschleiß wird der langen Strecke angepasst. Stufe 1/2 sollen eine ganze normale Runde vor Panne erlauben, Stufe 3 bleibt riskant, Schmierfett lohnt sich. Der echte beschleunigte Rundentest ohne vorgefülltes Zeit-/Geldkonto bestätigte Stufe 1/2 je 57 € vor der ersten Panne; Stufe 3 löste mit Gästen den Teilflug aus, mit Schmierfett war eine volle schnelle Runde möglich. Keine Fahrgelder künstlich erhöht oder Quoten wegen des unterbrochenen dritten Teamtags erraten; die bessere Spukleistung muss im nächsten Durchlauf gemessen werden.
2. Gelegentliche ENet-Abmeldewarnung trotz grüner funktionaler Checks (E04). Häufige Host-Welt-, Zustands- und Bewegungsnachrichten nur an tatsächlich verbundene ENet-Peers senden, veraltete Kanäle beim Verlassen auslassen; Relay-Logik bleibt auf der vorhandenen Peer-Schnittstelle. Gezielter echter Drei-Instanzen-Test: Client geht mitten während Fahrt raus und tritt erneut bei; andere spielen weiter und Kasse/Tag bleiben erhalten. Keine Anti-Cheat- oder Internet-Behauptung.
3. Bestehende Voice-Figur zeigte bisher nur gelben Namen, Mund reagierte nicht auf Sprachpakete; PTT startete lokale Mikrofonsammlung auch bei losgelassenem V. Aufnahme jetzt nur bei aktiver PTT bzw. bewusst offenem Modus, Puffer beim Loslassen verwerfen, Audiobus beim Beenden sauber räumen. Vorhandener tatsächlicher Sprachpegel steuert Mund und dezente Gesichtsspannung, K.O.-Gesicht bleibt unabhängig; Angst beim Hängen/Fahren auch bei entfernten Figuren korrekt. Kein neues Musik-/Tonmaterial erzeugt. Bone- und Schaltertests grün; reale Mikrofonhardware weiterhin ungetestet. Wiederholte verbose Testläufe zeigten zudem konkrete AudioStreamWAV-/PlaybackWAV-Restressourcen von Coin/Spark/Crash beim Schließen. Feierabend-Knopf, Fenster-Schließen und Dev-Tests räumen nun laufende vorhandene Playbacks und Cache vor dem tatsächlichen Quit auf. Derselbe Fahr-/Fortschrittstest danach ohne Leak-Warnung, nicht als Garantie für jeden Schließfall ausgegeben.

VERSION20 wegen Verbindungs-/Zustandsverhalten. Abnahme: 165 grüne Prüfungen (46 Fokus, 47 Selbsttest nach Kamera-Startkorrektur, 8 tatsächlicher Mid-Ride-Reconnect mit drei Personen, 22 Viererparty, 22 Zweier-Koop inklusive sichtbarer Mundbewegung auf empfangene Sprachpakete und Abmeldung, 20 UI/Pult), zusätzlich 33 grüne Audio-Schließregressionen; also 198 grüne ausgeführte Checks. Wiederholte Selbsttests nach Pult-Zeitfehler prüfen exakte anvisierte Kameraposition, keine Prüfungen gestrichen. Normale ENet-Abmeldung vor Quit, HUD fragt inaktive Verbindung nicht mehr nach ID; drei Reconnect-Rollen schließlich funktional grün und beide Clients sauber. Eine gelegentliche ENet-Kanalwarnung des Hosts beim fast gleichzeitigen Abmelden bleibt trotzdem offen; Viererparty und finaler Zweier-Nettest ohne Fehler/Leakwarnungen. Audio-Leakursache konkrete WAV-Ressourcen, Wiederholung Fahr-/Fortschritt und finaler Selbsttest ohne Leakwarnung. Der unterbrochene dritte Teamtag wird nicht als bestanden behauptet. Schutzshader unverändert.

## E06 – ganze Viererserie bis Tag drei und präziserer Arbeitsplatz
Tatsächliche Solo-Schicht mit neuem Seed20261226: 803 € verdient, 30 € Diebstahl, 473 € nach Quote300, sechs Fahrten, acht Ereignisse, keine KOs in der Abrechnung. Vollständige Vierer-Serie mit Seed20261225 auf unverändertem E05-Stand (alle vier Prozesse jeweils echte 3×360s):

| Tag | Fahr-/Bonuseinnahmen | Service | Vortagsrücklage | Diebstahl | Vor Quote | Alte Quote | Ergebnis |
|---|---:|---:|---:|---:|---:|---:|---:|
| 1 | 931 | 75 | 0 | 30 | 976 | 650 | +326 |
| 2 | 1047 | 75 | 326 | 33 | 1415 | 1100 | +315 |
| 3 | 939 | 75 | 315 | 36 | 1293 | 1650 | −357 |

Alle vier Instanzen sahen alle drei Abrechnungen, Tag3 endete mit echter Kündigung. Drei Service-Lieferungen, sechs vollständige Cart-Strecken/357 Meter, 24 Ereignisse über drei Schichten, keine sichtbaren KOs an den Tagesenden. Nebenfahrten brachten an Tag1 167/115/153 €, an Tag2 161/123/156 €, an Tag3 148/154/192 € (Rad/Hilde/Spuk). Spuk-Fix E05 damit im wirklichen LAN-Tageslauf bestätigt; früher am ersten Tag nur 22 €. Keine Wegblockade oder Verbindungswarnung in dieser Serie. Host hatte noch zwei Stürze unterwegs, zwei Hebel-Ziel-/zwei Reparaturabbrüche und je ein verfehltes Bügel-/Hebelziel. Rolle1 einmal zu weit von der Sicherung, Rollen2/3 keine Trouble-Einträge.

Drei gezielte Verbesserungen:
1. Tag3-Ziel war trotz neuer Spukeinnahmen unerreichbar in dieser tatsächlichen Serie. Solo 1200 € bleibt, je zusätzliche Aushilfe 25 € mehr (1200/1225/1250/1275). Die gemessenen 1293 € hätten 18 € Überschuss gebracht; noch **kein tatsächlicher Sieg mit der neuen Quote behauptet**. Tag1/2 unverändert. Spätere Quoten und andere Teamgrößen weiter tatsächlich prüfen.
2. Kamera-Recoil ist rein optisch; die Interaktionsrichtung folgt der geglätteten Sicht vor dem zufälligen Wackeln. Pultknöpfe etwas großzügiger, vertikal (nicht horizontal) toleranter, wenn man gerade von einer Kante tritt. Reproduzierter ehemaliger Fehltreffer bei x−53,25671/z1,092991: Körper fällt während Zielausrichtung ca. 38 cm ab. Ursprünglicher kreisrunder Trefferbereich versagte, neuer Test vom selben Stand und mit anschließendem Renderwackeln grün. Benachbarte Knöpfe bleiben getrennt, langer Blick weg bricht Reparatur weiter ab.
3. Bei Rad/Hilde/Spuk zeigt der Status vor Ort nun bezahltes Fahrgeld, Verschleiß und Abkühlung auf Stufe0. Nahe Panne wird zuerst angezeigt, weitere Pannen nur als Anzahl. Von fern wird die nächste statt willkürlich die erste Panne angezeigt. Layout bei 720p mit gleichzeitigem Bonus-/Fahrtstatus geprüft; kein neues Gameplay-System oder Netzwerkpaket.

Abnahme: Import, 43 Fokusprüfungen (nach Behebung der zwei neuen Pult-Regressionsfehler), 47 Selbsttest beim ersten finalen Versuch, 22 Viererparty und 22 Zweier-LAN-Checks grün, insgesamt 134. Finale Testlogs ohne ERROR/WARNING/Leak-Warnung. Netzwerkformat und VERSION20 unverändert, Quote wird weiterhin vom Host festgelegt; Schutzshader unverändert. Eine früher sporadische Host-Abmeldewarnung bleibt als bekanntes Risiko, trat in E06 nicht auf. 13 vollständige Prozessschichten, davon eine Solo- und drei gemeinsame Viererschichten. Reale Grafikkarte, Internet-Relay und Windows-EXE weiter ungetestet.

## E07 – echte Zwei- und Dreier-Tage, Service und sichere Netzwerkwerte
Seed20261227, echte vollständige 360s-Schicht je Teamgröße, ohne manipuliertes Geld oder während des Tages gesetzte Spielerpositionen:

| Crew | Einnahmen | Service | Diebstahl | Quote | Restkasse |
|---|---:|---:|---:|---:|---:|
| Solo | 734 | 0 | 30 | 300 | +404 |
| Zwei | 761 | 75 | 30 | 400 | +406 |
| Drei | 887 | 75 | 30 | 550 | +382 |

Alle sechs Prozessschichten erreichten ihre Abrechnung; alle drei Quoten gewonnen. Je acht Zwischenfälle, null offene KOs bei Abrechnung. Beide Teams tatsächlich eine Servicefahrt/119m Cart mit zwei vollständigen Strecken und Hauptsicherung repariert. Geisterbahn im Zweierteam 171 €, im Dreierteam 170 €, Riesenrad dort 171 €. Keine Weg- oder Pultzielmisses mehr in den drei E07-Tagen. Solo fünf NichtaufdenBeinen; Zweierhost sieben plus einen Sitzreparaturabbruch, Dreierhost zehn plus einen Sturz unterwegs; Clients ohne Trouble-Einträge. Quoten unverändert. Kein ENet-/Ressourcenfehler in diesen Tagesläufen. E06-Pultverbesserung damit im tatsächlichen Spiel erneut beobachtet.

Drei Verbesserungen aus der Runde:
1. Bisher nur das Ziel im Service-HUD, obwohl zwei Aufträge pro Tag möglich sind. Nun steht auch Abholung (Hof), persönlicher Transportauftrag, anderer Träger/Fahrer, Kiste auf Cart oder verlorene Kiste mit Entfernung im vorhandenen HUD; nach Lieferung erscheint das neue Ziel. Beim tatsächlichen LAN-Test wurde ein weiterer Fehler aufgedeckt: dieselbe aktive Servicekiste wurde bei Respawn von einer Attraktion an den Hof über die ganze Map interpoliert, obwohl am Host schon korrekt zurückgesetzt. Prop-Snap bei mehr als 7 m Sprung, auch im ersten freien Physiktick nach zuverlässiger Freigabe und Weltpaket, normale kleine Bewegungen bleiben interpoliert. Freie Kistenposition im Client-HUD aus empfangener Host-Snapshotposition. Test zeigt Träger am Host, eigenes Ziel am Gast, exakt ausgezahlte 75 €, neue Kiste tatsächlich am Hof ohne Fernflug, Folgeauftrag und normale Abmeldung.
2. Die Abrechnung zeigt nun tatsächlich bezahltes Fahrgeld für Riesenrad, Hilde und Geisterbahn einzeln, statt alles unter „Nebenfahrgeschäfte“ zu verstecken. Geldsumme unverändert, besonders lange Abrechnung weiterhin scrollbar und alle Aktionsknöpfe erreichbar.
3. Host/Clients weisen beschädigte Bewegungs-Samples ab (NaN, nichtendliche Werte, Nullquaternion, weit außerhalb des Platzes); Host lehnt fehlerhafte Wurfvektoren, Wasser-Nullrichtung und offensichtlich ungültigen Wasserstart ab, bevor Hände/Kasse/Physik verändert werden. Normale Bewegungen und Würfe bleiben erhalten. Echte Zweier-Wertprobe weist drei tatsächlich empfangene ungültige Samples, unveränderten vollen Eimer und korrekten anschließenden Wurf nach. Kein Anti-Cheat- oder Internet-Sicherheitsversprechen.

VERSION21 wegen geänderter Annahme der Netzwerkwerte; Paketform unverändert. Abnahme 173 reguläre grüne Prüfungen (54 Fokus, 9 echter Zweier-Werttest, 47 Selbsttest, 22 Viererparty, 22 Zweier-LAN, 19 finaler Cart-/Service-Zweier-LAN), plus 103 grüne final wiederholte Prüfungen nach Service-Prop-Snap (34 Fokus, 47 Selbsttest, 22 Zweier-LAN). Insgesamt 276 grüne ausgeführte Checks; fehlgeschlagene Vorläufe nicht mitgezählt. Erster Cart-Gast verpasste Auszahlung beim direkten Host-Quit; Host-Test wartet jetzt auf echte Client-Abmeldung. Zweiter Cart-Test deckte den Folgeauftrags-/Teleportfehler auf, nach tatsächlicher Diagnose behoben. Finaler alter Zweier-Test prüft Sitzarray UND sichtbaren Gastzustand mit begrenztem Poll statt festem .6s Delay; Wiederholung vollständig grün. Keine Prüfungen gestrichen. Finale Import-/Testlogs ohne ERROR/WARNING/Leak. Schutzshader unangetastet. Internet-Relay, reale Mikrofone und echte GPU weiterhin ungetestet.

## E08 – Lieferweg-Falle gefunden, Nebenfahrten optisch im Koop ausgerichtet
Solo Seed20261228: vollständige Schicht, 797 € verdient −30 € Diebstahl, +467 € nach Quote300, sechs Fahrten, acht Ereignisse, null offene KOs. Vierercrew wie in E06 mit Seed20261225 ohne neue Taktik oder Käufe: erster Tag 928 € verdient +75 € Service −30 € Diebstahl, +323 € nach Quote650. Zweiter Tag 790 € verdient +323 € Rücklage −33 € Diebstahl =1080 € vor Quote1100, **20 € fehlten**. Alle vier sahen dieselbe Abrechnung, tatsächliche Kündigung; die Serie endete regulär nach zwei Tagen. Der dritte Tag mit neuer Quote wurde nicht erreicht, bleibt ausdrücklich unbewiesen. Neun vollständige Prozessschichten, 16 gemeinsame Mannschafts-Ereignisse und acht Soloereignisse.

Der Grund für den zweiten Teamtag ist konkreter als die Quote: Fahrer 1 fuhr beide Cart-Abschnitte, die Entladebestätigung kam aber später als die kurze feste Pause der Spielprobe. Die Probe wertete die Kiste voreilig als nicht erreichbar, lief mit ihr vor das Geisterbahnpult und versuchte 212-mal, mit vollen Händen den Schalter zu bedienen. Auch Sicherung einmal dadurch verfehlt. Spuk brachte deshalb 0 €, kein Service bezahlt. Die anderen beiden Fahrgeschäfte brachten 185/153 €, deren Spieler hatten keine Trouble-Einträge. Kein weiterer Anlass, das Teamziel künstlich zu senken: die vorherigen Teams haben es bei normaler Arbeit geschafft. Host hatte unter anderem drei Stürze, eine schlechte Sitzreichbarkeit und einen Hebelfehltreffer; Solo verfehlte einmal die lokale Sicherung beim Heruntertreten von einer Kante.

Drei gezielte Verbesserungen:
1. Transportprobe wartet jetzt auf echte Host-Bestätigungen beim Greifen, Ein-/Aussteigen, Beladen/Entladen und Liefern statt kurzer fixer Sleeps und kann eine abgebrochene gewöhnliche Lieferung mit normaler E-Eingabe abstellen. Erst danach weitere Aufgaben beginnen. Keine Gratislieferung, kein manipuliertes Geld, keine Teleports im Tageslauf. Beide bislang weniger geprüften tatsächlichen höheren/niedrigen Servicewege einzeln getestet: Hilde und Riesenrad jeweils real vom Hauptplatz zum Hof und mit geladenem Cart/zu Fuß zum Ziel, je 75 € und zwei Cart-Teilstrecken, keine Trouble-Einträge. Zusätzlich echter Zweier-Hilde-LAN-Lieferweg bezahlt und Hände nach Lieferung frei. Die in älteren Proben ausgegebenen „Cart-Weg Meter“ sind Summen der Endpunktabstände je Strecke, nicht exakte kurvige Pfadlängen.
2. Mit Kiste/anderem Gegenstand vor einem aktiven, blockierten Pult zeigt HUD „Hände voll“ und die vorhandene Loslassen-Taste, nicht bloß ein unverständliches neutrales Ziel. Inaktive unsichtbare Sicherung erzeugt keine falsche Meldung. Schalter an Event-/Nebenstationen tolerieren etwas vertikales Heruntertreten, horizontal unverändert. Tatsächlich verfehlte Solo-Sicherungsposition wiederholt und grün. Beim Stromausfall zeigt HUD die nächste arbeitsfähige Aushilfe und Luftlinienentfernung zur existierenden Sicherung (solo lokale Notsicherung); Host/Client tatsächlich getestet, keine neue Sicherungsregel oder Fernbedienung.
3. **Echte Koop-Optikdiagnose:** alle drei Nebenfahrten auf Stufe2, zwei reale Gäste pro Fahrt, 100 Netz-/Renderpositions-Messungen pro Attraktion. Vorher glitten Clients bis 0,574m aus der Riesenradgondel, 1,492m aus der Achterbahn und 0,619m aus dem Spukwagen, auf Hilde auch 0,2803 rad Drehfehler. Client-Gast sitzt nun direkt im selben lokal interpolierten Sitz wie das gerenderte Fahrzeug; Interpolationsupdate vor Gondeln/Gast-Rig, Host-Physik unverändert. Gleiche echte LAN-Messung danach je100 Samples, bei allen drei tatsächlich 0,000m Positionsabweichung und Winkel unter .001 rad. Keine Grafikaufnahme behauptet; dies sind geometrische Messungen der lokalen Rendermodelle.

Import und **209 reguläre grüne Prüfungen** (55 Fokus, 10 zwei echte Servicewege, 6 echter Hilde-Service-LAN, 7 Sitzsync-LAN nach Fix, 27 Nebenfahrt/Spuk-Fahrtests, 13 Event-LAN, 47 Selftest, 22 Viererparty, 22 Zweier-LAN), plus 50 erneute Fokuschecks nach kleiner Unsichtbarkeits-HUD-Korrektur =259 grüne ausgeführte Checks. Neue Sitzsync-Baseline mit drei tatsächlichen Fehldiagnosen nicht als bestanden ausgegeben; gleicher Test nach Fix grün. Kein Netzwerkpaket geändert, VERSION21 bleibt; alle finalen Testlogs ohne ERROR/WARNING/Leak, Schutzshader unverändert. Noch kein tatsächlicher Vierer-Tag3-Sieg mit neuer Quote, erneute Serie nach Zustandsbestätigungsfix nötig.

## E09 – neue dritte Teamquote tatsächlich geschafft, Mausblick und Netzrobustheit
Solo Seed20261229: 745 € Fahr-/Bonuseinnahmen −30 € Diebstahl, +415 € nach Quote300, sechs Fahrten/acht Ereignisse, null offene KOs. Vierercrew Seed20261225 erneut mit unveränderter Default-Strategie, diesmal tatsächliche volle Dreitagesserie:

| Tag | Einnahmen | Service | Vortag | Diebstahl | Vor Quote | Quote | Restkasse |
|---|---:|---:|---:|---:|---:|---:|---:|
| 1 | 940 | 75 | 0 | 30 | 985 | 650 | +335 |
| 2 | 978 | 75 | 335 | 33 | 1355 | 1100 | +255 |
| 3 | 1084 | 75 | 255 | 36 | 1378 | 1275 | +103 |

**Der neue Tag3-Zielwert von 1275 € ist erstmals tatsächlich gewonnen.** Alle vier Instanzen sahen alle drei Abrechnungen, jeweils acht Ereignisse, drei echte Servicefahrten, 18 Hauptfahrten, keine offenen KOs. E08-Problem verspätete Transportbestätigung behoben und in dieser realen Serie bestätigt, keine Ausnahme oder geschenktes Geld. Die Nebenfahrten brachten an Tag3 170/126/207 €. Kein weiterer Grund für Senkung der Ziele an Tag1–3. 13 vollständige Prozessschichten (Solo plus drei echte Vierertage). Solo zweimal Bügel-Fehltreffer, Host einmal Hebel, zweimal Sitzreparatur abgebrochen, mehrmals erwarteter Knockdown; eine Sicherung für Rolle1 zu weit und ein einmalig stockender Rampenabschnitt für Rolle3.

Verbesserungen:
1. Pult-Eingabe noch besser: tatsächliche Baseline-Messung am stabilen Fehltrefferstand zeigte nach 180° Mausbewegung und zwei headless Prozessframes noch 142,54° Zielabweichung beim verzögert nachziehenden Laufblick. Jetzt folgt beim **Laufen** die Basis des Blicks direkt dem Mausinput; Bob/Kamerawackeln und bestehende weichere Sitz-/Cart-/Ragdollkamera bleiben erhalten. Dasselbe Messverfahren danach 0,0198° Abweichung und korrekt erkannte Taste. Erhöhter Hebelstand aus tatsächlicher Serie lag genau außerhalb der früheren Reach-Grenze; Reichweite jetzt 3,0m statt 2,7m bei unverändert schmalem horizontalem Trefferbereich. Beide Baseline-Gegenproben nach Fix grün, keine Behauptung über GPU-Frametime.
2. Tatsächlicher Hilde-Rampenzugang im Dev-Lauf jetzt bis über die obere Kuppe/höhengeprüft statt bereits bei engem horizontalem Abstand am Hang auf „erreicht“ zu gehen. Mitte sowie zwei seitliche Ansätze ±0,65m bis zur Wartungsstation real gelaufen und grün, keine Map- oder Kollisionsänderung nötig. Bestehende automatische Wegprobe meldet bei Blockade nun die echte Position/Zielkoordinate. Ragdoll-Diagnose aus echter schneller Fahrt im Zweier-LAN (Stufe4, Auswurf über normale Host-Logik): 120 Messungen, größte vorübergehende Distanz zum letzten Host-Snapshot 1,282m im Flug, am Boden über letzte 20 Samples höchstens 0,015m. Kein Nachweis eines dauerhaften Liegepositionsproblems in diesem Fall; keine riskante Änderung an Ragdoll-Physik.
3. Stromausfall war wiederholt nur durch lange Rückwege oder Ablauf der Zeit lösbar. Die vorhandene Hauptsicherung am Hof bleibt im Koop sofort nutzbar; vorhandene lokale Notsicherung am Drehwurm wird im Koop nun nach 12s frei (Solo weiterhin sofort), HUD zeigt Countdown/Bereitschaft. Bestehende Host-Reichweitenprüfung bleibt, keine neue Nebenmechanik oder zusätzlicher Geldbonus. Tatsächlicher Zweier-LAN: früher Client-Versuch abgewiesen, Freigabe nach zwölf echten Sekunden, Client stellt Strom vor dem Timeout tatsächlich wieder her.

Zusätzlicher konkret belegter Koop-Warnungsfix: Bei der ersten Viererparty nach den obigen Änderungen trat die alte sporadische ENet-Warnung `channel 0, max channels: 0` erneut auf. Bewegungs- und bestehende Sprachpakete laufen nun ausschließlich als Client-Eingabe zum Host und von dort gezielt mit Quell-ID an tatsächlich verbundene andere Spieler. Ein reiner expliziter Relay-Test zeigte die Warnung beim fast gleichzeitigen Quit trotzdem einmal, daher die nicht mehr benötigte automatische SceneMultiplayer-Peer-Weiterleitung vor Verbindungsstart deaktiviert. Drei echte Prozesse sahen danach jeweils die beiden anderen Bewegungen und empfingen beide bestehenden Sprach-Testpakete; 12/12 grün ohne Warnung. Auch folgende Viererparty, echte Dreier-Wiederverbindung in laufender Fahrt, alter Zweier-Test, Cart-Service, Ereignis-/Notstrom-LAN blieben sauber. Keine Behauptung, dass jede mögliche Abmelderace garantiert behoben sei; Internetserver/Mikrofonhardware weiterhin ungetestet. Keine neue Toneinspielung erzeugt. Ungültig überlaufende Wurf-/Richtungsvektoren werden zusätzlich abgewiesen; robuste LAN-Wertprobe stoppt nur den normalen Testsendeverkehr für die neun ungültigen Testpakete und unterscheidet drei Kategorien: tatsächlich je drei beim Host abgewiesen, anschließender normaler Wurf funktioniert. Frühere aggregierte Zählprüfung war auf unzuverlässiger Übertragung einmal rot, Invarianten stets grün.

VERSION23 (22 für das neue Notstrom-Annahmefenster, 23 für die hostzentrierte RPC-Routingänderung). Abnahme 209 grüne ausgeführte Funktionschecks aus den ersten Pult/Rampe/Notstrom/RAG-/Fokus/Event/Selftest/Vierer-/Zweier-Läufen (dabei die erwähnte alte Hostwarnung im ersten Vierer-Lauf), zusätzlich 170 grüne Prüfungen nach Relay-Fix: 12 echte Dreier-Bewegung/Voice, 9 finale Wertprobe (drei Kategorien je3 tatsächliche Pakete), 9 Notstrom, 19 Cart-/Service-LAN, 8 Dreier-Reconnect, 22 Viererparty, 22 Zweier-LAN, 13 Event-LAN, 56 abschließende Solo-/Voiceprüfungen. Insgesamt 379 grüne ausgeführte Checks; fehlgeschlagene Baseline-/Warnungsdiagnosen nicht als bestanden behauptet. Finale Netz- und Importlogs ohne ERROR/WARNING/Leak. Schutzshader unangetastet.

## E10 – echte Upgrades, erster vierter Teamtag und realistischere spätere Ziele
Solo Seed20261230, tatsächliche Mehrtagesserie ohne Einkäufe: Tag1 746 € verdient −30 € Diebstahl, +416 € nach Quote300; Tag2 779 € +416 −33 −700 = +462; Tag3 684 € +462 −36 =1110 € vor Quote1200, −90 € und echte Kündigung. Kein Solo-Tag4 erreicht. Drei vollständige Tage, 20 Fahrten, 24 Ereignisse, null offene KOs. Vierer-Tag3 war in E09 tatsächlich bestanden; Solo-Tag3 in E05 mit anderer Seed ebenfalls, aber dieses schlechtere Ergebnis zeigt die Reserve ist für Solo zu knapp. Keine Pultzielmisses mehr; unter anderem Knockdowns und Reparaturabbrüche.

Die Vierercrew testete mit optionaler **Dev-only** Plan1-Strategie bei 1,25-facher Spielzeit (physikalische Schrittweite bleibt erhalten). Die Lieferperson übernimmt das gerade belieferte Fahrgeschäft, die anderen decken die übrigen ab. Echte Cart-Fahrten und reale Shop-E-Eingaben, keine geschenkten Beträge, keine Teleports während der Schicht. Fett erst ab Tag2, Gurte ab Tag3, sofern Kasse ausreicht. Mit Fett höheres Tempo auf Nebenfahrten. Bei Störung möglichst nächste freie Arbeitskraft. Die neue Cart-Meterzahl summiert tatsächliche Positionsschritte statt nur Endpunktabstände.

| Tag | Fahrt/Bonus | Service | Vortag | Diebstahl | Kauf | Vor Quote | Alte Quote | Rest |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 942 | 75 | 0 | 30 | 0 | 987 | 650 | +337 |
| 2 | 1300 | 75 | 337 | 33 | 140 | 1539 | 1100 | +439 |
| 3 | 1371 | 75 | 439 | 36 | 95 | 1754 | 1275 | +479 |
| 4 | 1431 | 75 | 479 | 39 | 0 | 1946 | 2300 | −354 |

Alle vier Instanzen erreichten alle vier Abrechnungen, Tag4 reguläre Kündigung. Vier Service-Lieferungen, acht Cart-Abschnitte, 32 gemeinsame Ereignisse, 24 Hauptfahrten, keine offenen KOs. Tatsächlich am Hof für 140 € Schmierfett gekauft und am nächsten Tag für 95 € Billiggurte. Tag2-Nebenfahrten 248/210/329 €, insgesamt 787 € statt 482 € der E09-Defaultstrategie, und trotz Kauf +184 € mehr Restkasse. Tag4 trotz optimalerer Teilung, beiden Upgrades und steigenden echten Einnahmen um 354 € verfehlt. Keine Pultfehltreffer oder Übertragungswarnungen; einzelne Stürze und Wegeprobleme, unter anderem derselbe steile Querweg am Hang und ein wartender Cart am Hof. Insgesamt 19 vollständige Prozessschichten, kein Tag5 behauptet.

Verbesserungen:
1. Solo-Tag3-Ziel 1100 statt 1200 € (gemessenes schwächeres Team hätte +10 statt −90 €), bisherige Ziele Tag1/2 aller Größen und Tag3 für 2/3/4 unverändert. Tag4-Probe 1200/1450/1650/1850 je Teamgröße; die gemessene Viererleistung 1946 € hätte +96 € statt −354 €. Tag5 vorläufig 1350/1600/1800/2000, danach jeweils +150 € pro Tag statt altem exponentiellem Sprung. Der bestehende Solo-Fahrgeldzuschlag von 1,25 bleibt an Tagen1–3 exakt, steigt ab vierter Schicht auf 2,2 (danach +.12 pro Tag bis max2,8), da eine einzelne Aushilfe nicht drei weitere Fahrten parallel betreibt. Teamfahrgeld, Shoppreise und bestehende Fahrpreise-Formel sonst gleich. Kurzer Chef-Text bei spätem Solo-Tag, der Host entscheidet feste Quote. Echter Fare-Fix-Test mit realem besetzten Sitz bestätigt Verhältnis und unveränderte Teamfahrt. **Neue Solo-/Tag4-/Tag5-Ziele und Spätzuschlag sind noch kein bezeugter Schichtsieg**; nächste Serie beweist oder korrigiert sie. VERSION24 zur Zuordnung der Economy-/Koop-Regelstände.
2. Die Spielprobe steuert nicht weiter blind gegen den steilen Hang oder wartenden Cart. Stärkere Steigungskosten für Ableger abseits der markierten Wege, blockierter Schritt wird tatsächlich gesperrt und bis zu drei echte alternative Fußwege neu geplant, frühzeitige Stagnationserkennung bei Segmenten. Genau das frühere Problemstück x22,30/z−56→x23/z−56 zuerst tatsächlich blockiert, anschließend real umgangen, Rampenansatz und Hochbahn-Pult erreicht. Abgestellter Cart am Hof zuerst direkt blockiert, danach tatsächlich umlaufen. Mitte/beide Rampenseiten, Servicewege für Hilde/Rad und tatsächlicher Hilde-LAN-Lieferweg weiter grün. Keine Geländeabflachung oder erfundene Wegfreiheit. Die normale Spielersteuerung wird nicht vom Dev-Wegplaner verändert.
3. README aktualisiert: veraltete Netzwerkversion17 entfernt, aktueller Host-Routing-/Notstrom-/Servicehinweis, echte Dev-Serien mit Rollenzuordnung und Kaufstrategie erklärt, bestehende Sounddateien/Robotersprecher korrekt beschrieben. Frühere Screenshots bleiben als frühere Etappenkontrollen bezeichnet. Keine neue Musik/Töne erzeugt.

Abnahme: 150 reguläre grüne ausgeführte Checks (33 Kasse/Fare/Fortschritt/Strategie, 10 Hang/Rampe nach tatsächlichem Fix, 10 höhere/niedrige Servicewege, 6 echter Hilde-LAN, 47 Selftest, 22 Viererparty, 22 Zweier-LAN) plus sechs frühere Plan-Fokuschecks =156. Erster Hangtest rot, echte Neuplanung erst danach implementiert und identisch grün erneut geprüft. Import und finale Tests ohne ERROR/WARNING/Leak; neue Hostzentrierung aus E09 auch in dieser tatsächlichen Vierer-Mehrtagesserie ohne Abmeldefehler. Schutzshader unangetastet. Internet-/echte GPU-/Windows-Hardwareprüfung weiterhin offen.

## E11 – vierter Teamtag tatsächlich geschafft, fifth-day Daten, spätere Fahrgelder und Dixi-Hilfe
Reale Wiederholung Solo Seed20261230 bis Tag5 vorgesehen, regulär bei Tag3 gekündigt. Tag1 750€ −30€ Diebstahl =420 € nach Quote300, Tag2 577€ +420 −33 −700 =264 €, Tag3 640€ +264 −36 =868 € vor neuer 1100er Quote, −232 €. Zwei Gäste erfolgreich versteckt, keine offenen KOs. Das schwächere Spiel wurde diesmal durch Knockdowns, Reparaturen, Schleppen und schlechtere Fahrgeldeinnahmen gebremst; Tag4 wieder nicht erreicht, Solo-Spätzuschlag ab Tag4 allein half nicht. Kein willkürlich behaupteter Sieg.

Echte Vierer-Plan1-Serie bei 1,5-fachem Spielzeittakt (normale Physik-Schrittweite erhalten), erneut echte Käufe und Rollenzuordnung. Alle vier erreichten fünf vollständige Tagesabrechnungen:

| Tag | Fahrt/Bonus | Service | Vortag | Diebstahl | Kauf | Vor Quote | Quote | Rest |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 935 | 75 | 0 | 30 | 0 | 980 | 650 | +330 |
| 2 | 1328 | 75 | 330 | 33 | 140 | 1560 | 1100 | +460 |
| 3 | 1511 | 75 | 460 | 36 | 95 | 1915 | 1275 | +640 |
| 4 | 1473 | 75 | 640 | 39 | 0 | 2149 | 1850 | +299 |
| 5 | 1433 | 75 | 299 | 42 | 0 | 1765 | 2000 | −235 |

**Tag4 mit neuem 1850er Ziel tatsächlich geschafft** (+299). Fünftes neues Ziel erstmals tatsächlich erreicht und verfehlt (−235), trotz Fett/Gurte, fünf Service-Lieferungen, 30 Hauptfahrten und 40 Zwischenfällen. Tag5-Nebenertrag 241/201/320 €, keine offenen KOs. 23 vollständige Prozessschichten, echtes Gameplay, keine künstliche Kasse. Keine Pultmisses durch Netzwerk; einzelne Fehltreffer nach Stürzen/temporäre Hindernisse, eine nicht gleich erreichte Sicherung, einmal fehlendes Kettenteil, keine dauerhaften Spielblockaden.

Verbesserungen:
1. Die vorhandene Solo-Fahrgeldsonderregel steigt bereits an Tag3 auf Faktor 1,75 statt 1,25; Tage1–2 und alle Teamfahrpreise bis4 unverändert, Solo-Ziel 1100 unverändert. Auf den gemessenen 640 € Fahrgeldern wären das ca. 896 € +264 Rücklage −36 Diebstahl =1124 €, knapp +24. Tag4 und spätere gesetzte Solozuschläge bleiben. Noch kein Solo-Tag4-/Tag5-Sieg mit neuem Faktor, tatsächliche Wiederholung nötig.
2. Das bereits bestätigte Vierer-Ziel1850 an Tag4 bleibt; Tag5-Ziel2000 bleibt ebenfalls. Statt weiterer Quotenabsenkung gibt es ab Tag5 einen festen Spätschicht-Fahrgeldfaktor für Teams: 1,25 (später +.10/Tag, begrenzt auf2). Dieselbe vorhandene Ticketberechnung bei Haupt-/Nebenfahrten, keine neuen Systeme, keine Änderung bis Tag4, Solo-Nebenfahrgeld wie vorher. Beim gemessenen Tag5-Tempo wären ca. 25% mehr Fahrgelder (Bonus selbst unverändert) zu erwarten, also ungefähr 114–123 € nach Quote. Der neue Wert ist **noch nicht tatsächlich gewonnen**, nur nach echten Messdaten kalkuliert. Host legt Faktoren und Ziel fest, keine künstliche Midgame-Hilfe, kurzer Chef-Text bei Zuschlag. Tatsächlicher besetzter Hauptfahrt-Faktor und echte Nebenfahrt-Cycle-Faktorprüfung grün. VERSION25 wegen Balance-Regelstand, kein neues Netzwerkpaket.
3. Dixi-Prompt zeigt direkt tatsächliche Belegung; bei 2/2 „VOLL · Nächstes Dixi nehmen.“ Kapazität/Host-Logik unverändert. Dev-Spielprobe wählt das nächstgelegene freie Dixi, wartet auf echte Greifbestätigung und zählt versteckten Gast erst bei Host-Belegung, verschwundenem Gast und freier Hand. Bei gescheitertem Transport normale Abgabe. Wie ein Spieler folgt die Probe dem sichtbaren Zielprompt, versucht nach Fehltreffer erneut, nach tatsächlicher Range-Überschreitung durch Stoß näher ans Pult; erste Nachzielversuche separat sichtbar im Protokoll statt einfach ignoriert. Vor dem Schalter abgelaufenes Ereignis wird nicht als unerreichbarer Schalter gezählt. Keine geheime Vergrößerung der Interaktionszonen.

Import und **188 grüne Checks** (68 Fokus für Kasse/Fahrgelder/Fortschritt/UI/Event, 27 Nebenfahrt/Spuk-Fahrtests, 49 Selftest inklusive echter Dixi-Belegung/Füllmeldung, 22 Viererparty, 22 Zweier-LAN). Finale Logs ohne ERROR/WARNING/Leak, Schutzshader unangetastet. Alle fünf Tage der Crew tatsächlich auf VERSION24 gespielt, neue VERSION25 mit Faktoren in den folgenden echten Schichten prüfen. Internet, tatsächliche GPU und Windows-EXE weiterhin nicht als getestet ausgegeben.

## E12 – Solo fünf Tage gewonnen, zweite knappe Team-Spätschicht, klare Bedienhinweise und echte gemeinsame Abrechnung
Dieselbe echte Solo-Serie (Seed 20261230, x2, normale Physik-Schrittweite) jetzt erstmals **alle fünf Schichten gewonnen**, ohne Upgrades oder geschenktes Geld. Die neue Solo-Faktorstaffel ab Tag3 hat sich im echten Lauf bewährt.

| Solo-Tag | Fahrt/Bonus | Rücklage | Diebstahl | Offene-KO-Strafe | Quote | Rest |
|---|---:|---:|---:|---:|---:|---:|
| 1 | 686 | 0 | 30 | 0 | 300 | +356 |
| 2 | 742 | 356 | 33 | 0 | 700 | +365 |
| 3 | 1045 | 365 | 36 | 0 | 1100 | +274 |
| 4 | 1235 | 274 | 39 | 40 | 1200 | +230 |
| 5 | 1292 | 230 | 42 | 0 | 1350 | +130 |

30 Hauptfahrten und 40 Zwischenfälle, eine offene KO-Strafe in Tag4, keine in Tag5. Weder frühere Solo-Ziele noch deren Ticketfaktoren werden erneut verändert.

Erneute echte Vierer-Plan1-Serie, Seed20261225 x1.5, vier Prozesse, alle fünf Abrechnungen, 31 Hauptfahrten, 40 Ereignisse, fünf tatsächlich gezahlte Service-Lieferungen, tatsächlich Fett/Gurte gekauft, kein offener KO:

| Team-Tag | Fahrt/Bonus | Service | Vortag | Diebstahl | Kauf | Quote | Rest |
|---|---:|---:|---:|---:|---:|---:|---:|
| 1 | 988 | 75 | 0 | 20 | 0 | 650 | +393 |
| 2 | 1379 | 75 | 393 | 33 | 140 | 1100 | +574 |
| 3 | 1429 | 75 | 574 | 24 | 95 | 1275 | +684 |
| 4 | 1337 | 75 | 684 | 39 | 0 | 1850 | +207 |
| 5 | 1630 | 75 | 207 | 42 | 0 | 2000 | −130 |

Tag5 wieder tatsächlich verloren (1870 € vor Quote), trotz Verbesserung um 105 € gegenüber der letzten Serie. 25 vollständige Prozessschichten, beide Serien regulär statt künstlich beendet. Schwächen: wiederholte echte Stürze/unterbrochene Reparaturen, vier Solo-Hebelversuche ohne Zielstufe, einzelne Weg-/Rampen- oder kurzzeitige Kettenteilprobleme, und bei jeder Client-Telemetrie Host-Counter für Diebstahl/Käufe fälschlich null, obwohl die Resultat-UI die richtigen Host-Zeilen erhielt.

Verbesserungen:
1. Nur für Teams ab Tag5 den vorhandenen festen Ticketfaktor von 1,25 auf 1,40 anheben, spätere Staffel +.10/Tag max2 bleibt. Bei der diesmal gemessenen Leistung, mit bis zu 30 € unverändertem Bonus, ergibt das rechnerisch ca. +62–66 € nach dem bestehenden 2000er Ziel. Haupt- und Nebenfahrten nutzen denselben Faktor. Keine Änderung an Solo, Team-Tag1–4, Shoppreisen oder Quoten. Tatsächlicher besetzter Hauptfahrt- und realer Nebenfahrt-Faktorcheck grün, neuer fünfter Teamsieg **noch nicht bezeugt**.
2. Bestehende Interaktion erklärt nun statt leerer oder unerfüllbarer Vorschläge direkt: Umgefallen/aufstehen, im Bach zum Ufer, Mittragen/mit Leertaste befreien, stromloser Hebel, klemmender/zu heißer Motor, Notaus-Neustartzeit. Normale Bedienung und Sturzphysik unverändert; Winden-Hinweise nur in tatsächlich dafür zulässigem Zustand. Die Sicherung benennt nur eine arbeitsfähige, freie Aushilfe (statt etwa eines Kistenträgers oder Cart-Fahrers), alleine bei voller Hand, im Cart oder am Boden entsprechender Hinweis. Bestehende Reichweiten und Sicherungsregeln unverändert.
3. Der Client speichert die bereits übertragenen echten Host-Abrechnungszeilen lokal und verwirft sie beim Schichtwechsel. Dev-Tagesprobe wartet auf diese Abrechnung, prüft die tatsächliche Summe und protokolliert ihren SHA256; kein fälschliches null für Diebstahl/Käufe/Bußgeld am Tagesende, kein nachgerechneter Client-Gewinn. VERSION26 für diesen Koop-/Balance-Stand. Im tatsächlichen Zweier-LAN-Tag nach dem Fix beide identische SHA256 der vollständigen Host-Abrechnung (`6b47af33…7ab39e4`), 591 € Fahrgeld/Bonus +75 Service −30 Diebstahl −400 Quote = +236 €; beide sahen den tatsächlichen Diebstahl30 statt0. Beitritt während Ergebnis mit Receipt und Löschen beim Tagwechsel tatsächlich grün.

Import und **192 grüne Fix-Prüfungen**: 71 Fokus (Wirtschaft/Fortschritt/UI/Service), 49 Selftest (erster Lauf), 9 Ergebnis-Rejoin, 13 Ereignis-LAN, 22 Zweier-LAN, 22 Viererparty und 6 echte Zweiertag-Abrechnungsprüfungen, zusätzlich SHA256-Gleichheit zwischen den Prozessen. Keine ERROR/WARNING/Leaks in den finalen Logs. Schutzshader unangetastet. 27 vollständige Prozessschichten einschließlich der nach dem Fix gespielten Zweierschicht. Kein Grafik-/Internet-/Windows-EXE-Test behauptet. Nächste Runde prüft auch späteren Zwei-/Dreierbetrieb und tatsächlichen spielerischen Quatsch per Eingabe.

## E13 – echte Zweier-/Dreier-Tag3-Balance, intelligentere Sicherungshinweise, physisch richtige Wartungsschritte
Auf VERSION26 wurden erstmals die kleinen Crews mit echten vollständigen Mehrtagesschichten gemessen, gleicher Seed20261225/Plan1 x1.5, normale Physik-Schrittweite. Beide kamen regulär bis zum dritten Tag, dann tatsächliche Kündigung. Jedes Ergebnis ist Host-belegt; SHA256 und Summe bei **allen** beteiligten Instanzen pro Tag identisch.

| Crew | Tag | Fahrt/Bonus | Service | Vortag | Diebstahl | Kauf | Quote | Rest |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 2 | 1 | 658 | 75 | 0 | 30 | 0 | 400 | +303 |
| 2 | 2 | 740 | 75 | 303 | 33 | 140 | 800 | +145 |
| 2 | 3 | 725 | 75 | 145 | 36 | 0 | 1225 | −316 |
| 3 | 1 | 787 | 75 | 0 | 30 | 0 | 550 | +282 |
| 3 | 2 | 932 | 75 | 282 | 33 | 140 | 1000 | +116 |
| 3 | 3 | 945 | 75 | 116 | 36 | 0 | 1250 | −150 |

18 bzw. 19 Hauptfahrten, je drei echte Servicefahrten, 24 Ereignisse, Fett gekauft, Startkasse Tag3 zu knapp für weiteren Gurtkauf, kein offener KO. Solo mit anderem Seed20261231 weitere **3/3 Tage tatsächlich gewonnen**: +399/+387/+137 bei300/700/1100, Brutto729/721/886, 20 Fahrten, 24 Ereignisse, null offene KOs. Insgesamt 18 vollständige Prozessschichten, keine künstliche Kasse. Bei beiden kleineren Crews je vier reale Wegblockaden auf dem unnötigen 75m-Weg zum Hof während Stromausfall, obwohl der existierende Notstrom am Drehwurm nach 12s frei würde. Mehrere kurz fehlende Kettenteile, Bedienhinweise am Pult und an der tatsächlichen Wartung zeigten vorher denselben Schlüssel unabhängig vom Ort.

Verbesserungen:
1. Die vorhandene Ticketstaffel wird ab Tag3 auch für kleinere Crews abgestuft: Zweier 1,55 (danach +.30/Tag, max2,6), Dreier 1,25 (+.25/Tag, max2,3). Bei den realen Tag3-Kassen von 909 und 1100 € vor Quote ergibt das bei gleicher Leistung ca. +66/+79 nach bestehendem Ziel, konservativ mit unveränderten 30 € Bonus gerechnet. Spätere kleine-Crew-Faktoren sind noch vorläufig und werden tatsächlich nachgespielt. Alle Quoten, Solo- und Vierer-Tarife, Tag1/2, Shoppreise unverändert. Tatsächlicher besetzter Hauptfahrt-/Nebenfahrt-Zuschlag getestet, VERSION27. Kein dynamisches Verschenken von Geld.
2. Gemeinsame Sicherungs-Empfehlung vergleicht vorhandene Hof- und lokale Notsicherung nach realer Position der freien Aushilfen, Laufzeit und verbleibender Freigabezeit. Kann ein Mitarbeiter am Hof sofort schneller reparieren, zeigt HUD diesen Mitarbeiter; sonst naher Notstrom mit Wartezeit statt irreführender Hof-Empfehlung. Host-Freigabe nach genau 12s, Radius, Kosten unverändert. Dev-Probe benutzt dieselbe Empfehlung statt langem unnötigem Marsch; echte Zwei-Instanzen-Prüfung bei beiden am Drehwurm empfiehlt zuerst die schnellere lokale Variante, sperrt frühe Anfrage weiter ab und erlaubt erst richtige Freigabe; tatsächlicher Client am Hof bleibt unmittelbar erfolgreich.
3. Nebenfahrt-Hinweise unterscheiden echtes Pult und Wartungsbock: bei Riesenrad zum Bremsbock, Hilde tatsächliches Kettenstück mit Entfernung, Träger oder Cart, [E] einsetzen nur mit getragenem Teil an richtiger Station, Spuk-Sicherung erst am Pult aus, dann an Werkstatt wechseln, danach echter Neustart am Pult. Keine neue Mechanik oder Gegenstandserzeugung. Bestehende Fahrgeschäfte und reale Reparaturkette grün; Debug-Ausgabe markiert noch während des laufenden Spiels Host-only Zähler statt falscher Client-Null.

Import und **257 grüne Fixprüfungen** (76 Fokus Wirtschaft/Fortschritt/UI/Service, 56 Fahrten/Rampe/Ereignisse, 49 Selftest erster Lauf, 13 Event-LAN, 9 Nebenfahrt-LAN, 22 Zweier-LAN, 10 tatsächliche Notstrom-LAN, 22 Viererparty), finale Logs frei von ERROR/WARNING/Leaks, Schutzshader unverändert. Zugesagte neue Spätfaktoren für kleinere Crews werden im folgenden kompletten Lauf real bestätigt oder korrigiert, ebenso der bisher noch nicht gewonnene vierte Crew-Spätfaktor an Tag5. Keine Grafik-/Internet-/Windows-EXE-Prüfung behauptet.

## E14 – Zwei- und Dreiercrews gewinnen tatsächlich alle fünf Tage; Quatsch-Tag mit echten Eingaben
Die neuen kleinen-Crew-Fahrgeldstaffeln von VERSION27 in echten Mehrtagesschichten ohne Positions- oder Geldinjektion erneut gespielt. Beide Crews jetzt **5/5 Schichten gewonnen**. Gleicher Seed20261225/Plan1 x1.5, normale Physik-Schrittweite, jedes Receipt auf jeder Instanz geprüft und identischer SHA256.

| Crew | Tag | Fahrt/Bonus | Service | Vortag | Diebstahl | Kauf | Quote | Rest |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 2 | 1 | 663 | 75 | 0 | 30 | 0 | 400 | +308 |
| 2 | 2 | 822 | 75 | 308 | 33 | 140 | 800 | +232 |
| 2 | 3 | 1317 | 75 | 232 | 36 | 95 | 1225 | +268 |
| 2 | 4 | 1559 | 75 | 268 | 39 | 0 | 1450 | +413 |
| 2 | 5 | 1896 | 75 | 413 | 42 | 0 | 1600 | +742 |
| 3 | 1 | 791 | 75 | 0 | 30 | 0 | 550 | +286 |
| 3 | 2 | 951 | 75 | 286 | 33 | 140 | 1000 | +139 |
| 3 | 3 | 1231 | 75 | 139 | 36 | 0 | 1250 | +159 |
| 3 | 4 | 1587 | 75 | 159 | 39 | 95 | 1650 | +37 |
| 3 | 5 | 1811 | 75 | 37 | 42 | 0 | 1800 | +81 |

32 bzw. 30 tatsächliche Hauptfahrten, 40 Ereignisse und alle fünf Service-Lieferungen je Crew, Fett/Gurte regulär bezahlt, zwei versteckte Gäste bei Dreier, keine offenen KOs. Die frühere viermalige Hauptplatz-Hof-Wegblockade trat bei beiden Crews nicht mehr auf: Duo wartete fünfmal auf den nahen Notstrom, Trio dreimal, alle repariert. Je zwei kleinere Client-Wegblockaden, keine dauerhafte Sackgasse. Einzelne Stürze und unterbrochene Reparaturen bleiben bewusst chaotische Spielphysik. Optimierter Zweierlauf hat am Ende deutlich Reserve, Dreier-Tag4/5 sind wie gewünscht knapp; keine neuen Balance-Änderungen aufgrund eines einzigen guten Laufs. Solo anderer Seed20270101 echter Tag1 mit +528 bei300, 858 Einnahmen, sechs Fahrten/acht Ereignisse, null offene KOs. Bis hier 26 volle Prozessschichten.

Drei Verbesserungen:
1. Langes Benutzen-Feld (z. B. getragener Gegenstand und angehängte Winde) kann sich jetzt nach tatsächlicher Zeilenhöhe nach oben erweitern, der Arbeits-/Griffbalken bleibt oberhalb statt mit dem Text zu kollidieren, die beiden Seiten bleiben getrennt. Tatsächlicher Godot-Layout-Stresstest bei 1280×720 prüft die umgebrochene Mindesthöhe, Unterkante und Balkenabstand; 28/28 UI-Checks grün. Stromloses Nebenfahrt-Pult zeigt auch bei gleichzeitig vorhandener Panne den fehlenden Strom statt momentan unmöglichem Neustart. Keine neue Steuerung.
2. Die Spielprobe wartet bei Hilde auf den wirklichen Kettenprop im Weltzustand, da Panneninfo und Weltzustand getrennt versendet werden. Kurzer Paketabstand wird nicht mehr als dauerhaft fehlendes Teil gezählt. Erweiterter echter Zweier-Fahrtest: Client sieht tatsächliches Kettenteil **0,033s** nach empfangener Panne, nimmt es auf, erhält passenden HUD-Hinweis, setzt es ein, Hand frei/Teil weg, Neustart am echten Pult; Host bestätigt jeden Schritt. Kein neues Paket, keine neue Prop-Physik.
3. Separater optionaler realer Zwei-Spieler-Dev-Plan2 für normale Spielereingaben statt ausschließlich effizientem Schichtplan: tatsächliches Abklatschen, Tape und Selbstbefreiung, tragen und Entkommen mit Leertaste, fiktive Rauchpause und Kippe wegschnippen, zwei echte Cart-Teilfahrten (148m), Riesenrad betrieben/repariert, hinter der Losbude tatsächlich 10€ fiktives Spielgeld im Automaten verloren und beim Hütchentrick die 10€ durch Schubsen zurückbekommen. Keine Positions-/Geldinjektion und keine neuen Spielsysteme; alles Host-entschiedene vorhandene Mechanik. Ganze Schicht tatsächlich gewonnen: 583€ Einnahmen −30 Diebstahl −10 Spielgeldverlust −400 Quote = **+143€**. Beide identische Host-Abrechnung inkl. Verlust; 7 Hauptfahrten/8 Ereignisse, null offene KOs, kein Servicebonus. Beide sagten zum Münzwurf nein, kein Gewinn behauptet; separate vorhandene Gleichstands-Netzprüfung bleibt grün. Zwei weitere volle Prozessschichten.

Import nach expliziter bool-Typkorrektur sauber, **270 grüne Fixprüfungen** (28 UI, 90 Fokus Fahrten/Rauch/Spielgeld/Politur, 49 Selftest erster Lauf, 20 echte erweiterte Fahr-LAN, 17 Freund-LAN, 7 Rauch-LAN, 9 Spielgeld-LAN, 22 Zweier-LAN, 22 Viererparty, 6 echte Quatsch-Tagcheck), plus identische SHA256 der echten Schicht. Finale Logs ohne ERROR/WARNING/Leaks, Schutzshader unverändert. Kein Netzwerkpaket/Host-Regelstand geändert, VERSION27 bleibt. 28 volle Prozessschichten in E14. Vierer-Tag5 unter neuem Faktor1.40 folgt als nächster echter Test. GPU/Internet/Windows-EXE weiterhin nicht als getestet ausgegeben.

## E15 – Vierer-Tag5 fehlen nur noch vier Euro; vollständige Gelände-/Grafikdiagnose auf aktuellem Stand
Echte Vierer-Mehrtagesschicht VERSION27, Seed20261225/Plan1 x1.5, vier Prozesse und alle fünf Abrechnungen, jeweils identischer SHA256 und korrekte Summe. Kein geschenktes Geld. Die fünfte Schicht wurde sehr knapp verloren:

| Tag | Fahrt/Bonus | Service | Vortag | Diebstahl | Kauf | TÜV / offene-KO-Strafe | Quote | Rest |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 1049 | 75 | 0 | 30 | 0 | 0 | 650 | +444 |
| 2 | 1206 | 75 | 444 | 22 | 140 | 60 / 80 | 1100 | +323 |
| 3 | 1363 | 75 | 323 | 36 | 95 | 0 | 1275 | +355 |
| 4 | 1534 | 75 | 355 | 39 | 0 | 0 | 1850 | +75 |
| 5 | 1888 | 75 | 75 | 42 | 0 | 0 | 2000 | −4 |

30 Hauptfahrten, 40 Ereignisse, fünf tatsächlich bezahlte Service-Lieferungen, beide Upgrades gekauft. Tag2 die tatsächlichen zwei offenen Gäste trotz Prüfereignis, restliche vier Tage keine offenen KOs. Viermal lokalen Notstrom sinnvoll abgewartet/repariert, frühere Hauptplatz-Hof-Blockade nicht mehr gesehen. Wiederholte Hilde-Rampenkante und zwei kleine Hof-Wegblockaden bei Clients, keine dauerhafte Unspielbarkeit. Echte Solo-Alternativschicht Seed20270102 +463 bei300 (793−30), sechs Hauptfahrten/acht Ereignisse, keine KOs, korrekte Host-Receipt. 21 vollständige Prozessschichten.

Drei Verbesserungen:
1. Nur für Vierer-Teams ab Tag5 den festen Fahrgeldfaktor minimal von 1,40 auf 1,45 anheben, keine Quote oder bestätigte Solo-/Zweier-/Dreierwerte verändern. Die drei bezeugten Vierer-Fünftage lagen bisher −235, −130 und nun −4. Bei gleichbleibender Leistung, maximal 30 € unverändertem Bonus, ergibt die kleine Anpassung rechnerisch +62 € (1888 € tatsächlicher Bruttoertrag, 75 Rücklage +75 Service −42 Diebstahl). Beide tatsächlichen Fahrt-Faktor-Checks grün, neuer Vierer-Sieg noch im folgenden Spieltag nachweisen; VERSION28.
2. Tatsächlicher wiederkehrender Wegblocker (x43,90/y12/z−49,50) liegt neben dem bereits erhöhten Hilde-Rampenmittelstück. Die Dev-Wegfindung versucht jetzt dort nicht mehr, seitlich auf die erhöhte Rampenzelle zu gelangen, sondern läuft zum offen begehbaren Westende herum. Gezielte echte Wiederholung exakt von der Problemlage bis zur Wartung auf der Plattform nun ohne Wegblockade grün. Keine Geländeabflachung, kein Versetzen oder Ändern der sichtbaren Kollision; Spieler können den echten Eingang wie zuvor benutzen.
3. Beim bestehenden TÜV-HUD die tatsächliche nächste noch nicht transportierte bewusstlose Person mit Attraktion/Entfernung und Hinweis aufs Dixi nennen, statt nur undifferenziert globale Anzahl zu zeigen. Wer schon einen hat, bekommt den tatsächlichen Dixi-Hinweis statt nochmaliger Suche. Kein zusätzlicher Marker, keine neue Mechanik, kein geänderter Strafbetrag/-zeitpunkt. Mit echtem Gast-Ragdoll und Handzustand geprüft.

Umfassende Wiederprüfung der aktuellen Map/Optik (Headless, **keine Behauptung über GPU-Bildqualität**): fünf echte Cart-Straßen, Straßen zu Fuß, vier Fußwege, reale Ausstiege von Cart/Gast vom Bach, Höhen/Untergrundauflagen, Fahrgeschäftkollisionen, bewegliche Gondeln, Werkstatt, alle Figuren/Ragdollformen, 82 runde Leuchten, 13.181 Grasbüschel, sechs PBR-Texturpaare, 16 warme Wege-Lichtquellen, belebte Theken/Hof, separate Spiegel-/Handlayer, Bodycam und High/Low-Geometrie. Alles grün. Größte aktuell versionierte Datei 7,5 MB, keine neue Datei über 100 MB. Schutzshader unangetastet.

Import und **566 grüne Fixprüfungen**: 46 Wirtschaft/Fortschritt/realer Rampenzugang; 185 Map/Park/Grafik/Werkstatt/Oma; 38 Wald/Zonen/Look/Grafikfeedback; 43 Bach/Winde/Cart/Service; 58 echte Straßen-/Fußwege-/Bach-Routenprüfungen; 19 Cart-LAN; 14 Gelände-LAN; 48 UI/Ereignisse inkl. KO-Hinweis; 49 Selftest (erster Lauf), 13 Event-LAN, 9 Rejoin, 22 Zweier-LAN, 22 Viererparty. Alle finalen Logs ohne ERROR/WARNING/Leaks. GPU/Internet/Windows-EXE weiterhin nicht als getestet ausgegeben. Letzte tatsächliche Vierer-Fünftagsprobe mit angepasstem Faktor folgt.

## E16 – alle Spielerzahlen jetzt fünf Tage gewonnen; erster tatsächlicher Solo-Tag6
Erneute echte Vierer-Mehrtagesschicht mit kleinem Faktor1,45 ab Tag5 (VERSION28), Seed20261225/Plan1 x1.5. **Alle fünf Tage tatsächlich gewonnen**, der fünfte mit nur sechs Euro Rücklage:

| Tag | Fahrt/Bonus | Service | Vortag | Diebstahl | Kauf | Quote | Rest |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 929 | 75 | 0 | 30 | 0 | 650 | +324 |
| 2 | 1315 | 75 | 324 | 33 | 140 | 1100 | +441 |
| 3 | 1404 | 75 | 441 | 36 | 95 | 1275 | +514 |
| 4 | 1422 | 75 | 514 | 39 | 0 | 1850 | +122 |
| 5 | 1851 | 75 | 122 | 42 | 0 | 2000 | **+6** |

31 Hauptfahrten, 40 Ereignisse, fünf tatsächlich gezahlte Service-Lieferungen, beide Upgrades gekauft, keine offenen KOs oder Bußgelder. Alle vier Prozesse sahen identische SHA256 der fünf tatsächlichen Host-Abrechnungen. Null erneute Hauptplatz-Hof-Blockade, zwei Client-Rampen-Anlaufblockaden, zwei Segmentblockaden bei anderer Rolle, einmal Kettenteil nicht gleich greifbar, kein anhaltender Stillstand. Damit sind **Solo, Zweier, Dreier und Vierer jeweils mindestens einmal fünf echte chronologische Tage gewonnen**, keine weitere Anpassung dieser bestätigten Ziele/Tarife.

Zusätzliche echte Solo-Serie (Dev-Testlimit auf sieben erhöht, Seed20261230 x2) bis zum erstmals wirklich gespielten sechsten Tag, dort reguläre Kündigung:

| Solo-Tag | Fahrt/Bonus | Vortag | Diebstahl | Quote | Rest |
|---|---:|---:|---:|---:|---:|
| 1 | 710 | 0 | 30 | 300 | +380 |
| 2 | 692 | 380 | 33 | 700 | +339 |
| 3 | 924 | 339 | 36 | 1100 | +127 |
| 4 | 1122 | 127 | 39 | 1200 | +10 |
| 5 | 1471 | 10 | 42 | 1350 | +89 |
| 6 | 1351 | 89 | 45 | 1500 | −105 |

41 Hauptfahrten/48 Ereignisse, null offene KOs/Strafen, keine Upgrades, alle Abrechnungssummen korrekt. 26 volle Prozessschichten in E16. Tatsächlicher erster Tag6 belegt: Die fünf bewiesenen Solo-Tage bleiben unverändert, ab Tag6 braucht die vorhandene Solo-Progression noch etwas Fahrgeld.

Verbesserungen:
1. Nur für Solo ab Tag6 wird der fest vorgegebene Tarif 2,75 statt 2,44, danach +.25/Tag bis max3,3. Gemessene 1351 € +89 Rücklage −45 Diebstahl =1395 vor1500; konservativer Vergleich bei 30 € unverändertem Bonus ergibt mit 2,75 etwa **+63 €**. Keine Änderung an Tagen1–5, allen Quoten oder irgendeinem Teamtarif. Der echte besetzte Hauptfahrt-Faktor am sechsten Tag ist getestet. VERSION29 für den neuen späten Solo-Regelstand, Tag6-Sieg noch im folgenden chronologischen Lauf nachweisen.
2. Der eigentliche erhöhte Rampenrand wird bei der Dev-Wegfindung zum Rampenfuß bereits vor der Berührung als andere Höhenlage berücksichtigt. Eine 2D-Gitterzelle auf halber Rampenhöhe ist vom niedrigeren Seitenboden nicht einfach betreten. Tatsächlicher östlicher Anlauf bis zur Wartung und Wiederholung der früheren Blockade nun beide ohne Hängen bestanden; getrennte Grid-Caches für Rampen- und Bodenniveau. Die sichtbare Geometrie, Kollision und normalen Spielerinputs bleiben identisch. Keine vorgetäuschte Wegfreiheit.
3. Dev-Soloserie unterstützt jetzt bis sieben vollständige Tage, um die längst vorhandene spätere Quotenformel tatsächlich zu prüfen; Nutzer-Spielregeln unverändert. README korrigiert die veralteten Teamtarife, erläutert die tatsächlichen Quoten 1–5, Notstrom-/TÜV-Empfehlungen und dokumentiert die echten Mehrtagestests. Keine neuen Spielsysteme.

Import und **195 grüne Fixprüfungen** (12 tatsächlicher Rampen-/Anlauftest, 68 Wirtschaft/Fortschritt/UI inkl besetzter Solo-Tag6-Fahrt, 49 Selftest erster Lauf, 13 Event-LAN, 9 Rejoin, 22 Zweier-LAN, 22 Viererparty), finale Logs ohne ERROR/WARNING/Leaks, Schutzshader unberührt. Keine echte GPU-/Internet-/Windows-EXE-Prüfung behauptet.

## E17 – Solo sieben vollständige Tage gewonnen; Quatsch-Spielgeld über Tageswechsel bis zur echten Kündigung
Echte erneute 7-Solo-Serie VERSION29, Seed20261230 x2 mit unverändertem Physikschritt, neuer fixer Solo6-Faktor2,75 und Solo7-Faktor3,0. **Alle sieben Tage tatsächlich gewonnen:**

| Solo-Tag | Fahrt/Bonus | Vortag | Diebstahl | Offene-KO-Strafe | Quote | Rest |
|---|---:|---:|---:|---:|---:|---:|
| 1 | 690 | 0 | 30 | 0 | 300 | +360 |
| 2 | 714 | 360 | 33 | 0 | 700 | +341 |
| 3 | 942 | 341 | 36 | 0 | 1100 | +147 |
| 4 | 1436 | 147 | 39 | 80 | 1200 | +264 |
| 5 | 1404 | 264 | 42 | 0 | 1350 | +276 |
| 6 | 1888 | 276 | 45 | 0 | 1500 | +619 |
| 7 | 1525 | 619 | 48 | 0 | 1650 | +446 |

45 Hauptfahrten/56 Ereignisse ohne Upgrades, alle sieben Receipts rechnerisch korrekt, dieselbe echte Chronologie. Tag4 trotz zweier offen liegender Gäste gewonnen. Letzte zwei Solo-Tage mit reichlich Rücklage nach besser gespieltem Tag6; frühere Knie-auf-Boden-/Wartungsunterbrechungen bleiben. Keine weitere Balanceänderung: fünf Tage aller Spielerzahlen sowie sieben echte Solo-Tage sind jetzt bezeugt.

Andere tatsächliche Zweier-Quatsch-Serie (Seed20261226, Plan2, x1.5) mit zwei vollständigen Tagen gewonnen: Tag1 722 Fahrt/Bonus −30 Diebstahl +38 fiktiver Spielgewinn −400 Quote = +330; Tag2 659 +330 −33 −20 Spielgeldverlust −800 = +136. Kein Service/Upgrade oder geschenktes Geld. 13 tatsächliche Hauptfahrten, 16 Ereignisse, null offene KOs. An beiden Tagen echter Respawn und Nutzung der fiktiven Kirmesluft, je einmal Automat und Hütchenspiel, 4 reale Cart-Teilfahrten zusammen 299m, erneute Abklatsch-/Tape-Eingaben nach Tageswechsel. Tag1 tatsächliche unterschiedliche Münzwurfstimmen: Client Ja, Host Nein; Chef lehnte diesmal ab, kein Münzwurf. Tag2 separate Verluste korrekt zurückgesetzt, beide identische SHA-Host-Abrechnungen.

In der anschließenden echten Quatsch-Deckungsprobe mit demselben Seed wurden alle Quatschaktionen erneut bestätigt; die unterschiedlichen Münzwurfstimmen führten diesmal zum angenommenen und verlorenen Münzwurf. Resultat **echte Kündigung**, 640 € Fahrt/Bonus −30 Diebstahl −20 fiktives Spielgeld −320 Münzwurf (Hälfte der Einnahmen) −400 Quote = −130 €. Beide identischer SHA256 und korrekte Rechnung. Freiwilliges Risiko funktioniert im normalen Spiel, kein künstlicher Gewinner; keine realen Geldeinsätze. Damit 13 volle Prozessschichten aus Solo7, Zweier2×2 und Zweier1×2.

Verbesserungen/Abnahme:
1. Optionaler Dev-Quatsch-Plan prüft nun tatsächliche Abdeckung statt nur Vollständigkeit des Tages: beobachtetes Abklatschen, Tape, Mittragen/Entkommen, fiktive Rauchpause/Schnippen, gefahrene Cart-Strecke/Nebenfahrt und beide fiktiven Spiele, dazu korrekte Host-Receipt. 12 echte Deckungschecks im verlorenen, vollständig gespielten Tag grün, keine falsche Gewinnbehauptung. Keine Spielfunktion geändert.
2. README und Kommentare auf tatsächlich bestätigte sieben Solo-Tage, kleine Crew-Staffeln und echte TÜV-/Sicherungs-Hinweise aktualisiert; spätere Teamtage ausdrücklich nicht ausgemessen. Keine Timer-, Netzpaket- oder Balanceänderung, VERSION29 bleibt.
3. Größere abschließende Netzregression: echter Dreier-Reconnect mit verbleibendem Client und laufender Schicht, Drei-Prozess-Movement-/vorhandene Sprachpaket-Fixture über den Host, erneute reale Sitzpositionsmessung je 100 Samples auf Rad/Hilde/Spuk (je 0,000m Positionsabweichung, Drehwinkel unter .001 rad) und tatsächlicher Gäste-Auswurf (120 Samples zum letzten Host-Snapshot, vorübergehender Flugpeak 1,361m, letzte 20 Samples am Boden max .00495m). Keine neue Ragdoll-Regel und keine Behauptung identischer Flugphysik oder echtem Mikrofonbetrieb.

**157 grüne ausgeführte Prüfungen** (49 Selftest erster Lauf, 22 Zweier-LAN, 9 Result-Rejoin, 8 Dreier-Reconnect, 12 Drei-Prozess-Bewegung/Sprachfixture, 7 Sitzsync, 7 RAG-Auswurf, 22 Viererparty, 3 echte Solo-Serie, 6 alternative Quatsch-Zweierserie, 12 tatsächliche Quatsch-Deckung). Finale Logs ohne ERROR/WARNING/Leaks, alle drei Schutzshader byteidentisch mit Basis fe78530 und `World._follow_camera` ausführbarer Funktionsinhalt exakt unverändert. Kein GPU-Bild-, echter Internet-, Windows-EXE- oder Mikrofontest behauptet. Weitere Abnahme mit anderem Crew-Seed und Ressourcenpaket folgt.

## E18 – letzter anderer Vierer-Seed, finale Paketabnahme und dokumentierter Abschluss
Finale echte Vierer-Variabilitätsprobe auf VERSION29 mit anderem Seed20261226/Plan1 x1.5, vier Prozesse; die ersten drei Tage gewonnen, Tag4 reguläre Kündigung:

| Tag | Fahrt/Bonus | Service | Vortag | Diebstahl | Kauf/Bestechung | TÜV / offene-KO-Strafe | Quote | Rest |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 982 | 75 | 0 | 20 | 0 | 0 / 0 | 650 | +387 |
| 2 | 1379 | 75 | 387 | 33 | 140 | 0 / 80 | 1100 | +488 |
| 3 | 1272 | 75 | 488 | 36 | 95 | 120 / 160 | 1275 | +149 |
| 4 | 1468 | 75 | 149 | 39 | 25 | 0 / 120 | 1850 | −342 |

24 Hauptfahrten/32 Ereignisse, echte Fett-/Gurte-Käufe und vier tatsächlich
bezahlte Serviceaufträge, neun offen liegende KOs über die vier Schichten;
kumulierte Strafen und Bestechung waren konkrete Spielkonsequenzen.
Alle vier Prozesse identische SHA256 der vollständigen Host-Abrechnungen.
Keine neue Hauptplatz-Hof- oder frühere Hilde-Rampenmittelstück-Blockade,
vereinzelt stockende Segmente beim dritten Client. Keine dauerhafte
Sackgasse. Keine erneute Balanceänderung: jede Spielerzahl hat fünf Tage
bereits tatsächlich gewonnen; dieser schlechter gespielte alternative
Seed zeigt die gewünschte Möglichkeit zu scheitern, nicht einen neuen
Netz-/Abrechnungsfehler.

Noch ein echter Solo-Tag1, anderer Seed20270103 x2: 750€ Fahrgeld/Bonus,
−30 Diebstahl, −300 Quote = **+420€**, sechs Fahrten/acht Ereignisse, keine
offenen KOs, korrekte Abrechnung. 17 vollständige Prozessschichten in E18.

Abschließende Paketabnahme: sauberer Godot-4.8-Import, Windows-Preset
`--export-pack Windows` tatsächlich erfolgreich. Die .pck-Datei ist
52.919.924 Byte groß, SHA256
`a322688e570dfe8e0de2ff300e3676a8658580e5890e62874d7c5ed892dcec9f`.
Produziert aus dem getesteten Spielcode `b9efd7e` (danach nur
Dokumentationsänderungen). Aus einem leeren Verzeichnis mit
`--main-pack` tatsächlich Maptest + Selftest **62/62** bestanden und
zwei getrennte LAN-Prozesse ebenfalls aus dem Ressourcenpaket **22/22**
grün. Keine Projektquelldateien im Startverzeichnis, keine ERROR/WARNING/
Leaks in den finalen Logs. **99** grüne E18-Prüfungen einschließlich der
15 echten Schichtabschlusschecks; keine falsche Aussage über die
verlorene Viererschicht. Kein Windows-EXE-Export oder Windows-Start
behauptet: Exportvorlage/Wine lokal fehlten, keine Umgehung der
Netzwerksperre. Das PCK ist kein eigenständiges EXE.

Abschließende kurze [Abnahme](ABNAHME.md) enthält neu/erprobt/offen,
Startschritte, die bestätigten Quotenserien und bekannte Prüfgrenzen. Die
drei Schutzshader und `World._follow_camera` blieben gegenüber fe78530
exakt unverändert, größtes versioniertes Asset 7.497.116 Byte. Kein
Push zu GitHub. Kein weiteres Spielsystem angefangen.

### Letzte unabhängige Abnahme bis zum Nachtschichtende
Nach Ausgabe von Bundle32 wurden dessen Basis fe78530 und Bundle in einem
neuen, vorher leeren Git-Checkout tatsächlich abgeholt. HEAD exakt
97a71d8, Objektkonnektivität grün, frischer Godot-4.8-Import und 62/62
Maptest/Selftest ohne Fehler. Der abgegebene PCK-Stand blieb byteidentisch.

Weitere echte Schichten direkt aus demselben Ressourcenpaket, ohne
Quellprojekt im Arbeitsverzeichnis: vier separate Prozesse, Seed20270104,
ein vollständiger Tag mit +419 € bei650 (1024 Einnahmen +75 Service
−30 Diebstahl, acht Ereignisse, null offene KOs/Strafen, vier gleiche
Host-Receipts); Solo mit demselben Seed +446 € (776−30−300), acht
Ereignisse. Zusätzlich echter Dreier-Reconnect aus drei getrennten
Paketprozessen (8/8) und 74/74 UI-/Rauch-/Spielgeld-Prüfungen direkt aus
dem Paket. Insgesamt weitere **159 grüne Prüfungen** (62 Restore,
12 Vierer-Tag, 3 Solo-Tag, 8 Reconnect, 74 UI/Rauch/Spielgeld).
Keine ERROR/WARNING/Leaks in diesen finalen Protokollen. Kein weiterer
Spielcode geändert; dieses letzte Bundle enthält nur diesen Abnahme-
Nachtrag. Die bekannte Grenze bleibt: kein realer Windows-EXE-Start,
kein echter GPU-/Internet-/Mikrofon-Hardwaretest.

## Nacht 34 – reine Rauch-Optik
- Weiche, selbst erstellte RGBA-Wolken und züngelnde Flammen auf rotierenden Kamera-Billboards; transparente Ränder, Wachstum/Verblassen, Proximity Fade und Kamera-Distanzfade. Alle drei Spielbrandstellen nutzen das neue Material.
- Ausatmen startet 40 cm vor der Mundposition in Blickrichtung und bleibt als Weltpartikel zurück. Dünner Spitzenrauch und beim Ziehen hellere Glut; zwei eigene Handmodelle, kleinere Schachtel und geglättete Ego-Handbewegung.
- IK und visuelles Attachment am rechten Arm für lokale Spiegelfigur und Mitspieler. Nur ein sichtbares Weltmodell; keine zweite Kippe am Bauch. Physik, Regeln, Hitboxen, Geldbeträge und Zeitwerte unverändert. VERSION 30: bestehendes FX-Argument enthält die ID des Ausatmers, Paketformat unverändert. Keine Änderung an Pfützen-/Glitzer-Fix.
- Godot 4.8 Import ohne Fehler; Rauchtest 35/35, Rauch-LAN Host 6/6 und Client 5/5, allgemeiner Selbsttest 49/49. Partikelparameter, Textur-Alpha, Anhangpositionen, Glut, Kameraabstand und Übergabe wurden headless geprüft. Keine echte Forward+-Grafikausgabe verfügbar: GPU-Eindruck und Depth-Fade im tatsächlichen Spiel noch nicht visuell verifiziert.

## Reparatur und Kasse Kaputt
Basis main `c1b2859`. Körperliche Host-Reparaturen, sichtbarer Pfusch, Schraube/Kette/Kabel/Bremse,
neues Automatengehäuse mit echten Walzen, gestaffelten Stoppzeiten und Jackpot/Funktionen.
VERSION 31; `assets/server.json` und die geschützten Shader unverändert. Unabhängiger Swarm-Review,
359 gezielte Prüfungen und fünf tatsächliche erfolgreiche Tage (Solo 1+2, Crew 2/3/4 Tag 1).
Vollständige Abnahme inklusive reparierter Audio-Disconnection-Race und Dev-Timeout in
[ABNAHME-REPARATUR-AUTOMAT.md](ABNAHME-REPARATUR-AUTOMAT.md).

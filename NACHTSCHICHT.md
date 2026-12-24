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

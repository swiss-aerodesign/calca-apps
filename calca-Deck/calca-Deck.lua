-- ============================================================================
-- calca-Deck v4.4 - Vollbild-Anzeige für die calca-Programme
--
-- Für Jeti Sender DS/DC-24 und DS/DC-24 II (Farbdisplay)
--
-- Autor: Walter Loetscher
-- Version: v-4.4 - Vier neue Varianten für Segler (Modelle ohne Antrieb), im
--                  Menü gleich nach Simple:
--                    Segler                  wie Simple
--                    Segler: Peak            oben rechts gross die Höhe aus
--                                            calca-Peak unter der
--                                            Empfängerspannung
--                    Segler: Box, Peak       oben rechts calca-Box, unten
--                                            rechts die Höhe
--                    Segler: Box, Peak, Spd  dazu unten in der Mitte die
--                                            Geschwindigkeit
--                  Oben links steht bei allen die automatische Flugzeit wie
--                  bei Simple, der Flug wird über die Antennenwerte erkannt.
--                  "Segler: Peak" zeigt oben rechts die Höhe, Vario mit
--                  Flugmodus, die Markierungen Alt/Var/DR und die grösste
--                  Höhe des Fluges ("max ..."). Sie beginnt beim Start des
--                  Fluges neu.
-- Version: v-4.3 - Der Timer des Senders (v-4.1) und der Abschnitt TIMER im
--                  Menü (v-4.2) sind wieder entfernt: Der Emulator des
--                  DC/DS-24 II gibt einer Lua-App keinen Zugriff auf die
--                  Timer (timer = nil), der Teil liess sich also nirgends
--                  testen. Simple zeigt oben links die automatische Flugzeit
--                  allein.
-- Version: v-4.2 - Variante Simple: Im Menü zeigt der Abschnitt TIMER, was
--                  der Sender einer Lua-App über seine Timer hergibt (kein
--                  Zugriff, kein Timer gefunden, Name des gefundenen Timers
--                  oder die Fehlermeldung). So lässt sich sehen, weshalb auf
--                  der Anzeige kein Timer steht.
-- Version: v-4.1 - Die eigene Stoppuhr entfällt samt dem Abschnitt STOPPUHR im
--                  Menü (Geber Start/Stopp und Reset): Mit calca-Elec, -Plus
--                  oder -Fuel fliegt man nach den Prozenten, sonst mit einem
--                  Timer des Senders.
--                  Variante Simple, oben links: die Flugzeit läuft von selbst.
--                  Sie zeigt die Dauer des Fluges, den calca-Deck für die
--                  Statistics erkennt, und daneben den Zustand ("im Flug" /
--                  "am Boden"). Nach dem Flugende bleibt die Dauer stehen,
--                  bis der nächste Flug beginnt. Das Flugende gilt bei Simple
--                  erst nach einer Minute mit starkem Signal: So lange läuft
--                  die Uhr weiter, dann geht sie auf die Zeit bis zur Landung
--                  zurück.
--                  Darunter der erste Timer des Senders mit Name und Zeit,
--                  sofern einer eingerichtet ist. Das geht nur auf dem
--                  DC/DS-24 II ab Firmware 6.03: Erst dort kann eine Lua-App
--                  die Timer lesen (Bibliothek "timer"). Auf dem DC/DS-24
--                  steht die Flugzeit allein.
--                  Ohne Reset-Geber: Die tiefste Empfängerspannung zählt seit
--                  dem Einschalten; die Höchstwerte von Beschleunigung,
--                  Geschwindigkeit und Motor beginnen wie bisher mit jedem
--                  Flug neu.
-- Version: v-4.0 - Engine (Varianten "Fuel, Box, Engine" und "Fuel, Engine"):
--                  höchste Drehzahl und höchste Temperatur jedes Zylinders
--                  des Fluges. Die Höchstwerte beginnen beim Start des
--                  Fluges neu und bleiben nach dem Flugende stehen (was der
--                  Motor danach am Boden noch erreicht, zählt nicht mehr -
--                  z.B. die Temperatur, die nach dem Abstellen ansteigt).
--                  Vor dem ersten Flug zählen sie seit dem Einschalten, der
--                  Reset-Geber löscht sie.
--                  Mit Box (untere Zeile): "max ..." unter der Drehzahl; bei
--                  drei oder vier Temperaturen steht der Höchstwert klein
--                  über der oberen und unter der unteren Zeile, bei einer
--                  oder zwei unter dem Wert (das Label steht neu als Titel
--                  darüber: "Temp 1"). Auf dem DS/DC-24 II ist die untere
--                  Zeile dafür höher (die Trennlinie rückt nach oben), auf
--                  dem DS/DC-24 stehen die Zeilen enger.
--                  Ohne Box (oben rechts): "max ..." neben "RPM", die
--                  Temperaturen wie oben.
-- Version: v-3.9 - Feld Speed (calca-Spd): rechts neben dem Titel steht in
--                  Klammern die höchste Geschwindigkeit des Fluges, z.B.
--                  "(max 240)"; der Titel steht dafür am linken Rand. Sind
--                  die Alarme aus und hat der lange Titel daneben nicht
--                  Platz, steht links nur "Alarm aus" (und wenn nötig das
--                  Maximum ohne Klammern). Das Maximum beginnt
--                  beim Start des Fluges neu (wie die Schleppzeiger der
--                  Beschleunigung), ebenso mit dem Reset-Geber. Gezählt wird
--                  der Wert jedes langsamen Durchlaufs und, wenn calca-Spd
--                  sein eigenes Maximum (maxSpeed) erhöht, auch dieses.
--                  Statistics: auf dem DS/DC-24 II höchstens fünf Zeilen
--                  (DS/DC-24 wie bisher vier). Aufgezeichnet werden immer
--                  fünf; wie viele Platz haben, entscheidet die Anzeige.
-- Version: v-3.8 - Statistics neu nach Prioritäten, höchstens vier Zeilen:
--                  1 Signal (eine Zeile: Schnitt der Rohwerte aller Antennen
--                    der verbundenen Empfänger, statt wie bisher eine Zeile
--                    pro Empfänger mit zwei Kurven; das gedämpfte Band
--                    darunter reicht bis zum tiefsten Schnitt der Stützstelle)
--                  2 Empfängerspannung (neu; bei zwei Empfängern die
--                    tiefere). Die Skala reicht in ganzen Volt um den
--                    Bereich des Fluges, damit Einbrüche sichtbar sind.
--                  3 Antrieb (Strom bzw. Fuel Flow, wie bisher)
--                  4 Strom der Empfangsanlage (calca-Box, beide Eingänge
--                    zusammen, wie bisher)
--                  5 Geschwindigkeit: calca-Spd, wenn es läuft und einen
--                    Sensor hat (auch in Varianten ohne Spd), sonst ein
--                    Telemetriewert des Modells. Gesucht wird nach Label,
--                    Einheit und Gerät: zuerst eine Geschwindigkeit
--                    gegenüber der Luft ("Geschwind." des MSPEED,
--                    "AirSpeed" des GPS-Loggers), sonst jene des GPS
--                    ("Speed" des GPS-Loggers); diese heisst in der Zeile
--                    "GPS" statt "Speed". Steht der Wert gegenüber der
--                    Luft im Modell, wird aber nicht geliefert, gilt die
--                    GPS-Geschwindigkeit (entschieden vor dem Start).
--                  6 Höhe: calca-Peak, wenn es läuft und einen Sensor hat,
--                    sonst ein Telemetriewert (relative Höhe vor Vario vor
--                    GPS). Höhe aus der Telemetrie zählt ab dem Start des
--                    Fluges.
--                  7 Beschleunigung (Quelle wie im Feld Beschleunigung),
--                    mit den Extremwerten aus jedem Loop. Neu wird auch
--                    das Label "Acc_Z" des GPS-Loggers erkannt.
--                  Was es im Modell nicht gibt, fällt weg. Die Zeilen
--                  füllen die Seite (bisher höchstens 64 Pixel hoch); haben
--                  bei vier Zeilen die drei Textzeilen nicht Platz, werden
--                  die ersten drei gezeigt. Skalen: Geschwindigkeit und
--                  Höhe mit rundem Endwert, Beschleunigung in ganzen G; reicht
--                  eine Skala unter 0, ist die Nulllinie eingezeichnet.
--                  Menü: neuer Abschnitt Statistics mit der Quelle für
--                  Geschwindigkeit und Höhe (Automatisch, Aus oder ein
--                  bestimmter Wert; Plätze 13 bis 16 in "engine").
-- Version: v-3.7 - 1) Stehengebliebene Quellen: calca-Deck merkt, wenn eine
--                     calca-App nicht mehr läuft (z.B. nach einer
--                     Fehlermeldung). Apps, die metadata.heartbeat = true
--                     melden, frischen metadata.lastUpdate in jedem Loop
--                     auf; ändert sich der Wert 12 langsame Durchläufe lang
--                     nicht (3 s), steht im Feld "läuft nicht" statt der
--                     letzten Werte. Das gilt für calca-Elec ab v-8.2,
--                     calca-Plus ab v-6.8, calca-Fuel ab v-2.3, calca-Box ab
--                     v-3.5, calca-Peak ab v-2.0, calca-Spd ab v-1.5 und wie
--                     bisher für calca-Log (dort bisher 2 s). Ältere
--                     Versionen gelten wie bisher als laufend, solange ihre
--                     Tabelle da ist. Gezählt werden die eigenen Durchläufe,
--                     nicht die Zeit: steht der ganze Sender kurz still,
--                     gilt deswegen keine Quelle als stehengeblieben.
--                     Die Tabellen der anderen Apps holt nur noch
--                     exportTable().
--                  2) Statistics, Flugende:
--                     a) Ist kein Empfänger mehr verbunden (Q = 0 bei allen
--                        Empfängern) und war in diesem Flug schon einer
--                        verbunden, endet der Flug nach 30 s
--                        (STAT_LINK_MS). Gilt in allen Varianten. Bisher
--                        lief die Flugzeit in der Variante Simple weiter,
--                        wenn der Empfänger in den 60 s nach der Landung
--                        ausgeschaltet wurde.
--                     b) Varianten mit Antrieb, wenn die Antriebs-App keinen
--                        Sicherheitsschalter hat: bisher endete der Flug
--                        nie. Neu gilt die Regel der Variante Simple
--                        (schwächster Antennenwert 60 s lang nie unter 30),
--                        solange dabei die Drossel im Leerlauf steht
--                        (höchstens 10 %, STAT_IDLE_THR) und der Antrieb
--                        nicht über der Startschwelle liegt. Mit
--                        Sicherheitsschalter endet der Flug unverändert
--                        sofort beim Sichern.
--                     c) Das Flugende wird auf den Beginn der Wartezeit
--                        zurückdatiert: Flugdauer, Extremwerte und Kurven
--                        enthalten die 60 s bzw. 30 s Wartezeit nicht mehr.
--                     d) Messwerte ohne Verbindung zählen nicht zu den
--                        Extremwerten (Antennen: Empfänger nicht verbunden;
--                        Antrieb und Box: App läuft nicht). In der Kurve
--                        bleibt die Lücke als 0 sichtbar.
--                  3) Box: liefert calca-Box für einen Akku 0 V (Empfänger
--                     aus oder Telemetrielücke), steht "---" in neutraler
--                     Farbe statt "0%" in Alarmfarbe.
--                  4) Speed: ohne Sensor in calca-Spd steht "---" statt
--                     "0 kmh" (ausser der Simulationsschalter von calca-Spd
--                     ist ein). Sind die Alarme in calca-Spd ausgeschaltet,
--                     steht das im Titel des Feldes.
--                  Die Zeichenfunktionen sind unverändert.
--
-- Version: v-3.6 - Variante Simple: Die Flugerkennung über die Antennenwerte
--                  hat eine einzige Schwelle in der Skala der Rohwerte,
--                  STAT_ANT_LIMIT = 30. Verglichen wird wie bisher der
--                  schwächste Rohwert aller Antennen im Moment (nicht der
--                  geglättete Wert der Anzeige).
--                    Start: der Wert liegt 1 s lang unter 30
--                           (STAT_ANT_AIR_MS, bisher 3 s).
--                    Ende:  er war 60 s lang nie mehr unter 30
--                           (STAT_ANT_GND_MS, bisher 10 s).
--                  Bisher galten die Schwellen 6 und 8 der Jeti-Skala 0 bis
--                  9; mit den Rohwerten sprach die Erkennung damit nie an.
--                  Die Zeiten sind an den vier Flügen vom 26.12.2026
--                  nachgerechnet: Am Boden lag der Wert immer über 30, im
--                  Flug meist auch und nur zeitweise darunter. Mit 3 s und
--                  10 s zerfiel ein Flug deshalb in mehrere Stücke.
--                  Folgen: Der Flug beginnt in der Auswertung erst mit dem
--                  ersten Unterschreiten und endet bis zu 60 s nach der
--                  Landung.
--                  Die Varianten mit Antrieb erkennen den Flug unverändert
--                  am Strom bzw. Fuel Flow.
--
-- Version: v-3.5 - 1) Signal: Die Antennenwerte stehen vorne. Im Feld Signal
--                     stehen sie in der grösseren Schrift, die Q-Werte klein
--                     darunter (bisher umgekehrt). Q misst vor allem den
--                     Rückkanal und sagt wenig über den Empfang im Modell.
--                     Angezeigt werden die Rohwerte des Senders
--                     (system.getTxTelemetry().RSSI, zweistellig), aber
--                     geglättet: Tiefpass mit ANT_TAU_MS = 3 s, und die
--                     Zahl wechselt erst, wenn der geglättete Wert um
--                     ANT_HYST = 1.5 davon abweicht. Bisher stand alle
--                     250 ms der ungefilterte Rohwert da und sprang ständig.
--                     Zur Einordnung (Messflüge vom 26.12.2026): Die
--                     Jeti-Anzeige A1/A2 (0 bis 9) stand bei Rohwerten von
--                     37 bis 78 durchwegs auf 9.
--                  2) Statistics neu aufgebaut: Kurven über drei Viertel der
--                     Breite statt kurzer Blöcke. Links stehen Label und
--                     Extremwerte untereinander, die Kopfzeile ist klein.
--                     Pro Kurve 128 Stützstellen (bisher 64) mit dem
--                     Mittelwert; Antrieb und Box zusätzlich mit dem
--                     Höchstwert als dünne Linie darüber. Auf der Grundlinie
--                     steht jede Minute eine Marke.
--                     Die Zeile "Signal Q" gibt es nicht mehr. Dafür hat
--                     jeder Empfänger eine Zeile mit beiden Antennen: A1
--                     blau, A2 gelb, links ihr tiefster und höchster Rohwert
--                     im Flug. Die Zeile des zweiten Empfängers erscheint,
--                     wenn er sich beim Start des Fluges meldet. Alle
--                     Antennenzeilen haben dieselbe Skala.
--                     Am Flugende wird die angefangene Stützstelle noch
--                     übernommen, die Kurven reichen bis zum Schluss.
--                  3) Demo: Antennenwerte in der Grösse der Rohwerte.
--                  Die Flugerkennung ist unverändert. Hinweis: Die
--                  Erkennung der Variante Simple (STAT_ANT_AIR/GND) wurde
--                  für Antennenwerte von 0 bis 9 ausgelegt und spricht mit
--                  den Rohwerten nicht an.
--
-- Version: v-3.4 - 1) Neue Variante "Elektro: Plus, Box, Log" für Flüge mit
--                     dem Logger. Aufbau wie "Plus, Box"; unten in der Mitte
--                     steht statt der Modellzeit die Temperatur, die
--                     calca-Log mit seinem eigenen Sensor misst. Darunter
--                     der Zustand der Aufzeichnung: "REC" mit der Laufzeit
--                     (grün), "Log armiert" (Akku gewählt, wartet aufs
--                     Scharfschalten), "Log nicht armiert" (orange) oder
--                     "Log FEHLER" (rot). Die Werte kommen aus der neuen
--                     Export-Tabelle von calca-Log (ab v-2.1); mit einer
--                     älteren Version oder ohne calca-Log steht im Feld
--                     "calca-Log läuft nicht". Kennung der Variante:
--                     "plus-box-log". Sie steht im Menü nach den übrigen
--                     Elektro-Varianten; gespeicherte Einstellungen bleiben
--                     gültig, weil pro Modell die Kennung gespeichert ist.
--                  2) Box: Das Akkusymbol eines BEC-Eingangs ist jetzt wie
--                     der Balken in calca-Box zu drei Vierteln grün gefüllt,
--                     sobald dort Spannung anliegt (bisher immer leer, was
--                     wie ein leerer Akku aussah). Ohne Spannung bleibt es
--                     leer. Die Spannung steht wie bisher daneben.
--
-- Version: v-3.3 - Beschleunigung: in der dritten Zeile stehen jetzt beide
--                  Schleppzeiger, der tiefste und der höchste Wert des
--                  Fluges ("-1.2 / 6.4", bisher nur "max 6.4"). Beide werden
--                  in jedem Durchlauf mitgeführt und beginnen gemeinsam neu
--                  (neuer Flug, Reset der Stoppuhr, andere Quelle).
--
-- Version: v-3.2 - Beschleunigung: die Quelle wird selbst gesucht, im Menü
--                  muss nichts mehr zugewiesen werden. Rangfolge:
--                    1. Z-Achse eines GPS-Loggers ("Beschl. Z" o. ä.)
--                    2. Z-Achse eines anderen Sensors
--                    3. G-Kraft eines Assist-Empfängers (Gesamtwert, das
--                       Feld heisst dann "Beschleunigung" ohne Z)
--                  Liefert die erste Quelle keinen gültigen Wert, gilt die
--                  zweite. Ohne solche Sensoren gibt es kein Feld
--                  Beschleunigung, dann stehen wie bisher Senderakku bzw.
--                  Modellzeit da. Gesucht wird in der Sensorliste des
--                  Modells: beim Start der App und beim Öffnen des Menüs.
--                  Im Menü (Abschnitt Beschleunigung, Zeile Quelle) steht
--                  "Automatisch" mit der gefundenen Quelle; wählbar sind
--                  auch "Aus" und wie bisher ein bestimmter Telemetriewert.
--                  Gespeichert in der Tabelle "engine", Plätze 11 und 12:
--                  0/0 = automatisch, 0/1 = aus, sonst ID und Parameter.
--
-- Version: v-3.1 - Beschleunigung Z: in der dritten Zeile des Feldes steht
--                  der höchste Wert des Fluges ("max 6.4"). Er wird in jedem
--                  Durchlauf mitgeführt (nicht nur alle 250 ms) und beginnt
--                  neu, wenn die Statistik einen neuen Flug erkennt - er
--                  bleibt also nach der Landung bis zum nächsten Start
--                  stehen. Vor dem ersten Flug gilt er seit dem Einschalten.
--                  Der Geber "Reset" der Stoppuhr löscht ihn ebenfalls.
--
-- Version: v-3.0 - Beschleunigung in der Z-Achse (Assist-Empfänger oder
--                  GPS-Logger) in der unteren Zeile. Der Sensor wird im Menü
--                  zugewiesen (Abschnitt Beschleunigung); der Wert kommt
--                  direkt aus der Telemetrie, mit der Einheit des Sensors.
--                  Rangfolge der unteren Felder:
--                    rechts: Höhe (Peak) - sonst Beschleunigung - sonst
--                            Senderakku
--                    Mitte:  Geschwindigkeit (Spd) - sonst Beschleunigung,
--                            wenn rechts die Höhe steht - sonst Modellzeit
--                  Modellzeit und Senderakku stehen also nur noch dort, wo
--                  nichts anderes Platz braucht. Ohne zugewiesenen Sensor
--                  bleibt alles wie bisher. Kein Platz für die
--                  Beschleunigung ist bei "Plus, Box, Peak, Spd" und bei
--                  "Fuel, Box, Engine" (dort fehlt auch die Zeile im Menü).
--                  Gespeichert wird der Sensor in der Tabelle "engine"
--                  (Plätze 11 und 12).
--
-- Version: v-2.9 - Verbrenner mit Engine und Box (Temperaturen unten
--                  rechts): auch bei drei oder vier Temperaturen steht vor
--                  jedem Wert klein die Nummer (1 bis 4), damit klar ist,
--                  welcher Zylinder gemeint ist. Es ist die Nummer des
--                  Sensorplatzes im Menü (T1 bis T4).
--
-- Version: v-2.8 - Plus: hinter dem C-Wert steht in Klammern der gemessene
--                  C-Wert, wie in der Anzeige von calca-Plus ("30C (27C)").
--                  Braucht calca-Plus ab v-6.5, mit einer älteren Version
--                  steht nur der eingestellte C-Wert. Der Text bleibt rechts
--                  von der Spannung, auch wenn er breit ist.
--
-- Version: v-2.7 - Elec und Plus, Bereich oben links:
--                  1) Oberste Zeile links: "Bat 1" bzw. "Bat 2" (statt Akku/
--                     Battery) und gleich daneben die Kapazität des gewählten
--                     Akkus. Bei Elec stand sie bisher rechts oben, bei Plus
--                     fehlte sie.
--                  2) Plus: in der zweiten Zeile in der Mitte der C-Wert des
--                     gewählten Akkus ("30C", wie in calca-Plus eingestellt).
--                     Links davon steht weiter die Spannung, darunter ihr
--                     Balken.
--
-- Version: v-2.6 - Elec und Plus, Bereich oben links:
--                  1) Plus: senkrechter Spannungsbalken am linken Rand unter
--                     der Spannung, in der freien Ecke neben dem Bogen (das
--                     Instrument bleibt, wie es ist). Skala 3.50 bis 4.20 V
--                     pro Zelle, Füllung grün = gut, orange = Voralarm,
--                     rot = unter der Alarmschwelle. Ein Querstrich zeigt
--                     die Alarmschwelle. Braucht calca-Plus ab v-6.4; mit
--                     einer älteren Version ist der Balken blau und ohne
--                     Querstrich.
--                  2) Über dem Lastbalken steht nicht mehr der Strom bei
--                     Vollgas, sondern der Strom, der zur Drosselstellung
--                     gehört (loadAtThrottle) - auch bei gesichertem
--                     Antrieb. Er folgt der Drossel in jedem Durchlauf.
--
-- Version: v-2.5 - Feld Höhe (calca-Peak, unten rechts): am linken Rand
--                  untereinander die drei Markierungen Alt, Var und DR, in
--                  den Farben von calca-Peak:
--                    Alt, Var  grün = gültig, rot = ungültig
--                    DR        grün (bis 5 s), orange (5-10 s), rot (über
--                              10 s); nicht aktiv: ohne Farbe, Schrift grau
--                  Titel, Höhe und Vario/Flugmodus stehen rechts daneben.
--                  Passt die untere Zeile dort nicht mehr hinein, entfällt
--                  der Flugmodus. Die Werte kommen aus der Export-Tabelle
--                  von calca-Peak (ab v-1.9), calca-Peak bleibt unverändert.
--
-- Version: v-2.4 - Elec und Plus, Bereich oben links:
--                  1) Markierungen wie bei Fuel: M bei "Mehrere Flüge" und
--                     das Stumm-Symbol, wenn die Alarme stumm sind. Sie
--                     stehen rechts oben neben S/R (braucht calca-Elec ab
--                     v-8.1 bzw. calca-Plus ab v-6.3, sonst fehlen sie).
--                  2) Elec: Kapazität des Akkus genauer - unter 1 Ah in mAh
--                     ("350 mAh"), bis 10 Ah mit zwei Stellen ("2.20 Ah"),
--                     darüber mit einer ("12.0 Ah"). Bisher immer eine
--                     Stelle, aus 350 mAh wurde so "0.3 Ah".
--
-- Version: v-2.3 - 1) Modellzeit (die "Model Time" des Senders) unten in der
--                     Mitte, in allen Varianten, in denen dieses Feld frei
--                     war (also ohne Spd und ohne Engine unten).
--                     Die laufende Modellzeit kann eine Lua-App auf dem
--                     DS/DC-24 nicht abfragen. Der Sender speichert sie aber
--                     in der Modelldatei (Abschnitt "Common", Feld
--                     "Model-Time2", in Sekunden). calca-Deck liest diesen
--                     Stand einmal beim Start: Angezeigt wird die Modellzeit,
--                     wie sie der Sender zuletzt gespeichert hat - sie läuft
--                     während des Fluges NICHT mit.
--                  2) Simple: unten links das Signal, in der Mitte die
--                     Modellzeit, rechts der Senderakku. Die Uhrzeit entfällt.
--
-- Version: v-2.2 - Plus: oben links steht wie bei Elec die Nummer des Akkus
--                  ("Akku 1" oder "Akku 2"). Die Spannung rückt dafür in die
--                  zweite kleine Zeile darunter, die Temperatur bleibt rechts.
--
-- Version: v-2.1 - Bereich oben links:
--                  1) Fuel (Turbine und Verbrenner): hinter "Tank" steht die
--                     Nummer des Tanks, "Tank 1" oder "Tank 2" (braucht
--                     calca-Fuel ab v-2.2, sonst steht nur "Tank").
--                  2) Elec und Plus sind gleich aufgebaut wie die Turbine:
--                     unten links der Rest in mAh (Kapazität minus Verbrauch,
--                     ab 10 Ah in Ah) statt des Verbrauchs, unten rechts der
--                     Strom mit höchstens drei Ziffern (0.01 bis 9.99, 10.0
--                     bis 99.9, ab 100 ganze Ampere), davor klein REM und
--                     FLOW.
--                  3) Elec und Plus: die Drosselstellung in % steht klein
--                     neben dem Balken und wandert mit der Füllung (braucht
--                     calca-Elec ab v-8.0 bzw. calca-Plus ab v-6.2, sonst
--                     fehlt die Zahl). Eine zweite Zahl darunter gibt es hier
--                     nicht, der Strom steht unten rechts. Drossel und Balken
--                     werden in jedem Loop aufgefrischt, der Balken folgt
--                     dem Strom ohne Verzögerung.
--                  Die Varianten Verbrenner sind bis auf die Tanknummer
--                  unverändert.
--
-- Version: v-2.0 - 1) Varianten 6 bis 8 mit calca-Plus statt calca-Elec:
--                        6 Elektro: Plus, Box
--                        7 Elektro: Plus, Box, Peak
--                        8 Elektro: Plus, Box, Peak, Spd
--                     Eine Variante mit calca-Elec und Box gibt es nicht mehr:
--                     Ein Modell, das mit v-1.8 auf "Elec + Box" stand, steht
--                     neu auf "Elektro: Elec".
--                  2) Engine: bis zu vier Temperaturen (T1 bis T4), z.B. für
--                     Vierzylinder. Bei drei oder vier stehen sie in zwei
--                     Zeilen. Oben rechts rückt dafür auf dem DS/DC-24 die
--                     Empfängerspannung in eine Zeile zusammen; unten stehen
--                     die Werte dann ohne Titel und Label in der Reihenfolge
--                     T1 T2 / T3 T4.
--                     Demo-Werte: Bei Varianten mit Engine gibt es zusätzlich
--                     "Ein, 4 Temp.", sonst simuliert die Demo zwei.
--                  3) Flugzeit (Simple) in einer neuen Schrift: runde Ziffern
--                     mit gleichmässiger Strichstärke statt der eckigen
--                     Segmentziffern, und kleiner (TIME_H = 44 Zeilen hoch
--                     statt 56). Die Ziffern sind als Umrisse gespeichert
--                     (Tabelle DIGIT, erzeugt mit tools/deck-ziffern.py) und
--                     werden mit dem Renderer gefüllt.
--
-- Version: v-1.9 - 1) Fünfzehn Varianten, neu benannt: zuerst der Typ, dann
--                     die beteiligten calca-Programme (Tabelle VARIANTS):
--                        1 Simple
--                        2 Elektro: Elec
--                        3 Elektro: Plus
--                        4 Elektro: Elec, Peak
--                        5 Elektro: Plus, Peak
--                        6 Elektro: Elec, Box
--                        7 Elektro: Elec, Box, Peak
--                        8 Elektro: Elec, Box, Peak, Spd
--                        9 Turbine: Fuel
--                       10 Turbine: Fuel, Box
--                       11 Turbine: Fuel, Box, Spd
--                       12 Verbrenner: Fuel
--                       13 Verbrenner: Fuel, Box
--                       14 Verbrenner: Fuel, Box, Engine
--                       15 Verbrenner: Fuel, Engine
--                     Angezeigt wird genau, was im Namen steht: die Höhe nur
--                     mit Peak, die Geschwindigkeit nur mit Spd (bis v-1.8
--                     erschienen beide von selbst, sobald die App lief).
--                     Läuft eine genannte App nicht, steht in ihrem Feld ein
--                     Hinweis.
--                  2) Pro Modell wird neu die Kennung der Variante gespeichert
--                     (id), nicht mehr die Nummer. Die Liste darf deshalb
--                     umgestellt und ergänzt werden. Eine mit v-1.0 bis v-1.8
--                     gespeicherte Nummer wird beim Laden umgerechnet. Die
--                     frühere "Elec Plus + Box" gibt es nicht mehr, sie wird
--                     zu "Elektro: Plus".
--                  3) Engine ist kein calca-Programm: Drehzahl und bis zu zwei
--                     Temperaturen kommen direkt aus der Telemetrie. Die
--                     Sensoren werden im Menü zugewiesen (der Abschnitt ist
--                     nur bei Varianten mit Engine sichtbar).
--                       ohne Box: oben rechts, unter der Empfängerspannung
--                       mit Box:  unten, rechts vom Signal
--                  4) Unten steht das Signal immer links, alles Weitere
--                     rechts davon (Simple unverändert: Uhrzeit, Signal,
--                     Sender).
--
-- Version: v-1.8 - Unterer Teil, Varianten 2 bis 10:
--                    Mitte:  Geschwindigkeit aus calca-Spd (ab v-1.3), darunter
--                            die momentan geltende Minimalgeschwindigkeit und
--                            die Konfiguration (Klappen 0, 1 oder 2). Rot,
--                            wenn im Flug die Minimalgeschwindigkeit
--                            unterschritten ist.
--                    Rechts: Höhe aus calca-Peak (ab v-1.9), darunter Vario
--                            und Flugmodus. Rot bei Dead Reckoning.
--                  Läuft calca-Spd nicht, bleibt die Mitte frei; läuft
--                  calca-Peak nicht, steht rechts wie bisher der Senderakku.
--
-- Version: v-1.7 - Zweites Vollbild-Fenster "Statistics" für die Auswertung
--                  nach dem Flug (Telemetriefenster 2). Pro Wert eine Zeile:
--                  links das Label, in der Mitte der Verlauf während des
--                  Fluges, rechts Maximum und Minimum während des Fluges.
--                  Zeilen je nach Variante: Antrieb (Strom bzw. Fuel Flow),
--                  Signal Q, Antenne, Gesamtstrom der Central Box.
--                  Flugerkennung (Konstanten STAT_...):
--                    mit Antrieb: Start, wenn Strom bzw. Fuel Flow 2 s lang
--                    über 40 % des Vollgaswerts liegt; Ende, wenn der Antrieb
--                    gesichert bzw. abgestellt wird.
--                    Simple: Start, wenn der schwächste Antennenwert 3 s lang
--                    höchstens 6 ist; Ende, wenn er 10 s lang mindestens 8 ist.
--                  Die Auswertung bleibt stehen, bis der nächste Flug beginnt.
--                  Aufgezeichnet wird in loop(), auch wenn kein Fenster
--                  sichtbar ist. Pro Zeile 64 Stützstellen mit Min und Max;
--                  ist der Speicher voll, wird die Auflösung halbiert.
--
-- Version: v-1.6 - Unterer Teil: Die Flugzeit gibt es nur noch in der
--                  Variante Simple. In allen anderen Varianten steht unten
--                  links das Signal in kleiner Schrift: ein oder zwei Q-Werte
--                  (Empfänger 1 und 2) und zwei bzw. vier Antennenwerte. Das
--                  mittlere Feld ist dort vorerst frei.
--
-- Version: v-1.5 - Variante Turbine, Balken wieder wie am Anfang, aber ruhig:
--                  Der Balken folgt dem Fuel Flow der Drosselstellung
--                  (loadAtThrottle im Verhältnis zu loadAtFull) und geht nie
--                  auf 0: bei 0 % Drossel steht er auf dem Leerlaufverbrauch.
--                  Grau = Triebwerk läuft nicht, blau = läuft.
--                  calca-Fuel liefert den Wert nur einmal pro Sekunde; der
--                  Balken läuft deshalb in jedem Loop weich auf den neuen
--                  Wert zu (Zeitkonstante BAR_SMOOTH_MS), ähnlich wie ein
--                  Triebwerk hochläuft. Die Zahlen bleiben die genauen Werte.
--                  v-1.4 (Balken folgt der Drossel, leer bei S) ist damit
--                  zurückgenommen.
--
-- Version: v-1.4 - Variante Turbine, Verhalten des Balkens (braucht
--                  calca-Fuel ab v-2.1 für den Leerlaufwert):
--                    Sicherheitsschalter auf S: Balken leer.
--                    Schalter auf R, Countdown läuft: Balken grau.
--                    Countdown abgelaufen: Balken blau, gleiche Höhe.
--                  Die Höhe folgt weiter in jedem Loop der Drossel, beginnt
--                  aber beim Leerlaufverbrauch: 0 % Drossel = Leerlaufwert,
--                  100 % = Vollgaswert, dazwischen linear.
--
-- Version: v-1.3 - Variante Turbine:
--                  1) Der Balken folgt der Drosselstellung (0..100 %) statt
--                     dem Fuel Flow und wird in jedem Loop aufgefrischt statt
--                     nur viermal pro Sekunde - er läuft dadurch ruhig mit.
--                     Die Zahl über dem Balken ist weiterhin der Fuel Flow
--                     bei Vollgas.
--                  2) Bei stehendem Triebwerk steht unten rechts 0 statt
--                     nichts.
--                  3) Die Werte unten haben kleine Labels davor: REM für den
--                     Rest, FLOW für den Fuel Flow. Damit beides Platz hat,
--                     sind auch die Einheiten klein geschrieben.
--
-- Version: v-1.2 - Variante Turbine, Verhalten bei abgestellter Turbine:
--                  1) Die Zahl neben dem Balken zeigt dann den theoretischen
--                     Fuel Flow der aktuellen Drosselstellung (loadAtThrottle),
--                     nicht mehr 0.
--                  2) Unten rechts steht wieder der Fuel Flow mit Einheit,
--                     aber nur solange die Turbine läuft.
--                  3) Abgestellt und Drossel auf 0 %: der graue Balken geht
--                     auf 0 statt auf den Leerlaufverbrauch.
--
-- Version: v-1.1 - Variante Turbine, Bereich oben links:
--                  1) Unten links steht der verbleibende Treibstoff in mL
--                     (Tankinhalt minus Verbrauch) statt des Verbrauchs.
--                  2) Drosselstellung und Fuel Flow wandern mit dem Balken:
--                     links neben dem Balken, auf der Höhe der Oberkante der
--                     Füllung, steht die Drosselstellung in %, direkt
--                     darunter der Fuel Flow in mL/min als Zahl ohne Einheit.
--                     Unten rechts steht dafür nichts mehr.
--                  Die übrigen Varianten sind unverändert.
--
-- Version: v-1.0 - 1) Zehn Varianten mit neuen Namen (Tabelle VARIANTS). Jede
--                     Variante ist eine Kombination aus Antrieb, Peak und
--                     Box, weitere lassen sich als eine Zeile anhängen:
--                        1 Simple            6 Elec + Box
--                        2 Elec              7 Elec Plus + Box
--                        3 Elec Plus         8 Turbine + Box
--                        4 Elec + Peak       9 Gas
--                        5 Elec Plus + Peak 10 Gas + Box
--                     ACHTUNG: Die gespeicherte Nummer hat eine neue
--                     Bedeutung, die Variante pro Modell neu wählen.
--                  2) Varianten mit Box: oben rechts steht statt der
--                     Empfängerspannung die Stromversorgung aus calca-Box
--                     (ab v-3.2): zwei stehende Akkus nebeneinander mit
--                     Typ, Spannung gesamt und pro Zelle und Prozent, darunter
--                     der Strombalken mit den Strömen beider Eingänge,
--                     Gesamtstrom, Maximum und Alarm-Flag.
--                  3) Varianten mit Peak zeigen vorläufig dasselbe wie die
--                     Variante ohne Peak - die Anzeige dazu folgt.
--
-- Version: v-0.9 - calca-Fuel wird in zwei Varianten aufgeteilt:
--                    4  Turbine     nur für Turbinen. Oben links steht der
--                                   Typ (JetCat oder Frank) und der Countdown
--                                   der Startsequenz.
--                    5  Verbrenner  für Kolbenmotoren (Methanol, Gasoline).
--                                   VORLÄUFIG gleiche Darstellung wie die
--                                   Turbine, ohne Typ und Countdown - die
--                                   eigene Darstellung folgt.
--                  Passt der in calca-Fuel eingestellte Triebwerkstyp nicht
--                  zur Variante, bleibt die Typ-Zeile leer.
--                  Ein gespeicherter Wert 4 (bisher "Tank") ist neu "Turbine".
--
-- Version: v-0.8 - Variante calca-Fuel ausgebaut (braucht calca-Fuel ab v-2.0):
--                    links oben unter "Tank" klein der Triebwerkstyp
--                    (Methanol, Gasoline, JetCat, Frank), darunter bei
--                    Turbinen der Countdown der Startsequenz;
--                    neben dem Balken klein die Drosselstellung 0..100 %;
--                    rechts oben neben dem Tankinhalt die Markierungen wie
--                    im Fenster von calca-Fuel: S/R (Sicherheitsschalter),
--                    M (Mehrere Flüge) und das Stumm-Symbol.
--                  S/R erscheint auch bei calca-Elec und calca-Plus, wenn
--                  dort ein Motorsicherheitsschalter zugewiesen ist.
--                  Lastbalken schmäler (14 statt 16) und weniger hoch.
--                  Instrument sitzt zwei Textzeilen tiefer, damit die Texte
--                  am linken Rand Platz haben.
--
-- Version: v-0.7 - Instrument oben links schmäler, rechts daneben ein
--                  senkrechter Lastbalken: unten 0, oben der eingestellte
--                  Wert bei Vollgas (Strom bzw. Fuel Flow). Blau = es fliesst,
--                  grau = Antrieb gesichert/abgestellt; der graue Balken
--                  zeigt, was bei dieser Drosselstellung fliessen würde.
--                  Der aktuelle Wert steht unter dem Balken, der Verbrauch
--                  links unter dem Instrument.
--                  Braucht dafür die neuen Export-Felder loadAtThrottle,
--                  loadAtFull und driveOff: calca-Elec ab v-7.9, calca-Plus
--                  ab v-6.1, calca-Fuel ab v-1.9. Mit älteren Versionen
--                  bleibt der Balken leer.
--
-- Version: v-0.6 - Die App heisst neu calca-Deck (von "flight deck"), bisher
--                  calca-Visu. Inhaltlich unverändert gegenüber v-0.5.
--                  Achtung: Für den Sender ist das eine neue App. Die alte
--                  calca-Visu löschen, die Einstellungen pro Modell neu
--                  setzen und das Telemetriefenster neu zuweisen.
--
-- Version: v-0.5 - 1) Modellname wieder auf dem Display: oben rechts über der
--                     Empfangsanlage. So behält das Instrument seine Grösse.
--                  2) Demo-Werte (Menü, wird nicht gespeichert): simuliert
--                     Empfänger und Antrieb, damit sich die Anzeige im
--                     Emulator ohne Telemetrie prüfen lässt. Der Reststand
--                     läuft in 60 s von 100 auf 0 %. Solange die Demo läuft,
--                     steht "DEMO" im Titel der Empfangsanlage.
--
-- Version: v-0.4 - Neue Aufteilung des Bildschirms:
--                    oben links   Antrieb (etwas grösser als ein Quadrant)
--                    oben rechts  Stromversorgung der Empfangsanlage
--                    unten        Diverses (Flugzeit, Signal, Senderakku)
--                  Der Antrieb wird als 180-Grad-Instrument gezeichnet, wie
--                  eine Tankanzeige im Auto: links rot (bis Hauptalarm), dann
--                  ein kleiner oranger Bereich (bis Voralarm), rechts grün.
--                  Zeiger für den Stand, Prozentzahl in mittlerer Grösse.
--                  Neue Varianten 3 (calca-Plus) und 4 (calca-Fuel).
--                  Kopfzeile entfällt: die Uhrzeit steht in der Jeti-Leiste.
--                  Die Segment-Grossziffern bleiben nur in Variante 1.
--
-- Version: v-0.3 - 1) DS/DC-24 II: Der Emulator meldet im Vollbild rund 259
--                     Zeilen, sichtbar sind aber nur etwa 236 - der Fussblock
--                     war unten abgeschnitten. Hohe Zeichenflaechen werden
--                     deshalb um TALL_HIDDEN Zeilen gekuerzt.
--                  2) Grossziffern passen sich an Hoehe UND Breite an und
--                     nutzen den Platz der 24 II (bis 96 Zeilen hoch).
--                  3) Variante 2: Ziffern und Balken als Gruppe zentriert.
--
-- Version: v-0.2 - 1) Hauptwert neu mit eigenen Grossziffern (Segmentanzeige
--                     aus Rechtecken). FONT_MAXI ist die groesste Systemschrift
--                     und nutzte im Vollbild nur etwa ein Viertel der Hoehe.
--                  2) Neue Variante 2 "Elektro": zeigt Restkapazitaet, Strom
--                     und Verbrauch aus calca-Elec (_G["calca-Elec_G"]).
--                     calca-Deck rechnet dabei nichts selbst. Die Variante
--                     wird im Menue pro Modell gewaehlt.
--                  3) Kleine Texte heller, Zusatzzeilen in Textfarbe.
--
-- Version: v-0.1 - Erste Version. Vollbild-Telemetriefenster mit der
--                  einfachsten Variante: Modell ohne Telemetriesensoren und
--                  ohne Antrieb (z.B. Segler am Hang). Angezeigt werden
--                  Modellname, Uhrzeit, eine eigene Flugzeit-Stoppuhr,
--                  Empfängerspannung mit Minimalwert, Signalqualität mit
--                  Antennenwerten und der Senderakku. Alle diese Werte
--                  liefert der Sender selbst (system.getTxTelemetry), es
--                  braucht dafür keinen Sensor im Modell.
--
-- Varianten: Der Name nennt den Typ und die beteiligten calca-Programme. Die
-- Werte kommen aus den Export-Tabellen der laufenden calca-Apps, calca-Deck
-- rechnet dabei nichts selbst:
--   Simple  ohne Telemetrie, ohne Antrieb     -> nur Senderdaten
--   Elec    Elektroantrieb                    -> calca-Elec  (_G["calca-Elec_G"])
--   Plus    Elektroantrieb + Spannungssensor  -> calca-Plus  (_G["calca-Plus_G"])
--   Fuel    Turbine (JetCat, Frank) oder
--           Verbrenner (Methanol, Gasoline)   -> calca-Fuel  (_G["calca-Fuel_G"])
--   Box     Stromversorgung Empfangsanlage    -> calca-Box   (_G["calca-Box_G"])
--   Spd     Geschwindigkeit, unten Mitte      -> calca-Spd   (_G["calca-Spd_G"])
--   Peak    Höhe, unten rechts                -> calca-Peak  (_G["calca-Peak_G"])
--   Log     gemessene Temperatur, unten Mitte -> calca-Log   (_G["calca-Log_G"])
--   Engine  Drehzahl und Temperaturen         -> direkt aus der Telemetrie
--   Die gültige Liste der Varianten steht in der Tabelle VARIANTS.
--
-- Aufbau: loop() rechnet und bereitet ALLE Anzeigetexte vor (Tabelle d).
-- Die Zeichenfunktionen lesen nur noch aus d - sie laufen nur, solange das
-- Fenster auf dem Sender sichtbar ist, und dürfen deshalb nichts berechnen.
-- ============================================================================

-- ============================================================================
-- LOKALE VARIABLEN UND SPRACHUNTERSTÜTZUNG
-- ============================================================================

local trans11, lng

-- Read and set translations
local function setLanguage()
    lng = system.getLocale()
    local file = io.readall("Apps/calca-Deck/calca-Deck.jsn")
    local obj = json.decode(file)
    if(obj) then
        trans11 = obj[lng] or obj[obj.default]
    end
    -- Speicher sofort freigeben (wie calca-Elec v-7.8): nach der Zuweisung
    -- wird nur noch die eine Sprache gebraucht, auf die trans11 zeigt.
    file = nil
    obj = nil
    collectgarbage()
end

-- ============================================================================
-- APP-KENNUNG
-- ============================================================================

local APP_NAME    = "calca-Deck"
local APP_VERSION = "v-4.4"
local APP_TITLE   = APP_NAME .. " " .. APP_VERSION

-- ============================================================================
-- KONFIGURIERBARE KONSTANTEN
-- ============================================================================

-- Grösse des Telemetriefensters (Jeti-API, system.registerTelemetry):
--   3 = ganzer Bildschirm, Statuszeile unten links bleibt sichtbar
--   4 = ganzer Bildschirm ohne Statuszeile
local WINDOW_SIZE = 4

-- DS/DC-24 II: Die gemeldete Fensterhöhe ist grösser als der sichtbare
-- Bereich (gemessen im Emulator: gemeldet ca. 259, sichtbar ca. 236 Zeilen).
-- Ist die Fläche höher als TALL_LIMIT, bleiben unten TALL_HIDDEN Zeilen frei.
local TALL_LIMIT  = 200
local TALL_HIDDEN = 24

-- Antriebsarten: bestimmen, was oben links steht und welche calca-App die
-- Werte liefert.
local DRIVE_NONE = 0          -- kein Antrieb: Flugzeit gross
local DRIVE_ELEC = 1          -- Elektroantrieb, Werte von calca-Elec
local DRIVE_PLUS = 2          -- Elektroantrieb + Sensor, Werte von calca-Plus
local DRIVE_TURB = 3          -- Turbine, Werte von calca-Fuel
local DRIVE_GAS  = 4          -- Benzin-/Methanolmotor, Werte von calca-Fuel

-- Name der calca-App, welche die Werte des Antriebs liefert
local SOURCE = {
    [DRIVE_ELEC] = "calca-Elec",
    [DRIVE_PLUS] = "calca-Plus",
    [DRIVE_TURB] = "calca-Fuel",
    [DRIVE_GAS]  = "calca-Fuel"
}

-- Name ihrer Export-Tabelle in _G (fertig zusammengesetzt, damit in loop()
-- keine Zeichenketten entstehen)
local SOURCE_G = {
    [DRIVE_ELEC] = "calca-Elec_G",
    [DRIVE_PLUS] = "calca-Plus_G",
    [DRIVE_TURB] = "calca-Fuel_G",
    [DRIVE_GAS]  = "calca-Fuel_G"
}

-- Antriebe, bei denen die Drosselstellung neben dem Balken mit der Füllung
-- wandert und unten REM und FLOW stehen (Verbrenner vorläufig nicht)
local FOLLOW = {
    [DRIVE_ELEC] = true,
    [DRIVE_PLUS] = true,
    [DRIVE_TURB] = true
}

-- Typ der Variante im Menü (Schlüssel der Sprachdatei), je nach Antriebsart
local TYPE_KEY = {
    [DRIVE_ELEC] = "typeElec",
    [DRIVE_PLUS] = "typeElec",
    [DRIVE_TURB] = "typeTurb",
    [DRIVE_GAS]  = "typeGas"
}

-- Anzeige-Varianten. Im Menü steht der Typ und dahinter die beteiligten
-- calca-Programme (apps) - angezeigt wird genau, was dort steht.
-- Pro Modell wird die Kennung (id) gespeichert, nicht die Nummer: Die Liste
-- darf umgestellt und ergänzt werden, eine einmal vergebene id aber NIE ändern.
--   drive  = Antriebsart: bestimmt den Typ und die App oben links
--   box    = calca-Box: oben rechts die Stromversorgung der Central Box
--   peak   = calca-Peak: unten rechts die Höhe
--   spd    = calca-Spd: unten in der Mitte die Geschwindigkeit
--   log    = calca-Log: unten in der Mitte die gemessene Temperatur und der
--            Zustand der Aufzeichnung (statt der Modellzeit). Belegt dasselbe
--            Feld wie spd und lässt sich deshalb nicht damit kombinieren.
--   glider = Segler (v-4.4): Modell ohne Antrieb, oben links die Flugzeit
--            wie bei Simple. Ohne Box steht die Höhe aus calca-Peak gross
--            oben rechts statt unten rechts.
--   engine = Drehzahl und Temperaturen direkt aus der Telemetrie (kein
--            calca-Programm). Ohne Box oben rechts. Mit Box unten: belegt
--            dort beide Felder rechts vom Signal und lässt sich deshalb
--            nicht mit peak oder spd kombinieren.
local VARIANTS = {
    {id = "simple",            apps = "",                     drive = DRIVE_NONE},
    {id = "glider",            apps = "",                     drive = DRIVE_NONE, glider = true},
    {id = "glider-peak",       apps = "Peak",                 drive = DRIVE_NONE, glider = true, peak = true},
    {id = "glider-box-peak",   apps = "Box, Peak",            drive = DRIVE_NONE, glider = true, box = true, peak = true},
    {id = "glider-box-peak-spd", apps = "Box, Peak, Spd",     drive = DRIVE_NONE, glider = true, box = true, peak = true, spd = true},
    {id = "elec",              apps = "Elec",                 drive = DRIVE_ELEC},
    {id = "plus",              apps = "Plus",                 drive = DRIVE_PLUS},
    {id = "elec-peak",         apps = "Elec, Peak",           drive = DRIVE_ELEC, peak = true},
    {id = "plus-peak",         apps = "Plus, Peak",           drive = DRIVE_PLUS, peak = true},
    {id = "plus-box",          apps = "Plus, Box",            drive = DRIVE_PLUS, box = true},
    {id = "plus-box-peak",     apps = "Plus, Box, Peak",      drive = DRIVE_PLUS, box = true, peak = true},
    {id = "plus-box-peak-spd", apps = "Plus, Box, Peak, Spd", drive = DRIVE_PLUS, box = true, peak = true, spd = true},
    {id = "plus-box-log",      apps = "Plus, Box, Log",       drive = DRIVE_PLUS, box = true, log = true},
    {id = "turb",              apps = "Fuel",                 drive = DRIVE_TURB},
    {id = "turb-box",          apps = "Fuel, Box",            drive = DRIVE_TURB, box = true},
    {id = "turb-box-spd",      apps = "Fuel, Box, Spd",       drive = DRIVE_TURB, box = true, spd = true},
    {id = "gas",               apps = "Fuel",                 drive = DRIVE_GAS},
    {id = "gas-box",           apps = "Fuel, Box",            drive = DRIVE_GAS,  box = true},
    {id = "gas-box-eng",       apps = "Fuel, Box, Engine",    drive = DRIVE_GAS,  box = true, engine = true},
    {id = "gas-eng",           apps = "Fuel, Engine",         drive = DRIVE_GAS,  engine = true}
}

-- v-1.0 bis v-1.8 speicherten die Nummer der Variante. Kennung der damaligen
-- Nummern 1 bis 10; "Elec + Box" (6) gibt es nicht mehr -> "elec".
local OLD_IDS = {"simple", "elec", "plus", "elec-peak", "plus-peak",
    "elec", "plus-box", "turb-box", "gas", "gas-box"}

-- Kennungen aus v-1.9, die es nicht mehr gibt, und ihr Ersatz: Die Varianten
-- 6 bis 8 standen dort mit calca-Elec, gemeint waren sie mit calca-Plus.
local RENAMED_IDS = {
    ["elec-box"]          = "plus-box",
    ["elec-box-peak"]     = "plus-box-peak",
    ["elec-box-peak-spd"] = "plus-box-peak-spd"
}

-- Die gerade gewählte Variante (Eintrag aus VARIANTS)
local cur = VARIANTS[1]

-- Akkutypen von calca-Box (battType 1..4; 5 = kein Akku)
local BOX_TYPES = {"LiPo", "LiIo", "LiFe", "BEC"}

-- Engine: Labels der Temperaturen 1 bis 4
local TEMP_LABELS = {"T1", "T2", "T3", "T4"}
local TEMP_DIGITS = {"1", "2", "3", "4"}      -- Nummer allein, wo es eng ist
local TEMP_TITLES = {"Temp 1", "Temp 2", "Temp 3", "Temp 4"}  -- Titel (unten, 1-2 Werte)

-- Turbine: Zeitkonstante in ms, mit welcher der Balken dem Fuel Flow folgt.
-- Grösser = träger. Nach etwa der dreifachen Zeit steht er auf dem neuen Wert.
local BAR_SMOOTH_MS = 500

-- Statistics: Flugerkennung und Aufzeichnung
local STAT_BUCKETS     = 128    -- Stützstellen pro Kurve
local STAT_BUCKET_MS   = 500    -- Dauer einer Stützstelle zu Beginn
local STAT_START_FRAC  = 0.4    -- Antrieb: Anteil von Vollgas für "in der Luft"
local STAT_START_MS    = 2000   -- ... so lange ohne Unterbruch
local STAT_ANT_LIMIT   = 30     -- Simple: schwächster Antennenwert (Rohwert)
                                -- unter x = in der Luft
local STAT_ANT_AIR_MS  = 1000   -- Start: so lange ohne Unterbruch darunter
local STAT_ANT_GND_MS  = 60000  -- Ende: so lange nie mehr darunter
local STAT_LINK_MS     = 30000  -- Ende: so lange kein Empfänger verbunden (v-3.7)
local STAT_IDLE_THR    = 10     -- Antrieb ohne Sicherheitsschalter: Drossel bis
                                -- x % gilt als Leerlauf (v-3.7)
-- Statistics: Anzeige
local STAT_TEXT_W      = 78     -- Breite der Textspalte links von den Kurven
local STAT_ROWS        = 5      -- so viele Zeilen werden aufgezeichnet und auf
                                -- dem DS/DC-24 II höchstens gezeigt (v-3.9)
local STAT_ROWS_24     = 4      -- ... und so viele auf dem DS/DC-24 (v-3.8)
local STAT_TICK_MS     = 60000  -- Abstand der Zeitmarken auf der Grundlinie
local STAT_CHUNK       = 40     -- Renderer: Punkte pro Linienzug
local STAT_ANT_SCALE   = 40     -- Signal: kleinster Endwert der Skala

-- Antennenwerte: Der Sender liefert Rohwerte (system.getTxTelemetry().RSSI),
-- die mehrmals pro Sekunde um einige Punkte schwanken. Für die Anzeige werden
-- sie geglättet; die Statistics rechnen mit den Rohwerten.
local ANT_TAU_MS = 3000       -- Zeitkonstante der Glättung. Grösser = träger.
local ANT_HYST   = 1.5        -- die angezeigte Zahl wechselt erst, wenn der
                              -- geglättete Wert so weit von ihr abweicht

-- Langsame Werte (Empfänger, Senderakku, Antrieb) nur alle x ms auffrischen
local SLOW_INTERVAL_MS = 250

-- v-3.7: Eine Quelle (calca-App mit metadata.heartbeat) gilt als
-- stehengeblieben, wenn sich ihr metadata.lastUpdate so viele langsame
-- Durchläufe lang nicht ändert (12 x 250 ms = 3 s)
local EXPORT_STALE = 12

-- Farbschwellen in Prozent: darunter Orange bzw. Rot
local LIMITS = {
    qWarn  = 60,    -- Signalqualität Q
    qAlarm = 30,
    txWarn  = 30,   -- Senderakku
    txAlarm = 15
}

-- Farben für schwarzen (0) und weissen (1) Hintergrund.
-- Einmal angelegt, damit beim Zeichnen keine Tabellen entstehen.
local PALETTE = {
    [0] = {
        bg    = {0, 0, 0},
        text  = {255, 255, 255},
        dim   = {200, 200, 200},
        line  = {90, 90, 90},
        bar    = {40, 140, 255},    -- Lastbalken: es fliesst
        barOff = {120, 120, 120},   -- Lastbalken: Antrieb aus
        peak   = {22, 60, 112},     -- Statistics: Band bis zum Höchstwert
        fade   = {62, 62, 62},      -- Statistics: Band bis zum tiefsten Wert
        ant2   = {255, 200, 0},     -- Statistics: Antenne 2
        multi  = {255, 255, 0},     -- Markierung M (Mehrere Flüge)
        {0, 255, 0},        -- 1 = gut
        {255, 165, 0},      -- 2 = Warnung
        {255, 0, 0}         -- 3 = Alarm
    },
    [1] = {
        bg    = {255, 255, 255},
        text  = {0, 0, 0},
        dim   = {70, 70, 70},
        line  = {170, 170, 170},
        bar    = {0, 90, 220},
        barOff = {160, 160, 160},
        peak   = {175, 205, 245},
        fade   = {215, 215, 215},
        ant2   = {200, 120, 0},
        multi  = {180, 120, 0},
        {0, 140, 0},
        {200, 120, 0},
        {200, 0, 0}
    }
}

-- Lastbalken rechts vom Instrument: Breite der Spalte und des Balkens
local BAR_COL = 40
local BAR_W   = 14
local VBAR_W  = 7             -- Breite des Spannungsbalkens (Plus)
local VBAR_MIN = 3.50         -- Skala des Spannungsbalkens in V pro Zelle
local VBAR_MAX = 4.20
local PEAK_FLAG_W = 22        -- Breite der Markierungen Alt/Var/DR im Feld Höhe

-- Flugzeit (Variante Simple): Höhe der Ziffern in Zeilen. Reicht der Platz
-- nicht (z.B. ab einer Stunde), werden sie kleiner.
local TIME_H = 44

-- Kreisbogen des Instruments: Stützpunkte alle 2.5 % (4.5 Grad).
-- Index 0 = 0 % (ganz links, 180 Grad), Index 40 = 100 % (ganz rechts, 0 Grad).
-- Einmal beim Laden berechnet, beim Zeichnen wird nur noch skaliert.
local ARC_STEPS = 40
local ARC_COS, ARC_SIN = {}, {}
for i = 0, ARC_STEPS do
    local a = math.pi * (1 - i / ARC_STEPS)
    ARC_COS[i] = math.cos(a)
    ARC_SIN[i] = math.sin(a)
end

-- ============================================================================
-- PROGRAMM-VARIABLEN
-- ============================================================================

-- Einstellungen (werden pro Modell gespeichert)
local cfg = {
    variant     = 1,        -- Nummer in VARIANTS (gespeichert wird die id)
    bgWhite     = 0,        -- Hintergrund: 0 = Schwarz (Default), 1 = Weiss
    -- Engine: Sensor-ID und Parameter für die Drehzahl (Plätze 1, 2) und die
    -- Temperaturen 1 bis 4 (Plätze 3, 4 bis 9, 10). 0 = nicht zugewiesen.
    -- Plätze 11, 12: Quelle der Beschleunigung; 13, 14: Geschwindigkeit und
    -- 15, 16: Höhe für die Statistics (v-3.8), siehe accelScan und statScan.
    eng         = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0}
}

-- Interner Zustand von loop()
local st = {
    shownThr  = -1,         -- Drosselstellung, für die d.gThr gilt
    shownAt   = -1,         -- Strom (in 0.01 A), für den d.gBarMax gilt
    aMax      = nil,        -- höchste Beschleunigung des Fluges (nil = noch keine)
    aMin      = nil,        -- tiefste Beschleunigung des Fluges
    sMax      = nil,        -- v-3.9: höchste Geschwindigkeit des Fluges (calca-Spd)
    sRef      = nil,        -- ... und das Maximum von calca-Spd beim letzten Blick
    pMax      = nil,        -- v-4.4 calca-Peak: grösste Höhe des Fluges
    eRpmMax   = nil,        -- v-4.0 Engine: höchste Drehzahl des Fluges
    eTMax     = {false, false, false, false},   -- ... höchste Temperatur 1 bis 4
    eHold     = false,      -- ... true = Flug zu Ende, Höchstwerte bleiben stehen
    acc       = {0, 0, true, 0, 0, true},   -- Quellen der Beschleunigung: zweimal
                            -- ID, Parameter, Z-Achse (true) oder Gesamtwert
    accName   = "",         -- Name der gefundenen Quelle(n) fürs Menü
    barTarget = 0,          -- Turbine: Zielhöhe des Balkens in Promille
    barPos    = 0,          -- Turbine: aktuelle (geglättete) Höhe in Promille
    lastBar   = 0,          -- Zeitstempel der letzten Glättung
    lastSlow  = -100000,    -- Zeitstempel der letzten langsamen Auffrischung
    rxVoltMin = nil,        -- tiefste Empfängerspannung seit dem Einschalten
    demo      = false,      -- Demo-Werte aktiv (wird nicht gespeichert)
    demoTemps = 2           -- Demo: Anzahl simulierter Temperaturen (2 oder 4)
}

-- Demo-Werte für den Antrieb, gleich aufgebaut wie die Export-Tabellen der
-- calca-Apps. Wird in updateDemo() laufend überschrieben.
local DEMO_G = {
    remainingPercent = 100,
    mainAlarmPercent = 25,
    preAlarmPercent  = 30,
    actualCurrent    = 0,
    consumedCapacity = 0,
    batteryCapacity  = 5000,
    currentBattery   = 1,
    batteryCRate1    = 30,
    batteryCRate2    = 30,
    cMaxEff          = 27,
    uSmooth          = 4.2,
    voltageAlarm     = 3.75,
    voltagePreAlarm  = 3.78,
    batteryTempCore  = 25,
    tankCapacity     = 2500,
    currentTank      = 1,
    fuelUsed         = 0,
    fuelFlow         = 0,
    loadAtThrottle   = 0,
    loadAtFull       = 50,
    loadAtIdle       = 60,
    driveOff         = false,
    inputs           = {motorSwitchInput = true},   -- nur: "Schalter zugewiesen"
    engineType       = 3,
    engineName       = "JetCat",
    countdown        = 0,
    throttlePercent  = 0,
    switchSafe       = false,
    operationMode    = 3,
    multipleFlights  = true,
    silent           = true
}

-- Demo-Werte für die Box, gleich aufgebaut wie _G["calca-Box_G"]
local DEMO_B = {
    battTypeA = 1, battCellsA = 2,
    voltA = 8.2, voltPerCellA = 4.1, percentA = 90, currentA = 1,
    isEmptyA = false, isBECA = false,
    battTypeB = 3, battCellsB = 2,
    voltB = 6.6, voltPerCellB = 3.3, percentB = 90, currentB = 1,
    isEmptyB = false, isBECB = false,
    totalCurrent = 2, maxCurrent = 0, currentScale = 10, currentLevel = 0,
    alarmFlag = "", voltAlarmPercent = 25
}

-- Fertig vorbereitete Anzeigewerte. Wird NUR in loop() beschrieben und
-- NUR in den Zeichenfunktionen gelesen.
local d = {
    model    = "",
    mtVal    = "---",       -- Modellzeit des Senders, Stand beim Start
    -- v-4.1 Variante Simple: Dauer des Fluges aus der Flugerkennung
    fTime    = "00:00",
    fRun     = false,       -- true = im Flug
    demo     = false,       -- Demo-Werte aktiv: Titel in Warnfarbe
    rxTitle  = "",          -- Titel der Empfangsanlage (mit DEMO-Hinweis)
    rxVolt   = "---",
    rxMin    = "",
    rxMinV   = "",          -- tiefste Spannung ohne "min" davor
    rxAnt    = "---",       -- Antennenwerte von Empfänger 1 (Simple, gross)
    rxAntAll = "---",       -- alle Antennenwerte in einer Zeile (2 oder 4)
    rxQAll   = "",          -- Q-Werte klein darunter (einer oder zwei)
    qLevel   = 0,           -- Farbe der Q-Zeile: 0 = neutral, 1 = gut,
                            -- 2 = Warnung, 3 = Alarm (der schwächere Q-Wert)
    txPct    = "---",
    txVolt   = "",
    txLevel  = 0,
    -- Antrieb (Varianten 2 bis 4)
    gOk      = false,       -- die calca-App läuft und liefert Daten
    gName    = "",          -- Name der calca-App
    gPct     = "0%",        -- Reststand in Prozent
    gLevel   = 0,           -- 1 = gut, 2 = Voralarm, 3 = Hauptalarm
    gCos     = -1,          -- Richtung des Zeigers
    gSin     = 0,
    gI1      = 10,          -- Stützpunkt Ende roter Bereich (Hauptalarm)
    gI2      = 12,          -- Stützpunkt Ende oranger Bereich (Voralarm)
    gTL      = "",          -- kleine Texte in den oberen Ecken
    gTR      = "",
    gBL      = "",          -- unten links: Verbrauch
    gBR      = "",          -- unten rechts, unter dem Balken: Strom / Fuel Flow
    gL2      = "",          -- zweite kleine Zeile links (Triebwerkstyp)
    gMid     = "",          -- zweite kleine Zeile Mitte (Plus: C-Wert des Akkus)
    gL3      = "",          -- dritte kleine Zeile links (Countdown Turbinenstart)
    gCount   = false,       -- Countdown läuft noch: Zeile in Warnfarbe
    gThr     = "",          -- Drosselstellung in %, klein neben dem Balken
    gFlow    = "",          -- Turbine: Fuel Flow als Zahl, wandert mit dem Balken
    gFollow  = false,       -- Drossel folgt der Füllung, unten REM und FLOW
    gValL    = "",          -- Rest als Zahl (Label REM)
    gUnitL   = "",          -- ... Einheit dazu, klein: mL, mAh oder Ah
    gValR    = "",          -- Fuel Flow bzw. Strom als Zahl (Label FLOW)
    gUnitR   = "",          -- ... Einheit dazu, klein: mL/min oder A
    gSafe    = 0,           -- Markierung S/R: 0 = keine, 1 = S (gesichert), 2 = R (bereit)
    gMulti   = false,       -- Markierung M (Mehrere Flüge)
    gSilent  = false,       -- Stumm-Symbol
    gBar     = 0,           -- Füllung des Lastbalkens in Promille (0..1000)
    gBarMax  = "",          -- Beschriftung oben am Balken (Fuel: Wert bei
                            -- Vollgas; Elec/Plus: Strom der Drosselstellung)
    gVShow   = false,       -- Spannungsbalken zeigen (Plus)
    gVFill   = 0,           -- Füllung des Spannungsbalkens 0..1000
    gVLvl    = 0,           -- 1 = gut, 2 = Voralarm, 3 = Alarm, 0 = unbekannt
    gVMark   = -1,          -- Lage der Alarmschwelle 0..1000, -1 = keine
    gOff     = false,       -- Antrieb gesichert/abgestellt: Balken grau
    -- Box (Varianten mit Central Box): A = linker, B = rechter Akku
    bOk      = false,       -- calca-Box läuft und liefert Daten
    bTypeA   = "", bTypeB   = "",       -- "LiPo-2S", "BEC" oder ""
    bVoltA   = "", bVoltB   = "",       -- Gesamtspannung
    bCellA   = "", bCellB   = "",       -- Spannung pro Zelle
    bPctA    = "", bPctB    = "",       -- Prozent bzw. "NO" (kein Akku)
    bFillA   = 0,  bFillB   = 0,        -- Füllung des Akkusymbols in Promille
    bLvlA    = 0,  bLvlB    = 0,        -- 1 = gut, 2 = Vorwarnung, 3 = Hauptwarnung
    bCurA    = "", bCurB    = "",       -- Strom je Eingang, bei B mit Skala
    bTotal   = "",          -- Gesamtstrom
    bMax     = "",          -- grösster Gesamtstrom
    bBar     = 0,           -- Füllung des Strombalkens in Promille
    bBarLvl  = 0,           -- 0 = normal, 1 = Nachleuchten (orange), 2 = über Limite (rot)
    bFlag    = "",          -- Alarm-Flag von calca-Box
    -- Geschwindigkeit (calca-Spd) und Höhe (calca-Peak), unten Mitte / rechts.
    -- Läuft die App nicht: Titel = Name der App, Zusatzzeile = Hinweis.
    sTitle   = "Speed",
    sShort   = "Speed",     -- kurzer Titel, wenn neben dem Maximum wenig Platz ist
    sMax     = "",          -- v-3.9: höchste Geschwindigkeit des Fluges "(max 240)"
    sMaxS    = "",          -- ... ohne Klammern, wenn es eng ist
    sVal     = "---",       -- Geschwindigkeit mit Einheit
    sSub     = "",          -- Minimalgeschwindigkeit und Klappenstellung
    sLvl     = 0,           -- 3 = im Flug unter der Minimalgeschwindigkeit
    aCell    = 0,           -- Beschleunigung Z: 0 = nicht gezeigt, 2 = Mitte, 3 = rechts
    aVal     = "---",
    aTitle   = "",          -- "Beschleunigung Z" bzw. "Beschleunigung" (Gesamtwert)
    aSub     = "",          -- dritte Zeile: tiefster / höchster Wert des Fluges
    pTitle   = "",
    pSubS    = "",          -- untere Zeile kurz (nur Vario)
    pMode    = "",          -- Flugmodus allein (v-4.4, Höhe oben rechts)
    pMax     = "",          -- grösste Höhe des Fluges: "max 312 m", "" = keine
    pFlags   = false,       -- Markierungen Alt/Var/DR zeigen
    pAlt     = false,       -- Höhensensor gültig
    pVar     = false,       -- Vario gültig
    pDr      = 0,           -- Dead Reckoning 0..3
    pVal     = "---",       -- Höhe
    pSub     = "",          -- Vario und Flugmodus
    pLvl     = 0,           -- 3 = Dead Reckoning (Höhe unsicher)
    -- Logger (calca-Log), unten Mitte: gemessene Temperatur und darunter der
    -- Zustand der Aufzeichnung. Läuft die App nicht: Titel = Name der App,
    -- Zusatzzeile = Hinweis.
    lTitle   = "",
    lVal     = "---",       -- gemessene Temperatur mit Einheit
    lLvl     = 0,           -- 2 = calca-Log läuft nicht
    lSub     = "",          -- Zustand der Aufzeichnung
    lSubLvl  = 0,           -- Farbe dazu: 1 = REC, 2 = nicht armiert, 3 = Fehler
    -- Engine (Telemetrie): Drehzahl und die zugewiesenen Temperaturen der
    -- Reihe nach (eN Stück, 1 bis 4), je mit Label (T1 bis T4)
    eRpm     = "---",
    eN       = 1,
    eT       = {"---", "", "", ""},
    eS       = {"1", "2", "3", "4"},    -- Nummer allein (bei 3-4 Temperaturen unten rechts)
    eTs      = {"---", "", "", ""},     -- Temperaturen ohne Einheit (wenn es eng ist)
    eL       = {"T1", "", "", ""},
    eH       = {"Temp 1", "", "", ""},  -- Titel (unten bei einer oder zwei Temperaturen)
    -- v-4.0: Höchstwerte des Fluges, "" = noch keiner
    eRpmMax  = "",                      -- "max 5240"
    eRpmMaxS = "",                      -- ... nur die Zahl, wenn es eng ist
    eTM      = {"", "", "", ""}         -- "max 135", in der Reihenfolge von eT
}

-- Demo-Werte für Geschwindigkeit und Höhe, gleich aufgebaut wie
-- _G["calca-Spd_G"] und _G["calca-Peak_G"]
local DEMO_S = {
    speed = 0, minSpeed = 45, unit = "kmh", flapState = 0, flightState = 2
}
local DEMO_P = {
    altitude = 0, vario = 0, flightMode = "Climb", altitudeSource = "Var+Alt",
    sensorAssigned = true, altValid = true, varValid = true, drLevel = 0
}
-- Demo-Werte für Engine: Drehzahl und vier Temperaturen
local DEMO_E = {rpm = 0, t = {0, 0, 0, 0}, g = 1}
-- Demo-Werte für den Logger, gleich aufgebaut wie _G["calca-Log_G"]
local DEMO_L = {
    tempAssigned = true, tempMeasured = 22, recState = 1, armed = true,
    recStart = 0, samples = 0, fileNo = 12, batteryNo = "01"
}

-- Statistics: Zustand und Aufzeichnung des letzten Fluges.
-- state: 0 = noch kein Flug, 1 = Startbedingung erfüllt (wartet auf
-- Bestätigung), 2 = Flug läuft, 3 = Flug beendet (Auswertung steht).
-- Wird NUR in loop() beschrieben; printStats() liest nur.
local stat = {
    state    = 0,
    since    = 0,           -- Beginn der laufenden Start-/Endbedingung
    t0       = 0,           -- Flugbeginn
    n        = 0,           -- Anzahl gefüllter Stützstellen
    bucketMs = STAT_BUCKET_MS,
    bucketT0 = 0,           -- Beginn der laufenden Stützstelle
    shownSec = -1,
    head     = "",          -- Text rechts in der Kopfzeile
    series   = {},          -- Zeilen, siehe statRows()
    spanMs   = 0,           -- Dauer, welche die Kurven darstellen
    rx2on    = false,       -- der zweite Empfänger meldet sich gerade
    -- v-3.8: Zeilen nach Priorität; Quellen für Geschwindigkeit und Höhe
    mask     = 0,           -- Kennzahl der angelegten Zeilen, siehe statMask()
    vRx      = 0, rxOk = false, -- Empfängerspannung (tiefere von zwei)
    spd      = {0, 0, false, 0, 0}, -- Telemetrie: ID, Parameter, GPS (true);
                            -- dahinter die GPS-Geschwindigkeit als Ersatz
    spdUse2  = false,       -- der Ersatz gilt (erster Wert wird nicht geliefert)
    alt      = {0, 0},          -- Telemetrie: ID, Parameter
    spdMode  = 0, altMode = 0,  -- 0 = automatisch, 1 = aus, 2 = fest gewählt
    spdName  = "", altName = "",    -- gefundene Quelle fürs Menü
    spdSrc   = 0,           -- 0 = keine, 1 = calca-Spd, 2 = Telemetrie, 3 = GPS
    altSrc   = 0,           -- 0 = keine, 1 = calca-Peak, 2 = Telemetrie
    vSpd     = 0, spdOk = false, spdUnit = "",
    vAlt     = 0, altOk = false, altUnit = "m",
    alt0     = nil,         -- Höhe aus der Telemetrie beim Start des Fluges
    vAcc     = 0, accOk = false,
    accSrc   = false,       -- es gibt eine Quelle der Beschleunigung
    accRow   = false,       -- die Zeilen enthalten die Beschleunigung
    accHi    = nil, accLo = nil,    -- Extremwerte seit dem letzten Messwert
    -- aktuelle Messwerte, von updateSlow/updateDrive/updateBox geliefert
    vDrive   = 0, vFull = 0, driveOk = false, driveOff = false,
    vQ       = 0, vAnt = 0, -- nur für die Flugerkennung der Variante Simple
    vBox     = 0, vBoxScale = 10, boxOk = false,
    -- v-3.7: Flugende
    hasSwitch = false,      -- die Antriebs-App hat einen Sicherheitsschalter
    idle      = false,      -- Drossel im Leerlauf (höchstens STAT_IDLE_THR)
    rx1on     = false,      -- Empfänger 1 ist verbunden (Q > 0)
    link      = false,      -- mindestens ein Empfänger ist verbunden
    hadLink   = false,      -- in diesem Flug war schon ein Empfänger verbunden
    lostSince = 0,          -- seit wann kein Empfänger mehr verbunden ist
    markT     = 0,          -- Beginn der Wartezeit vor dem Flugende, siehe
    markN     = 0           -- statMark(): Zeit und Stützstellen
}

-- v-3.7: Lebenszeichen der anderen calca-Apps, je Name der Export-Tabelle:
-- last = zuletzt gesehenes metadata.lastUpdate, n = langsame Durchläufe
-- seither, dead = die App ist stehengeblieben. Wird NUR in loop() beschrieben.
local src = {}

-- Antennenwerte: Rohwerte des Senders, geglättete Werte und die angezeigten
-- ganzen Zahlen. Plätze 1 und 2 = Antennen von Empfänger 1, 3 und 4 =
-- Empfänger 2. Wird NUR in loop() beschrieben.
local sig = {
    raw  = {0, 0, 0, 0},
    f    = {0, 0, 0, 0},
    n    = {0, 0, 0, 0},
    on1  = false,           -- Empfänger war beim letzten Durchgang verbunden
    on2  = false,
    last = 0                -- Zeitstempel der letzten Glättung
}

-- Renderer für Kreisbogen und Zeiger (wird in init angelegt)
local ren = nil

-- ============================================================================
-- EINSTELLUNGEN SPEICHERN UND LADEN
-- ============================================================================

local function saveSettings()
    system.pSave("variantId", cur.id)
    system.pSave("displayBgWhite", cfg.bgWhite)
    system.pSave("engine", cfg.eng)
end

-- Nummer der Variante mit dieser Kennung, nil = unbekannt
local function findVariant(id)
    for i = 1, #VARIANTS do
        if VARIANTS[i].id == id then return i end
    end
    return nil
end

local function loadSettings()
    cfg.bgWhite     = system.pLoad("displayBgWhite", 0)
    if cfg.bgWhite ~= 1 then cfg.bgWhite = 0 end

    -- Variante: gespeichert ist die Kennung. Fehlt sie, stammt die Einstellung
    -- aus v-1.0 bis v-1.8 (Nummer) und wird über OLD_IDS umgerechnet.
    -- Unbekanntes ergibt die Variante Simple.
    local id = system.pLoad("variantId", "")
    if type(id) ~= "string" or id == "" then
        id = OLD_IDS[system.pLoad("variant", 1)]
    end
    id = RENAMED_IDS[id] or id
    cfg.variant = findVariant(id) or 1
    cur = VARIANTS[cfg.variant]

    -- Engine: Sensor-IDs unverändert übernehmen (nie damit rechnen)
    local e = system.pLoad("engine", 0)
    if type(e) == "table" then
        for i = 1, #cfg.eng do
            local v = e[i]
            if type(v) ~= "number" then v = 0 end
            cfg.eng[i] = v
        end
    end
end

-- ============================================================================
-- BERECHNUNG (läuft in loop, unabhängig davon ob das Fenster sichtbar ist)
-- ============================================================================

-- Engine: Höchstwerte des Fluges löschen (Start des Fluges, Demo ein/aus).
-- Danach wird wieder gezählt.
local function engineMaxReset()
    st.eRpmMax = nil
    for i = 1, 4 do st.eTMax[i] = false end
    st.eHold = false
end

-- Demo-Werte für den Antrieb: Reststand läuft in 60 s von 100 auf 0 %
local function updateDemo(now)
    local s = now / 1000
    local pct = 100 - ((now // 100) % 600) / 6
    local used = 1 - pct / 100
    -- Alle 20 s ist der Antrieb 6 s lang "gesichert": Balken grau, Istwert 0
    local off = ((now // 1000) % 20) < 6
    local load = 0.5 + 0.4 * math.sin(s / 3)        -- Anteil von Vollgas
    DEMO_G.driveOff         = off
    DEMO_G.remainingPercent = pct
    DEMO_G.consumedCapacity = 5000 * used
    DEMO_G.uSmooth          = 3.3 + 0.9 * pct / 100
    DEMO_G.batteryTempCore  = 25 + 30 * used
    DEMO_G.fuelUsed         = 2500 * used
    DEMO_G.switchSafe       = off
    DEMO_G.throttlePercent  = math.floor(load * 100 + 0.5)
    if cur.drive == DRIVE_TURB or cur.drive == DRIVE_GAS then
        DEMO_G.loadAtFull     = 300
        DEMO_G.loadAtThrottle = 300 * load
        DEMO_G.fuelFlow       = 300 * load
        DEMO_G.countdown      = 0
        if off then DEMO_G.fuelFlow = 0 end
        if cur.drive == DRIVE_TURB then
            DEMO_G.engineType = 3
            DEMO_G.engineName = "JetCat"
            if off then
                DEMO_G.countdown = 4 - ((now // 1000) % 20) * 4 // 6
            end
        else
            DEMO_G.engineType = 2
            DEMO_G.engineName = "Gasoline"
        end
    else
        DEMO_G.loadAtFull     = 50
        DEMO_G.loadAtThrottle = 50 * load
        DEMO_G.actualCurrent  = 50 * load
        if off then DEMO_G.actualCurrent = 0.3 end
    end

    -- Box: Akku A (LiPo) entlädt sich mit dem 60-s-Durchlauf bis in die
    -- Warnung, Akku B (LiFe) bleibt voll. Alle 20 s eine Stromspitze mit Flag.
    DEMO_B.percentA     = pct
    DEMO_B.voltPerCellA = 3.5 + 0.7 * pct / 100
    DEMO_B.voltA        = 2 * DEMO_B.voltPerCellA
    DEMO_B.currentA     = 1.2 + 0.8 * math.sin(s / 2)
    DEMO_B.currentB     = 1.0 + 0.6 * math.cos(s / 2)
    DEMO_B.currentLevel = 0
    DEMO_B.alarmFlag    = ""
    if off then
        DEMO_B.currentA     = 4.5
        DEMO_B.currentB     = 3.9
        DEMO_B.currentLevel = 2
        DEMO_B.alarmFlag    = "PK"
    end
    DEMO_B.totalCurrent = DEMO_B.currentA + DEMO_B.currentB
    if DEMO_B.totalCurrent > DEMO_B.maxCurrent then
        DEMO_B.maxCurrent = DEMO_B.totalCurrent
    end

    -- Geschwindigkeit pendelt zwischen 30 und 130 km/h und unterschreitet
    -- dabei die Minimalgeschwindigkeit; Klappen wechseln alle 7 s.
    DEMO_S.speed     = 80 + 50 * math.sin(s / 4)
    DEMO_S.flapState = (now // 7000) % 3
    DEMO_S.minSpeed  = 55 - 8 * DEMO_S.flapState
    -- Höhe pendelt zwischen 0 und 200 m, Vario passend dazu
    DEMO_P.altitude   = 100 - 100 * math.cos(s / 8)
    DEMO_P.vario      = 12.5 * math.sin(s / 8)
    DEMO_P.flightMode = "Flight"
    if DEMO_P.vario > 0 then DEMO_P.flightMode = "Climb" end

    -- Engine: Drehzahl und Temperaturen folgen der Last; gesichert steht
    -- der Motor
    DEMO_E.rpm  = 1800 + 5400 * load
    DEMO_E.t[1] = 95 + 60 * load
    DEMO_E.t[2] = 90 + 55 * load
    DEMO_E.t[3] = 99 + 62 * load
    DEMO_E.t[4] = 93 + 50 * load
    if off then DEMO_E.rpm = 0 end
    DEMO_E.g = 1 + 3.5 * load

    -- Logger: die gemessene Temperatur steigt mit dem Verbrauch (etwas
    -- weniger als die berechnete), die Aufzeichnung läuft seit Beginn des
    -- 60-s-Durchlaufs
    DEMO_L.tempMeasured = 22 + 26 * used
    DEMO_L.recStart     = now - ((now // 100) % 600) * 100
end

-- Antennenwerte für die Anzeige glätten: Tiefpass erster Ordnung. Die
-- angezeigte Zahl folgt dem geglätteten Wert erst, wenn er um ANT_HYST von ihr
-- abweicht; so springt sie nicht zwischen zwei Nachbarwerten hin und her.
-- Nach dem Verbinden eines Empfängers gilt sofort der erste Wert.
local function smoothAntennas(now, on1, on2)
    local k = (now - sig.last) / ANT_TAU_MS
    sig.last = now
    if k > 1 or k < 0 then k = 1 end
    for i = 1, 4 do
        local on, was = on1, sig.on1
        if i > 2 then on, was = on2, sig.on2 end
        local r = sig.raw[i]
        if not on then
            sig.f[i] = 0
            sig.n[i] = 0
        elseif not was then
            sig.f[i] = r
            sig.n[i] = math.floor(r + 0.5)
        else
            local f = sig.f[i] + k * (r - sig.f[i])
            sig.f[i] = f
            if f - sig.n[i] >= ANT_HYST or sig.n[i] - f >= ANT_HYST then
                sig.n[i] = math.floor(f + 0.5)
            end
        end
    end
    sig.on1, sig.on2 = on1, on2
end

-- Empfänger und Senderakku
local function updateSlow(now)
    local t = system.getTxTelemetry()
    if not t then return end

    -- Empfänger 1. Q = 0 bedeutet: keine Verbindung zum Empfänger.
    local q = math.floor(t.rx1Percent or 0)
    local u = t.rx1Voltage or 0
    -- Empfänger 2 (z.B. an der Central Box): nur wenn er sich meldet
    local q2 = math.floor(t.rx2Percent or 0)
    local u2 = t.rx2Voltage or 0
    -- Antennenwerte: Rohwerte des Senders
    local raw = sig.raw
    local rs = t.RSSI
    for i = 1, 4 do
        raw[i] = (rs and rs[i]) or 0
    end
    if st.demo then
        -- Demo: Spannung pendelt um 5 V, Q läuft zwischen 20 und 100 %, die
        -- Antennenwerte folgen Q und schwanken wie die Rohwerte des Senders
        local s = now / 1000
        u = 5.0 + 0.35 * math.sin(s / 5)
        q = math.floor(60 + 40 * math.cos(s / 9) + 0.5)
        raw[1] = math.floor(10 + 0.5 * q + 6 * math.sin(s * 2.3))
        raw[2] = math.floor(14 + 0.5 * q + 6 * math.cos(s * 1.7))
        -- Varianten mit Box: zweiter Empfänger, etwas anders als der erste
        q2 = 0
        if cur.box then
            q2 = math.floor(60 + 40 * math.sin(s / 7) + 0.5)
            raw[3] = math.floor(12 + 0.5 * q2 + 6 * math.sin(s * 1.9))
            raw[4] = math.floor(8 + 0.5 * q2 + 6 * math.cos(s * 2.9))
        end
    end
    if q <= 0 then raw[1], raw[2] = 0, 0 end
    if q2 <= 0 then raw[3], raw[4] = 0, 0 end
    smoothAntennas(now, q > 0, q2 > 0)

    -- Feld Signal: Antennenwerte gross, Q klein darunter. Die Q-Zeile trägt
    -- die Farbe des schwächeren Q-Werts.
    local n = sig.n
    local level = 0
    if q > 0 then
        level = 1
        if q < LIMITS.qAlarm then
            level = 3
        elseif q < LIMITS.qWarn then
            level = 2
        end
    end
    if q2 > 0 then
        local l2 = 1
        if q2 < LIMITS.qAlarm then
            l2 = 3
        elseif q2 < LIMITS.qWarn then
            l2 = 2
        end
        if l2 > level then level = l2 end
    end
    d.qLevel = level
    if q > 0 and q2 > 0 then
        d.rxAntAll = string.format("%d %d | %d %d", n[1], n[2], n[3], n[4])
        d.rxQAll   = string.format("Q %d%%  %d%%", q, q2)
    elseif q > 0 then
        d.rxAntAll = string.format("%d  %d", n[1], n[2])
        d.rxQAll   = string.format("Q %d%%", q)
    elseif q2 > 0 then
        d.rxAntAll = string.format("- - | %d %d", n[3], n[4])
        d.rxQAll   = string.format("Q ---  %d%%", q2)
    else
        d.rxAntAll = "---"
        d.rxQAll   = ""
    end
    if q > 0 then
        if u > 0.5 and (st.rxVoltMin == nil or u < st.rxVoltMin) then
            st.rxVoltMin = u
        end
        d.rxVolt = string.format("%.1f V", u)
        d.rxAnt  = string.format("%d  %d", n[1], n[2])
    else
        d.rxVolt = "---"
        d.rxAnt  = "---"
    end
    -- Statistics rechnen mit den Rohwerten (sig.raw). Für die Flugerkennung
    -- der Variante Simple: Q und der schwächste Antennenwert.
    stat.rx2on = (q2 > 0)
    stat.rx1on = (q > 0)                -- v-3.7
    -- v-3.8: Empfängerspannung für die Statistics, bei zwei Empfängern die
    -- tiefere (ein Wert bis 0.5 V gilt als nicht gemessen)
    local uv = 0
    if q > 0 and u > 0.5 then uv = u end
    if q2 > 0 and u2 > 0.5 and (uv == 0 or u2 < uv) then uv = u2 end
    stat.vRx, stat.rxOk = uv, (uv > 0)
    stat.link  = (q > 0 or q2 > 0)      -- v-3.7: mindestens ein Empfänger
    stat.vQ, stat.vAnt = q, raw[1]
    if raw[2] < stat.vAnt then stat.vAnt = raw[2] end
    if q2 > 0 then
        if q2 < stat.vQ then stat.vQ = q2 end
        if raw[3] < stat.vAnt then stat.vAnt = raw[3] end
        if raw[4] < stat.vAnt then stat.vAnt = raw[4] end
    end
    if q <= 0 then stat.vAnt = 0 end

    if st.rxVoltMin then
        d.rxMin  = string.format("min %.1f V", st.rxVoltMin)
        d.rxMinV = string.format("%.1f V", st.rxVoltMin)
    else
        d.rxMin  = ""
        d.rxMinV = ""
    end

    -- Senderakku
    local pct = math.floor(t.txBattPercent or 0)
    d.txPct  = string.format("%d%%", pct)
    d.txVolt = string.format("%.2f V", t.txVoltage or 0)
    if pct < LIMITS.txAlarm then
        d.txLevel = 3
    elseif pct < LIMITS.txWarn then
        d.txLevel = 2
    else
        d.txLevel = 1
    end
end

-- Prozentwert auf einen Stützpunkt des Kreisbogens runden (0 .. ARC_STEPS)
local function arcIndex(pct)
    local i = math.floor(pct * ARC_STEPS / 100 + 0.5)
    if i < 0 then i = 0 end
    if i > ARC_STEPS then i = ARC_STEPS end
    return i
end

-- Strom in A mit höchstens drei Ziffern: 0.01 bis 9.99, 10.0 bis 99.9,
-- ab 100 ganze Ampere
local function fmtAmps(a)
    if a < 9.995 then
        return string.format("%.2f", a)
    elseif a < 99.95 then
        return string.format("%.1f", a)
    end
    return string.format("%d", math.floor(a + 0.5))
end

-- v-3.7: Lebenszeichen einer Quelle prüfen. Einmal pro langsamem Durchlauf
-- und benutzter Quelle aufrufen (zählt die Durchläufe). Geprüft werden nur
-- Apps, die metadata.heartbeat = true melden; always = true verlangt das
-- Lebenszeichen auch ohne dieses Feld (calca-Log).
local function checkSource(name, always)
    local s = src[name]
    if s == nil then
        s = {last = nil, n = 0, dead = false}
        src[name] = s
    end
    local g = _G[name]
    local m = nil
    if type(g) == "table" then m = g.metadata end
    if type(m) ~= "table" or (m.heartbeat ~= true and not always) then
        s.last, s.n, s.dead = nil, 0, false
        return
    end
    local lu = m.lastUpdate or 0
    if s.last == nil then
        -- erster Blick auf diese Quelle: nach dem Alter entscheiden
        -- (0 = die App hat noch keinen Loop durchlaufen)
        s.last, s.n = lu, 0
        s.dead = (lu ~= 0
            and system.getTimeCounter() - lu > EXPORT_STALE * SLOW_INTERVAL_MS)
    elseif lu ~= s.last then
        s.last, s.n, s.dead = lu, 0, false
    elseif s.n < EXPORT_STALE then
        s.n = s.n + 1
        if s.n >= EXPORT_STALE then s.dead = true end
    end
end

-- v-3.7: Export-Tabelle einer anderen calca-App holen. Liefert nil, wenn die
-- App nicht geladen ist oder stehengeblieben ist (siehe checkSource).
-- Einzige Stelle, an der calca-Deck die Tabellen der anderen Apps holt.
local function exportTable(name)
    local g = _G[name]
    if type(g) ~= "table" then return nil end
    local s = src[name]
    if s and s.dead then return nil end
    return g
end

-- Antrieb: Werte aus der Export-Tabelle der gewählten calca-App übernehmen
local function updateDrive()
    d.gName = SOURCE[cur.drive]
    checkSource(SOURCE_G[cur.drive])
    local g = exportTable(SOURCE_G[cur.drive])
    if st.demo then g = DEMO_G end
    if type(g) ~= "table" then
        d.gOk = false
        stat.driveOk = false
        return
    end
    d.gOk = true
    d.gVShow = false
    d.gMid = ""

    -- Statistics: Istwert des Antriebs, Vollgaswert und Zustand
    stat.driveOk  = true
    if cur.drive == DRIVE_TURB or cur.drive == DRIVE_GAS then
        stat.vDrive = g.fuelFlow or 0
    else
        stat.vDrive = g.actualCurrent or 0
    end
    stat.vFull    = g.loadAtFull or 0
    stat.driveOff = (g.driveOff == true)
    -- v-3.7: Hat die App einen Sicherheitsschalter? Ohne ihn meldet sie nie
    -- "gesichert"; der Flug endet dann über Leerlauf und Antennenwerte.
    if cur.drive == DRIVE_TURB or cur.drive == DRIVE_GAS then
        stat.hasSwitch = (g.switchSafe ~= nil)
    else
        stat.hasSwitch = (type(g.inputs) == "table" and g.inputs.motorSwitchInput ~= nil)
    end
    -- Leerlauf: ohne Drosselstellung (ältere App-Versionen) immer erfüllt
    stat.idle = (g.throttlePercent == nil or g.throttlePercent <= STAT_IDLE_THR)

    -- Reststand, Zeiger und Farbbereiche (bei allen drei Apps gleich benannt)
    local pct = g.remainingPercent or 0
    if pct < 0 then pct = 0 end
    if pct > 100 then pct = 100 end
    local main = g.mainAlarmPercent or 25
    local pre  = g.preAlarmPercent or (main + 5)
    d.gPct = string.format("%d%%", math.floor(pct + 0.5))
    local a = math.pi * (1 - pct / 100)
    d.gCos = math.cos(a)
    d.gSin = math.sin(a)
    d.gI1 = arcIndex(main)
    d.gI2 = arcIndex(pre)
    if d.gI2 < d.gI1 then d.gI2 = d.gI1 end
    if pct > pre then
        d.gLevel = 1
    elseif pct > main then
        d.gLevel = 2
    else
        d.gLevel = 3
    end

    -- Lastbalken: Wert bei aktueller Drosselstellung im Verhältnis zu Vollgas.
    -- Ältere App-Versionen kennen die Felder nicht: Balken bleibt leer.
    local full = g.loadAtFull
    local at = g.loadAtThrottle
    if full and at and full > 0 then
        local f = math.floor(at * 1000 / full + 0.5)
        if f < 0 then f = 0 end
        if f > 1000 then f = 1000 end
        d.gBar = f
        d.gOff = (g.driveOff == true)
    else
        full = nil
        d.gBar = 0
        d.gOff = false
    end

    if cur.drive == DRIVE_TURB or cur.drive == DRIVE_GAS then
        -- "Tank 1" bzw. "Tank 2"; ältere calca-Fuel liefern die Nummer nicht
        if g.currentTank then
            d.gTL = string.format("%s %d", trans11.tank, math.floor(g.currentTank))
        else
            d.gTL = trans11.tank
        end
        d.gTR = string.format("%d mL", math.floor((g.tankCapacity or 0) + 0.5))
        if cur.drive == DRIVE_TURB then
            -- Turbine: unten links der Rest in mL, der Fuel Flow steht als
            -- Zahl neben dem Balken
            local rest = (g.tankCapacity or 0) - (g.fuelUsed or 0)
            if rest < 0 then rest = 0 end
            d.gValL = string.format("%d", math.floor(rest + 0.5))
            d.gUnitL, d.gUnitR = "mL", "mL/min"
            -- Läuft die Turbine: Fuel Flow neben dem Balken und unten rechts.
            -- Abgestellt: neben dem Balken der theoretische Wert der
            -- Drosselstellung, unten rechts 0.
            if d.gOff then
                d.gValR = "0"
                d.gFlow = string.format("%d", math.floor((g.loadAtThrottle or 0) + 0.5))
            else
                d.gValR = string.format("%d", math.floor((g.fuelFlow or 0) + 0.5))
                d.gFlow = d.gValR
            end
            -- Der Balken folgt der Drosselstellung, siehe updateThrottle().
            -- Nur mit einer älteren calca-Fuel ohne throttlePercent bleibt
            -- es beim Fuel Flow im Verhältnis zu Vollgas.
            -- Der oben berechnete Wert (Fuel Flow der Drosselstellung im
            -- Verhältnis zu Vollgas) ist nur das ZIEL des Balkens; smoothBar()
            -- führt d.gBar in jedem Loop weich dorthin.
            st.barTarget = d.gBar
            d.gBar = math.floor(st.barPos + 0.5)
            d.gFollow = true
        else
            d.gBL = string.format("%d mL", math.floor((g.fuelUsed or 0) + 0.5))
            d.gBR = string.format("%d mL/min", math.floor((g.fuelFlow or 0) + 0.5))
            d.gFlow = ""
            d.gFollow = false
        end
        if full then
            d.gBarMax = string.format("%d", math.floor(full + 0.5))
        else
            d.gBarMax = ""
        end
        -- Variante Turbine: Typ (JetCat oder Frank) und Countdown der
        -- Startsequenz. Ist in calca-Fuel kein Turbinentyp eingestellt, bleiben
        -- beide Zeilen leer. Gas: vorläufig ohne diese Zeilen.
        local cd = g.countdown or 0
        if cur.drive == DRIVE_TURB and (g.engineType or 0) > 2 then
            d.gL2 = g.engineName or ""
            d.gL3 = string.format("-> %d", math.floor(cd))
            d.gCount = (cd > 0)
        else
            d.gL2 = ""
            d.gL3 = ""
            d.gCount = false
        end
        if g.throttlePercent then
            d.gThr = string.format("%d%%", math.floor(g.throttlePercent + 0.5))
        else
            d.gThr = ""
        end
        if g.switchSafe == true then
            d.gSafe = 1
        elseif g.switchSafe == false then
            d.gSafe = 2
        else
            d.gSafe = 0
        end
        d.gMulti  = (g.operationMode == 3)
        d.gSilent = (g.silent == true)
    else
        -- Elec und Plus: aufgebaut wie die Turbine. Die Drosselstellung wandert
        -- mit dem Balken (ohne zweite Zahl darunter); ältere App-Versionen
        -- liefern sie nicht, dann bleibt die Stelle leer.
        d.gL3 = ""
        d.gFlow, d.gFollow = "", true
        if g.throttlePercent == nil then d.gThr = "" end
        d.gCount = false
        d.gMulti  = (g.multipleFlights == true)
        d.gSilent = (g.silent == true)
        -- S/R nur, wenn in der App ein Motorsicherheitsschalter zugewiesen ist
        if g.driveOff ~= nil and g.inputs and g.inputs.motorSwitchInput ~= nil then
            if g.driveOff then d.gSafe = 1 else d.gSafe = 2 end
        else
            d.gSafe = 0
        end
        -- Unten links der Rest (Kapazität minus Verbrauch), rechts der Strom
        local rest = (g.batteryCapacity or 0) - (g.consumedCapacity or 0)
        if rest < 0 then rest = 0 end
        if rest >= 10000 then
            d.gValL, d.gUnitL = string.format("%.1f", rest / 1000), "Ah"
        else
            d.gValL, d.gUnitL = string.format("%d", math.floor(rest + 0.5)), "mAh"
        end
        d.gValR, d.gUnitR = fmtAmps(g.actualCurrent or 0), "A"
        -- Über dem Balken der Strom, der zur Drosselstellung gehört (auch bei
        -- gesichertem Antrieb). updateThrottle() frischt ihn in jedem
        -- Durchlauf auf, hier steht er für Apps ohne Drosselstellung.
        if g.loadAtThrottle then
            d.gBarMax = fmtAmps(g.loadAtThrottle) .. " A"
        else
            d.gBarMax = ""
        end
        -- Oben links die Nummer des Akkus und seine Kapazität (kleine Akkus
        -- in mAh, sonst in Ah mit zwei bzw. ab 10 Ah mit einer Stelle).
        -- Plus: darunter links die Spannung, in der Mitte der C-Wert, rechts
        -- oben die Temperatur.
        local nBat = math.floor(g.currentBattery or 1)
        local cap = g.batteryCapacity or 0
        local sCap
        if cap < 1000 then
            sCap = string.format("%d mAh", math.floor(cap + 0.5))
        elseif cap < 9995 then
            sCap = string.format("%.2f Ah", cap / 1000)
        else
            sCap = string.format("%.1f Ah", cap / 1000)
        end
        d.gTL = string.format("%s %d  %s", trans11.battery, nBat, sCap)
        if cur.drive == DRIVE_PLUS then
            local u = g.uSmooth or 0
            d.gL2 = string.format("%.2f V", u)
            d.gTR = string.format("%d°C", math.floor((g.batteryTempCore or 0) + 0.5))
            -- C-Wert des gewählten Akkus, wie in calca-Plus eingestellt
            local cRate = g.batteryCRate1
            if nBat == 2 then cRate = g.batteryCRate2 end
            if cRate then
                d.gMid = string.format("%dC", math.floor(cRate + 0.5))
                -- in Klammern der gemessene C-Wert (calca-Plus ab v-6.5)
                if g.cMaxEff then
                    d.gMid = string.format("%s (%dC)", d.gMid, math.floor(g.cMaxEff + 0.5))
                end
            end
            -- Spannungsbalken: Füllung auf der Skala VBAR_MIN..VBAR_MAX, Farbe
            -- nach den Schwellen von calca-Plus (wie dort: über dem Voralarm
            -- gut, über der Alarmschwelle Voralarm, sonst Alarm)
            local ua = g.voltageAlarm
            local up = g.voltagePreAlarm or (ua and ua + 0.03)
            local f = 0
            if u > 0 then f = math.floor((u - VBAR_MIN) * 1000 / (VBAR_MAX - VBAR_MIN) + 0.5) end
            if f < 0 then f = 0 end
            if f > 1000 then f = 1000 end
            d.gVShow, d.gVFill = true, f
            if ua == nil or u <= 0 then
                d.gVLvl = 0
            elseif u > up then
                d.gVLvl = 1
            elseif u > ua then
                d.gVLvl = 2
            else
                d.gVLvl = 3
            end
            d.gVMark = -1
            if ua then
                local m = math.floor((ua - VBAR_MIN) * 1000 / (VBAR_MAX - VBAR_MIN) + 0.5)
                if m < 0 then m = 0 end
                if m > 1000 then m = 1000 end
                d.gVMark = m
            end
        else
            d.gL2 = ""
            d.gTR = ""
        end
    end
end

-- Box: Texte und Füllung für einen der beiden Akkus aus calca-Box.
-- Liefert Typ, Gesamtspannung, Zellenspannung, Prozent, Füllung, Stufe.
local function boxBattery(battType, cells, volt, cell, pct, empty, bec, alarm)
    if empty then
        return "", "", "", "NO", 0, 0
    end
    local sType = BOX_TYPES[battType] or ""
    if not bec and sType ~= "" then
        sType = string.format("%s-%dS", sType, math.floor(cells or 0))
    end
    local sVolt, sCell = "", ""
    if (volt or 0) > 0 then sVolt = string.format("%.2fV", volt) end
    if (cell or 0) > 0 then sCell = string.format("%.2fV", cell) end
    if bec then
        -- BEC: kein Ladestand. Wie der Balken in calca-Box zu drei Vierteln
        -- grün gefüllt, sobald Spannung anliegt - sonst leer.
        if (volt or 0) > 0 then
            return sType, sVolt, sCell, "", 750, 1
        end
        return sType, sVolt, sCell, "", 0, 0
    end
    -- v-3.7: 0 V = Empfänger aus oder Telemetrielücke, kein Messwert: "---"
    -- in neutraler Farbe statt "0%" in Alarmfarbe
    if (volt or 0) <= 0 then
        return sType, "", "", "---", 0, 0
    end
    pct = pct or 0
    if pct < 0 then pct = 0 end
    if pct > 100 then pct = 100 end
    local level = 3
    if pct > alarm + 5 then
        level = 1
    elseif pct > alarm then
        level = 2
    end
    return sType, sVolt, sCell, string.format("%d%%", math.floor(pct)),
        math.floor(pct * 10 + 0.5), level
end

-- Box: Werte aus der Export-Tabelle von calca-Box übernehmen
local function updateBox()
    checkSource("calca-Box_G")
    local g = exportTable("calca-Box_G")
    if st.demo then g = DEMO_B end
    if type(g) ~= "table" then
        d.bOk = false
        stat.boxOk = false
        return
    end
    d.bOk = true

    local alarm = g.voltAlarmPercent or 25
    d.bTypeA, d.bVoltA, d.bCellA, d.bPctA, d.bFillA, d.bLvlA =
        boxBattery(g.battTypeA, g.battCellsA, g.voltA, g.voltPerCellA, g.percentA, g.isEmptyA, g.isBECA, alarm)
    d.bTypeB, d.bVoltB, d.bCellB, d.bPctB, d.bFillB, d.bLvlB =
        boxBattery(g.battTypeB, g.battCellsB, g.voltB, g.voltPerCellB, g.percentB, g.isEmptyB, g.isBECB, alarm)

    -- Ströme: je Eingang, bei B mit dem Endwert des Balkens (wie calca-Box)
    local scale = g.currentScale or 10
    if scale <= 0 then scale = 10 end
    local total = g.totalCurrent or 0
    d.bCurA  = string.format("%.1f", g.currentA or 0)
    d.bCurB  = string.format("%.1f(%dA)", g.currentB or 0, math.floor(scale + 0.5))
    d.bTotal = string.format("%.1fA", total)
    if (g.maxCurrent or 0) > 0 then
        d.bMax = string.format("Max %.1fA", g.maxCurrent)
    else
        d.bMax = ""
    end
    local f = math.floor(total * 1000 / scale + 0.5)
    if f < 0 then f = 0 end
    if f > 1000 then f = 1000 end
    d.bBar    = f
    d.bBarLvl = g.currentLevel or 0
    d.bFlag   = g.alarmFlag or ""

    -- Statistics: Gesamtstrom der Box
    stat.boxOk     = true
    stat.vBox      = total
    stat.vBoxScale = scale
end

-- Turbine, Elec, Plus: Drosselstellung in JEDEM Loop übernehmen, damit die
-- Prozentzahl ruhig mitläuft. Der Text wird nur neu gebildet, wenn sich die
-- ganze Prozentzahl ändert.
-- Elec und Plus: auch der Balken wird hier aufgefrischt - er folgt dem Strom
-- der Drosselstellung ohne Verzögerung. (Turbine: siehe smoothBar.)
local function updateThrottle()
    local g = exportTable(SOURCE_G[cur.drive])
    if st.demo then g = DEMO_G end
    if type(g) ~= "table" or g.throttlePercent == nil then return end
    local thr = math.floor(g.throttlePercent + 0.5)
    if thr < 0 then thr = 0 end
    if thr > 100 then thr = 100 end
    if thr ~= st.shownThr then
        st.shownThr = thr
        d.gThr = string.format("%d%%", thr)
    end
    if cur.drive ~= DRIVE_TURB then
        local full, at = g.loadAtFull, g.loadAtThrottle
        if full and at and full > 0 then
            local f = math.floor(at * 1000 / full + 0.5)
            if f < 0 then f = 0 end
            if f > 1000 then f = 1000 end
            d.gBar = f
            d.gOff = (g.driveOff == true)
        end
        -- Strom der Drosselstellung über dem Balken; der Text wird nur neu
        -- gebildet, wenn sich der Wert um 0.01 A ändert
        if at then
            local k = math.floor(at * 100 + 0.5)
            if k ~= st.shownAt then
                st.shownAt = k
                d.gBarMax = fmtAmps(at) .. " A"
            end
        end
    end
end

-- Turbine: Balken in jedem Loop weich auf den Zielwert führen (Tiefpass
-- erster Ordnung). calca-Fuel liefert den Fuel Flow nur einmal pro Sekunde,
-- ohne Glättung würde der Balken springen.
local function smoothBar(now)
    local dt = now - st.lastBar
    st.lastBar = now
    if dt <= 0 then return end
    local k = dt / BAR_SMOOTH_MS
    if k > 1 then k = 1 end
    st.barPos = st.barPos + (st.barTarget - st.barPos) * k
    d.gBar = math.floor(st.barPos + 0.5)
end

-- Geschwindigkeit aus calca-Spd übernehmen (Varianten mit Spd). Läuft
-- calca-Spd nicht, steht im Feld der Name der App und ein Hinweis.
local function updateSpd()
    checkSource("calca-Spd_G")
    local g = exportTable("calca-Spd_G")
    if st.demo then g = DEMO_S end
    if type(g) ~= "table" then
        d.sTitle, d.sVal, d.sSub, d.sLvl = "calca-Spd", "---", trans11.notRunning, 2
        d.sMax, d.sMaxS = "", ""
        return
    end
    -- v-3.7: Sind die Alarme in calca-Spd ausgeschaltet, steht das im Titel
    -- (der Text wird nur einmal gebildet)
    if g.alarmsOff == true then
        if st.spdOffTitle == nil then
            st.spdOffTitle = "Speed  " .. (trans11.alarmOff or "alarm off")
        end
        d.sTitle = st.spdOffTitle
        d.sShort = trans11.alarmOff or "alarm off"
    else
        d.sTitle = "Speed"
        d.sShort = "Speed"
    end
    local v, vMin = g.speed or 0, g.minSpeed or 0
    local unit = g.unit or ""
    if unit == "kmh" then
        d.sVal = string.format("%d %s", math.floor(v + 0.5), unit)
        d.sSub = string.format("min %d   %s %d", math.floor(vMin + 0.5),
            trans11.flaps, math.floor(g.flapState or 0))
    else
        d.sVal = string.format("%.1f %s", v, unit)
        d.sSub = string.format("min %.1f   %s %d", vMin,
            trans11.flaps, math.floor(g.flapState or 0))
    end
    d.sLvl = 0
    if g.flightState == 2 and vMin > 0 and v <= vMin then d.sLvl = 3 end
    -- v-3.7: Ohne Sensor gibt es keinen Messwert: "---" wie bei calca-Peak.
    -- Mit dem Simulationsschalter von calca-Spd gilt die Zahl trotzdem (Feld
    -- simulation ab calca-Spd v-1.5; bei älteren Versionen am Wert erkannt).
    if g.sensorAssigned == false and g.simulation ~= true
        and (g.simulation == false or v == 0) then
        d.sVal, d.sLvl = "---", 0
    else
        -- v-3.9: höchste Geschwindigkeit des Fluges. Gezählt wird der Wert
        -- jedes langsamen Durchlaufs. calca-Spd führt selbst ein Maximum
        -- seit seinem Start (maxSpeed): Steigt es, ist das eine Spitze aus
        -- diesem Flug, auch wenn sie zwischen zwei Durchläufen lag.
        if st.sMax == nil or v > st.sMax then st.sMax = v end
        local m = g.maxSpeed
        if type(m) == "number" then
            if st.sRef == nil then
                st.sRef = m
            elseif m > st.sRef then
                st.sRef = m
                if m > st.sMax then st.sMax = m end
            end
        end
    end
    if st.sMax == nil then
        d.sMax, d.sMaxS = "", ""
    else
        if unit == "kmh" then
            d.sMaxS = string.format("max %d", math.floor(st.sMax + 0.5))
        else
            d.sMaxS = string.format("max %.1f", st.sMax)
        end
        d.sMax = "(" .. d.sMaxS .. ")"
    end
end

-- Höhe aus calca-Peak übernehmen (Varianten mit Peak). Läuft calca-Peak
-- nicht, steht im Feld der Name der App und ein Hinweis.
local function updatePeak()
    checkSource("calca-Peak_G")
    local g = exportTable("calca-Peak_G")
    if st.demo then g = DEMO_P end
    if type(g) ~= "table" then
        d.pTitle, d.pVal, d.pSub, d.pLvl = "calca-Peak", "---", trans11.notRunning, 2
        d.pSubS, d.pFlags = d.pSub, false
        d.pMode, d.pMax = "", ""
        return
    end
    d.pTitle = trans11.altitude
    if g.sensorAssigned == false then
        d.pVal = "---"
        d.pSub = ""
        d.pSubS = ""
        d.pMode = ""
    else
        local alt = g.altitude or 0
        d.pVal = string.format("%d m", math.floor(alt + 0.5))
        d.pSubS = string.format("%+.1f m/s", g.vario or 0)
        d.pMode = g.flightMode or ""
        d.pSub = string.format("%s  %s", d.pSubS, d.pMode)
        -- v-4.4: grösste Höhe des Fluges, nur mit gültigem Höhenwert
        if g.altValid == true and type(alt) == "number"
            and (st.pMax == nil or alt > st.pMax) then
            st.pMax = alt
        end
    end
    if st.pMax then
        d.pMax = string.format("max %d m", math.floor(st.pMax + 0.5))
    else
        d.pMax = ""
    end
    -- Markierungen wie in calca-Peak
    d.pFlags = true
    d.pAlt = (g.altValid == true)
    d.pVar = (g.varValid == true)
    d.pDr = g.drLevel or 0
    d.pLvl = 0
    if (g.drLevel or 0) > 0 then d.pLvl = 3 end
end

-- Gemessene Temperatur und Zustand der Aufzeichnung aus calca-Log übernehmen
-- (Varianten mit Log). Läuft calca-Log nicht, steht im Feld der Name der App
-- und ein Hinweis - ebenso bei einer Version vor v-2.1 (sie exportiert noch
-- nichts) und wenn der Export nicht mehr aufgefrischt wird (v-3.7: wie bei
-- den anderen Apps über checkSource, 3 s statt bisher 2 s).
local function updateLog(now)
    checkSource("calca-Log_G", true)
    local g = exportTable("calca-Log_G")
    local ok = type(g) == "table" and type(g.metadata) == "table"
    if st.demo then g, ok = DEMO_L, true end
    if not ok then
        d.lTitle, d.lVal, d.lLvl = "calca-Log", "---", 2
        d.lSub, d.lSubLvl = trans11.notRunning, 0
        return
    end
    d.lTitle = trans11.tempMeasured or "Temp"
    d.lLvl = 0
    local v = g.tempMeasured
    if type(v) == "number" then
        d.lVal = string.format("%d°C", math.floor(v + 0.5))
    else
        d.lVal = "---"              -- kein Sensor zugewiesen oder kein gültiger Wert
    end
    -- Zustand der Aufzeichnung, mit der Laufzeit solange sie läuft
    if g.recState == 1 then
        local sec = (now - (g.recStart or now)) // 1000
        if sec < 0 then sec = 0 end
        d.lSub = string.format("REC %02d:%02d", sec // 60, sec % 60)
        d.lSubLvl = 1
    elseif g.recState == 2 then
        d.lSub, d.lSubLvl = trans11.logError or "Log ERROR", 3
    elseif g.armed then
        d.lSub, d.lSubLvl = trans11.logArmed or "Log armed", 0
    else
        d.lSub, d.lSubLvl = trans11.logIdle or "Log not armed", 2
    end
end

-- Engine: Wert eines zugewiesenen Telemetriesensors. k = Platz der Sensor-ID
-- in cfg.eng (1 Drehzahl; 3, 5, 7, 9 Temperatur 1 bis 4).
-- Liefert: zugewiesen, Wert, Einheit. Wert nil = im Moment kein gültiger Wert.
local function engineSensor(k)
    local id, param = cfg.eng[k], cfg.eng[k + 1]
    if id == 0 or param == 0 then return false end
    local s = system.getSensorByID(id, param)
    if s and s.valid and s.value then
        return true, s.value, s.unit
    end
    return true
end

-- Platz der Beschleunigung in der unteren Zeile, nur nach der Variante:
-- 3 = rechts (dort steht keine Höhe), 2 = Mitte (rechts steht die Höhe, die
-- Mitte ist frei - also weder Geschwindigkeit noch Logger), 0 = kein Platz.
local function accelPlace()
    if cur.engine and cur.box then return 0 end
    -- Segler ohne Box: die Höhe steht oben rechts, unten rechts ist frei
    if not cur.peak or (cur.glider and not cur.box) then return 3 end
    if not cur.spd and not cur.log then return 2 end
    return 0
end

-- Art eines Telemetriewerts nach seinem Label: 2 = Beschleunigung in der
-- Z-Achse ("Beschl. Z", "Beschleun. Z", "BesZ", "Acc Z", "Acc_Z", "Accel. Z",
-- "G-Force Z", "G Z"), 1 = Gesamtwert ("G-Force", "G-Kraft", so beim
-- Assist-Empfänger), 0 = keine Beschleunigung.
local function accelLabelKind(label)
    if type(label) ~= "string" then return 0 end
    local l = string.lower(label)
    if string.find(l, "besch[%a%.]*[%s_]*z$") or l == "besz"
        or string.find(l, "acc[%a%.]*[%s_]*z$")
        or string.find(l, "g[%s%-]*force[%s%-]*z$")
        or string.find(l, "g[%s%-]*kraft[%s%-]*z$")
        or string.find(l, "^g[%s%-]*z$") then
        return 2
    end
    if string.find(l, "g[%s%-]*force$") or string.find(l, "g[%s%-]*kraft$") then
        return 1
    end
    return 0
end

-- Quellen der Beschleunigung in st.acc festlegen. cfg.eng[11]/[12]:
-- 0/0 = automatisch suchen, 0/1 = aus, sonst fest gewählter Wert.
-- Automatisch: beste und zweitbeste Quelle aus der Sensorliste des Modells.
-- Rang 3 = Z-Achse eines GPS-Loggers, 2 = Z-Achse eines anderen Sensors,
-- 1 = Gesamtwert (Assist). Läuft nur beim Start und im Menü, nie im Flug.
local function accelScan(sensors)
    local a = st.acc
    a[1], a[2], a[3], a[4], a[5], a[6] = 0, 0, true, 0, 0, true
    st.accName = ""
    local id, param = cfg.eng[11], cfg.eng[12]
    if id == 0 and param ~= 0 then return end       -- aus
    if id ~= 0 then a[1], a[2], a[3] = id, param, false end     -- fest gewählt
    if not sensors then sensors = system.getSensors() end
    if not sensors then return end
    local r1, r2, name1, name2 = 0, 0, "", ""
    for _, s in ipairs(sensors) do
        if s.param > 0 then
            local kind = accelLabelKind(s.label)
            if id ~= 0 then
                -- fest gewählt: "Z" im Titel nur, wenn das Label die Z-Achse nennt
                if s.id == id and s.param == param then a[3] = (kind == 2) end
            elseif kind > 0 then
                local rank = kind
                local dev = string.lower(s.sensorName or "")
                if kind == 2 and (string.find(dev, "gps") or string.find(dev, "logger")) then
                    rank = 3
                end
                local name = string.format("%s: %s", s.sensorName or "?", s.label)
                if rank > r1 then
                    a[4], a[5], a[6], r2, name2 = a[1], a[2], a[3], r1, name1
                    a[1], a[2], a[3], r1, name1 = s.id, s.param, (kind == 2), rank, name
                elseif rank > r2 then
                    a[4], a[5], a[6], r2, name2 = s.id, s.param, (kind == 2), rank, name
                end
            end
        end
    end
    st.accName = name1
    if name2 ~= "" then st.accName = name1 .. ", " .. name2 end
end

-- Beschleunigung lesen: gefunden (Feld zeigen), Wert oder nil, Einheit und ob
-- es die Z-Achse ist. Hat die erste Quelle keinen gültigen Wert, gilt die
-- zweite.
local function accelRead()
    local a = st.acc
    if a[1] == 0 then return false end
    local s = system.getSensorByID(a[1], a[2])
    if s and s.valid and s.value then return true, s.value, s.unit, a[3] end
    if a[4] ~= 0 then
        s = system.getSensorByID(a[4], a[5])
        if s and s.valid and s.value then return true, s.value, s.unit, a[6] end
    end
    return true, nil, nil, a[3]
end

-- Beschleunigung direkt aus der Telemetrie. Gezeigt wird sie nur, wenn es
-- eine Quelle gibt und die Variante Platz hat.
local function updateAccel()
    d.aCell = 0
    local place = accelPlace()
    if place == 0 then return end
    local ok, v, unit, isZ = accelRead()
    if not ok then return end
    if st.demo then v, unit = DEMO_E.g, "G" end
    d.aCell = place
    if isZ then
        d.aTitle = trans11.accelZ or "Z"
    else
        d.aTitle = trans11.accelG or "G"
    end
    -- der gezeigte Wert zählt immer mit (er liegt nie ausserhalb der Zeiger)
    if v and (st.aMax == nil or v > st.aMax) then st.aMax = v end
    if v and (st.aMin == nil or v < st.aMin) then st.aMin = v end
    if st.aMax then
        d.aSub = string.format("%.1f / %.1f", st.aMin, st.aMax)
    else
        d.aSub = ""
    end
    if v then
        d.aVal = string.format("%.1f", v)
        if type(unit) == "string" and unit ~= "" then d.aVal = d.aVal .. " " .. unit end
    else
        d.aVal = "---"              -- Quelle bekannt, aber kein gültiger Wert
    end
end

-- Schleppzeiger der Beschleunigung (tiefster und höchster Wert) mitführen. Läuft in jedem Durchlauf, damit
-- kurze Spitzen nicht verloren gehen; der Text dazu entsteht in updateAccel().
local function trackAccel()
    -- v-3.8: auch für die Zeile der Statistics (nur während des Fluges)
    local cell = (d.aCell ~= 0)
    local row = (stat.accRow and stat.state == 2)
    if not cell and not row then return end
    local v, _
    if st.demo then
        v = DEMO_E.g
    else
        _, v = accelRead()
    end
    if not v then return end
    if cell then
        if st.aMax == nil or v > st.aMax then st.aMax = v end
        if st.aMin == nil or v < st.aMin then st.aMin = v end
    end
    if row then
        if stat.accHi == nil or v > stat.accHi then stat.accHi = v end
        if stat.accLo == nil or v < stat.accLo then stat.accLo = v end
    end
end

-- Engine: Drehzahl und Temperaturen direkt aus der Telemetrie übernehmen
-- (Varianten mit Engine). Es wird nichts gerechnet, nur gerundet.
-- Angezeigt werden die zugewiesenen Temperaturen der Reihe nach, jede mit
-- ihrem Label T1 bis T4; die Einheit kommt vom Sensor.
local function updateEngine()
    -- v-4.0: Höchstwerte des Fluges. Gezählt wird vor dem ersten Flug und
    -- im Flug; steht das Flugende an (Wartezeit) oder ist der Flug zu Ende,
    -- bleiben sie stehen, bis der nächste Flug beginnt.
    local count = not st.eHold and not (stat.state == 2 and stat.since ~= 0)

    local rpm, _
    if st.demo then
        rpm = DEMO_E.rpm
    else
        _, rpm = engineSensor(1)
    end
    if rpm then
        d.eRpm = string.format("%d", math.floor(rpm + 0.5))
        if count and (st.eRpmMax == nil or rpm > st.eRpmMax) then st.eRpmMax = rpm end
    else
        d.eRpm = "---"
    end
    if st.eRpmMax then
        d.eRpmMaxS = string.format("%d", math.floor(st.eRpmMax + 0.5))
        d.eRpmMax = "max " .. d.eRpmMaxS
    else
        d.eRpmMax, d.eRpmMaxS = "", ""
    end

    local n = 0
    for i = 1, 4 do
        local ok, v, unit
        if st.demo then
            ok, v = (i <= st.demoTemps), DEMO_E.t[i]
        else
            ok, v, unit = engineSensor(2 * i + 1)
        end
        if ok then
            n = n + 1
            d.eL[n] = TEMP_LABELS[i]
            d.eS[n] = TEMP_DIGITS[i]
            d.eH[n] = TEMP_TITLES[i]
            if v then
                if type(unit) ~= "string" or unit == "" then unit = "°C" end
                d.eTs[n] = string.format("%d", math.floor(v + 0.5))
                d.eT[n] = d.eTs[n] .. unit
                if count and (not st.eTMax[i] or v > st.eTMax[i]) then st.eTMax[i] = v end
            else
                d.eT[n] = "---"         -- zugewiesen, aber kein gültiger Wert
                d.eTs[n] = "---"
            end
            if st.eTMax[i] then
                d.eTM[n] = string.format("max %d", math.floor(st.eTMax[i] + 0.5))
            else
                d.eTM[n] = ""
            end
        end
    end
    -- Ohne Zuweisung steht bei T1 "---"
    if n == 0 then
        n = 1
        d.eL[1], d.eT[1] = TEMP_LABELS[1], "---"
        d.eS[1], d.eTs[1] = TEMP_DIGITS[1], "---"
        d.eH[1], d.eTM[1] = TEMP_TITLES[1], ""
    end
    d.eN = n
end

-- ============================================================================
-- STATISTICS: Aufzeichnung (läuft in loop)
-- ============================================================================

-- v-3.8: Höchstens STAT_ROWS Zeilen (gezeigt werden auf dem DS/DC-24 die
-- ersten vier, siehe printStats), nach Priorität: 1 Signal (Schnitt aller
-- Antennen), 2 Empfängerspannung, 3 Antrieb (Strom bzw. Fuel Flow), 4 Strom
-- der Empfangsanlage (calca-Box, beide Eingänge zusammen),
-- 5 Geschwindigkeit, 6 Höhe, 7 Beschleunigung. Was es im Modell nicht gibt,
-- fällt weg; die Zeilen füllen zusammen die Seite.
-- Pro Stützstelle werden abgelegt: a = Mittelwert, b = Höchstwert,
-- c = tiefster Wert.

-- Art eines Telemetriewerts nach Label, Einheit und Gerät (klein geschrieben).
-- Geschwindigkeit: 2 = gegenüber der Luft, 1 = GPS (über Grund), 0 = keine.
local function speedKind(label, unit, dev)
    if type(label) ~= "string" then return 0 end
    local u = string.lower(unit or "")
    if not (u == "km/h" or u == "kmh" or u == "kph" or u == "m/s" or u == "ms"
        or u == "mph" or u == "kt" or u == "kts" or u == "kn") then
        return 0
    end
    local l = string.lower(label)
    if string.find(l, "max") or string.find(l, "min") or string.find(l, "vario")
        or string.find(l, "climb") or string.find(l, "steig") or string.find(l, "sink")
        or (string.find(l, "wind") and not string.find(l, "geschw")) then
        return 0        -- "Geschwind." enthält "wind" und ist doch gemeint
    end
    if string.find(l, "gps") or string.find(l, "ground") or string.find(l, "grund") then
        return 1
    end
    if string.find(l, "air") or string.find(l, "luft") or string.find(l, "pitot")
        or string.find(l, "stau") or string.find(l, "velocity") or string.find(l, "tas")
        or string.find(l, "ias") then
        return 2
    end
    if string.find(l, "speed") or string.find(l, "geschw") or l == "v" then
        if string.find(dev, "gps") or string.find(dev, "logger") then return 1 end
        return 2
    end
    return 0
end

-- Höhe: 3 = relative Höhe, 2 = Höhe eines Varios, 1 = Höhe eines GPS, 0 = keine
local function altKind(label, unit, dev)
    if type(label) ~= "string" then return 0 end
    local u = string.lower(unit or "")
    if not (u == "m" or u == "ft") then return 0 end
    local l = string.lower(label)
    if string.find(l, "max") or string.find(l, "min") or string.find(l, "abs")
        or string.find(l, "dist") or string.find(l, "entf") then
        return 0
    end
    if not (string.find(l, "alt") or string.find(l, "^h[^%s]*he")
        or string.find(l, "rel[%.%s]*h") or string.find(l, "height")) then
        return 0
    end
    if string.find(l, "rel") then return 3 end
    if string.find(dev, "gps") or string.find(dev, "logger") then return 1 end
    return 2
end

-- Quellen für Geschwindigkeit und Höhe aus der Sensorliste des Modells
-- festlegen. cfg.eng[13]/[14] (Geschwindigkeit) und [15]/[16] (Höhe):
-- 0/0 = automatisch suchen, 0/1 = aus, sonst fest gewählter Wert.
-- Geschwindigkeit automatisch: der Wert gegenüber der Luft geht vor; dazu
-- wird die GPS-Geschwindigkeit als Ersatz gemerkt, falls der erste Wert zwar
-- im Modell steht, aber nicht geliefert wird (siehe updateStatValues).
-- Läuft nur beim Start und im Menü, nie im Flug.
local function statScan(sensors)
    local e, sp, al = cfg.eng, stat.spd, stat.alt
    sp[1], sp[2], sp[3], sp[4], sp[5] = 0, 0, false, 0, 0
    al[1], al[2] = 0, 0
    stat.spdName, stat.altName = "", ""
    stat.spdMode, stat.altMode = 0, 0
    stat.spdUse2 = false
    if e[13] ~= 0 then
        stat.spdMode = 2
        sp[1], sp[2] = e[13], e[14]
    elseif e[14] ~= 0 then
        stat.spdMode = 1
    end
    if e[15] ~= 0 then
        stat.altMode = 2
        al[1], al[2] = e[15], e[16]
    elseif e[16] ~= 0 then
        stat.altMode = 1
    end
    if not sensors then sensors = system.getSensors() end
    if not sensors then return end
    -- Automatisch: der erste Wert gegenüber der Luft und der erste vom GPS
    local air, gps, ra = "", "", 0
    for _, s in ipairs(sensors) do
        if s.param > 0 then
            local dev = string.lower(s.sensorName or "")
            local k = speedKind(s.label, s.unit, dev)
            if stat.spdMode == 2 then
                -- fest gewählt: nur vermerken, ob es eine GPS-Geschwindigkeit ist
                if s.id == sp[1] and s.param == sp[2] then sp[3] = (k == 1) end
            elseif stat.spdMode == 0 then
                if k == 2 and air == "" then
                    sp[1], sp[2] = s.id, s.param
                    air = string.format("%s: %s", s.sensorName or "?", s.label)
                elseif k == 1 and gps == "" then
                    sp[4], sp[5] = s.id, s.param
                    gps = string.format("%s: %s", s.sensorName or "?", s.label)
                end
            end
            if stat.altMode == 0 then
                k = altKind(s.label, s.unit, dev)
                if k > ra then
                    ra = k
                    al[1], al[2] = s.id, s.param
                    stat.altName = string.format("%s: %s", s.sensorName or "?", s.label)
                end
            end
        end
    end
    if stat.spdMode == 0 then
        if air == "" then
            -- nur GPS: es ist die erste und einzige Quelle
            sp[1], sp[2], sp[3], sp[4], sp[5] = sp[4], sp[5], (gps ~= ""), 0, 0
            stat.spdName = gps
        elseif gps ~= "" then
            stat.spdName = air .. ", " .. gps
        else
            stat.spdName = air
        end
    end
end

-- Geschwindigkeit, Höhe und Beschleunigung für die Statistics holen, bei
-- jedem langsamen Durchlauf. Geschwindigkeit: calca-Spd, wenn es läuft und
-- einen Sensor hat, sonst die Telemetrie (stat.spd). Höhe: calca-Peak, sonst
-- die Telemetrie (stat.alt). Es wird nichts umgerechnet.
local function updateStatValues()
    local src, ok, v, unit = 0, false, 0, stat.spdUnit
    if stat.spdMode == 0 then
        if not cur.spd then checkSource("calca-Spd_G") end
        local g = exportTable("calca-Spd_G")
        if st.demo and cur.spd then g = DEMO_S end
        if type(g) == "table" and g.sensorAssigned ~= false then
            src, ok, v, unit = 1, true, g.speed or 0, g.unit or ""
        end
    end
    local sp = stat.spd
    if src == 0 and sp[1] ~= 0 then
        local s = system.getSensorByID(sp[1], sp[2])
        local gps = sp[3]
        -- Wird der Wert gegenüber der Luft nicht geliefert, gilt die
        -- GPS-Geschwindigkeit. Entschieden wird ausserhalb des Fluges; im
        -- Flug bleibt es bei der Quelle vom Start.
        if sp[4] ~= 0 then
            if stat.state ~= 2 then
                stat.spdUse2 = not (s and s.valid and s.value)
            end
            if stat.spdUse2 then
                s = system.getSensorByID(sp[4], sp[5])
                gps = true
            end
        end
        src = 2
        if gps then src = 3 end
        if s and s.valid and s.value then
            ok, v, unit = true, s.value, s.unit or ""
        end
    end
    stat.spdSrc, stat.spdOk, stat.vSpd, stat.spdUnit = src, ok, v, unit

    src, ok, v, unit = 0, false, 0, stat.altUnit
    if stat.altMode == 0 then
        if not cur.peak then checkSource("calca-Peak_G") end
        local g = exportTable("calca-Peak_G")
        if st.demo and cur.peak then g = DEMO_P end
        if type(g) == "table" and g.sensorAssigned ~= false then
            src, ok, v, unit = 1, true, g.altitude or 0, "m"
        end
    end
    if src == 0 and stat.alt[1] ~= 0 then
        src = 2
        local s = system.getSensorByID(stat.alt[1], stat.alt[2])
        if s and s.valid and s.value then
            ok, v, unit = true, s.value, s.unit or ""
        end
    end
    stat.altSrc, stat.altOk, stat.vAlt, stat.altUnit = src, ok, v, unit

    local has, a = accelRead()
    if st.demo and has then a = DEMO_E.g end
    stat.accSrc = (has == true)
    stat.accOk = (a ~= nil)
    stat.vAcc = a or 0
end

-- Kennzahl der Zeilen, die es jetzt gäbe (Summe: 1 Signal und
-- Empfängerspannung, 2 Antrieb, 4 Box, 8 Geschwindigkeit, 16 Höhe,
-- 32 Beschleunigung, 64 Geschwindigkeit vom GPS)
local function statMask()
    local m = 1
    if cur.drive ~= DRIVE_NONE then m = m + 2 end
    if cur.box then m = m + 4 end
    if stat.spdSrc ~= 0 then m = m + 8 end
    if stat.altSrc ~= 0 then m = m + 16 end
    if stat.accSrc then m = m + 32 end
    if stat.spdSrc == 3 then m = m + 64 end
    return m
end

-- Labels von Geschwindigkeit und Höhe: die Einheit kommt von der Quelle und
-- ist erst mit dem ersten gültigen Wert bekannt. Die GPS-Geschwindigkeit
-- heisst "GPS" statt "Speed" (sie gilt gegenüber dem Boden, nicht der Luft).
local function statLabels()
    for i = 1, #stat.series do
        local s = stat.series[i]
        if s.kind == 5 and s.u ~= stat.spdUnit then
            local u = stat.spdUnit
            s.u = u
            s.label = (trans11.statSpeed or "Speed") .. " " .. u
            if stat.spdSrc == 3 then
                s.label = (trans11.statGps or "GPS") .. " " .. u
            end
            s.fmt = "%d"
            if u == "m/s" or u == "ms" then s.fmt = "%.1f" end
        elseif s.kind == 6 and s.u ~= stat.altUnit then
            s.u = stat.altUnit
            s.label = (trans11.altitude or "Alt") .. " " .. s.u
        end
    end
end

-- Zeilen nach Priorität anlegen. Löscht die bisherige Aufzeichnung.
local function statRows()
    local list = {}
    local function add(kind, label, fmt)
        if #list >= STAT_ROWS then return end
        list[#list + 1] = {kind = kind, label = label, fmt = fmt, base = 0,
            scale = 1, full = 0, a = {}, b = {}, c = {}, sumA = 0, cnt = 0,
            pk = nil, pn = nil, lo = nil, hi = nil, t1 = "", t2 = ""}
    end
    add(1, trans11.statSignal or "Signal", "%d")
    add(2, trans11.statRx or "Rx V", "%.1f V")
    if cur.drive == DRIVE_TURB or cur.drive == DRIVE_GAS then
        add(3, "Flow mL/min", "%d")
    elseif cur.drive ~= DRIVE_NONE then
        add(3, trans11.statCurrent, "%.1f A")
    end
    if cur.box then add(4, trans11.statBox, "%.1f A") end
    if stat.spdSrc ~= 0 then add(5, "", "%d") end
    if stat.altSrc ~= 0 then add(6, "", "%d") end
    if stat.accSrc then add(7, (trans11.statAccel or "Accel.") .. " G", "%.1f") end
    stat.series = list
    stat.n = 0
    stat.spanMs = 0
    stat.mask = statMask()
    stat.accRow = (list[#list].kind == 7)
    statLabels()
end

-- Statistics zurücksetzen (Start der App, andere Variante)
local function statSetup()
    statRows()
    stat.state = 0
    stat.since = 0              -- v-3.7: keine angefangene Bedingung mitnehmen
    stat.head = trans11.statNoFlight
end

-- Aufzeichnung für einen neuen Flug leeren
local function statBegin(now)
    st.aMax       = nil         -- Schleppzeiger der Beschleunigung beginnen neu
    st.aMin       = nil
    st.sMax       = nil         -- ebenso die höchste Geschwindigkeit (v-3.9)
    st.sRef       = nil
    st.pMax       = nil         -- und die grösste Höhe (v-4.4)
    engineMaxReset()            -- und die Höchstwerte des Motors (v-4.0)
    -- v-3.8: Zeilen an das anpassen, was es jetzt gibt
    if statMask() ~= stat.mask then statRows() end
    stat.state    = 2
    stat.t0       = now
    stat.n        = 0
    stat.spanMs   = 0
    stat.bucketMs = STAT_BUCKET_MS
    stat.bucketT0 = now
    stat.shownSec = -1
    stat.hadLink  = false       -- v-3.7
    stat.lostSince = 0
    stat.alt0     = nil         -- Höhe aus der Telemetrie zählt ab dem Start
    stat.accHi, stat.accLo = nil, nil
    for i = 1, #stat.series do
        local s = stat.series[i]
        s.lo, s.hi = nil, nil
        s.sumA, s.cnt = 0, 0
        s.pk, s.pn = nil, nil
        s.base, s.scale, s.full = 0, 1, 0
        s.t1, s.t2 = "", ""
    end
end

-- Laufende Stützstelle abschliessen: Mittelwert, Höchstwert und tiefsten
-- Wert ablegen
local function statClose()
    if stat.n >= STAT_BUCKETS then
        -- Speicher voll: je zwei Stützstellen zusammenlegen, Dauer verdoppeln
        local half = STAT_BUCKETS // 2
        for i = 1, #stat.series do
            local s = stat.series[i]
            local a, b, c = s.a, s.b, s.c
            for k = 1, half do
                a[k] = (a[2 * k - 1] + a[2 * k]) / 2
                local x, y = b[2 * k - 1], b[2 * k]
                if y > x then x = y end
                b[k] = x
                x, y = c[2 * k - 1], c[2 * k]
                if y < x then x = y end
                c[k] = x
            end
        end
        stat.n = half
        stat.bucketMs = stat.bucketMs * 2
        -- v-3.7: auch die festgehaltene Zahl (statMark) gilt nun für die
        -- zusammengelegten Stützstellen
        stat.markN = stat.markN // 2
    end
    stat.n = stat.n + 1
    stat.spanMs = stat.n * stat.bucketMs
    for i = 1, #stat.series do
        local s = stat.series[i]
        local c = s.cnt
        if c < 1 then c = 1 end
        s.a[stat.n] = s.sumA / c
        s.b[stat.n] = s.pk or 0
        s.c[stat.n] = s.pn or 0
        s.sumA, s.cnt = 0, 0
        s.pk, s.pn = nil, nil
    end
end

-- Messwerte übernehmen: Extremwerte des Fluges und Summen der laufenden
-- Stützstelle. Gilt ein Wert nicht (Empfänger nicht verbunden, App läuft
-- nicht, Sensor ohne gültigen Wert), zählt er als 0 zur Kurve, aber nicht
-- zu den Extremwerten.
local function statSample(now)
    local raw = sig.raw
    for i = 1, #stat.series do
        local s = stat.series[i]
        local k = s.kind
        local v, live, hi, lo = 0, false, nil, nil
        if k == 1 then
            -- Signal: Schnitt der Rohwerte aller Antennen der verbundenen
            -- Empfänger (zwei oder vier)
            local n = 0
            if stat.rx1on then
                v = raw[1] + raw[2]
                n = 2
            end
            if stat.rx2on then
                v = v + raw[3] + raw[4]
                n = n + 2
            end
            if n > 0 then
                v = v / n
                live = true
            end
        elseif k == 2 then
            v, live = stat.vRx, stat.rxOk
        elseif k == 3 then
            v, live = stat.vDrive, stat.driveOk
            if stat.vFull > s.full then s.full = stat.vFull end
        elseif k == 4 then
            v, live = stat.vBox, stat.boxOk
            if stat.vBoxScale > s.full then s.full = stat.vBoxScale end
        elseif k == 5 then
            v, live = stat.vSpd, stat.spdOk
        elseif k == 6 then
            v, live = stat.vAlt, stat.altOk
            if live and stat.altSrc == 2 then
                -- Höhe aus der Telemetrie: gegenüber dem Wert beim Start
                if stat.alt0 == nil then stat.alt0 = v end
                v = v - stat.alt0
            end
        else
            -- Beschleunigung: Extremwerte aus jedem Loop (trackAccel)
            v, live = stat.vAcc, stat.accOk
            hi, lo = stat.accHi, stat.accLo
            stat.accHi, stat.accLo = nil, nil
        end
        if not live then
            v, hi, lo = 0, 0, 0
        else
            if hi == nil or v > hi then hi = v end
            if lo == nil or v < lo then lo = v end
            if s.lo == nil or lo < s.lo then s.lo = lo end
            if s.hi == nil or hi > s.hi then s.hi = hi end
        end
        s.sumA = s.sumA + v
        s.cnt = s.cnt + 1
        if s.pk == nil or hi > s.pk then s.pk = hi end
        if s.pn == nil or lo < s.pn then s.pn = lo end
    end

    if now - stat.bucketT0 >= stat.bucketMs then
        stat.bucketT0 = now
        statClose()
    end
end

-- Runder Endwert einer Skala: 10, 20, 50, 100, 200, 500 ...
local function niceTop(x)
    local m = 10
    while x > m and m < 1000000 do
        if x <= 2 * m then return 2 * m end
        if x <= 5 * m then return 5 * m end
        m = m * 10
    end
    return m
end

-- Skala einer Zeile aus ihren Extremwerten: base = unterer, scale = oberer Rand
local function statScale(s)
    local k, lo, hi = s.kind, s.lo, s.hi
    local base, top = 0, 1
    if k == 1 then
        -- Antennen: der nächste Zehner über dem Höchstwert
        top = (math.floor(hi) // 10 + 1) * 10
        if top < STAT_ANT_SCALE then top = STAT_ANT_SCALE end
    elseif k == 2 then
        -- Empfängerspannung: ganze Volt um den Bereich des Fluges, damit
        -- Einbrüche sichtbar sind (die Grundlinie ist hier nicht 0 V)
        base = math.floor(lo)
        top = math.ceil(hi)
        if top <= base then top = base + 1 end
    elseif k == 3 or k == 4 then
        -- Antrieb, Box: Endwert der Quelle, mindestens das Maximum des Fluges
        top = s.full
        if hi > top then top = hi end
        if top <= 0 then top = 1 end
    elseif k == 7 then
        -- Beschleunigung: ganze G, mindestens von 0 bis 2
        base = math.floor(lo)
        if base > 0 then base = 0 end
        top = math.ceil(hi)
        if top < 2 then top = 2 end
    else
        -- Geschwindigkeit, Höhe: runder Endwert; unter 0 nur bei Bedarf
        top = niceTop(hi)
        if lo < 0 then base = -niceTop(-lo) end
    end
    s.base, s.scale = base, top
end

-- Texte für Kopfzeile und Extremwerte sowie die Skalen, einmal pro Sekunde
-- und am Flugende
local function statTexts(now, done)
    local sec = (now - stat.t0) // 1000
    d.fRun = not done                   -- v-4.1: Zustand neben der Flugzeit
    if sec == stat.shownSec and not done then return end
    stat.shownSec = sec
    -- v-4.1: Dauer des Fluges für die Variante Simple
    if sec >= 3600 then
        d.fTime = string.format("%d:%02d:%02d", sec // 3600, (sec % 3600) // 60, sec % 60)
    else
        d.fTime = string.format("%02d:%02d", sec // 60, sec % 60)
    end
    local label = trans11.statFlying
    if done then label = trans11.statFlight end
    stat.head = string.format("%s %02d:%02d", label, sec // 60, sec % 60)
    statLabels()
    for i = 1, #stat.series do
        local s = stat.series[i]
        if s.hi ~= nil then
            statScale(s)
            local lo, hi = s.lo, s.hi
            if s.fmt == "%d" then
                lo, hi = math.floor(lo + 0.5), math.floor(hi + 0.5)
            end
            s.t1 = "max " .. string.format(s.fmt, hi)
            s.t2 = "min " .. string.format(s.fmt, lo)
        end
    end
end

-- v-3.7: Stand der Auswertung festhalten. Aufgerufen, wenn die Wartezeit vor
-- dem Flugende beginnt: auf diesen Moment wird das Flugende zurückdatiert.
local function statMark(now)
    stat.markT = now
    stat.markN = stat.n
    for i = 1, #stat.series do
        local s = stat.series[i]
        s.mLo, s.mHi = s.lo, s.hi
        s.mSumA, s.mCnt, s.mPk, s.mPn = s.sumA, s.cnt, s.pk, s.pn
    end
end

-- v-3.7: Flug abschliessen. Die Auswertung geht auf den Stand von statMark()
-- zurück: Was während der Wartezeit dazukam, zählt nicht zum Flug.
local function statFinish()
    stat.state = 3
    st.eHold = true             -- Engine: Höchstwerte bleiben stehen (v-4.0)
    stat.since = 0
    for i = 1, #stat.series do
        local s = stat.series[i]
        s.lo, s.hi = s.mLo, s.mHi
        s.sumA, s.cnt, s.pk, s.pn = s.mSumA, s.mCnt, s.mPk, s.mPn
    end
    if stat.n > stat.markN then stat.n = stat.markN end
    stat.spanMs = stat.n * stat.bucketMs
    -- angefangene Stützstelle noch übernehmen
    if stat.series[1] and stat.series[1].cnt > 0 then statClose() end
    statTexts(stat.markT, true)
end

-- Flugerkennung und Aufzeichnung, alle SLOW_INTERVAL_MS aufgerufen
local function updateStats(now)
    -- Bedingung "in der Luft" bzw. "am Boden" je nach Variante.
    -- wait: so lange muss "am Boden" anstehen, bis der Flug endet (0 = sofort)
    local air, ground
    local wait = 0
    if cur.drive ~= DRIVE_NONE then
        air = stat.driveOk and not stat.driveOff and stat.vFull > 0
            and stat.vDrive > STAT_START_FRAC * stat.vFull
        ground = stat.driveOk and stat.driveOff
        if not ground and stat.driveOk and not stat.hasSwitch then
            -- v-3.7: Die Antriebs-App hat keinen Sicherheitsschalter und
            -- meldet nie "gesichert". Dann gilt die Regel der Variante
            -- Simple, solange die Drossel im Leerlauf steht.
            ground = stat.idle and not air and stat.vAnt >= STAT_ANT_LIMIT
            wait = STAT_ANT_GND_MS
        end
    else
        air = stat.vQ > 0 and stat.vAnt < STAT_ANT_LIMIT
        ground = stat.vAnt >= STAT_ANT_LIMIT
        wait = STAT_ANT_GND_MS
    end

    if stat.state == 2 then
        -- v-3.7: Ist kein Empfänger mehr verbunden, endet der Flug nach
        -- STAT_LINK_MS. Das zählt erst, wenn in diesem Flug schon einer
        -- verbunden war (im Emulator meldet sich nie ein Empfänger).
        local lost = false
        if stat.link then
            stat.hadLink = true
            stat.lostSince = 0
        elseif stat.hadLink then
            lost = true
            if stat.lostSince == 0 then stat.lostSince = now end
        end
        -- Ende: mit Sicherheitsschalter sofort beim Sichern, sonst nach der
        -- Wartezeit. Das Flugende ist der Beginn der Wartezeit (statMark);
        -- der Messwert vom Moment des Sicherns zählt nicht mehr zum Flug.
        if ground or lost then
            if stat.since == 0 then
                stat.since = now
                statMark(now)
            end
            if (ground and now - stat.since >= wait)
                or (lost and now - stat.lostSince >= STAT_LINK_MS) then
                statFinish()
                return
            end
        else
            stat.since = 0
        end
        statSample(now)
        statTexts(now, false)
    else
        -- Vor dem ersten Flug: Zeilen an das anpassen, was es gibt (v-3.8)
        if stat.state == 0 and statMask() ~= stat.mask then
            statRows()
        end
        -- Start: Bedingung muss ohne Unterbruch anstehen. Die alte Auswertung
        -- bleibt bis zur Bestätigung stehen.
        if air then
            if stat.since == 0 then stat.since = now end
            local need = STAT_START_MS
            if cur.drive == DRIVE_NONE then need = STAT_ANT_AIR_MS end
            if now - stat.since >= need then
                stat.since = 0
                statBegin(now)
                statTexts(now, false)       -- Kopfzeile gilt sofort dem neuen Flug
            end
        else
            stat.since = 0
        end
    end
end

local function loop()
    local now = system.getTimeCounter()
    if FOLLOW[cur.drive] then
        updateThrottle()
        if cur.drive == DRIVE_TURB then smoothBar(now) end
    end
    trackAccel()
    if now - st.lastSlow >= SLOW_INTERVAL_MS then
        st.lastSlow = now
        if st.demo then updateDemo(now) end
        updateSlow(now)
        if trans11 then
            if cur.drive ~= DRIVE_NONE then updateDrive() end
            if FOLLOW[cur.drive] then st.shownThr = -1; st.shownAt = -1; updateThrottle() end
            if cur.box then updateBox() end
            if cur.spd then updateSpd() end
            if cur.peak then updatePeak() end
            if cur.log then updateLog(now) end
            if cur.engine then updateEngine() end
            updateAccel()
            updateStatValues()
            updateStats(now)
        end
    end
end

-- ============================================================================
-- ANZEIGE (nur zeichnen, keine Berechnungen ausser der Platzierung)
-- ============================================================================

local function setCol(c)
    lcd.setColor(c[1], c[2], c[3])
end

-- Texthöhen der Systemschriften, pro Bild einmal gelesen
local fh = {mini = 0, normal = 0, bold = 0, big = 0, maxi = 0}

-- Text horizontal zentriert im Bereich x .. x+w
local function drawCentered(x, y, w, text, font)
    lcd.drawText(x + (w - lcd.getTextWidth(font, text)) // 2, y, text, font)
end

-- Text rechtsbündig, rechte Kante bei xr
local function drawRight(xr, y, text, font)
    lcd.drawText(xr - lcd.getTextWidth(font, text), y, text, font)
end

-- ----------------------------------------------------------------------------
-- Ziffern der Flugzeit (Variante Simple): runde Ziffern mit gleichmässiger
-- Strichstärke. Jede Ziffer ist als Umriss gespeichert: Vielecke auf einem
-- Raster von 0 bis 91 in der Höhe, die der Renderer füllt.
-- Aufbau einer Zeichenkette: zwei Zeichen pro Punkt (x, y), jedes Zeichen ist
-- der Rasterwert + 35. Ein Leerzeichen trennt die Vielecke; steht danach ein
-- "!", ist das folgende Vieleck wieder Schrift, sonst ein Loch (Hintergrund).
-- ----------------------------------------------------------------------------
-- Erzeugt mit tools/deck-ziffern.py - nicht von Hand ändern.
local DIGIT = {
    [0] = "#;#e$i%m)s-x2{7}<~A~G}L{QxUsXoZi[d[<Z8Y4U.R*N(K&G$B#>#:#6%2&.)+,(/&3$7 /?0:3562;0A/F1J4M9O>OdMhLkInFpCq?r<q9q6o4m1h/c",
    [1] = ">7>xJxJ)I&G#D#@$,84A",
    [2] = "0<17346290=/A/E0H2N'G$C#?#8$3&0',*(/%3$9 !F1K5N:O@MEKJ%t$v$z%|'~*~U~Ur7rUPXKZF[?Z8X2T,P)L&",
    [3] = "376391=/A/E1H3K6L:L>KAIDGGDHAI8I8UCUGTJSNQQNTJVGXBX=X8W3U0R+N(J%C#=#6%0(+-(3 !?UCVGXJ[L^MbMfLjImGoDq@r<q9p6n3k2i'n+t-w1z7}?~E}I|NyRvUsWnYiYdY^WXTSOOKLFJAI8I8U",
    [4] = "CgCxOxOgUgU[O[O)O'M%K#J#F$D&%^$`$b%d'f)g C[4[CA",
    [5] = "R#0#.$,&+((L)O+Q/R1R6O;N@NEOJSMXO^Od[f[_ZWWPRJLEEB=A6B7/R/ !ObMgJlFoBq<r6p1m-i#o%s)v.z2|7};~@~E}LzQvVqYk[d",
    [6] = "W.R)M&G$@#:$4&.**.(2&6%:$>$d%l1h0c0?1:4663:1>0A/E0I1K3N6 !$c$i&n)s,v0y5|:~?~D}I|NySvVqXmZhZbY]XWUSROMLHIDH>H9H4J0L,P(T&Y$] 0c1^2[4X9U<T?TDUGVIXL]M_NbNfMiJmHoEq@r=r:q5n3l1i0f",
    [7] = "L/3v>z[+[(Z&Y$U#*#*/",
    [8] = "&<&A(F*J-N1Q6S;U?UDUISMQQNTJVFXAX<X7V2T.Q*M'I%D#?#;#6%1'-**.(2&7 2<3863:0?/C0H3K7L<K@HEDH?I:H6E3A !%d%i'n)r,v0z5|9}?~D~I|NyRvUrXmYhYcY^WYUUQQNNIKDJ>I9J4K0N,Q)U&Z%^ 1d2^5Z9W?UEVIYL]McLhImEp@r:q5n2i",
    [9] = "'s,x1{7}>~D}K{PwTsVoXkYgZcZ=Y5M9N>NbMgJkHnDp@q=r9q5p3n0k !Z>Z9X3V/R+N'I%D#?#:$4%/(++(0&4$9$?%D&I(M,R0U5W:Y?YDYIWNURQUNXIZD N>MCLFJIGKDL?M<M9L5I2D1B0?0;18446290<0?/D0G2J4L6M9"
}

local DIGIT_GRID = 91       -- Höhe einer Ziffer im Raster
local DIGIT_INK  = 56       -- Breite einer Ziffer im Raster
local DIGIT_ADV  = 66       -- Schrittweite von Ziffer zu Ziffer
local COLON_ADV  = 31       -- Schrittweite des Doppelpunkts
local DIGIT_DOT  = 12       -- Kantenlänge der Punkte des Doppelpunkts

-- Breite eines Textes aus Ziffern und Doppelpunkten bei der Ziffernhöhe h
local function timeWidth(h, text)
    local u = DIGIT_INK - DIGIT_ADV     -- nach dem letzten Zeichen kein Abstand
    for i = 1, #text do
        if string.byte(text, i) == 58 then
            u = u + COLON_ADV
        else
            u = u + DIGIT_ADV
        end
    end
    return u * h // DIGIT_GRID
end

-- Zeichnet Text aus Ziffern und Doppelpunkten mit der Ziffernhöhe h, linke
-- obere Ecke bei x, y. fg = Schriftfarbe, bg = Hintergrund (für die Löcher).
-- Braucht den Renderer (ren).
local function drawTime(x, y, h, text, fg, bg)
    local k = h / DIGIT_GRID
    for i = 1, #text do
        local c = string.byte(text, i)
        local g = DIGIT[c - 48]
        if c == 58 then
            -- Doppelpunkt: zwei Quadrate in Strichstärke, mittig zwischen
            -- den Ziffern
            local side = math.floor(DIGIT_DOT * k + 0.5)
            local xd = math.floor(x + (COLON_ADV + DIGIT_INK - DIGIT_ADV - DIGIT_DOT) * k / 2 + 0.5)
            setCol(fg)
            lcd.drawFilledRectangle(xd, math.floor(y + 0.3 * h - side / 2 + 0.5), side, side)
            lcd.drawFilledRectangle(xd, math.floor(y + 0.7 * h - side / 2 + 0.5), side, side)
            x = x + COLON_ADV * k
        elseif g then
            -- Vielecke der Reihe nach füllen: Schrift in fg, Löcher in bg
            local j, n, col = 1, #g, fg
            ren:reset()
            while j <= n do
                local a, b = string.byte(g, j, j + 1)
                if a == 32 then
                    setCol(col)
                    ren:renderPolygon()
                    ren:reset()
                    if b == 33 then
                        col = fg
                        j = j + 2
                    else
                        col = bg
                        j = j + 1
                    end
                else
                    ren:addPoint(x + (a - 35) * k, y + (b - 35) * k)
                    j = j + 2
                end
            end
            setCol(col)
            ren:renderPolygon()
            x = x + DIGIT_ADV * k
        end
    end
end

-- ----------------------------------------------------------------------------
-- Kreisbogen-Stück von Stützpunkt i1 bis i2 als dicke Linie.
-- cx, cy = Mittelpunkt, rc = Radius der Bogenmitte, t = Bogenbreite
-- ----------------------------------------------------------------------------
local function drawArcBand(cx, cy, rc, t, i1, i2)
    if i2 <= i1 then return end
    ren:reset()
    for i = i1, i2 do
        ren:addPoint(cx + rc * ARC_COS[i], cy - rc * ARC_SIN[i])
    end
    ren:renderPolyline(t)
end

-- ----------------------------------------------------------------------------
-- Bereich oben links
-- ----------------------------------------------------------------------------

-- Variante Simple (v-4.1): die Dauer des Fluges in eigenen Ziffern (siehe
-- drawTime), darüber klein der Titel und der Zustand ("im Flug" / "am
-- Boden"). Die Zeit läuft von selbst mit der Flugerkennung. Grün = im Flug.
local function topSimple(p, x0, y0, zw, zh)
    -- Ziffernhöhe: TIME_H, kleiner, wenn Höhe oder Breite nicht reichen
    local h = TIME_H
    if h > zh - fh.mini - 16 then h = zh - fh.mini - 16 end
    local w = timeWidth(h, d.fTime)
    if w > zw - 14 then
        h = h * (zw - 14) // w
        w = timeWidth(h, d.fTime)
    end
    local y = y0 + (zh - (fh.mini + 6 + h)) // 2
    if y < y0 then y = y0 end

    -- Titel, daneben der Zustand
    local state = trans11.stGround
    if d.fRun then state = trans11.stAir end
    local wt = lcd.getTextWidth(FONT_MINI, trans11.flightTime)
    local xs = x0 + (zw - (wt + 8 + lcd.getTextWidth(FONT_MINI, state))) // 2
    setCol(p.dim)
    lcd.drawText(xs, y, trans11.flightTime, FONT_MINI)
    local col = p.text
    if d.fRun then
        col = p[1]
        setCol(col)
    end
    lcd.drawText(xs + wt + 8, y, state, FONT_MINI)
    if ren then
        drawTime(x0 + (zw - w) // 2, y + fh.mini + 6, h, d.fTime, col, p.bg)
    else
        -- ohne Renderer: grösste Systemschrift
        setCol(col)
        drawCentered(x0, y + fh.mini + 6, zw, d.fTime, FONT_MAXI)
    end
end

-- Kleines durchgestrichenes Lautsprechersymbol, 15x15, rot hinterlegt
-- (gleich wie in calca-Fuel, calca-Elec und calca-Plus).
local function drawMuteIcon(x, y)
    lcd.setColor(200, 0, 0)
    lcd.drawFilledRectangle(x, y, 15, 15)

    lcd.setColor(255, 255, 255)
    lcd.drawFilledRectangle(x + 3, y + 6, 3, 4)
    for i = 0, 3 do
        lcd.drawFilledRectangle(x + 6 + i, y + 6 - i, 1, 4 + 2 * i)
    end

    lcd.setColor(0, 0, 0)
    lcd.drawLine(x + 2, y + 12, x + 12, y + 2)
    lcd.drawLine(x + 3, y + 12, x + 12, y + 3)
end

-- Markierung des Sicherheitsschalters, 15x15: rot mit S = gesichert,
-- grün mit R = bereit (gleich wie in calca-Fuel).
local function drawSafeFlag(x, y, safe)
    if safe then
        lcd.setColor(255, 0, 0)
    else
        lcd.setColor(0, 255, 0)
    end
    lcd.drawFilledRectangle(x, y, 15, 15)
    lcd.setColor(0, 0, 0)
    if safe then
        lcd.drawText(x + 3, y - 2, "S", FONT_BOLD)
    else
        lcd.drawText(x + 3, y - 2, "R", FONT_BOLD)
    end
end

-- Varianten 2 bis 4: Antrieb als 180-Grad-Instrument, rechts der Lastbalken
local function topDrive(p, x0, y0, zw, zh)
    -- Geometrie: rechts bleibt eine Spalte für den Balken frei. Über dem
    -- Instrument liegen zwei kleine Textzeilen (links drei, die dritte passt
    -- in die freie Ecke neben dem Bogen), darunter eine Textzeile. Radius
    -- durch Breite und Höhe begrenzt, der ganze Block senkrecht zentriert.
    local ga = zw - BAR_COL             -- Breite für das Instrument
    local r = (ga - 8) // 2
    local rMax = zh - fh.normal - 4 - 2 * fh.mini
    if r > rMax then r = rMax end
    local t = r // 6                    -- Breite des Farbbogens
    if t < 6 then t = 6 end
    local cx = x0 + ga // 2
    local yTxt = y0 + (zh - (2 * fh.mini + r + 4 + fh.normal)) // 2
    if yTxt < y0 then yTxt = y0 end     -- oberste kleine Textzeile
    local yArc = yTxt + 2 * fh.mini
    local cy = yArc + r
    local rc = r - t / 2
    local xBar = x0 + zw - 6 - BAR_W    -- Balken am rechten Rand
    local yBar = yTxt + 19 + fh.mini    -- unter Markierungen und Höchstwert
    local hBar = cy - yBar              -- nutzbare Höhe (unten = 0)

    if ren then
        if d.gOk then
            setCol(p[3])
            drawArcBand(cx, cy, rc, t, 0, d.gI1)
            setCol(p[2])
            drawArcBand(cx, cy, rc, t, d.gI1, d.gI2)
            setCol(p[1])
            drawArcBand(cx, cy, rc, t, d.gI2, ARC_STEPS)
        else
            setCol(p.line)
            drawArcBand(cx, cy, rc, t, 0, ARC_STEPS)
        end
    end

    -- Rahmen des Lastbalkens (auch ohne Daten sichtbar)
    setCol(p.line)
    lcd.drawRectangle(xBar, yBar, BAR_W, hBar + 1)

    -- Ohne laufende calca-App nur ein Hinweis
    if not d.gOk then
        setCol(p[2])
        drawCentered(x0, cy - 2 * fh.normal - 2, ga, d.gName, FONT_BOLD)
        drawCentered(x0, cy - fh.normal - 2, ga, trans11.notRunning, FONT_NORMAL)
        return
    end

    -- Zeiger vom Mittelpunkt bis knapp an den Farbbogen
    if ren then
        local rn = r - t - 3
        setCol(p.text)
        ren:reset()
        ren:addPoint(cx, cy)
        ren:addPoint(cx + rn * d.gCos, cy - rn * d.gSin)
        ren:renderPolyline(3)
    end

    -- Prozentzahl auf einem Schild über dem Drehpunkt
    local wp = lcd.getTextWidth(FONT_BIG, d.gPct) + 10
    setCol(p.bg)
    lcd.drawFilledRectangle(cx - wp // 2, cy - fh.big + 3, wp, fh.big)
    setCol(p[d.gLevel] or p.text)
    drawCentered(cx - wp // 2, cy - fh.big + 2, wp, d.gPct, FONT_BIG)

    -- Lastbalken: Füllung von unten. Blau = es fliesst, grau = Antrieb aus
    -- (zeigt dann, was bei dieser Drosselstellung fliessen würde).
    local hFill = (hBar - 1) * d.gBar // 1000
    if hFill > 0 then
        if d.gOff then
            setCol(p.barOff)
        else
            setCol(p.bar)
        end
        lcd.drawFilledRectangle(xBar + 1, cy - hFill, BAR_W - 2, hFill)
    end

    -- Kleine Texte links: Zeile 1 bis 3 am linken Rand
    setCol(p.dim)
    lcd.drawText(x0 + 3, yTxt, d.gTL, FONT_MINI)
    lcd.drawText(x0 + 3, yTxt + fh.mini, d.gL2, FONT_MINI)
    -- Mitte der zweiten Zeile: mittig über dem Bogen, aber immer rechts vom
    -- Text am linken Rand
    if d.gMid ~= "" then
        local xMid = x0 + (ga - lcd.getTextWidth(FONT_MINI, d.gMid)) // 2
        local xMin = x0 + 3 + lcd.getTextWidth(FONT_MINI, d.gL2) + 6
        if xMid < xMin then xMid = xMin end
        lcd.drawText(xMid, yTxt + fh.mini, d.gMid, FONT_MINI)
    end
    if d.gCount then setCol(p[2]) end
    lcd.drawText(x0 + 3, yTxt + 2 * fh.mini, d.gL3, FONT_MINI)

    -- Plus: Spannungsbalken am linken Rand unter der Spannung. Er steht in
    -- der freien Ecke neben dem Bogen und reicht nur so weit hinunter, wie
    -- der Bogen Platz lässt. Füllung von unten in der Farbe des Zustands,
    -- ein Querstrich zeigt die Alarmschwelle.
    if d.gVShow then
        local xV = x0 + 3
        local yV = yArc + 2
        local dx = cx - (xV + VBAR_W + 2)
        local yEnd = cy
        if dx < r then yEnd = cy - math.floor(math.sqrt(r * r - dx * dx)) - 2 end
        local hV = yEnd - yV
        if hV >= 10 then
            setCol(p.line)
            lcd.drawRectangle(xV, yV, VBAR_W, hV + 1)
            local hF = (hV - 1) * d.gVFill // 1000
            -- mit gültiger Spannung bleibt immer ein Rest sichtbar, damit
            -- die Farbe auch unter dem Skalenanfang zu sehen ist
            if d.gVLvl > 0 and hF < 2 then hF = 2 end
            if hF > 0 then
                setCol(p[d.gVLvl] or p.bar)
                lcd.drawFilledRectangle(xV + 1, yEnd - hF, VBAR_W - 2, hF)
            end
            if d.gVMark >= 0 then
                local ym = yEnd - (hV - 1) * d.gVMark // 1000
                setCol(p.text)
                lcd.drawLine(xV, ym, xV + VBAR_W - 1, ym)
            end
        end
    end

    -- Kleine Texte rechts: Inhalt/Kapazität, über dem Balken dessen
    -- Beschriftung (Fuel: Höchstwert; Elec/Plus: Strom der Drosselstellung),
    -- links neben dem Balken die Drosselstellung
    setCol(p.dim)
    drawRight(x0 + zw - 50, yTxt, d.gTR, FONT_MINI)
    -- mittig über dem Balken, breite Werte bleiben links vom Rand des Bereichs
    local wMax = lcd.getTextWidth(FONT_MINI, d.gBarMax)
    local xMax = xBar + (BAR_W - wMax) // 2
    if xMax + wMax > x0 + zw - 3 then xMax = x0 + zw - 3 - wMax end
    lcd.drawText(xMax, yTxt + 18, d.gBarMax, FONT_MINI)
    if d.gFollow then
        -- Drosselstellung auf der Höhe der Oberkante der Füllung, bei der
        -- Turbine direkt darunter der Fuel Flow. Oben am Balkenrand begrenzt,
        -- unten so, dass alles über der Wertezeile bleibt.
        local yLab = cy - hFill - fh.mini
        local yLow = cy - fh.mini
        if d.gFlow ~= "" then yLow = cy - 2 * fh.mini + 2 end
        if yLab > yLow then yLab = yLow end
        if yLab < yBar then yLab = yBar end
        drawRight(xBar - 3, yLab, d.gThr, FONT_MINI)
        setCol(p.text)
        drawRight(xBar - 3, yLab + fh.mini - 1, d.gFlow, FONT_MINI)
        setCol(p.dim)
    else
        drawRight(xBar - 3, yBar + 1, d.gThr, FONT_MINI)
    end

    -- Markierungen rechts oben neben dem Inhalt, feste Plätze von rechts:
    -- S/R, Stumm-Symbol, M
    if d.gSafe > 0 then
        drawSafeFlag(x0 + zw - 17, yTxt + 2, d.gSafe == 1)
    end
    if d.gSilent then
        drawMuteIcon(x0 + zw - 35, yTxt + 2)
    end
    if d.gMulti then
        setCol(p.multi)
        lcd.drawText(x0 + zw - 46, yTxt + 1, "M", FONT_MINI)
    end

    -- Werte unten: links der Verbrauch, rechts unter dem Balken der Istwert
    if d.gFollow then
        -- Kleines Label, Wert in normaler Schrift, Einheit klein.
        -- Links REM (Rest), rechts FLOW (Fuel Flow bzw. Strom), rechtsbündig.
        local yv = cy + 4
        local ym = yv + fh.normal - fh.mini - 1
        local x = x0 + 3
        setCol(p.dim)
        lcd.drawText(x, ym, "REM", FONT_MINI)
        x = x + lcd.getTextWidth(FONT_MINI, "REM") + 2
        setCol(p.text)
        lcd.drawText(x, yv, d.gValL, FONT_NORMAL)
        x = x + lcd.getTextWidth(FONT_NORMAL, d.gValL) + 2
        setCol(p.dim)
        lcd.drawText(x, ym, d.gUnitL, FONT_MINI)

        x = x0 + zw - 3 - lcd.getTextWidth(FONT_MINI, d.gUnitR)
        lcd.drawText(x, ym, d.gUnitR, FONT_MINI)
        x = x - 2 - lcd.getTextWidth(FONT_NORMAL, d.gValR)
        setCol(p.text)
        lcd.drawText(x, yv, d.gValR, FONT_NORMAL)
        setCol(p.dim)
        drawRight(x - 2, ym, "FLOW", FONT_MINI)
    else
        setCol(p.text)
        lcd.drawText(x0 + 4, cy + 4, d.gBL, FONT_NORMAL)
        drawRight(x0 + zw - 4, cy + 4, d.gBR, FONT_NORMAL)
    end
end

-- ----------------------------------------------------------------------------
-- Bereich oben rechts: Modellname, darunter die Stromversorgung der
-- Empfangsanlage
-- ----------------------------------------------------------------------------

-- Modellname zentriert, bei langen Namen in kleinerer Schrift. Passt er auch
-- in der kleinsten Schrift nicht, beginnt er links und läuft rechts aus dem
-- Bild, statt ins Instrument hineinzuragen.
local function drawName(x, y, w, text)
    local font = FONT_BOLD
    if lcd.getTextWidth(font, text) > w - 4 then font = FONT_NORMAL end
    if lcd.getTextWidth(font, text) > w - 4 then font = FONT_MINI end
    if lcd.getTextWidth(font, text) > w - 4 then
        lcd.drawText(x + 2, y, text, font)
    else
        drawCentered(x, y, w, text, font)
    end
end

local function topSupply(p, x0, y0, zw, zh)
    local y = y0 + (zh - (fh.mini + fh.maxi + fh.normal)) // 2
    if y < y0 then y = y0 end
    if d.demo then
        setCol(p[2])
    else
        setCol(p.dim)
    end
    drawCentered(x0, y, zw, d.rxTitle, FONT_MINI)
    setCol(p.text)
    drawCentered(x0, y + fh.mini, zw, d.rxVolt, FONT_MAXI)
    drawCentered(x0, y + fh.mini + fh.maxi, zw, d.rxMin, FONT_NORMAL)
end

-- Kleines Label und Wert in der Schrift font (Zeilenhöhe hf), als Gruppe
-- zentriert im Bereich x .. x+w. Das Label steht unten bündig zum Wert.
local function drawLabelled(p, x, y, w, label, value, font, hf)
    local wl = lcd.getTextWidth(FONT_MINI, label)
    local xs = x + (w - (wl + 3 + lcd.getTextWidth(font, value))) // 2
    if xs < x + 1 then xs = x + 1 end       -- nie links aus dem Bereich
    setCol(p.dim)
    lcd.drawText(xs, y + hf - fh.mini - 1, label, FONT_MINI)
    setCol(p.text)
    lcd.drawText(xs + wl + 3, y, value, font)
end

-- ----------------------------------------------------------------------------
-- Engine: Temperaturen mit den Höchstwerten des Fluges (v-4.0).
--   drei oder vier: zwei Zeilen mit je zwei Werten; der Höchstwert steht
--                   klein über der oberen und unter der unteren Zeile
--   eine oder zwei: eine Zeile, der Höchstwert klein darunter
-- Vor jedem Wert steht klein sein Label (labels: "T1" oder nur die Nummer).
-- Die Zeilen stehen enger als die Zeilenhöhen der Schriften: Gemessen im
-- Emulator sind die Ziffern der normalen Schrift (18 hoch) in den Zeilen
-- 5 bis 15, jene der kleinen (12 hoch) in den Zeilen 3 bis 9; der Rest ist
-- leer. g = zusätzlicher Abstand zwischen den Zeilen (0 = so eng es geht).
-- ----------------------------------------------------------------------------

-- Höhe des Blocks, den drawTempsMax braucht
local function tempsHeight(g)
    if d.eN > 2 then return 2 * fh.mini + 2 * fh.normal - 11 + 3 * g end
    return fh.mini + fh.normal - 3 + g
end

local function drawTempsMax(p, x, y, w, g, labels)
    local half = w // 2
    -- Passt ein Wert mit Einheit nicht in seine Hälfte, stehen alle ohne
    -- Einheit da.
    local vals = d.eT
    for i = 1, d.eN do
        if lcd.getTextWidth(FONT_MINI, labels[i]) + 3 + lcd.getTextWidth(FONT_NORMAL, d.eT[i]) > half - 3 then
            vals = d.eTs
        end
    end
    local yRow = y
    if d.eN > 2 then yRow = y + fh.mini - 4 + g end
    for i = 1, d.eN do
        local xc, wc = x, half
        if d.eN == 1 then
            wc = w
        elseif i % 2 == 0 then
            xc, wc = x + half, w - half
        end
        local yr = yRow
        if i > 2 then yr = yRow + fh.normal - 4 + g end
        local wl = lcd.getTextWidth(FONT_MINI, labels[i])
        local wv = lcd.getTextWidth(FONT_NORMAL, vals[i])
        local xs = xc + (wc - (wl + 3 + wv)) // 2
        if xs < xc + 1 then xs = xc + 1 end     -- nie links aus dem Bereich
        setCol(p.dim)
        lcd.drawText(xs, yr + fh.normal - fh.mini - 1, labels[i], FONT_MINI)
        -- Höchstwert in der Mitte über bzw. unter seinem Wert
        local m = d.eTM[i]
        if m ~= "" then
            local ym = yr + fh.normal - 3 + g
            if d.eN > 2 and i <= 2 then ym = y end
            local wm = lcd.getTextWidth(FONT_MINI, m)
            local xm = xs + wl + 3 + (wv - wm) // 2
            if xm + wm > xc + wc - 1 then xm = xc + wc - 1 - wm end
            if xm < xc + 1 then xm = xc + 1 end
            lcd.drawText(xm, ym, m, FONT_MINI)
        end
        setCol(p.text)
        lcd.drawText(xs + wl + 3, yr, vals[i], FONT_NORMAL)
    end
end

-- ----------------------------------------------------------------------------
-- Bereich oben rechts bei Varianten mit Engine ohne Box: oben die
-- Empfängerspannung (kleiner als sonst), darunter Drehzahl und Temperaturen
-- aus der Telemetrie, je mit dem Höchstwert des Fluges (v-4.0). Je nach
-- Platz in drei Dichten:
--   hoch (DS/DC-24 II):  Drehzahl in der grössten Schrift, Label darüber
--   mittel:              Drehzahl in der zweitgrössten Schrift, Label davor
--   dicht (DS/DC-24 mit drei oder vier Temperaturen): zusätzlich rückt die
--                        Empfängerspannung in eine Zeile zusammen, ohne Titel
-- Der Höchstwert der Drehzahl steht klein neben "RPM" (hoch) bzw. hinter
-- der Drehzahl (mittel und dicht).
-- ----------------------------------------------------------------------------
local function topEngine(p, x0, y0, zw, zh)
    -- Unter dem letzten Höchstwert sind zwei Zeilen der kleinen Schrift
    -- leer; sie zählen nicht zum Platzbedarf.
    local hT, gT = tempsHeight(0) - 2, 0
    -- mittel und dicht: die Temperaturen rücken in den leeren Teil unter
    -- den Ziffern der Drehzahl
    local hRx, gap, hRpm = fh.mini + fh.big, 4, fh.big - 3
    local tall, dense = false, false
    if zh >= hRx + 8 + fh.mini + fh.maxi + tempsHeight(3) then
        tall, gap, hRpm, gT = true, 8, fh.mini + fh.maxi, 3
        hT = tempsHeight(3)
    elseif zh < hRx + gap + hRpm + hT then
        dense, hRx, gap, hRpm = true, fh.bold - 2, 2, fh.big - 5
    end
    local y = y0 + (zh - (hRx + gap + hRpm + hT)) // 2
    if y < y0 then y = y0 end

    -- Empfänger
    if dense then
        -- eine Zeile: Spannung, dahinter klein das Minimum (zwei Zeilen
        -- höher angesetzt: über den Ziffern ist die Schrift leer)
        local wv = lcd.getTextWidth(FONT_BOLD, d.rxVolt)
        local xs = x0 + (zw - (wv + 6 + lcd.getTextWidth(FONT_MINI, d.rxMin))) // 2
        setCol(p.text)
        lcd.drawText(xs, y - 2, d.rxVolt, FONT_BOLD)
        setCol(p.dim)
        lcd.drawText(xs + wv + 6, y - 2 + fh.bold - fh.mini - 1, d.rxMin, FONT_MINI)
    else
        -- Titel, Spannung, rechts daneben das Minimum auf zwei Zeilen
        if d.demo then
            setCol(p[2])
        else
            setCol(p.dim)
        end
        drawCentered(x0, y, zw, d.rxTitle, FONT_MINI)
        local wMin = 46
        local yv = y + fh.mini
        setCol(p.text)
        drawCentered(x0, yv, zw - wMin, d.rxVolt, FONT_BIG)
        if d.rxMinV ~= "" then
            setCol(p.dim)
            drawCentered(x0 + zw - wMin, yv, wMin, "min", FONT_MINI)
            setCol(p.text)
            drawCentered(x0 + zw - wMin, yv + fh.mini - 1, wMin, d.rxMinV, FONT_MINI)
        end
    end
    y = y + hRx
    setCol(p.line)
    lcd.drawLine(x0 + 4, y + gap // 2, x0 + zw - 5, y + gap // 2)
    y = y + gap

    -- Drehzahl, daneben klein der Höchstwert des Fluges
    local wl = lcd.getTextWidth(FONT_MINI, "RPM")
    local max, wm = d.eRpmMax, 0
    if max ~= "" then wm = 6 + lcd.getTextWidth(FONT_MINI, max) end
    if tall then
        local xs = x0 + (zw - (wl + wm)) // 2
        setCol(p.dim)
        lcd.drawText(xs, y, "RPM", FONT_MINI)
        lcd.drawText(xs + wl + 6, y, max, FONT_MINI)
        setCol(p.text)
        drawCentered(x0, y + fh.mini, zw, d.eRpm, FONT_MAXI)
    else
        local wv = lcd.getTextWidth(FONT_BIG, d.eRpm)
        if wm > 0 and wl + 3 + wv + wm > zw - 2 then
            max = d.eRpmMaxS                -- eng: nur die Zahl
            wm = 6 + lcd.getTextWidth(FONT_MINI, max)
        end
        local xs = x0 + (zw - (wl + 3 + wv + wm)) // 2
        if xs < x0 + 1 then xs = x0 + 1 end
        -- Label und Höchstwert auf halber Höhe der Ziffern (unten bündig
        -- kämen sie den Höchstwerten der Temperaturen zu nahe)
        local yl = y + (fh.big - fh.mini) // 2
        setCol(p.dim)
        lcd.drawText(xs, yl, "RPM", FONT_MINI)
        lcd.drawText(xs + wl + 3 + wv + 6, yl, max, FONT_MINI)
        setCol(p.text)
        lcd.drawText(xs + wl + 3, y, d.eRpm, FONT_BIG)
    end
    y = y + hRpm

    -- Temperaturen mit ihren Höchstwerten
    drawTempsMax(p, x0, y, zw, gT, d.eL)
end

-- ----------------------------------------------------------------------------
-- Bereich oben rechts bei Varianten mit Box: Stromversorgung aus calca-Box.
-- Zwei stehende Akkus nebeneinander, die Werte aussen daneben, darunter der
-- Strombalken - Aufbau wie im Fenster von calca-Box.
-- ----------------------------------------------------------------------------

-- Stehendes Akkusymbol: oben der Pol, Füllung von unten in Promille
local function drawBattery(p, x, y, bw, bh, fill, level)
    setCol(p.text)
    lcd.drawFilledRectangle(x + bw // 2 - 3, y, 6, 3)
    lcd.drawRectangle(x, y + 3, bw, bh - 3)
    local hf = (bh - 5) * fill // 1000
    if hf > 0 then
        setCol(p[level] or p.dim)
        lcd.drawFilledRectangle(x + 1, y + bh - 1 - hf, bw - 2, hf)
    end
end

local function topBox(p, x0, y0, zw, zh)
    if not d.bOk then
        setCol(p[2])
        drawCentered(x0, y0 + zh // 2 - fh.normal, zw, "calca-Box", FONT_BOLD)
        drawCentered(x0, y0 + zh // 2, zw, trans11.notRunning, FONT_NORMAL)
        return
    end

    -- Höhen: vier Textzeilen neben den Akkus, darunter Balkenzeile und
    -- Schlusszeile. Das Ganze senkrecht zentriert.
    local hBlock = 2 * fh.mini + fh.normal + fh.bold
    local y = y0 + (zh - (hBlock + 2 + 2 * fh.mini)) // 2
    if y < y0 then y = y0 end
    local bw = 16
    local xA = x0 + (zw - (2 * bw + 8)) // 2
    local xB = xA + bw + 8
    local xl = xA - 3                   -- rechte Kante der Texte von Akku A
    local xr = xB + bw + 3              -- linke Kante der Texte von Akku B

    drawBattery(p, xA, y + 1, bw, hBlock - 3, d.bFillA, d.bLvlA)
    drawBattery(p, xB, y + 1, bw, hBlock - 3, d.bFillB, d.bLvlB)

    -- Zeile 1: Akkutyp und Zellenzahl
    setCol(p.dim)
    drawRight(xl, y, d.bTypeA, FONT_MINI)
    lcd.drawText(xr, y, d.bTypeB, FONT_MINI)
    -- Zeile 2: Gesamtspannung, Zeile 3: Spannung pro Zelle
    setCol(p.text)
    drawRight(xl, y + fh.mini, d.bVoltA, FONT_MINI)
    lcd.drawText(xr, y + fh.mini, d.bVoltB, FONT_MINI)
    drawRight(xl, y + 2 * fh.mini, d.bCellA, FONT_NORMAL)
    lcd.drawText(xr, y + 2 * fh.mini, d.bCellB, FONT_NORMAL)
    -- Zeile 4: Prozent in der Farbe der Stufe
    setCol(p[d.bLvlA] or p.text)
    drawRight(xl, y + 2 * fh.mini + fh.normal, d.bPctA, FONT_BOLD)
    setCol(p[d.bLvlB] or p.text)
    lcd.drawText(xr, y + 2 * fh.mini + fh.normal, d.bPctB, FONT_BOLD)

    -- Balkenzeile: Strom A, Balken für den Gesamtstrom, Strom B mit Skala
    local yRow = y + hBlock + 2
    local wb = 46
    local xb = x0 + (zw - wb) // 2
    setCol(p.text)
    lcd.drawRectangle(xb, yRow + 2, wb, 8)
    drawRight(xb - 2, yRow, d.bCurA, FONT_MINI)
    lcd.drawText(xb + wb + 2, yRow, d.bCurB, FONT_MINI)
    local wf = (wb - 2) * d.bBar // 1000
    if wf > 0 then
        if d.bBarLvl == 2 then
            setCol(p[3])
        elseif d.bBarLvl == 1 then
            setCol(p[2])
        else
            setCol(p.bar)
        end
        lcd.drawFilledRectangle(xb + 1, yRow + 3, wf, 6)
    end

    -- Schlusszeile: Alarm-Flag links, Gesamtstrom Mitte, Maximum rechts
    local yLast = yRow + fh.mini
    setCol(p.text)
    drawCentered(x0, yLast, zw, d.bTotal, FONT_MINI)
    setCol(p.dim)
    drawRight(x0 + zw - 2, yLast, d.bMax, FONT_MINI)
    if d.bFlag ~= "" then
        lcd.setColor(64, 64, 64)
        lcd.drawFilledRectangle(x0 + 1, yLast + 1, lcd.getTextWidth(FONT_MINI, d.bFlag) + 6, fh.mini - 1)
        lcd.setColor(255, 0, 255)
        lcd.drawText(x0 + 4, yLast, d.bFlag, FONT_MINI)
    end
end

-- ----------------------------------------------------------------------------
-- Bereich unten: ein Feld mit Titel, grossem Wert und kleiner Zusatzzeile
-- ----------------------------------------------------------------------------
local function drawCell(p, x, y, w, title, value, sub, level)
    setCol(p.dim)
    drawCentered(x, y, w, title, FONT_MINI)
    setCol(p[level] or p.text)
    drawCentered(x, y + fh.mini, w, value, FONT_BIG)
    setCol(p.text)
    drawCentered(x, y + fh.mini + fh.big, w, sub, FONT_MINI)
end

-- Logger (calca-Log): aufgebaut wie drawCell, aber die Zusatzzeile trägt die
-- Farbe des Zustands der Aufzeichnung (grün = REC, orange = nicht armiert,
-- rot = Fehler). Die Temperatur selbst bleibt neutral.
local function drawLog(p, x, y, w)
    setCol(p.dim)
    drawCentered(x, y, w, d.lTitle, FONT_MINI)
    setCol(p[d.lLvl] or p.text)
    drawCentered(x, y + fh.mini, w, d.lVal, FONT_BIG)
    setCol(p[d.lSubLvl] or p.text)
    drawCentered(x, y + fh.mini + fh.big, w, d.lSub, FONT_MINI)
end

-- Höhe aus calca-Peak: am linken Rand untereinander die Markierungen Alt, Var
-- und DR (Farben wie in calca-Peak), rechts daneben Titel, Höhe und
-- Vario/Flugmodus. Nur Platzierung, alle Werte stehen in d.
local function drawPeakFlag(p, x, y, w, h, text, level)
    if level > 0 then
        setCol(p[level])
        lcd.drawFilledRectangle(x, y, w, h)
        setCol(p.bg)
    else
        setCol(p.dim)
    end
    drawCentered(x, y + (h - fh.mini) // 2, w, text, FONT_MINI)
end

local function drawPeak(p, x, y, w)
    if not d.pFlags then
        drawCell(p, x, y, w, d.pTitle, d.pVal, d.pSub, d.pLvl)
        return
    end
    local hCell = 2 * fh.mini + fh.big
    local h = (hCell - 4) // 3
    local y1 = y + 1 + (hCell - 3 * h - 4) // 2
    local lvlDr = 0
    if d.pDr >= 3 then
        lvlDr = 3
    elseif d.pDr == 2 then
        lvlDr = 2
    elseif d.pDr == 1 then
        lvlDr = 1
    end
    drawPeakFlag(p, x + 2, y1, PEAK_FLAG_W, h, "Alt", d.pAlt and 1 or 3)
    drawPeakFlag(p, x + 2, y1 + h + 2, PEAK_FLAG_W, h, "Var", d.pVar and 1 or 3)
    drawPeakFlag(p, x + 2, y1 + 2 * (h + 2), PEAK_FLAG_W, h, "DR", lvlDr)
    -- Rest des Feldes rechts der Markierungen
    local xr = x + PEAK_FLAG_W + 3
    local wRest = w - PEAK_FLAG_W - 3
    local sub = d.pSub
    if lcd.getTextWidth(FONT_MINI, sub) > wRest - 2 then sub = d.pSubS end
    drawCell(p, xr, y, wRest, d.pTitle, d.pVal, sub, d.pLvl)
end

-- ----------------------------------------------------------------------------
-- Bereich oben rechts bei "Segler: Peak" (v-4.4, ohne Box): oben die
-- Empfängerspannung (kleiner als sonst), darunter gross die Höhe aus
-- calca-Peak:
--   Titelzeile   "Höhe", rechts die grösste Höhe des Fluges ("max 312 m")
--   Höhe         gross
--   Vario        mit dem Flugmodus dahinter
--   Markierungen Alt, Var und DR nebeneinander (Farben wie in calca-Peak)
-- Je nach Platz: hoch (DS/DC-24 II) mit der Höhe in der grössten Schrift,
-- sonst (DS/DC-24) rückt die Empfängerspannung in eine Zeile zusammen.
-- Läuft calca-Peak nicht, stehen der Name der App und ein Hinweis da.
-- ----------------------------------------------------------------------------
local function topVario(p, x0, y0, zw, zh)
    local hFlag = fh.mini + 2
    local hRx, gap = fh.bold - 2, 2
    local fontA, hA, fontV, hV = FONT_BIG, fh.big, FONT_NORMAL, fh.normal
    local tall = false
    if zh >= fh.mini + fh.big + 8 + fh.mini + fh.maxi + fh.big + 4 + hFlag then
        tall = true
        hRx, gap = fh.mini + fh.big, 8
        fontA, hA, fontV, hV = FONT_MAXI, fh.maxi, FONT_BIG, fh.big
    end
    local hBlock = fh.mini + hA + hV + hFlag
    if tall then hBlock = hBlock + 4 end
    local y = y0 + (zh - (hRx + gap + hBlock)) // 2
    if y < y0 then y = y0 end

    -- Empfänger
    if tall then
        -- Titel, Spannung, rechts daneben das Minimum auf zwei Zeilen
        if d.demo then
            setCol(p[2])
        else
            setCol(p.dim)
        end
        drawCentered(x0, y, zw, d.rxTitle, FONT_MINI)
        local wMin = 46
        local yv = y + fh.mini
        setCol(p.text)
        drawCentered(x0, yv, zw - wMin, d.rxVolt, FONT_BIG)
        if d.rxMinV ~= "" then
            setCol(p.dim)
            drawCentered(x0 + zw - wMin, yv, wMin, "min", FONT_MINI)
            setCol(p.text)
            drawCentered(x0 + zw - wMin, yv + fh.mini - 1, wMin, d.rxMinV, FONT_MINI)
        end
    else
        -- eine Zeile: Spannung, dahinter klein das Minimum (zwei Zeilen
        -- höher angesetzt: über den Ziffern ist die Schrift leer)
        local wv = lcd.getTextWidth(FONT_BOLD, d.rxVolt)
        local xs = x0 + (zw - (wv + 6 + lcd.getTextWidth(FONT_MINI, d.rxMin))) // 2
        setCol(p.text)
        lcd.drawText(xs, y - 2, d.rxVolt, FONT_BOLD)
        setCol(p.dim)
        lcd.drawText(xs + wv + 6, y - 2 + fh.bold - fh.mini - 1, d.rxMin, FONT_MINI)
    end
    y = y + hRx
    setCol(p.line)
    lcd.drawLine(x0 + 4, y + gap // 2, x0 + zw - 5, y + gap // 2)
    y = y + gap

    -- Titelzeile: Titel links und die grösste Höhe rechts, ohne sie der
    -- Titel in der Mitte
    setCol(p.dim)
    if d.pMax ~= "" and d.pFlags then
        lcd.drawText(x0 + 4, y, d.pTitle, FONT_MINI)
        drawRight(x0 + zw - 4, y, d.pMax, FONT_MINI)
    else
        drawCentered(x0, y, zw, d.pTitle, FONT_MINI)
    end
    y = y + fh.mini

    -- Höhe
    setCol(p[d.pLvl] or p.text)
    drawCentered(x0, y, zw, d.pVal, fontA)
    y = y + hA

    if not d.pFlags then
        -- calca-Peak läuft nicht: Hinweis statt Vario und Markierungen
        setCol(p.text)
        drawCentered(x0, y, zw, d.pSub, FONT_MINI)
        return
    end

    -- Vario, dahinter klein der Flugmodus
    local wv = lcd.getTextWidth(fontV, d.pSubS)
    local wm = 0
    if d.pMode ~= "" then wm = 6 + lcd.getTextWidth(FONT_MINI, d.pMode) end
    if wv + wm > zw - 4 then wm = 0 end     -- zu breit: ohne Flugmodus
    local xs = x0 + (zw - (wv + wm)) // 2
    if xs < x0 + 1 then xs = x0 + 1 end
    setCol(p.text)
    lcd.drawText(xs, y, d.pSubS, fontV)
    if wm > 0 then
        setCol(p.dim)
        lcd.drawText(xs + wv + 6, y + (hV - fh.mini) // 2, d.pMode, FONT_MINI)
    end
    y = y + hV
    if tall then y = y + 4 end

    -- Markierungen nebeneinander
    local lvlDr = 0
    if d.pDr >= 3 then
        lvlDr = 3
    elseif d.pDr == 2 then
        lvlDr = 2
    elseif d.pDr == 1 then
        lvlDr = 1
    end
    local wf = PEAK_FLAG_W + 6
    local xf = x0 + (zw - (3 * wf + 12)) // 2
    drawPeakFlag(p, xf, y, wf, hFlag, "Alt", d.pAlt and 1 or 3)
    drawPeakFlag(p, xf + wf + 6, y, wf, hFlag, "Var", d.pVar and 1 or 3)
    drawPeakFlag(p, xf + 2 * (wf + 6), y, wf, hFlag, "DR", lvlDr)
end

-- Feld Signal: Titel, die Antennenwerte, darunter klein die Q-Werte in der
-- Farbe des schwächeren. big = true (Simple): die zwei Antennenwerte von
-- Empfänger 1 in grosser Schrift; sonst alle Antennenwerte in einer Zeile.
local function drawSignal(p, x, y, w, big)
    setCol(p.dim)
    drawCentered(x, y, w, trans11.signal, FONT_MINI)
    setCol(p.text)
    local yq = y + fh.mini + fh.normal
    if big then
        drawCentered(x, y + fh.mini, w, d.rxAnt, FONT_BIG)
        yq = y + fh.mini + fh.big
    else
        drawCentered(x, y + fh.mini, w, d.rxAntAll, FONT_NORMAL)
    end
    setCol(p[d.qLevel] or p.text)
    drawCentered(x, yq, w, d.rxQAll, FONT_MINI)
end

-- Engine unten rechts: die Temperaturen mit den Höchstwerten des Fluges.
-- x, y = linke obere Ecke des Feldes.
--   eine oder zwei: Titel ("Temp 1"), Wert, darunter klein der Höchstwert
--   drei oder vier: zwei Zeilen mit je zwei Werten, ohne Titel; vor jedem
--                   Wert klein die Nummer des Zylinders (Reihenfolge wie
--                   beim Lesen: 1 2 / 3 4), der Höchstwert klein über der
--                   oberen und unter der unteren Zeile (siehe drawTempsMax;
--                   g = zusätzlicher Zeilenabstand). Der Block beginnt zwei
--                   Zeilen über dem Feld, im leeren Teil der kleinen Schrift.
local function drawTemps(p, x, y, w, g)
    if d.eN > 2 then
        drawTempsMax(p, x, y - 2, w, g, d.eS)
        return
    end
    local half = w // 2
    local yv = y + 2 + fh.mini
    local ym = yv + fh.normal
    for i = 1, d.eN do
        local xc, wc = x, half
        if d.eN == 1 then
            wc = w
        elseif i == 2 then
            xc, wc = x + half, w - half
        end
        setCol(p.dim)
        drawCentered(xc, y + 2, wc, d.eH[i], FONT_MINI)
        drawCentered(xc, ym, wc, d.eTM[i], FONT_MINI)
        setCol(p.text)
        drawCentered(xc, yv, wc, d.eT[i], FONT_NORMAL)
    end
end

local function printTelemetry(width, height)
    local p = PALETTE[cfg.bgWhite] or PALETTE[0]
    setCol(p.bg)
    lcd.drawFilledRectangle(0, 0, width, height)

    -- DS/DC-24 II: unten verdeckten Teil nicht benutzen
    local tall = false
    if height > TALL_LIMIT then
        height = height - TALL_HIDDEN
        tall = true
    end

    fh.mini   = lcd.getTextHeight(FONT_MINI)
    fh.normal = lcd.getTextHeight(FONT_NORMAL)
    fh.bold   = lcd.getTextHeight(FONT_BOLD)
    fh.big    = lcd.getTextHeight(FONT_BIG)
    fh.maxi   = lcd.getTextHeight(FONT_MAXI)

    -- Aufteilung: unten ein Streifen, oben links etwas mehr als die Hälfte
    local hBot = fh.mini + fh.big + fh.mini
    -- v-4.0: Engine mit Box und drei oder vier Temperaturen: Auf dem
    -- DS/DC-24 II ist der Streifen unten höher (die Trennlinie rückt nach
    -- oben), damit die Höchstwerte über und unter den Temperaturen locker
    -- Platz haben. dyB = so viel höher, gT = Zeilenabstand im Block.
    local dyB, gT = 0, 0
    if tall and cur.engine and cur.box and d.eN > 2 then
        gT = 3
        dyB = tempsHeight(gT) - 1 - hBot
        if dyB < 0 then dyB = 0 end
        hBot = hBot + dyB
    end
    local yBot = height - hBot - 1
    local zh = yBot - 4                 -- Höhe der oberen Bereiche
    local zw = width * 57 // 100        -- Breite des Bereichs oben links
    local cw = width // 3

    setCol(p.line)
    lcd.drawLine(0, yBot - 3, width - 1, yBot - 3)
    lcd.drawLine(zw, 2, zw, yBot - 6)
    lcd.drawLine(cw, yBot, cw, height - 3)
    lcd.drawLine(2 * cw, yBot, 2 * cw, height - 3)

    -- Oben links: Antrieb bzw. Flugzeit, oben rechts: Empfangsanlage
    if cur.drive == DRIVE_NONE then
        topSimple(p, 0, 0, zw, zh)
    else
        topDrive(p, 0, 0, zw, zh)
    end

    -- Oben rechts: Modellname, Trennlinie, Empfangsanlage
    local yName = fh.bold + 3
    setCol(p.text)
    drawName(zw + 1, 1, width - zw - 1, d.model)
    setCol(p.line)
    lcd.drawLine(zw, yName, width - 1, yName)
    if cur.box then
        topBox(p, zw + 1, yName + 1, width - zw - 1, zh - yName - 1)
    elseif cur.engine then
        topEngine(p, zw + 1, yName + 1, width - zw - 1, zh - yName - 1)
    elseif cur.peak and cur.glider then
        topVario(p, zw + 1, yName + 1, width - zw - 1, zh - yName - 1)
    else
        topSupply(p, zw + 1, yName + 1, width - zw - 1, zh - yName - 1)
    end

    -- Unten: Diverses
    local wr = width - 2 * cw
    if cur.drive == DRIVE_NONE and not cur.box then
        -- Simple und Segler ohne Box: Signal gross, Modellzeit, Senderakku
        -- (die Flugzeit steht oben links, die Höhe von "Segler: Peak" oben
        -- rechts)
        drawSignal(p, 0, yBot, cw, true)
        drawCell(p, cw, yBot, cw, trans11.modelTime, d.mtVal, trans11.atPowerOn, 0)
        if d.aCell == 3 then
            drawCell(p, 2 * cw, yBot, wr, d.aTitle, d.aVal, d.aSub, 0)
        else
            drawCell(p, 2 * cw, yBot, wr, trans11.transmitter, d.txPct, d.txVolt, d.txLevel)
        end
        return
    end

    -- Alle anderen: links immer das Signal in kleiner Schrift, rechts davon,
    -- was die Variante nennt.
    drawSignal(p, 0, yBot + 2 + dyB // 2, cw, false)
    if cur.engine and cur.box then
        -- Engine mit Box (ohne Box steht Engine oben rechts): Drehzahl in
        -- der Mitte, darunter klein der Höchstwert des Fluges (v-4.0);
        -- Temperaturen rechts
        local yc = yBot + dyB // 2
        drawCell(p, cw, yc, cw, "RPM", d.eRpm, "", 0)
        setCol(p.dim)
        drawCentered(cw, yc + fh.mini + fh.big, cw, d.eRpmMax, FONT_MINI)
        drawTemps(p, 2 * cw, yBot, wr, gT)
        return
    end
    -- Mitte: Geschwindigkeit, bei Varianten mit Log die gemessene Temperatur,
    -- sonst die Beschleunigung (wenn rechts die Höhe steht), sonst die
    -- Modellzeit. Rechts: Höhe, sonst die Beschleunigung, sonst der Senderakku.
    if cur.spd then
        if d.sMax == "" then
            drawCell(p, cw, yBot, cw, d.sTitle, d.sVal, d.sSub, d.sLvl)
        else
            -- v-3.9: Titel am linken Rand, rechts in Klammern die höchste
            -- Geschwindigkeit des Fluges. Hat der lange Titel (Alarm aus)
            -- daneben nicht Platz, steht der kurze.
            drawCell(p, cw, yBot, cw, "", d.sVal, d.sSub, d.sLvl)
            setCol(p.dim)
            local title, max = d.sTitle, d.sMax
            local room = cw - 9             -- Feld ohne Ränder und Abstand
            if lcd.getTextWidth(FONT_MINI, title) + lcd.getTextWidth(FONT_MINI, max) > room then
                title = d.sShort
                if lcd.getTextWidth(FONT_MINI, title) + lcd.getTextWidth(FONT_MINI, max) > room then
                    max = d.sMaxS           -- ohne Klammern
                end
            end
            lcd.drawText(cw + 3, yBot, title, FONT_MINI)
            lcd.drawText(2 * cw - 3 - lcd.getTextWidth(FONT_MINI, max), yBot, max, FONT_MINI)
        end
    elseif cur.log then
        drawLog(p, cw, yBot, cw)
    elseif d.aCell == 2 then
        drawCell(p, cw, yBot, cw, d.aTitle, d.aVal, d.aSub, 0)
    else
        drawCell(p, cw, yBot, cw, trans11.modelTime, d.mtVal, trans11.atPowerOn, 0)
    end
    if cur.peak then
        drawPeak(p, 2 * cw, yBot, wr)
    elseif d.aCell == 3 then
        drawCell(p, 2 * cw, yBot, wr, d.aTitle, d.aVal, d.aSub, 0)
    else
        drawCell(p, 2 * cw, yBot, wr, trans11.transmitter, d.txPct, d.txVolt, d.txLevel)
    end
end

-- ============================================================================
-- STATISTICS: Anzeige (zweites Vollbild-Fenster, nur zeichnen)
-- ============================================================================

-- Kurve durch n Stützstellen, jede in der Mitte ihres Abschnitts. Die Skala
-- reicht von base (Grundlinie) bis scale. Mit dem Renderer als Linienzug in
-- Stücken zu STAT_CHUNK Punkten (das letzte Paar eines Stücks beginnt das
-- nächste), sonst aus einzelnen Linien.
local function drawCurve(v, n, xg, yb, wg, hg, base, scale, thick)
    local f = hg / (scale - base)
    if n == 1 then
        local h = math.floor(f * (v[1] - base) + 0.5)
        if h > hg then h = hg elseif h < 0 then h = 0 end
        lcd.drawLine(xg + 1, yb - h, xg + 4, yb - h)
        return
    end
    if ren then
        local k = 1
        while k < n do
            local e = k + STAT_CHUNK - 1
            if e > n then e = n end
            ren:reset()
            for j = k, e do
                local h = f * (v[j] - base)
                if h > hg then h = hg elseif h < 0 then h = 0 end
                ren:addPoint(xg + 1 + (2 * j - 1) * wg // (2 * n), yb - h)
            end
            ren:renderPolyline(thick)
            k = e
        end
        return
    end
    local x0, y0 = 0, 0
    for j = 1, n do
        local h = math.floor(f * (v[j] - base) + 0.5)
        if h > hg then h = hg elseif h < 0 then h = 0 end
        local x = xg + 1 + (2 * j - 1) * wg // (2 * n)
        if j > 1 then lcd.drawLine(x0, y0, x, yb - h) end
        x0, y0 = x, yb - h
    end
end

-- Gedämpftes Band von der Kurve lo bis zur Kurve hi, pro Stützstelle ein
-- Rechteck
local function drawBand(lo, hi, n, xg, yb, wg, hg, base, scale)
    local f = hg / (scale - base)
    for k = 1, n do
        local h1 = math.floor(f * (lo[k] - base) + 0.5)
        local h2 = math.floor(f * (hi[k] - base) + 0.5)
        if h2 > hg then h2 = hg end
        if h1 < 0 then h1 = 0 end
        if h2 > h1 then
            local x1 = xg + 1 + (k - 1) * wg // n
            lcd.drawFilledRectangle(x1, yb - h2, xg + 1 + k * wg // n - x1, h2 - h1)
        end
    end
end

local function printStats(width, height)
    local p = PALETTE[cfg.bgWhite] or PALETTE[0]
    setCol(p.bg)
    lcd.drawFilledRectangle(0, 0, width, height)
    local tall = (height > TALL_LIMIT)  -- hohes Fenster: DS/DC-24 II
    if tall then
        height = height - TALL_HIDDEN
    end

    fh.mini = lcd.getTextHeight(FONT_MINI)

    -- Kopfzeile klein: links Flugdauer bzw. Zustand, rechts die Zeitmarke
    setCol(p.text)
    lcd.drawText(3, 0, stat.head, FONT_MINI)
    setCol(p.dim)
    drawRight(width - 4, 0, "| 1 min", FONT_MINI)
    local yTop = fh.mini + 1
    setCol(p.line)
    lcd.drawLine(0, yTop, width - 1, yTop)

    local rows = #stat.series
    if rows == 0 then return end
    local lp = fh.mini - 1                -- Zeilenabstand der Texte links
    local avail = height - yTop - 2
    -- v-3.8: Die Zeilen füllen die Seite. v-3.9: höchstens vier auf dem
    -- DS/DC-24 und fünf auf dem DS/DC-24 II - und nur so viele, wie mit ihren
    -- drei Textzeilen Platz haben (mindestens drei).
    local most = STAT_ROWS_24
    if tall then most = STAT_ROWS end
    if rows > most then rows = most end
    while rows > 3 and avail // rows < 3 * lp + 2 do rows = rows - 1 end
    local rowH = avail // rows
    local xg = STAT_TEXT_W                -- linke Kante der Kurven
    local wg = width - xg - 4             -- Breite der Kurven
    local hg = rowH - 8                   -- Höhe der Kurven
    local n = stat.n
    local live = stat.state >= 2 and n > 0

    for i = 1, rows do
        local s = stat.series[i]
        local k = s.kind
        local y = yTop + 2 + (i - 1) * rowH
        local yb = y + 2 + hg             -- Grundlinie der Kurven

        -- Links: Label, darunter die Extremwerte
        local ty = y + (rowH - 3 * lp) // 2
        setCol(p.text)
        lcd.drawText(3, ty, s.label, FONT_MINI)
        if live then
            lcd.drawText(3, ty + lp, s.t1, FONT_MINI)
            lcd.drawText(3, ty + 2 * lp, s.t2, FONT_MINI)
        end

        setCol(p.line)
        lcd.drawLine(xg, yb, xg + wg, yb)
        lcd.drawLine(xg, y + 2, xg, yb)

        if live then
            -- Zeitmarken unter der Grundlinie
            local m = STAT_TICK_MS
            while m < stat.spanMs do
                local x = xg + 1 + wg * m // stat.spanMs
                lcd.drawLine(x, yb + 1, x, yb + 3)
                m = m + STAT_TICK_MS
            end
            local base, scale = s.base, s.scale
            if base < 0 then
                -- Nulllinie, wenn die Skala unter 0 reicht
                local h0 = math.floor(hg * (0 - base) / (scale - base) + 0.5)
                lcd.drawLine(xg, yb - h0, xg + wg, yb - h0)
            end
            if k == 1 or k == 2 then
                -- Signal, Empfängerspannung: gedämpftes Band vom tiefsten
                -- Wert der Stützstelle bis zur Kurve (zeigt kurze Einbrüche)
                setCol(p.fade)
                drawBand(s.c, s.a, n, xg, yb, wg, hg, base, scale)
            elseif k == 7 then
                -- Beschleunigung: Band vom tiefsten bis zum höchsten Wert
                setCol(p.peak)
                drawBand(s.c, s.b, n, xg, yb, wg, hg, base, scale)
            elseif k ~= 6 then
                -- Antrieb, Box, Geschwindigkeit: Band vom Mittelwert bis zum
                -- Höchstwert der Stützstelle
                setCol(p.peak)
                drawBand(s.a, s.b, n, xg, yb, wg, hg, base, scale)
            end
            setCol(p.bar)
            drawCurve(s.a, n, xg, yb, wg, hg, base, scale, 2)
        end
    end
end

-- ============================================================================
-- EINSTELLFORMULAR
-- ============================================================================

local function initForm(subform)
    -- Variante: Typ und dahinter die beteiligten calca-Programme. Das Label
    -- ist schmal und das Auswahlfeld breit (zusammen 310 Pixel), damit die
    -- langen Namen Platz haben.
    form.addRow(2)
    form.addLabel({label = trans11.variant, width = 78})
    local names = {}
    for i = 1, #VARIANTS do
        local key = TYPE_KEY[VARIANTS[i].drive]
        if key then
            names[i] = (trans11[key] or "?") .. ": " .. VARIANTS[i].apps
        elseif VARIANTS[i].glider then
            -- Segler: ohne weitere Apps nur der Typ
            names[i] = trans11.typeGlider or "Glider"
            if VARIANTS[i].apps ~= "" then
                names[i] = names[i] .. ": " .. VARIANTS[i].apps
            end
        else
            names[i] = "Simple"
        end
    end
    form.addSelectbox(names, cfg.variant, true,
        function(value)
            if VARIANTS[value] == nil then return end
            local hadEngine = (cur.engine == true)
            local hadAccel = (accelPlace() > 0)
            cfg.variant = value
            cur = VARIANTS[value]
            statSetup()
            st.lastSlow = -100000       -- Werte der neuen Variante sofort holen
            saveSettings()
            -- Die Abschnitte Engine und Beschleunigung gibt es nur bei
            -- Varianten, die sie zeigen können: Formular neu aufbauen, wenn
            -- einer dazukommt oder wegfällt.
            if (cur.engine == true) ~= hadEngine or (accelPlace() > 0) ~= hadAccel then
                form.reinit(1)
            end
        end, {width = 232})

    -- Sensoren zuweisen: Engine (Drehzahl, Temperaturen), Beschleunigung
    -- und die Quellen der Statistics (v-3.8, in jeder Variante)
    local showAccel = (accelPlace() > 0)
    do
        -- Alle Telemetriewerte des Modells; ids/params gehören zur Liste
        local list, ids, params = {"..."}, {0}, {0}
        local sensors = system.getSensors()
        if sensors then
            for _, s in ipairs(sensors) do
                if s.param > 0 then
                    list[#list + 1] = string.format("%s: %s (%s)",
                        s.sensorName or "?", s.label or "?", s.unit or "")
                    ids[#list] = s.id
                    params[#list] = s.param
                end
            end
        end
        -- Quelle der Beschleunigung mit derselben Liste neu bestimmen
        if showAccel then accelScan(sensors) end
        statScan(sensors)
        sensors = nil

        -- Eine Zeile: k = Platz der Sensor-ID in cfg.eng
        local function sensorRow(label, k)
            local index = 1
            for i = 2, #list do
                if ids[i] == cfg.eng[k] and params[i] == cfg.eng[k + 1] then
                    index = i
                    break
                end
            end
            form.addRow(2)
            form.addLabel({label = label, width = 120})
            form.addSelectbox(list, index, true,
                function(value)
                    cfg.eng[k]     = ids[value] or 0
                    cfg.eng[k + 1] = params[value] or 0
                    st.lastSlow = -100000
                    saveSettings()
                end, {width = 190})
        end
        if cur.engine then
            form.addSpacer(320, 5)
            form.addRow(1)
            form.addLabel({label = trans11.secEngine, font = FONT_BOLD})
            sensorRow(trans11.rpmSensor, 1)
            for i = 1, 4 do
                sensorRow(trans11.tempSensor .. " " .. i, 2 * i + 1)
            end
            form.addRow(1)
            form.addLabel({label = trans11.engineHint, font = FONT_MINI})
        end

        -- Beschleunigung (GPS-Logger, Assist-Empfänger): Plätze 11/12 in
        -- cfg.eng. Auswahl: Automatisch, Aus oder ein bestimmter Wert.
        if showAccel then
            form.addSpacer(320, 5)
            form.addRow(1)
            form.addLabel({label = trans11.secAccel or "Z", font = FONT_BOLD})
            local alist = {trans11.accelAuto or "Auto", trans11.accelOff or "Off"}
            for i = 2, #list do alist[i + 1] = list[i] end
            local index = 1
            if cfg.eng[11] == 0 and cfg.eng[12] ~= 0 then
                index = 2
            elseif cfg.eng[11] ~= 0 then
                for i = 2, #list do
                    if ids[i] == cfg.eng[11] and params[i] == cfg.eng[12] then
                        index = i + 1
                        break
                    end
                end
            end
            form.addRow(2)
            form.addLabel({label = trans11.accelSensor or "Z", width = 120})
            form.addSelectbox(alist, index, true,
                function(value)
                    if value == 1 then
                        cfg.eng[11], cfg.eng[12] = 0, 0
                    elseif value == 2 then
                        cfg.eng[11], cfg.eng[12] = 0, 1
                    else
                        cfg.eng[11] = ids[value - 1] or 0
                        cfg.eng[12] = params[value - 1] or 0
                    end
                    st.aMax, st.aMin = nil, nil
                    st.lastSlow = -100000
                    saveSettings()
                    form.reinit(1)      -- Quelle neu bestimmen und Hinweis auffrischen
                end, {width = 190})
            -- Automatisch: zeigen, was gefunden wurde
            if index == 1 then
                form.addRow(1)
                if st.accName ~= "" then
                    form.addLabel({label = (trans11.accelFound or "") .. " " .. st.accName, font = FONT_MINI})
                else
                    form.addLabel({label = trans11.accelNone or "-", font = FONT_MINI})
                end
            end
            form.addRow(1)
            form.addLabel({label = trans11.accelHint or "", font = FONT_MINI})
        end

        -- v-3.8 Statistics: Quellen für Geschwindigkeit (Plätze 13/14 in
        -- cfg.eng) und Höhe (15/16). Auswahl: Automatisch, Aus oder ein
        -- bestimmter Wert. Automatisch gilt calca-Spd bzw. calca-Peak, wenn
        -- die App läuft, sonst der gefundene Telemetriewert.
        form.addSpacer(320, 5)
        form.addRow(1)
        form.addLabel({label = trans11.secStats or "Statistics", font = FONT_BOLD})
        local slist = {trans11.accelAuto or "Auto", trans11.accelOff or "Off"}
        for i = 2, #list do slist[i + 1] = list[i] end
        for row = 1, 2 do
            local k = 11 + 2 * row
            local index = 1
            if cfg.eng[k] ~= 0 then
                for i = 2, #list do
                    if ids[i] == cfg.eng[k] and params[i] == cfg.eng[k + 1] then
                        index = i + 1
                        break
                    end
                end
            elseif cfg.eng[k + 1] ~= 0 then
                index = 2
            end
            local label, found, none = trans11.statSpeedSrc, stat.spdName, trans11.statNoSpeed
            if stat.spdSrc == 1 then found = "calca-Spd" end
            if row == 2 then
                label, found, none = trans11.statAltSrc, stat.altName, trans11.statNoAlt
                if stat.altSrc == 1 then found = "calca-Peak" end
            end
            form.addRow(2)
            form.addLabel({label = label or "?", width = 120})
            form.addSelectbox(slist, index, true,
                function(value)
                    if value == 1 then
                        cfg.eng[k], cfg.eng[k + 1] = 0, 0
                    elseif value == 2 then
                        cfg.eng[k], cfg.eng[k + 1] = 0, 1
                    else
                        cfg.eng[k]     = ids[value - 1] or 0
                        cfg.eng[k + 1] = params[value - 1] or 0
                    end
                    statScan()          -- Quelle sofort neu bestimmen
                    st.lastSlow = -100000
                    saveSettings()
                    form.reinit(1)      -- Hinweis auffrischen
                end, {width = 190})
            -- Automatisch: zeigen, was gefunden wurde
            if index == 1 then
                form.addRow(1)
                if found ~= "" then
                    form.addLabel({label = (trans11.accelFound or "") .. " " .. found, font = FONT_MINI})
                else
                    form.addLabel({label = none or "-", font = FONT_MINI})
                end
            end
        end
        form.addRow(1)
        form.addLabel({label = trans11.statHint or "", font = FONT_MINI})
    end

    -- Anzeige
    form.addSpacer(320, 5)
    form.addRow(1)
    form.addLabel({label = trans11.secDisplay, font = FONT_BOLD})

    form.addRow(2)
    form.addLabel({label = trans11.displayBackground, width = 200})
    form.addSelectbox({trans11.displayBgBlack, trans11.displayBgWhite}, cfg.bgWhite + 1, true,
        function(value)
            cfg.bgWhite = value - 1
            saveSettings()
        end)

    -- Demo-Werte: nur für Tests, wird bewusst nicht gespeichert. Bei Varianten
    -- mit Engine gibt es zusätzlich die Demo mit vier Temperaturen.
    form.addRow(2)
    form.addLabel({label = trans11.demo, width = 200})
    local demoList = {trans11.off, trans11.on}
    if cur.engine then demoList[3] = trans11.demoOn4 end
    local demoIndex = 1
    if st.demo then
        demoIndex = 2
        if cur.engine and st.demoTemps == 4 then demoIndex = 3 end
    end
    form.addSelectbox(demoList, demoIndex, true,
        function(value)
            st.demo = (value >= 2)
            st.aMax, st.aMin = nil, nil -- Demo- und echte Werte nicht mischen
            st.sMax, st.sRef = nil, nil
            st.pMax = nil
            engineMaxReset()
            st.demoTemps = 2
            if value == 3 then st.demoTemps = 4 end
            d.demo = st.demo
            st.rxVoltMin = nil          -- Min-Wert nicht mit Demo-Werten mischen
            st.lastSlow = -100000
            if st.demo then
                d.rxTitle = trans11.receiver .. " - DEMO"
            else
                d.rxTitle = trans11.receiver
            end
        end)

    -- Footer
    form.addSpacer(320, 10)
    form.addRow(1)
    form.addLabel({label = APP_TITLE .. " - " .. trans11.footerText, font = FONT_MINI})
end

-- ============================================================================
-- INITIALISIERUNG
-- ============================================================================

-- Modellzeit des Senders ("Model Time") aus der Modelldatei lesen.
-- Die API bietet dafür auf dem DS/DC-24 keine Abfrage. Der Sender speichert
-- die Modellzeit aber in der Modelldatei: Abschnitt "Common", Feld
-- "Model-Time2", in Sekunden. Gelesen wird in Stücken von 1 kB, bis das Feld
-- gefunden ist (es steht weit vorne), höchstens 8 kB - so bleibt der
-- Speicherbedarf klein.
-- Liefert die Sekunden oder nil (Datei oder Feld nicht gefunden).
local function readModelTime()
    local name = system.getProperty("ModelFile")
    if type(name) ~= "string" or name == "" then return nil end
    local f = io.open("Model/" .. name, "r") or io.open("/Model/" .. name, "r")
    if not f then return nil end
    local found, carry = nil, ""
    for _ = 1, 8 do
        local chunk = io.read(f, 1024)
        if type(chunk) ~= "string" or chunk == "" then break end
        chunk = carry .. chunk
        -- Die Zahl gilt erst mit dem Zeichen danach als vollständig
        found = string.match(chunk, '"Model%-Time2"%s*:%s*(%d+)%s*[,}]')
        if found then break end
        carry = string.sub(chunk, -40)      -- Feld kann über die Grenze laufen
    end
    io.close(f)
    return tonumber(found)
end

local function init()
    setLanguage()

    if not trans11 then
        system.messageBox("calca-Deck: Sprachdatei fehlt!", 5)
        return
    end

    loadSettings()
    accelScan()                 -- Quelle der Beschleunigung in der Sensorliste suchen
    statScan()                  -- Quellen für Geschwindigkeit und Höhe (Statistics)
    statSetup()

    d.model = system.getProperty("Model") or ""
    d.rxTitle = trans11.receiver

    -- Modellzeit: der Stand, den der Sender zuletzt gespeichert hat
    -- (ab 1000 Stunden ohne Minuten, damit die Zahl im Feld Platz hat)
    local mt = readModelTime()
    if mt and mt >= 3600000 then
        d.mtVal = string.format("%d h", mt // 3600)
    elseif mt then
        d.mtVal = string.format("%dh %02dm", mt // 3600, (mt % 3600) // 60)
    end

    -- Renderer für Kreisbogen und Zeiger (DC/DS-24, ab Firmware 4.27)
    if lcd.renderer then
        ren = lcd.renderer()
    end

    system.registerForm(1, MENU_MAIN, APP_TITLE, initForm)
    system.registerTelemetry(1, APP_TITLE, WINDOW_SIZE, printTelemetry)
    system.registerTelemetry(2, APP_NAME .. " Statistics", WINDOW_SIZE, printStats)

    collectgarbage()
end

-- ============================================================================
-- EXPORT
-- ============================================================================

return {init=init, loop=loop, author="Walter Loetscher", version=APP_VERSION, name=APP_NAME}

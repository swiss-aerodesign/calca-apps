# calca-Deck

[← Alle Apps](../../README.md) · [Installation](installation.md) · [English](../en/calca-Deck.md)

**Version v-4.4**

Vollbild-Anzeige für die calca-Programme. Nur für DS/DC-24 und DS/DC-24 II.

calca-Deck zeigt die Werte mehrerer calca-Apps zusammen auf dem ganzen Display: Antrieb, Stromversorgung der Empfangsanlage, Signal, Geschwindigkeit und Höhe. Es rechnet dabei nichts selbst, sondern übernimmt die Werte der laufenden calca-Apps. Diese müssen deshalb installiert und eingerichtet sein.

![calca-Deck, Variante «Turbine: Fuel, Box, Spd»](../bilder/calca-Deck_Turbine-Fuel-Box-Spd.png) ![calca-Deck, Variante «Elektro: Plus»](../bilder/calca-Deck_Elektro-Plus.png) ![calca-Deck, Variante «Elektro: Plus, Box, Log»](../bilder/calca-Deck_Elektro-Plus-Box-Log.png)

Der Reihe nach: die Varianten «Turbine: Fuel, Box, Spd» (Turbinenjet mit Beschleunigung unten rechts), «Elektro: Plus» und «Elektro: Plus, Box, Log» mit zwei Empfängern.

> **Wichtig:** calca-Deck braucht aktuelle Versionen der anderen Apps: calca-Elec ab v-8.1, calca-Plus ab v-6.5, calca-Fuel ab v-2.2, calca-Box ab v-3.2, calca-Peak ab v-1.9, calca-Speed ab v-1.3 und calca-Log ab v-2.1. Mit älteren Versionen fehlen einzelne Anzeigen. Dass eine App stehengeblieben ist, erkennt calca-Deck bei calca-Elec ab v-8.2, calca-Plus ab v-6.8, calca-Fuel ab v-2.3, calca-Box ab v-3.5, calca-Peak ab v-2.0, calca-Speed ab v-1.5 und calca-Log ab v-2.1.

Der Code von calca-Deck wurde nach meinen Vorgaben vollständig mit KI erstellt (Claude von Anthropic) und von mir getestet.

## Download

| Download | Beschreibung | Dateityp |
|---|---|---|
| [calca-Deck](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Deck.zip) | Vollbild-Anzeige für DS/DC-24 und 24 II | komprimierte .lc Datei |
| [calca-Deck Lua](../../calca-Deck/calca-Deck.lua) | Lua Script zur Ansicht oder Bearbeitung | unkomprimierte .lua Datei |

## Schnellinstallation

- Installation wie bei allen calca Programmen
- Zuerst die calca-Apps einrichten, deren Werte angezeigt werden sollen
- calca-Deck im Hauptmenu aufrufen und die Variante wählen, die zum Modell passt
- Telemetriefenster «calca-Deck» erstellen, es belegt das ganze Display
- Bei Bedarf das zweite Fenster «calca-Deck Statistics» erstellen

## Varianten

Die Variante wird pro Modell im Menü gewählt. Ihr Name nennt den Typ des Antriebs und die calca-Apps, deren Werte gezeigt werden.

| Nr. | Variante | Zeigt |
|---|---|---|
| 1 | Simple | nur Werte des Senders: für Modelle ohne Telemetrie und ohne Antrieb, zum Beispiel Segler am Hang |
| 2 | Segler | wie Simple, für Segler ohne weitere Ausrüstung |
| 3 | Segler: Peak | Segler mit Vario: die Höhe aus calca-Peak gross oben rechts |
| 4 | Segler: Box, Peak | Segler mit doppelter Stromversorgung: calca-Box und die Höhe |
| 5 | Segler: Box, Peak, Spd | dazu die Geschwindigkeit aus calca-Speed |
| 6 | Elektro: Elec | Antrieb aus calca-Elec |
| 7 | Elektro: Plus | Antrieb aus calca-Plus |
| 8 | Elektro: Elec, Peak | dazu die Höhe aus calca-Peak |
| 9 | Elektro: Plus, Peak | dazu die Höhe aus calca-Peak |
| 10 | Elektro: Plus, Box | dazu die Stromversorgung aus calca-Box |
| 11 | Elektro: Plus, Box, Peak | Stromversorgung und Höhe |
| 12 | Elektro: Plus, Box, Peak, Spd | Stromversorgung, Höhe und Geschwindigkeit aus calca-Speed |
| 13 | Elektro: Plus, Box, Log | Stromversorgung und die gemessene Temperatur aus calca-Log, für Flüge mit dem Logger |
| 14 | Turbine: Fuel | Turbine aus calca-Fuel |
| 15 | Turbine: Fuel, Box | dazu die Stromversorgung aus calca-Box |
| 16 | Turbine: Fuel, Box, Spd | Stromversorgung und Geschwindigkeit |
| 17 | Verbrenner: Fuel | Benzin- oder Methanolmotor aus calca-Fuel |
| 18 | Verbrenner: Fuel, Box | dazu die Stromversorgung aus calca-Box |
| 19 | Verbrenner: Fuel, Box, Engine | dazu Drehzahl und Temperaturen |
| 20 | Verbrenner: Fuel, Engine | Drehzahl und Temperaturen, ohne calca-Box |

«Segler» steht für Modelle ohne Antrieb; Segler mit Motor nehmen eine Variante «Elektro». Oben links steht bei allen Seglern die Flugzeit wie bei «Simple». «Segler: Peak» zeigt oben rechts unter der Empfängerspannung die Höhe, das Vario mit dem Flugmodus, die Markierungen Alt, Var und DR und die grösste Höhe des Fluges («max …»). Mit calca-Box steht die Höhe wie bei den anderen Varianten unten rechts.

«Engine» ist kein calca-Programm. Die Drehzahl und bis zu vier Temperaturen kommen direkt aus der Telemetrie, die Sensoren werden im Menü zugewiesen.

## Aufbau der Anzeige

| Bereich | Inhalt |
|---|---|
| Oben&nbsp;links | Der Antrieb. Ein Instrument wie eine Tankanzeige zeigt die Restkapazität bzw. den Tankinhalt in Prozent (rot, orange, grün). Daneben steht ein Balken für den Strom bzw. den Fuel Flow; er ist grau, solange der Antrieb gesichert ist. Bei «Simple» steht hier die Flugzeit (siehe unten). |
| Oben&nbsp;rechts | Modellname und Empfangsanlage: die Empfängerspannung mit ihrem tiefsten Wert. Bei Varianten mit Box stehen hier die beiden Akkus und der Gesamtstrom aus calca-Box, bei «Fuel, Engine» Drehzahl und Temperaturen. |
| Unten&nbsp;links | Signal: die Antennenwerte, darunter klein die Q-Werte |
| Unten&nbsp;Mitte | Geschwindigkeit aus calca-Speed mit der höchsten Geschwindigkeit des Fluges in Klammern, bei «Plus, Box, Log» die gemessene Temperatur aus calca-Log, sonst Beschleunigung oder Modellzeit |
| Unten&nbsp;rechts | Höhe aus calca-Peak mit den Markierungen Alt, Var und DR, sonst Beschleunigung oder Senderakku |

Bei «Simple» und bei den Seglern läuft die Flugzeit von selbst, ohne Geber und ohne Einstellung: Sie zeigt die Dauer des Fluges, den calca-Deck für die Statistics erkennt. Daneben steht der Zustand, «im Flug» (grün) oder «am Boden». Nach der Landung bleibt die Dauer stehen, bis der nächste Flug beginnt. Das Flugende erkennt calca-Deck ohne Antrieb erst nach 60 Sekunden mit starkem Signal; so lange läuft die Uhr weiter, dann geht sie auf die Zeit bis zur Landung zurück.

Die Timer des Senders zeigt calca-Deck nicht: Eine Lua-App kann sie nicht lesen.

Bei «Fuel, Box, Engine» ist oben rechts die Box, deshalb stehen dort unten in der Mitte die Drehzahl und rechts die Temperaturen.

Zur Drehzahl und zu jeder Temperatur zeigt calca-Deck klein den höchsten Wert des Fluges («max …»). So sieht man nach der Landung sofort, wie hoch der Motor gedreht hat und wie warm jeder Zylinder geworden ist. Bei drei oder vier Temperaturen steht der Höchstwert über der oberen und unter der unteren Zeile, sonst unter dem Wert. Die Höchstwerte beginnen beim Start des Fluges neu und bleiben nach dem Flugende stehen; was der Motor danach am Boden noch erreicht, zählt nicht mehr. Vor dem ersten Flug zählen sie seit dem Einschalten. Auf dem DS/DC-24 II ist bei «Fuel, Box, Engine» mit drei oder vier Temperaturen der Streifen unten etwas höher, auf dem DS/DC-24 stehen die Zeilen enger.

Bei calca-Elec und calca-Plus stehen oben links zusätzlich die Nummer und die Kapazität des gewählten Akkus, die verbleibenden mAh und der aktuelle Strom. Bei calca-Plus kommen die Ruhespannung mit einem eigenen Balken, der C-Wert und die Akkutemperatur dazu. Bei calca-Fuel sind es die Tanknummer, der Triebwerkstyp, die verbleibende Menge und der Fuel Flow.

Die Markierungen sind dieselben wie in den Apps selbst: S oder R für gesichert oder scharf, M für «Mehrere Flüge» und das durchgestrichene Lautsprechersymbol, wenn die Alarme stumm sind.

Läuft eine der Apps nicht oder bleibt sie stehen (zum Beispiel nach einer Fehlermeldung), steht in ihrem Feld nach etwa drei Sekunden der Name der App mit dem Hinweis «läuft nicht» statt der letzten Werte. Liefert calca-Box für einen Akku keine Spannung (Empfänger aus), steht dort «---». Bei der Geschwindigkeit steht «---», solange in calca-Speed kein Sensor gewählt ist; sind die Alarme von calca-Speed ausgeschaltet, steht im Titel des Feldes «Alarm aus».

### Signal

Im Feld Signal stehen die Antennenwerte der Empfänger, bei zwei Empfängern getrennt durch einen Strich. Es sind die Rohwerte des Senders: zweistellige Zahlen, höher ist besser. Sie sind feiner gestuft als die Jeti-Anzeige A1 und A2 von 0 bis 9. calca-Deck glättet sie für die Anzeige, damit die Zahlen ruhig stehen. Klein darunter steht die Signalqualität Q jedes Empfängers.

### Beschleunigung

Ist im Modell ein GPS-Logger oder ein Assist-Empfänger eingebaut, zeigt calca-Deck die Beschleunigung, wenn unten rechts oder in der Mitte ein Feld frei ist. Unter dem aktuellen Wert stehen der tiefste und der höchste Wert des Fluges. Die Quelle wird selbst gesucht, sie lässt sich im Menü aber auch fest wählen oder ausschalten.

### Logger

In der Variante «Plus, Box, Log» steht unten in der Mitte die Temperatur, die calca-Log mit seinem eigenen Sensor misst. Darunter steht der Zustand der Aufzeichnung: «REC» mit der Laufzeit, «Log armiert» (Akku gewählt, die Aufzeichnung beginnt beim Scharfschalten), «Log nicht armiert» oder «Log FEHLER». Läuft calca-Log nicht, steht im Feld ein Hinweis.

### Modellzeit

Die Modellzeit ist die «Model Time» aus dem System-Menü des Senders. calca-Deck liest sie beim Einschalten aus der Modelldatei, sie läuft während des Fluges nicht weiter.

## Statistics

Das zweite Fenster «calca-Deck Statistics» dient der Auswertung nach dem Flug. Pro Wert gibt es eine Zeile: links stehen das Label sowie der höchste und der tiefste Wert, rechts der Verlauf während des Fluges. Die Kurven zeigen den Mittelwert, das gedämpfte Band dahinter die Spitzen. Auf der Grundlinie steht jede Minute eine Marke. Die Auswertung bleibt stehen, bis der nächste Flug beginnt.

Es gibt höchstens vier Zeilen, auf dem DS/DC-24 II fünf. Was im Modell vorhanden ist, kommt in dieser Reihenfolge zum Zug:

| Priorität | Zeile | Quelle |
|---|---|---|
| 1 | Signal | Schnitt der Antennenwerte aller verbundenen Empfänger (zwei oder vier Antennen). Es ist eine grobe Übersicht; Einzelheiten stehen im Log des Senders. |
| 2 | Empfänger | Empfängerspannung, bei zwei Empfängern die tiefere. Die Skala umfasst nur den Bereich des Fluges, damit Einbrüche sichtbar sind. |
| 3 | Antrieb | Strom aus calca-Elec oder calca-Plus bzw. Fuel Flow aus calca-Fuel |
| 4 | Box Strom | Gesamtstrom beider Eingänge aus calca-Box |
| 5 | Speed | Geschwindigkeit aus calca-Speed, sonst ein Geschwindigkeitssensor des Modells. Die Geschwindigkeit gegenüber der Luft geht vor. Wird sie nicht geliefert oder gibt es nur ein GPS, gilt dessen Geschwindigkeit; die Zeile heisst dann «GPS», weil sie gegenüber dem Boden gilt. |
| 6 | Höhe | Höhe aus calca-Peak, sonst ein Höhensensor des Modells. Die Höhe eines Sensors zählt ab dem Start des Fluges. |
| 7 | Beschleunigung | dieselbe Quelle wie im Feld Beschleunigung |

Bei weniger Zeilen sind sie höher und füllen die Seite. calca-Deck sucht die Sensoren für Geschwindigkeit und Höhe selbst, anhand von Bezeichnung und Einheit des Telemetriewerts. Findet es den falschen oder keinen, lässt sich die Quelle im Menü wählen.

![calca-Deck Statistics, Elektromodell](../bilder/calca-Deck_Statistics-Elec.png) ![calca-Deck Statistics, Turbinenjet mit Box und zwei Empfängern](../bilder/calca-Deck_Statistics-Fuel-Box.png)

Links ein Elektromodell mit calca-Elec, rechts ein Turbinenjet mit calca-Fuel, calca-Box und zwei Empfängern. Die Bilder zeigen noch die Darstellung bis v-3.7 mit einer Zeile pro Empfänger.

calca-Deck erkennt selbst, wann das Modell fliegt. Mit Antrieb beginnt der Flug, wenn der Strom bzw. der Fuel Flow zwei Sekunden lang über 40 % des Vollgaswerts liegt, und endet, wenn der Antrieb gesichert bzw. abgestellt wird. In der Variante «Simple» zählen die Antennenwerte: Der Flug beginnt, sobald der schwächste Wert eine Sekunde lang unter 30 liegt, und endet, wenn er 60 Sekunden lang nicht mehr darunter war. Die Auswertung beginnt dort also etwas nach dem Start.

Hat die Antriebs-App keinen Sicherheitsschalter, endet der Flug wie bei «Simple» über die Antennenwerte; zusätzlich muss die Drossel in diesen 60 Sekunden im Leerlauf stehen (höchstens 10 %). In allen Varianten endet der Flug ausserdem, wenn 30 Sekunden lang kein Empfänger mehr verbunden ist. Die Wartezeit zählt nicht zum Flug: Flugdauer, Extremwerte und Kurven reichen bis zu ihrem Beginn. Messwerte ohne Verbindung zum Empfänger zählen nicht zu den Extremwerten; in der Kurve bleibt die Lücke sichtbar.

## Einstellungen

| Titel | Beschreibung |
|---|---|
| Variante | Siehe oben. Sie wird pro Modell gespeichert. |
| ENGINE | Nur bei Varianten mit Engine: Sensoren für die Drehzahl und für bis zu vier Temperaturen |
| Beschleunigung | Quelle: «Automatisch» (GPS-Logger, sonst Assist), «Aus» oder ein bestimmter Telemetriewert |
| STATISTICS | Quelle für Geschwindigkeit und für Höhe: «Automatisch», «Aus» oder ein bestimmter Telemetriewert |
| Display Hintergrund | Schwarz oder Weiss |
| Demo-Werte (Test) | Zeigt Beispielwerte an, um die Anzeige ohne Modell zu beurteilen |

![calca-Deck, Menü oben](../bilder/calca-Deck_Menu-1.png) ![calca-Deck, Menü unten](../bilder/calca-Deck_Menu-2.png)

Das Menü von calca-Deck, oberer und unterer Teil. Das Bild des unteren Teils zeigt noch den Stand bis v-4.0 mit dem Reset-Geber der Stoppuhr; diesen Abschnitt gibt es nicht mehr.

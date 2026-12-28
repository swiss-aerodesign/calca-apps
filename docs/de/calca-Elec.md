# calca-Elec

[← Alle Apps](../../README.md) · [Installation](installation.md) · [Grundlagen und Eingabeformular](klassische-apps.md) · [English](../en/calca-Elec.md)

**Version v-8.2**

Nachfolger von calCa-Elec E42 und v5.0. Nur für Farb Displays!

> **Wichtig:** Für die Berechnung werden andere Methoden verwendet, das Ergebnis ist aber grundsätzlich gleich. Alle Eingaben müssen neu gemacht werden!

![calca-Elec auf der DS-16 II, Akku voll](../bilder/calca-Elec_DS16E-II-100.png) ![calca-Elec auf der DS-16 II, Motor läuft](../bilder/calca-Elec_DS16-II-63.png) ![calca-Elec auf der DS-16 II, Voralarm](../bilder/calca-Elec_DS16-II-29.png)

![calca-Elec auf der DS-24 II, Akku voll](../bilder/calca-Elec_DS24E-II-100.png) ![calca-Elec auf der DS-24 II, Hauptalarm](../bilder/calca-Elec_DS24-II-25.png)

## Download

| Download | Beschreibung | Dateityp |
|---|---|---|
| [calca-Elec](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Elec.zip) | Standard Version für Elektromodelle | komprimierte .lc Datei |
| [calca-Elec Lua](../../calca-Elec/calca-Elec.lua) | Lua Script zur Ansicht oder Bearbeitung | unkomprimierte .lua Datei |

## Schnellinstallation

- Installation wie bei allen calca Programmen
- Programm erscheint zuunterst im Hauptmenu
- Beim ersten Aufruf Akkugrösse und Drosselgeber auswählen
- Drosselgeber muss auf Proportional gestellt werden, sonst rechnet das Programm Unsinn!
- Wenn Drosselgeber gewählt wurde, erscheinen automatisch die restlichen Eingaben
- –> kleiner Bug: Erst wenn das Formular einmal mit «Ok» verlassen wurde, erscheint unter dem Batterieschalter die Option für Moment- oder 2-Wegschalter
- Für Zeitersparnis oder als Demo, die an den Akku angepassten Standardwerte neu rechnen lassen (Alle Drosselwerte werden überschrieben!)
- Die fünf Drosselwerte mit gemessenen Werten überschreiben (empfohlen!)
- Weitere Einstellungen nach Bedarf
- Telemetriefenster erstellen

## Betrieb

Der verbrauchte Strom wird während der gesamten Flugzeit berechnet. Solange der Motorsicherheitsschalter eingeschaltet ist, wird der Wert für Leerlauf (Idle) verwendet, ansonsten die aktuelle Drosselstellung. Der verbrauchte Strom wird im Display in Kleinschrift angezeigt, die berechnete Restkapazität in grosser, farbcodierter Schrift. Wird der gesetzte Alarmwert erreicht, wechselt die Prozentanzeige zu rot, 5% vorher zu orange (Voralarm).   
Akkustisch gibt es drei verschiedene Hinweise: «50%» wenn die Restkapazität 50% erreicht ist. Diese Ansage hat sich als kleiner «Aufwecker» in der Praxis bewährt. 5% vor dem gesetzten Alarm kommt der Voralarm als diskreter «Dreiklick». Der Hauptalarm ertönt mit einer prägnanten Melodie.   
Im Betriebsmodus «Mehrere Flüge» wird der verbrauchte Strom nach dem Flug zwischengespeichert, der Akku kann über mehrere Flügen benützt werden. Wichtig ist, dass man dann auch den Resetschalter definiert und bei einem neu eingelegten vollen Akku nicht vergisst.

## Daten Export

calca-Elec exportiert die wichtigsten Werte in einer Variablen. Diese Werte können von anderen Programmen übernommen werden, sofern calca-Elec ausgeführt wird.

```lua
-- Deklaration:
local calcaData = _G["calca-Elec_G"] -- Daten von calca-Elec
```

```lua
-- Beispiel für Telemetriefenster:
if calcaData then
lcd.drawText(80, 26, string.format("%d%%", calcaData.remainingPercent), FONT_NORMAL)
end
```

Bereit gestellte Daten:

| Variable | Bedeutung |
|---|---|
| `calcaData.batteryCapacity` | Akkugrösse |
| `calcaData.remainingPercent` | Akku Restkapazität in % |
| `calcaData.consumedCapacity` | Verbrauchte Energie in mAh |
| `calcaData.mainAlarmPercent` | Hauptalarm in % |
| `calcaData.preAlarmPercent` | Voralarm in % |

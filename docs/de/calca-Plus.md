# calca-Plus

[← Alle Apps](../../README.md) · [Installation](installation.md) · [Grundlagen und Eingabeformular](klassische-apps.md) · [English](../en/calca-Plus.md)

**Version v-6.9**

## Download

| Download | Beschreibung | Dateityp |
|---|---|---|
| [calca-Plus](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Plus.zip) | Standard Version für Elektro mit Spannungssensor | komprimierte .lc Datei |
| [calca-Plus LUA](../../calca-Plus/calca-Plus.lua) | Lua Script für Sender ab 2. Generation | unkomprimierte .lua Datei |

*Nur für Sender ab 2. Generation (Farb-Display)*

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

Es macht Sinn, calca-Plus wenigstens mit einem Spannungssensor zu betreiben. Erst dann kommen die Vorteile gegenüber calca-Elec zum tragen. Optional kann ein Stromsensor eingebunden werden, dann sind auch automatische Strommessungen am Boden und in der Luft möglich.

Die angezeigte Akku Temperatur ist berechnet und geht von einer Standardtemperatur aus, welche im Formular auch angepasst werden kann. Wird der Grenzwert erreicht, erfolgt ein Alarm.

Es werden zwei Spannungen angezeigt. In kleiner Schrift die aktuell gemessene Spannung für eine einzelne Zelle und in grösserer Schrift oben links die berechnete Ruhespannung, ebenfalls für eine Zelle. Dies ist die Spannung die eine einzelne Zelle nach einer Ruhepause aufweisen sollte. Für die Zell Ruhespannung kann ein Grenzwert eingestellt werden, welcher einen Vor- und einen Hauptalarm auslöst. Zur klaren Unterscheidung ist der Hauptalarm einem Kuckuck nachempfunden.

Nach dem eingegebenen c-Wert für den gewählten Akku wird im Laufe des Fluges in Klammern ein berechneter c-Wert angezeigt. Diese Funktion ist noch etwas experimentell und muss von mir noch getestet werden. Es fehlt im Moment das kalte Wetter dazu.

Der verbrauchte Strom wird während der gesamten Flugzeit berechnet. Solange der Motorsicherheitsschalter eingeschaltet ist, wird der Wert für Leerlauf (Idle) verwendet, ansonsten die aktuelle Drosselstellung. Der verbrauchte Strom wird im Display in Kleinschrift angezeigt, die berechnete Restkapazität in grosser, farbcodierter Schrift. Wird der gesetzte Alarmwert erreicht, wechselt die Prozentanzeige zu rot, 5% vorher zu orange (Voralarm).   
Akkustisch gibt es drei verschiedene Hinweise: «50%» wenn die Restkapazität 50% erreicht ist. Diese Ansage hat sich als kleiner «Aufwecker» in der Praxis bewährt. 5% vor dem gesetzten Alarm kommt der Voralarm als diskreter «Dreiklick». Der Hauptalarm ertönt mit einer prägnanten Melodie.

Wird mit einem Schalter die Restkapazität abgefragt, wird auch die berechnete Zell Ruhespannung angesagt.

## Daten Export

calca-Plus exportiert die wichtigsten Werte in einer Variablen. Diese Werte können von anderen Programmen übernommen werden, sofern calca-Plus ausgeführt wird. Im Anzeigefenster sollen die Werte nur dargestellt, nicht neu berechnet werden.

```lua
-- Deklaration:
local calcaData = _G["calca-Plus_G"] -- Daten von calca-Plus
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
| `calcaData.batteryCapacity` | Akkugrösse in mAh |
| `calcaData.remainingPercent` | Akku Restkapazität in % |
| `calcaData.consumedCapacity` | Verbrauchte Energie in mAh |
| `calcaData.actualCurrent` | Aktueller Strom in A |
| `calcaData.uSmooth` | Ruhespannung pro Zelle in V |
| `calcaData.batteryTempCore` | Akku-Kerntemperatur in °C |
| `calcaData.mainAlarmPercent` | Hauptalarm in % |
| `calcaData.preAlarmPercent` | Voralarm in % |

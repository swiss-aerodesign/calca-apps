# calca-Fuel

[← Alle Apps](../../README.md) · [Installation](installation.md) · [Grundlagen und Eingabeformular](klassische-apps.md) · [English](../en/calca-Fuel.md)

**Version v-2.3**

Verbrauchsberechnung für Verbrennungsmodelle: Methanol, Benzin und Turbinen (z. B. JetCat, Frank). Nur für Farb-Displays (DS/DC-16 II, 24, 24 II).

> **Wichtig:** Der Drosselgeber muss auf PROPORTIONAL gestellt werden, sonst wirkt er als Schalter und das Resultat ist unbrauchbar!

![calca-Fuel auf der DC/DS-24, Tank voll](../bilder/calca-Fuel_DS24-100.png)

![calca-Fuel auf der DC/DS-24 II, Turbine im Leerlauf](../bilder/calca-Fuel_DS24-II-84.png)

Oben die Anzeige auf der DC/DS-24, unten auf der DC/DS-24 II. Das grössere Fenster der DC/DS-24 II zeigt zusätzlich den Füllbalken mit der Warnmarke.

## Download

| Download | Beschreibung | Dateityp |
|---|---|---|
| [calca-Fuel](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Fuel.zip) | Standard Version für Verbrennermodelle | komprimierte .lc Datei |
| [calca-Fuel Lua](../../calca-Fuel/calca-Fuel.lua) | Lua Script zur Ansicht oder Bearbeitung | unkomprimierte .lua Datei |

## Schnellinstallation

- Installation wie bei allen calca Programmen
- Programm erscheint zuunterst im Hauptmenu
- Beim ersten Aufruf Motortyp, Tankgrösse und Drosselgeber auswählen
- Drosselgeber muss auf Proportional gestellt werden, sonst rechnet das Programm Unsinn!
- Sicherheitsabfrage zur Proportional-Einstellung bestätigen, danach erscheinen die restlichen Eingaben
- Verbrauchswerte (mL/min) bei 100%, 75%, 50%, 25% und 0% Drossel eintragen – es genügen einzelne Messpunkte
- Fehlende Werte mit «Angleichen» interpolieren lassen (gemessene Werte bleiben erhalten)
- Weitere Einstellungen nach Bedarf (Hauptwarnung, Sicherheits-, Reset- und Ansageschalter, Alt-Tank)
- Telemetriefenster erstellen

## Betrieb

Der Treibstoffverbrauch wird laufend anhand der Drosselstellung berechnet. Bei Turbinen zählt der Verbrauch erst nach Freigabe über den Sicherheitsschalter (mit Startsequenz), bei Methanol- und Benzinmotoren entsprechend der eingestellten Werte. Im Display wird die Restmenge gross und farbcodiert in Prozent angezeigt, daneben in Kleinschrift der verbrauchte Treibstoff (Used) und der aktuelle Durchfluss (Flow).   
Erreicht die Restmenge den Voralarm, wechselt die Anzeige auf Orange, beim Hauptalarm auf Rot. Akustisch ertönt bei 50% ein Hinweis, kurz vor dem Hauptalarm ein diskreter Voralarm und beim Hauptalarm eine prägnante Melodie.   
Im Betriebsmodus «Mehrere Flüge» bleibt die Restmenge über mehrere Flüge erhalten; mit dem Resetschalter wird der Tank wieder auf voll gesetzt. Optional kann ein zweiter Tank über einen Schalter gewählt werden.

## Daten Export

calca-Fuel exportiert die wichtigsten Werte in einer Variablen. Diese Werte können von anderen Programmen übernommen werden, sofern calca-Fuel ausgeführt wird.

```lua
-- Deklaration:
local fuelData = _G["calca-Fuel_G"] -- Daten von calca-Fuel
```

```lua
-- Beispiel für Telemetriefenster:
if fuelData then
lcd.drawText(80,26,fuelData.remainingPercent,FONT_NORMAL)
end
```

Bereit gestellte Daten:

| Variable | Bedeutung |
|---|---|
| `fuelData.tankCapacity` | Tankgrösse in mL |
| `fuelData.remainingPercent` | Restmenge in % |
| `fuelData.fuelUsed` | Verbrauchter Treibstoff in mL |
| `fuelData.fuelFlow` | Aktueller Durchfluss in mL/min |
| `fuelData.mainAlarmPercent` | Hauptalarm in % |
| `fuelData.preAlarmPercent` | Voralarm in % |

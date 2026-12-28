# calca-Plus – Daten Export (Webseiten-Text)

Zum Einfügen als neue Sektion **„Daten Export"** unter *calca-Plus v5.8* – auf
der deutschen und der englischen Seite. Aufbau wie bei calca-Elec / calca-Fuel.

---

## 🇩🇪 DEUTSCH  → `lua-apps-deutsch-neu/calca-klassisch`

### Daten Export

calca-Plus exportiert die wichtigsten Werte in einer Variablen. Diese Werte
können von anderen Programmen übernommen werden, sofern calca-Plus ausgeführt
wird. Im Anzeigefenster sollen die Werte nur dargestellt, nicht neu berechnet
werden.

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

| Variable | Beschreibung |
| --- | --- |
| `calcaData.batteryCapacity` | Akkugrösse in mAh |
| `calcaData.remainingPercent` | Akku Restkapazität in % |
| `calcaData.consumedCapacity` | Verbrauchte Energie in mAh |
| `calcaData.actualCurrent` | Aktueller Strom in A |
| `calcaData.uSmooth` | Ruhespannung pro Zelle in V |
| `calcaData.batteryTempCore` | Akku-Kerntemperatur in °C |
| `calcaData.mainAlarmPercent` | Hauptalarm in % |
| `calcaData.preAlarmPercent` | Voralarm in % |

---

## 🇬🇧 ENGLISH  → `lua-apps-english-neu/calca-classic`

### Data Export

calca-Plus exports the most important values in a variable. These values can be
used by other programs, provided calca-Plus is running. In the display window
the values should only be shown, not recalculated.

```lua
-- Declaration:
local calcaData = _G["calca-Plus_G"] -- Data from calca-Plus
```

```lua
-- Example for telemetry window:
if calcaData then
lcd.drawText(80, 26, string.format("%d%%", calcaData.remainingPercent), FONT_NORMAL)
end
```

Provided data:

| Variable | Description |
| --- | --- |
| `calcaData.batteryCapacity` | Battery size in mAh |
| `calcaData.remainingPercent` | Battery remaining capacity in % |
| `calcaData.consumedCapacity` | Consumed energy in mAh |
| `calcaData.actualCurrent` | Present current in A |
| `calcaData.uSmooth` | Resting voltage per cell in V |
| `calcaData.batteryTempCore` | Battery core temperature in °C |
| `calcaData.mainAlarmPercent` | Main alarm in % |
| `calcaData.preAlarmPercent` | Pre-alarm in % |

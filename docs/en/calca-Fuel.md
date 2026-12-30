# calca-Fuel

[← All apps](../../README.en.md) · [Installation](installation.md) · [Basics and input form](classic-apps.md) · [Deutsch](../de/calca-Fuel.md)

**Version v-2.3**

Consumption calculation for combustion models: methanol, gasoline and turbines (e.g. JetCat, Frank). Color displays only (DS/DC-16 II, 24, 24 II).

> **Important:** The throttle source must be set to PROPORTIONAL, otherwise it acts as a switch and the result is useless!

![calca-Fuel on the DC/DS-24, tank full](../bilder/calca-Fuel_DS24-100.png)

![calca-Fuel on the DC/DS-24 II, turbine idling](../bilder/calca-Fuel_DS24-II-84.png)

Top: the display on the DC/DS-24. Bottom: the DC/DS-24 II, whose larger window also shows the fill bar with the warning marker.

## Download

| Download | Description | File type |
|---|---|---|
| [calca-Fuel](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Fuel.zip) | Standard version for combustion models | compressed .lc file |
| [calca-Fuel Lua](../../calca-Fuel/calca-Fuel.lua) | Lua script to view or edit | uncompressed .lua file |

## Quick Installation

- Installation as for all calca programs
- The program appears at the bottom of the main menu
- On first launch, select engine type, tank size and throttle source
- The throttle source must be set to Proportional, otherwise the program calculates nonsense!
- Confirm the proportional safety prompt; the remaining inputs then appear
- Enter the consumption values (mL/min) at 100%, 75%, 50%, 25% and 0% throttle – a few measured points are enough
- Let «Streamline» interpolate the missing values (measured values are kept)
- Further settings as needed (main warning, safety / reset / announcement switch, alt tank)
- Create a telemetry window

## Operation

Fuel consumption is calculated continuously from the throttle position. For turbines, consumption only starts counting after release via the safety switch (with start sequence); for methanol and gasoline engines it follows the configured values. The display shows the remaining amount large and color-coded as a percentage, with the fuel used (Used) and current flow rate (Flow) in small text alongside.   
When the remaining amount reaches the pre-alarm, the display turns orange; at the main alarm it turns red. Audibly, a cue sounds at 50%, a discreet pre-alarm shortly before the main alarm, and a distinctive melody at the main alarm.   
In «Multiple flights» mode the remaining amount is kept across several flights; the reset switch sets the tank back to full. An optional second tank can be selected via a switch.

## Data Export

calca-Fuel exports the most important values in a variable. These values can be used by other programs, provided calca-Fuel is running.

```lua
-- Declaration:
local fuelData = _G["calca-Fuel_G"] -- Data from calca-Fuel
```

```lua
-- Example for a telemetry window:
if fuelData then
lcd.drawText(80,26,fuelData.remainingPercent,FONT_NORMAL)
end
```

Provided data:

| Variable | Description |
|---|---|
| `fuelData.tankCapacity` | Tank size in mL |
| `fuelData.remainingPercent` | Remaining amount in % |
| `fuelData.fuelUsed` | Fuel consumed in mL |
| `fuelData.fuelFlow` | Current flow rate in mL/min |
| `fuelData.mainAlarmPercent` | Main alarm in % |
| `fuelData.preAlarmPercent` | Pre-alarm in % |

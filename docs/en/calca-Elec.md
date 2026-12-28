# calca-Elec

[← All apps](../../README.en.md) · [Installation](installation.md) · [Basics and input form](classic-apps.md) · [Deutsch](../de/calca-Elec.md)

**Version v-8.2**

Successor to calCa-Elec E42 and v5.0. For color displays only!

> **Important:** Different methods are used for the calculation, but the result is essentially the same. All settings must be re-entered!

![calca-Elec on the DS-16 II, battery full](../bilder/calca-Elec_DS16E-II-100.png) ![calca-Elec on the DS-16 II, motor running](../bilder/calca-Elec_DS16-II-63.png) ![calca-Elec on the DS-16 II, pre-alarm](../bilder/calca-Elec_DS16-II-29.png)

![calca-Elec on the DS-24 II, battery full](../bilder/calca-Elec_DS24E-II-100.png) ![calca-Elec on the DS-24 II, main alarm](../bilder/calca-Elec_DS24-II-25.png)

## Download

| Download | Description | File type |
|---|---|---|
| [calca-Elec](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Elec.zip) | Standard version for electric models | compressed .lc file |
| [calca-Elec Lua](../../calca-Elec/calca-Elec.lua) | Lua script for viewing or editing | uncompressed .lua file |

## Quick Installation

- Installation as with all calca programs
- The program appears at the very bottom of the main menu
- On first launch, select the battery size and throttle input
- The throttle input must be set to Proportional, otherwise the program calculates nonsense!
- Once the throttle input has been selected, the remaining inputs appear automatically
- –> minor bug: only after the form has been closed once with «Ok» does the option for a momentary or 2-way switch appear below the battery switch
- To save time or as a demo, have the battery-adapted default values recalculated (all throttle values are overwritten!)
- Overwrite the five throttle values with measured values (recommended!)
- Further settings as required
- Create telemetry window

## Operation

The consumed current is calculated throughout the entire flight time. As long as the motor safety switch is enabled, the idle value is used, otherwise the current throttle position. The consumed current is displayed in small text, while the calculated remaining capacity is shown in large, color-coded text. When the set alarm value is reached, the percentage display changes to red, and to orange 5% before (pre-alarm). There are three different audio notifications: «50%» when remaining capacity reaches 50%. This announcement has proven useful as a small «wake-up call» in practice. 5% before the set alarm, the pre-alarm sounds as a discrete «triple click». The main alarm sounds with a distinctive melody. In «Multiple Flights» operating mode, the consumed current is stored temporarily after the flight, allowing the battery to be used across multiple flights. It is important to define the reset switch and not forget to activate it when inserting a freshly charged battery.

## Data Export

calca-Elec exports the most important values in a variable. These values can be used by other programs, provided calca-Elec is running.

```lua
-- Declaration:
local calcaData = _G["calca-Elec_G"] -- Data from calca-Elec
```

```lua
-- Example for telemetry window:
if calcaData then
  lcd.drawText(80,26,calcaData.remainingPercent,FONT_NORMAL)
end
```

**Provided data:**

| Variable | Description |
|---|---|
| `calcaData.batteryCapacity` | Battery size |
| `calcaData.remainingPercent` | Battery remaining capacity in % |
| `calcaData.consumedCapacity` | Consumed energy in mAh |
| `calcaData.mainAlarmPercent` | Main alarm in % |
| `calcaData.preAlarmPercent` | Pre-alarm in % |

# calca-Plus

[← All apps](../../README.en.md) · [Installation](installation.md) · [Basics and input form](classic-apps.md) · [Deutsch](../de/calca-Plus.md)

**Version v-6.8**

## Download

| Download | Description | File type |
|---|---|---|
| [calca-Plus](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Plus.zip) | Standard version for electric propulsion with voltage sensor | compressed .lc file |
| [calca-Plus LUA](../../calca-Plus/calca-Plus.lua) | Lua script for viewing or editing | uncompressed .lua file |

*Only for transmitters from 2nd generation onwards (color display).*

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

It makes sense to run calca-Plus with at least a voltage sensor. Only then do its advantages over calca-Elec come into play. Optionally, a current sensor can be added, which also enables automatic current measurements on the ground and in the air.

The displayed battery temperature is calculated and is based on a standard temperature, which can also be adjusted in the form. When the limit is reached, an alarm is triggered.

Two voltages are displayed. In small print the currently measured voltage for a single cell, and in larger print at the top left the calculated resting voltage, also for a single cell. This is the voltage a single cell should show after a resting period. A limit can be set for the cell resting voltage, which triggers a pre-alarm and a main alarm. For clear distinction, the main alarm is modelled on a cuckoo.

After the entered C-value for the selected battery, a calculated C-value is shown in brackets over the course of the flight. This function is still somewhat experimental and still needs to be tested by me. At the moment the cold weather needed for it is still missing.

The consumed current is calculated throughout the entire flight time. As long as the motor safety switch is switched on, the idle value is used, otherwise the current throttle position. The consumed current is shown in small print on the display, the calculated remaining capacity in large, colour-coded print. When the set alarm value is reached, the percentage display turns red, and 5% before that orange (pre-alarm).   
Acoustically there are three different signals: «50%» when the remaining capacity reaches 50%. In practice this announcement has proven to be a small «wake-up call». 5% before the set alarm, the pre-alarm sounds as a discreet «triple-click». The main alarm sounds with a distinctive melody.

If the remaining capacity is queried with a switch, the calculated cell resting voltage is also announced.

## Data Export

calca-Plus exports the most important values in a variable. These values can be used by other programs, provided calca-Plus is running. In the display window the values should only be shown, not recalculated.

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
|---|---|
| `calcaData.batteryCapacity` | Battery size in mAh |
| `calcaData.remainingPercent` | Battery remaining capacity in % |
| `calcaData.consumedCapacity` | Consumed energy in mAh |
| `calcaData.actualCurrent` | Present current in A |
| `calcaData.uSmooth` | Resting voltage per cell in V |
| `calcaData.batteryTempCore` | Battery core temperature in °C |
| `calcaData.mainAlarmPercent` | Main alarm in % |
| `calcaData.preAlarmPercent` | Pre-alarm in % |

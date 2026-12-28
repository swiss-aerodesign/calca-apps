# Classic calca apps

[← All apps](../../README.en.md) · [Installation](installation.md) · [Deutsch](../de/klassische-apps.md)

Basics of the classic calca apps and an explanation of the input form.

## Description

Lua script programs for Jeti transmitters that calculate and display the remaining capacity of propulsion systems. The programs show the current capacity status on the transmitter display and provide acoustic warnings when critical thresholds are reached.

**calca-Gas** was developed specifically for combustion engine models, particularly turbine jets, and calculates kerosene consumption during flight. It also runs on older 1st generation transmitters.

The three electric programs differ in complexity and hardware requirements:

- **calca-Plus** offers extended functionality by integrating telemetry sensors
- **calca-El-M** also runs on older 1st generation transmitters with monochrome displays
- **calca-Elec** is the standard program for color display transmitters

## Background

To display the remaining capacity, sensors for electric propulsion systems or flow meters for combustion engines are available. However, these often require additional installation and can be expensive. For small aircraft, the extra weight and space required are also factors to consider. As a result, many pilots still rely on the simple «timer method» which can work if the flight style is consistent or the timer is set conservatively. However, using this method might lead to occasionally flying a battery completely empty or even requiring an emergency landing.

## The Solution for Jeti Pilots

The «calca» apps calculate consumption based on the position of the throttle stick. The accuracy depends on the quality of inputs and typically matches that of dedicated sensors. An exception is gasoline engines, where flow rates are less known and can vary significantly with the aircraft’s orientation. Jet engines with a linear throttle curve are easier to set up, as the consumption values are often provided in the manual for idle and full throttle, which can be directly adopted.

## Technical Details

The program defines the throttle characteristics of the propulsion system based on up to five measurement points. Potentially empty measurement points (defined as «-1» in the mask) are calculated by interpolating neighboring values. Subsequently, the curve is refined, and the throttle range is divided into 40 segments with interpolated values.

When the transmitter is turned on or the motor is running, the script calculates the consumed current or fuel amount every second based on the throttle position and adjusts the percentage representation of the remaining capacity. For electric propulsion systems, the voltage drop during flight is also taken into account. The definition is that a combustion engine has no consumption when the motor protection switch is off, while an electric propulsion system always has at least the consumption set at 0% throttle position, which typically corresponds to the receiver and servo idle current.

## Accuracy

The accuracy was tested over a year, with fully charged batteries at home used to determine differences between the actual values and the target values (stored in an Excel table). The results showed a variation of about +/- 2% between identical batteries, which was better than expected. Typically, the pilot flies until reaching 25% remaining capacity, resulting in a cell voltage of about 3.75 volts at home. This allows the batteries to be stored without requiring immediate recharging. Differences may be slightly larger with different batteries.

## Practical Use

For jet engines, settings can sometimes be directly taken from the manual. For electric models, the author initially flew with a temporary sensor to measure consumption more indirectly. Now, ground measurements with a clamp ammeter are sufficient.

For gasoline engines, obtaining precise consumption values can be challenging, and some experimentation might be necessary.

## Challenges

There are potential pitfalls. Forgetting to adjust the throttle stick proportionally can result in a significant error. Some controllers re-calibrate at the start of each flight, causing the motor to produce almost full power at 50% throttle stick position, rendering the calca script unusable. Additionally, the script could potentially crash, although it is rare. In such cases, the Lua program is simply terminated without warning.

## Safety

Lua programs run in a kind of «sandbox» and generally cannot cause harm to the transmitter. If they are faulty or consume too many resources, they are simply terminated. However, there can be issues with file access. Writing to a full or defective memory card, such as when trying to take a «print screen» during flight, can lead to freezing of the display and make it impossible to shut down the transmitter normally. However, the control of the model is unaffected, as it operates independently. Most file accesses occur at the end when shutting down the transmitter or switching models. In the development of the program, the transmitter occasionally crashed from such actions. In such situations, the transmitter battery can be reset, or a simpler method involving pressing and holding two buttons (e.g., «Power» and «Esc» on the DS16) for a few seconds can be used to recover.

## Input Form for the classic calca-Programs

Most options are self-explanatory, but here are some more details:

| Title | Selection | Description |
|---|---|---|
| Operating mode | Normal / Multiple Flights | The remaining capacity is stored temporarily for subsequent flights. When a fully charged battery is inserted, it must be manually reset to 100%. |
| Import | … | Most data and switches can be imported from calca-Plus or calca-Elec. |
| Toggle switch |  | When using different batteries, an input can be selected for switching. Tip: Logical switch that combines a momentary switch and a control stick movement with «And» logic. |
| Switch type | Momentary / 2-Way | Refers to the battery toggle switch, momentary or 2-way switch. |
| Throttle input |  | Must be switched to «Proportional»! (Otherwise a huge calculation error will occur) |
| New standard values? |  | Fills the following 5 measurement points with standard values based on the selected battery. This does not guarantee precise consumption calculation, but makes subsequent entries easier. |
| Current reduction flight |  | Reduces the subsequently entered current values by fixed percentages. The form always shows the entered values, but the reduced values are visible in the telemetry window. If measuring on the ground, the switch should be enabled. Experience shows that actual currents in the air are up to 20% lower. If measuring in flight, the switch should be disabled. |
| Measured values (5 items) |  | The 5 measured values should be measured on the ground or preferably in flight. Omitted values should be interpolated manually, but at least 0%, 50%, and 100% should be measured. |
| Correction (%) | +/- 10% | Once «>>Apply correction» is pressed, the 5 measured values are corrected by the entered percentage. |
| >> Apply correction |  | Must not be forgotten! The measured values are corrected and the correction (%) is reset to zero. |
| Capacity query |  | Preferably use a spring-loaded momentary switch, otherwise use pitch sensor or unused trim button. |

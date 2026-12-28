# calca-Box

[← All apps](../../README.en.md) · [Installation](installation.md) · [Deutsch](../de/calca-Box.md)

**Version v-3.5**

## Download

| Download | Description | File type |
|---|---|---|
| [calca-Box](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Box.zip) | Monitoring of receiver power supply | compressed .lc file |
| [calca-Box Lua](../../calca-Box/calca-Box.lua) | Lua script for transmitters from 2nd generation onwards | uncompressed .lua file |

*Only for transmitters from 2nd generation onwards (color display)!*

## Description

Graphic and numerical representation of Jeti Centralbox and similar dual-power supplies.   
Warning for exceeding or falling below threshold values.

![calca-Box telemetry window](../bilder/calca-Box_Anzeige.png)

Here is an example of the power supply for a large glider. Two LiFe batteries with 2S are used.

Similar to a LiPo tester, the capacity of the batteries is displayed in percentage. This percentage is calculated based on the voltage and is independent of the settings in the box. It is a current state! Furthermore, the individual supply voltages and the average cell voltage (calculated!) are displayed. The inputs for the number of cells and the alarm are shown in purple.

In the lower part, the current consumption is displayed, summed up as well as individually for battery A and B. In the bottom right, the display shows the maximum measured total current of a flight.

Acoustic warnings:

- High current at power-up (blocked landing gear, etc.)
- High continuous current (for approximately 1.5 seconds)
- High current peak
- Voltage alarm for receiver battery

The first time the alarm value is undershot, an audible announcement is made. If the second battery falls below the threshold, an additional warning tone is added.

The start-up current is monitored during the first 5 seconds after the model is switched on. If the telemetry drops out briefly in flight, the return of the values does not count as switching on. It only counts as switching on if the receiver was also disconnected for at least 3 seconds during the gap. The warning has its own sound (`A_init.wav`).

## Practice

The alarms are discrete, so it’s a good idea to try them out first by intentionally setting the thresholds too tight. Only the alarm for «High Startup Current» is sharp because it could indicate a blocked servo. Typically, immediate action must be taken.

During flight, I occasionally hear the warning tone for high peak current when I execute a fast roll at high speed. Similarly, the warning for high continuous load comes when I fully extend the butterfly and am still a bit too fast.

Once everything is set up and working, you can adjust the thresholds to be more realistic so that no warning tones occur during normal flight.

> **Limitation:** Lithium iron and lithium-ion batteries have the property that they maintain a constant voltage over a wide range. In addition, the voltage measurement of the Centralbox is only accurate to one-tenth of a volt, which means that the display between approximately 30 and 90% is very rudimentary, while with lithium polymer batteries, the trend is displayed very nicely. Nevertheless, the display is much more meaningful again below about 30%, and therefore still of great use.

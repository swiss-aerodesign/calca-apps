# calca-Log

[← All apps](../../README.en.md) · [Installation](installation.md) · [Deutsch](../de/calca-Log.md)

**Version v-2.1**

Flight data recorder for calca-Plus. For transmitters with a colour display (DS/DC-14/16 and DS/DC-24).

During the flight calca-Log records the values of calca-Plus five times per second to a CSV file on the transmitter's SD card: throttle position, voltage, measured and calculated current, remaining capacity and the calculated battery temperatures. The temperature of a sensor of its own is added. The app is a tool for comparing the calculations of calca-Plus with measurements. It is not needed for normal flying.

> **Note:** calca-Log is really only meant for me as the developer. The recordings are CSV files and there is no evaluation software for them: I handed them to an AI each time and had it produce the evaluations. That is not practicable for the general user, so calca-Log does not make much sense for them.

> **Important:** calca-Log needs calca-Plus. If calca-Plus is not running, most of the values are missing.

In the variant «Plus, Box, Log», [calca-Deck](calca-Deck.md) shows the measured temperature and the state of the recording.

## Download

| Download | Description | File type |
|---|---|---|
| [calca-Log](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Log.zip) | Flight data recorder for calca-Plus | compressed .lc file |
| [calca-Log Lua](../../calca-Log/calca-Log.lua) | Lua script for viewing or editing | uncompressed .lua file |

## Quick Installation

- Installation as with all calca programs
- Create the file `batteries.csv` in the folder `Apps/calca-Log` on the transmitter (see below)
- Open calca-Log in the main menu and select the battery and the motor safety switch
- If required, select the temperature sensor and the cooling (1 to 5)
- Create telemetry window

## Battery list

The batteries are listed in the file `Apps/calca-Log/batteries.csv`, which is maintained on the computer. There is one line per battery with five comma-separated fields: number, manufacturer, designation, cycles and effective C-value. The last two fields may be left empty. calca-Log reads the cell count and the capacity from the designation, which therefore has to contain details such as «8S» and «5300mAh». Lines beginning with `#` are comments.

```
# number,manufacturer,designation,cycles,C-value
01,Manufacturer A,5300mAh 8S 35C,42,30
02,Manufacturer B,5000mAh 6S 60C,,
```

## Recording

Once a battery is selected, recording is armed. The motor safety switch being on means «secured». Recording starts as soon as the drive is armed. It continues after the drive has been secured, so that the cooling of the battery is captured as well, and ends when the transmitter is switched off, when the model is changed or when the drive is armed the next time.

Each flight produces a file `Apps/calca-Log/Logs/flight_NNN.csv`. The header holds the date, battery, cooling and ambient temperature, followed by the measured values:

| Column | Meaning |
|---|---|
| `t_ms` | time since the start in milliseconds |
| `throttle` | throttle position in % |
| `uRaw_cell` | measured voltage per cell in V |
| `I_A` | measured current in A |
| `T_C` | measured temperature in °C (own sensor) |
| `capRem_pct` | remaining capacity in % |
| `I_A_calc` | calculated current in A |
| `T_C_calc` | calculated temperature of the battery surface in °C |
| `T_C_peak` | calculated temperature in the core of the battery in °C |
| `c_dyn` | calculated C-value (dynamic load capability, unfiltered) |
| `uSmooth` | smoothed cell voltage in V |
| `armed` | 1 = drive armed, 0 = secured |

«Reset counter» makes the numbering of the files start at 1 again. Existing files are not deleted, but they are overwritten by new recordings with the same number.

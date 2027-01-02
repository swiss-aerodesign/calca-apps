# calca – Lua apps for Jeti transmitters

[Deutsche Version](README.md)

Lua apps by Walter Lötscher for Jeti DC/DS transmitters: remaining capacity of battery and tank without a sensor in the model, monitoring of the receiver power supply, altitude and speed announcements, and a full-screen display.

## Lua Apps for Jeti Transmitters

Lua is a lightweight scripting language that Jeti introduced with firmware version 4.22 at the end of 2016 for their DC/DS transmitters. Initially, Lua was only available for the DC-24, but was later extended to the DC/DS-16 and DC/DS-14 as well.

With Lua apps, pilots can customize their transmitter: display telemetry data in new ways, perform custom calculations, show pre-flight checklists, or configure voice announcements. The programs run directly on the transmitter and enable functions that would not be possible or would be cumbersome to implement with standard settings.

Typical applications include battery monitoring with remaining capacity calculation, variometer analysis, timer functions, or displaying sensor data in custom telemetry windows.

> **Important:** Use at your own risk. I assume no liability or warranty, neither for the operation nor for the user manual!

## The apps

### Classic calca apps

They calculate the remaining capacity of the drive from the throttle position and raise an alarm before the battery or tank is empty. The [basics and the input form](docs/en/classic-apps.md) are described on a page of their own.

| App | Purpose | Transmitters | Version |
|---|---|---|---|
| [calca&#8209;Elec](docs/en/calca-Elec.md) | Remaining capacity for electric models | colour display only | v-8.2 |
| [calca&#8209;Plus](docs/en/calca-Plus.md) | like calca-Elec, plus a voltage sensor and optionally a current sensor | 2nd generation onwards (colour display) | v-6.9 |
| [calca&#8209;Fuel](docs/en/calca-Fuel.md) | Consumption calculation for methanol, petrol and turbines | colour display only (DS/DC-16 II, 24, 24 II) | v-2.3 |

### Special apps

| App | Purpose | Transmitters | Version |
|---|---|---|---|
| [calca&#8209;Speed](docs/en/calca-Spd.md) | Evaluation for a speed sensor (Pitot or TEK), warning before the minimum speed | 2nd generation onwards | v-1.5 |
| [calca&#8209;Box](docs/en/calca-Box.md) | Monitoring of the receiver power supply (Jeti Centralbox and similar) | 2nd generation onwards (colour display) | v-3.5 |
| [calca&#8209;Water](docs/en/calca-Wat.md) | for gliders with water ballast | all transmitters | v-1.1 |
| [calca&#8209;Peak](docs/en/calca-Peak.md) | automatic altitude callout, bridges telemetry gaps | optimised for colour display | v-2.0 |
| [calca&#8209;Deck](docs/en/calca-Deck.md) | Full-screen display for the calca programs | DS/DC-24 and 24 II | v-4.4 |
| [calca&#8209;Log](docs/en/calca-Log.md) | Flight data recorder for calca-Plus, a tool for the developer | colour display | v-2.1 |

### Apps for older transmitters

| App | Purpose | Transmitters | Version |
|---|---|---|---|
| [calca&#8209;El&#8209;M](docs/en/calca-El-M.md) | simple version of calca-Elec | monochrome display | v-7.2 |
| [calca&#8209;Gas](docs/en/calca-Gas.md) | Consumption calculation for combustion models | also 1st generation transmitters | v-5.2 |

## Download and installation

The apps are available as zip files in the folder [downloads](downloads); the links are on each app's page. The [installation guide](docs/en/installation.md) explains how to get them onto the transmitter.

## For developers

Each app has its own folder, laid out as on the transmitter's SD card. The contents of an app folder are copied unchanged to `Apps`.

```
calca-Plus/
  calca-Plus.lua     source code
  calca-Plus.lc      compiled version for the transmitter
  calca-Plus/        language file (.jsn) and audio files (.wav)
```

The `.lc` files are compiled for the transmitter (Lua 5.3, 32 bit) and each belongs to the `.lua` next to it. The interfaces through which other apps can read the values of the calca apps are described in [docs/entwickler/Export-Schnittstelle.md](docs/entwickler/Export-Schnittstelle.md) (in German).

## Licence

[MIT licence](LICENSE). Use at your own risk, without liability or warranty.

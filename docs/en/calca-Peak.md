# calca-Peak

[← All apps](../../README.en.md) · [Installation](installation.md) · [Deutsch](../de/calca-Peak.md)

**Version v-2.0**

## Download

| Download | Description | File type |
|---|---|---|
| [calca-Peak](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Peak.zip) | optimized for color Display | compressed .lc file |
| [calca-Peak Lua](../../calca-Peak/calca-Peak.lua) | Lua Script | uncompressed .lua file |

*rather small file, could work with old generation transmitters*

## Description

Automatic altitude callout at preselected intervals. Optionally as a bare number. During telemetry gaps, the altitude continues to be calculated using the usually more stable vario. If the vario fails as well, the app enters «DR» mode (Dead Reckoning – the altitude keeps being counted blindly) for about 10 seconds, after which the audio warning «Altimeter failure» is played. After the flight, the quality of the sensors and the use of DR mode can be read out on the bottom line. This must be done before switching off the receiver.

> **Note:** We have noticed that the unlocked Jeti altimeter shows longer dropouts in certain configurations. This makes it impossible for our tow and glider pilots to release at a specific altitude. This was the main reason why I developed this Lua program.

![calca-Peak telemetry window](../bilder/calca-Peak_Anzeige.png)

**Displayed Telemetry**  
Status of Altimeter, Vario and DR (Dead Reckoning)  
Bottom Row: Quality of Altitude, Vario and DR usage

![calca-Peak form](../bilder/calca-Peak_Formular_en.png)

**Input Form**  
Sensors for Altitude and Vario  
Various operating modes; in the Example, Altitudes are only announced during climb  
Anticipation: For a precise Release Altitude, the start of the Altitude Callout can be advanced slightly

![calca-Peak after the receiver has been switched off](../bilder/calca-Peak_Empfaenger-aus.png)

After the receiver is switched off, the app behaves as if the sensors were lost in flight. Therefore, the quality must be read out beforehand if needed.

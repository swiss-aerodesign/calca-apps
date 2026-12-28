# calca-Speed

[← All apps](../../README.en.md) · [Installation](installation.md) · [Deutsch](../de/calca-Spd.md)

**Version v-1.5** · App file name: `calca-Spd`

<img src="../bilder/calca-Spd_Jets.jpg" alt="Four model jets on the airfield" width="600">

## Download

| Download | Description | File type |
|---|---|---|
| [calca-Speed](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Spd.zip) | Evaluation for speed sensor (Pitot or TEK) | compressed .lc file |
| [calca-Speed Lua](../../calca-Spd/calca-Spd.lua) | Lua script for viewing or editing | uncompressed .lua file |

[▶ calca Speed video (YouTube)](https://www.youtube.com/watch?v=VZ1xiVLdZUk)

## Description

The YouTube demo shows that the program automatically distinguishes between the phases «Takeoff» and «Flight». During takeoff, «V1» (maximum speed for an aborted takeoff) and «rotate» (speed for liftoff) can be announced.

During the «Flight» phase, the approach to the critical minimum speed is indicated acoustically. If the speed drops below the critical threshold, the tones become noticeably more urgent.

If the flap switch is selected in the settings, different minimum speeds can be configured for different flap positions.

When used together with my app «calca-Fuel», the minimum speeds can be adjusted according to the aircraft’s weight. The entered values refer to a configuration with 20% remaining fuel. Between 0 and 100% tank fill, the speeds are increased or decreased depending on the entered percentage. A value of 5 to 10% has worked well for me with jets. For aircraft with petrol engines, I would leave the value at 0% and skip the weight correction.

## Installation

![calca-Speed form: sensors and flaps](../bilder/calca-Spd_Formular-1.png)

Select the speed sensor, then optionally choose the switch position for the flaps, so that two «x» are displayed when the flaps are retracted.

The source unit is always «meters per second» for Jeti, while for the GPS logger it is «km/h».

![calca-Speed form: audio, simulation](../bilder/calca-Spd_Formular-2.png)

If needed, assign a switch to mute the audio tones.

To test the functionality, select a switch for simulation and choose a rotary potentiometer for «Speed». The control (here «P7») must be set to proportional 0-100%.

![calca-Speed form: speeds](../bilder/calca-Spd_Formular-3.png)

Set the speeds. Leave «V1» and «rotate» at 0 if not required.

Under «Gradation» the warning levels can be made narrower or wider. A higher value will trigger the warning earlier.

![calca-Speed form: weight correction](../bilder/calca-Spd_Formular-4.png)

If calca-Fuel is installed, the warnings for the «Flight» phase can be adjusted with a weight correction. In this example, the minimum speed at full load and flaps 2 would be raised from 60 to approximately 62 km/h. With an empty tank, it would be around 59 km/h.

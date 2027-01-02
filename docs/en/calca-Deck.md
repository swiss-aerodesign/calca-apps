# calca-Deck

[← All apps](../../README.en.md) · [Installation](installation.md) · [Deutsch](../de/calca-Deck.md)

**Version v-4.4**

Full-screen display for the calca programs. For DS/DC-24 and DS/DC-24 II only.

calca-Deck shows the values of several calca apps together on the whole display: drive, receiver power supply, signal, speed and altitude. It calculates nothing itself but takes the values from the running calca apps. These therefore have to be installed and set up.

![calca-Deck, variant «Turbine: Fuel, Box, Spd»](../bilder/calca-Deck_Turbine-Fuel-Box-Spd_en.png) ![calca-Deck, variant «Electric: Plus»](../bilder/calca-Deck_Elektro-Plus.png) ![calca-Deck, variant «Electric: Plus, Box, Log»](../bilder/calca-Deck_Elektro-Plus-Box-Log.png)

In order: the variants «Turbine: Fuel, Box, Spd» (turbine jet with the turbine running and the acceleration bottom right), «Electric: Plus» and «Electric: Plus, Box, Log» with two receivers.

> **Important:** calca-Deck needs current versions of the other apps: calca-Elec v-8.1 or later, calca-Plus v-6.5 or later, calca-Fuel v-2.2 or later, calca-Box v-3.2 or later, calca-Peak v-1.9 or later, calca-Speed v-1.3 or later and calca-Log v-2.1 or later. With older versions some of the readings are missing. calca-Deck notices that an app has stopped with calca-Elec v-8.2 or later, calca-Plus v-6.8 or later, calca-Fuel v-2.3 or later, calca-Box v-3.5 or later, calca-Peak v-2.0 or later, calca-Speed v-1.5 or later and calca-Log v-2.1 or later.

The code of calca-Deck was created entirely with AI (Claude by Anthropic) to my specifications and tested by me.

## Download

| Download | Description | File type |
|---|---|---|
| [calca-Deck](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Deck.zip) | Full-screen display for DS/DC-24 and 24 II | compressed .lc file |
| [calca-Deck Lua](../../calca-Deck/calca-Deck.lua) | Lua script for viewing or editing | uncompressed .lua file |

## Quick Installation

- Installation as with all calca programs
- First set up the calca apps whose values are to be shown
- Open calca-Deck in the main menu and select the variant that fits the model
- Create the telemetry window «calca-Deck»; it takes up the whole display
- If required, create the second window «calca-Deck Statistics»

## Variants

The variant is selected per model in the menu. Its name states the type of drive and the calca apps whose values are shown.

| No. | Variant | Shows |
|---|---|---|
| 1 | Simple | transmitter values only: for models without telemetry and without a drive, for example slope gliders |
| 2 | Glider | like Simple, for gliders without further equipment |
| 3 | Glider: Peak | glider with a vario: the altitude from calca-Peak, large, at the top right |
| 4 | Glider: Box, Peak | glider with a dual power supply: calca-Box and the altitude |
| 5 | Glider: Box, Peak, Spd | in addition the speed from calca-Speed |
| 6 | Electric: Elec | drive from calca-Elec |
| 7 | Electric: Plus | drive from calca-Plus |
| 8 | Electric: Elec, Peak | plus the altitude from calca-Peak |
| 9 | Electric: Plus, Peak | plus the altitude from calca-Peak |
| 10 | Electric: Plus, Box | plus the power supply from calca-Box |
| 11 | Electric: Plus, Box, Peak | power supply and altitude |
| 12 | Electric: Plus, Box, Peak, Spd | power supply, altitude and the speed from calca-Speed |
| 13 | Electric: Plus, Box, Log | power supply and the measured temperature from calca-Log, for flights with the logger |
| 14 | Turbine: Fuel | turbine from calca-Fuel |
| 15 | Turbine: Fuel, Box | plus the power supply from calca-Box |
| 16 | Turbine: Fuel, Box, Spd | power supply and speed |
| 17 | Piston: Fuel | petrol or methanol engine from calca-Fuel |
| 18 | Piston: Fuel, Box | plus the power supply from calca-Box |
| 19 | Piston: Fuel, Box, Engine | plus RPM and temperatures |
| 20 | Piston: Fuel, Engine | RPM and temperatures, without calca-Box |

«Glider» stands for models without a drive; gliders with a motor use an «Electric» variant. All gliders show the flight time at the top left like «Simple». «Glider: Peak» shows, at the top right below the receiver voltage, the altitude, the vario with the flight mode, the marks Alt, Var and DR and the highest altitude of the flight («max …»). With calca-Box the altitude is at the bottom right as in the other variants.

«Engine» is not a calca program. The RPM and up to four temperatures come straight from telemetry; the sensors are assigned in the menu.

## Layout of the display

| Area | Contents |
|---|---|
| Top&nbsp;left | The drive. An instrument like a fuel gauge shows the remaining capacity or tank contents as a percentage (red, orange, green). Next to it is a bar for the current or the fuel flow; it is grey as long as the drive is secured. With «Simple» the flight time is shown here (see below). |
| Top&nbsp;right | Model name and receiver system: the receiver voltage with its lowest value. Variants with Box show the two batteries and the total current from calca-Box here, «Fuel, Engine» shows RPM and temperatures. |
| Bottom&nbsp;left | Signal: the antenna values, with the Q values in small print below |
| Bottom&nbsp;centre | Speed from calca-Speed with the highest speed of the flight in brackets, with «Plus, Box, Log» the measured temperature from calca-Log, otherwise acceleration or model time |
| Bottom&nbsp;right | Altitude from calca-Peak with the flags Alt, Var and DR, otherwise acceleration or transmitter battery |

With «Simple» and with the gliders the flight time runs by itself, without a control and without any setting: it shows the duration of the flight that calca-Deck detects for the Statistics. Next to it is the state, «in flight» (green) or «on ground». After landing the duration stays until the next flight begins. Without a drive calca-Deck detects the end of the flight only after 60 seconds of strong signal; the clock keeps running that long and then goes back to the time until landing.

calca-Deck does not show the transmitter's timers: a Lua app cannot read them.

With «Fuel, Box, Engine» the Box is at the top right, so the RPM is shown bottom centre and the temperatures bottom right.

Next to the RPM and to every temperature calca-Deck shows the highest value of the flight in small type («max …»). After landing you see at once how high the engine revved and how warm each cylinder got. With three or four temperatures the maximum is above the upper row and below the lower row, otherwise below the value. The maxima start again when a flight begins and stay after the flight has ended; whatever the engine reaches on the ground afterwards no longer counts. Before the first flight they count from power-on. On the DS/DC-24 II the bottom strip of «Fuel, Box, Engine» is slightly taller with three or four temperatures; on the DS/DC-24 the rows are closer together.

For calca-Elec and calca-Plus the top left also shows the number and capacity of the selected battery, the remaining mAh and the present current. calca-Plus adds the resting voltage with a bar of its own, the C-value and the battery temperature. For calca-Fuel it is the tank number, the engine type, the remaining amount and the fuel flow.

The flags are the same as in the apps themselves: S or R for secured or armed, M for «Multiple flights», and the crossed-out loudspeaker symbol when the alarms are muted.

If one of the apps is not running or has stopped (for example after an error message), its cell shows the name of the app with the note «not running» after about three seconds, instead of the last values. If calca-Box delivers no voltage for a battery (receiver off), «---» is shown there. The speed shows «---» as long as no sensor is selected in calca-Speed; if the alarms of calca-Speed are switched off, the title of the cell says «alarm off».

### Signal

The Signal cell shows the antenna values of the receivers; with two receivers they are separated by a bar. These are the transmitter's raw values: two-digit numbers, higher is better. They are graded more finely than Jeti's own A1 and A2 display from 0 to 9. calca-Deck smooths them for the display so that the numbers stay steady. The signal quality Q of each receiver is shown in small print below.

### Acceleration

If the model carries a GPS logger or an Assist receiver, calca-Deck shows the acceleration whenever a cell at the bottom right or centre is free. Below the present value are the lowest and the highest value of the flight. The source is found automatically, but it can also be fixed or switched off in the menu.

### Logger

In the variant «Plus, Box, Log» the bottom centre shows the temperature that calca-Log measures with its own sensor. Below it is the state of the recording: «REC» with the elapsed time, «Log armed» (battery selected, recording starts when the drive is armed), «Log not armed» or «Log ERROR». If calca-Log is not running, the cell shows a note.

### Model time

The model time is the «Model Time» from the transmitter's system menu. calca-Deck reads it from the model file at power-on; it does not keep running during the flight.

## Statistics

The second window «calca-Deck Statistics» is for reviewing the flight afterwards. There is one row per value: on the left the label with the highest and the lowest value, on the right the course during the flight. The curves show the mean value, the muted band behind them the peaks. A mark on the baseline shows each minute. The review remains until the next flight begins.

There are four rows at most, five on the DS/DC-24 II. Whatever the model provides is used in this order:

| Priority | Row | Source |
|---|---|---|
| 1 | Signal | mean of the antenna values of all connected receivers (two or four antennas). It is a rough overview; the details are in the transmitter's log. |
| 2 | Receiver | receiver voltage, the lower one with two receivers. The scale covers only the range of the flight so that dips are visible. |
| 3 | Drive | current from calca-Elec or calca-Plus, or fuel flow from calca-Fuel |
| 4 | Box current | total current of both inputs from calca-Box |
| 5 | Speed | speed from calca-Speed, otherwise a speed sensor of the model. The airspeed takes precedence. If it is not delivered, or if there is only a GPS, the GPS speed is used; the row is then called «GPS» because it is the speed over ground. |
| 6 | Altitude | altitude from calca-Peak, otherwise an altitude sensor of the model. The altitude of a sensor counts from the start of the flight. |
| 7 | Acceleration | the same source as in the acceleration cell |

With fewer rows they are taller and fill the page. calca-Deck finds the sensors for speed and altitude by itself, by the label and unit of the telemetry value. If it finds the wrong one or none, the source can be chosen in the menu.

![calca-Deck Statistics, electric model](../bilder/calca-Deck_Statistics-Elec.png) ![calca-Deck Statistics, turbine jet with Box and two receivers](../bilder/calca-Deck_Statistics-Fuel-Box.png)

On the left an electric model with calca-Elec, on the right a turbine jet with calca-Fuel, calca-Box and two receivers (German display). The pictures still show the layout up to v-3.7 with one row per receiver.

calca-Deck detects by itself when the model is flying. With a drive the flight begins when the current or the fuel flow stays above 40 % of the full-throttle value for two seconds, and ends when the drive is secured or shut down. In the variant «Simple» the antenna values count: the flight begins as soon as the weakest value stays below 30 for one second, and ends when it has not dropped below 30 for 60 seconds. There the review therefore begins a little after take-off.

If the drive app has no safety switch, the flight ends as with «Simple» by the antenna values; in addition the throttle has to stay at idle (10 % at most) during these 60 seconds. In all variants the flight also ends when no receiver has been connected for 30 seconds. The waiting time does not count as flight: flight time, extreme values and curves reach up to its beginning. Readings taken without a connection to the receiver do not count towards the extreme values; the gap remains visible in the curve.

## Settings

| Title | Description |
|---|---|
| Variant | See above. It is stored per model. |
| ENGINE | Only for variants with Engine: sensors for RPM and for up to four temperatures |
| Acceleration | Source: «Automatic» (GPS logger, otherwise Assist), «Off» or a specific telemetry value |
| STATISTICS | Source for the speed and for the altitude: «Automatic», «Off» or a specific telemetry value |
| Display background | Black or white |
| Demo values (test) | Shows sample values so that the display can be judged without a model |

![calca-Deck, menu, top](../bilder/calca-Deck_Menu-1.png) ![calca-Deck, menu, bottom](../bilder/calca-Deck_Menu-2.png)

The menu of calca-Deck, upper and lower part. The picture of the lower part still shows the state up to v-4.0 with the reset control of the stopwatch; this section no longer exists.

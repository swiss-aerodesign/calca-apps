# calca-Water

[← All apps](../../README.en.md) · [Installation](installation.md) · [Deutsch](../de/calca-Wat.md)

**Version v-1.1** · App file name: `calca-Wat`

<img src="../bilder/calca-Wat_Blanik.jpg" alt="Glider dumping water ballast" width="600">

## Download

| Download | Description | File type |
|---|---|---|
| [calca-Water](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Wat.zip) | Version for all transmitters | compressed .lc file |
| [calca-Water_LUA](../../calca-Wat/calca-Wat.lua) | Lua script | uncompressed .lua file |

## For gliders with water ballast

![calca-Water telemetry window before the first cycle](../bilder/calca-Wat_Anzeige-0.png)

A small and simple app that also works on first-generation transmitters. It supports the pilot with announcements and audio tones.

## Initial Situation

The glider contains a water pump that is controlled like a servo. For ground testing, a short press of a button is sufficient, while pressing another button triggers a sequencer that runs the pump for a defined period of time.

It is important that the sequencer does not control the pump directly (leave the channel assignment empty!), but is processed via a logical switch. In the logical switch, the sequencer and test switch are combined using an «Or» function. Then in the menu «Function and Control Assignment», the logical switch is entered as the control for the pump.

## Setup

![calca-Water telemetry window after the first cycle](../bilder/calca-Wat_Anzeige-1.png)

In the example on the left, the first cycle was selected by pressing a button. An announcement «1» is played, followed by the sound of flowing water. On the display, one portion is deducted from the ballast (in this example 500 ml or approximately 500 g).

With a second push button we perform a ground test. Since it is a small amount, this is not taken into account in the app. However, the activation is also confirmed acoustically with a short «drip» sound.

![calca-Water in the transmitter's main menu](../bilder/calca-Wat_Hauptmenu.png)

After installation and setting up the window, the app can be accessed from the main menu…

![calca-Water form](../bilder/calca-Wat_Formular.png)

…and here you can select the two switches as well as the quantities. In this example, I am using the two unused trim buttons of the throttle. For the water switch, activation at +100%, and for the test switch at -100%.

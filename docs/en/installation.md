# Installing the Lua apps

[← All apps](../../README.en.md) · [Deutsch](../de/installation.md)

## Download

The apps are available as zip files in the folder [downloads](../../downloads), one file per app. For example for calca-Elec:

| File | Contents |
|---|---|
| `downloads/calca-Elec.zip` | compressed `.lc` file and the folder `calca-Elec` with the support files: this goes onto the transmitter |
| `calca-Elec/calca-Elec.lua` | uncompressed `.lua` file, for viewing or editing only. It is stored directly in the repository and needs no zip file. |

The links to both files are on each app's page.

## Installing my Lua Apps

After downloading the zip file, extract it and copy the contents to the «Apps» folder on the Jeti transmitter.

Typically, this includes a script file with the .lc extension and a folder containing a .jsn file and additional support files.

Ultimately, the executable .lc file and the folder must be located directly in the «Apps» folder on the Jeti transmitter. The folder must not be renamed, and the contents must be complete!

The additionally offered file with the .lua extension does not need to be copied to the transmitter—it is provided for information only, as the .lc file is compressed and not suitable for viewing.

Once the files are on the transmitter, the connection to the computer can be disconnected and the transmitter started normally. In the main menu, select «User Applications» under «Advanced Properties». Pressing the button below the «+» sign opens the file manager, where you select the corresponding app and confirm with «Ok». The app is now installed and appears at the bottom of the main menu. Clicking on the app in the main menu opens its settings.

Each of my apps has at least one telemetry window, which must also be installed first. To do this, select «Timers/Sensors» in the main menu, then «Displayed Telemetry». Press the third button below the «+» sign, select «Lua» and the corresponding window. It can then be moved to the desired position using the arrow keys. (calca-Plus can display two windows, while the other applications have one each)

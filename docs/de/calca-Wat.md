# calca-Water

[← Alle Apps](../../README.md) · [Installation](installation.md) · [English](../en/calca-Wat.md)

**Version v-1.1** · Dateiname der App: `calca-Wat`

<img src="../bilder/calca-Wat_Blanik.jpg" alt="Segler lässt Wasserballast ab" width="600">

## Download

| Download | Beschreibung | Dateityp |
|---|---|---|
| [calca-Water](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Wat.zip) | Version für alle Sender | komprimierte .lc Datei |
| [calca-Water_LUA](../../calca-Wat/calca-Wat.lua) | Lua Script | unkomprimierte .lua Datei |

## Für Segler mit Wasser-Ballast

![calca-Water, Telemetriefenster vor dem ersten Zyklus](../bilder/calca-Wat_Anzeige-0.png)

Eine kleine und einfache App, welche auch auf den Sendern der ersten Generation funktioniert. Sie unterstützt den Piloten mit Hinweisen und akustischen Tönen.

## Ausgangslage

Im Segler befindet sich eine Wasserpumpe, welche wie ein Servo angesteuert wird. Für den Test am Boden reicht ein kurzer Druck auf einen Knopf, während man mit dem anderen Drucktaster einen Sequenzer auslöst, welcher die Pumpe während einer definierten Zeit in Betrieb setzt.

Wichtig ist, dass der Sequenzer nicht direkt die Pumpe ansteuert (Beeinflussung Kanal frei lassen!), sondern mit einem logischen Schalter verarbeitet wird. Im logischen Schalter werden Sequenzer und Testschalter mit einer «Or» Funktion zusammen geführt. Dann im Menu «Funktions und Geberzuordnung», wird der logische Schalter als Geber für die Pumpe eingetragen.

## Installation und Einrichten

Installation und Darstellung des Displays wie [hier](installation.md) beschrieben.

![calca-Water, Telemetriefenster nach dem ersten Zyklus](../bilder/calca-Wat_Anzeige-1.png)

Im Beispiel links wurde mit einem Druckknopf der erste Zyklus ausgewählt. Es erfolgt eine Ansage «1», sowie das Geräusch von fliessendem Wasser. Auf dem Display wird vom Ballast eine Portion abgezogen (im Beispiel 500mL oder ca. 500g).

Mit einem zweiten Drucktaster machen wir jeweils einen Test am Boden. Da es sich um eine kleine Menge handelt wird dies in der App nicht weiter berücksichtigt, hingegen wird die Auslösung ebenfalls akustisch bestätigt, dies mit einem kurzen «Tropfen».

![calca-Water im Hauptmenü des Senders](../bilder/calca-Wat_Hauptmenu.png)

Nach der Installation und Einrichtung des Fensters kann man die App im Hauptmenu aufrufen…

![calca-Water, Formular](../bilder/calca-Wat_Formular.png)

…und hier die zwei Schalter, sowie die Mengen auswählen.   
In diesem Beispiel verwende ich die zwei ungenutzten Trimmknöpfe der Motordrossel. Für den Wasserschalter Auslösung bei +100% und für den Testschalter bei -100%.

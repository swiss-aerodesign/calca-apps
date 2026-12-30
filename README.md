# calca – Lua-Apps für Jeti-Fernsteuerungen

[English version](README.en.md)

Lua-Apps von Walter Lötscher für Jeti DC/DS-Sender: Restkapazität von Akku und Tank ohne Sensor im Modell, Überwachung der Empfänger-Stromversorgung, Ansagen von Höhe und Geschwindigkeit sowie eine Vollbild-Anzeige.

## Lua Apps für Jeti Fernsteuerungen

Lua ist eine leichtgewichtige Skriptsprache, die Jeti mit der **Firmware-Version 4.22 Ende 2016** für ihre DC/DS-Sender eingeführt hat. Zuerst war Lua nur für die DC-24 verfügbar, wurde dann aber auch auf die DC/DS-16 und DC/DS-14 ausgeweitet.

Mit Lua-Apps können Piloten ihre Fernsteuerung individuell erweitern: Telemetriedaten auf neue Art darstellen, eigene Berechnungen durchführen, Checklisten vor dem Flug anzeigen oder Sprachansagen konfigurieren. Die Programme laufen direkt auf dem Sender und ermöglichen Funktionen, die mit den Standard-Einstellungen nicht oder nur umständlich realisierbar wären.

Typische Anwendungen sind Akkuüberwachung mit Restkapazitätsberechnung, Variometer-Auswertungen, Timer-Funktionen oder die Darstellung von Sensordaten in benutzerdefinierten Telemetrie-Fenstern.

> **Wichtig:** Der Einsatz erfolgt unter eigener Verantwortung. Ich übernehme keinerlei Haftung oder Garantie, weder für den Betrieb noch für die Bedienungsanleitung!

## Die Apps

### Klassische calca-Apps

Sie berechnen die Restkapazität des Antriebs aus der Stellung der Drossel und geben Alarm, bevor Akku oder Tank leer sind. Die [Grundlagen und das Eingabeformular](docs/de/klassische-apps.md) sind auf einer eigenen Seite beschrieben.

| App | Zweck | Sender | Version |
|---|---|---|---|
| [calca&#8209;Elec](docs/de/calca-Elec.md) | Restkapazität für Elektromodelle | nur Farbdisplay | v-8.2 |
| [calca&#8209;Plus](docs/de/calca-Plus.md) | wie calca-Elec, dazu mit Spannungssensor und optional Stromsensor | ab 2. Generation (Farbdisplay) | v-6.8 |
| [calca&#8209;Fuel](docs/de/calca-Fuel.md) | Verbrauchsberechnung für Methanol, Benzin und Turbinen | nur Farbdisplay (DS/DC-16 II, 24, 24 II) | v-2.3 |

### Spezial-Apps

| App | Zweck | Sender | Version |
|---|---|---|---|
| [calca&#8209;Speed](docs/de/calca-Spd.md) | Auswertung für Speed Sensor (Pitot oder TEK), Warnung vor der Minimalgeschwindigkeit | ab 2. Generation | v-1.5 |
| [calca&#8209;Box](docs/de/calca-Box.md) | Überwachung der Empfänger-Stromversorgung (Jeti Centralbox und ähnliche) | ab 2. Generation (Farbdisplay) | v-3.5 |
| [calca&#8209;Water](docs/de/calca-Wat.md) | für Segler mit Wasser-Ballast | alle Sender | v-1.1 |
| [calca&#8209;Peak](docs/de/calca-Peak.md) | automatische Ansage der Höhe, überbrückt Telemetrielücken | für Farbdisplay optimiert | v-2.0 |
| [calca&#8209;Deck](docs/de/calca-Deck.md) | Vollbild-Anzeige für die calca-Programme | DS/DC-24 und 24 II | v-3.7 |
| [calca&#8209;Log](docs/de/calca-Log.md) | Flugdaten-Recorder für calca-Plus, Werkzeug für den Entwickler | Farbdisplay | v-2.1 |

### Apps für ältere Sender

| App | Zweck | Sender | Version |
|---|---|---|---|
| [calca&#8209;El&#8209;M](docs/de/calca-El-M.md) | einfache Version von calca-Elec | Monochrom-Display | v-7.2 |
| [calca&#8209;Gas](docs/de/calca-Gas.md) | Verbrauchsberechnung für Verbrennermodelle | auch Sender der 1. Generation | v-5.2 |

## Download und Installation

Die Apps gibt es als ZIP-Dateien im Ordner [downloads](downloads); die Links stehen auf der Seite jeder App. Wie sie auf den Sender kommen, steht in der [Installationsanleitung](docs/de/installation.md).

## Für Entwickler

Jede App liegt in einem eigenen Ordner, aufgebaut wie auf der SD-Karte des Senders. Der Inhalt eines App-Ordners wird unverändert nach `Apps` kopiert.

```
calca-Plus/
  calca-Plus.lua     Quellcode
  calca-Plus.lc      kompilierte Version für den Sender
  calca-Plus/        Sprachdatei (.jsn) und Audiodateien (.wav)
```

Die `.lc`-Dateien sind für den Sender kompiliert (Lua 5.3, 32 Bit) und gehören jeweils zur `.lua` daneben. Die Schnittstellen, über die andere Apps die Werte der calca-Apps lesen können, sind in [docs/entwickler/Export-Schnittstelle.md](docs/entwickler/Export-Schnittstelle.md) beschrieben.

## Lizenz

[MIT-Lizenz](LICENSE). Der Einsatz erfolgt unter eigener Verantwortung, ohne Haftung und Garantie.

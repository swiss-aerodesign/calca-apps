# calca-Log

[← Alle Apps](../../README.md) · [Installation](installation.md) · [English](../en/calca-Log.md)

**Version v-2.1**

Flugdaten-Recorder für calca-Plus. Für Sender mit Farbdisplay (DS/DC-14/16 und DS/DC-24).

calca-Log zeichnet während des Fluges fünfmal pro Sekunde die Werte von calca-Plus in eine CSV-Datei auf der SD-Karte des Senders auf: Drosselstellung, Spannung, gemessener und berechneter Strom, Restkapazität und die berechneten Akkutemperaturen. Dazu kommt die Temperatur eines eigenen Sensors. Die App ist ein Werkzeug, um die Berechnungen von calca-Plus mit Messungen zu vergleichen. Für den normalen Flugbetrieb braucht man sie nicht.

> **Hinweis:** calca-Log ist eigentlich nur für mich als Entwickler gedacht. Die Aufzeichnungen sind CSV-Dateien, eine eigene Auswertesoftware gibt es dazu nicht: Ich habe sie jeweils einer KI gegeben und mir die Auswertungen machen lassen. Für den allgemeinen Benutzer ist das nicht praktikabel, deshalb macht calca-Log für ihn nicht allzu viel Sinn.

> **Wichtig:** calca-Log braucht calca-Plus. Läuft calca-Plus nicht, fehlen die meisten Werte.

[calca-Deck](calca-Deck.md) zeigt in der Variante «Plus, Box, Log» die gemessene Temperatur und den Zustand der Aufzeichnung an.

## Download

| Download | Beschreibung | Dateityp |
|---|---|---|
| [calca-Log](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Log.zip) | Flugdaten-Recorder für calca-Plus | komprimierte .lc Datei |
| [calca-Log Lua](../../calca-Log/calca-Log.lua) | Lua Script zur Ansicht oder Bearbeitung | unkomprimierte .lua Datei |

## Schnellinstallation

- Installation wie bei allen calca Programmen
- Im Ordner `Apps/calca-Log` auf dem Sender die Datei `batteries.csv` anlegen (siehe unten)
- calca-Log im Hauptmenu aufrufen und Akku sowie Motorsicherheits-Schalter wählen
- Bei Bedarf den Temperatursensor und die Kühlung (1 bis 5) wählen
- Telemetriefenster erstellen

## Akku-Verzeichnis

Die Akkus stehen in der Datei `Apps/calca-Log/batteries.csv`, die am Computer gepflegt wird. Pro Akku gibt es eine Zeile mit fünf durch Komma getrennten Feldern: Nummer, Hersteller, Bezeichnung, Zyklen und effektiver C-Wert. Die beiden letzten Felder dürfen leer bleiben. Zellenzahl und Kapazität liest calca-Log aus der Bezeichnung, sie muss deshalb Angaben wie «8S» und «5300mAh» enthalten. Zeilen, die mit `#` beginnen, sind Kommentare.

```
# Nummer,Hersteller,Bezeichnung,Zyklen,C-Wert
01,Hersteller A,5300mAh 8S 35C,42,30
02,Hersteller B,5000mAh 6S 60C,,
```

## Aufzeichnung

Ist ein Akku gewählt, ist die Aufzeichnung armiert. Der eingeschaltete Motorsicherheits-Schalter bedeutet «gesichert». Die Aufzeichnung beginnt, sobald der Antrieb scharf geschaltet wird. Sie läuft nach dem Sichern weiter, damit auch das Abkühlen des Akkus erfasst wird, und endet beim Ausschalten des Senders, beim Modellwechsel oder beim nächsten Scharfschalten.

Pro Flug entsteht eine Datei `Apps/calca-Log/Logs/flight_NNN.csv`. Im Kopf stehen Datum, Akku, Kühlung und Umgebungstemperatur, danach folgen die Messwerte:

| Spalte | Bedeutung |
|---|---|
| `t_ms` | Zeit seit Beginn in Millisekunden |
| `throttle` | Drosselstellung in % |
| `uRaw_cell` | gemessene Spannung pro Zelle in V |
| `I_A` | gemessener Strom in A |
| `T_C` | gemessene Temperatur in °C (eigener Sensor) |
| `capRem_pct` | Restkapazität in % |
| `I_A_calc` | berechneter Strom in A |
| `T_C_calc` | berechnete Temperatur der Akku-Oberfläche in °C |
| `T_C_peak` | berechnete Temperatur im Kern des Akkus in °C |
| `c_dyn` | berechneter C-Wert (dynamische Belastbarkeit, ungefiltert) |
| `uSmooth` | geglättete Zellspannung in V |
| `armed` | 1 = Antrieb scharf, 0 = gesichert |

Mit «Zähler zurücksetzen» beginnt die Nummerierung der Dateien wieder bei 1. Bestehende Dateien werden dabei nicht gelöscht, aber von neuen Aufzeichnungen mit derselben Nummer überschrieben.

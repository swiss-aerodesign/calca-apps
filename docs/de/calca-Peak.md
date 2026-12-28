# calca-Peak

[← Alle Apps](../../README.md) · [Installation](installation.md) · [English](../en/calca-Peak.md)

**Version v-2.0**

## Download

| Download | Beschreibung | Dateityp |
|---|---|---|
| [calca-Peak](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Peak.zip) | für Farbdisplay optimiert | komprimierte .lc Datei |
| [calca-Peak Lua](../../calca-Peak/calca-Peak.lua) | Lua Script | unkomprimierte Lua Datei |

*kleine Datei, funktioniert möglicherweise auch mit Sendern der ersten Generation*

## Beschreibung

Automatische Ansage der Höhe in vorgewählten Intervallen. Falls gewünscht als nackte Zahl. Bei Telemetrielücken wird die Höhe aufgrund des meist stabileren Varios weiter berechnet. Fällt zusätzlich das Vario aus, geht die App für ca. 10 Sekunden in den «DR» Mode (Dead Reckoning – die Höhe wird blind weitergezählt), danach kommt die Audio Warnung «Höhenmesser Ausfall».  
Nach dem Flug kann auf der untersten Linie die Qualität der Sensoren, sowie die Verwendung des DR Mode ausgelesen werden. Dies muss **vor dem Ausschalten** des Empfängers gemacht werden.

> **Hinweis:** Wir haben festgestellt, dass der freigeschaltete Jeti Höhenmesser in bestimmten Konfigurationen längere Aussetzer zeigt. Dies verunmöglicht unseren Schlepp- und Seglerpiloten das Ausklinken auf einer bestimmten Flughöhe. Dies war der Hauptgrund, warum ich dieses Lua-Programm entwickelt habe.

![calca-Peak, Telemetriefenster](../bilder/calca-Peak_Anzeige.png)

**Telemetrieanzeige**  
Status von Höhenmesser, Vario und DR (Dead Reckoning)  
Untere Reihe: Qualität von Höhe, Vario und Nutzung DR

![calca-Peak, Formular](../bilder/calca-Peak_Formular_de.png)

**Eingabeformular**  
Sensoren für Höhe und Vario  
Diverse Betriebsmodi, im Beispiel werden die Höhen nur im Steigflug angesagt  
Vorzündung: Für eine Punktgenaue Ausklinkhöhe, kann der Beginn der Höhenansage etwas vorverlegt werden

![calca-Peak nach dem Ausschalten des Empfängers](../bilder/calca-Peak_Empfaenger-aus.png)

Nach dem Ausschalten des Empfängers verhält sich die App so, wie wenn die Sensoren in der Luft verloren gehen. Deshalb muss die Qualität bei Bedarf vorher abgelesen werden.

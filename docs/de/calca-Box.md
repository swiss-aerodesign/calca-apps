# calca-Box

[← Alle Apps](../../README.md) · [Installation](installation.md) · [English](../en/calca-Box.md)

**Version v-3.5**

## Download

| Download | Beschreibung | Dateityp |
|---|---|---|
| [calca-Box](https://github.com/swiss-aerodesign/calca-apps/raw/main/downloads/calca-Box.zip) | Ueberwachung Empfänger Stromversorgung | komprimierte .lc Datei |
| [calca-Box Lua](../../calca-Box/calca-Box.lua) | Lua Script für Sender ab 2. Generation | unkomprimierte .lua Datei |

*Nur für Sender ab 2. Generation (Farb-Display)*

## Beschreibung

Grafische und numerische Darstellung von Jeti Centralbox und ähnlichen Doppelstrom Versorgungen. Warnung bei Ueber- oder Unterschreitung von Grenzwerten.

![calca-Box, Telemetriefenster](../bilder/calca-Box_Anzeige.png)

Hier das Beispiel der Stromversorgung für einen Grosssegler. Es werden zwei LiFe Akkus mit 2S verwendet.

Aehnlich wie bei einem Lipo Tester wird die Kapazität der Akkus in Prozent ausgegeben. Diese Prozentzahl wird anhand der Spannung gerechnet und ist **unabhängig von den Einstellungen in der Box**.   
Im weiteren sieht man die einzelnen Versorgungsspannungen sowie die durchschnittliche Zellspannung (gerechnet!). Ebenso der verwendete Akku Typ und die Anzahl Zellen.   
Mit der Akku Wahl ist man völlig frei, so habe ich bei einem meiner Flieger einen LiFe 2S beim ersten Eingang und ein BEC mit konstanter Spannung beim zweiten Eingang.

Im unteren Teil wird der Stromverbrauch ausgegeben, zusammengezählt wie auch einzeln für Akku A und B. Unten rechts die Anzeige des maximal gemessenen Gesamtstroms eines Fluges.

## Warnungen

- Farben für Spannung (grün-orange-rot)
- Akkustischer Spannungsalarm für Empfängerakku
- Hoher Strom beim Einschalten (blockiertes Fahrwerk etc.)
- Hoher kontinuierlicher Strom (während ca. 1.5 Sekunden)
- Hohe Stromspitze

Beim ersten Unterschreiten des Alarmwertes (Spannung) wird eine akustische Ansage ausgegeben. Fällt der zweite Akku unter den Schwellenwert, wird noch ein zusätzlicher Warnton vorangestellt.

Der Einschaltstrom wird in den ersten 5 Sekunden nach dem Einschalten des Modells überwacht. Setzt die Telemetrie im Flug kurz aus, gilt die Rückkehr der Werte nicht als Einschalten. Als Einschalten zählt sie nur, wenn während der Lücke auch der Empfänger mindestens 3 Sekunden nicht verbunden war. Die Warnung hat einen eigenen Ton (`A_init.wav`).

## Praxis

Die Alarme sind diskret, deshalb sollte man sie zunächst mal ausprobieren, indem die Grenzwerte bewusst zu knapp eingestellt werden. Einzig der Alarm für den «Hohen Einschaltstrom» ist knackig, denn dieser könnte auf ein blockiertes Servo hinweisen. In der Regel muss man sofort etwas unternehmen.  
Im Flug kommt bei mir zwischendurch der Hinweiston für hohen Spitzenstrom, wenn ich mit hoher Geschwindigkeit eine schnelle Rolle drehe. Ebenfalls kommt die Warnung für hohe Dauerlast, wenn ich Butterfly voll ausfahre und dabei noch etwas zu schnell bin.  
Wenn alles eingespielt ist und funktioniert, kann man die Grenzwerte etwas realistischer einstellen, damit beim normalen Flug keine Hinweistöne mehr kommen.

## Einschränkung

> **Wichtig:** Lithium Eisen und Lithium Ionen Akkus haben die Eigenschaft, dass sie über einen grossen Bereich eine konstante Spannung aufweisen. Zudem ist die Spannungsmessung der Centralbox nur auf ein Zehntelvolt genau was dazu führt, dass die Anzeige zwischen ca. 30 und 90% sehr rudimentär ist, während bei Lithium Polymer Akkus der Verlauf sehr schön dargestellt wird. Immerhin ist die Anzeige unter ca. 30% wieder wesentlich aussagekräftiger und somit trotzdem von grossem Nutzen.

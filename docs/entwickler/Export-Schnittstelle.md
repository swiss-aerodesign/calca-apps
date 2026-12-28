# Export-Schnittstelle der calca-Apps

Stand: 27. Dezember 2026

Sieben calca-Apps legen ihre Werte in einer globalen Lua-Tabelle ab. Jede andere App auf demselben Sender kann diese Tabellen lesen, zum Beispiel eine Display-App. calca-Deck holt alle seine Werte auf diesem Weg.

| App | Tabelle | Name für `declareGlobal` | Lebenszeichen ab |
|---|---|---|---|
| calca-Elec | `_G["calca-Elec_G"]` | `gCalcaElec` | v-8.2 |
| calca-Plus | `_G["calca-Plus_G"]` | `gCalcaPlus` | v-6.8 |
| calca-Fuel | `_G["calca-Fuel_G"]` | `gCalcaFuel` | v-2.3 |
| calca-Box | `_G["calca-Box_G"]` | `gCalcaBox` | v-3.5 |
| calca-Peak | `_G["calca-Peak_G"]` | `gCalcaPeak` | v-2.0 |
| calca-Spd | `_G["calca-Spd_G"]` | `gCalcaSpd` | v-1.5 |
| calca-Log | `_G["calca-Log_G"]` | `gCalcaLog` | v-2.1 (ohne Feld `heartbeat`) |

calca-El-M, calca-Gas und calca-Wat haben keine Export-Tabelle. calca-Gas legt stattdessen sieben einzelne Globale an (`Calca_dispGas`, `Calca_selTank`, `Calca_throttle`, `Calca_sgBingo`, `Calca_sgKnockOff`, `Calca_sAcType`, `Calca_countdown`); das ist die alte Schnittstelle für Display-Apps.

Die älteren Beschreibungen [calca-Fuel_Datenexport.md](calca-Fuel_Datenexport.md) und [calca-Plus_Datenexport_Entwicklerdoku.md](calca-Plus_Datenexport_Entwicklerdoku.md) enthalten Beispiele für eigene Anzeigen. Ihre Feldlisten sind nicht mehr vollständig; massgebend ist dieses Dokument.

## Regeln für den Zugriff

- **Nur lesen.** Die Tabellen gehören der jeweiligen App. Ein fremder Schreibzugriff verfälscht deren Anzeige oder wird beim nächsten Durchlauf überschrieben.
- **Die Tabelle in jedem Durchgang neu holen** und auf `nil` prüfen. Beim Start des Senders kann die andere App noch nicht geladen sein.
- **Eine vorhandene Tabelle heisst nicht, dass die App läuft.** Stoppt der Sender eine App nach einer Fehlermeldung, bleibt ihre Tabelle mit den letzten Werten im Speicher. Ob die App noch läuft, zeigt das Lebenszeichen (nächster Abschnitt).
- **Felder können fehlen.** Ältere App-Versionen kennen neuere Felder nicht, einzelne Felder sind `nil`, solange kein Geber oder Sensor zugewiesen ist. Vor dem Rechnen mit `or` einen Ersatzwert einsetzen.
- **`%d` verlangt eine ganze Zahl.** `string.format("%d", 42.7)` löst in Lua 5.3 einen Fehler aus. Vor `%d` mit `math.floor(x + 0.5)` runden oder `%.0f` verwenden.
- Ab Firmware 6.03 bzw. 6.05 melden die Apps ihre Tabelle zusätzlich mit `declareGlobal` an (Namen siehe oben), sofern die Firmware diese Funktion kennt. Die Tabelle ist dieselbe.

## Lebenszeichen

Jede Tabelle hat ein Feld `metadata`:

| Feld | Typ | Bedeutung |
|---|---|---|
| `metadata.programName` | Text | Name der App, zum Beispiel `"calca-Plus"` |
| `metadata.version` | Text | Version der App, zum Beispiel `"v-6.8"` |
| `metadata.lastUpdate` | Zahl | `system.getTimeCounter()` in ms beim letzten Auffrischen |
| `metadata.heartbeat` | `true` oder fehlt | `true`: die App setzt `lastUpdate` als Erstes in jedem Loop |

Meldet eine App `heartbeat = true`, ändert sich `lastUpdate` mit jedem ihrer Durchläufe. Bleibt der Wert stehen, läuft die App nicht mehr. Ohne dieses Feld (ältere Versionen) ist `lastUpdate` kein verlässliches Lebenszeichen: calca-Plus frischte es bis v-6.7 nur auf, solange Strom floss, calca-Fuel bis v-2.2 einmal pro Sekunde und nur mit zugewiesenem Drosselgeber. calca-Log frischt `lastUpdate` seit v-2.1 in jedem Loop auf, meldet aber kein `heartbeat`.

calca-Deck prüft das so: Es merkt sich pro Quelle den zuletzt gesehenen Wert von `lastUpdate`. Hat er sich in 12 aufeinanderfolgenden eigenen Durchläufen im Abstand von 250 ms nicht geändert (3 s), gilt die App als stehengeblieben. Gezählt werden die eigenen Durchläufe und nicht die Zeit, weil bei einem kurzen Stillstand des ganzen Senders alle Apps gleichzeitig stehen.

```lua
local seen = {}      -- je Tabelle: letzter Wert von lastUpdate und Zähler

-- Einmal pro eigenem Durchlauf aufrufen. Liefert die Tabelle oder nil.
local function exportTable(name)
    local g = _G[name]
    if type(g) ~= "table" then return nil end
    local m = g.metadata
    if type(m) ~= "table" or m.heartbeat ~= true then return g end
    local s = seen[name]
    if s == nil then s = {last = nil, n = 0}; seen[name] = s end
    if m.lastUpdate ~= s.last then
        s.last, s.n = m.lastUpdate, 0
    elseif s.n < 12 then
        s.n = s.n + 1
    end
    if s.n >= 12 then return nil end       -- seit 12 Durchläufen kein Lebenszeichen
    return g
end
```

## Gemeinsame Felder der Antriebs-Apps

calca-Elec, calca-Plus und calca-Fuel benennen die folgenden Felder gleich. Eine Anzeige kann damit alle drei gleich behandeln; nur die Einheit unterscheidet sich (A bei Elec und Plus, mL/min bei Fuel).

| Feld | Einheit | Bedeutung | Aufgefrischt |
|---|---|---|---|
| `remainingPercent` | % | Reststand von Akku bzw. Tank | Elec: jeder Loop; Plus: solange Strom fliesst; Fuel: 1 s |
| `mainAlarmPercent` | % | Schwelle des Hauptalarms | wie oben |
| `preAlarmPercent` | % | Schwelle des Voralarms (Hauptalarm + 5) | wie oben |
| `loadAtThrottle` | A bzw. mL/min | Wert, der zur aktuellen Drosselstellung gehört, auch bei gesichertem Antrieb | Elec, Plus: jeder Loop; Fuel: 1 s |
| `loadAtFull` | A bzw. mL/min | Wert bei Vollgas | Elec, Plus: jeder Loop; Fuel: 1 s |
| `driveOff` | Wahrheitswert | `true` = Motor gesichert bzw. Triebwerk läuft nicht. Ohne Sicherheitsschalter bei Elec und Plus immer `false` | Elec, Plus: jeder Loop; Fuel: 1 s |
| `throttlePercent` | % | Drosselstellung 0 bis 100. Elec und Plus: `nil` ohne Drosselgeber | jeder Loop |
| `silent` | Wahrheitswert | `true` = Alarme stumm | Elec, Plus: jeder Loop; Fuel: 1 s |

## calca-Elec

`_G["calca-Elec_G"]`. Die Werte der ersten Tabelle werden in jedem Loop aufgefrischt.

| Feld | Einheit | Bedeutung |
|---|---|---|
| `batteryCapacity` | mAh | Kapazität des gewählten Akkus |
| `batteryCapacity1`, `batteryCapacity2` | mAh | Kapazität von Akku 1 und Akku 2 |
| `currentBattery` | 1 oder 2 | gewählter Akku |
| `batteryCells` | Zellen | immer 6 (calca-Elec kennt keine Zellenzahl) |
| `remainingPercent` | % | Restkapazität |
| `consumedCapacity` | mAh | verbrauchte Kapazität |
| `actualCurrent` | A | aktuell berechneter Strom (bei gesichertem Motor der Leerlaufwert) |
| `loadAtThrottle`, `loadAtFull`, `driveOff`, `throttlePercent`, `silent` | | siehe «Gemeinsame Felder» |
| `multipleFlights` | Wahrheitswert | `true` im Betriebsmodus «Mehrere Flüge» |
| `mainAlarmPercent`, `preAlarmPercent` | % | Alarmschwellen |

Dazu kommen die Einstellungen der App. Sie dienen dem Datenimport zwischen calca-Elec und calca-Plus:

| Feld | Bedeutung |
|---|---|
| `currentValues.idle`, `.low`, `.mid`, `.high`, `.full` | Strom in A bei 0, 25, 50, 75 und 100 % Drossel |
| `valueIsDefault[1..5]` | `true` = der Wert ist berechnet, `false` = gemessen (Reihenfolge wie `currentValues`) |
| `inputs.throttleInput`, `.batterySwitch`, `.motorSwitchInput`, `.capacityQueryInput`, `.resetCapacityInput` | zugewiesene Geber (`nil` = nicht zugewiesen) |
| `inputs.switchType` | Akku-Umschalter: 0 = Umschalter, 1 = Taster |
| `corrections.currentCorrectionMode` | Stromkorrektur: 0 = aus, 1 = Propeller, 2 = Impeller |
| `corrections.currentCorrectionEnabled` | abgeleitet aus dem Modus (ältere Leser) |
| `corrections.percentageCorrectionValue` | prozentuale Korrektur, -10 bis +10 |

`inputs.motorSwitchInput ~= nil` zeigt, dass ein Motorsicherheitsschalter zugewiesen ist. Nur dann kann `driveOff` `true` werden.

## calca-Plus

`_G["calca-Plus_G"]`. calca-Plus hat alle Felder von calca-Elec (`batteryCells` ist hier die eingestellte Zellenzahl) und zusätzlich:

| Feld | Einheit | Bedeutung | Aufgefrischt |
|---|---|---|---|
| `actualCurrent` | A | Strom: gemessen, sonst berechnet | jeder Loop |
| `uSmooth` | V | geglättete Ruhespannung pro Zelle | jeder Loop |
| `batteryTempCore` | °C | berechnete Kerntemperatur des Akkus | jeder Loop |
| `voltageAlarm` | V | Alarmschwelle der Zellspannung | jeder Loop |
| `voltagePreAlarm` | V | Voralarm der Zellspannung (Alarmschwelle + 0.03) | jeder Loop |
| `cMaxEff` | C | gemessener Belastbarkeits-C | jeder Loop |
| `batteryCRate1`, `batteryCRate2` | C | eingestellter C-Wert von Akku 1 und Akku 2 | mit den Einstellungen |
| `batteryCRate`, `batteryCRateDyn` | C | C-Wert des gewählten Akkus, eingestellt und dynamisch | mit den Einstellungen |
| `ambientTemp` | °C | Umgebungstemperatur | mit den Einstellungen |
| `telemetry.voltageSensorId`, `.voltageParam`, `.currentSensorId`, `.currentParam` | | zugewiesene Sensoren | mit den Einstellungen |

«Mit den Einstellungen» heisst: beim Speichern und solange Strom fliesst. `remainingPercent`, `mainAlarmPercent`, `preAlarmPercent`, `consumedCapacity`, `batteryCapacity` und `currentBattery` gehören ebenfalls dazu. `loadAtThrottle`, `loadAtFull`, `driveOff`, `throttlePercent`, `silent` und `multipleFlights` kommen in jedem Loop.

Die Untertabelle `live` enthält Rohwerte für die Aufzeichnung durch calca-Log, in jedem Loop aufgefrischt. `nil` heisst: Sensor nicht zugewiesen oder ungültig.

| Feld | Einheit | Bedeutung |
|---|---|---|
| `live.timestamp_ms` | ms | `system.getTimeCounter()` beim Auffrischen |
| `live.uRaw_cell` | V | gemessene Spannung pro Zelle |
| `live.I_A` | A | gemessener Strom |
| `live.I_A_calc` | A | aus der Drosselstellung berechneter Strom |
| `live.T_C`, `live.T_C_peak` | °C | berechnete Temperatur an der Oberfläche und im Kern |
| `live.throttle` | -100 bis +100 | Drosselstellung |
| `live.motorSwitch` | Wahrheitswert | `true` = gesichert |
| `live.c_dyn` | C | dynamischer Belastbarkeits-C, ungefiltert |
| `live.uSmooth` | V | geglättete Zellspannung |

## calca-Fuel

`_G["calca-Fuel_G"]`. `countdown` und das Lebenszeichen kommen in jedem Loop. `throttlePercent` und `switchSafe` kommen in jedem Loop, sobald ein Drosselgeber zugewiesen ist; alle anderen Felder dann einmal pro Sekunde.

| Feld | Einheit | Bedeutung |
|---|---|---|
| `tankCapacity` | mL | Grösse des gewählten Tanks |
| `currentTank` | 1 oder 2 | 1 = Haupttank, 2 = alternativer Tank (ab v-2.2) |
| `remainingPercent` | % | Restmenge, ganzzahlig |
| `fuelUsed` | mL | verbrauchter Treibstoff |
| `fuelFlow` | mL/min | aktueller Verbrauch; 0, solange das Triebwerk nicht läuft |
| `mainAlarmPercent`, `preAlarmPercent` | % | Alarmschwellen |
| `loadAtThrottle` | mL/min | Verbrauch bei der aktuellen Drosselstellung, auch wenn abgestellt |
| `loadAtFull` | mL/min | Verbrauch bei Vollgas |
| `loadAtIdle` | mL/min | Verbrauch im Leerlauf (ab v-2.1) |
| `driveOff` | Wahrheitswert | `true` = Triebwerk läuft nicht (gesichert oder Startsequenz noch nicht durchlaufen) |
| `engineType` | 1 bis 4 | 1 = Methanol, 2 = Gasoline, 3 = JetCat, 4 = Frank |
| `engineName` | Text | Name dazu |
| `throttlePercent` | % | Drosselstellung 0 bis 100 |
| `switchSafe` | `true`, `false`, `nil` | Sicherheitsschalter: `true` = gesichert, `false` = bereit, `nil` = kein Schalter zugewiesen |
| `countdown` | 4 bis 0 | Schritt der Turbinen-Startsequenz, 0 = fertig. Bei Methanol und Gasoline immer 0 |
| `operationMode` | 1 bis 3 | 1 = Installation, 2 = Normal, 3 = Mehrere Flüge |
| `silent` | Wahrheitswert | `true` = Alarme stumm |

`countdown` ist seit v-2.3 ein gewöhnliches Export-Feld mit dem Anfangswert 0. Bis v-2.2 diente es calca-Fuel selbst als Arbeitsspeicher der Startsequenz und fehlte, bis die App initialisiert war. Geschrieben werden darf es auch jetzt nicht; calca-Fuel stellt es in jedem Loop auf den eigenen Wert zurück.

## calca-Box

`_G["calca-Box_G"]`, in jedem Loop aufgefrischt. Die Felder gibt es je für Eingang A und B.

| Feld | Einheit | Bedeutung |
|---|---|---|
| `battTypeA`, `battTypeB` | 1 bis 5 | 1 = LiPo, 2 = LiIo, 3 = LiFe, 4 = BEC, 5 = kein Akku |
| `battCellsA`, `battCellsB` | Zellen | Zellenzahl |
| `voltA`, `voltB` | V | gemessene Spannung; 0 = kein gültiger Messwert (Empfänger aus, Telemetrielücke, kein Sensor) |
| `voltPerCellA`, `voltPerCellB` | V | Spannung pro Zelle, um Dioden- und Lastabfall korrigiert und geglättet |
| `percentA`, `percentB` | % | Ladestand aus der Zellenspannung; bei BEC fest 75 |
| `currentA`, `currentB` | A | Strom je Eingang |
| `isEmptyA`, `isEmptyB` | Wahrheitswert | `true` = «kein Akku» eingestellt |
| `isBECA`, `isBECB` | Wahrheitswert | `true` = BEC |
| `totalCurrent` | A | Summe beider Eingänge |
| `maxCurrent` | A | grösster gemessener Gesamtstrom |
| `currentScale` | A | Endwert des Strombalkens |
| `currentLevel` | 0 bis 2 | Strombalken: 0 = normal, 1 = Nachleuchten, 2 = über der Limite |
| `alarmFlag` | Text | `U1`, `U2`, `U1L`, `U2L`, `U12`, `INI`, `SUS`, `PK` oder leer; nach 5 s wieder leer |
| `voltAlarmPercent` | % | Hauptwarnung; die Vorwarnung liegt 5 % darüber |

## calca-Peak

`_G["calca-Peak_G"]`, in jedem Loop aufgefrischt.

| Feld | Einheit | Bedeutung |
|---|---|---|
| `altitude` | m | angezeigte Höhe |
| `vario` | m/s | aktueller Vario-Wert |
| `flightMode` | Text | `Hold`, `Climb` oder `Flight` |
| `altitudeSource` | Text | Quelle der Höhe: `Init`, `Var+Alt`, `Var`, `DR` oder `---` |
| `sensorAssigned` | Wahrheitswert | `true` = ein Höhensensor ist gewählt |
| `altValid` | Wahrheitswert | der Höhensensor liefert gültige Daten |
| `varValid` | Wahrheitswert | das Vario liefert brauchbare Daten |
| `drLevel` | 0 bis 3 | Höhe ohne Sensor weitergerechnet: 0 = nein, 1 = aktiv, 2 = seit 5 bis 10 s, 3 = seit über 10 s |

## calca-Spd

`_G["calca-Spd_G"]`, in jedem Loop aufgefrischt. Alle Geschwindigkeiten stehen in der gewählten Anzeige-Einheit.

| Feld | Einheit | Bedeutung |
|---|---|---|
| `speed` | wie `unit` | aktuelle Geschwindigkeit |
| `minSpeed` | wie `unit` | momentan geltende Minimalgeschwindigkeit (je nach Klappen und Gewicht). Keine ganze Zahl: vor `%d` runden |
| `maxSpeed` | wie `unit` | grösste gemessene Geschwindigkeit |
| `unit` | Text | `kmh`, `ms`, `kts` oder `mph` |
| `flapState` | 0 bis 2 | 0 = clean, 1 = Start, 2 = Landung |
| `flightState` | 1 oder 2 | 1 = Take-off, 2 = Flug |
| `alarmsOff` | Wahrheitswert | `true` = Alarme mit dem Hauptschalter ausgeschaltet |
| `sensorAssigned` | Wahrheitswert | `true` = ein Geschwindigkeitssensor ist gewählt |
| `simulation` | Wahrheitswert | `true` = der Simulationsschalter ist ein, `speed` kommt vom Simulationsgeber (ab v-1.5) |

## calca-Log

`_G["calca-Log_G"]`, in jedem Loop aufgefrischt (ab v-2.1).

| Feld | Einheit | Bedeutung |
|---|---|---|
| `tempAssigned` | Wahrheitswert | ein eigener Temperatursensor ist zugewiesen |
| `tempMeasured` | °C | gemessene Temperatur; `nil`, solange kein gültiger Messwert vorliegt |
| `recState` | 0 bis 2 | 0 = keine Aufzeichnung, 1 = Aufzeichnung läuft, 2 = Fehler |
| `armed` | Wahrheitswert | Akku gewählt und Schalter zugewiesen: die Aufzeichnung beginnt beim Scharfschalten |
| `recStart` | ms | `system.getTimeCounter()` beim Start der Aufzeichnung |
| `samples` | Zeilen | geschriebene Zeilen der laufenden Aufzeichnung |
| `fileNo` | Nummer | Nummer der laufenden oder letzten Datei (`flight_NNN.csv`), 0 = noch keine |
| `batteryNo` | Text | gewählter Akku, leer = keiner |

## Was calca-Deck liest

| Quelle | Felder |
|---|---|
| Antrieb (Elec, Plus, Fuel) | `remainingPercent`, `mainAlarmPercent`, `preAlarmPercent`, `loadAtThrottle`, `loadAtFull`, `driveOff`, `throttlePercent`, `silent`, `actualCurrent` bzw. `fuelFlow` |
| nur Elec und Plus | `batteryCapacity`, `consumedCapacity`, `currentBattery`, `multipleFlights`, `inputs.motorSwitchInput` |
| nur Plus | `uSmooth`, `batteryTempCore`, `batteryCRate1`, `batteryCRate2`, `cMaxEff`, `voltageAlarm`, `voltagePreAlarm` |
| nur Fuel | `tankCapacity`, `currentTank`, `fuelUsed`, `engineType`, `engineName`, `countdown`, `switchSafe`, `operationMode` |
| Box | alle Felder der Tabelle |
| Peak | `altitude`, `vario`, `flightMode`, `sensorAssigned`, `altValid`, `varValid`, `drLevel` |
| Spd | `speed`, `minSpeed`, `unit`, `flapState`, `flightState`, `alarmsOff`, `sensorAssigned`, `simulation` |
| Log | `tempMeasured`, `recState`, `recStart`, `armed` |

Dazu von jeder Quelle `metadata.lastUpdate` und `metadata.heartbeat`.

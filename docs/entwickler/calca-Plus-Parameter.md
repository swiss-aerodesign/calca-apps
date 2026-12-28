# calca-Plus Parameter-Referenz (v-3.15)

Diese Tabelle dokumentiert alle wichtigen Parameter und Variablen in calca-Plus — gegliedert nach Funktion. Als Arbeitshilfe für Analyse und Verbesserung.

---

## 1. Signalkette (wie die Spannungswerte entstehen)

```
Telemetrie-Sensor (cached_telVoltage)
       │
       ▼  ÷ batteryCells
┌──────────────┐
│   uRaw       │  Gemessene Spannung pro Zelle (Ist-Wert)
└──────┬───────┘
       │  + voltageDrop (Tabelle)
       │  + tempVoltageInfluence
       │  + hysteresisInfluence (kurzzeit)
       ▼
┌──────────────┐
│   uVirt      │  Virtuelle Spannung (Lastfrei-Schätzung)
│  (gefiltert) │  → UVIRT_FILTER mit factor 0.017
└──────┬───────┘
       │
       ▼
   uDelta  = theoretical − uVirt (für C-Rate-Anpassung)
   uCorr   = Integrator über (theoretical − uVirt), clamp ±0.35V
       │
       ▼
┌──────────────┐
│  uSmooth     │  = theoretical − uCorr + longtermHyst + 0.02V (v-3.15 Offset)
└──────────────┘  Geglättete, erwartungs-basierte Anzeige
```

**Theoretische Spannung** kommt aus `LIPO_TABLE_COLD` / `LIPO_TABLE_WARM`, abhängig von `remainingPercent` und `batteryTemperature`.

---

## 2. Angezeigte Werte (Telemetrie-Display)

Werte, die im Hauptfenster sichtbar sind. Alle werden in `loop()` in `cached_*`-Variablen geschrieben (kritisch wegen Telemetrie-Regel: keine Berechnungen in Display-Funktionen).

| Code-Variable | Anzeige | Einheit | Typ | Quelle | Zeile |
|---|---|---|---|---|---|
| `cached_uRaw` | V Raw | V/Zelle | float | `telVoltage / batteryCells` | 4082 |
| `cached_uSmooth` | V Smooth | V/Zelle | float | `theoretical − uCorr + longtermHyst` | 1302 |
| `cached_telVoltage` | — | V total | float | Sensor-Rohwert | 4068 |
| `cached_theoreticalVoltage` | — | V/Zelle | float | LIPO-Tabelle bei `remainingPercent` | 4074 |
| `cached_virtualVoltage` | — | V/Zelle | float | `calculateVirtualVoltagePerCell()` | 4075 |
| `cached_uCorr` | — | V | float | Integrator-Wert, ±0.35V | 4077 |
| `cached_uDelta` | — | V | float | `theoretical − virtualVoltage` | 4076 |
| `cached_currentCurrent` | Strom | A | float | `getCurrentConsumption()` | 4079 |
| `cached_currentFactor` | Load | – | float | `current / (capacity × cRateDyn)` | 4085 |
| `cached_voltageDrop` | — | V/Zelle | float | `getVoltageDrop(cf, rem%)` | 4087 |
| `cached_tempVoltageInfluence` | — | V/Zelle | float | `getTemperatureVoltageInfluence()` | 4088 |
| `cached_hysteresisInfluence` | — | V/Zelle | float | `hysteresisValue` | 4089 |
| `cached_longtermHysteresisInfluence` | — | V/Zelle | float | `longtermHysteresisValue` | 4090 |
| `remainingPercent` | Rest | % | float | `100 − (consumed / capacity × 100)` | 4061 |
| `consumedCapacity` | Verbraucht | mAh | float | Integration über Zeit | 4060 |
| `batteryTemperature` | Temp | °C | float | Simuliert aus Stromverbrauch | 1597 |
| `batteryCRateDyn` | — | C | float | `batteryCRate × (theoretical / 4.2)` | 1548 |

---

## 3. Batterie-Konfiguration (User-Eingabe)

Konfiguriert im Settings-Menü, in `pSave("battCfg", ...)` gespeichert (8 Elemente).

| Variable | Beschreibung | Einheit | Bereich | pSave Index |
|---|---|---|---|---|
| `batteryCapacity1` | Kapazität Akku 1 | mAh | 100..30000 | battCfg[1] |
| `batteryCapacity2` | Kapazität Akku 2 | mAh | 100..30000 | battCfg[2] |
| `batteryCRate1` | C-Rate Akku 1 (statisch) | C | 1..50 | battCfg[3] |
| `batteryCRate2` | C-Rate Akku 2 | C | 1..50 | battCfg[4] |
| `batteryCells` | Anzahl Zellen (LiPo) | – | 1..14 | battCfg[7] |
| `switchType` | Umschalter-Typ (1 Akku/2 Akku/Moment.) | enum | 1..3 | battCfg[5] |
| `currentBattery` | Aktiver Akku | – | 1 oder 2 | battCfg[6] |
| `initialSetupDone` | Erstkonfig abgeschlossen | bool (0/1) | 0/1 | battCfg[8] |
| `batteryCapacity` | **Abgeleitet**: aktive Kapazität | mAh | – | – |
| `batteryCRate` | **Abgeleitet**: aktive C-Rate (statisch) | C | – | – |

---

## 4. Alarm-Parameter (User-Eingabe)

`pSave("alarmCfg", ...)` — 5 Elemente.

| Variable | Beschreibung | Einheit | Default | pSave Index |
|---|---|---|---|---|
| `operationMode` | Betriebsmodus (NORMAL/MULTI/IMPORT/MEAS) | enum | 0 | alarmCfg[1] |
| `mainAlarmPercent` | Haupt-Alarmschwelle Kapazität | % | 25 | alarmCfg[2] |
| `tempAlarmDegrees` | Temperatur-Alarmschwelle | °C | 60 | alarmCfg[3] |
| `uSmoothAlarmVoltage` | uSmooth-Alarmschwelle | V/Zelle | 3.75 | alarmCfg[4] ×100 |
| `displayBgWhite` | Hintergrund-Farbe | 0/1 | 0 | alarmCfg[5] |
| `uRawMinAlarmVoltage` | **v-3.8**: uRaw-Min-Alarm (Flugende) | V/Zelle | 3.10 | (Konstante) |
| `uRawColdAlarmVoltage` | **v-3.10**: uRaw-Kalt-Alarm (Flugbeginn, kalter Akku) | V/Zelle | 3.30 | (Konstante) |

### Alarm-Status-Variablen (flüchtig)

| Variable | Zweck | Reset bei |
|---|---|---|
| `preAlarmPlayed` | Voralarm abgespielt? | Reset-Schalter oder `rem > preAlarmPercent` |
| `mainAlarmPlayed` | Hauptalarm abgespielt? | Reset-Schalter |
| `fiftyPercentPlayed` | 50%-Ansage | Reset-Schalter |
| `uvirtMainAlarmPlayed` | uSmooth-Hauptalarm | Reset-Schalter |
| `uRawMinAlarmPlayed` | v-3.8: uRaw-Min-Alarm (einmalig) | Reset-Schalter |
| `uRawColdAlarmPlayed` | **v-3.10**: uRaw-Kalt-Alarm (einmalig) | Reset-Schalter |
| `uRawMinAlarmTriggered` | **v-3.10**: Persistent für Rot-Hintergrund | Reset-Schalter |
| `uRawColdAlarmTriggered` | **v-3.10**: Persistent für Blau-Hintergrund | Reset-Schalter |
| `tempAlarmPlayed` | Temperatur-Alarm | Reset-Schalter |

### Alarm-Hierarchie für uSmooth-Hintergrund (v-3.10)

| Trigger | Hintergrund | Bedingung |
|---|---|---|
| `uRawMinAlarmTriggered` | **Rot** (220,0,0) | uRaw ≤ 3.10V (irgendwann) — höchste Priorität |
| `uRawColdAlarmTriggered` | **Blau** (0,110,220) | uRaw ≤ 3.30V bei kaltem Akku |
| keiner | normal | Normale Farbcodierung (grün/orange/rot nach uSmooth-Wert) |

**Logik**: "Kalter Akku" = `not shouldUseWarmTable(batteryTemperature)` → `batteryTemperature < 21°C`. Da `batteryTemperature` bei `ambientTemp = 20°C` startet und erst durch Belastung steigt, greift der Kalt-Alarm typisch in der Flug-Anfangsphase. Rot hat Priorität: wenn beide Trigger aktiv waren, bleibt Rot sichtbar.

---

## 5. Strom-Berechnung (throttle-basiert)

`getCurrentConsumption()` berechnet den Strom aus der Gasstellung via lineare Interpolation zwischen 5 Stützpunkten.

### Stützpunkte (User-Eingabe oder Messung)

`pSave("currCfg", ...)` — 10 Elemente.

| Variable | Gasstellung | Einheit | Default | pSave Index |
|---|---|---|---|---|
| `currentValues.idle` | 0% Gas | A | berechnet | currCfg[1] ×100 |
| `currentValues.low` | 25% Gas | A | berechnet | currCfg[2] ×10 |
| `currentValues.mid` | 50% Gas | A | berechnet | currCfg[3] ×10 |
| `currentValues.high` | 75% Gas | A | berechnet | currCfg[4] ×10 |
| `currentValues.full` | 100% Gas | A | berechnet | currCfg[5] ×10 |

### Korrekturen

| Konstante/Variable | Zweck | Default |
|---|---|---|
| `VOLTAGE_CORRECTION.enabled` | Spannungskorrektur aktiv | true |
| `VOLTAGE_CORRECTION.factor` | Basisreduktion | 0.80 |
| `VOLTAGE_CORRECTION.maxCorrection` | Max. Korrektur | 0.30 |
| `CURRENT_CORRECTION.enabled` | Stand-zu-Flug-Korrektur | false |
| `CURRENT_CORRECTION.factor25..100` | Faktoren pro Drosselstellung | 0.90..0.75 |
| `PERCENTAGE_CORRECTION.value` | Prozentuale Anpassung | 0 |

### Default-Flags (für ~ Markierung)

| Variable | Zweck |
|---|---|
| `valueIsDefault[1..5]` | Flag pro Stützpunkt: Default oder gemessen |
| Bitmask in `currCfg[10]` | Persistente Speicherung der Flags |

---

## 6. Hysterese-Parameter

### Kurzzeit-Hysterese (`HYSTERESIS_SETTINGS`)

Hebt uVirt nach Lastreduktion an — simuliert Spannungserholung.

| Parameter | Wert | Einheit | Zweck |
|---|---|---|---|
| `enabled` | true | – | Ein/Aus |
| `maxVoltage` | 0.05 | V/Zelle | Max. Hysterese bei 100% Kapazität |
| `activationCurrentFactor` | 0.2 | – | Aktiv ab `cf > 0.2` |
| `buildupTimeMinutes` | 1.0 | min | Aufbauzeit |
| `decayTimeMinutes` | 10.0 | min | Abbauzeit |
| **Dynamisch**: `capacityBasedMaxHyst` | 0.04..0.05 | V | Skaliert linear mit `remainingPercent` |
| **v-3.9 Load-Skalierung**: | `× (min(avgCf/0.8, 1.0))^2` | – | Quadratisch, **avg** statt momentan |
| **State**: `hysteresisValue` | 0..0.05 | V | Aktueller Wert |
| **State**: `hysteresisActive` | bool | – | Flag: gerade im Aufbau? |

### Langzeit-Hysterese (`LONGTERM_HYSTERESIS_SETTINGS`)

Hebt uSmooth im Flug an — baut sich über Stunden ab.

| Parameter | Wert | Einheit | Zweck |
|---|---|---|---|
| `enabled` | true | – | Ein/Aus |
| `maxVoltage` | 0.05 | V/Zelle | Max. Anhebung bei 0% Rest |
| `decayTimeHours` | 5.0 | h | Abbauzeit zurück auf 0V |
| **Aufbaurate** (hardcoded) | 5.0 min | – | Zeit bis Zielwert erreicht |
| **Formel**: `targetHyst` | `max × (1 − rem/100)` | V | Linear über Restkapazität |
| **v-3.9 Load-Skalierung**: | `× (min(avgCf/0.8, 1.0))^2` | – | Quadratisch, Heizleistung ~I² |
| **State**: `longtermHysteresisValue` | 0..0.05 | V | Aktueller Wert |

---

## 7. uCorr-Stabilisierung (`UCORR_STABILIZATION`)

Integrator, der uSmooth an gefilterten uVirt anpasst wenn Gas stabil.

| Parameter | Wert | Einheit | Zweck |
|---|---|---|---|
| `enabled` | true | – | Ein/Aus |
| `waitingCapacityPercent` | 3.0 | % | Warten bis X% verbraucht |
| `rampCapacityPercent` | 10.0 | % | Rampe über X% |
| `throttleStableThreshold` | 0.02 | – | Gas-Stabilität |
| `throttleStableTime` | 1.5 | s | Zeit für stabil |
| `timeConstant` | 60.0 | s | Integrator-Zeitkonstante |
| `minWeight` / `maxWeight` | 0.05 / 1.0 | – | Gewichts-Bereich |
| `historySize` | 30 | – | UVirt-Historie |
| **Clamp**: uCorrIntegrator | ±0.35 | V | **v-3.8**: erweitert von ±0.20 |
| **State**: `uCorrValue` | ±0.35 | V | Aktueller Wert |
| **State**: `uVirtHistory[]` | — | V | Median-Historie |

---

## 7b. Load-Mittelung (`LOAD_AVERAGING`) — v-3.9

Skaliert beide Hysteresen mit der **gemittelten** Belastung über den Flug. Bei niedrigem Load weniger Hysterese (physikalisch: Heizleistung ~I² → Spannungserholung skaliert quadratisch mit Last).

| Parameter | Wert | Einheit | Zweck |
|---|---|---|---|
| `enabled` | true | – | Ein/Aus |
| `filterFactor` | 0.002 | – | Filter-α (τ≈25s bei 20Hz) |
| `activationCfMin` | 0.05 | – | Nur updaten wenn cf > 0.05 (Motor läuft) |
| `scaleThreshold` | 0.8 | – | Ab avgCf=0.8 voller Hysterese-Wert |
| `minScaleFactor` | 0.0 | – | Minimum (bei quadr. nicht nötig) |
| `exponent` | 2.0 | – | Quadratische Skalierung |
| **State**: `avgCurrentFactor` | 0..1 | – | Gleitender Mittelwert |
| **Skalierungsformel**: | `min(avgCf/0.8, 1.0)^2` | – | Quadratisch mit Cap |

**Verwendet in beiden Hysteresen** (Kurzzeit + Langzeit) jeweils mit `avgCurrentFactor`, nicht momentanem `currentFactor`.

**Wirkung** (loadScale, angewendet auf Hysterese-Maximum):

| avgCf | loadScale | longtHyst @ 25% Rest |
|---|---|---|
| 0.20 | 0.06 | 0.002V |
| 0.30 | 0.14 | 0.005V |
| 0.35 | 0.19 | 0.007V |
| 0.50 | 0.39 | 0.015V |
| 0.70 | 0.77 | 0.029V |
| 0.80+ | 1.00 | 0.0375V |

---

## 8. uDelta-Stabilisierung (`UDELTA_STABILIZATION`) — überarbeitet v-3.13

Dreistufige C-Rate-Korrektur während des Fluges, basierend auf gemessener Spannungsabweichung. Arbeitet mit **verbrauchsrelativen Schwellen** (unabhängig vom Flug-Startwert: Normal-Start 100%, Segler-Start 40% etc.). Spätere warme Korrekturen können zu aggressive frühe kalte Korrekturen teilweise zurückholen.

**v-3.13 neue Schutzmechanismen** gegen Fehl-Korrekturen bei sehr tiefer Last:
- **Load-Filter**: Messpunkte werden nur gesammelt, wenn `cf ≥ 0.15`. Bei dauerhaft tiefer Last (z.B. überdimensionierter Akku) gibt es zu wenig valide Messpunkte → Phase wird übersprungen, keine Korrektur.
- **Tot-Zone**: Korrektur erfolgt nur, wenn `|avgUDelta| ≥ 0.03V`. Vermeidet "Korrektur aus Rauschen" bei kleinen, nicht aussagekräftigen Abweichungen.

| Parameter | Wert | Einheit | Zweck |
|---|---|---|---|
| `enabled` | true | – | Ein/Aus |
| `waitingCapacityPercent` | 10.0 | % | Einschwingphase: Warten bis X% verbraucht |
| `correction1ConsumedPercent` | 20.0 | % | 1. Korrektur nach 20% Verbrauch (kalt) |
| `correction2ConsumedPercent` | 40.0 | % | 2. Korrektur nach 40% Verbrauch (warm) |
| `correction3ConsumedPercent` | 60.0 | % | 3. Korrektur nach 60% Verbrauch (heiss) |
| `correction1Factor` | 0.5 | – | Gewicht 1. Korrektur |
| `correction2Factor` | 1.0 | – | Gewicht 2. Korrektur (Haupt-Korrektur) |
| `correction3Factor` | 0.5 | – | Gewicht 3. Korrektur |
| `correctionStrength` | 0.10 | – | **v-3.15**: halbiert für sanftere Korrekturen (war 0.20) |
| `minMeasurements` | 100 | – | Mindest-Messpunkte pro Messphase |
| `minCurrentFactorForMeasurement` | 0.15 | – | **v-3.13**: Min. cf für Messpunkt-Sammlung |
| `deadzoneUDelta` | 0.03 | V | **v-3.13**: |uDelta| unter Schwelle ignorieren |
| **State**: `uDeltaState` | "waiting"/"measuring"/"done" | – | Zustandsmaschine |
| **State**: `correctionsApplied` | 0..3 | – | Anzahl Korrekturen |
| **State**: `flightStartCapacity` | – | % | Rest-% bei Flugbeginn |

**Formel pro Korrektur**: `cRateChange = (avgUDelta / 0.1) × correctionStrength × correctionNFactor`, dann `batteryCRate *= (1 - cRateChange)`. Jede Korrektur begrenzt auf ±30%.

**Wirkung der Filter (Beispiele aus echten Flügen)**:

| Antrieb | Load (cf) | Verhalten v-3.13 |
|---|---|---|
| Viper-Jet (überdimensioniert) | ~0.05 | Load-Filter blockiert → keine Korrektur, eingestellte C-Rate bleibt |
| Parkmaster (gut dimensioniert) | ~0.28 | Korrektur funktioniert, kleine Abweichungen in Tot-Zone ignoriert |

---

## 8a. Sanfter Temperatur-Übergang (`getWarmTableBlend`) — neu v-3.13

Die LiPo-Spannungstabelle hat zwei Versionen (`LIPO_TABLE_COLD` für ≤21°C, `LIPO_TABLE_WARM` für ≥30°C). Vor v-3.13 wurde bei 25.5°C ein harter Sprung gemacht — was zu einem sichtbaren uSmooth-Sprung von ca. 0.03V führte.

Neu wird zwischen 21°C und 30°C **linear interpoliert** (Mischfaktor 0..1):

| Temperatur | Mischfaktor | Verwendete Tabelle |
|---|---|---|
| ≤ 21°C | 0.0 | 100% kalte Tabelle |
| 23°C | 0.22 | 78% kalt + 22% warm |
| 25°C | 0.44 | 56% kalt + 44% warm |
| 26°C | 0.56 | 44% kalt + 56% warm |
| 28°C | 0.78 | 22% kalt + 78% warm |
| ≥ 30°C | 1.0 | 100% warme Tabelle |

**Funktion `getTheoreticalVoltageBlended(percent, temp)`** ersetzt überall, wo theoretische Spannung gerechnet wird.

**`shouldUseWarmTable()` bleibt** als Boolean-Funktion erhalten — nur noch für den **Kalt-Alarm** (uRaw ≤ 3.30V wenn Akku unter 21°C).

---

## 9. Temperatur-Simulation (`TEMPERATURE_SETTINGS`)

| Parameter | Wert | Einheit | Zweck |
|---|---|---|---|
| `ambientTemp` | 20.0 | °C | Umgebungstemperatur |
| `maxTempDifference` | 60.0 | °C | Max. Differenz (max 80°C) |
| `coolingTimeMinutes` | 45.0 | min | Abkühlzeit |
| `tempRiseFactor` | 0.78 | – | Erwärmungsrate |
| `tempVoltageMaxInfluence` | 0.04 | V/Zelle | Max. Spannungseinfluss |
| **Formel Erwärmung**: | `cf^2.5 × tempRiseFactor × dampingFactor` | °C/s | Quadratisch mit Strom |
| **Formel Abkühlung**: | linear bis `ambientTemp` | °C/s | |

---

## 10. UVirt-Filter (`UVIRT_FILTER`)

Exponentieller Tiefpass für uVirt.

| Parameter | Wert | Zweck |
|---|---|---|
| `enabled` | true | Ein/Aus |
| `filterFactor` | 0.017 | Filterstärke (niedriger = glatter) |
| **Formel**: | `filtered = filtered × (1−α) + new × α` | α=0.017 |
| **State**: `uvirtFiltered` | – | Gefilterter Wert |

---

## 11. Voltage-Drop-Tabelle

Tabelle zur Berechnung des Spannungseinbruchs pro Zelle unter Last.

### Format: `{currentFactor, drop@100%, drop@90%, drop@50%, drop@20%}`

| Index | cf | Drop 100% | Drop 90% | Drop 50% | Drop 20% |
|---|---|---|---|---|---|
| 1 | 0.01 | 0.000 | 0.000 | 0.000 | 0.000 |
| 2 | 0.04 | 0.036 | 0.028 | 0.027 | 0.017 |
| 3 | 0.18 | 0.183 | 0.144 | 0.129 | 0.096 |
| 4 | 0.36 | 0.336 | 0.255 | 0.199 | 0.137 |
| 5 | 0.45 | 0.354 | 0.294 | 0.286 | 0.240 |
| 6 | 0.50 | 0.405 | 0.333 | 0.321 | 0.268 |
| 7 | 0.53 | 0.437 | 0.356 | 0.343 | 0.288 |
| 8 | 0.55 | 0.545 | 0.451 | 0.440 | 0.358 |
| 9 | 0.73 | 0.725 | 0.577 | 0.522 | 0.406 |
| 10 | 1.00 | 0.906 | 0.708 | 0.605 | 0.455 |

**v-3.14**: Drop-Tabelle angepasst — drop100/drop90/drop50 mit Faktor 1.4, drop20 mit Faktor 1.2 erhöht. Korrigiert systematische Unterschätzung bei mittlerer Restkapazität (60-40%) unter Last; uSmooth wird genauer und C-Rate-Korrektur sanfter.

**v-3.8**: Über cf=1.0 wird linear extrapoliert (Steigung aus Zeile 9→10), gekappt bei cf=2.5.

---

## 12. LiPo-Kapazitätstabellen

### `LIPO_TABLE_COLD` (bei niedriger Temperatur)

Höhere Spannungen pro % — Default bei fehlender Telemetrie.

| V/Zelle | 4.30 | 4.20 | 4.10 | 4.04 | 3.99 | 3.93 | 3.85 | 3.81 | 3.78 | 3.75 | 3.68 | 3.53 | 3.42 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Kapazität% | 105 | 100 | 95 | 85 | 80 | 70 | 60 | 50 | 35 | 25 | 15 | 5 | 0 |

### `LIPO_TABLE_WARM` (erwärmter Akku)

Niedrigere Spannungen pro % — unter Last warm geworden.

| V/Zelle | 4.20 | 4.15 | 4.09 | 3.98 | 3.93 | 3.87 | 3.79 | 3.77 | 3.74 | 3.685 | 3.66 | 3.53 | 3.42 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Kapazität% | 105 | 100 | 95 | 85 | 80 | 70 | 60 | 50 | 35 | 25 | 15 | 5 | 0 |

---

## 13. Sensor-Konfiguration

`pSave("sensCfg", ...)` — 4 Elemente.

| Variable | Beschreibung | pSave Index |
|---|---|---|
| `voltageSensorId` | Spannungs-Sensor-ID | sensCfg[1] |
| `voltageParam` | Parameter-Nr im Sensor | sensCfg[2] |
| `currentSensorId` | Strom-Sensor-ID | sensCfg[3] |
| `currentParam` | Parameter-Nr im Sensor | sensCfg[4] |

---

## 14. Schalter-Eingänge (pSave einzeln)

| Variable | Zweck |
|---|---|
| `batterySwitch` | Akku-Umschalter (bei switchType=2,3) |
| `throttleInput` | Gasknüppel-Eingang |
| `motorSwitchInput` | Motor-Sicherheitsschalter |
| `capacityQueryInput` | Kapazitäts-Abfrage-Taster |
| `resetCapacityInput` | Reset-Schalter |

---

## 15. Flug-Status (pSave "stateCfg")

5 Elemente, persistent für Multi-Flight-Modus.

| Variable | Einheit | Bedeutung | pSave Index |
|---|---|---|---|
| `flightStartCapacity` | % | Rest-% bei Flugbeginn | stateCfg[1] |
| `uCorrIntegrator` | V (×10000) | uCorr-Integrator-Wert | stateCfg[2] |
| `consumedCapacity` | mAh (×10) | Verbrauchte Kapazität | stateCfg[3] |
| `remainingPercent` | % (×10) | Aktueller Restkapazität | stateCfg[4] |
| `uDeltaState` | String | "waiting" oder "measuring" | stateCfg[5] |

---

## 16. pSave-Übersicht (API-Limit ≤30 Parameter)

| pSave-Schlüssel | Elemente | Inhalt |
|---|---|---|
| `battCfg` | 8 | Akku-Konfiguration |
| `alarmCfg` | 5 | Alarme + Anzeige |
| `sensCfg` | 4 | Sensor-IDs |
| `currCfg` | 10 | Stromwerte + Korrekturen |
| `stateCfg` | 5 | Flug-Status |
| `batterySwitch` | 1 | Schalter |
| `throttleInput` | 1 | Schalter |
| `motorSwitchInput` | 1 | Schalter |
| `capacityQueryInput` | 1 | Schalter |
| `resetCapacityInput` | 1 | Schalter |
| `measData` | 19 | Messmodus-Daten (optional) |
| **Total** | **10 Keys** | (11 im Messmodus) |

---

## 17. Betriebsmodi (`OPERATION_MODES`)

| Modus | Wert | Bedeutung |
|---|---|---|
| `NORMAL` | 0 | Normal: Reset bei Empfänger-Erkennung |
| `MULTIPLE_FLIGHTS` | 1 | Mehrere Flüge: Kein Reset |
| `DATA_IMPORT_ELEC` | 2 | Datenimport von calca-Elec |
| `MEASUREMENT_GROUND` | 3 | Bodenmessung (sequenziell) |
| `MEASUREMENT_FLIGHT` | 4 | Flugmessung (beliebige Reihenfolge) |

---

## 18. Wichtige Formeln zusammengefasst

```lua
-- Current Factor (Last-Faktor)
currentFactor = currentCurrent / (batteryCapacity/1000 × batteryCRateDyn)

-- Dynamische C-Rate
batteryCRateDyn = batteryCRate × (theoretical / 4.2)

-- uVirt (virtuelle Spannung pro Zelle)
uVirt = (telVoltage/batteryCells) + voltageDrop + tempInfluence + hystInfluence
uVirtFiltered = uVirtFiltered × 0.983 + uVirt × 0.017

-- uCorr (Integrator, v-3.8)
uCorrError = (theoretical − uVirtFiltered) − uCorrIntegrator
uCorrIntegrator += uCorrError × (weight/60s) × deltaTime
uCorrIntegrator = clamp(-0.35, +0.35)

-- uSmooth (Anzeige)
-- v-3.15: +0.02V Offset kalibriert auf 12h-Ruhespannung
uSmooth = theoretical − uCorr + longtermHyst + 0.02

-- Voltage Drop (v-3.8, mit Extrapolation)
if cf <= 1.0:  Tabellen-Interpolation
if cf >  1.0:  Linear-Extrapolation aus letztem Segment, cap bei cf=2.5

-- Kapazität
consumedCapacity += (current × deltaTime_h × 1000)  -- in mAh
remainingPercent = max(0, 100 − consumed/capacity × 100)
```

---

## 19. Kritische Zeilen-Referenzen

| Funktion | Zeile | Zweck |
|---|---|---|
| `getTheoreticalVoltageFromCapacity()` | 180 | LiPo-Tabelle-Interpolation |
| `getCurrentConsumption()` | 2196 | Strom aus Gasstellung |
| `calculateVirtualVoltagePerCell()` | 1506 | uVirt-Berechnung |
| `calculateUSmooth()` | 1295 | uSmooth-Berechnung |
| `getVoltageDrop()` | 1333 | Drop-Tabelle + Extrapolation |
| `updateUCorr()` | 1121 | uCorr-Integrator |
| `updateHysteresisVoltage()` | 1404 | Kurzzeit-Hysterese |
| `updateLongtermHysteresis()` | 1456 | Langzeit-Hysterese |
| `updateBatteryTemperature()` | 1553 | Temperatur-Simulation |
| `calculateDynamicCRate()` | 1546 | Dynamische C-Rate |
| `calculateAndManageUDelta()` | 1256 | uDelta + C-Rate-Korrektur |
| `loop()` Alarmsektion | 4100 | Alle Alarm-Checks |

---

## 20. Display-Werte & Einheiten-Konventionen

Die meisten internen Spannungswerte sind **pro Zelle** (V/Zelle). Die Telemetrie-Sensoren liefern **Gesamtspannung** (telVoltage). Umrechnung:

- `cached_telVoltage` ist total (z.B. 22.2V bei 6S)
- `cached_uRaw`, `cached_uSmooth` sind pro Zelle (z.B. 3.70V/Zelle)
- Alarm-Schwellen (`uSmoothAlarmVoltage`, `uRawMinAlarmVoltage`) sind pro Zelle

Ströme sind immer total (nicht pro Zelle). Kapazität in mAh total.

---

*Stand: v-3.15 — uSmooth +0.02V Offset (Ruhespannungs-Kalibrierung), C-Rate-Korrektur halbiert*
*v-3.8: Voltage Drop Extrapolation, uCorr ±0.35V, uRaw-Alarm 3.10V*

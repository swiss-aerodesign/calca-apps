# calca-Peak v1.4 - Software-Schwungrad (Flywheel) Dokumentation

## Hauptverbesserungen gegenüber v1.3

### Problem in v1.3
- Höhenansagen kamen bei 50m-Intervallen manchmal zu spät
- System war zu abhängig vom physischen Höhenmesser
- Telemetrie-Ausfälle führten zu ungenauen Zeitpunkten
- Vario wurde nur als Fallback bei kompletten Sensor-Ausfällen verwendet

### Lösung in v1.4: Software-Schwungrad

Das neue System funktioniert wie ein Schwungrad (Flywheel):
1. **Kontinuierliche Hochrechnung**: Die Höhe wird kontinuierlich durch das Vario hochgerechnet
2. **Sensor als Korrektur**: Der physische Höhenmesser korrigiert sanft das Schwungrad
3. **Smooth Blending**: Keine abrupten Sprünge, sondern fließende Übergänge
4. **Robustheit**: Läuft auch bei Telemetrie-Ausfällen stabil weiter

## Architektur-Unterschiede

### Alte Architektur (v1.3)
```
1. Primär: Höhensensor → displayAltitude
2. Fallback 1: Vario → berechne aus letzter gültiger Höhe
3. Fallback 2: Dead Reckoning mit avgClimbRate
```

### Neue Architektur (v1.4)
```
1. Schwungrad (virtualAltitude): Läuft IMMER mit Vario
2. Sensor-Fusion: Korrigiert virtualAltitude sanft
3. Display: Zeigt virtualAltitude (= glattes, vorausschauendes Signal)
```

## Technische Details

### Neue Variablen

```lua
-- Virtueller Höhenmesser (das "Schwungrad")
local virtualAltitude = 0          -- Durch Vario hochgerechnete Höhe
local lastUpdateTime = 0           -- Für deltaTime Berechnung
local isInitialized = false        -- System initialisiert?

-- Physischer Sensor
local lastSensorAltitude = 0       -- Letzte gültige Sensor-Höhe
local lastSensorTime = 0           -- Zeitpunkt
local sensorDataAge = 0            -- Alter in Sekunden

-- Vario Smoothing
local smoothedVario = 0            -- Geglätteter Vario-Wert
local varioSamples = {}            -- Ringbuffer (Median-Filter)
local maxVarioSamples = 5          -- Anzahl Samples
```

### Kritische Parameter

```lua
-- Plausibilitätsprüfung
local MAX_PLAUSIBLE_VARIO = 15.0   -- Max. 15 m/s Steig-/Sinkrate
local MAX_SENSOR_JUMP = 10.0       -- Max. 10m Sprung zwischen Messungen
local SENSOR_TIMEOUT = 5.0         -- Nach 5s → nur Vario
local CRITICAL_TIMEOUT = 20.0      -- Nach 20s → DR-Warnung

-- Sensor Fusion
local CORRECTION_FACTOR = 0.3      -- Korrekturstärke (0.0 - 1.0)
```

**CORRECTION_FACTOR** ist der wichtigste Parameter:
- `0.0` = System ignoriert Sensor komplett (nur Vario)
- `1.0` = System springt sofort auf Sensor-Wert
- `0.3` = Sanfte Anpassung über mehrere Updates (empfohlen)

### Vario-Glättung (Median-Filter)

Statt einfachem Durchschnitt wird ein **Median-Filter** verwendet:
- Robuster gegen Ausreißer
- Verhindert Sprünge bei einzelnen falschen Werten
- 5 Samples im Ringbuffer (kleinerer Wert = reaktiver)

```lua
-- Beispiel mit 5 Samples: [2.5, 2.3, 8.0, 2.4, 2.6]
-- Durchschnitt wäre: 3.56 m/s (durch 8.0 verfälscht)
-- Median ist: 2.5 m/s (mittlerer Wert, robust)
```

### Funktionsweise updateSoftwareFlywheel()

```
1. Delta-Zeit berechnen
   └─> Seit letztem Update vergangene Zeit

2. Sensoren auslesen
   ├─> Vario: Wenn gültig → Smoothing
   └─> Höhe: Wenn gültig → Plausibilitätsprüfung

3. Initialisierung (beim ersten gültigen Sensor)
   └─> virtualAltitude = lastSensorAltitude

4. Schwungrad hochrechnen
   └─> virtualAltitude += smoothedVario × deltaTime

5. Sensor Fusion (wenn Sensor gut)
   ├─> error = lastSensorAltitude - virtualAltitude
   └─> virtualAltitude += error × CORRECTION_FACTOR

6. Status bestimmen
   ├─> sensorDataAge < 5s: "Var+Alt" (Grün)
   ├─> 5s < sensorDataAge < 20s: "Var" (Orange)
   ├─> sensorDataAge >= 20s: "DR" (Rot + Warnung)
   └─> Keine Daten: "---" (Rot)

7. Display aktualisieren
   └─> displayAltitude = virtualAltitude
```

## Status-Anzeige

Die drei Balken oben zeigen den Betriebsmodus:

| Status | Alt-Balken | Var-Balken | DR-Balken | Bedeutung |
|--------|-----------|-----------|-----------|-----------|
| **Var+Alt** | GRÜN | Grau | Grau | Optimal: Beide Quellen aktiv |
| **Var** | Grau | ORANGE | Grau | Nur Vario, Sensor < 20s alt |
| **DR** | Grau | Grau | ROT | Kritisch: Sensor > 20s alt |
| **Init** | Grau | Grau | ROT | Warte auf erste Daten |
| **---** | Grau | Grau | ROT | Keine Daten verfügbar |

Unten wird angezeigt:
- **Alt**: Qualität Höhensensor (0.000 - 1.000)
- **Var**: Qualität Vario (0.000 - 1.000)
- **Age**: Alter der Sensor-Daten (z.B. "2.3s" oder "---")

## Vorteile des neuen Systems

### 1. Präzisere Ansagen
- Schwungrad "läuft voraus" bei gleichmäßigem Steigen/Sinken
- Ansagen kommen genau bei der gewünschten Höhe
- Keine Verzögerungen durch Telemetrie-Ausfälle

### 2. Robustheit
- Läuft auch bei 5-10 Sekunden Sensor-Ausfall stabil weiter
- Vario-Glättung verhindert Sprünge bei einzelnen falschen Werten
- Plausibilitätsprüfung filtert implausible Sensor-Sprünge heraus

### 3. Sanfte Übergänge
- Keine abrupten Sprünge zwischen Quellen
- Fließende Korrektur durch Sensor-Fusion
- Bessere Flugmodus-Erkennung durch stabilere Höhenwerte

### 4. Transparenz
- Statusanzeige zeigt genau, welche Quelle aktiv ist
- Sensor-Alter gibt Auskunft über Datenqualität
- Qualitätswerte für Diagnose

## Tuning-Möglichkeiten

### Für reaktiveres Verhalten
```lua
local CORRECTION_FACTOR = 0.5      -- Stärker korrigieren (statt 0.3)
local maxVarioSamples = 3          -- Weniger Glättung (statt 5)
```

### Für stabileres Verhalten
```lua
local CORRECTION_FACTOR = 0.2      -- Sanfter korrigieren (statt 0.3)
local maxVarioSamples = 7          -- Mehr Glättung (statt 5)
```

### Bei sehr schlechter Telemetrie
```lua
local SENSOR_TIMEOUT = 10.0        -- Länger auf Sensor vertrauen (statt 5s)
local MAX_SENSOR_JUMP = 20.0       -- Größere Sprünge erlauben (statt 10m)
```

## Test-Empfehlungen

### Phase 1: Basis-Test
1. Steigflug mit gutem Signal → Sollte "Var+Alt" anzeigen (Grün)
2. Ansagen sollten präzise bei 50m, 100m, 150m kommen
3. Sensor-Alter sollte < 2s bleiben

### Phase 2: Telemetrie-Test
1. Fliege in größerer Entfernung (schlechteres Signal)
2. System sollte auf "Var" (Orange) wechseln
3. Ansagen sollten trotzdem kommen (durch Schwungrad)
4. Sensor-Alter steigt auf 5-10s

### Phase 3: Kritischer Test
1. Wenn Sensor > 20s ausfällt → "DR" (Rot) + Warnung
2. System läuft mit Vario weiter
3. Bei Sensor-Rückkehr: Sanfte Korrektur (kein Sprung)

## Migration von v1.3

Die Einstellungen bleiben kompatibel:
- Sensor-Zuordnungen (Alt, Vario)
- Betriebsmodus
- Intervalle
- Ansage-Stil

**Wichtig**: Nach dem Flashen:
1. Erstes Flug-Setup: System braucht erste gültige Sensor-Daten für Initialisierung
2. Beobachte Status-Balken oben
3. Prüfe Sensor-Alter unten (sollte < 5s sein bei gutem Signal)

## Bekannte Limitierungen

1. **Vario-Pflicht**: System braucht funktionierendes Vario für optimale Funktion
2. **Initialisierung**: Braucht mindestens 1x gültigen Höhenmesser-Wert
3. **Latenz**: ~0.1s Loop-Zeit (normal für Jeti Lua)

## Code-Struktur

```
init()
  ├─> setLanguage()
  ├─> readSensors()
  ├─> loadSettings()
  └─> registerForm() + registerTelemetry()

loop() (läuft kontinuierlich, ~10 Hz)
  ├─> updateSoftwareFlywheel()  ← KERN DES SYSTEMS
  │    ├─> readAltitudeSensor()
  │    ├─> readVarioSensor()
  │    ├─> addVarioSample()
  │    ├─> Plausibilitätsprüfung
  │    ├─> virtualAltitude hochrechnen
  │    └─> Sensor-Fusion
  ├─> updateFlightMode()
  └─> shouldMakeCallout() → makeAltitudeCallout()

printTelemetry() (nur wenn Display aktiv)
  └─> Visualisierung (keine Berechnungen!)
```

## Zusammenfassung

Das Software-Schwungrad macht calca-Peak deutlich robuster und präziser:
- **Kontinuierliche Hochrechnung** statt reaktiver Fallbacks
- **Sensor-Fusion** statt harter Umschaltung
- **Vario-Glättung** für stabilere Ansagen
- **Transparente Status-Anzeige** für Diagnose

Das System sollte nun auch bei 50m-Intervallen sehr präzise Ansagen machen, unabhängig von kurzzeitigen Telemetrie-Ausfällen!

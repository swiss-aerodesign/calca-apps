# Code-Änderungen v1.3 → v1.4: Wichtigste Unterschiede

## 1. Neue Variablen-Struktur

### Entfernt (v1.3):
```lua
local currentAltitude = 0          -- Direkte Sensor-Höhe
local lastValidAltitude = 0
local lastValidAltitudeTime = 0
local avgClimbRate = 0             -- Durchschnittliche Steigrate
local climbRateSamples = {}
local drStartAltitude = 0
local drStartTime = 0
local drActive = false
```

### Neu (v1.4):
```lua
-- Software-Schwungrad
local virtualAltitude = 0          -- Kontinuierlich hochgerechnete Höhe
local lastUpdateTime = 0           -- Für deltaTime
local isInitialized = false        -- Initialisierung getrackt

-- Sensor-Verwaltung
local lastSensorAltitude = 0       -- Letzte physische Messung
local lastSensorTime = 0           -- Zeitstempel
local sensorDataAge = 0            -- Alter in Sekunden

-- Vario-Glättung (Median statt Durchschnitt)
local smoothedVario = 0            -- Geglätteter Wert
local varioSamples = {}            -- Ringbuffer
local maxVarioSamples = 5          -- Kleiner Buffer = reaktiver

-- Neue Parameter
local MAX_PLAUSIBLE_VARIO = 15.0   -- Plausibilitätsgrenzen
local MAX_SENSOR_JUMP = 10.0       -- Max. Sprung
local SENSOR_TIMEOUT = 5.0         -- Timeout für "Var"
local CRITICAL_TIMEOUT = 20.0      -- Timeout für "DR"
local CORRECTION_FACTOR = 0.3      -- Sensor-Fusion Stärke
```

## 2. Neue Funktion: addVarioSample()

### Alte Version (v1.3) - Durchschnitt:
```lua
local function addClimbRateSample(rate)
    if rate > 0 then  -- NUR positive Werte!
        table.insert(climbRateSamples, rate)
        if #climbRateSamples > maxClimbSamples then
            table.remove(climbRateSamples, 1)
        end
        
        -- Durchschnitt
        local sum = 0
        for i = 1, #climbRateSamples do
            sum = sum + climbRateSamples[i]
        end
        avgClimbRate = sum / #climbRateSamples
    end
end
```

### Neue Version (v1.4) - Median:
```lua
local function addVarioSample(varioValue)
    -- ALLE Werte (positiv + negativ)
    table.insert(varioSamples, varioValue)
    
    if #varioSamples > maxVarioSamples then
        table.remove(varioSamples, 1)
    end
    
    -- Median (robuster gegen Ausreißer)
    if #varioSamples > 0 then
        local sorted = {}
        for i = 1, #varioSamples do
            sorted[i] = varioSamples[i]
        end
        table.sort(sorted)
        
        local mid = math.floor(#sorted / 2) + 1
        smoothedVario = sorted[mid]
    else
        smoothedVario = varioValue
    end
end
```

**Unterschied**: Median statt Durchschnitt ist robuster bei einzelnen Ausreißern!

## 3. Neue Hilfsfunktion: isPlausible()

```lua
local function isPlausible(value, minVal, maxVal)
    return value and value >= minVal and value <= maxVal
end
```

Verwendet für:
- Vario: `isPlausible(varioValue, -15.0, 15.0)`
- Sensor-Sprung: `sensorDelta < MAX_SENSOR_JUMP`

## 4. Haupt-Änderung: updateSoftwareFlywheel()

### Alte Logik (v1.3):
```lua
local function updateAltitudeWithFallback()
    -- 1. Primär: Höhensensor
    if altValid then
        currentAltitude = alt
        displayAltitude = alt
        return
    end
    
    -- 2. Fallback: Vario
    if varioValid then
        displayAltitude = lastValidAltitude + (currentVario * deltaTime)
        return
    end
    
    -- 3. Fallback: Dead Reckoning
    if avgClimbRate > 0 then
        displayAltitude = drStartAltitude + (avgClimbRate * drDuration)
        return
    end
end
```

### Neue Logik (v1.4):
```lua
local function updateSoftwareFlywheel()
    -- Delta-Zeit
    local deltaTime = now - lastUpdateTime
    lastUpdateTime = now
    
    -- Sensoren lesen
    local sensorAlt, sensorValid = readAltitudeSensor()
    local varioValue, varioValid = readVarioSensor()
    
    -- VARIO VERARBEITUNG (immer wenn verfügbar)
    if varioValid and isPlausible(varioValue, -15, 15) then
        currentVario = varioValue
        addVarioSample(varioValue)  -- Median-Filter
        varioValidCount = varioValidCount + 1
    end
    
    -- SENSOR VERARBEITUNG (mit Plausibilitätsprüfung)
    local sensorGood = false
    if sensorValid then
        -- Prüfe Sprung
        if lastSensorTime > 0 then
            local sensorDelta = math.abs(sensorAlt - lastSensorAltitude)
            local maxJump = MAX_SENSOR_JUMP * (1 + timeSinceLastSensor)
            if sensorDelta > maxJump then
                -- Implausibel → ignorieren
                altitudeInvalidCount = altitudeInvalidCount + 1
            else
                sensorGood = true
            end
        else
            sensorGood = true
        end
        
        if sensorGood then
            lastSensorAltitude = sensorAlt
            lastSensorTime = now
        end
    end
    
    -- INITIALISIERUNG
    if not isInitialized and sensorGood then
        virtualAltitude = lastSensorAltitude
        isInitialized = true
        return
    end
    
    -- SCHWUNGRAD HOCHRECHNEN (kontinuierlich)
    if deltaTime > 0 and #varioSamples > 0 then
        virtualAltitude = virtualAltitude + (smoothedVario * deltaTime)
    end
    
    -- SENSOR-FUSION (sanfte Korrektur)
    if sensorGood and sensorDataAge < SENSOR_TIMEOUT then
        local error = lastSensorAltitude - virtualAltitude
        virtualAltitude = virtualAltitude + (error * CORRECTION_FACTOR)
        altitudeSource = "Var+Alt"
    elseif #varioSamples > 0 and sensorDataAge < CRITICAL_TIMEOUT then
        altitudeSource = "Var"
    elseif #varioSamples > 0 and sensorDataAge >= CRITICAL_TIMEOUT then
        altitudeSource = "DR"
        -- Warnung
        if not drWarningPlayed then
            system.playFile(warningFile, AUDIO_QUEUE)
            drWarningPlayed = true
        end
    else
        altitudeSource = "---"
    end
    
    -- Display = Schwungrad
    displayAltitude = virtualAltitude
end
```

**Kern-Unterschied**:
- **Alt**: Reaktiv (Sensor → dann Fallback)
- **Neu**: Proaktiv (Schwungrad läuft immer, Sensor korrigiert)

## 5. Sensor-Fusion Mathematik

```lua
-- CORRECTION_FACTOR = 0.3

-- Beispiel:
-- virtualAltitude = 100m (Schwungrad)
-- lastSensorAltitude = 105m (Sensor)
-- error = 105 - 100 = 5m

-- Korrektur:
-- virtualAltitude = 100 + (5 × 0.3)
-- virtualAltitude = 100 + 1.5 = 101.5m

-- Nächster Loop:
-- error = 105 - 101.5 = 3.5m
-- virtualAltitude = 101.5 + (3.5 × 0.3) = 102.55m

-- Nach ~5 Loops: virtualAltitude ≈ 105m
```

→ **Exponentielles Annähern** statt abrupter Sprung!

## 6. Status-Anzeige Änderungen

### Alt (v1.3):
```lua
altitudeSource = "Alt"   -- Höhensensor
altitudeSource = "Var"   -- Vario Fallback
altitudeSource = "DR"    -- Dead Reckoning
altitudeSource = "DR!"   -- Kritisch > 20s
altitudeSource = "---"   -- Keine Daten
```

### Neu (v1.4):
```lua
altitudeSource = "Init"    -- Initialisierung
altitudeSource = "Var+Alt" -- Optimal: Beide
altitudeSource = "Var"     -- Nur Vario
altitudeSource = "DR"      -- Kritisch > 20s
altitudeSource = "---"     -- Keine Daten
```

## 7. Telemetrie-Anzeige

### Geändert (unten):
```lua
-- ALT (v1.3):
local qualityText = string.format("Alt:%.3f  Var:%.3f  DR:%.3f", 
    altQuality, varQuality, drPromille)

-- NEU (v1.4):
local ageText = "---"
if sensorDataAge < 999 then
    ageText = string.format("%.1fs", sensorDataAge)
end
local qualityText = string.format("Alt:%.2f Var:%.2f Age:%s", 
    altQuality, varQuality, ageText)
```

**Sensor-Alter** ist diagnostisch wertvoller als DR-Promille!

## 8. Loop-Änderungen

### Alt (v1.3):
```lua
local function loop()
    -- Sensoren manuell auslesen und Zähler updaten
    if altitudeSensorId ~= 0 then
        local sensor = system.getSensorByID(...)
        if sensor and sensor.valid then
            currentAltitude = sensor.value
            altitudeValidCount = altitudeValidCount + 1
        else
            altitudeInvalidCount = altitudeInvalidCount + 1
        end
    end
    
    -- Vario manuell auslesen
    if varioSensorId ~= 0 then
        local sensor = system.getSensorByID(...)
        if sensor and sensor.valid then
            currentVario = sensor.value
            varioValidCount = varioValidCount + 1
        end
    end
    
    updateAltitudeWithFallback()
    updateFlightMode()
    
    if shouldMakeCallout() then
        makeAltitudeCallout()
    end
end
```

### Neu (v1.4):
```lua
local function loop()
    -- ALLES in einer Funktion gekapselt
    updateSoftwareFlywheel()  -- Macht alles: Sensoren, Zähler, Fusion
    
    updateFlightMode()
    
    if shouldMakeCallout() then
        makeAltitudeCallout()
    end
end
```

**Vorteil**: Bessere Kapselung, keine Code-Duplikation

## 9. Statistik-Änderungen

### Entfernt:
```lua
local varUsedCount = 0      -- Nicht mehr nötig
local drUsedCount = 0       -- Nicht mehr nötig
```

### Neu:
```lua
local sensorCorrectionCount = 0  -- Wie oft korrigiert
local drModeCount = 0            -- Wie oft im DR
```

## 10. Kritische Funktions-Unterschiede

| Aspekt | v1.3 | v1.4 |
|--------|------|------|
| **Höhen-Quelle** | Sensor primär | Schwungrad primär |
| **Vario-Rolle** | Fallback | Kontinuierlich |
| **Vario-Filter** | Durchschnitt (nur +) | Median (±) |
| **Sensor-Rolle** | Daten-Quelle | Korrekturfaktor |
| **Übergänge** | Hart (Sprünge) | Weich (Fusion) |
| **Plausibilität** | Keine | Ja (Sprung-Check) |
| **Init-Logik** | Implizit | Explizit |
| **DR-Trigger** | avgClimbRate > 0 | Sensor > 20s alt |

## Zusammenfassung der Verbesserungen

1. ✅ **Präzisere Ansagen** durch kontinuierliches Schwungrad
2. ✅ **Robuster** gegen Telemetrie-Ausfälle (Median-Filter)
3. ✅ **Sanftere Übergänge** durch Sensor-Fusion
4. ✅ **Bessere Diagnose** durch Sensor-Alter Anzeige
5. ✅ **Plausibilitätsprüfung** filtert implausible Daten
6. ✅ **Sauberere Code-Struktur** (gekapselt)

## Migrations-Hinweis

**100% kompatibel** mit v1.3 Einstellungen!
- Keine Änderungen am JSON nötig
- Keine Änderungen am Formular
- Gleiche Audio-Dateien

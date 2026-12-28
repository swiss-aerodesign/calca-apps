-- ============================================================================
-- calca-Peak v-2.0 - Höhenansagen basierend auf Höhe und Vario
--                    Ueberbrückung von Telemetrie Unterbrüchen
-- 
-- Für Jeti Sender mit freigegebenem Lua
-- 
-- Autor: Walter Loetscher
-- Version: v-2.0 - Robustheit und Vereinheitlichung, keine Aenderung an
--                  Hoehenrechnung und Ansagen:
--                  1) Ein Sensorwert zaehlt nur noch, wenn er gueltig ist UND
--                     eine Zahl liefert. War im Menue eine Geraetezeile, Zeit,
--                     Datum oder eine GPS-Koordinate gewaehlt, stoppte die
--                     App im Loop. Die Sensorliste bietet diese Zeilen nicht
--                     mehr an (Parameter 0, Typ 5 und 9).
--                  2) Der Platz des gewaehlten Sensors in der Liste wird
--                     beim Start aus der gespeicherten ID und dem Parameter
--                     bestimmt, nicht mehr aus dem gespeicherten Index.
--                     Gelesen wurde schon bisher ueber die ID; das Menue
--                     zeigt so immer den Sensor, der gelesen wird, auch
--                     wenn sich die Liste aendert.
--                  3) Name und Version stehen als APP_NAME und APP_VERSION
--                     im Code (wie in calca-Elec). Die Sprachdatei enthaelt
--                     keine Version mehr und wird beim Laden nur noch einmal
--                     gelesen; Standardsprache ist neu Englisch (bisher
--                     Deutsch), wie bei den anderen Apps.
--                  4) metadata.lastUpdate wird in jedem Loop als erstes
--                     aufgefrischt; metadata.heartbeat = true zeigt das an.
--                     calca-Deck erkennt daran, ob calca-Peak noch laeuft.
--
-- Version: v-1.9 - Neu: Export-Tabelle _G["calca-Peak_G"] fuer Display-Apps
--                  (calca-Deck), analog zu den anderen calca-Apps: Hoehe,
--                  Vario, Flugmodus, Quelle der Hoehe und Zustand der
--                  Sensoren. Ab Firmware 6.03 bzw. 6.05 zusaetzlich ueber
--                  declareGlobal("gCalcaPeak", ...). Keine Aenderung an
--                  Hoehenrechnung, Ansagen oder Anzeige.
-- Version: v-1.8 - Display Hintergrund wählbar (Standard/Schwarz/Weiss)
-- ============================================================================

-- ============================================================================
-- LOKALE VARIABLEN UND SPRACHUNTERSTÜTZUNG
-- ============================================================================

local trans11, lng

-- v-2.0: Name und Version an einer einzigen Stelle (wie in calca-Elec)
local APP_NAME    = "calca-Peak"
local APP_VERSION = "v-2.0"
local APP_TITLE   = APP_NAME .. " " .. APP_VERSION

-- Read and set translations
local function setLanguage()
    lng = system.getLocale()
    local file = io.readall("Apps/calca-Peak/calca-Peak.jsn")
    local obj = json.decode(file)
    if(obj) then
        trans11 = obj[lng] or obj[obj.default]
    end
end

-- ============================================================================
-- DISPLAY-TYP ERKENNUNG
-- ============================================================================

-- Display-Typen
local DISPLAY_TYPES = {
    NewDisp = 1,    -- DS/DC 24 II (156x102 Pixel)
    NormDisp = 2    -- Alle anderen (151x69 Pixel)
}

-- Aktueller Display-Typ (wird in printTelemetry erkannt)
local currentDisplayType = DISPLAY_TYPES.NormDisp

-- Display-Typ anhand der Auflösung erkennen
local function detectDisplayType(width, height)
    if height > 70 then
        return DISPLAY_TYPES.NewDisp
    else
        return DISPLAY_TYPES.NormDisp
    end
end

-- ============================================================================
-- SENSOR-VERWALTUNG
-- ============================================================================

-- Sensor-Listen für die Auswahl
local sensorLabelList = {"---"}
local sensorIdList = {0}
local sensorParamList = {0}

-- Sensor-Indexe (welcher Sensor in der Liste ausgewählt ist)
local altitudeSensorIndex = 1
local varioSensorIndex = 1

-- Funktion zum Einlesen aller verfügbaren Sensoren
local function readSensors()
    local sensors = system.getSensors()
    for i, sensor in ipairs(sensors) do
        -- v-2.0: nur Messwerte mit Zahl. Parameter 0 ist die Geraetezeile,
        -- Typ 5 (Zeit/Datum) und 9 (GPS-Koordinaten) haben keinen Zahlenwert.
        if sensor.label and sensor.label ~= "" and sensor.param ~= 0
            and sensor.type ~= 5 and sensor.type ~= 9 then
            table.insert(sensorLabelList, sensor.label)
            table.insert(sensorIdList, sensor.id)
            table.insert(sensorParamList, sensor.param)
        end
    end
end

-- v-2.0: Platz eines gespeicherten Sensors in der Liste suchen (1 = "---").
-- Der gespeicherte Index allein genuegt nicht: aendert sich die Liste, zeigte
-- das Menue sonst einen anderen Sensor an als den, der gelesen wird.
local function sensorIndex(id, param)
    if id ~= 0 then
        for i = 2, #sensorIdList do
            if sensorIdList[i] == id and sensorParamList[i] == param then
                return i
            end
        end
    end
    return 1
end

-- ============================================================================
-- PROGRAMM-VARIABLEN
-- ============================================================================

-- Sensor-IDs und Parameter
local altitudeSensorId = 0
local altitudeSensorParam = 0
local varioSensorId = 0
local varioSensorParam = 0

-- Flugmodus-Variablen
local flightMode = "Hold"      -- Hold, Climb, Flight
local modeReferenceAlt = 0     -- Referenzhöhe für Moduswechsel
local holdStartTime = 0        -- Zeit seit Modus Hold aktiv ist
local ALTITUDE_CHANGE_THRESHOLD = 15  -- 15 Meter für Moduswechsel
local HOLD_GROUND_TOLERANCE = 10      -- ±10 Meter für Boden-Erkennung
local HOLD_GROUND_DURATION = 10       -- 10 Sekunden am Boden für Hold

-- ============================================================================
-- SOFTWARE-SCHWUNGRAD (FLYWHEEL) VARIABLEN
-- ============================================================================

-- Virtueller Höhenmesser (das "Schwungrad")
local virtualAltitude = 0          -- Die durch Vario hochgerechnete Höhe
local lastUpdateTime = 0           -- Letzte Aktualisierung
local isInitialized = false        -- Wurde das System initialisiert?

-- Physischer Sensor
local lastSensorAltitude = 0       -- Letzte gültige Sensor-Höhe
local lastSensorTime = 0           -- Zeitpunkt der letzten gültigen Sensor-Höhe
local sensorDataAge = 0            -- Alter der Sensor-Daten in Sekunden

-- Vario Daten und Smoothing
local currentVario = 0             -- Aktueller Vario-Wert
local smoothedVario = 0            -- Geglätteter Vario-Wert für Schwungrad
local varioSamples = {}            -- Ringbuffer für Vario-Glättung
local maxVarioSamples = 5          -- Anzahl Samples für Glättung (kleinerer Wert = reaktiver)

-- Datenqualität und Plausibilität
local MAX_PLAUSIBLE_VARIO = 15.0   -- Max. plausible Steig-/Sinkrate (m/s)
local MAX_SENSOR_JUMP = 10.0       -- Max. plausibler Höhensprung zwischen Messungen (m)
local SENSOR_TIMEOUT = 5.0         -- Nach 5s ohne Sensor → rein Vario-basiert
local CRITICAL_TIMEOUT = 20.0      -- Nach 20s → kritische Warnung

-- Sensor Fusion Parameter
local CORRECTION_FACTOR = 0.3      -- Wie stark korrigiert der Sensor (0.0 - 1.0)
                                   -- 0.0 = nur Vario, 1.0 = sofort auf Sensor springen
                                   -- 0.3 = sanfte Anpassung über mehrere Updates

-- Status-Anzeige
local altitudeSource = "Init"      -- Init, Var+Alt, Var, DR, ---
local displayAltitude = 0          -- Die anzuzeigende Höhe

-- Statistik (Zählung erst nach altitudeFirstValidReceived = Boden ausgeklammert)
local altitudeValidCount = 0
local altitudeInvalidCount = 0
local varioValidCount = 0
local varioInvalidCount = 0
local sensorCorrectionCount = 0    -- Wie oft Sensor korrigiert hat
local drModeCount = 0              -- Zyklen im DR-Modus
local totalCycleCount = 0          -- Gesamtzyklen nach erster gültiger Höhe

-- Flags
local altitudeFirstValidReceived = false

-- DR-Modus Timing
local drModeStartTime = 0             -- Zeitpunkt des DR-Eintritts
local drWarning5sPlayed = false        -- 5s-Warnung bereits abgespielt?
local DR_FULL_VARIO_DURATION = 5.0     -- Sekunden mit vollem Schwungrad
local DR_RAMPDOWN_DURATION = 5.0       -- Sekunden für Abbremsen auf 0

-- Display-Status für Balken (gesetzt in loop, gelesen in printTelemetry)
local displayAltValid = false          -- Höhensensor liefert gültige Daten
local displayVarValid = false          -- Vario liefert brauchbare Daten
local drActive = false                 -- DR-Modus aktiv
local drPhase2 = false                 -- DR 5-10 Sekunden (orange Phase)
local drPhase3 = false                 -- DR > 10 Sekunden (rot, unzuverlässig)

-- Ansage Logik
local lastCalloutAltitude = 0
local lastCalloutTime = 0

-- Formular-Variablen (Indexe für Auswahl)
local operatingModeIndex = 3   -- 1=Steigflug, 2=Sinkflug, 3=Kombiniert, 4=Auto Light, 5=Auto Heavy
local intervalIndex = 2        -- 1=20m, 2=50m, 3=100m, 4=15s, 5=30s, 6=45s
local calloutStyleIndex = 2    -- 1=nackte Zahl, 2=mit Einheit
local anticipationTime = 10    -- Vorzündung in 1/10 Sekunden (10 = 1.0s), Bereich 0-50
local displayBgWhite = 0       -- Display Hintergrund: 0=Schwarz (Default), 1=Weiss

-- Intervall-Definitionen
local INTERVAL_VALUES = {20, 50, 100, 15, 30, 45}  -- Meter oder Sekunden

-- ============================================================================
-- EXPORT FUER DISPLAY-APPS (v-1.9)
-- ----------------------------------------------------------------------------
-- Wird am Ende von loop() in jedem Durchlauf aufgefrischt.
-- ============================================================================
_G["calca-Peak_G"] = {
    altitude = 0,           -- angezeigte Hoehe in m (Schwungrad)
    vario = 0,              -- aktueller Vario-Wert in m/s
    flightMode = "Hold",    -- Hold, Climb, Flight
    altitudeSource = "Init",-- Init, Var+Alt, Var, DR, ---
    sensorAssigned = false, -- true = ein Hoehensensor ist gewaehlt
    altValid = false,       -- Hoehensensor liefert gueltige Daten
    varValid = false,       -- Vario liefert brauchbare Daten
    drLevel = 0,            -- Dead Reckoning: 0 = nein, 1 = aktiv, 2 = 5-10 s, 3 = ueber 10 s
    metadata = {
        version = APP_VERSION,
        programName = APP_NAME,
        lastUpdate = 0,
        heartbeat = true        -- v-2.0: lastUpdate wird in jedem Loop aufgefrischt
    }
}
if type(declareGlobal) == "function"
   and ((system.getVersion() == "6.03") or (system.getVersion() >= "6.05")) then
    declareGlobal("gCalcaPeak", _G["calca-Peak_G"])
end

-- ============================================================================
-- FORWARD-DEKLARATIONEN
-- ============================================================================

local saveSettings
local loadSettings
local getTimestamp
local round

-- ============================================================================
-- HILFSFUNKTIONEN
-- ============================================================================

-- Rundet eine Zahl auf die angegebene Anzahl Dezimalstellen
round = function(num, decimals)
    local mult = 10^(decimals or 0)
    return math.floor(num * mult + 0.5) / mult
end

-- Gibt die aktuelle Zeit in Sekunden zurück
getTimestamp = function()
    return system.getTimeCounter() / 1000.0
end

-- Prüft ob ein Wert plausibel ist
local function isPlausible(value, minVal, maxVal)
    return value and value >= minVal and value <= maxVal
end

-- ============================================================================
-- VARIO SMOOTHING (Glättung)
-- ============================================================================

local function addVarioSample(varioValue)
    -- Füge neuen Wert hinzu
    table.insert(varioSamples, varioValue)
    
    -- Begrenze Ringbuffer-Größe
    if #varioSamples > maxVarioSamples then
        table.remove(varioSamples, 1)
    end
    
    -- Berechne Median für robuste Glättung (besser als Durchschnitt bei Ausreißern)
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

-- ============================================================================
-- SENSOR-FUNKTIONEN
-- ============================================================================

local function readAltitudeSensor()
    if altitudeSensorId == 0 then
        return nil, false
    end
    
    local sensor = system.getSensorByID(altitudeSensorId, altitudeSensorParam)
    -- v-2.0: nur ein Zahlenwert zaehlt
    if sensor and sensor.valid and type(sensor.value) == "number" then
        return sensor.value, true
    end
    return nil, false
end

local function readVarioSensor()
    if varioSensorId == 0 then
        return nil, false
    end
    
    local sensor = system.getSensorByID(varioSensorId, varioSensorParam)
    -- v-2.0: nur ein Zahlenwert zaehlt
    if sensor and sensor.valid and type(sensor.value) == "number" then
        return sensor.value, true
    end
    return nil, false
end

-- ============================================================================
-- SOFTWARE-SCHWUNGRAD (FLYWHEEL) HAUPTLOGIK
-- ============================================================================

local function updateSoftwareFlywheel()
    local now = getTimestamp()
    local deltaTime = 0
    
    -- Delta-Zeit berechnen
    if lastUpdateTime > 0 then
        deltaTime = now - lastUpdateTime
    end
    lastUpdateTime = now
    
    -- Sensoren auslesen
    local sensorAlt, sensorValid = readAltitudeSensor()
    local varioValue, varioValid = readVarioSensor()
    
    -- ========================================================================
    -- VARIO VERARBEITUNG (immer, wenn verfügbar)
    -- ========================================================================
    
    if varioValid and isPlausible(varioValue, -MAX_PLAUSIBLE_VARIO, MAX_PLAUSIBLE_VARIO) then
        currentVario = varioValue
        addVarioSample(varioValue)
        
        if altitudeFirstValidReceived then
            varioValidCount = varioValidCount + 1
        end
    else
        -- Vario ungültig oder implausibel
        if altitudeFirstValidReceived then
            varioInvalidCount = varioInvalidCount + 1
        end
    end
    
    -- ========================================================================
    -- HÖHENSENSOR VERARBEITUNG
    -- ========================================================================
    
    local sensorGood = false
    local sensorJumpPlausible = true
    
    if sensorValid then
        -- Prüfe auf implausible Sprünge (nur wenn schon initialisiert)
        if lastSensorTime > 0 then
            local sensorDelta = math.abs(sensorAlt - lastSensorAltitude)
            local timeSinceLastSensor = now - lastSensorTime
            
            -- Erlaube größere Sprünge wenn lange keine Daten
            local maxJump = MAX_SENSOR_JUMP * (1 + timeSinceLastSensor)
            
            if sensorDelta > maxJump then
                sensorJumpPlausible = false
            end
        end
        
        if sensorJumpPlausible then
            lastSensorAltitude = sensorAlt
            lastSensorTime = now
            sensorGood = true
            
            if not altitudeFirstValidReceived then
                altitudeFirstValidReceived = true
            end
            
            if altitudeFirstValidReceived then
                altitudeValidCount = altitudeValidCount + 1
            end
        else
            -- Sensor-Sprung war implausibel → ignorieren
            if altitudeFirstValidReceived then
                altitudeInvalidCount = altitudeInvalidCount + 1
            end
        end
    else
        -- Sensor ungültig
        if altitudeFirstValidReceived then
            altitudeInvalidCount = altitudeInvalidCount + 1
        end
    end
    
    -- Alter der Sensor-Daten aktualisieren
    if lastSensorTime > 0 then
        sensorDataAge = now - lastSensorTime
    else
        sensorDataAge = 999  -- Sehr alt = nie gültige Daten
    end
    
    -- ========================================================================
    -- INITIALISIERUNG (beim ersten gültigen Sensor-Wert)
    -- ========================================================================
    
    if not isInitialized and sensorGood then
        virtualAltitude = lastSensorAltitude
        displayAltitude = lastSensorAltitude
        isInitialized = true
        altitudeSource = "Var+Alt"
        return
    end
    
    if not isInitialized then
        -- Warten auf erste gültige Daten
        displayAltitude = 0
        altitudeSource = "Init"
        return
    end
    
    -- ========================================================================
    -- SCHWUNGRAD HOCHRECHNEN (mit Vario)
    -- ========================================================================
    
    -- Vario-Skalierung: Im DR-Modus nach 5s linear abbremsen
    local varioScale = 1.0
    if altitudeSource == "DR" and drModeStartTime > 0 then
        local drDuration = now - drModeStartTime
        if drDuration > DR_FULL_VARIO_DURATION then
            -- Linear von 1.0 auf 0.0 über DR_RAMPDOWN_DURATION Sekunden
            varioScale = math.max(0, 1.0 - (drDuration - DR_FULL_VARIO_DURATION) / DR_RAMPDOWN_DURATION)
        end
    end
    
    if deltaTime > 0 and #varioSamples > 0 then
        -- Benutze geglättetes Vario für stabilere Hochrechnung
        virtualAltitude = virtualAltitude + (smoothedVario * deltaTime * varioScale)
    end
    
    -- ========================================================================
    -- SENSOR FUSION (Korrektur durch physischen Sensor)
    -- ========================================================================
    
    if sensorGood and sensorDataAge < SENSOR_TIMEOUT then
        if drModeStartTime > 0 then
            -- Nach DR-Modus: Direkt auf Sensor springen (nicht sanft korrigieren)
            -- Verhindert "Nachhol-Ansagen" durch schrittweise Korrektur
            virtualAltitude = lastSensorAltitude
            lastCalloutAltitude = lastSensorAltitude
            lastCalloutTime = now
        else
            -- Normalbetrieb: Sanfte Korrektur des Schwungrads
            local error = lastSensorAltitude - virtualAltitude
            virtualAltitude = virtualAltitude + (error * CORRECTION_FACTOR)
        end
        
        altitudeSource = "Var+Alt"  -- Beide Quellen gut
        sensorCorrectionCount = sensorCorrectionCount + 1
        drModeStartTime = 0
        drWarning5sPlayed = false
        
        -- Display-Status
        displayAltValid = true
        displayVarValid = true
        drActive = false
        drPhase2 = false
        drPhase3 = false
        
    elseif #varioSamples > 0 and sensorDataAge < CRITICAL_TIMEOUT
           and math.abs(smoothedVario) > 0.05 then
        -- Höhensensor ausgefallen, aber Vario zeigt Steigen/Sinken
        -- Vario != 0 bedeutet echte Daten → Schwungrad weiterrechnen
        altitudeSource = "Var"  -- Nur Vario
        drModeStartTime = 0
        drWarning5sPlayed = false
        
        -- Display-Status: Alt rot, Var grün
        displayAltValid = false
        displayVarValid = true
        drActive = false
        drPhase2 = false
        drPhase3 = false
        
    elseif #varioSamples > 0 then
        -- Höhensensor ausgefallen UND Vario = 0 (Aussetzer?)
        -- ODER Sensor-Daten älter als CRITICAL_TIMEOUT
        -- → Dead Reckoning
        altitudeSource = "DR"
        drModeCount = drModeCount + 1
        
        -- DR-Timer starten beim ersten Eintritt
        if drModeStartTime == 0 then
            drModeStartTime = now
        end
        
        local drDuration = now - drModeStartTime
        
        -- Display-Status: Alt rot, Var rot, DR Phasen
        displayAltValid = false
        displayVarValid = false
        drActive = true
        drPhase2 = (drDuration >= DR_FULL_VARIO_DURATION)
        drPhase3 = (drDuration >= DR_FULL_VARIO_DURATION + DR_RAMPDOWN_DURATION)
        
        -- Akustische Warnung nach 5 Sekunden DR
        if drPhase2 and not drWarning5sPlayed then
            local warningFile
            if lng == "de" then
                warningFile = "/Apps/calca-Peak/altFail_de.wav"
            else
                warningFile = "/Apps/calca-Peak/altFail_en.wav"
            end
            system.playFile(warningFile, AUDIO_QUEUE)
            drWarning5sPlayed = true
        end
        
    else
        -- Keine Daten verfügbar
        altitudeSource = "---"
        displayAltValid = false
        displayVarValid = false
        drActive = false
        drPhase2 = false
        drPhase3 = false
    end
    
    -- Display-Höhe = virtuelles Schwungrad
    displayAltitude = virtualAltitude
end

-- ============================================================================
-- FLUGMODUS-LOGIK
-- ============================================================================

local function updateFlightMode()
    local now = getTimestamp()
    local altChange = displayAltitude - modeReferenceAlt
    
    if flightMode == "Hold" then
        -- Wechsel zu Climb wenn 15m gewonnen
        if altChange >= ALTITUDE_CHANGE_THRESHOLD then
            flightMode = "Climb"
            modeReferenceAlt = displayAltitude
        end
        
    elseif flightMode == "Climb" then
        -- Im Steigflug: Referenz nachführen wenn wir höher steigen
        if displayAltitude > modeReferenceAlt then
            modeReferenceAlt = displayAltitude
        end
        
        -- Wechsel zu Flight wenn 15m verloren
        if altChange <= -ALTITUDE_CHANGE_THRESHOLD then
            flightMode = "Flight"
            modeReferenceAlt = displayAltitude
        end
        
    elseif flightMode == "Flight" then
        -- Im Sinkflug: Referenz nachführen wenn wir tiefer sinken
        if displayAltitude < modeReferenceAlt then
            modeReferenceAlt = displayAltitude
        end
        
        -- Wechsel zurück zu Climb wenn 15m gewonnen
        if altChange >= ALTITUDE_CHANGE_THRESHOLD then
            flightMode = "Climb"
            modeReferenceAlt = displayAltitude
        end
        
        -- Prüfe auf Landung (0m ±10m für 10 Sekunden)
        if math.abs(displayAltitude) <= HOLD_GROUND_TOLERANCE then
            if holdStartTime == 0 then
                holdStartTime = now
            elseif (now - holdStartTime) >= HOLD_GROUND_DURATION then
                flightMode = "Hold"
                modeReferenceAlt = 0
                holdStartTime = 0
                lastCalloutAltitude = 0
                lastCalloutTime = 0
            end
        else
            holdStartTime = 0
        end
    end
end

-- ============================================================================
-- ANSAGE-LOGIK
-- ============================================================================

local function getIntervalValue()
    return INTERVAL_VALUES[intervalIndex]
end

local function isTimeInterval()
    return intervalIndex >= 4  -- Ab Index 4 sind es Zeitintervalle (15s, 30s, 45s)
end

local function shouldMakeCallout()
    -- In Hold keine Ansagen
    if flightMode == "Hold" then
        return false
    end
    
    -- Nicht initialisiert: keine Ansagen
    if not isInitialized then
        return false
    end
    
    -- Betriebsmodus prüfen
    local mode = operatingModeIndex
    if mode == 1 and flightMode ~= "Climb" then  -- Nur Steigflug
        return false
    elseif mode == 2 and flightMode ~= "Flight" then  -- Nur Sinkflug
        return false
    end
    -- Bei 3=Kombiniert, 4=Auto Light, 5=Auto Heavy immer prüfen (wenn nicht Hold)
    
    -- Auto Light: 30s ODER 100m (was früher kommt)
    if mode == 4 then
        local now = getTimestamp()
        local timePassed = (lastCalloutTime == 0) or (now - lastCalloutTime) >= 30
        -- Vorzündung: vorausberechnete Höhe für Höhen-Trigger
        local anticipationSec = anticipationTime / 10.0
        local predictedAlt = displayAltitude + (smoothedVario * anticipationSec)
        local altDiff = math.abs(predictedAlt - lastCalloutAltitude)
        local heightPassed = altDiff >= 100
        
        if timePassed or heightPassed then
            lastCalloutTime = now
            lastCalloutAltitude = round(predictedAlt / 100) * 100
            return true
        end
        return false
    end
    
    -- Auto Heavy: 20s ODER 50m (was früher kommt)
    if mode == 5 then
        local now = getTimestamp()
        local timePassed = (lastCalloutTime == 0) or (now - lastCalloutTime) >= 20
        -- Vorzündung: vorausberechnete Höhe für Höhen-Trigger
        local anticipationSec = anticipationTime / 10.0
        local predictedAlt = displayAltitude + (smoothedVario * anticipationSec)
        local altDiff = math.abs(predictedAlt - lastCalloutAltitude)
        local heightPassed = altDiff >= 50
        
        if timePassed or heightPassed then
            lastCalloutTime = now
            lastCalloutAltitude = round(predictedAlt / 50) * 50
            return true
        end
        return false
    end
    
    -- Standard Intervall-Logik
    local interval = getIntervalValue()
    local now = getTimestamp()
    
    if isTimeInterval() then
        -- Zeitbasiertes Intervall: keine Vorzündung (Zeit-Trigger)
        if lastCalloutTime == 0 or (now - lastCalloutTime) >= interval then
            lastCalloutTime = now
            lastCalloutAltitude = displayAltitude
            return true
        end
    else
        -- Höhenbasiertes Intervall mit Vorzündung
        local anticipationSec = anticipationTime / 10.0
        local predictedAlt = displayAltitude + (smoothedVario * anticipationSec)
        local altDiff = math.abs(predictedAlt - lastCalloutAltitude)
        if altDiff >= interval then
            -- Auf Intervall runden (basierend auf vorausberechneter Höhe)
            lastCalloutAltitude = round(predictedAlt / interval) * interval
            lastCalloutTime = now
            return true
        end
    end
    
    return false
end

local function makeAltitudeCallout()
    local alt
    
    -- Bei Zeitintervall (Modi 1-3 mit Zeitwahl): aktuelle Höhe ansagen
    -- Sonst (Höhenintervall oder Auto-Modi): gerundeten Wert ansagen
    -- damit immer saubere Vielfache kommen (50, 100, 150... statt 51, 101, 151)
    if isTimeInterval() and operatingModeIndex <= 3 then
        alt = round(displayAltitude, 0)
    else
        alt = lastCalloutAltitude
    end
    
    if calloutStyleIndex == 1 then
        -- Nackte Zahl
        system.playNumber(alt, 0)
    else
        -- Mit Einheit
        system.playNumber(alt, 0, "m")
    end
end

-- ============================================================================
-- FORMULAR-FUNKTIONEN
-- ============================================================================

local function altitudeSensorChanged(value)
    altitudeSensorIndex = value
    if value > 1 then
        altitudeSensorId = sensorIdList[value]
        altitudeSensorParam = sensorParamList[value]
    else
        altitudeSensorId = 0
        altitudeSensorParam = 0
    end
    saveSettings()
end

local function varioSensorChanged(value)
    varioSensorIndex = value
    if value > 1 then
        varioSensorId = sensorIdList[value]
        varioSensorParam = sensorParamList[value]
    else
        varioSensorId = 0
        varioSensorParam = 0
    end
    saveSettings()
end

local function operatingModeChanged(value)
    operatingModeIndex = value
    saveSettings()
end

local function intervalChanged(value)
    intervalIndex = value
    saveSettings()
end

local function calloutStyleChanged(value)
    calloutStyleIndex = value
    saveSettings()
end

local function anticipationTimeChanged(value)
    anticipationTime = value
    saveSettings()
end

-- Formular erstellen
local function initForm(formID)

	-- Formular-Titel setzen
    form.setTitle(APP_TITLE .. " - " .. trans11.formTitle)

    -- Höhensensor auswählen
    form.addRow(2)
    form.addLabel({label=trans11.altitudeSensor, width=200})
    form.addSelectbox(sensorLabelList, altitudeSensorIndex, true, altitudeSensorChanged)
    
    -- Vario-Sensor auswählen
    form.addRow(2)
    form.addLabel({label=trans11.varioSensor, width=200})
    form.addSelectbox(sensorLabelList, varioSensorIndex, true, varioSensorChanged)
    
    -- Betriebsmodus
    form.addRow(2)
    form.addLabel({label=trans11.operatingMode, width=200})
    form.addSelectbox(trans11.operatingModes, operatingModeIndex, true, operatingModeChanged)
    
    -- Intervall
    form.addRow(2)
    form.addLabel({label=trans11.interval, width=200})
    form.addSelectbox(trans11.intervals, intervalIndex, true, intervalChanged)
    
    -- Ansage-Stil
    form.addRow(2)
    form.addLabel({label=trans11.calloutStyle, width=200})
    form.addSelectbox(trans11.calloutStyles, calloutStyleIndex, true, calloutStyleChanged)
    
    -- Vorzündung (Anticipation)
    form.addRow(2)
    form.addLabel({label=trans11.anticipation, width=200})
    form.addIntbox(anticipationTime, 0, 50, 10, 1, 1, anticipationTimeChanged, {label="s"})
    
    -- Hintergrund
    form.addRow(2)
    form.addLabel({label=trans11.displayBackground, width=200})
    form.addSelectbox({trans11.displayBgBlack, trans11.displayBgWhite}, displayBgWhite + 1, true,
        function(value) 
            displayBgWhite = value - 1
            saveSettings() 
        end)
	
	-- Footer
    form.addSpacer(320, 10)
    form.addRow(1)
    form.addLabel({label = trans11.footerText, font = FONT_MINI})
	
end

-- ============================================================================
-- EINSTELLUNGEN SPEICHERN UND LADEN
-- ============================================================================

saveSettings = function()
    system.pSave("altitudeSensorIndex", altitudeSensorIndex)
    system.pSave("altitudeSensorId", altitudeSensorId)
    system.pSave("altitudeSensorParam", altitudeSensorParam)
    system.pSave("varioSensorIndex", varioSensorIndex)
    system.pSave("varioSensorId", varioSensorId)
    system.pSave("varioSensorParam", varioSensorParam)
    system.pSave("operatingModeIndex", operatingModeIndex)
    system.pSave("intervalIndex", intervalIndex)
    system.pSave("calloutStyleIndex", calloutStyleIndex)
    system.pSave("anticipationTime", anticipationTime)
    system.pSave("displayBgWhite", displayBgWhite)
end

loadSettings = function()
    altitudeSensorIndex = system.pLoad("altitudeSensorIndex", 1)
    altitudeSensorId = system.pLoad("altitudeSensorId", 0)
    altitudeSensorParam = system.pLoad("altitudeSensorParam", 0)
    varioSensorIndex = system.pLoad("varioSensorIndex", 1)
    varioSensorId = system.pLoad("varioSensorId", 0)
    varioSensorParam = system.pLoad("varioSensorParam", 0)
    -- v-2.0: Platz in der Liste aus ID und Parameter bestimmen
    altitudeSensorIndex = sensorIndex(altitudeSensorId, altitudeSensorParam)
    varioSensorIndex = sensorIndex(varioSensorId, varioSensorParam)
    operatingModeIndex = system.pLoad("operatingModeIndex", 3)
    intervalIndex = system.pLoad("intervalIndex", 2)
    calloutStyleIndex = system.pLoad("calloutStyleIndex", 2)
    anticipationTime = system.pLoad("anticipationTime", 10)
    displayBgWhite = system.pLoad("displayBgWhite", 0)
end

-- ============================================================================
-- TELEMETRIE-ANZEIGE
-- ============================================================================

local function printTelemetry(width, height)
    -- Display-Typ erkennen
    currentDisplayType = detectDisplayType(width, height)
    
    -- Hintergrund zeichnen
    if displayBgWhite == 1 then
        lcd.setColor(255, 255, 255)
    else
        lcd.setColor(0, 0, 0)
    end
    lcd.drawFilledRectangle(0, 0, width - 1, height - 1)
    
    -- Textfarbe je nach Hintergrund
    local textColor = displayBgWhite == 1 and {0, 0, 0} or {255, 255, 255}
    
    -- ========================================================================
    -- DREI STATUS-BALKEN OBEN (Alt, Var, DR)
    -- ========================================================================
    
    local barHeight = 12
    local barGap = 2
    local barWidth = math.floor((width - 8) / 3)
    local bar1X = 2
    local bar2X = bar1X + barWidth + 2
    local bar3X = bar2X + barWidth + 2
    
    -- Balken 1: Alt - Grün wenn gültig, Rot wenn ungültig
    if displayAltValid then
        lcd.setColor(0, 255, 0)  -- Grün
    else
        lcd.setColor(255, 0, 0)  -- Rot
    end
    lcd.drawFilledRectangle(bar1X, barGap, barWidth, barHeight)
    -- Text "Alt" mittig auf Balken 1
    lcd.setColor(255, 255, 255)  -- Weiss (auf farbigem Balken immer weiss)
    local text1 = "Alt"
    local textWidth1 = lcd.getTextWidth(FONT_MINI, text1)
    local textX1 = bar1X + math.floor((barWidth - textWidth1) / 2)
    lcd.drawText(textX1, barGap, text1, FONT_MINI)
    
    -- Balken 2: Var - Grün wenn gültig, Rot wenn ungültig
    if displayVarValid then
        lcd.setColor(0, 255, 0)  -- Grün
    else
        lcd.setColor(255, 0, 0)  -- Rot
    end
    lcd.drawFilledRectangle(bar2X, barGap, barWidth, barHeight)
    -- Text "Var" mittig auf Balken 2
    lcd.setColor(255, 255, 255)  -- Weiss
    local text2 = "Var"
    local textWidth2 = lcd.getTextWidth(FONT_MINI, text2)
    local textX2 = bar2X + math.floor((barWidth - textWidth2) / 2)
    lcd.drawText(textX2, barGap, text2, FONT_MINI)
    
    -- Balken 3: DR - Hintergrundfarbe normal, Grün (<5s), Orange (5-10s), Rot (>10s)
    if drPhase3 then
        lcd.setColor(255, 0, 0)      -- Rot (DR > 10s, unzuverlässig)
    elseif drPhase2 then
        lcd.setColor(255, 165, 0)    -- Orange (DR 5-10s, Schwungrad bremst)
    elseif drActive then
        lcd.setColor(0, 255, 0)      -- Grün (DR <5s, Schwungrad läuft)
    else
        -- Inaktiver DR-Balken: Farbe passend zum Hintergrund
        if displayBgWhite == 1 then
            lcd.setColor(200, 200, 200)  -- Hellgrau auf weissem Hintergrund
        else
            lcd.setColor(0, 0, 0)        -- Schwarz auf schwarzem Hintergrund
        end
    end
    lcd.drawFilledRectangle(bar3X, barGap, barWidth, barHeight)
    -- Text "DR" mittig auf Balken 3
    lcd.setColor(255, 255, 255)  -- Weiss
    local text3 = "DR"
    local textWidth3 = lcd.getTextWidth(FONT_MINI, text3)
    local textX3 = bar3X + math.floor((barWidth - textWidth3) / 2)
    lcd.drawText(textX3, barGap, text3, FONT_MINI)
    
    -- ========================================================================
    -- REST DES DISPLAYS
    -- ========================================================================
    
    -- Y-Offset für alle weiteren Elemente (nach den Balken)
    local yOffset = barHeight + barGap + 2
    
    -- Textfarbe setzen
    lcd.setColor(textColor[1], textColor[2], textColor[3])
    
    -- Font-Größe basierend auf Display-Typ
    local mainFont = FONT_MAXI
    local yPositionCenter = math.floor((height - 30) / 2) + math.floor(yOffset / 2) - 5
    
    if currentDisplayType == DISPLAY_TYPES.NewDisp then
        yPositionCenter = math.floor((height - 60) / 2) + math.floor(yOffset / 2) - 5
    end
    
    -- OBEN LINKS: Flugmodus anzeigen (unter den Balken)
    local modeText = string.format("%s", flightMode)
    lcd.drawText(2, yOffset + 2, modeText, FONT_MINI)
    
    -- OBEN RECHTS: Vario anzeigen (unter den Balken)
    if varioSensorId ~= 0 then
        local varioText = string.format("%.1f m/s", currentVario)
        local textWidth = lcd.getTextWidth(FONT_MINI, varioText)
        lcd.drawText(width - textWidth - 2, yOffset + 2, varioText, FONT_MINI)
    end
    
    -- MITTE: Höhe in großer Schrift
    if altitudeSensorId ~= 0 then
        -- KRITISCH: Höhe in ROT wenn DR (Dead Reckoning)
        if altitudeSource == "DR" then
            lcd.setColor(255, 0, 0)  -- ROT für kritische Höhe
        else
            lcd.setColor(textColor[1], textColor[2], textColor[3])
        end
        
        local altitudeText = string.format("%.0f m", displayAltitude)
        local textWidth = lcd.getTextWidth(mainFont, altitudeText)
        local xPosition = math.floor((width - textWidth) / 2)
        lcd.drawText(xPosition, yPositionCenter, altitudeText, mainFont)
        
        -- Farbe zurück auf Textfarbe setzen
        lcd.setColor(textColor[1], textColor[2], textColor[3])
    else
        local errorText = trans11.telemetryAltitudeNotAssigned
        local textWidth = lcd.getTextWidth(FONT_NORMAL, errorText)
        local xPosition = math.floor((width - textWidth) / 2)
        lcd.drawText(xPosition, yPositionCenter, errorText, FONT_NORMAL)
    end
    
    -- ========================================================================
    -- UNTEN: Qualitätswerte in Prozent
    -- ========================================================================
    local yBottom = height - 11    -- Altes Display (151x69): Position 58 (1px höher)
    if height > 70 then
        yBottom = height - 40      -- Neues Display (156x102): Position 62 (30px höher)
    end
    
    -- Alt Qualität in Prozent (gültige Pakete seit erstem Empfang)
    local altPercent = 100
    local altTotal = altitudeValidCount + altitudeInvalidCount
    if altTotal > 0 then
        altPercent = math.floor(altitudeValidCount / altTotal * 100 + 0.5)
    end
    
    -- Var Qualität in Prozent
    local varPercent = 100
    local varTotal = varioValidCount + varioInvalidCount
    if varTotal > 0 then
        varPercent = math.floor(varioValidCount / varTotal * 100 + 0.5)
    end
    
    -- DR Anteil in Prozent (Anteil der Flugzeit im DR-Modus)
    local drPercent = 0
    if altTotal > 0 then
        drPercent = math.floor(drModeCount / altTotal * 100 + 0.5)
    end
    
    -- Qualitäts-Text zusammenstellen
    local qualityText = string.format("Alt:%d%% Var:%d%% DR:%d%%", altPercent, varPercent, drPercent)
    
    -- Zentrieren oder links/rechts anpassen je nach Display-Breite
    if width >= 152 then
        -- Großes Display: zentrieren
        local textWidth = lcd.getTextWidth(FONT_MINI, qualityText)
        local xCenter = math.floor((width - textWidth) / 2)
        lcd.drawText(xCenter, yBottom, qualityText, FONT_MINI)
    else
        -- Kleines Display: von links nach rechts
        lcd.drawText(2, yBottom, qualityText, FONT_MINI)
    end
end

-- ============================================================================
-- HAUPT-LOOP
-- ============================================================================

local function loop()
    -- v-2.0: Lebenszeichen fuer Display-Apps (calca-Deck) als erstes in jedem Loop
    local gBeat = _G["calca-Peak_G"]
    if gBeat then gBeat.metadata.lastUpdate = system.getTimeCounter() end

    -- Software-Schwungrad aktualisieren (kontinuierlich)
    updateSoftwareFlywheel()
    
    -- Flugmodus aktualisieren
    updateFlightMode()
    
    -- Ansage prüfen und ausführen
    if shouldMakeCallout() then
        makeAltitudeCallout()
    end

    -- v-1.9: Export fuer Display-Apps (calca-Deck)
    local g = _G["calca-Peak_G"]
    if g then
        g.altitude       = displayAltitude
        g.vario          = currentVario
        g.flightMode     = flightMode
        g.altitudeSource = altitudeSource
        g.sensorAssigned = (altitudeSensorId ~= 0)
        g.altValid       = displayAltValid
        g.varValid       = displayVarValid
        if drPhase3 then
            g.drLevel = 3
        elseif drPhase2 then
            g.drLevel = 2
        elseif drActive then
            g.drLevel = 1
        else
            g.drLevel = 0
        end
        g.metadata.lastUpdate = system.getTimeCounter()
    end
end

-- ============================================================================
-- INITIALISIERUNG
-- ============================================================================

local function init()
    -- Sprache setzen
    setLanguage()
    
    -- Sicherheitsprüfung für trans11
    if not trans11 then
        system.messageBox("Fehler: Sprachdatei nicht gefunden!", 5)
        return
    end
    
    -- Sensoren einlesen
    readSensors()
    
    -- Einstellungen laden
    loadSettings()
    
    -- Formular registrieren
    system.registerForm(1, MENU_MAIN, APP_TITLE, initForm)
    
    -- Telemetrie registrieren
    system.registerTelemetry(1, APP_TITLE, 2, printTelemetry)
end

-- ============================================================================
-- EXPORT
-- ============================================================================

-- Rückgabe der Hauptfunktionen
return {
    init = init,
    loop = loop,
    author = "Walter Loetscher",
    version = APP_VERSION,
    name = APP_NAME
}

-- ============================================================================
-- calca-Box v-3.5 - Duale Akku-Überwachung für Jeti Sender
-- 
-- Für Jeti Sender mit freigegebenem Lua und Farbdisplays
-- 
-- Autor: Walter Loetscher
-- Version: v-3.5 - Robustheit und Vereinheitlichung, keine Aenderung an
--                  Messung und Alarmen:
--                  1) Ein Sensorwert zaehlt nur noch, wenn er gueltig ist UND
--                     eine Zahl liefert. Zeit, Datum und GPS-Koordinaten sind
--                     gueltig, haben aber keinen Zahlenwert; war so eine Zeile
--                     gewaehlt, stoppte die App im Loop. In der Sensorliste
--                     des Menues fehlen diese Zeilen jetzt (Typ 5 und 9).
--                  2) Ob ein Sensor zugewiesen ist, wird mit ~= 0 geprueft
--                     statt mit > 0 (wie in calca-Peak, calca-Spd und
--                     calca-Deck). Der Sender rechnet mit 32-Bit-Zahlen mit
--                     Vorzeichen; eine grosse Sensor-ID kann dort negativ
--                     sein und galt bisher als nicht zugewiesen.
--                  3) Das abgelaufene Alarm-Flag wird im Loop geloescht,
--                     nicht mehr in der Anzeige.
--                  4) Name und Version stehen als APP_NAME und APP_VERSION
--                     im Code (wie in calca-Elec). Die Sprachdatei enthaelt
--                     keine Version mehr; Standardsprache ist neu Englisch
--                     (bisher Deutsch), wie bei den anderen Apps.
--                  5) metadata.lastUpdate wird in jedem Loop als erstes
--                     aufgefrischt; metadata.heartbeat = true zeigt das an.
--                     calca-Deck erkennt daran, ob calca-Box noch laeuft.
--
-- Version: v-3.4 - Einschaltstrom-Warnung nur noch nach einem echten
--                  Einschalten. Bisher galt jede Rueckkehr der Spannungswerte
--                  als Einschalten: Nach einem kurzen Datenaussetzer der
--                  Telemetrie im Flug lief die 5-s-Ueberwachung des
--                  Einschaltstroms erneut an und die Warnung kam mitten im
--                  Flug, auch mehrmals. Neu zaehlt die Rueckkehr nur als
--                  Einschalten, wenn waehrend der Luecke auch der Empfaenger
--                  mindestens 3 s nicht verbunden war (Modell ausgeschaltet)
--                  oder wenn es die erste Spannung seit dem Start der App
--                  ist. Kennt der Sender die Empfaengerverbindung nicht,
--                  entscheidet die Dauer der Luecke (ab 10 s). Dauer- und
--                  Spitzenstrom-Warnung sind unveraendert.
--                  Die Einschaltstrom-Warnung spielt wieder A_init.wav statt
--                  A_kuckuck.wav. Der Kuckuck war eine Uebergangsloesung und
--                  liess sich im Flug nicht vom Kuckuck von calca-Plus
--                  unterscheiden. Fehlt A_init.wav im Ordner der App, bleibt
--                  es bei A_kuckuck.wav.
--
-- Version: v-3.3 - Fix Farbe des Strombalkens: Der Gesamtstrom (in A) wurde
--                  mit den Limiten in Zehntel-Ampere verglichen, der Balken
--                  wurde deshalb erst ab 30 A rot statt ab der eingestellten
--                  Limite. Neu gilt dieselbe Regel wie fuer die Stromalarme:
--                  in den ersten 5 s nach dem Einschalten zaehlt der
--                  Einschaltstrom, danach der Dauerstrom (der Spitzenstrom
--                  liegt darueber und ist damit auch abgedeckt). Die Alarme
--                  selbst waren korrekt und sind unveraendert.
--
-- Version: v-3.2 - Neu: Export-Tabelle _G["calca-Box_G"] fuer Display-Apps
--                  (calca-Deck), analog zu calca-Elec, calca-Plus und
--                  calca-Fuel. Sie enthaelt die Werte, die auch das eigene
--                  Telemetriefenster zeigt: Akkutyp und Zellenzahl, Spannung
--                  gesamt und pro Zelle, Prozent, Strom je Eingang, Gesamt-
--                  strom, Maximum, Stromskala, Zustand des Strombalkens und
--                  das Alarm-Flag. Ab Firmware 6.03 bzw. 6.05 zusaetzlich
--                  ueber declareGlobal("gCalcaBox", ...). Keine Aenderung an
--                  Messung, Alarmen oder Anzeige.
--
-- Version: v-3.1
-- ============================================================================

-- ============================================================================
-- LOKALE VARIABLEN UND SPRACHUNTERSTÜTZUNG
-- ============================================================================

local trans11, lng

-- v-3.5: Name und Version an einer einzigen Stelle (wie in calca-Elec)
local APP_NAME    = "calca-Box"
local APP_VERSION = "v-3.5"
local APP_TITLE   = APP_NAME .. " " .. APP_VERSION

-- Konfigurationsvariablen
local config = {
    -- Akku A
    battTypeA = 1,          -- 1=LiPo, 2=LiIo, 3=LiFe, 4=BEC
    battCellsA = 2,         -- 1-5 Zellen
    voltSensorA = 0,        -- Spannungssensor Akku A
    voltParamA = 0,
    currSensorA = 0,        -- Stromsensor Akku A
    currParamA = 0,
    
    -- Akku B
    battTypeB = 1,          -- 1=LiPo, 2=LiIo, 3=LiFe, 4=BEC
    battCellsB = 2,         -- 1-5 Zellen
    voltSensorB = 0,        -- Spannungssensor Akku B
    voltParamB = 0,
    currSensorB = 0,        -- Stromsensor Akku B
    currParamB = 0,
    
    -- Limiten
    voltAlarmPercent = 25,  -- Spannungs-Hauptwarnung in %
    maxStartCurrent = 30,    -- Max Einschaltstrom in 0.1A (30 = 3.0A)
    maxContCurrent = 40,     -- Max Dauerstrom in 0.1A (40 = 4.0A)
    maxPeakCurrent = 70,     -- Max Spitzenstrom in 0.1A (70 = 7.0A)
}

-- Akku-Typ Listen
local batteryTypes = {"LiPo", "LiIo", "LiFe", "BEC", "---"}
local cellCounts = {"1", "2", "3", "4", "5"}

-- Display-Eigenschaften
local isColorDisplay = true
local windowWidth = 156
local windowHeight = 102
local displayBgWhite = 0  -- Display Hintergrund: 0=Schwarz (Default), 1=Weiss

-- Laufzeitvariablen
local maxCurrentRecorded = 0  -- Maximaler gemessener Strom
local currentScale = 10       -- Dynamische Stromskala in A (Start: 10A)
local orangeTimerEnd = 0      -- Zeitpunkt (system.getTimeCounter) wenn Orange-Phase endet

-- Alarm-Variablen
local alarmStateA = 0  -- 0=OK, 1=Voralarm getriggert, 2=Hauptalarm getriggert
local alarmStateB = 0
local lastAlarmTimeA = 0
local lastAlarmTimeB = 0
local lastCombinedAlarmTime = 0
local ALARM_REPEAT_INTERVAL = 30000  -- 30 Sekunden zwischen Wiederholungen

-- Spannungsalarm-Verzögerung
local voltageAlarmTimerA = 0  -- Zeitpunkt als Spannung A unter Schwelle fiel
local voltageAlarmTimerB = 0  -- Zeitpunkt als Spannung B unter Schwelle fiel
local VOLTAGE_ALARM_HOLD_TIME = 1000  -- 1 Sekunde Verzögerung

-- Telemetrie-Daten (werden in loop() aktualisiert, in printTelemetry() angezeigt)
local telemData = {
    voltA = 0,
    voltPerCellA = 0,
    currentA = 0,
    percentA = 0,
    isEmptyA = false,
    isBECA = false,
    
    voltB = 0,
    voltPerCellB = 0,
    currentB = 0,
    percentB = 0,
    isEmptyB = false,
    isBECB = false,
    
    totalCurrent = 0,
    barColorR = 0,
    barColorG = 100,
    barColorB = 255
}

-- ============================================================================
-- EXPORT FUER DISPLAY-APPS (v-3.2)
-- ----------------------------------------------------------------------------
-- Wird am Ende von updateTelemetryData() in jedem Loop aufgefrischt.
-- battType: 1=LiPo, 2=LiIo, 3=LiFe, 4=BEC, 5=kein Akku
-- ============================================================================
_G["calca-Box_G"] = {
    battTypeA = 1, battCellsA = 2,
    voltA = 0, voltPerCellA = 0, percentA = 0, currentA = 0,
    isEmptyA = false, isBECA = false,

    battTypeB = 1, battCellsB = 2,
    voltB = 0, voltPerCellB = 0, percentB = 0, currentB = 0,
    isEmptyB = false, isBECB = false,

    totalCurrent = 0,       -- Summe beider Eingaenge in A
    maxCurrent = 0,         -- groesster gemessener Gesamtstrom in A
    currentScale = 10,      -- Endwert des Strombalkens in A
    currentLevel = 0,       -- Strombalken: 0 = normal, 1 = Nachleuchten (orange), 2 = ueber Limite (rot)
    alarmFlag = "",         -- U1, U2, U1L, U2L, U12, INI, SUS, PK oder "" (nach 5 s wieder leer)
    voltAlarmPercent = 25,  -- Hauptwarnung in %, Vorwarnung = +5

    metadata = {
        version = APP_VERSION,
        programName = APP_NAME,
        lastUpdate = 0,     -- system.getTimeCounter() beim letzten Update
        heartbeat = true    -- v-3.5: lastUpdate wird in jedem Loop aufgefrischt
    }
}

-- Vorbereitung auf die kommende Jeti-API (wie in calca-Elec v-7.8): der
-- type()-Test faengt Firmwares ab, welche die Versionshuerde nehmen, die
-- Funktion aber nicht kennen.
if type(declareGlobal) == "function"
   and ((system.getVersion() == "6.03") or (system.getVersion() >= "6.05")) then
    declareGlobal("gCalcaBox", _G["calca-Box_G"])
end

-- Betriebsspannungs-Tracking für LowVoltage-Warnung
local hadOperatingVoltageA = false  -- Akku A hatte schon mal Spannung über Hauptwarnschwelle
local hadOperatingVoltageB = false  -- Akku B hatte schon mal Spannung über Hauptwarnschwelle
local voltageAlarmTriggeredA = false  -- Spannungsalarm für A bereits ausgelöst
local voltageAlarmTriggeredB = false  -- Spannungsalarm für B bereits ausgelöst
local combinedAlarmTriggered = false  -- Kombinierter Alarm bereits ausgelöst

-- Alarm-Flag Variablen
local currentAlarmFlag = ""  -- Aktueller Flag-Text (U1, U2, U1L, U2L, U12, INI, SUS, PK)
local alarmFlagTime = 0  -- Zeitpunkt des letzten Flags
local ALARM_FLAG_DURATION = 5000  -- 5 Sekunden Flag-Anzeige

-- Stromalarm-Variablen
local powerOnTime = 0  -- Zeitpunkt des Einschaltens
local isPoweredOn = false  -- Einschaltzustand
local startCurrentAlarmTriggered = false  -- Einschaltstrom-Alarm bereits ausgelöst
local startCurrentOverThresholdTime = 0  -- Zeitpunkt als Einschaltstrom Schwelle überschritten
local lastSustainedAlarmTime = 0  -- Letzter Dauerstrom-Alarm
local lastPeakAlarmTime = 0  -- Letzter Peakstrom-Alarm
local POWER_ON_DETECTION_PERIOD = 5000  -- 5 Sekunden Einschalt-Detektionsphase
local START_CURRENT_HOLD_TIME = 500  -- 0.5 Sekunden über Schwelle für Einschaltstrom-Alarm
local CURRENT_ALARM_REPEAT_INTERVAL = 2000  -- 2 Sekunden zwischen Dauerstrom/Peak-Wiederholungen
local MIN_VOLTAGE_FOR_POWER_ON = 3.0  -- Minimale Spannung für "eingeschaltet" Zustand

-- v-3.4: Echtes Einschalten von einem Datenaussetzer unterscheiden.
-- Verschwinden nur die Spannungswerte, waehrend der Empfaenger verbunden
-- bleibt, ist es ein Aussetzer der Telemetrie: danach keine Einschaltphase.
local RX_OFF_MIN_TIME = 3000        -- so lange ohne Empfaenger = Modell war aus
local VOLT_OFF_FALLBACK_TIME = 10000 -- ohne Angabe zum Empfaenger: Luecke ab 10 s
local power = {
    everOn      = false,   -- seit dem Start der App schon einmal Spannung gesehen
    voltLostAt  = 0,       -- Zeitpunkt, an dem die Spannung zuletzt verschwand
    rxLostSince = 0,       -- seit wann der Empfaenger nicht verbunden ist (0 = verbunden)
    wasOff      = false    -- in der laufenden Luecke als "ausgeschaltet" erkannt
}

-- v-3.4: Tondatei der Einschaltstrom-Warnung, wird in init() bestimmt
-- (A_init.wav, ersatzweise A_kuckuck.wav)
local startAlarmFile = "A_kuckuck.wav"

-- Spannungs-History für Telemetrie-Ausfall-Erkennung
local voltHistoryA = {}
local voltHistoryB = {}
local HISTORY_SIZE = 10
local historyIndexA = 1
local historyIndexB = 1

-- Zellspannungs-History für geglättete Prozentanzeige
local cellVoltHistoryA = {}
local cellVoltHistoryB = {}
local CELL_VOLT_HISTORY_SIZE = 10
local cellVoltHistoryIndexA = 1
local cellVoltHistoryIndexB = 1

-- Verzögerte Prozentanzeige (Hysterese)
local displayedPercentA = 0  -- Aktuell angezeigte Prozent A
local displayedPercentB = 0  -- Aktuell angezeigte Prozent B
local percentChangeTimerA = 0  -- Zeitpunkt als sich Prozent A geändert hat
local percentChangeTimerB = 0  -- Zeitpunkt als sich Prozent B geändert hat
local lastMeasuredPercentA = 0  -- Letzter gemessener Prozentwert A
local lastMeasuredPercentB = 0  -- Letzter gemessener Prozentwert B
local PERCENT_CHANGE_DELAY = 10000  -- 10 Sekunden bis Anzeige sich ändert

-- Spannungskorrektur-Konstanten
local DIODE_DROP = 0.0         -- Spannungsabfall durch Dioden in Volt
local LOAD_DROP_PER_AMP = 0.05  -- Lastabfall pro Ampere (0.1V bei 2A)

-- Farb-Konstanten
local ORANGE_DURATION = 5000  -- Orange-Nachleuchten in Millisekunden (5 Sekunden)

-- ============================================================================
-- SIMULATIONS-MODUS FÜR EMULATOR-TESTS
-- ============================================================================
local SIMULATION_MODE = false  -- true = Simulation, false = Echte Sensoren

-- Simulationswerte (einfach änderbar für Tests)
local SIM_VOLT_A = 6.3     -- Spannung Akku A in Volt
local SIM_VOLT_B = 6.2     -- Spannung Akku B in Volt
local SIM_CURR_A = 1.3     -- Strom Akku A in Ampere
local SIM_CURR_B = 1.1     -- Strom Akku B in Ampere

-- ============================================================================
-- KAPAZITÄTS-TABELLEN (Zellspannung → Kapazität in %)
-- ============================================================================

-- LiPo Kapazitätstabelle
local lipoCapacityTable = {
    {volt = 4.16, cap = 100},
    {volt = 4.10, cap = 95},
    {volt = 4.06, cap = 90},
    {volt = 4.00, cap = 85},
    {volt = 3.95, cap = 80},
    {volt = 3.92, cap = 75},
    {volt = 3.885, cap = 70},
    {volt = 3.855, cap = 65},
    {volt = 3.82, cap = 60},
    {volt = 3.80, cap = 55},
    {volt = 3.775, cap = 50},
    {volt = 3.765, cap = 45},
    {volt = 3.755, cap = 40},
    {volt = 3.745, cap = 35},
    {volt = 3.74, cap = 30},
    {volt = 3.725, cap = 25},
    {volt = 3.705, cap = 20},
    {volt = 3.66, cap = 15},
    {volt = 3.62, cap = 10},
    {volt = 3.50, cap = 5},
    {volt = 3.40, cap = 0}
}

-- LiIo Kapazitätstabelle
local liioCapacityTable = {
    {volt = 4.20, cap = 100},
    {volt = 4.00, cap = 95},
    {volt = 3.84, cap = 90},
    {volt = 3.81, cap = 85},
    {volt = 3.78, cap = 80},
    {volt = 3.78, cap = 75},
    {volt = 3.77, cap = 70},
    {volt = 3.77, cap = 65},
    {volt = 3.76, cap = 60},
    {volt = 3.76, cap = 55},
    {volt = 3.76, cap = 50},
    {volt = 3.75, cap = 45},
    {volt = 3.75, cap = 40},
    {volt = 3.74, cap = 35},
    {volt = 3.74, cap = 30},
    {volt = 3.70, cap = 25},
    {volt = 3.65, cap = 20},
    {volt = 3.58, cap = 15},
    {volt = 3.40, cap = 10},
    {volt = 3.00, cap = 5},
    {volt = 2.20, cap = 0}
}

-- LiFe Kapazitätstabelle
local lifeCapacityTable = {
    {volt = 3.30, cap = 100},
    {volt = 3.29, cap = 95},
    {volt = 3.27, cap = 90},
    {volt = 3.26, cap = 85},
    {volt = 3.25, cap = 80},
    {volt = 3.25, cap = 75},
    {volt = 3.24, cap = 70},
    {volt = 3.24, cap = 65},
    {volt = 3.23, cap = 60},
    {volt = 3.22, cap = 55},
    {volt = 3.22, cap = 50},
    {volt = 3.21, cap = 45},
    {volt = 3.19, cap = 40},
    {volt = 3.17, cap = 35},
    {volt = 3.15, cap = 30},
    {volt = 3.12, cap = 25},
    {volt = 3.06, cap = 20},
    {volt = 2.95, cap = 15},
    {volt = 2.80, cap = 10},
    {volt = 2.70, cap = 5},
    {volt = 2.50, cap = 0}
}

-- ============================================================================
-- HILFSFUNKTIONEN
-- ============================================================================

-- Kapazität aus Zellspannung interpolieren
local function getCapacityFromVoltage(voltPerCell, battType)
    -- BEC hat keine Kapazitätsanzeige
    if battType == 4 then
        return nil
    end
    
    -- Richtige Tabelle auswählen
    local table
    if battType == 1 then
        table = lipoCapacityTable
    elseif battType == 2 then
        table = liioCapacityTable
    elseif battType == 3 then
        table = lifeCapacityTable
    else
        return 50  -- Fallback
    end
    
    -- Spannung zu hoch
    if voltPerCell >= table[1].volt then
        return 100
    end
    
    -- Spannung zu niedrig
    if voltPerCell <= table[#table].volt then
        return 0
    end
    
    -- Lineare Interpolation zwischen zwei Tabellenwerten
    for i = 1, #table - 1 do
        if voltPerCell >= table[i + 1].volt then
            local v1 = table[i].volt
            local c1 = table[i].cap
            local v2 = table[i + 1].volt
            local c2 = table[i + 1].cap
            
            -- Lineare Interpolation
            local capacity = c1 + (c2 - c1) * (voltPerCell - v1) / (v2 - v1)
            return capacity
        end
    end
    
    return 50  -- Fallback
end

-- Spannung in History aufnehmen
local function updateVoltageHistory(history, index, voltage)
    history[index] = voltage
    index = index + 1
    if index > HISTORY_SIZE then
        index = 1
    end
    return index
end

-- Prüfen ob Spannungsabfall echt ist (kein Telemetrie-Ausfall)
local function isValidVoltageReading(history, currentVoltage)
    -- Wenn History leer, akzeptieren
    if #history == 0 then
        return true
    end
    
    -- Spannung nahe Null = Telemetrie-Ausfall
    if currentVoltage < 1.0 then
        return false
    end
    
    -- Letzte gültige Spannung finden
    local lastValidVoltage = nil
    for i = #history, 1, -1 do
        if history[i] and history[i] > 1.0 then
            lastValidVoltage = history[i]
            break
        end
    end
    
    if not lastValidVoltage then
        return true  -- Keine History, akzeptieren
    end
    
    -- Plötzlicher Abfall > 1.0V = wahrscheinlich Telemetrie-Ausfall
    if lastValidVoltage - currentVoltage > 1.0 then
        return false
    end
    
    return true
end

-- Gleitenden Durchschnitt berechnen
local function calculateAverage(history)
    if #history == 0 then
        return 0
    end
    
    local sum = 0
    for i = 1, #history do
        sum = sum + history[i]
    end
    return sum / #history
end

-- Zellspannung in History aufnehmen
local function updateCellVoltHistory(history, index, voltage)
    history[index] = voltage
    index = index + 1
    if index > CELL_VOLT_HISTORY_SIZE then
        index = 1
    end
    return index
end

-- Alarm-Flag setzen
local function setAlarmFlag(flagText)
    currentAlarmFlag = flagText
    alarmFlagTime = system.getTimeCounter()
end

-- Verzögerte Prozentanzeige mit Hysterese
local function updateDisplayedPercent(measuredPercent, displayedPercent, lastMeasured, changeTimer)
    local currentTime = system.getTimeCounter()
    
    -- Beim ersten Mal direkt übernehmen
    if displayedPercent == 0 then
        return measuredPercent, measuredPercent, 0
    end
    
    -- Wenn gemessener Wert sich geändert hat, Timer starten
    if math.abs(measuredPercent - lastMeasured) > 0.5 then
        lastMeasured = measuredPercent
        changeTimer = currentTime
    end
    
    -- Wenn neuer Wert für 10 Sekunden stabil ist, Anzeige aktualisieren
    if (currentTime - changeTimer) >= PERCENT_CHANGE_DELAY then
        displayedPercent = measuredPercent
    end
    
    return displayedPercent, lastMeasured, changeTimer
end

-- Alarm abspielen mit Sprachauswahl
local function playAlarm(alarmName)
    local langSuffix = "_E"  -- Default: Englisch
    if lng == "de" then
        langSuffix = "_D"
    end
    
    local audioFile = "/Apps/calca-Box/" .. alarmName .. langSuffix .. ".wav"
    system.playFile(audioFile, AUDIO_IMMEDIATE)
end

-- Stromalarm abspielen (sprachunabhängig)
local function playCurrentAlarm(alarmFile)
    local audioFile = "/Apps/calca-Box/" .. alarmFile
    system.playFile(audioFile, AUDIO_IMMEDIATE)
end

-- v-3.4: Gibt es die Datei im Ordner der App? (Pfad je nach Geraet mit oder
-- ohne fuehrenden Schraegstrich)
local function appFileExists(name)
    local ok, f = pcall(io.open, "Apps/calca-Box/" .. name, "r")
    if not (ok and f) then
        ok, f = pcall(io.open, "/Apps/calca-Box/" .. name, "r")
    end
    if ok and f then
        pcall(io.close, f)
        return true
    end
    return false
end

-- v-3.4: Tondatei der Einschaltstrom-Warnung waehlen: A_init.wav. Fehlt sie
-- im Ordner der App (aeltere Installation), bleibt es beim Kuckuck, damit
-- die Warnung nie stumm ist.
local function selectStartAlarmFile()
    if appFileExists("A_init.wav") then
        return "A_init.wav"
    end
    return "A_kuckuck.wav"
end

-- v-3.4: Empfaengerverbindung aus der Sender-Telemetrie.
-- Rueckgabe: verbunden, bekannt. Liefert der Sender keine Angabe, gilt der
-- Empfaenger als verbunden und "bekannt" ist false.
local function receiverLink()
    if type(system.getTxTelemetry) ~= "function" then
        return true, false
    end
    local t = system.getTxTelemetry()
    if type(t) ~= "table" then
        return true, false
    end
    local q1, q2, qB = t.rx1Percent, t.rx2Percent, t.rxBPercent
    if q1 == nil and q2 == nil and qB == nil then
        return true, false
    end
    return ((q1 or 0) > 0) or ((q2 or 0) > 0) or ((qB or 0) > 0), true
end

-- Einschaltzustand aus der Spannung ableiten.
-- v-3.4: Die Rueckkehr der Spannung zaehlt nur noch als Einschalten, wenn es
-- die erste Spannung seit dem Start der App ist oder wenn das Modell in der
-- Luecke wirklich aus war (Empfaenger mindestens RX_OFF_MIN_TIME nicht
-- verbunden). Nach einem blossen Datenaussetzer bleibt powerOnTime stehen:
-- es gibt keine neue Einschaltphase und damit keine Einschaltstrom-Warnung.
local function detectPowerState(totalVoltage)
    local currentTime = system.getTimeCounter()
    local hasVoltage = totalVoltage >= MIN_VOLTAGE_FOR_POWER_ON

    -- Empfaengerverbindung verfolgen
    local linked, known = receiverLink()
    if linked then
        power.rxLostSince = 0
    elseif power.rxLostSince == 0 then
        power.rxLostSince = currentTime
    end

    -- Ausschalten erkennen: Spannung fällt unter Schwelle
    if not hasVoltage and isPoweredOn then
        isPoweredOn = false
        startCurrentOverThresholdTime = 0
        power.voltLostAt = currentTime
        power.wasOff = false
    end

    -- Waehrend der Luecke: war das Modell wirklich ausgeschaltet?
    if not hasVoltage and not power.wasOff then
        if known then
            if power.rxLostSince > 0 and (currentTime - power.rxLostSince) >= RX_OFF_MIN_TIME then
                power.wasOff = true
            end
        elseif power.everOn and (currentTime - power.voltLostAt) >= VOLT_OFF_FALLBACK_TIME then
            power.wasOff = true
        end
    end

    -- Einschalten erkennen: Spannung steigt über Schwelle
    if hasVoltage and not isPoweredOn then
        isPoweredOn = true
        if not power.everOn or power.wasOff then
            -- Echtes Einschalten: Einschaltstrom 5 Sekunden lang ueberwachen
            powerOnTime = currentTime
            startCurrentAlarmTriggered = false
        end
        startCurrentOverThresholdTime = 0
        power.everOn = true
        power.wasOff = false
    end

    return currentTime - powerOnTime
end

-- Stromalarm-Logik
local function checkCurrentAlarms(totalCurrent, timeSincePowerOn)
    local currentTime = system.getTimeCounter()
    
    -- Stromwerte von Zehntel in Ampere umrechnen
    local maxStartCurrentA = config.maxStartCurrent / 10
    local maxContCurrentA = config.maxContCurrent / 10
    local maxPeakCurrentA = config.maxPeakCurrent / 10
    
    -- Prüfen ob wir in der Einschaltphase sind (erste 5 Sekunden)
    local inStartupPhase = isPoweredOn and (timeSincePowerOn < POWER_ON_DETECTION_PERIOD)
    
    if inStartupPhase then
        -- EINSCHALTSTROM-ALARM (nur in ersten 5 Sekunden)
        if totalCurrent > maxStartCurrentA then
            -- Schwelle überschritten - Zeit merken wenn noch nicht gesetzt
            if startCurrentOverThresholdTime == 0 then
                startCurrentOverThresholdTime = currentTime
            end
            
            -- Prüfen ob bereits 0.5s über Schwelle und noch nicht getriggert
            if not startCurrentAlarmTriggered and 
               (currentTime - startCurrentOverThresholdTime) >= START_CURRENT_HOLD_TIME then
                playCurrentAlarm(startAlarmFile)
                setAlarmFlag("INI")
                startCurrentAlarmTriggered = true
            end
        else
            -- Unter Schwelle - Timer zurücksetzen
            startCurrentOverThresholdTime = 0
        end
    else
        -- NACH EINSCHALTPHASE: Dauerstrom und Spitzenstrom
        
        -- SPITZENSTROM-ALARM (höchste Priorität)
        if totalCurrent > maxPeakCurrentA then
            -- Nur abspielen wenn mindestens 2 Sekunden seit letztem Alarm
            if (currentTime - lastPeakAlarmTime) >= CURRENT_ALARM_REPEAT_INTERVAL then
                playCurrentAlarm("A_peak.wav")
                setAlarmFlag("PK")
                lastPeakAlarmTime = currentTime
            end
        -- DAUERSTROM-ALARM
        elseif totalCurrent > maxContCurrentA then
            -- Nur abspielen wenn mindestens 2 Sekunden seit letztem Alarm
            if (currentTime - lastSustainedAlarmTime) >= CURRENT_ALARM_REPEAT_INTERVAL then
                playCurrentAlarm("A_sust.wav")
                setAlarmFlag("SUS")
                lastSustainedAlarmTime = currentTime
            end
        end
    end
end

-- Alarm-Logik mit Telemetrie-Ausfall-Erkennung
local function checkAlarms(voltPerCellA, voltPerCellB, percentA, percentB, isBECA, isBECB, isEmptyA, isEmptyB, voltA, voltB)
    local currentTime = system.getTimeCounter()
    local warnLevel = config.voltAlarmPercent + 5
    local alarmLevel = config.voltAlarmPercent
    
    -- TELEMETRIE-TOTALAUSFALL ERKENNEN
    -- Wenn beide Akkus konfiguriert sind und beide Spannungen gleichzeitig 0 sind,
    -- ist das ein Telemetrie-Ausfall, kein echter Alarm (echter Totalausfall = Absturz)
    if not isEmptyA and not isEmptyB then
        if voltA == 0 and voltB == 0 then
            -- Beide Spannungen auf 0 = Telemetrie-Ausfall, keine Alarmprüfung
            -- Timer zurücksetzen, damit es beim Wiederkehren keinen verzögerten Alarm gibt
            voltageAlarmTimerA = 0
            voltageAlarmTimerB = 0
            return
        end
    end
    
    -- Akku A Alarm-Logik
    if not isEmptyA and not isBECA and voltPerCellA > 0 then
        -- History aktualisieren
        historyIndexA = updateVoltageHistory(voltHistoryA, historyIndexA, voltPerCellA)
        
        -- Prüfen ob Wert valide ist (kein Telemetrie-Ausfall)
        if isValidVoltageReading(voltHistoryA, voltPerCellA) then
            -- Warnung armieren wenn Spannung über Hauptwarnschwelle liegt
            if percentA > alarmLevel then
                hadOperatingVoltageA = true
            end
            
            -- Warnung nur wenn: 1) armiert, 2) noch nicht gewarnt
            if hadOperatingVoltageA and not voltageAlarmTriggeredA then
                -- Prüfen ob Spannung unter Schwelle
                if percentA <= alarmLevel or percentA <= warnLevel then
                    -- Timer starten wenn noch nicht gestartet
                    if voltageAlarmTimerA == 0 then
                        voltageAlarmTimerA = currentTime
                    end
                    
                    -- Alarm auslösen wenn Timer >= 1 Sekunde
                    if (currentTime - voltageAlarmTimerA) >= VOLTAGE_ALARM_HOLD_TIME then
                        if percentA <= alarmLevel then
                            -- Hauptalarm
                            playAlarm("Box1LowVolt")
                            setAlarmFlag("U1L")
                            voltageAlarmTriggeredA = true
                            alarmStateA = 2
                        elseif percentA <= warnLevel then
                            -- Voralarm
                            playAlarm("Box1LowVolt")
                            setAlarmFlag("U1")
                            voltageAlarmTriggeredA = true
                            alarmStateA = 1
                        end
                    end
                else
                    -- Über Schwelle - Timer zurücksetzen
                    voltageAlarmTimerA = 0
                end
            end
            
            -- Status zurücksetzen wenn Spannung wieder gut
            if percentA > warnLevel then
                alarmStateA = 0
                voltageAlarmTimerA = 0
                -- Note: voltageAlarmTriggeredA wird NICHT zurückgesetzt
            end
        end
    else
        alarmStateA = 0
        voltageAlarmTimerA = 0
    end
    
    -- Akku B Alarm-Logik
    if not isEmptyB and not isBECB and voltPerCellB > 0 then
        -- History aktualisieren
        historyIndexB = updateVoltageHistory(voltHistoryB, historyIndexB, voltPerCellB)
        
        -- Prüfen ob Wert valide ist (kein Telemetrie-Ausfall)
        if isValidVoltageReading(voltHistoryB, voltPerCellB) then
            -- Warnung armieren wenn Spannung über Hauptwarnschwelle liegt
            if percentB > alarmLevel then
                hadOperatingVoltageB = true
            end
            
            -- Warnung nur wenn: 1) armiert, 2) noch nicht gewarnt
            if hadOperatingVoltageB and not voltageAlarmTriggeredB then
                -- Prüfen ob Spannung unter Schwelle
                if percentB <= alarmLevel or percentB <= warnLevel then
                    -- Timer starten wenn noch nicht gestartet
                    if voltageAlarmTimerB == 0 then
                        voltageAlarmTimerB = currentTime
                    end
                    
                    -- Alarm auslösen wenn Timer >= 1 Sekunde
                    if (currentTime - voltageAlarmTimerB) >= VOLTAGE_ALARM_HOLD_TIME then
                        if percentB <= alarmLevel then
                            -- Hauptalarm
                            playAlarm("Box2LowVolt")
                            setAlarmFlag("U2L")
                            voltageAlarmTriggeredB = true
                            alarmStateB = 2
                        elseif percentB <= warnLevel then
                            -- Voralarm
                            playAlarm("Box2LowVolt")
                            setAlarmFlag("U2")
                            voltageAlarmTriggeredB = true
                            alarmStateB = 1
                        end
                    end
                else
                    -- Über Schwelle - Timer zurücksetzen
                    voltageAlarmTimerB = 0
                end
            end
            
            -- Status zurücksetzen wenn Spannung wieder gut
            if percentB > warnLevel then
                alarmStateB = 0
                voltageAlarmTimerB = 0
                -- Note: voltageAlarmTriggeredB wird NICHT zurückgesetzt
            end
        end
    else
        alarmStateB = 0
        voltageAlarmTimerB = 0
    end
    
    -- Kombinierter Hauptalarm - höchste Priorität
    if not isEmptyA and not isBECA and not isEmptyB and not isBECB then
        if hadOperatingVoltageA and hadOperatingVoltageB and not combinedAlarmTriggered then
            if percentA <= alarmLevel and percentB <= alarmLevel then
                playAlarm("BoxLowVolt")
                setAlarmFlag("U12")
                combinedAlarmTriggered = true
            end
        end
    end
end

-- ============================================================================
-- TELEMETRIE-DATEN AKTUALISIEREN (läuft in loop())
-- ============================================================================

local function updateTelemetryData()
    -- Akku A Typ-Flags
    telemData.isEmptyA = (config.battTypeA == 5)
    telemData.isBECA = (config.battTypeA == 4)
    
    -- Akku B Typ-Flags
    telemData.isEmptyB = (config.battTypeB == 5)
    telemData.isBECB = (config.battTypeB == 4)
    
    -- Reset Werte
    telemData.voltA = 0
    telemData.voltPerCellA = 0
    telemData.currentA = 0
    telemData.percentA = 0
    
    telemData.voltB = 0
    telemData.voltPerCellB = 0
    telemData.currentB = 0
    telemData.percentB = 0
    
    if SIMULATION_MODE then
        -- SIMULATIONS-MODUS: Fixe Testwerte verwenden
        if not telemData.isEmptyA then
            telemData.voltA = SIM_VOLT_A
            telemData.currentA = SIM_CURR_A
            
            if telemData.isBECA then
                telemData.voltPerCellA = telemData.voltA
                telemData.percentA = 75
            elseif config.battCellsA > 0 then
                local voltCorrected = telemData.voltA + DIODE_DROP + (telemData.currentA * LOAD_DROP_PER_AMP)
                local voltPerCell = voltCorrected / config.battCellsA
                
                -- Zellspannung glätten mit gleitendem Durchschnitt
                cellVoltHistoryIndexA = updateCellVoltHistory(cellVoltHistoryA, cellVoltHistoryIndexA, voltPerCell)
                if #cellVoltHistoryA >= 5 then
                    voltPerCell = calculateAverage(cellVoltHistoryA)
                end
                
                telemData.voltPerCellA = voltPerCell
                telemData.percentA = getCapacityFromVoltage(voltPerCell, config.battTypeA) or 0
            end
        end
        
        if not telemData.isEmptyB then
            telemData.voltB = SIM_VOLT_B
            telemData.currentB = SIM_CURR_B
            
            if telemData.isBECB then
                telemData.voltPerCellB = telemData.voltB
                telemData.percentB = 75
            elseif config.battCellsB > 0 then
                local voltCorrected = telemData.voltB + DIODE_DROP + (telemData.currentB * LOAD_DROP_PER_AMP)
                local voltPerCell = voltCorrected / config.battCellsB
                
                -- Zellspannung glätten mit gleitendem Durchschnitt
                cellVoltHistoryIndexB = updateCellVoltHistory(cellVoltHistoryB, cellVoltHistoryIndexB, voltPerCell)
                if #cellVoltHistoryB >= 5 then
                    voltPerCell = calculateAverage(cellVoltHistoryB)
                end
                
                telemData.voltPerCellB = voltPerCell
                telemData.percentB = getCapacityFromVoltage(voltPerCell, config.battTypeB) or 0
            end
        end
    else
        -- ECHTER SENSOR-MODUS
        -- Akku A
        if not telemData.isEmptyA and config.voltSensorA ~= 0 then
            local sensor = system.getSensorByID(config.voltSensorA, config.voltParamA)
            if sensor and sensor.valid and type(sensor.value) == "number" then
                telemData.voltA = sensor.value
                
                if telemData.isBECA then
                    telemData.voltPerCellA = telemData.voltA
                    telemData.percentA = 75
                elseif config.battCellsA > 0 then
                    local voltCorrected = telemData.voltA + DIODE_DROP
                    
                    if config.currSensorA ~= 0 then
                        local currSensor = system.getSensorByID(config.currSensorA, config.currParamA)
                        if currSensor and currSensor.valid and type(currSensor.value) == "number" then
                            telemData.currentA = math.abs(currSensor.value)
                            voltCorrected = voltCorrected + (telemData.currentA * LOAD_DROP_PER_AMP)
                        end
                    end
                    
                    local voltPerCell = voltCorrected / config.battCellsA
                    
                    -- Zellspannung glätten mit gleitendem Durchschnitt
                    cellVoltHistoryIndexA = updateCellVoltHistory(cellVoltHistoryA, cellVoltHistoryIndexA, voltPerCell)
                    if #cellVoltHistoryA >= 5 then
                        voltPerCell = calculateAverage(cellVoltHistoryA)
                    end
                    
                    telemData.voltPerCellA = voltPerCell
                    telemData.percentA = getCapacityFromVoltage(voltPerCell, config.battTypeA) or 0
                end
            end
        end
        
        -- Strom A nochmals lesen falls noch nicht gelesen
        if not telemData.isEmptyA and telemData.currentA == 0 and config.currSensorA ~= 0 then
            local sensor = system.getSensorByID(config.currSensorA, config.currParamA)
            if sensor and sensor.valid and type(sensor.value) == "number" then
                telemData.currentA = math.abs(sensor.value)
            end
        end
        
        -- Akku B
        if not telemData.isEmptyB and config.voltSensorB ~= 0 then
            local sensor = system.getSensorByID(config.voltSensorB, config.voltParamB)
            if sensor and sensor.valid and type(sensor.value) == "number" then
                telemData.voltB = sensor.value
                
                if telemData.isBECB then
                    telemData.voltPerCellB = telemData.voltB
                    telemData.percentB = 75
                elseif config.battCellsB > 0 then
                    local voltCorrected = telemData.voltB + DIODE_DROP
                    
                    if config.currSensorB ~= 0 then
                        local currSensor = system.getSensorByID(config.currSensorB, config.currParamB)
                        if currSensor and currSensor.valid and type(currSensor.value) == "number" then
                            telemData.currentB = math.abs(currSensor.value)
                            voltCorrected = voltCorrected + (telemData.currentB * LOAD_DROP_PER_AMP)
                        end
                    end
                    
                    local voltPerCell = voltCorrected / config.battCellsB
                    
                    -- Zellspannung glätten mit gleitendem Durchschnitt
                    cellVoltHistoryIndexB = updateCellVoltHistory(cellVoltHistoryB, cellVoltHistoryIndexB, voltPerCell)
                    if #cellVoltHistoryB >= 5 then
                        voltPerCell = calculateAverage(cellVoltHistoryB)
                    end
                    
                    telemData.voltPerCellB = voltPerCell
                    telemData.percentB = getCapacityFromVoltage(voltPerCell, config.battTypeB) or 0
                end
            end
        end
        
        -- Strom B nochmals lesen falls noch nicht gelesen
        if not telemData.isEmptyB and telemData.currentB == 0 and config.currSensorB ~= 0 then
            local sensor = system.getSensorByID(config.currSensorB, config.currParamB)
            if sensor and sensor.valid and type(sensor.value) == "number" then
                telemData.currentB = math.abs(sensor.value)
            end
        end
    end
    
    -- Gesamtstrom und Maximum
    telemData.totalCurrent = telemData.currentA + telemData.currentB
    if telemData.totalCurrent > maxCurrentRecorded then
        maxCurrentRecorded = telemData.totalCurrent
    end
    
    -- Dynamische Stromskala berechnen
    local minScale = math.ceil((config.maxPeakCurrent / 10) / 5) * 5
    if telemData.totalCurrent > currentScale then
        currentScale = math.ceil(telemData.totalCurrent / 5) * 5
    end
    if currentScale < minScale then
        currentScale = minScale
    end
    
    -- Strombalken-Farbe bestimmen
    local currentTime = system.getTimeCounter()
    local isOverLimit = false
    
    -- v-3.3: Limiten von Zehntel-Ampere in Ampere umrechnen und dieselbe
    -- Regel anwenden wie checkCurrentAlarms(): in der Einschaltphase gilt der
    -- Einschaltstrom, danach der Dauerstrom.
    local limitA = config.maxContCurrent / 10
    if isPoweredOn and (currentTime - powerOnTime) < POWER_ON_DETECTION_PERIOD then
        limitA = config.maxStartCurrent / 10
    end
    if telemData.totalCurrent > limitA then
        isOverLimit = true
        orangeTimerEnd = currentTime + ORANGE_DURATION
    end
    
    if isOverLimit then
        telemData.barColorR, telemData.barColorG, telemData.barColorB = 255, 0, 0
    elseif currentTime < orangeTimerEnd then
        telemData.barColorR, telemData.barColorG, telemData.barColorB = 255, 165, 0
    else
        telemData.barColorR, telemData.barColorG, telemData.barColorB = 0, 100, 255
    end
    
    -- Einschaltzustand überwachen
    local totalVoltage = 0
    if not telemData.isEmptyA and telemData.voltA > 0 then
        totalVoltage = totalVoltage + telemData.voltA
    end
    if not telemData.isEmptyB and telemData.voltB > 0 then
        totalVoltage = totalVoltage + telemData.voltB
    end
    local timeSincePowerOn = detectPowerState(totalVoltage)
    
    -- Stromalarm prüfen
    checkCurrentAlarms(telemData.totalCurrent, timeSincePowerOn)
    
    -- Spannungsalarm prüfen (verwendet gemessene Prozente)
    checkAlarms(telemData.voltPerCellA, telemData.voltPerCellB, telemData.percentA, telemData.percentB, 
                telemData.isBECA, telemData.isBECB, telemData.isEmptyA, telemData.isEmptyB,
                telemData.voltA, telemData.voltB)
    
    -- Verzögerte Prozentanzeige für Display (nach Alarmen)
    if not telemData.isEmptyA and not telemData.isBECA and telemData.percentA > 0 then
        displayedPercentA, lastMeasuredPercentA, percentChangeTimerA = 
            updateDisplayedPercent(telemData.percentA, displayedPercentA, lastMeasuredPercentA, percentChangeTimerA)
        telemData.percentA = displayedPercentA
    end
    
    if not telemData.isEmptyB and not telemData.isBECB and telemData.percentB > 0 then
        displayedPercentB, lastMeasuredPercentB, percentChangeTimerB = 
            updateDisplayedPercent(telemData.percentB, displayedPercentB, lastMeasuredPercentB, percentChangeTimerB)
        telemData.percentB = displayedPercentB
    end

    -- v-3.5: abgelaufenes Alarm-Flag hier loeschen (frueher in der Anzeige)
    if currentAlarmFlag ~= "" and (currentTime - alarmFlagTime) >= ALARM_FLAG_DURATION then
        currentAlarmFlag = ""
    end

    -- v-3.2: Export fuer Display-Apps (calca-Deck)
    local g = _G["calca-Box_G"]
    if g then
        g.battTypeA    = config.battTypeA
        g.battCellsA   = config.battCellsA
        g.voltA        = telemData.voltA
        g.voltPerCellA = telemData.voltPerCellA
        g.percentA     = telemData.percentA
        g.currentA     = telemData.currentA
        g.isEmptyA     = telemData.isEmptyA
        g.isBECA       = telemData.isBECA

        g.battTypeB    = config.battTypeB
        g.battCellsB   = config.battCellsB
        g.voltB        = telemData.voltB
        g.voltPerCellB = telemData.voltPerCellB
        g.percentB     = telemData.percentB
        g.currentB     = telemData.currentB
        g.isEmptyB     = telemData.isEmptyB
        g.isBECB       = telemData.isBECB

        g.totalCurrent = telemData.totalCurrent
        g.maxCurrent   = maxCurrentRecorded
        g.currentScale = currentScale
        if isOverLimit then
            g.currentLevel = 2
        elseif currentTime < orangeTimerEnd then
            g.currentLevel = 1
        else
            g.currentLevel = 0
        end
        if currentAlarmFlag ~= "" and (currentTime - alarmFlagTime) < ALARM_FLAG_DURATION then
            g.alarmFlag = currentAlarmFlag
        else
            g.alarmFlag = ""
        end
        g.voltAlarmPercent = config.voltAlarmPercent
        g.metadata.lastUpdate = currentTime
    end
end

-- Einschaltzustand überwachen

-- Sprache laden und setzen
local function setLanguage()
    lng = system.getLocale()
    local file = io.readall("Apps/calca-Box/calca-Box.jsn")
    local obj = json.decode(file)
    if obj then
        trans11 = obj[lng] or obj[obj.default]
    end
end

-- Display-Typ erkennen
local function detectDisplay()
    local modelName = system.getProperty("Model")
    
    -- Nur DS-16 I und DC-16 I haben Monochrom-Displays
    if modelName == "DS-16 I" or modelName == "DC-16 I" then
        isColorDisplay = false
        windowWidth = 151
        windowHeight = 69
    else
        -- Alle anderen Sender haben Farbdisplays
        isColorDisplay = true
        
        -- Large Window Größen:
        -- DS/DC-24 II: 156x102 Pixel
        -- DS/DC-14/16 II: 151x69 Pixel
        if modelName and (modelName:find("DS%-24") or modelName:find("DC%-24")) then
            windowWidth = 156
            windowHeight = 102
        else
            windowWidth = 151
            windowHeight = 69
        end
    end
end

-- ============================================================================
-- FORMULAR-FUNKTIONEN
-- ============================================================================

-- Akku-Typ Auswahl geändert
local function battTypeAChanged(value)
    config.battTypeA = value
    system.pSave("battTypeA", value)
    -- BEC und "Kein Akku" immer 1 Zelle
    if value == 4 or value == 5 then
        config.battCellsA = 1
        system.pSave("battCellsA", 1)
    end
end

local function battTypeBChanged(value)
    config.battTypeB = value
    system.pSave("battTypeB", value)
    -- BEC und "Kein Akku" immer 1 Zelle
    if value == 4 or value == 5 then
        config.battCellsB = 1
        system.pSave("battCellsB", 1)
    end
end

-- Zellenzahl geändert
local function battCellsAChanged(value)
    config.battCellsA = value
    system.pSave("battCellsA", value)
end

local function battCellsBChanged(value)
    config.battCellsB = value
    system.pSave("battCellsB", value)
end

-- Sensoren geändert
local function voltSensorAChanged(value, sensorData)
    if value == 1 then
        config.voltSensorA = 0
        config.voltParamA = 0
        system.pSave("voltSensorA", 0)
        system.pSave("voltParamA", 0)
    else
        local data = sensorData[value]
        if data then
            config.voltSensorA = data.id
            config.voltParamA = data.param
            system.pSave("voltSensorA", data.id)
            system.pSave("voltParamA", data.param)
        end
    end
end

local function currSensorAChanged(value, sensorData)
    if value == 1 then
        config.currSensorA = 0
        config.currParamA = 0
        system.pSave("currSensorA", 0)
        system.pSave("currParamA", 0)
    else
        local data = sensorData[value]
        if data then
            config.currSensorA = data.id
            config.currParamA = data.param
            system.pSave("currSensorA", data.id)
            system.pSave("currParamA", data.param)
        end
    end
end

local function voltSensorBChanged(value, sensorData)
    if value == 1 then
        config.voltSensorB = 0
        config.voltParamB = 0
        system.pSave("voltSensorB", 0)
        system.pSave("voltParamB", 0)
    else
        local data = sensorData[value]
        if data then
            config.voltSensorB = data.id
            config.voltParamB = data.param
            system.pSave("voltSensorB", data.id)
            system.pSave("voltParamB", data.param)
        end
    end
end

local function currSensorBChanged(value, sensorData)
    if value == 1 then
        config.currSensorB = 0
        config.currParamB = 0
        system.pSave("currSensorB", 0)
        system.pSave("currParamB", 0)
    else
        local data = sensorData[value]
        if data then
            config.currSensorB = data.id
            config.currParamB = data.param
            system.pSave("currSensorB", data.id)
            system.pSave("currParamB", data.param)
        end
    end
end

-- Limiten geändert
local function voltAlarmPercentChanged(value)
    config.voltAlarmPercent = value
    system.pSave("voltAlarmPercent", value)
end

local function maxStartCurrentChanged(value)
    config.maxStartCurrent = value
    system.pSave("maxStartCurrent", value)
end

local function maxContCurrentChanged(value)
    config.maxContCurrent = value
    system.pSave("maxContCurrent", value)
end

local function maxPeakCurrentChanged(value)
    config.maxPeakCurrent = value
    system.pSave("maxPeakCurrent", value)
end

-- Sensor-Liste für Selectbox vorbereiten
local function getSensorList()
    local sensorList = {trans11.noSensor or "..."}
    local sensorData = {}
    
    local sensors = system.getSensors()
    if sensors then
        for i, sensor in ipairs(sensors) do
            -- v-3.5: nur Messwerte mit Zahl (Typ 5 = Zeit/Datum, 9 = GPS-
            -- Koordinaten haben keinen Zahlenwert)
            if sensor.param > 0 and sensor.type ~= 5 and sensor.type ~= 9 then
                local sensorText = string.format("%s: %s (%s)", 
                    sensor.sensorName or "Unknown", 
                    sensor.label or "Unknown", 
                    sensor.unit or "")
                table.insert(sensorList, sensorText)
                sensorData[#sensorList] = {id = sensor.id, param = sensor.param}
            end
        end
    end
    
    return sensorList, sensorData
end

-- Formular erstellen
local function initForm(formID)
    -- Formular-Titel setzen
    form.setTitle(APP_TITLE .. " - " .. trans11.formTitle)
    
    -- Sensor-Liste vorbereiten
    local sensorList, sensorData = getSensorList()
    
    -- Aktuellen Index für Voltage Sensor A finden
    local currentVoltageAIndex = 1
    if config.voltSensorA and config.voltSensorA ~= 0 and config.voltParamA and config.voltParamA > 0 then
        for i = 2, #sensorList do
            local data = sensorData[i]
            if data and data.id == config.voltSensorA and data.param == config.voltParamA then
                currentVoltageAIndex = i
                break
            end
        end
    end
    
    -- Aktuellen Index für Current Sensor A finden
    local currentCurrentAIndex = 1
    if config.currSensorA and config.currSensorA ~= 0 and config.currParamA and config.currParamA > 0 then
        for i = 2, #sensorList do
            local data = sensorData[i]
            if data and data.id == config.currSensorA and data.param == config.currParamA then
                currentCurrentAIndex = i
                break
            end
        end
    end
    
    -- Aktuellen Index für Voltage Sensor B finden
    local currentVoltageBIndex = 1
    if config.voltSensorB and config.voltSensorB ~= 0 and config.voltParamB and config.voltParamB > 0 then
        for i = 2, #sensorList do
            local data = sensorData[i]
            if data and data.id == config.voltSensorB and data.param == config.voltParamB then
                currentVoltageBIndex = i
                break
            end
        end
    end
    
    -- Aktuellen Index für Current Sensor B finden
    local currentCurrentBIndex = 1
    if config.currSensorB and config.currSensorB ~= 0 and config.currParamB and config.currParamB > 0 then
        for i = 2, #sensorList do
            local data = sensorData[i]
            if data and data.id == config.currSensorB and data.param == config.currParamB then
                currentCurrentBIndex = i
                break
            end
        end
    end
    
    -- Bereich 1: EINGABEN
    form.addRow(2)
    form.addLabel({label="--- " .. (trans11.inputs or "Eingaben") .. " ---", width=320})
    
    form.addRow(2)
    form.addLabel({label=trans11.battTypeA or "Akku A Typ", width=150})
    form.addSelectbox(batteryTypes, config.battTypeA, true, battTypeAChanged)
    
    form.addRow(2)
    form.addLabel({label=trans11.battTypeB or "Akku B Typ", width=150})
    form.addSelectbox(batteryTypes, config.battTypeB, true, battTypeBChanged)
    
    form.addRow(2)
    form.addLabel({label=trans11.battCellsA or "Akku A Zellen", width=150})
    form.addSelectbox(cellCounts, config.battCellsA, 
        config.battTypeA ~= 4 and config.battTypeA ~= 5, battCellsAChanged)  -- Disabled wenn BEC oder ---
    
    form.addRow(2)
    form.addLabel({label=trans11.battCellsB or "Akku B Zellen", width=150})
    form.addSelectbox(cellCounts, config.battCellsB, 
        config.battTypeB ~= 4 and config.battTypeB ~= 5, battCellsBChanged)  -- Disabled wenn BEC oder ---
    
    -- Bereich 2: SENSOREN
    form.addRow(2)
    form.addLabel({label="--- " .. (trans11.sensors or "Sensoren") .. " ---", width=320})
    
    form.addRow(2)
    form.addLabel({label=trans11.voltSensorA or "Spannung A", width=150})
    form.addSelectbox(sensorList, currentVoltageAIndex, true, 
        function(value) voltSensorAChanged(value, sensorData) end)
    
    form.addRow(2)
    form.addLabel({label=trans11.currSensorA or "Strom A", width=150})
    form.addSelectbox(sensorList, currentCurrentAIndex, true, 
        function(value) currSensorAChanged(value, sensorData) end)
    
    form.addRow(2)
    form.addLabel({label=trans11.voltSensorB or "Spannung B", width=150})
    form.addSelectbox(sensorList, currentVoltageBIndex, true, 
        function(value) voltSensorBChanged(value, sensorData) end)
    
    form.addRow(2)
    form.addLabel({label=trans11.currSensorB or "Strom B", width=150})
    form.addSelectbox(sensorList, currentCurrentBIndex, true, 
        function(value) currSensorBChanged(value, sensorData) end)
    
    -- Bereich 3: LIMITEN
    form.addRow(2)
    form.addLabel({label="--- " .. (trans11.limits or "Limiten") .. " ---", width=320})
    
    form.addRow(2)
    form.addLabel({label=trans11.voltAlarm or "Spannungswarnung %", width=200})
    form.addIntbox(config.voltAlarmPercent, 10, 50, 25, 0, 1, voltAlarmPercentChanged)
    
    form.addRow(2)
    form.addLabel({label=trans11.maxStartCurr or "Max Einschaltstrom A", width=200})
    form.addIntbox(config.maxStartCurrent, 1, 500, 30, 1, 1, maxStartCurrentChanged)
    
    form.addRow(2)
    form.addLabel({label=trans11.maxContCurr or "Max Dauerstrom A", width=200})
    form.addIntbox(config.maxContCurrent, 1, 300, 40, 1, 1, maxContCurrentChanged)
    
    form.addRow(2)
    form.addLabel({label=trans11.maxPeakCurr or "Max Spitzenstrom A", width=200})
    form.addIntbox(config.maxPeakCurrent, 1, 400, 70, 1, 1, maxPeakCurrentChanged)
	
	-- Bereich 4: DISPLAY
    form.addSpacer(320, 5)
    form.addRow(1)
    form.addLabel({label="--- " .. (trans11.displaySection or "Anzeige") .. " ---", width=320})
    
    form.addRow(2)
    form.addLabel({label=trans11.displayBackground, width=220})
    form.addSelectbox({trans11.displayBgBlack, trans11.displayBgWhite}, displayBgWhite + 1, true,
        function(value) 
            displayBgWhite = value - 1
            system.pSave("displayBgWhite", displayBgWhite)
        end)
    
	-- Footer
    form.addSpacer(320, 10)
    form.addRow(1)
    form.addLabel({label = trans11.footerText, font = FONT_MINI})
	
end

-- ============================================================================
-- TELEMETRIE-FENSTER
-- ============================================================================

-- ============================================================================
-- TELEMETRIE-FENSTER (nur Anzeige, keine Berechnungen!)
-- ============================================================================

local function printTelemetry(width, height)
    -- Hintergrund zeichnen
    if displayBgWhite == 1 then
        lcd.setColor(255, 255, 255)
    else
        lcd.setColor(0, 0, 0)
    end
    lcd.drawFilledRectangle(0, 0, width-1, height-1)
    
    -- Textfarbe je nach Hintergrund
    local textColor = displayBgWhite == 1 and {0, 0, 0} or {255, 255, 255}
    
    -- Lokale Referenzen für bessere Lesbarkeit
    local voltA = telemData.voltA
    local voltPerCellA = telemData.voltPerCellA
    local currentA = telemData.currentA
    local percentA = telemData.percentA
    local isEmptyA = telemData.isEmptyA
    local isBECA = telemData.isBECA
    
    local voltB = telemData.voltB
    local voltPerCellB = telemData.voltPerCellB
    local currentB = telemData.currentB
    local percentB = telemData.percentB
    local isEmptyB = telemData.isEmptyB
    local isBECB = telemData.isBECB
    
    local totalCurrent = telemData.totalCurrent
    
    -- Schwellenwerte für Farben
    local warnLevel = config.voltAlarmPercent + 5
    local alarmLevel = config.voltAlarmPercent
    
    -- ========================================================================
    -- VERTIKALE BALKEN ZEICHNEN (KAPAZITÄT)
    -- ========================================================================
    
    local totalWidthVert = 17
    local startXVert = math.floor((width - totalWidthVert) / 2)
    
    local x1 = startXVert
    local y1 = 2  -- Standard für 69px Display
    if height > 90 then
        y1 = 17  -- Für 102px Display (15 Pixel nach unten)
    end
    local w1 = 6
    local h1 = 43
    
    local x2 = startXVert + 6 + 5
    local y2 = 2  -- Standard für 69px Display
    if height > 90 then
        y2 = 17  -- Für 102px Display (15 Pixel nach unten)
    end
    local w2 = 6
    local h2 = 43
    
    -- BALKEN A (links)
    if isEmptyA then
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        lcd.drawRectangle(x1, y1, w1, h1)
    else
        local fillHeight = math.floor(h1 * percentA / 100)
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        lcd.drawRectangle(x1, y1, w1, h1)
        
        if fillHeight > 0 then
            if percentA > warnLevel then
                lcd.setColor(0, 255, 0)
            elseif percentA > alarmLevel then
                lcd.setColor(255, 165, 0)
            else
                lcd.setColor(255, 0, 0)
            end
            lcd.drawFilledRectangle(x1 + 1, y1 + h1 - fillHeight, w1 - 2, fillHeight - 1)
        end
    end
    
    -- BALKEN B (rechts)
    if isEmptyB then
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        lcd.drawRectangle(x2, y2, w2, h2)
    else
        local fillHeight = math.floor(h2 * percentB / 100)
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        lcd.drawRectangle(x2, y2, w2, h2)
        
        if fillHeight > 0 then
            if percentB > warnLevel then
                lcd.setColor(0, 255, 0)
            elseif percentB > alarmLevel then
                lcd.setColor(255, 165, 0)
            else
                lcd.setColor(255, 0, 0)
            end
            lcd.drawFilledRectangle(x2 + 1, y2 + h2 - fillHeight, w2 - 2, fillHeight - 1)
        end
    end
    
    -- ========================================================================
    -- HORIZONTALER BALKEN (STROM)
    -- ========================================================================
    
    -- Position abhängig von Display-Höhe
    local yHoriz = 48  -- Standard für 69px Display
    if height > 90 then
        yHoriz = 68  -- Für 102px Display
    end
    local widthHoriz = 60
    local heightHoriz = 8
    local xHoriz = math.floor((width - widthHoriz) / 2)
    
    lcd.setColor(textColor[1], textColor[2], textColor[3])
    lcd.drawRectangle(xHoriz, yHoriz, widthHoriz, heightHoriz)
    
    if totalCurrent > 0 then
        local fillWidth = math.floor((widthHoriz - 2) * math.min(totalCurrent / currentScale, 1))
        if fillWidth > 0 then
            lcd.setColor(telemData.barColorR, telemData.barColorG, telemData.barColorB)
            lcd.drawFilledRectangle(xHoriz + 1, yHoriz + 1, fillWidth, heightHoriz - 2)
        end
    end
    
    -- ========================================================================
    -- TEXTE ZEICHNEN
    -- ========================================================================
    
    lcd.setColor(textColor[1], textColor[2], textColor[3])
    
    local battTypeNames = {"LiPo", "LiIo", "LiFe", "BEC"}
    
    -- 1. AKKU-TYP UND ZELLENZAHL
    if not isEmptyA then
        local textA = battTypeNames[config.battTypeA]
        if config.battTypeA ~= 4 then
            textA = textA .. "-" .. config.battCellsA .. "S"
        end
        lcd.drawText(1, 1, textA, FONT_MINI)
    end
    
    if not isEmptyB then
        local textB = battTypeNames[config.battTypeB]
        if config.battTypeB ~= 4 then
            textB = textB .. "-" .. config.battCellsB .. "S"
        end
        lcd.drawText(width - lcd.getTextWidth(FONT_MINI, textB) - 1, 1, textB, FONT_MINI)
    end
    
    -- 2. GESAMTSPANNUNG AKKU
    if not isEmptyA and voltA > 0 then
        local totalVoltTextA
        if height > 90 then
            totalVoltTextA = string.format("%.2fV", voltA)
        else
            totalVoltTextA = string.format("%.2fV", voltA)
        end
        lcd.drawText(1, 11, totalVoltTextA, FONT_MINI)
    end
    
    if not isEmptyB and voltB > 0 then
        local totalVoltTextB
        if height > 90 then
            totalVoltTextB = string.format("%.2fV", voltB)
        else
            totalVoltTextB = string.format("%.2fV", voltB)
        end
        lcd.drawText(width - lcd.getTextWidth(FONT_MINI, totalVoltTextB) - 1, 11, totalVoltTextB, FONT_MINI)
    end
    
    -- 3. SPANNUNG PRO ZELLE / BEC LIVE-SPANNUNG
    if not isEmptyA and voltPerCellA > 0 then
        local voltTextA
        local voltY = 11  -- Standard für 69px Display
        if height > 90 then
            voltTextA = string.format("%.2fV", voltPerCellA)
            voltY = 26  -- Für 102px Display (15 Pixel nach unten)
        else
            voltTextA = string.format("%.2f", voltPerCellA)
        end
        lcd.drawText(x1 - lcd.getTextWidth(FONT_NORMAL, voltTextA) - 2, voltY, voltTextA, FONT_NORMAL)
    end
    
    if not isEmptyB and voltPerCellB > 0 then
        local voltTextB
        local voltY = 11  -- Standard für 69px Display
        if height > 90 then
            voltTextB = string.format("%.2fV", voltPerCellB)
            voltY = 26  -- Für 102px Display (15 Pixel nach unten)
        else
            voltTextB = string.format("%.2f", voltPerCellB)
        end
        lcd.drawText(x2 + w2 + 2, voltY, voltTextB, FONT_NORMAL)
    end
    
    -- 4. PROZENTZAHL / "NO"
    local percentY = 27  -- Standard für 69px Display
    if height > 90 then
        percentY = 42  -- Für 102px Display (15 Pixel nach unten)
    end
    
    if isEmptyA then
        lcd.drawText(x1 - lcd.getTextWidth(FONT_BOLD, "NO") - 2, percentY, "NO", FONT_BOLD)
    elseif not isBECA then
        local percentTextA = string.format("%d%%", math.floor(percentA))
        lcd.drawText(x1 - lcd.getTextWidth(FONT_BOLD, percentTextA) - 2, percentY, percentTextA, FONT_BOLD)
    end
    
    if isEmptyB then
        lcd.drawText(x2 + w2 + 2, percentY, "NO", FONT_BOLD)
    elseif not isBECB then
        local percentTextB = string.format("%d%%", math.floor(percentB))
        lcd.drawText(x2 + w2 + 2, percentY, percentTextB, FONT_BOLD)
    end
    
    -- 5. AKTUELLER STROM
    if currentA > 0 then
        local currentTextA = string.format("%.1f", currentA)
        lcd.drawText(xHoriz - lcd.getTextWidth(FONT_MINI, currentTextA) - 2, yHoriz - 3, currentTextA, FONT_MINI)
    end
    
    if currentB > 0 then
        local currentTextB = string.format("%.1f(%.0fA)", currentB, currentScale)
        lcd.drawText(xHoriz + widthHoriz + 2, yHoriz - 3, currentTextB, FONT_MINI)
    else
        local scaleText = string.format("(%.0fA)", currentScale)
        lcd.drawText(xHoriz + widthHoriz + 2, yHoriz - 3, scaleText, FONT_MINI)
    end
    
    -- 6. GESAMTSTROM
    if totalCurrent > 0 then
        local totalText = string.format("%.1fA", totalCurrent)
        local totalTextWidth = lcd.getTextWidth(FONT_NORMAL, totalText)
        local totalY = yHoriz + heightHoriz - 3  -- Standard für 69px Display
        if height > 90 then
            totalY = yHoriz + heightHoriz  -- Für 102px Display (3 Pixel tiefer)
        end
        lcd.drawText(math.floor((width - totalTextWidth) / 2), totalY, totalText, FONT_NORMAL)
    end
    
    -- 7. MAXIMALER STROM
    if maxCurrentRecorded > 0 then
        local maxText = string.format("Max %.1fA", maxCurrentRecorded)
        local maxY = height - 11  -- Standard für 69px Display
        if height > 90 then
            maxY = 85  -- Für 102px Display
        end
        lcd.drawText(width - lcd.getTextWidth(FONT_MINI, maxText) - 1, maxY, maxText, FONT_MINI)
    end
    
    -- ========================================================================
    -- ALARM-FLAG
    -- ========================================================================
    local currentTime = system.getTimeCounter()
    if currentAlarmFlag ~= "" and (currentTime - alarmFlagTime) < ALARM_FLAG_DURATION then
        local flagTextWidth = lcd.getTextWidth(FONT_NORMAL, currentAlarmFlag)
        local flagTextHeight = 12
        local flagPadding = 2
        
        local flagWidth = flagTextWidth + (2 * flagPadding)
        local flagHeight = flagTextHeight + (2 * flagPadding)
        
        local flagX = 1
        local flagY = height - flagHeight - 1  -- Standard für 69px Display
        if height > 90 then
            flagY = 80  -- Für 102px Display
        end
        
        lcd.setColor(64, 64, 64)
        lcd.drawFilledRectangle(flagX, flagY + 2, flagWidth, flagHeight - 1)
        
        lcd.setColor(255, 0, 255)
        lcd.drawText(flagX + flagPadding, flagY + flagPadding - 2, currentAlarmFlag, FONT_NORMAL)
    end
end
-- ============================================================================
-- INITIALISIERUNG UND HAUPTFUNKTIONEN
-- ============================================================================

local function init()
    -- Display erkennen
    detectDisplay()
    
    -- Sprache laden
    setLanguage()

    -- v-3.4: Tondatei der Einschaltstrom-Warnung bestimmen
    startAlarmFile = selectStartAlarmFile()

    -- Einstellungen laden
    config.battTypeA = system.pLoad("battTypeA", 1)
    config.battCellsA = system.pLoad("battCellsA", 2)
    config.voltSensorA = system.pLoad("voltSensorA", 0)
    config.voltParamA = system.pLoad("voltParamA", 0)
    config.currSensorA = system.pLoad("currSensorA", 0)
    config.currParamA = system.pLoad("currParamA", 0)
    
    config.battTypeB = system.pLoad("battTypeB", 1)
    config.battCellsB = system.pLoad("battCellsB", 2)
    config.voltSensorB = system.pLoad("voltSensorB", 0)
    config.voltParamB = system.pLoad("voltParamB", 0)
    config.currSensorB = system.pLoad("currSensorB", 0)
    config.currParamB = system.pLoad("currParamB", 0)
    
    config.voltAlarmPercent = system.pLoad("voltAlarmPercent", 25)
    config.maxStartCurrent = system.pLoad("maxStartCurrent", 30)
    config.maxContCurrent = system.pLoad("maxContCurrent", 40)
    config.maxPeakCurrent = system.pLoad("maxPeakCurrent", 70)
    
    -- Display-Einstellungen laden
    displayBgWhite = system.pLoad("displayBgWhite", 0)
    
    -- Initiale Stromskala berechnen (aufgerundet auf nächste 5A)
    currentScale = math.ceil((config.maxPeakCurrent / 10) / 5) * 5
    
    -- Formular registrieren
    system.registerForm(1, MENU_MAIN, APP_TITLE, initForm)
    
    -- Telemetriefenster registrieren
    system.registerTelemetry(1, APP_TITLE, 2, printTelemetry)
end

local function loop()
    -- v-3.5: Lebenszeichen fuer Display-Apps (calca-Deck) als erstes in jedem Loop
    local gBeat = _G["calca-Box_G"]
    if gBeat then gBeat.metadata.lastUpdate = system.getTimeCounter() end

    -- Telemetrie-Daten aktualisieren (Sensoren, Berechnungen, Alarme)
    updateTelemetryData()
end

local function destroy()
    -- Cleanup
end

-- ============================================================================
-- SYSTEM-REGISTRIERUNG
-- ============================================================================

return {
    init = init,
    loop = loop,
    destroy = destroy,
    author = "Walter Loetscher",
    version = APP_VERSION,
    name = APP_NAME
}
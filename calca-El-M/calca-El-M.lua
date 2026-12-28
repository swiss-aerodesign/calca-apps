-- ============================================================================
-- calca-El-M v7.2 - Restkapazitäts Berechnung für Jeti Sender
-- 
-- Speziell für DS16 I mit Monochrome Display
-- (Abgespeckte Variante von calca-Elec)
-- 
-- Autor: Walter Loetscher
-- Version: 7.2
-- Einfache Stromberechnung ohne Telemetrie-Abhängigkeit
-- MODIFIZIERT: Stromkorrektur für Stand vs. Flug hinzugefügt
-- NEU: Prozentuale Korrektur aller Stromwerte (-10% bis +10%) - KUMULATIV
-- ANGEPASST: Formular-Reihenfolge geändert - Akkus zuerst, dann Drossel
-- v-7.1: Voralarm und Hauptalarm spielen die Tondateien aus dem eigenen
--        Ordner Apps/calca-El-M statt aus dem Ordner von calca-Elec. Auf
--        Sendern ohne calca-Elec fehlte dieser Ordner und beide Alarme
--        blieben stumm.
-- v-7.2: Vereinheitlichung, keine Aenderung an Verbrauchsrechnung und Alarmen:
--        1) Das Telemetriefenster fragt Geber und Schalter nicht mehr selbst
--           ab und rechnet den Strom nicht mehr selbst. Der Loop stellt
--           Drosselstellung, Strom und Zustand des Sicherheitsschalters
--           bereit; die Anzeige liest nur noch und zeigt dieselben Werte.
--        2) Name und Version stehen als APP_NAME und APP_VERSION im Code
--           (wie in calca-Elec). Die Sprachdatei enthaelt keine Version mehr
--           und wird beim Laden nur noch einmal gelesen. Das Telemetrie-
--           fenster nannte noch v-7.0.
--        3) Standardsprache ist neu Englisch (bisher Deutsch), wie bei den
--           anderen Apps.
--        4) Die Datei hat Unix-Zeilenenden (LF) wie alle anderen Apps.
-- ============================================================================

-- ============================================================================
-- LOKALE VARIABLEN UND SPRACHUNTERSTÜTZUNG
-- ============================================================================

local trans11, lng

-- v-7.2: Name und Version an einer einzigen Stelle (wie in calca-Elec)
local APP_NAME    = "calca-El-M"
local APP_VERSION = "v-7.2"
local APP_TITLE   = APP_NAME .. " " .. APP_VERSION

-- v-7.2: Werte fuer das Telemetriefenster. Der Loop liest sie einmal pro
-- Durchlauf, die Anzeige liest nur noch.
--   throttle  Drosselstellung in %, nil = kein Geber oder kein Wert
--   secured   true = Motor gesichert, false = bereit, nil = kein Schalter
--             oder kein Wert
--   current   aktueller Strom in A
local shown = {throttle = nil, secured = nil, current = 0}

-- Read and set translations
local function setLanguage()
    lng = system.getLocale()
    local file = io.readall("Apps/calca-El-M/calca-El-M.jsn")
    local obj = json.decode(file)
    if(obj) then
        trans11 = obj[lng] or obj[obj.default]
    end
end

-- ============================================================================
-- KONFIGURIERBARE KONSTANTEN - Hier anpassen für verschiedene Modelltypen
-- ============================================================================

-- Stromverbrauch-Faktoren (basierend auf Maximalstrom bei 100% Drossel)
local CURRENT_FACTORS = {
    maxRate = 17.0,        -- 17C als Maximalwert bei 100% Drossel
    idle = 0.004,          -- 4% vom Maximum für Idle (Elektronik)
    throttle25 = 0.08,     -- 8% vom Maximum bei 25% Drossel
    throttle50 = 0.28,     -- 28% vom Maximum bei 50% Drossel  
    throttle75 = 0.66      -- 66% vom Maximum bei 75% Drossel
}

-- Spannungskorrektur-Faktoren für realistischere Verbrauchsberechnung
local VOLTAGE_CORRECTION = {
    enabled = true,        -- Korrektur aktiviert/deaktiviert
    factor = 0.80,         -- Korrekturfaktor (0.80 = 20% weniger Verbrauch bei leerer Batterie)
    minVoltage = 0.10,     -- Bei 10% bleibt minimaler Verbrauch (Elektronik läuft weiter)
    maxCorrection = 0.30   -- Maximale Korrektur: 30% weniger Strom
}

-- ============================================================================
-- NEU: STROMKORREKTUR FÜR STAND VS. FLUG
-- ============================================================================

-- Korrektur-Faktoren für Stand-Messungen (dokumentiert im Code)
local CURRENT_CORRECTION = {
    enabled = false,       -- Korrektur aktiviert/deaktiviert (Schalter im Formular)
    factor25 = 0.9,        -- 90% für 25% Throttle (Stand ist höher als im Flug)
    factor50 = 0.85,       -- 85% für 50% Throttle (Stand ist höher als im Flug)
    factor75 = 0.85,       -- 85% für 75% Throttle (Stand ist höher als im Flug)
    factor100 = 0.85       -- 85% für 100% Throttle (Stand ist höher als im Flug)
}

-- ============================================================================
-- NEU: PROZENTUALE KORREKTUR ALLER STROMWERTE (KUMULATIV)
-- ============================================================================

-- Prozentuale Korrektur für alle Stromverbrauchswerte (-10% bis +10%)
local PERCENTAGE_CORRECTION = {
    enabled = true,         -- Immer aktiviert
    value = 0              -- Aktueller Korrekturfaktor von -10 bis +10 (Prozent)
}

-- ============================================================================
-- PROGRAMM-VARIABLEN
-- ============================================================================

-- Globale Variablen
local batteryCapacity1 = 2000  -- mAh Akku 1
local batteryCapacity2 = 2000  -- mAh Akku 2
local batterySwitch = nil  -- Geber für Akku-Umschaltung
local currentBattery = 1  -- Aktuell ausgewählter Akku-Typ (1 oder 2)
local batteryCapacity = 2000  -- Aktuelle Kapazität (wird je nach Auswahl gesetzt)
local throttleInput = nil
local currentValues = {
    idle = 0.13,    -- 0% Drossel (Idle)
    low = 2.7,     -- 25% Drossel
    mid = 9.5,    -- 50% Drossel
    high = 22.4,   -- 75% Drossel
    full = 34.0    -- 100% Drossel
}

-- Flags für intelligente Defaults
local isFirstRun = true  -- Erste Ausführung des Programms
local defaultsCalculated = false  -- Defaults bereits berechnet

local motorSwitchInput = nil
local capacityQueryInput = nil  -- Geber für Abfrage aktuelle Kapazität
local resetCapacityInput = nil
local continuousMode = 0  -- 0 = Nein, 1 = Ja (Standard: Nein)
local mainAlarmPercent = 25  -- Hauptalarm bei x% Restkapazität (Standard: 25%)

-- Akku-Umschaltung
local lastBatterySwitchState = false

-- Alarm-Status
local preAlarmPlayed = false  -- Vorwarnung bereits gespielt
local mainAlarmPlayed = false  -- Hauptalarm bereits gespielt
local fiftyPercentPlayed = false  -- 50%-Hinweis bereits gespielt

-- Telemetrie Variablen
local consumedCapacity = 0  -- mAh verbraucht
local remainingPercent = 100  -- Restkapazität in %

-- Zeitberechnung für mAh-Verbrauch
local lastCalculationTime = 0

-- Reset-Funktion
local lastResetState = false
local lastCapacityQueryState = false

-- NEU: Timer für verzögertes form.reinit
local reinitTimer = 0
local reinitRequested = false

-- ============================================================================
-- HILFSFUNKTIONEN
-- ============================================================================

-- Intelligente Default-Werte basierend auf Akkukapazität berechnen
local function calculateSmartDefaults(capacity)
    local capacityAh = capacity / 1000.0  -- mAh zu Ah konvertieren
    local maxCurrent = capacityAh * CURRENT_FACTORS.maxRate  -- z.B. 2.0Ah × 15C = 30A
    
    local newValues = {
        idle = maxCurrent * CURRENT_FACTORS.idle,
        low = maxCurrent * CURRENT_FACTORS.throttle25,
        mid = maxCurrent * CURRENT_FACTORS.throttle50,
        high = maxCurrent * CURRENT_FACTORS.throttle75,
        full = maxCurrent  -- 100% = maxCurrent
    }
    
    return newValues
end

-- Akku-Kapazität basierend auf aktuellem Akku aktualisieren
local function updateCurrentBatteryCapacity()
    if currentBattery == 1 then
        batteryCapacity = batteryCapacity1
    else
        batteryCapacity = batteryCapacity2
    end
end

-- Forward-Deklaration für saveSettings
local saveSettings

-- Einstellungen speichern
saveSettings = function()
    system.pSave("batteryCapacity1", batteryCapacity1)
    system.pSave("batteryCapacity2", batteryCapacity2)
    system.pSave("batterySwitch", batterySwitch)
    system.pSave("currentBattery", currentBattery)
    system.pSave("throttleInput", throttleInput)
    system.pSave("motorSwitchInput", motorSwitchInput)
    system.pSave("capacityQueryInput", capacityQueryInput)
    system.pSave("resetCapacityInput", resetCapacityInput)
    system.pSave("continuousMode", continuousMode)
    system.pSave("mainAlarmPercent", mainAlarmPercent)
    
    -- NEU: Stromkorrektur speichern
    system.pSave("currentCorrectionEnabled", CURRENT_CORRECTION.enabled and 1 or 0)
    
    -- NEU: Prozentuale Korrektur speichern (immer 0, da kumulativ)
    system.pSave("percentageCorrectionValue", PERCENTAGE_CORRECTION.value)
    
    -- Stromwerte speichern (Idle als Integer × 100)
    system.pSave("currentIdle", math.floor(currentValues.idle * 100))
    system.pSave("currentLow", math.floor(currentValues.low * 10 + 0.5))
    system.pSave("currentMid", math.floor(currentValues.mid * 10 + 0.5))
    system.pSave("currentHigh", math.floor(currentValues.high * 10 + 0.5))
    system.pSave("currentFull", math.floor(currentValues.full * 10 + 0.5))
    
    -- Flags speichern
    system.pSave("isFirstRun", isFirstRun and 1 or 0)
    system.pSave("defaultsCalculated", defaultsCalculated and 1 or 0)
    
    -- Kontinuierlicher Modus: Verbrauch und Restkapazität speichern
    if continuousMode == 1 then
        system.pSave("consumedCapacity", consumedCapacity)
        system.pSave("remainingPercent", remainingPercent)
    end
end

-- NEU: KUMULATIVE prozentuale Korrektur auf alle Stromwerte anwenden
local function applyPercentageCorrection(correctionPercent)
    if correctionPercent == 0 then
        return  -- Keine Korrektur nötig
    end
    
    -- Prüfen ob currentValues initialisiert ist
    if not currentValues or not currentValues.idle then
        return  -- Noch nicht initialisiert
    end
    
    local correctionFactor = 1.0 + (correctionPercent / 100.0)
    
    -- KUMULATIV: Korrektur auf die aktuellen Werte anwenden
    currentValues.idle = currentValues.idle * correctionFactor
    currentValues.low = currentValues.low * correctionFactor
    currentValues.mid = currentValues.mid * correctionFactor
    currentValues.high = currentValues.high * correctionFactor
    currentValues.full = currentValues.full * correctionFactor
    
    -- Korrekturwert zurücksetzen auf 0, da bereits angewendet
    PERCENTAGE_CORRECTION.value = 0
    
    -- Sofort speichern
    saveSettings()
    
    -- Timer für verzögertes form.reinit setzen
    reinitTimer = system.getTimeCounter() + 200  -- 200ms Verzögerung
    reinitRequested = true
end

-- NEU: Stromkorrektur anwenden basierend auf Throttle-Position
local function applyCurrentCorrection(baseCurrent, throttlePercent)
    if not CURRENT_CORRECTION.enabled then
        return baseCurrent
    end
    
    -- Korrektur nur für Motor-Verbrauch, nicht für Idle
    if baseCurrent <= currentValues.idle then
        return baseCurrent
    end
    
    local correctionFactor = 1.0
    
    -- Korrektur basierend auf Throttle-Position
    if throttlePercent <= 25 then
        correctionFactor = CURRENT_CORRECTION.factor25
    elseif throttlePercent <= 50 then
        correctionFactor = CURRENT_CORRECTION.factor50
    elseif throttlePercent <= 75 then
        correctionFactor = CURRENT_CORRECTION.factor75
    else
        correctionFactor = CURRENT_CORRECTION.factor100
    end
    
    -- Idle-Verbrauch getrennt behandeln
    local motorCurrent = baseCurrent - currentValues.idle
    return currentValues.idle + (motorCurrent * correctionFactor)
end

-- Einstellungen laden
local function loadSettings()
    batteryCapacity1 = system.pLoad("batteryCapacity1", 2000)
    batteryCapacity2 = system.pLoad("batteryCapacity2", 2000)
    batterySwitch = system.pLoad("batterySwitch", nil)
    currentBattery = system.pLoad("currentBattery", 1)
    throttleInput = system.pLoad("throttleInput", nil)
    motorSwitchInput = system.pLoad("motorSwitchInput", nil)
    capacityQueryInput = system.pLoad("capacityQueryInput", nil)
    resetCapacityInput = system.pLoad("resetCapacityInput", nil)
    continuousMode = system.pLoad("continuousMode", 0)
    mainAlarmPercent = system.pLoad("mainAlarmPercent", 25)
    
    -- NEU: Stromkorrektur laden (Standardwert: EIN!)
    CURRENT_CORRECTION.enabled = (system.pLoad("currentCorrectionEnabled", 1) == 1)
    
    -- NEU: Prozentuale Korrektur laden (wird immer 0 sein, da kumulativ)
    PERCENTAGE_CORRECTION.value = system.pLoad("percentageCorrectionValue", 0)
    
    -- Aktuelle Kapazität basierend auf ausgewähltem Akku setzen
    updateCurrentBatteryCapacity()
    
    -- Flags laden
    isFirstRun = (system.pLoad("isFirstRun", 1) == 1)
    defaultsCalculated = (system.pLoad("defaultsCalculated", 0) == 1)
    
    -- Stromwerte laden (Idle von Integer ÷ 100)
    local idleInt = system.pLoad("currentIdle", 50)  -- Standard 50 = 0.5A
    currentValues.idle = idleInt / 100   
    local lowInt = system.pLoad("currentLow", 80)    -- 80 = 8.0A
    local midInt = system.pLoad("currentMid", 150)   -- 150 = 15.0A
    local highInt = system.pLoad("currentHigh", 250) -- 250 = 25.0A
    local fullInt = system.pLoad("currentFull", 350) -- 350 = 35.0A
    currentValues.low = lowInt / 10
    currentValues.mid = midInt / 10
    currentValues.high = highInt / 10
    currentValues.full = fullInt / 10
    
    -- Nur beim allerersten Start automatisch berechnen
    if isFirstRun then
        local smartDefaults = calculateSmartDefaults(batteryCapacity)
        
        currentValues.idle = smartDefaults.idle
        currentValues.low = smartDefaults.low
        currentValues.mid = smartDefaults.mid
        currentValues.high = smartDefaults.high
        currentValues.full = smartDefaults.full
        
        defaultsCalculated = true
        isFirstRun = false
        
        -- Sofort speichern
        saveSettings()
    end
    
    -- Kontinuierlicher Modus: Verbrauch und Restkapazität laden
    if continuousMode == 1 then
        consumedCapacity = system.pLoad("consumedCapacity", 0)
        remainingPercent = system.pLoad("remainingPercent", 100)
    else
        -- Nein: Immer bei 100% / 0mAh starten
        consumedCapacity = 0
        remainingPercent = 100
    end
end

-- Hilfsfunktion: Aktuellen Stromverbrauch berechnen mit linearer Interpolation
local function getCurrentConsumption()
    -- Drosselwert auslesen (falls verfügbar)
    if throttleInput == nil then
        return 0.0
    end
    
    local throttleValue = system.getInputsVal(throttleInput)
    if throttleValue == nil then
        return 0.0
    end
    
    -- Motorsicherheitsschalter prüfen
    if motorSwitchInput ~= nil then
        local motorSwitch = system.getInputsVal(motorSwitchInput)
        if motorSwitch ~= nil and motorSwitch > 0 then
            return currentValues.idle  -- Motor gesichert = Idle
        end
    end
    
    -- Throttle-Wert von -1 bis 1 auf 0 bis 100% umrechnen
    local throttlePercent = (throttleValue + 1) * 50
    
    -- Lineare Interpolation zwischen den definierten Punkten
    local baseCurrent = 0.0
    
    if throttlePercent <= 0 then
        baseCurrent = currentValues.idle
    elseif throttlePercent <= 25 then
        -- Interpolation zwischen 0% und 25%
        local factor = throttlePercent / 25
        baseCurrent = currentValues.idle + (currentValues.low - currentValues.idle) * factor
    elseif throttlePercent <= 50 then
        -- Interpolation zwischen 25% und 50%
        local factor = (throttlePercent - 25) / 25
        baseCurrent = currentValues.low + (currentValues.mid - currentValues.low) * factor
    elseif throttlePercent <= 75 then
        -- Interpolation zwischen 50% und 75%
        local factor = (throttlePercent - 50) / 25
        baseCurrent = currentValues.mid + (currentValues.high - currentValues.mid) * factor
    elseif throttlePercent <= 100 then
        -- Interpolation zwischen 75% und 100%
        local factor = (throttlePercent - 75) / 25
        baseCurrent = currentValues.high + (currentValues.full - currentValues.high) * factor
    else
        baseCurrent = currentValues.full
    end
    
    -- NEU: Stromkorrektur für Stand vs. Flug anwenden
    baseCurrent = applyCurrentCorrection(baseCurrent, throttlePercent)
    
    -- **SPANNUNGSKORREKTUR**: Motor verbraucht weniger Strom bei niedrigerer Spannung
    -- Immer aktiv für Elektroantriebe (realistischere Berechnung)
    if VOLTAGE_CORRECTION.enabled then
        -- Nur bei Motorlast (nicht bei Idle) anwenden
        if baseCurrent > currentValues.idle then
            -- Je niedriger die Restkapazität, desto weniger Strom wird verbraucht
            -- Bei 100% = volle Leistung, bei 0% = reduzierte Leistung
            local voltageReductionFactor = 1.0
            
            -- Berechnung der Spannungsreduktion basierend auf Restkapazität
            local voltagePercent = remainingPercent / 100.0
            
            -- Lineare Reduktion: Bei 100% = Faktor 1.0, bei niedrigerer Spannung weniger
            -- Minimum bei VOLTAGE_CORRECTION.minVoltage (z.B. 10% Restkapazität)
            local minReduction = math.max(voltagePercent, VOLTAGE_CORRECTION.minVoltage)
            
            -- Korrekturfaktor anwenden: Je niedriger die Spannung, desto weniger Verbrauch
            voltageReductionFactor = VOLTAGE_CORRECTION.factor + (1.0 - VOLTAGE_CORRECTION.factor) * minReduction
            
            -- Maximal erlaubte Korrektur begrenzen
            voltageReductionFactor = math.max(voltageReductionFactor, 1.0 - VOLTAGE_CORRECTION.maxCorrection)
            
            -- Korrektur nur auf Motor-Verbrauch anwenden, nicht auf Idle
            local motorCurrent = baseCurrent - currentValues.idle
            baseCurrent = currentValues.idle + (motorCurrent * voltageReductionFactor)
        end
    end
    
    return baseCurrent
end

-- ============================================================================
-- TELEMETRIE-ANZEIGE (MONOCHROM OPTIMIERT)
-- ============================================================================

-- Telemetrie-Anzeige für monochromes Display (ohne Farbbefehle)
local function printTelemetry(width, height)
    -- Linie 1: Restkapazität in % (maximale Größe)
    lcd.drawText(5, -3, string.format("%.0f%%", remainingPercent), FONT_MAXI)
    
    -- Oben rechts: Verbrauchter Strom in mAh
    lcd.drawText(width - 60, 2, string.format("%.0f %s", consumedCapacity, trans11.telemetryBattery), FONT_MINI)
    
    -- Linie 2: Akkukapazität
    local batteryName = "Akku " .. currentBattery
    lcd.drawText(5, 32, string.format("%s: %d %s", batteryName, batteryCapacity, trans11.telemetryBattery), FONT_NORMAL)
    
    -- Linie 3: Drosselstellung
    if throttleInput ~= nil then
        -- v-7.2: Wert aus dem Loop (shown.throttle)
        if shown.throttle ~= nil then
            lcd.drawText(5, 49, string.format("%s %.0f%%", trans11.telemetryThrottle, shown.throttle), FONT_NORMAL)
        else
            lcd.drawText(5, 49, trans11.telemetryThrottleNA, FONT_NORMAL)
        end
    else
        lcd.drawText(5, 49, trans11.telemetryThrottleNotAssigned, FONT_NORMAL)
    end
    
    -- Aktueller Stromverbrauch
    -- v-7.2: Wert aus dem Loop (shown.current)
    lcd.drawText(width - 60, 14, string.format("%.1fA", shown.current), FONT_NORMAL)
    
    -- NEU: Stromkorrektur-Anzeige (für monochrom Display)
    if CURRENT_CORRECTION.enabled then
        lcd.drawText(width - 10, 19, "C", FONT_MINI)  -- "C" für Correction
    end
    
    -- Motorsicherheitsschalter-Anzeige (vereinfacht für monochrom)
    if motorSwitchInput ~= nil then
        -- v-7.2: Zustand aus dem Loop (shown.secured)
        if shown.secured ~= nil then
            local switchSafe = shown.secured  -- Safe wenn positiv
            local switchText = switchSafe and "S" or "R"
            
            -- Einfacher Rahmen für beide Zustände
            lcd.drawRectangle(width - 20, 51, 15, 15)
            lcd.drawText(width - 17, 49, switchText, FONT_BOLD)
        end
    end
end

-- ============================================================================
-- EINGABE-FORMULAR
-- ============================================================================

-- Eingabe-Formular
local function initForm(subform)
    if subform == 1 then
        -- Form-Titel setzen
        form.setTitle(APP_TITLE .. " - " .. trans11.formTitle)
        
        -- **BLOCK 1: GRUNDEINSTELLUNGEN**
        form.addRow(1)
        form.addLabel({label=trans11.basicSettings, font=FONT_BOLD})
        
        -- 1. Hauptakku (primär) - ZUERST
        form.addRow(2)
        form.addLabel({label=trans11.capacity, width=220})
        form.addIntbox(batteryCapacity1, 100, 20000, 2000, 0, 25, 
            function(value) 
                batteryCapacity1 = value
                if currentBattery == 1 then
                    batteryCapacity = value
                end
                saveSettings()
            end)
        
        -- 2. Optionaler Akku (sekundär)
        form.addRow(2)
        form.addLabel({label=trans11.capacity2, width=220})
        form.addIntbox(batteryCapacity2, 100, 20000, 2000, 0, 25, 
            function(value) 
                batteryCapacity2 = value
                if currentBattery == 2 then
                    batteryCapacity = value
                end
                saveSettings()
            end)
        
        -- 3. Umschalter für optionalen Akku
        form.addRow(2)
        form.addLabel({label=trans11.batterySwitch, width=220})
        form.addInputbox(batterySwitch, true, 
            function(value) batterySwitch = value; saveSettings() end)
        
        -- 4. Drosselgeber - ZULETZT
        form.addRow(2)
        form.addLabel({label=trans11.throttleInput, width=220})
        form.addInputbox(throttleInput, true, 
            function(value) 
                local oldThrottleInput = throttleInput
                throttleInput = value
                system.pSave("throttleInput", throttleInput)
                
                -- NEU: Automatische Berechnung wenn zum ersten Mal ein Drosselgeber gesetzt wird
                if oldThrottleInput == nil and throttleInput ~= nil then
                    -- Defaults automatisch berechnen basierend auf aktueller Kapazität
                    local smartDefaults = calculateSmartDefaults(batteryCapacity)
                    
                    currentValues.idle = smartDefaults.idle
                    currentValues.low = smartDefaults.low
                    currentValues.mid = smartDefaults.mid
                    currentValues.high = smartDefaults.high
                    currentValues.full = smartDefaults.full
                    
                    defaultsCalculated = true
                    saveSettings()
                    
                    -- Reinit auslösen wenn Drossel ausgewählt wurde
                    form.reinit(1)
                elseif throttleInput ~= nil then
                    -- Nur Reinit ohne Neuberechnung
                    form.reinit(1)
                end
                
                saveSettings()
            end)
        
        -- 5. Wichtiger Hinweis für Proportional-Modus - NACH dem Drosselgeber
        form.addRow(1)
        form.addLabel({label=trans11.importantHint, font=FONT_BOLD})
        
        -- Nur die Kurzversion zeigen wenn throttleInput NIL ist (erste Installation)
        if throttleInput ~= nil then
            -- TRENNLINIE 1
            form.addSpacer(320, 5)
            form.addRow(1)
            form.addLabel({label="------------------------------------------------------------------------------", font=FONT_MINI})
            
            -- **BLOCK 2: STROMVERBRAUCH**
            form.addRow(1)
            form.addLabel({label=trans11.currentConsumption, font=FONT_BOLD})
            
            -- Auto-Berechnen Button
            form.addRow(2)
            form.addLabel({label=trans11.autoCalc, width=220})
            form.addLink(function()
                -- Benutzer fragen ob Defaults wirklich neu berechnet werden sollen
                local result = form.question(trans11.calcQuestion, 
                    trans11.calcBased .. " " .. batteryCapacity .. " mAh", 
                    trans11.calcOverwrite, 
                    0, false, 1000)
                
                if result == 1 then  -- "Ja" wurde gedrückt
                    -- Defaults neu berechnen basierend auf aktueller Kapazität
                    local smartDefaults = calculateSmartDefaults(batteryCapacity)
                    
                    currentValues.idle = smartDefaults.idle
                    currentValues.low = smartDefaults.low
                    currentValues.mid = smartDefaults.mid
                    currentValues.high = smartDefaults.high
                    currentValues.full = smartDefaults.full
                    
                    defaultsCalculated = true
                    saveSettings()
                    
                    system.messageBox(trans11.calcSuccess, 3)
                    form.reinit(1)
                end
            end, {label=trans11.calcButton, font=FONT_NORMAL, alignRight=true})
            
            -- Hinweis für neue Standardwerte
            form.addRow(1)
            form.addLabel({label=trans11.recalcHint, font=FONT_MINI})
            
            -- NEU: Stromkorrektur für Stand vs. Flug
            form.addRow(2)
            form.addLabel({label=trans11.currentCorrection, width=220})
            form.addSelectbox({trans11.off, trans11.on}, CURRENT_CORRECTION.enabled and 2 or 1, true,
                function(value) 
                    CURRENT_CORRECTION.enabled = (value == 2)
                    saveSettings() 
                end)
            
            -- Hinweis für Stromkorrektur
            form.addRow(1)
            form.addLabel({label=trans11.correctionHint, font=FONT_MINI})
            
            -- Stromverbrauch bei 100%
            form.addRow(2)
            form.addLabel({label=trans11.throttle100, width=200})
            form.addIntbox(math.floor(currentValues.full * 10), 0, 3000, 350, 1, 1, 
                function(value) currentValues.full = value / 10; saveSettings() end)
            
            -- Stromverbrauch bei 75%
            form.addRow(2)
            form.addLabel({label=trans11.throttle75, width=200})
            form.addIntbox(math.floor(currentValues.high * 10), 0, 3000, 250, 1, 1,
                function(value) currentValues.high = value / 10; saveSettings() end)
            
            -- Stromverbrauch bei 50%
            form.addRow(2)
            form.addLabel({label=trans11.throttle50, width=200})
            form.addIntbox(math.floor(currentValues.mid * 10), 0, 3000, 150, 1, 1,
                function(value) currentValues.mid = value / 10; saveSettings() end)
            
            -- Stromverbrauch bei 25%
            form.addRow(2)
            form.addLabel({label=trans11.throttle25, width=200})
            form.addIntbox(math.floor(currentValues.low * 10), 0, 3000, 80, 1, 1,
                function(value) currentValues.low = value / 10; saveSettings() end)
            
            -- Stromverbrauch bei 0% (Idle)
            form.addRow(2)
            form.addLabel({label=trans11.throttleIdle, width=200})
            form.addIntbox(math.floor(currentValues.idle * 100), 1, 300, 50, 2, 1,
                function(value) currentValues.idle = value / 100; saveSettings() end)
            
            -- NEU: Prozentuale Korrektur
            form.addRow(2)
            form.addLabel({label=trans11.percentageCorrection, width=200})
            form.addIntbox(PERCENTAGE_CORRECTION.value, -10, 10, 0, 0, 1,
                function(value) PERCENTAGE_CORRECTION.value = value; saveSettings() end)
            
            -- Hinweis für prozentuale Korrektur
            form.addRow(1)
            form.addLabel({label=trans11.percentageCorrectionHint, font=FONT_MINI})
            
            -- Button zum Anwenden der prozentualen Korrektur
            form.addRow(1)
            form.addLink(function()
                applyPercentageCorrection(PERCENTAGE_CORRECTION.value)
            end, {label=trans11.applyCorrectionButton, font=FONT_NORMAL})
            
            -- TRENNLINIE 2
            form.addSpacer(320, 5)
            form.addRow(1)
            form.addLabel({label="------------------------------------------------------------------------------", font=FONT_MINI})
            
            -- **BLOCK 3: ERWEITERTE EINSTELLUNGEN**
            form.addRow(1)
            form.addLabel({label=trans11.advancedSettings, font=FONT_BOLD})
            
            -- Mehrere Flüge
            form.addRow(2)
            form.addLabel({label=trans11.multipleFlights, width=220})
            form.addSelectbox({trans11.no, trans11.yes}, continuousMode + 1, true,
                function(value) 
                    continuousMode = value - 1
                    -- Bei Umschaltung von "Ja" auf "Nein": Reset durchführen
                    if continuousMode == 0 then
                        consumedCapacity = 0
                        remainingPercent = 100
                        preAlarmPlayed = false
                        mainAlarmPlayed = false
                        fiftyPercentPlayed = false
                    end
                    saveSettings() 
                end)
            
            -- Hinweis für kontinuierlichen Modus
            form.addRow(1)
            form.addLabel({label=trans11.noResetHint, font=FONT_MINI})
            
            -- Motorsicherheitsschalter
            form.addRow(2)
            form.addLabel({label=trans11.motorSafety, width=220})
            form.addInputbox(motorSwitchInput, true, 
                function(value) motorSwitchInput = value; saveSettings() end)
            
            -- Hinweis für Motorsicherheitsschalter
            form.addRow(1)
            form.addLabel({label=trans11.motorSafetyHint, font=FONT_MINI})
            
            -- Hauptalarm bei x%
            form.addRow(2)
            form.addLabel({label=trans11.mainAlarm, width=220})
            form.addIntbox(mainAlarmPercent, 10, 50, 25, 0, 1, 
                function(value) mainAlarmPercent = value; saveSettings() end)
            
            -- Hinweis für Voralarm
            form.addRow(1)
            form.addLabel({label=trans11.preAlarmHint, font=FONT_MINI})
            
            -- Abfrage aktuelle Kapazität
            form.addRow(2)
            form.addLabel({label=trans11.capacityQuery, width=220})
            form.addInputbox(capacityQueryInput, true, 
                function(value) capacityQueryInput = value; saveSettings() end)
            
            -- Reset Restkapazität
            form.addRow(2)
            form.addLabel({label=trans11.resetCapacity, width=220})
            form.addInputbox(resetCapacityInput, true, 
                function(value) resetCapacityInput = value; saveSettings() end)
        end
        
        -- Footer
        form.addSpacer(320, 10)
        form.addRow(1)
        form.addLabel({label=trans11.footerText, font=FONT_MINI})
    end
end

-- ============================================================================
-- HAUPTLOOP
-- ============================================================================

-- Hauptloop-Funktion
local function loop()
    -- Akku-Umschaltung prüfen
    if batterySwitch ~= nil then
        local switchState = system.getInputsVal(batterySwitch)
        if switchState ~= nil then
            local newBatterySwitchState = switchState > 0
            
            if newBatterySwitchState ~= lastBatterySwitchState then
                if newBatterySwitchState then
                    currentBattery = 2  -- Umschalten auf Akku 2
                else
                    currentBattery = 1  -- Zurück zu Akku 1
                end
                
                updateCurrentBatteryCapacity()
                
                -- NEU: Restkapazität basierend auf neuer Akkukapazität neu berechnen
                -- aber Verbrauch NICHT zurücksetzen!
                if consumedCapacity > 0 then
                    remainingPercent = math.max(0, 100 - (consumedCapacity / batteryCapacity * 100))
                end
                
                saveSettings()
                lastBatterySwitchState = newBatterySwitchState
            end
        end
    end
    
    -- Aktueller Stromverbrauch
    local currentCurrent = getCurrentConsumption()

    -- v-7.2: Werte fuer das Telemetriefenster bereitstellen
    shown.current = currentCurrent
    shown.throttle = nil
    if throttleInput ~= nil then
        local tv = system.getInputsVal(throttleInput)
        if tv ~= nil then shown.throttle = (tv + 1) * 50 end
    end
    shown.secured = nil
    if motorSwitchInput ~= nil then
        local ms = system.getInputsVal(motorSwitchInput)
        if ms ~= nil then shown.secured = (ms > 0) end
    end
    
    -- Zeitberechnung für mAh-Verbrauch
    local currentTime = system.getTimeCounter()
    if lastCalculationTime > 0 then
        local timeDelta = currentTime - lastCalculationTime
        if timeDelta > 0 then
            -- mAh = Ampere * Stunden
            local hoursElapsed = timeDelta / 3600000  -- Millisekunden zu Stunden
            local consumedThisLoop = currentCurrent * hoursElapsed * 1000  -- zu mAh
            
            consumedCapacity = consumedCapacity + consumedThisLoop
            
            -- Restkapazität berechnen
            remainingPercent = math.max(0, 100 - (consumedCapacity / batteryCapacity * 100))
        end
    end
    lastCalculationTime = currentTime
    
    -- Alarme prüfen
    local preAlarmPercent = mainAlarmPercent + 5  -- 5% vor Hauptalarm
    
    -- 50% Hinweis (nur einmal)
    if remainingPercent <= 50 and not fiftyPercentPlayed then
        system.playNumber(50, 0, "%")
        fiftyPercentPlayed = true
    end
    
    -- Voralarm (nur einmal)
    if remainingPercent <= preAlarmPercent and remainingPercent > mainAlarmPercent and not preAlarmPlayed then
        system.playFile("/Apps/calca-El-M/calPreWarn.wav", AUDIO_QUEUE)
        preAlarmPlayed = true
    end
    
    -- Hauptalarm (nur einmal)
    if remainingPercent <= mainAlarmPercent and not mainAlarmPlayed then
        system.playFile("/Apps/calca-El-M/calWarn.wav", AUDIO_QUEUE)
        mainAlarmPlayed = true
    end
    
    -- Reset-Funktion
    if resetCapacityInput ~= nil then
        local resetState = system.getInputsVal(resetCapacityInput)
        if resetState ~= nil then
            local currentResetState = resetState > 0
            
            if currentResetState and not lastResetState then
                -- Reset ausführen
                consumedCapacity = 0
                remainingPercent = 100
                preAlarmPlayed = false
                mainAlarmPlayed = false
                fiftyPercentPlayed = false
                
                system.playBeep(1, 2500, 100)  -- Bestätigungsbeep
                
                saveSettings()
            end
            
            lastResetState = currentResetState
        end
    end
    
    -- Kapazitätsabfrage
    if capacityQueryInput ~= nil then
        local queryState = system.getInputsVal(capacityQueryInput)
        if queryState ~= nil then
            local currentQueryState = queryState > 0
            
            if currentQueryState and not lastCapacityQueryState then
                -- Aktuelle Kapazität ansagen (vereinfacht)
                system.playNumber(remainingPercent, 0, "%")
            end
            
            lastCapacityQueryState = currentQueryState
        end
    end
    
    -- NEU: Verzögertes form.reinit ausführen
    if reinitRequested and system.getTimeCounter() >= reinitTimer then
        form.reinit(1)
        reinitRequested = false
    end
    
    -- Kontinuierlicher Modus: Periodisches Speichern
    if continuousMode == 1 then
        saveSettings()
    end
end

-- ============================================================================
-- INITIALISIERUNG
-- ============================================================================

-- Initialisierungsfunktion
local function init()
    -- Sprache setzen
    setLanguage()
    
    -- Sicherheitsprüfung für trans11
    if not trans11 then
        system.messageBox("Fehler: Sprachdatei nicht gefunden!", 5)
        return
    end
    
    -- Einstellungen laden
    loadSettings()
    
    -- Formular registrieren
    system.registerForm(1, MENU_MAIN, APP_NAME, initForm)
    
    -- Telemetrie registrieren
    system.registerTelemetry(1, APP_TITLE, 2, printTelemetry)
end

-- ============================================================================
-- EXPORT
-- ============================================================================

-- Rückgabe der Hauptfunktionen
return {init=init, loop=loop, author="Walter Loetscher", version=APP_VERSION, name=APP_NAME}
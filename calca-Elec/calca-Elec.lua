-- ============================================================================
-- calca-Elec v8.2 - Restkapazitäts Berechnung für Jeti Sender
-- 
-- Für Jeti Sender mit freigegebenem Lua und Farbdisplays
-- 
-- Autor: Walter Loetscher
-- Version: v-8.2 - Vereinheitlichung, keine Aenderung an der
--                  Verbrauchsrechnung und an den Alarmen:
--                  1) Das Telemetriefenster fragt Geber und Schalter nicht
--                     mehr selbst ab und rechnet den Strom nicht mehr selbst.
--                     Der Loop liest Drosselstellung und
--                     Motorsicherheitsschalter einmal und stellt sie bereit;
--                     die Anzeige liest nur noch. Sie zeigt dieselben Werte
--                     wie bisher.
--                  2) metadata.lastUpdate wird in jedem Loop als erstes
--                     aufgefrischt; metadata.heartbeat = true zeigt das an.
--                     calca-Deck erkennt daran, ob calca-Elec noch laeuft.
--                  3) Tondateien heissen im Code wie im Ordner
--                     (calPreWarn.wav, calWarn.wav).
--                  4) Sprachdatei: Standardsprache ist neu Englisch (bisher
--                     Deutsch), wie bei den anderen Apps; die unbenutzten
--                     Schluessel modeDataImportPlu2, yes, no und on sind
--                     entfernt.
--
-- Version: v-8.1 - Zwei neue Export-Felder fuer Display-Apps (calca-Deck):
--                    multipleFlights  true im Betriebsmodus "Mehrere Fluege"
--                    silent           true, wenn die Alarme stumm sind
--                  calca-Deck zeigt damit die Markierungen M und das
--                  Stumm-Symbol an. Sonst keine Aenderung.
--
-- Version: v-8.0 - Neues Export-Feld fuer Display-Apps (calca-Deck):
--                    throttlePercent  Drosselstellung 0..100 %, in jedem Loop
--                                     frisch; nil, solange kein Drosselgeber
--                                     zugewiesen ist
--                  calca-Deck zeigt damit die Drosselstellung neben dem
--                  Strombalken an. Keine Aenderung an der Verbrauchsrechnung,
--                  bestehende Export-Felder bleiben wie sie sind.
--
-- Version: v-7.9 - Drei neue Export-Felder fuer Display-Apps (calca-Deck):
--                    loadAtThrottle  Strom in A bei der aktuellen
--                                    Drosselstellung, auch bei gesichertem
--                                    Motor (was fliessen WUERDE)
--                    loadAtFull      Strom in A bei Vollgas (Stuetzpunkt 100%)
--                    driveOff        true = Motor gesichert
--                  getCurrentConsumption() hat dafuer den optionalen Parameter
--                  ignoreSafety. Alle bisherigen Aufrufe sind unveraendert,
--                  die Verbrauchsrechnung ebenfalls. Bestehende Export-Felder
--                  bleiben wie sie sind.
--
-- Version: v-7.8 - Vorschlag von Holger Ahmels: Vorbereitung auf die kommende
--                  Jeti-API. Die Export-Tabelle _G["calca-Elec_G"] wird ab
--                  Firmware 6.03 bzw. 6.05 zusaetzlich ueber declareGlobal()
--                  bereitgestellt - abgesichert durch einen type()-Test, damit
--                  eine Firmware, welche die Versionshuerde nimmt die Funktion
--                  aber nicht kennt, nicht auf nil aufruft. Auf aelteren
--                  Firmwares bleibt alles wie bisher. Keine funktionalen
--                  Aenderungen gegenueber v-7.7.
--
-- Version: v-7.7 - Robustheit der persistenten Daten (analog calca-Plus v-5.9):
--                  3) Alle pSave-Aufrufe laufen ueber pStore: jeder Zahlenwert
--                     wird auf einen 32-Bit-Integer gezwungen und der
--                     Rueckgabewert wird geprueft. Fehlgeschlagene Speicher-
--                     vorgaenge werden gemeldet statt still ignoriert.
--                  4) Typkorrektur - consumedCapacity und remainingPercent
--                     waren Floats (z.B. 1234.7 / 87.3) und liessen sich mit
--                     pSave gar nicht speichern. Neu als Zehntel-Integer unter
--                     "consumedCapX10" / "remainPctX10", mit Rueckfall auf die
--                     alten Schluessel. Plausibilitaetspruefung beim Laden.
--                  (Punkt 1 und 2 aus calca-Plus entfallen hier: calca-Elec hat
--                   weder ein initialSetupDone noch einen Tabellen-Migrations-
--                   zweig.)
--
-- Version: v-7.6 - Stromreduktion Flug neu dreistufig: Aus / Propeller / Impeller
--                  (bisher nur Aus/Ein). Propeller-Antriebe entlasten im Flug
--                  deutlich, Impeller kaum - mit einem einzigen Faktorsatz war
--                  immer einer der beiden falsch. Faktoren an calca-Plus v-5.8
--                  angeglichen. Altes Ein/Aus wird beim Laden auf Propeller
--                  migriert. Anzeige der aktiven Reduktion weiterhin gelbes "C".

-- ============================================================================
-- LOKALE VARIABLEN UND SPRACHUNTERSTÜTZUNG
-- ============================================================================

local trans11, lng

-- Read and set translations
local function setLanguage()
    lng = system.getLocale()
    local file = io.readall("Apps/calca-Elec/calca-Elec.jsn")
    local obj = json.decode(file)
    if(obj) then
        trans11 = obj[lng] or obj[obj.default]
    end
    -- v-7.8: Speicher sofort freigeben. "file" ist der komplette Dateistring
    -- (rund 25 kB), "obj" die dekodierte Tabelle mit ALLEN 8 Sprachen. Nach
    -- der Zuweisung wird nur noch die eine Sprache gebraucht, auf die trans11
    -- zeigt - der Rest ist Muell. Beide Locals muessen dafuer ausdruecklich
    -- geleert werden: solange sie im Stack-Frame stehen, sind die Objekte fuer
    -- den GC erreichbar und collectgarbage() liefe wirkungslos.
    file = nil
    obj = nil
    collectgarbage()
end

-- ============================================================================
-- APP-KENNUNG (v-8.1)
-- ----------------------------------------------------------------------------
-- Die Version stand bisher an vier Stellen: hier im Code UND hartkodiert in
-- den JSN-Strings formTitle / telemTitle / footerText (je 8 Sprachen = 24
-- Kopien). Beim Versionswechsel wurden die JSN-Strings vergessen und der
-- Sender zeigte weiter die alte Nummer an. Neu gibt es genau EINE Stelle -
-- die JSN enthaelt nur noch den uebersetzbaren Textteil.
-- ============================================================================

local APP_NAME    = "calca-Elec"
local APP_VERSION = "v-8.2"
local APP_TITLE   = APP_NAME .. " " .. APP_VERSION

-- ============================================================================
-- NEUE BETRIEBSMODUS-KONSTANTEN
-- ============================================================================

-- Betriebsmodus-Definitionen
-- ============================================================================
-- STUMMSCHALTUNG (v-7.7)
-- ----------------------------------------------------------------------------
-- Externe Display-Apps koennen die Alarme selbst erzeugen. Damit es keine
-- Doppelansagen gibt, laesst sich die akustische Ausgabe dieser App komplett
-- abschalten.
--
-- WICHTIG - Designentscheidung: "Stumm" ist BEWUSST kein eigener Betriebsmodus,
-- sondern ein zusaetzliches Flag. Wuerde man neue Werte in OPERATION_MODES
-- einfuegen, muesste jede der 13 Modusabfragen im Code angepasst werden und
-- alle gespeicherten Konfigurationen braeuchten eine Migration. Mit dem Flag
-- verhaelt sich "Normal Stumm" garantiert exakt wie "Normal".
-- Im Auswahlfeld erscheinen die Kombinationen trotzdem als eigene Eintraege.
-- ============================================================================

local silentAlarms = 0      -- 0 = Alarme aktiv, 1 = stumm

-- Alle Tonausgaben der App laufen ueber diese drei Wrapper.
-- Die globalen system.playX bleiben unangetastet - andere Apps auf dem
-- Sender duerfen davon nicht betroffen sein.
local snd = {}
snd.file = function(...)
    if silentAlarms == 0 then system.playFile(...) end
end
snd.number = function(...)
    if silentAlarms == 0 then system.playNumber(...) end
end
snd.beep = function(...)
    if silentAlarms == 0 then system.playBeep(...) end
end

-- Kleines durchgestrichenes Lautsprechersymbol, 15x15, rot hinterlegt.
-- Muss aus einer Anzeigefunktion heraus aufgerufen werden (lcd-Kontext).
local function drawMuteIcon(x, y)
    -- Roter Hintergrund
    lcd.setColor(200, 0, 0)
    lcd.drawFilledRectangle(x, y, 15, 15)
    
    -- Lautsprecher in Weiss: Korpus + Trichter
    lcd.setColor(255, 255, 255)
    lcd.drawFilledRectangle(x + 3, y + 6, 3, 4)
    for i = 0, 3 do
        lcd.drawFilledRectangle(x + 6 + i, y + 6 - i, 1, 4 + 2 * i)
    end
    
    -- Durchstreichung in Schwarz (auf Rot UND auf Weiss gut sichtbar)
    lcd.setColor(0, 0, 0)
    lcd.drawLine(x + 2, y + 12, x + 12, y + 2)
    lcd.drawLine(x + 3, y + 12, x + 12, y + 3)
end

local OPERATION_MODES = {
    NORMAL = 0,           -- Normal (Reset bei jedem Start)
    MULTIPLE_FLIGHTS = 1, -- Mehrere Flüge (kontinuierlich)
    DATA_IMPORT_PLUS = 2, -- Datenübernahme von calca-Plus
}

-- ============================================================================
-- KONFIGURIERBARE KONSTANTEN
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

-- Stromkorrektur für Stand vs. Flug
-- v-7.6: Modus 0=Aus, 1=Propeller, 2=Impeller (analog calca-Plus v-5.8).
-- Propeller-Antriebe entlasten im Flug deutlich (Fahrtwind entlastet die
-- Blätter), Impeller dagegen kaum. 'enabled' bleibt als abgeleitetes Flag
-- erhalten (steuert die Anzeige "C" im Telemetriefenster).
-- Faktoren bei 25 / 50 / 75 / 100 % Gas, identisch zu calca-Plus:
local CURRENT_CORRECTION = {
    enabled = false,                          -- abgeleitet: true wenn mode ~= 0
    mode = 0,                                 -- 0=Aus, 1=Propeller, 2=Impeller
    propFactors = {0.93, 0.90, 0.86, 0.83},   -- Propeller: moderate Entlastung
    impFactors  = {0.99, 0.98, 0.97, 0.95}    -- Impeller: geringe Entlastung
}

-- v-7.6: Reduktions-Modus setzen und abgeleitetes 'enabled'-Flag synchron halten
local function setReductionMode(m)
    if type(m) ~= "number" or m < 0 or m > 2 then m = 0 end
    CURRENT_CORRECTION.mode = m
    CURRENT_CORRECTION.enabled = (m ~= 0)
end

-- Prozentuale Korrektur aller Stromwerte (KUMULATIV)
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
local switchType = 1  -- 0 = Umschalter (2-Way), 1 = Momentschalter (Toggle)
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

-- Herkunft der Stromwerte: true = berechnet/Default, false = Benutzer/gemessen
local valueIsDefault = {
    idle = true,
    low = true,
    mid = true,
    high = true,
    full = true
}

local motorSwitchInput = nil
local capacityQueryInput = nil  -- Geber für Abfrage aktuelle Kapazität
local resetCapacityInput = nil
local operationMode = OPERATION_MODES.NORMAL  -- NEU: Betriebsmodus (Standard: Normal)
local mainAlarmPercent = 25  -- Hauptalarm bei x% Restkapazität (Standard: 25%)
local displayBgWhite = 0  -- Display Hintergrund: 0=Schwarz (Default), 1=Weiss

-- Akku-Umschaltung
local lastBatterySwitchState = false

-- Alarm-Status
local preAlarmPlayed = false  -- Vorwarnung bereits gespielt
local mainAlarmPlayed = false  -- Hauptalarm bereits gespielt
local fiftyPercentPlayed = false  -- 50%-Hinweis bereits gespielt

-- Telemetrie Variablen
local consumedCapacity = 0  -- mAh verbraucht
local remainingPercent = 100  -- Restkapazität in %
local actualCurrent = 0     -- v-7.6: aktuell fliessender Strom in A (Anzeigewert)

-- v-8.2: Werte fuer das eigene Telemetriefenster. Der Loop liest sie einmal pro
-- Durchlauf, die Anzeige liest nur noch.
--   throttle  Drosselstellung in %, nil = kein Geber oder kein Wert
--   secured   true = Motor gesichert, false = bereit, nil = kein Schalter
--             oder kein Wert
local shown = {throttle = nil, secured = nil}

-- Zeitberechnung für mAh-Verbrauch
local lastCalculationTime = 0

-- Reset-Funktion
local lastResetState = false
local lastCapacityQueryState = false

-- Timer für verzögertes form.reinit
local reinitTimer = 0
local reinitRequested = false

-- ============================================================================
-- FORWARD-DEKLARATIONEN
-- ============================================================================

local saveSettings
local updateGlobalData
local performDataImportFromPlus

-- ============================================================================
-- GLOBALE VARIABLE FÜR DATENAUSTAUSCH (ERWEITERT)
-- ============================================================================

-- Globale Variable für andere Programme (ERWEITERT)
_G["calca-Elec_G"] = {
    -- Basis-Daten
    batteryCapacity = 0,        -- Kapazität des aktuellen Akkus (mAh)
    batteryCapacity1 = 2000,    -- NEU: Akku 1 Kapazität
    batteryCapacity2 = 2000,    -- NEU: Akku 2 Kapazität
    currentBattery = 1,         -- NEU: Aktuell gewählter Akku (1 oder 2)
    batteryCells = 6,           -- NEU: Anzahl Akkuzellen (fest bei calca-Elec)
    remainingPercent = 100,     -- Restkapazität in %
    consumedCapacity = 0,       -- Verbrauchter Strom in mAh
    actualCurrent = 0.0,        -- v-7.6: aktuell fliessender Strom in A (Anzeigewert)
    loadAtThrottle = 0.0,       -- v-7.9: Strom in A bei aktueller Drosselstellung, auch wenn gesichert
    loadAtFull = 0.0,           -- v-7.9: Strom in A bei Vollgas
    driveOff = false,           -- v-7.9: true = Motor gesichert
    -- throttlePercent          -- v-8.0: Drosselstellung 0..100 %; nil (fehlt), solange kein Drosselgeber zugewiesen ist
    multipleFlights = false,    -- v-8.1: true im Betriebsmodus "Mehrere Fluege"
    silent = false,             -- v-8.1: true, wenn die Alarme stumm sind
    
    -- Alarm-Einstellungen
    mainAlarmPercent = 25,      -- Hauptalarm in %
    preAlarmPercent = 30,       -- Voralarm in %
    
    -- Stromverbrauchswerte
    currentValues = {
        idle = 0.5,             -- 0% Drossel (A)
        low = 8.0,              -- 25% Drossel (A)
        mid = 15.0,             -- 50% Drossel (A)
        high = 25.0,            -- 75% Drossel (A)
        full = 35.0             -- 100% Drossel (A)
    },
    
    -- NEU: Geber-Zuweisungen
    inputs = {
        throttleInput = nil,        -- Drosselgeber
        batterySwitch = nil,        -- Akku-Umschalter
        switchType = 1,             -- 0 = 2-Way, 1 = Toggle (Default: Toggle)
        motorSwitchInput = nil,     -- Motorsicherheitsschalter
        capacityQueryInput = nil,   -- Kapazitätsabfrage-Geber
        resetCapacityInput = nil    -- Reset-Geber
    },
    
    -- NEU: Korrektur-Einstellungen
    corrections = {
        currentCorrectionEnabled = false,    -- abgeleitet (Rückwärts-Kompatibilität)
        currentCorrectionMode = 0,           -- v-7.6: 0=Aus, 1=Propeller, 2=Impeller
        percentageCorrectionValue = 0        -- Prozentuale Korrektur (-10 bis +10)
    },
    
    -- Status berechnet/gemessen: {idle, low, mid, high, full}
    valueIsDefault = {true, true, true, true, true},
    
    -- NEU: Metadaten
    metadata = {
        -- v-7.6: Nur Startwert. updateGlobalData() traegt die App-Version
        -- (APP_VERSION) ein.
        version = APP_VERSION,
        programName = "calca-Elec",
        lastUpdate = 0,             -- system.getTimeCounter() beim letzten Update
        heartbeat = true            -- v-8.2: lastUpdate wird in jedem Loop aufgefrischt
    }
}

-- Holger >>>>>
-- Vorbereitung auf die kommende Jeti-API: ab Firmware 6.03 bzw. 6.05 wird die
-- Export-Tabelle zusaetzlich ueber declareGlobal() bereitgestellt.
-- Der type()-Test faengt Firmwares ab, welche die Versionshuerde nehmen, die
-- Funktion aber (noch) nicht kennen - ohne ihn gaebe es beim Laden einen
-- Aufruf auf nil und die App startet gar nicht erst.
if type(declareGlobal) == "function"
   and ((system.getVersion() == "6.03") or (system.getVersion() >= "6.05")) then
	declareGlobal("gCalcaElec", _G["calca-Elec_G"])
end
-- <<<<<

-- ============================================================================
-- ERWEITERTE DATENÜBERNAHME-FUNKTIONEN
-- ============================================================================

-- Daten aus calca-Plus importieren
local function importDataFromPlus()
    -- Sicherheitsprüfung: Prüfen ob calca-Plus überhaupt läuft
    if not _G["calca-Plus_G"] then
        return false, "calca-Plus ist nicht aktiv"
    end
    
    local sourceData = _G["calca-Plus_G"]
    
    -- Validitätsprüfung der Daten
    if not sourceData.batteryCapacity or sourceData.batteryCapacity <= 0 then
        return false, "Keine gültigen Daten verfügbar"
    end
    
    return true, sourceData  -- Erfolg + Daten zurückgeben für Vorschau
end


-- NEU: Sicherheitsabfrage mit Datenvorschau
local function showDataImportPreview(sourceData, sourceName)
    local cellInfo = ""
    if sourceData.batteryCells then
        cellInfo = string.format(" (%dS)", sourceData.batteryCells)
    end
    
    local previewText = string.format(
        "DATENÜBERNAHME VON %s\n\n" ..
        "Folgende Daten werden übernommen:\n\n" ..
        "• Akku %d: %d mAh%s\n" ..
        "• Verbrauch: %.0f mAh (%.0f%%)\n" ..
        "• Hauptalarm: %d%%\n" ..
        "• Stromwerte: %.1f/%.1f/%.1f/%.1f/%.1fA\n\n" ..
        "ACHTUNG: Alle eigenen Einstellungen\n" ..
        "werden überschrieben!\n\n" ..
        "Geber-Zuweisungen bleiben erhalten.",
        sourceName,
        sourceData.currentBattery or currentBattery,
        sourceData.batteryCapacity or 0,
        cellInfo,
        sourceData.consumedCapacity or 0,
        sourceData.remainingPercent or 100,
        sourceData.mainAlarmPercent or 25,
        (sourceData.currentValues and sourceData.currentValues.idle) or 0,
        (sourceData.currentValues and sourceData.currentValues.low) or 0,
        (sourceData.currentValues and sourceData.currentValues.mid) or 0,
        (sourceData.currentValues and sourceData.currentValues.high) or 0,
        (sourceData.currentValues and sourceData.currentValues.full) or 0
    )
    
    return previewText
end

-- Erweiterte Datenübernahme von calca-Plus durchführen
performDataImportFromPlus = function()
    local success, sourceDataOrMessage = importDataFromPlus()
    
    if not success then
        system.messageBox("Fehler: " .. sourceDataOrMessage, 3)
        operationMode = OPERATION_MODES.NORMAL
        saveSettings()
        return
    end
    
    local sourceData = sourceDataOrMessage
    
    -- SICHERHEITSABFRAGE mit Datenvorschau
    local previewText = showDataImportPreview(sourceData, "CALCA-PLUS")
    local result = form.question(
        "DATENÜBERNAHME BESTÄTIGEN?", 
        previewText,
        "Alle eigenen Daten werden überschrieben!",
        0, false, 1000  -- 5 Sekunden Zeit für Antwort
    )
    
    if result ~= 1 then  -- "Nein" oder Timeout
        system.messageBox("Datenübernahme abgebrochen", 2)
        operationMode = OPERATION_MODES.NORMAL
        saveSettings()
        return
    end
    
    -- Erweiterte Datenübernahme durchführen
    
    -- 1. Akkudaten übernehmen
    if sourceData.currentBattery then
        currentBattery = sourceData.currentBattery
    end
    
    if currentBattery == 1 then
        batteryCapacity1 = sourceData.batteryCapacity
    else
        batteryCapacity2 = sourceData.batteryCapacity
    end
    batteryCapacity = sourceData.batteryCapacity
    
    -- 2. Auch die ANDERE Akkukapazität übernehmen falls verfügbar
    if sourceData.batteryCapacity1 then
        batteryCapacity1 = sourceData.batteryCapacity1
    end
    if sourceData.batteryCapacity2 then
        batteryCapacity2 = sourceData.batteryCapacity2
    end
    
    -- 3. Verbrauchsdaten übernehmen
    if sourceData.consumedCapacity then
        consumedCapacity = sourceData.consumedCapacity
    end
    if sourceData.remainingPercent then
        remainingPercent = sourceData.remainingPercent
    end
    
    -- 4. Alarmeinstellungen übernehmen
    if sourceData.mainAlarmPercent then
        mainAlarmPercent = sourceData.mainAlarmPercent
    end
    
    -- 5. Stromverbrauchswerte übernehmen
    if sourceData.currentValues then
        currentValues.idle = sourceData.currentValues.idle or currentValues.idle
        currentValues.low = sourceData.currentValues.low or currentValues.low
        currentValues.mid = sourceData.currentValues.mid or currentValues.mid
        currentValues.high = sourceData.currentValues.high or currentValues.high
        currentValues.full = sourceData.currentValues.full or currentValues.full
        
        -- valueIsDefault-Status übernehmen (numerische Indices → benannte Keys)
        if sourceData.valueIsDefault then
            valueIsDefault.idle = sourceData.valueIsDefault[1] or false
            valueIsDefault.low  = sourceData.valueIsDefault[2] or false
            valueIsDefault.mid  = sourceData.valueIsDefault[3] or false
            valueIsDefault.high = sourceData.valueIsDefault[4] or false
            valueIsDefault.full = sourceData.valueIsDefault[5] or false
        else
            -- Ältere calca-Plus Version ohne valueIsDefault
            valueIsDefault.idle = false
            valueIsDefault.low = false
            valueIsDefault.mid = false
            valueIsDefault.high = false
            valueIsDefault.full = false
        end
    end
    
    -- 6. NEU: Geber-Zuweisungen übernehmen (nur falls im Ziel nicht gesetzt)
    if sourceData.inputs then
        if sourceData.inputs.throttleInput and not throttleInput then
            throttleInput = sourceData.inputs.throttleInput
        end
        if sourceData.inputs.batterySwitch and not batterySwitch then
            batterySwitch = sourceData.inputs.batterySwitch
        end
        -- switchType immer übernehmen wenn vorhanden
        if sourceData.inputs.switchType ~= nil then
            switchType = sourceData.inputs.switchType
        end
        if sourceData.inputs.motorSwitchInput and not motorSwitchInput then
            motorSwitchInput = sourceData.inputs.motorSwitchInput
        end
        if sourceData.inputs.capacityQueryInput and not capacityQueryInput then
            capacityQueryInput = sourceData.inputs.capacityQueryInput
        end
        if sourceData.inputs.resetCapacityInput and not resetCapacityInput then
            resetCapacityInput = sourceData.inputs.resetCapacityInput
        end
    end
    
    -- 7. NEU: Korrektur-Einstellungen übernehmen
    if sourceData.corrections then
        -- v-7.6: Bevorzugt den Modus (0/1/2); ältere calca-Plus-Versionen liefern
        -- nur das 0/1-Flag - dieses wird als Propeller interpretiert.
        local m = sourceData.corrections.currentCorrectionMode
        if type(m) == "number" and m >= 0 and m <= 2 then
            setReductionMode(m)
        elseif sourceData.corrections.currentCorrectionEnabled ~= nil then
            setReductionMode(sourceData.corrections.currentCorrectionEnabled and 1 or 0)
        end
        if sourceData.corrections.percentageCorrectionValue then
            PERCENTAGE_CORRECTION.value = sourceData.corrections.percentageCorrectionValue
        end
    end
    
    -- 8. Alarm-Status basierend auf neuen Daten setzen
    local preAlarmPercent = mainAlarmPercent + 5
    preAlarmPlayed = remainingPercent <= preAlarmPercent
    mainAlarmPlayed = remainingPercent <= mainAlarmPercent
    fiftyPercentPlayed = remainingPercent <= 50
    
    system.messageBox("Daten von calca-Plus erfolgreich übernommen!", 3)
    
    -- Zurück zu Normal-Modus
    operationMode = OPERATION_MODES.NORMAL
    saveSettings()
    
    -- Form neu laden für Update der Anzeige
    reinitTimer = system.getTimeCounter() + 500
    reinitRequested = true
end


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

-- Globale Variable aktualisieren (ERWEITERT)
updateGlobalData = function()
    -- Sichere Aktualisierung der globalen Variable
    if _G["calca-Elec_G"] then
        local globalData = _G["calca-Elec_G"]
        
        -- Basis-Daten aktualisieren
        globalData.batteryCapacity = batteryCapacity
        globalData.batteryCapacity1 = batteryCapacity1
        globalData.batteryCapacity2 = batteryCapacity2
        globalData.currentBattery = currentBattery
        globalData.batteryCells = 6  -- calca-Elec hat keine variable Zellanzahl
        globalData.remainingPercent = remainingPercent
        globalData.consumedCapacity = consumedCapacity
        globalData.actualCurrent = actualCurrent  -- v-7.6: Ist-Strom in A
        globalData.mainAlarmPercent = mainAlarmPercent
        globalData.preAlarmPercent = mainAlarmPercent + 5
        
        -- Stromverbrauchswerte aktualisieren
        globalData.currentValues.idle = currentValues.idle
        globalData.currentValues.low = currentValues.low
        globalData.currentValues.mid = currentValues.mid
        globalData.currentValues.high = currentValues.high
        globalData.currentValues.full = currentValues.full
        
        -- Geber-Zuweisungen aktualisieren
        globalData.inputs.throttleInput = throttleInput
        globalData.inputs.batterySwitch = batterySwitch
        globalData.inputs.switchType = switchType
        globalData.inputs.motorSwitchInput = motorSwitchInput
        globalData.inputs.capacityQueryInput = capacityQueryInput
        globalData.inputs.resetCapacityInput = resetCapacityInput
        
        -- Korrektur-Einstellungen aktualisieren
        globalData.corrections.currentCorrectionEnabled = CURRENT_CORRECTION.enabled
        globalData.corrections.currentCorrectionMode = CURRENT_CORRECTION.mode  -- v-7.6
        globalData.corrections.percentageCorrectionValue = PERCENTAGE_CORRECTION.value
        
        -- Status berechnet/gemessen aktualisieren (numerische Indices für Kompatibilität)
        globalData.valueIsDefault[1] = valueIsDefault.idle
        globalData.valueIsDefault[2] = valueIsDefault.low
        globalData.valueIsDefault[3] = valueIsDefault.mid
        globalData.valueIsDefault[4] = valueIsDefault.high
        globalData.valueIsDefault[5] = valueIsDefault.full
        
        -- Metadaten aktualisieren
        -- v-7.6: echte App-Version aus der Sprachtabelle uebernehmen
        globalData.metadata.version = APP_VERSION
        globalData.metadata.lastUpdate = system.getTimeCounter()
    end
end

-- ============================================================================
-- ROBUSTES SPEICHERN (v-7.7)
-- ----------------------------------------------------------------------------
-- Die Jeti-API serialisiert NUR Integer, Strings und SwitchItems. Ein Float
-- (z.B. consumedCapacity = 1234.7) ist nicht darstellbar - pSave liefert dann
-- nil und der Parameter wird nicht geschrieben. Das fiel bisher nicht auf,
-- weil der Rueckgabewert nirgends geprueft wurde.
-- pStore erzwingt Integer und meldet Fehlschlaege.
-- ============================================================================

local pStore = {}
pStore.failed    = false
pStore.failedKey = nil
pStore.warned    = false

-- Erzwingt einen gueltigen 32-Bit-Integer (Jeti: lua_Integer = 4 Byte)
pStore.toInt = function(v, default)
    default = default or 0
    if type(v) == "boolean" then return v and 1 or 0 end
    if type(v) ~= "number" then return default end
    
    -- KRITISCH: Ist der Wert bereits ein Integer, unveraendert durchreichen.
    -- Der Sender rechnet mit 32-Bit-Zahlen (lua_Number = 4 Byte, also einfache
    -- Genauigkeit). Ein "v + 0.5" wandelt den Integer in einen float32 und
    -- verliert ab 2^24 (16'777'216) Stellen. Sensor-IDs liegen weit darueber
    -- (z.B. 57'873'221'509'796) - sie wurden dadurch verfaelscht und die
    -- Sensorzuordnung ging bei jedem Neustart verloren.
    -- Ebenso darf die Begrenzung unten Sensor-IDs nicht abschneiden.
    if math.type(v) == "integer" then return v end
    if v ~= v then return default end                       -- NaN
    if v >  2000000000 then return  2000000000 end
    if v < -2000000000 then return -2000000000 end
    return math.floor(v + 0.5)
end

-- Speichert unveraendert (SwitchItems, Strings) und prueft den Rueckgabewert
pStore.save = function(key, value)
    local ok = system.pSave(key, value)
    if ok == nil and value ~= nil then
        pStore.failed = true
        pStore.failedKey = key
    end
    return ok
end

-- Speichert einen Zahlenwert garantiert als Integer
pStore.saveInt = function(key, value)
    return pStore.save(key, pStore.toInt(value))
end

-- Einstellungen speichern
saveSettings = function()
    pStore.saveInt("batteryCapacity1", batteryCapacity1)
    pStore.saveInt("batteryCapacity2", batteryCapacity2)
    pStore.save("batterySwitch", batterySwitch)
    pStore.saveInt("switchType", switchType)
    pStore.saveInt("currentBattery", currentBattery)
    pStore.save("throttleInput", throttleInput)
    pStore.save("motorSwitchInput", motorSwitchInput)
    pStore.save("capacityQueryInput", capacityQueryInput)
    pStore.save("resetCapacityInput", resetCapacityInput)
    pStore.saveInt("operationMode", operationMode)  -- NEU: Betriebsmodus speichern
    pStore.saveInt("mainAlarmPercent", mainAlarmPercent)
    pStore.saveInt("displayBgWhite", displayBgWhite)
    pStore.saveInt("silentAlarms", silentAlarms)   -- v-7.7
    
    -- Stromkorrektur speichern (v-7.6: Modus 0/1/2)
    pStore.saveInt("currentReductionMode", CURRENT_CORRECTION.mode)
    
    -- Prozentuale Korrektur speichern
    pStore.saveInt("percentageCorrectionValue", PERCENTAGE_CORRECTION.value)
    
    -- Stromwerte speichern
    pStore.saveInt("currentIdle", currentValues.idle * 100)
    pStore.saveInt("currentLow", currentValues.low * 10)
    pStore.saveInt("currentMid", currentValues.mid * 10)
    pStore.saveInt("currentHigh", currentValues.high * 10)
    pStore.saveInt("currentFull", currentValues.full * 10)
       
    -- Flags speichern
    pStore.saveInt("isFirstRun", isFirstRun and 1 or 0)
    pStore.saveInt("defaultsCalculated", defaultsCalculated and 1 or 0)
    
    -- Default-Herkunft als Bitmask speichern (1=idle, 2=low, 4=mid, 8=high, 16=full)
    local defaultBits = 0
    if valueIsDefault.idle then defaultBits = defaultBits + 1 end
    if valueIsDefault.low  then defaultBits = defaultBits + 2 end
    if valueIsDefault.mid  then defaultBits = defaultBits + 4 end
    if valueIsDefault.high then defaultBits = defaultBits + 8 end
    if valueIsDefault.full then defaultBits = defaultBits + 16 end
    pStore.saveInt("defaultBits", defaultBits)
    
    -- NEU: Nur bei Modus "Mehrere Flüge" Verbrauch speichern
    -- v-7.7: consumedCapacity und remainingPercent sind Floats (z.B. 1234.7 /
    -- 87.3) und liessen sich mit pSave gar nicht speichern. Jetzt als
    -- Zehntel-Integer unter neuen Schluesseln.
    if operationMode == OPERATION_MODES.MULTIPLE_FLIGHTS then
        pStore.saveInt("consumedCapX10", consumedCapacity * 10)
        pStore.saveInt("remainPctX10", remainingPercent * 10)
    end
    
    -- v-7.7: Fehlgeschlagenes pSave einmalig melden statt still zu ignorieren
    if pStore.failed and not pStore.warned then
        pStore.warned = true
        system.messageBox((trans11 and trans11.msgSaveFailed or "Speicherfehler")
                          .. " " .. tostring(pStore.failedKey), 5)
    end
    
    updateGlobalData()
end

-- KUMULATIVE prozentuale Korrektur auf alle Stromwerte anwenden
local function applyPercentageCorrection(correctionPercent)
    if correctionPercent == 0 then
        return  -- Keine Korrektur nötig
    end
    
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
    
    -- Korrigierte Werte als Benutzerwerte markieren
    valueIsDefault.idle = false
    valueIsDefault.low = false
    valueIsDefault.mid = false
    valueIsDefault.high = false
    valueIsDefault.full = false
    
    -- Korrekturwert zurücksetzen auf 0, da bereits angewendet
    PERCENTAGE_CORRECTION.value = 0
    
    -- Sofort speichern
    saveSettings()
    
    -- Timer für verzögertes form.reinit setzen
    reinitTimer = system.getTimeCounter() + 200  -- 200ms Verzögerung
    reinitRequested = true
end

-- Stromkorrektur anwenden basierend auf Throttle-Position
local function applyCurrentCorrection(baseCurrent, throttlePercent)
    if not CURRENT_CORRECTION.enabled then
        return baseCurrent
    end
    
    -- Korrektur nur für Motor-Verbrauch, nicht für Idle
    if baseCurrent <= currentValues.idle then
        return baseCurrent
    end
    
    -- v-7.6: Faktorsatz je nach Antriebsart
    local factors = (CURRENT_CORRECTION.mode == 2)
        and CURRENT_CORRECTION.impFactors
        or  CURRENT_CORRECTION.propFactors
    
    -- Korrektur basierend auf Throttle-Position (1=25%, 2=50%, 3=75%, 4=100%)
    local correctionFactor
    if throttlePercent <= 25 then
        correctionFactor = factors[1]
    elseif throttlePercent <= 50 then
        correctionFactor = factors[2]
    elseif throttlePercent <= 75 then
        correctionFactor = factors[3]
    else
        correctionFactor = factors[4]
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
    switchType = system.pLoad("switchType", 1)  -- 0 = 2-Way, 1 = Toggle
    
    -- v-7.7: Plausibilitaet - beschaedigte/fehlende Werte auf Default setzen
    if type(batteryCapacity1) ~= "number" or batteryCapacity1 < 100
       or batteryCapacity1 > 20000 then batteryCapacity1 = 2000 end
    if type(batteryCapacity2) ~= "number" or batteryCapacity2 < 100
       or batteryCapacity2 > 20000 then batteryCapacity2 = 2000 end
    if switchType ~= 0 and switchType ~= 1 then switchType = 1 end
    
    -- Bei 2-Way Switch: Position beim Start bestimmt den Akku
    -- Bei Toggle Switch: Gespeicherter Wert wird verwendet
    if switchType == 0 and batterySwitch ~= nil then
        -- 2-Way: Schalter-Position auslesen
        local switchState = system.getInputsVal(batterySwitch)
        if switchState ~= nil then
            if switchState > 0 then
                currentBattery = 2
            else
                currentBattery = 1
            end
        else
            currentBattery = system.pLoad("currentBattery", 1)
        end
    else
        -- Toggle: Gespeicherten Wert laden
        currentBattery = system.pLoad("currentBattery", 1)
    end
    
    throttleInput = system.pLoad("throttleInput", nil)
    motorSwitchInput = system.pLoad("motorSwitchInput", nil)
    capacityQueryInput = system.pLoad("capacityQueryInput", nil)
    resetCapacityInput = system.pLoad("resetCapacityInput", nil)
    operationMode = system.pLoad("operationMode", OPERATION_MODES.NORMAL)  -- NEU: Betriebsmodus laden
    mainAlarmPercent = system.pLoad("mainAlarmPercent", 25)
    displayBgWhite = system.pLoad("displayBgWhite", 0)
    -- v-7.7: Stummschaltung
    silentAlarms = system.pLoad("silentAlarms", 0)
    if silentAlarms ~= 0 and silentAlarms ~= 1 then silentAlarms = 0 end
    
    -- Stromkorrektur laden (v-7.6). Migration vom alten 0/1-Flag: Ein -> Propeller
    local loadedRedMode = system.pLoad("currentReductionMode", nil)
    if loadedRedMode == nil then
        loadedRedMode = (system.pLoad("currentCorrectionEnabled", 1) == 1) and 1 or 0
    end
    setReductionMode(loadedRedMode)
    
    -- Prozentuale Korrektur laden
    PERCENTAGE_CORRECTION.value = system.pLoad("percentageCorrectionValue", 0)
    
    -- Aktuelle Kapazität basierend auf ausgewähltem Akku setzen
    updateCurrentBatteryCapacity()
    
    -- Flags laden
    isFirstRun = (system.pLoad("isFirstRun", 1) == 1)
    defaultsCalculated = (system.pLoad("defaultsCalculated", 0) == 1)
    
    -- Default-Herkunft aus Bitmask laden (31 = alle Default)
    local defaultBits = system.pLoad("defaultBits", 31)
    -- v-7.7: Absicherung gegen beschaedigte/fehlende Bitmaske
    if type(defaultBits) ~= "number" or defaultBits < 0 or defaultBits > 31 then
        defaultBits = 31
    end
    defaultBits = math.floor(defaultBits)
    valueIsDefault.idle = (defaultBits % 2) >= 1
    valueIsDefault.low  = (math.floor(defaultBits / 2) % 2) >= 1
    valueIsDefault.mid  = (math.floor(defaultBits / 4) % 2) >= 1
    valueIsDefault.high = (math.floor(defaultBits / 8) % 2) >= 1
    valueIsDefault.full = (math.floor(defaultBits / 16) % 2) >= 1
    
    -- Stromwerte laden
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
        
        -- Alle Werte als Default markieren
        valueIsDefault.idle = true
        valueIsDefault.low = true
        valueIsDefault.mid = true
        valueIsDefault.high = true
        valueIsDefault.full = true
        
        defaultsCalculated = true
        isFirstRun = false
        
        -- Sofort speichern
        saveSettings()
    end
    
    -- MIGRATION: Alte continuousMode Variable in neuen operationMode konvertieren
    local oldContinuousMode = system.pLoad("continuousMode", -1)
    if oldContinuousMode ~= -1 then
        -- Alte Einstellung gefunden - konvertieren
        if oldContinuousMode == 1 then
            operationMode = OPERATION_MODES.MULTIPLE_FLIGHTS
        else
            operationMode = OPERATION_MODES.NORMAL
        end
        -- Alte Variable löschen
        system.pSave("continuousMode", nil)
        -- Neue Variable speichern
        pStore.saveInt("operationMode", operationMode)
    end
    
    -- NEU: Import-Modus zurücksetzen beim Laden
    if operationMode == OPERATION_MODES.DATA_IMPORT_PLUS then
        operationMode = OPERATION_MODES.NORMAL
        pStore.saveInt("operationMode", operationMode)
    end
    
    -- NEU: Verbrauch und Restkapazität laden basierend auf Betriebsmodus
    if operationMode == OPERATION_MODES.MULTIPLE_FLIGHTS then
        -- Mehrere Flüge: Gespeicherte Werte laden
        -- v-7.7: neue Zehntel-Integer-Schluessel, mit Rueckfall auf die alten
        local consX10 = system.pLoad("consumedCapX10", nil)
        local remX10  = system.pLoad("remainPctX10", nil)
        if consX10 ~= nil then
            consumedCapacity = consX10 / 10.0
        else
            consumedCapacity = system.pLoad("consumedCapacity", 0)
            system.pSave("consumedCapacity", nil)   -- alten Schluessel aufraeumen
        end
        if remX10 ~= nil then
            remainingPercent = remX10 / 10.0
        else
            remainingPercent = system.pLoad("remainingPercent", 100)
            system.pSave("remainingPercent", nil)
        end
        -- Plausibilitaet
        if type(consumedCapacity) ~= "number" or consumedCapacity < 0 then consumedCapacity = 0 end
        if type(remainingPercent) ~= "number" or remainingPercent < 0
           or remainingPercent > 100 then remainingPercent = 100 end
    else
        -- Normal: Immer bei 100% / 0mAh starten
        consumedCapacity = 0
        remainingPercent = 100
    end
    
    updateGlobalData()
end

-- Hilfsfunktion: Aktuellen Stromverbrauch berechnen mit linearer Interpolation
-- v-7.9: ignoreSafety = true liefert den Strom der aktuellen Drosselstellung
-- auch bei gesichertem Motor (nur fuer die Anzeige in calca-Deck). Ohne
-- Parameter verhaelt sich die Funktion wie bisher.
local function getCurrentConsumption(ignoreSafety)
    -- Drosselwert auslesen (falls verfügbar)
    if throttleInput == nil then
        return 0.0
    end
    
    local throttleValue = system.getInputsVal(throttleInput)
    if throttleValue == nil then
        return 0.0
    end
    
    -- Motorsicherheitsschalter prüfen
    if not ignoreSafety and motorSwitchInput ~= nil then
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
        local factor = throttlePercent / 25
        baseCurrent = currentValues.idle + (currentValues.low - currentValues.idle) * factor
    elseif throttlePercent <= 50 then
        local factor = (throttlePercent - 25) / 25
        baseCurrent = currentValues.low + (currentValues.mid - currentValues.low) * factor
    elseif throttlePercent <= 75 then
        local factor = (throttlePercent - 50) / 25
        baseCurrent = currentValues.mid + (currentValues.high - currentValues.mid) * factor
    elseif throttlePercent <= 100 then
        local factor = (throttlePercent - 75) / 25
        baseCurrent = currentValues.high + (currentValues.full - currentValues.high) * factor
    else
        baseCurrent = currentValues.full
    end
    
    -- Stromkorrektur für Stand vs. Flug anwenden
    baseCurrent = applyCurrentCorrection(baseCurrent, throttlePercent)
    
    -- Spannungskorrektur: Motor verbraucht weniger Strom bei niedrigerer Spannung
    if VOLTAGE_CORRECTION.enabled then
        -- Nur bei Motorlast (nicht bei Idle) anwenden
        if baseCurrent > currentValues.idle then
            local voltageReductionFactor = 1.0
            local voltagePercent = remainingPercent / 100.0
            local minReduction = math.max(voltagePercent, VOLTAGE_CORRECTION.minVoltage)
            
            voltageReductionFactor = VOLTAGE_CORRECTION.factor + (1.0 - VOLTAGE_CORRECTION.factor) * minReduction
            voltageReductionFactor = math.max(voltageReductionFactor, 1.0 - VOLTAGE_CORRECTION.maxCorrection)
            
            local motorCurrent = baseCurrent - currentValues.idle
            baseCurrent = currentValues.idle + (motorCurrent * voltageReductionFactor)
        end
    end
    
    return baseCurrent
end

-- ============================================================================
-- TELEMETRIE-ANZEIGE
-- ============================================================================

-- Telemetrie-Anzeige (kompatibel mit allen Jeti Sendern)
local function printTelemetry(width, height)
    -- Hintergrund zeichnen
    if displayBgWhite == 1 then
        lcd.setColor(255, 255, 255)
    else
        lcd.setColor(0, 0, 0)
    end
    lcd.drawFilledRectangle(0, 0, width - 1, height - 1)
    
    -- Standard Textfarbe
    local textColor = displayBgWhite == 1 and {0, 0, 0} or {255, 255, 255}
    
    -- Linie 1: Restkapazität in % (maximale Grösse)
    local percentColor = textColor  -- Standard-Textfarbe
    if lcd.setColor then
        local preAlarmPercent = mainAlarmPercent + 5  -- 5% vor Hauptalarm
        
        if remainingPercent > preAlarmPercent then
            percentColor = displayBgWhite == 1 and {0, 140, 0} or {0, 255, 0}
        elseif remainingPercent > mainAlarmPercent then
            percentColor = displayBgWhite == 1 and {200, 140, 0} or {255, 255, 0}
        else
            percentColor = displayBgWhite == 1 and {200, 0, 0} or {255, 0, 0}
        end
    end
    lcd.setColor(percentColor[1], percentColor[2], percentColor[3])
    lcd.drawText(5, -3, string.format("%.0f%%", remainingPercent), FONT_MAXI)
    
    -- Oben rechts: Verbrauchter Strom in mAh
    lcd.setColor(textColor[1], textColor[2], textColor[3])
    lcd.drawText(width - 60, 2, string.format("%.0f %s", consumedCapacity, trans11.telemetryBattery), FONT_MINI)
    
    -- Linie 2: Akkukapazität mit Betriebsmodus-Anzeige
    lcd.setColor(textColor[1], textColor[2], textColor[3])
    local batteryName = trans11.bat .. currentBattery
    lcd.drawText(5, 32, string.format("%s: %d %s", batteryName, batteryCapacity, trans11.telemetryBattery), FONT_NORMAL)
	
	if operationMode == OPERATION_MODES.MULTIPLE_FLIGHTS then
        local mColor = displayBgWhite == 1 and {180, 120, 0} or {255, 255, 0}
        lcd.setColor(mColor[1], mColor[2], mColor[3])
        lcd.drawText(width - 10, 36, "M", FONT_MINI)  -- "M" für Multiple Flights
    end
    
    -- Linie 3: Drosselstellung
    lcd.setColor(textColor[1], textColor[2], textColor[3])
    if throttleInput ~= nil then
        -- v-8.2: Wert aus dem Loop (shown.throttle)
        if shown.throttle ~= nil then
            lcd.drawText(5, 49, string.format("%s %.0f%%", trans11.telemetryThrottle, shown.throttle), FONT_NORMAL)
        else
            lcd.drawText(5, 49, trans11.telemetryThrottleNA, FONT_NORMAL)
        end
    else
        lcd.drawText(5, 49, trans11.telemetryThrottleNotAssigned, FONT_NORMAL)
    end
    
    -- Aktueller Stromverbrauch
    lcd.setColor(textColor[1], textColor[2], textColor[3])
    -- v-8.2: Wert aus dem Loop (actualCurrent)
    lcd.drawText(width - 60, 14, string.format("%.1fA", actualCurrent), FONT_NORMAL)
    
    -- Stromkorrektur-Anzeige
    if CURRENT_CORRECTION.enabled then
        local cColor = displayBgWhite == 1 and {180, 120, 0} or {255, 255, 0}
        lcd.setColor(cColor[1], cColor[2], cColor[3])
        lcd.drawText(width - 10, 19, "C", FONT_MINI)  -- "C" für Correction
    end
    
    -- Fortschrittsbalken nur bei grösseren Displays (DS-24 II)
    if height > 70 then
        local barWidth = width - 20
        local barHeight = 8
        local barX = 10
        local barY = height - 45
        
        -- Balken Rahmen
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        lcd.drawRectangle(barX, barY, barWidth, barHeight)
        
        -- Balken Füllung mit Farbcodierung
        local fillWidth = math.floor((barWidth - 2) * remainingPercent / 100)
        if fillWidth > 0 then
            lcd.setColor(percentColor[1], percentColor[2], percentColor[3])
            lcd.drawFilledRectangle(barX + 1, barY + 1, fillWidth, barHeight - 2)
        end
        
        -- Version unten rechts
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        lcd.drawText(width - 50, height - 12, APP_VERSION, FONT_MINI)
    end
    
    -- Motorsicherheitsschalter-Anzeige
    if motorSwitchInput ~= nil then
        -- v-8.2: Zustand aus dem Loop (shown.secured)
        if shown.secured ~= nil then
            local switchSafe = shown.secured  -- Safe wenn positiv
            local switchText = switchSafe and "S" or "R"
            local msBgColor = switchSafe and {255, 0, 0} or {0, 255, 0}
            
            -- Hintergrund für Schalter-Anzeige
            lcd.setColor(msBgColor[1], msBgColor[2], msBgColor[3])
            lcd.drawFilledRectangle(width - 20, 51, 15, 15)
            
            -- Invertierter Text (schwarz auf farbigem Hintergrund)
            lcd.setColor(0, 0, 0)
            lcd.drawText(width - 17, 49, switchText, FONT_BOLD)
        end
    end
    
    -- v-7.7: Stummschaltung - rechter Rand auf Hoehe der Drosselanzeige (y=49).
    -- Dort sitzt bei zugewiesenem Motorsicherheitsschalter dessen Flag
    -- (width-20, 51). In dem Fall rueckt das Symbol eine Position nach links,
    -- damit sich beide nicht ueberdecken.
    if silentAlarms == 1 then
        local iconX = width - 17
        if motorSwitchInput ~= nil then iconX = width - 38 end
        drawMuteIcon(iconX, 49)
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
        
        -- Betriebsmodus (nur sichtbar wenn Drosselgeber gesetzt)
        if throttleInput ~= nil then
            -- NEU: Betriebsmodus mit DREI Optionen
            form.addRow(2)
            form.addLabel({label=trans11.operationMode, width=220})
            -- v-7.7: Jeder Eintrag ist ein Paar {Betriebsmodus, Stumm}.
            -- Die Enum-Werte bleiben dadurch unveraendert.
            local modeOrder = {
                {OPERATION_MODES.NORMAL,           0},
                {OPERATION_MODES.NORMAL,           1},
                {OPERATION_MODES.MULTIPLE_FLIGHTS, 0},
                {OPERATION_MODES.MULTIPLE_FLIGHTS, 1},
                {OPERATION_MODES.DATA_IMPORT_PLUS, 0}
            }
            local selectedIndex = 1
            for i, m in ipairs(modeOrder) do
                if m[1] == operationMode and m[2] == silentAlarms then
                    selectedIndex = i
                    break
                end
            end
            
            form.addSelectbox({
                trans11.modeNormal, 
                trans11.modeNormalSilent,
                trans11.modeMultiple, 
                trans11.modeMultipleSilent,
                trans11.modeDataImportPlus
            }, selectedIndex, true,
                function(value) 
                    local entry = modeOrder[value]
                    if entry == nil then return end
                    local newMode   = entry[1]
                    local newSilent = entry[2]
                    
                    -- v-7.7: Stummschaltung ausdruecklich bestaetigen lassen.
                    -- Ohne "Ja" springt die Auswahl auf den vorherigen Stand
                    -- zurueck (form.reinit zeichnet das Feld neu).
                    if newSilent == 1 and silentAlarms == 0 then
                        local answer = form.question(
                            trans11.silentWarnTitle,
                            trans11.silentWarnLine1,
                            trans11.silentWarnLine2,
                            0, false, 0
                        )
                        if answer ~= 1 then
                            form.reinit(1)
                            return
                        end
                    end
                    
                    silentAlarms = newSilent
                    
                    -- Spezialbehandlung für Datenübernahme von calca-Plus
                    if newMode == OPERATION_MODES.DATA_IMPORT_PLUS then
                        operationMode = newMode
                        performDataImportFromPlus()
                        return
                    end
                    
                    local modeChanged = (operationMode ~= newMode)
                    operationMode = newMode
                    
                    -- Bei Umschaltung von "Mehrere Flüge" auf "Normal": Reset durchführen
                    if modeChanged and operationMode == OPERATION_MODES.NORMAL then
                        consumedCapacity = 0
                        remainingPercent = 100
                        preAlarmPlayed = false
                        mainAlarmPlayed = false
                        fiftyPercentPlayed = false
                    end
                    
                    saveSettings()
                    form.reinit(1)   -- Auswahlfeld auf den neuen Stand bringen
                end)
            
            -- Hinweis für Betriebsmodus
            form.addRow(1)
            form.addLabel({label=trans11.operationModeHint, font=FONT_MINI})
            
        end
        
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
        
        -- 4. Schalter Typ (nur sichtbar wenn batterySwitch gesetzt ist)
        if batterySwitch ~= nil then
            form.addRow(2)
            form.addLabel({label=trans11.switchType, width=180})
            form.addSelectbox({trans11.switchType2Way, trans11.switchTypeToggle}, switchType + 1, true,
                function(value) 
                    switchType = value - 1
                    saveSettings() 
                end)
        end
        
        -- 5. Drosselgeber - ZULETZT
        form.addRow(2)
        form.addLabel({label=trans11.throttleInput, width=220})
        form.addInputbox(throttleInput, true, 
            function(value) 
                local oldThrottleInput = throttleInput
                throttleInput = value
                pStore.save("throttleInput", throttleInput)
                
                -- Automatische Berechnung wenn zum ersten Mal ein Drosselgeber gesetzt wird
                if oldThrottleInput == nil and throttleInput ~= nil then
                    local smartDefaults = calculateSmartDefaults(batteryCapacity)
                    
                    currentValues.idle = smartDefaults.idle
                    currentValues.low = smartDefaults.low
                    currentValues.mid = smartDefaults.mid
                    currentValues.high = smartDefaults.high
                    currentValues.full = smartDefaults.full
                    
                    -- Alle Werte als Default markieren
                    valueIsDefault.idle = true
                    valueIsDefault.low = true
                    valueIsDefault.mid = true
                    valueIsDefault.high = true
                    valueIsDefault.full = true
                    
                    defaultsCalculated = true
                    saveSettings()
                    form.reinit(1)
                elseif throttleInput ~= nil then
                    form.reinit(1)
                end
                
                saveSettings()
            end)
        
        -- 5. Wichtiger Hinweis für Proportional-Modus - NACH dem Drosselgeber
        form.addRow(1)
        form.addLabel({label=trans11.importantHint, font=FONT_BOLD})
        
        -- Nur die erweiterten Bereiche zeigen wenn throttleInput gesetzt ist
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
                    
                    -- Alle Werte als Default markieren
                    valueIsDefault.idle = true
                    valueIsDefault.low = true
                    valueIsDefault.mid = true
                    valueIsDefault.high = true
                    valueIsDefault.full = true
                    
                    defaultsCalculated = true
                    saveSettings()
                    
                    system.messageBox(trans11.calcSuccess, 3)
                    form.reinit(1)
                end
            end, {label=trans11.calcButton, font=FONT_NORMAL, alignRight=true})
            
            -- Hinweis für neue Standardwerte
            form.addRow(1)
            form.addLabel({label=trans11.recalcHint, font=FONT_MINI})
            
            -- Angleichen: Alle gemessenen Werte als Stützpunkte verwenden
            local hasMeasuredRef = not valueIsDefault.full or not valueIsDefault.high 
                or not valueIsDefault.mid or not valueIsDefault.low
            local hasDefaultValues = valueIsDefault.idle or valueIsDefault.low 
                or valueIsDefault.mid or valueIsDefault.high or valueIsDefault.full
            
            if hasMeasuredRef and hasDefaultValues then
                -- Referenz-String für Dialog aufbauen
                local refParts = {}
                if not valueIsDefault.idle then refParts[#refParts+1] = "0%" end
                if not valueIsDefault.low  then refParts[#refParts+1] = "25%" end
                if not valueIsDefault.mid  then refParts[#refParts+1] = "50%" end
                if not valueIsDefault.high then refParts[#refParts+1] = "75%" end
                if not valueIsDefault.full then refParts[#refParts+1] = "100%" end
                local refStr = trans11.streamlineBased .. table.concat(refParts, ", ")
                
                form.addRow(2)
                form.addLabel({label=trans11.streamlineCalc, width=220})
                form.addLink(function()
                    local result = form.question(
                        trans11.streamlineQuestion, 
                        refStr,
                        trans11.streamlineOverwrite, 
                        0, false, 1000)
                    
                    if result == 1 then
                        -- Stützpunkte-Tabelle (geordnet nach Drosselstellung)
                        local points = {
                            {throttle=0,   factor=CURRENT_FACTORS.idle,       key="idle", val=currentValues.idle, def=valueIsDefault.idle},
                            {throttle=25,  factor=CURRENT_FACTORS.throttle25, key="low",  val=currentValues.low,  def=valueIsDefault.low},
                            {throttle=50,  factor=CURRENT_FACTORS.throttle50, key="mid",  val=currentValues.mid,  def=valueIsDefault.mid},
                            {throttle=75,  factor=CURRENT_FACTORS.throttle75, key="high", val=currentValues.high, def=valueIsDefault.high},
                            {throttle=100, factor=1.0,                        key="full", val=currentValues.full, def=valueIsDefault.full},
                        }
                        
                        -- Gemessene Punkte sammeln (nur throttle > 0 für Potenzgesetz)
                        local measured = {}
                        for _, p in ipairs(points) do
                            if not p.def and p.throttle > 0 then
                                measured[#measured+1] = {throttle=p.throttle, factor=p.factor, val=p.val}
                            end
                        end
                        
                        -- Jeden Default-Wert ableiten
                        for _, p in ipairs(points) do
                            if p.def then
                                local newVal
                                
                                if p.throttle == 0 then
                                    -- Idle: Factor-Verhältnis vom nächsten Messwert
                                    if measured[1] then
                                        newVal = (measured[1].val / measured[1].factor) * p.factor
                                    end
                                else
                                    -- Nächste Messwert-Nachbarn suchen
                                    local lower, upper
                                    for _, m in ipairs(measured) do
                                        if m.throttle <= p.throttle then
                                            if not lower or m.throttle > lower.throttle then lower = m end
                                        end
                                        if m.throttle >= p.throttle then
                                            if not upper or m.throttle < upper.throttle then upper = m end
                                        end
                                    end
                                    
                                    if lower and upper and lower.throttle ~= upper.throttle 
                                       and lower.val > 0 and upper.val > 0 then
                                        -- Potenzgesetz-Interpolation: val = a * throttle^n
                                        -- Folgt der Regler-Charakteristik (nicht linear!)
                                        local n = math.log(upper.val / lower.val) / 
                                                  math.log(upper.throttle / lower.throttle)
                                        newVal = lower.val * (p.throttle / lower.throttle) ^ n
                                    elseif lower or upper then
                                        -- Nur ein Nachbar: Factor-basierte Extrapolation
                                        local ref = lower or upper
                                        newVal = (ref.val / ref.factor) * p.factor
                                    end
                                end
                                
                                if newVal then
                                    currentValues[p.key] = newVal
                                end
                            end
                        end
                        -- valueIsDefault bleibt unverändert: gemessene = false, abgeleitete = true
                        
                        saveSettings()
                        system.messageBox(trans11.streamlineSuccess, 3)
                        form.reinit(1)
                    end
                end, {label=trans11.streamlineButton, font=FONT_NORMAL, alignRight=true})
                
                -- Hinweis für Angleichen
                form.addRow(1)
                form.addLabel({label=trans11.streamlineHint, font=FONT_MINI})
            end
            
            -- Stromkorrektur für Stand vs. Flug
            form.addRow(2)
            form.addLabel({label=trans11.currentCorrection, width=220})
            -- v-7.6: Aus / Ein Propeller / Ein Impeller (Index 1/2/3 -> Modus 0/1/2)
            form.addSelectbox(
                {trans11.off, trans11.onPropeller, trans11.onImpeller},
                CURRENT_CORRECTION.mode + 1, true,
                function(value)
                    setReductionMode(value - 1)
                    saveSettings()
                end)
            
            -- Hinweis für Stromkorrektur
            form.addRow(1)
            form.addLabel({label=trans11.correctionHint, font=FONT_MINI})
            
            -- Hinweis: ~ = berechneter Standardwert
            form.addRow(1)
            form.addLabel({label=trans11.defaultHint, font=FONT_MINI})
            
            -- Stromverbrauch bei 100%
            form.addRow(2)
            local lbl100 = valueIsDefault.full and ("~" .. trans11.throttle100) or (" " .. trans11.throttle100)
            local lblIdx100 = form.addLabel({label=lbl100, width=200})
            form.addIntbox(math.floor(currentValues.full * 10), 0, 3000, 350, 1, 1, 
                function(value) 
                    currentValues.full = value / 10
                    valueIsDefault.full = false
                    form.setProperties(lblIdx100, {label=" " .. trans11.throttle100})
                    saveSettings() 
                end)
            
            -- Stromverbrauch bei 75%
            form.addRow(2)
            local lbl75 = valueIsDefault.high and ("~" .. trans11.throttle75) or (" " .. trans11.throttle75)
            local lblIdx75 = form.addLabel({label=lbl75, width=200})
            form.addIntbox(math.floor(currentValues.high * 10), 0, 3000, 250, 1, 1,
                function(value) 
                    currentValues.high = value / 10
                    valueIsDefault.high = false
                    form.setProperties(lblIdx75, {label=" " .. trans11.throttle75})
                    saveSettings() 
                end)
            
            -- Stromverbrauch bei 50%
            form.addRow(2)
            local lbl50 = valueIsDefault.mid and ("~" .. trans11.throttle50) or (" " .. trans11.throttle50)
            local lblIdx50 = form.addLabel({label=lbl50, width=200})
            form.addIntbox(math.floor(currentValues.mid * 10), 0, 3000, 150, 1, 1,
                function(value) 
                    currentValues.mid = value / 10
                    valueIsDefault.mid = false
                    form.setProperties(lblIdx50, {label=" " .. trans11.throttle50})
                    saveSettings() 
                end)
            
            -- Stromverbrauch bei 25%
            form.addRow(2)
            local lbl25 = valueIsDefault.low and ("~" .. trans11.throttle25) or (" " .. trans11.throttle25)
            local lblIdx25 = form.addLabel({label=lbl25, width=200})
            form.addIntbox(math.floor(currentValues.low * 10), 0, 3000, 80, 1, 1,
                function(value) 
                    currentValues.low = value / 10
                    valueIsDefault.low = false
                    form.setProperties(lblIdx25, {label=" " .. trans11.throttle25})
                    saveSettings() 
                end)
            
            -- Stromverbrauch bei 0% (Idle)
            form.addRow(2)
            local lblIdle = valueIsDefault.idle and ("~" .. trans11.throttleIdle) or (" " .. trans11.throttleIdle)
            local lblIdxIdle = form.addLabel({label=lblIdle, width=200})
            form.addIntbox(math.floor(currentValues.idle * 100), 1, 300, 50, 2, 1,
                function(value) 
                    currentValues.idle = value / 100
                    valueIsDefault.idle = false
                    form.setProperties(lblIdxIdle, {label=" " .. trans11.throttleIdle})
                    saveSettings() 
                end)
            
            -- Prozentuale Korrektur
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
        
        -- **BLOCK 4: DISPLAY EINSTELLUNGEN**
        form.addSpacer(320, 5)
        form.addRow(1)
        form.addLabel({label="------------------------------------------------------------------------------", font=FONT_MINI})
        
        form.addRow(2)
        form.addLabel({label=trans11.displayBackground, width=220})
        form.addSelectbox({trans11.displayBgBlack, trans11.displayBgWhite}, displayBgWhite + 1, true,
            function(value) 
                displayBgWhite = value - 1
                saveSettings() 
            end)
        
        -- Footer
        form.addSpacer(320, 10)
        form.addRow(1)
        form.addLabel({label=APP_TITLE .. " - " .. trans11.footerText, font=FONT_MINI})
    end
end

-- ============================================================================
-- HAUPTLOOP
-- ============================================================================

-- Hauptloop-Funktion
local function loop()
    -- v-8.2: Lebenszeichen fuer Display-Apps (calca-Deck) als erstes in jedem Loop
    local gBeat = _G["calca-Elec_G"]
    if gBeat then gBeat.metadata.lastUpdate = system.getTimeCounter() end

    -- Akku-Umschaltung prüfen
    if batterySwitch ~= nil then
        local switchState = system.getInputsVal(batterySwitch)
        if switchState ~= nil then
            local newBatterySwitchState = switchState > 0
            
            if switchType == 0 then
                -- Umschalter (2-Way): Position bestimmt den Akku
                if newBatterySwitchState ~= lastBatterySwitchState then
                    if newBatterySwitchState then
                        currentBattery = 2  -- Umschalten auf Akku 2
                    else
                        currentBattery = 1  -- Zurück zu Akku 1
                    end
                    
                    updateCurrentBatteryCapacity()
                    
                    -- Restkapazität basierend auf neuer Akkukapazität neu berechnen
                    if consumedCapacity > 0 then
                        remainingPercent = math.max(0, 100 - (consumedCapacity / batteryCapacity * 100))
                        updateGlobalData()
                    end
                    
                    saveSettings()
                    lastBatterySwitchState = newBatterySwitchState
                end
            else
                -- Momentschalter (Toggle): Jede steigende Flanke schaltet um
                if newBatterySwitchState and not lastBatterySwitchState then
                    -- Toggle: Akku umschalten
                    if currentBattery == 1 then
                        currentBattery = 2
                    else
                        currentBattery = 1
                    end
                    
                    updateCurrentBatteryCapacity()
                    
                    -- Restkapazität basierend auf neuer Akkukapazität neu berechnen
                    if consumedCapacity > 0 then
                        remainingPercent = math.max(0, 100 - (consumedCapacity / batteryCapacity * 100))
                        updateGlobalData()
                    end
                    
                    -- Bei Momentschalter: Akku-Auswahl immer speichern
                    saveSettings()
                end
                lastBatterySwitchState = newBatterySwitchState
            end
        end
    end
    
    -- Aktueller Stromverbrauch
    local currentCurrent = getCurrentConsumption()
    actualCurrent = currentCurrent  -- v-7.6: fuer Export bereitstellen

    -- v-8.2: Drosselstellung und Motorsicherheitsschalter einmal pro Loop
    -- lesen. Das eigene Telemetriefenster und der Export benutzen diese Werte.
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

    -- v-7.9: Zusatzwerte fuer Display-Apps (calca-Deck), in jedem Loop frisch
    if _G["calca-Elec_G"] then
        local g = _G["calca-Elec_G"]
        local secured = (shown.secured == true)
        g.driveOff = secured
        g.loadAtFull = currentValues.full
        if secured then
            g.loadAtThrottle = getCurrentConsumption(true)
        else
            g.loadAtThrottle = currentCurrent
        end
        -- v-8.0: Drosselstellung 0..100 % (gleiche Umrechnung wie in
        -- getCurrentConsumption), nil ohne Drosselgeber
        local tp = shown.throttle
        if tp ~= nil then
            if tp < 0 then tp = 0 end
            if tp > 100 then tp = 100 end
        end
        g.throttlePercent = tp
        -- v-8.1: Betriebsmodus und Stummschaltung fuer die Markierungen
        g.multipleFlights = (operationMode == OPERATION_MODES.MULTIPLE_FLIGHTS)
        g.silent = (silentAlarms == 1)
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
            
            updateGlobalData()
        end
    end
    lastCalculationTime = currentTime
    
    -- Alarme prüfen
    local preAlarmPercent = mainAlarmPercent + 5  -- 5% vor Hauptalarm
    
    -- 50% Hinweis (nur einmal)
    if remainingPercent <= 50 and not fiftyPercentPlayed then
        snd.number(50, 0, "%")
        fiftyPercentPlayed = true
    end
    
    -- Voralarm (nur einmal)
    if remainingPercent <= preAlarmPercent and remainingPercent > mainAlarmPercent and not preAlarmPlayed then
        snd.file("/Apps/calca-Elec/calPreWarn.wav", AUDIO_QUEUE)
        preAlarmPlayed = true
    end
    
    -- Hauptalarm (nur einmal)
    if remainingPercent <= mainAlarmPercent and not mainAlarmPlayed then
        snd.file("/Apps/calca-Elec/calWarn.wav", AUDIO_QUEUE)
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
                
                snd.beep(1, 2500, 100)  -- Bestätigungsbeep
                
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
                snd.number(remainingPercent, 0, "%")
            end
            
            lastCapacityQueryState = currentQueryState
        end
    end
    
    -- Verzögertes form.reinit ausführen
    if reinitRequested and system.getTimeCounter() >= reinitTimer then
        form.reinit(1)
        reinitRequested = false
    end
    
    -- NEU: Nur bei Modus "Mehrere Flüge" periodisches Speichern
    if operationMode == OPERATION_MODES.MULTIPLE_FLIGHTS then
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
    system.registerForm(1, MENU_MAIN, APP_TITLE, initForm)
    
    -- Telemetrie registrieren
    system.registerTelemetry(1, APP_TITLE, 2, printTelemetry)
    
    -- Erste Aktualisierung der globalen Variable
    updateGlobalData()
end

-- ============================================================================
-- EXPORT
-- ============================================================================

-- Sprache initial setzen für Export
setLanguage()

-- Rückgabe der Hauptfunktionen
return {init=init, loop=loop, author="Walter Loetscher", version=APP_VERSION, name=APP_NAME}
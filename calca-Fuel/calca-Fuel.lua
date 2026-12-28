-- #############################################################################
-- # Calculated Capacity Combustion - Lua application for JETI DC/DS
-- #
-- # Copyright (c) 2025, Walter Loetscher
-- #
-- # License: MIT (see the file LICENSE)
-- # May be used, changed and shared freely; the copyright notice must
-- # be kept. No warranty.
-- #
-- # Version v-2.3
-- # For Combustion Engines: Methanol, Gasoline, Jet Turbines
-- # Color Display only (DS/DC-16 II, DS/DC-24, DS/DC-24 II)
-- #
-- # v-2.3 - 1) Der Countdown der Turbinen-Startsequenz ist neu eine lokale
-- #            Variable und nicht mehr der Arbeitsspeicher in der
-- #            Export-Tabelle. Das Export-Feld countdown bleibt (4..0) und
-- #            ist jetzt von Anfang an vorhanden.
-- #         2) metadata.lastUpdate wird in jedem Loop aufgefrischt, auch
-- #            ohne Drosselgeber; metadata.heartbeat = true zeigt das an.
-- #            calca-Deck erkennt daran, ob calca-Fuel noch laeuft.
-- #         3) Die Anzeige rechnet den Reststand nicht mehr selbst: der
-- #            Prozentwert kommt in jedem Durchlauf aus dem loop (bisher
-- #            dort nur einmal pro Sekunde). Kein collectgarbage() mehr
-- #            in der Anzeige, Farbtabellen nur noch einmal angelegt.
-- #         4) Sprachdatei: unbenutzte Schluessel yes und no entfernt.
-- #         Keine Aenderung an Verbrauchsrechnung und Alarmen.
-- #
-- # v-2.2 - Neues Export-Feld currentTank: 1 = Haupttank, 2 = alternativer
-- #         Tank. calca-Deck zeigt damit "Tank 1" bzw. "Tank 2" an. Sonst
-- #         keine Aenderung.
-- #
-- # v-2.1 - Neues Export-Feld loadAtIdle: Verbrauch in mL/min im Leerlauf
-- #         (Stuetzpunkt 0 %). calca-Deck setzt damit den Balken bei
-- #         Drossel 0 % auf den Leerlaufwert. Sonst keine Aenderung.
-- #
-- # v-2.0 - Weitere Export-Felder fuer Display-Apps (calca-Deck), damit dort
-- #         dieselben Angaben stehen wie im eigenen Telemetriefenster:
-- #           engineType       1..4 (Methanol, Gasoline, JetCat, Frank)
-- #           engineName       Name dazu als Text
-- #           throttlePercent  Drosselstellung 0..100 %, in jedem Loop frisch
-- #           switchSafe       Sicherheitsschalter: true = S (gesichert),
-- #                            false = R (bereit), nil = kein Schalter
-- #           operationMode    1 = Installation, 2 = Normal, 3 = Mehrere Fluege
-- #           silent           true = Alarme stumm
-- #         countdown (Turbinenstart) wurde schon bisher exportiert.
-- #         Keine Aenderung an Rechnung, Anzeige oder bestehenden Feldern.
-- #
-- # v-1.9 - Drei neue Export-Felder fuer Display-Apps (calca-Deck):
-- #           loadAtThrottle  Verbrauch in mL/min bei der aktuellen
-- #                           Drosselstellung, auch bei gesichertem oder
-- #                           noch nicht gestartetem Triebwerk (was fliessen
-- #                           WUERDE)
-- #           loadAtFull      Verbrauch in mL/min bei Vollgas (Stuetzpunkt 100%)
-- #           driveOff        true = Triebwerk laeuft nicht (state ~= 4)
-- #         Die Werte werden wie fuelFlow einmal pro Sekunde aufgefrischt.
-- #         Verbrauchsrechnung und bestehende Export-Felder unveraendert.
-- #
-- # v-1.8 - Vorschlag von Holger Ahmels: Vorbereitung auf die kommende
-- #         Jeti-API. Die Export-Tabelle _G["calca-Fuel_G"] wird ab
-- #         Firmware 6.03 bzw. 6.05 zusaetzlich ueber declareGlobal()
-- #         bereitgestellt - abgesichert durch einen type()-Test, damit eine
-- #         Firmware, welche die Versionshuerde nimmt die Funktion aber
-- #         nicht kennt, nicht auf nil aufruft. Auf aelteren Firmwares
-- #         bleibt alles wie bisher.
-- #         Zusaetzlich: metadata.version stand als Startwert noch hart auf
-- #         "v-1.6" - jetzt aus APP_VERSION. Keine funktionalen Aenderungen.
-- #
-- # v-1.7 - Robustheit der persistenten Daten (analog calca-Plus v-5.9 /
-- #         calca-Elec v-7.7):
-- #         a) "sIntUsed" liess sich NIE speichern. usedFuel entsteht aus
-- #            einer Divisionskette (t[0] = sThrust00 * 1000 / 60) und ist
-- #            damit in Lua 5.3 immer ein Float - pSave kann nur Integer
-- #            und lieferte still nil zurueck. Der Modus "Mehrere Fluege"
-- #            startete deshalb jedes Mal wieder bei 0. Neu wird der
-- #            Verbrauch als ganze Milliliter (Integer) unter "sUsedMl"
-- #            abgelegt, mit Rueckfall auf den alten Schluessel.
-- #         b) Alle pSave-Aufrufe laufen ueber pStore: Zahlenwerte werden
-- #            auf 32-Bit-Integer gezwungen, der Rueckgabewert wird geprueft
-- #            und ein Fehlschlag einmalig gemeldet statt still ignoriert.
-- #         c) Die Sackgasse mit sInitialSetupDone ist behoben: der
-- #            Proportional-Check kommt jetzt immer, wenn eine Drossel
-- #            zugewiesen wird und das Setup noch offen ist. Bisher nur
-- #            beim allerersten Zuweisen - war das Flag einmal verloren,
-- #            gab es keinen Weg zurueck ins Hauptformular.
-- #         d) Die Version stand hartkodiert in den JSN-Strings und wurde
-- #            beim Versionswechsel vergessen. Sie lebt jetzt nur noch im
-- #            Code (APP_VERSION).
-- #         e) sIntUsed wurde im Sekundentakt geschrieben. Neu nur noch bei
-- #            einer Aenderung von mindestens 1 ml.
-- #############################################################################

-- ============================================================================
-- APP-KENNUNG (v-2.2)
-- ----------------------------------------------------------------------------
-- Genau EINE Stelle fuer die Versionsnummer. Die JSN enthaelt nur noch den
-- uebersetzbaren Textteil.
-- ============================================================================

local APP_NAME    = "calca-Fuel"
local APP_VERSION = "v-2.3"
local APP_TITLE   = APP_NAME .. " " .. APP_VERSION

-- ============================================================================
-- LOKALE VARIABLEN
-- ============================================================================

-- Gespeicherte Werte
local sThrustControl, sCapacity, sAltCapacity
local sThrust100, sThrust75, sThrust50, sThrust25, sThrust00
local sSafetySwitch, sResetSwitch, sReport
local sMultFlight, sIntUsed, sAccuSwitch, sAltEn
local sMainWarn, sEngineType
local sInitialSetupDone  -- NEU: Speichert ob Grundkonfiguration abgeschlossen ist
local sSwitchType  -- NEU: 0 = 2-Way Switch, 1 = Toggle Switch

-- Laufende Variablen
local throttle, avgThrottle, addThrottle, LoopCount
local usedFuel, maxFuel
local actualTime, resetCount, state, change
local vrs, vss, vgs, acs
local delay
local lastAcsSwitchState
local dispPercent, selTank
local currentFlowMl, totalUsedMl
local lastSavedMl = 0   -- v-1.7: zuletzt gespeicherter Verbrauch in ml
local displayBgWhite = 0
local trans
local t = {}

-- ============================================================================
-- STUMMSCHALTUNG (v-1.7)
-- ----------------------------------------------------------------------------
-- Externe Display-Apps koennen die Alarme selbst erzeugen. Damit es keine
-- Doppelansagen gibt, laesst sich die akustische Ausgabe dieser App abschalten.
--
-- "Stumm" ist BEWUSST kein eigener Betriebsmodus, sondern ein zusaetzliches
-- Flag: sMultFlight wird an 11 Stellen abgefragt, neue Enum-Werte haetten
-- jede davon und alle gespeicherten Konfigurationen betroffen. Im Auswahlfeld
-- erscheinen die Kombinationen trotzdem als eigene Eintraege.
-- ============================================================================

local silentAlarms = 0      -- 0 = Alarme aktiv, 1 = stumm

-- Alle Tonausgaben laufen ueber diese Wrapper. Die globalen system.playX
-- bleiben unangetastet - andere Apps auf dem Sender duerfen nicht betroffen sein.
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
local function drawMuteIcon(x, y)
    lcd.setColor(200, 0, 0)
    lcd.drawFilledRectangle(x, y, 15, 15)
    
    lcd.setColor(255, 255, 255)
    lcd.drawFilledRectangle(x + 3, y + 6, 3, 4)
    for i = 0, 3 do
        lcd.drawFilledRectangle(x + 6 + i, y + 6 - i, 1, 4 + 2 * i)
    end
    
    lcd.setColor(0, 0, 0)
    lcd.drawLine(x + 2, y + 12, x + 12, y + 2)
    lcd.drawLine(x + 3, y + 12, x + 12, y + 3)
end

-- ============================================================================
-- ROBUSTES SPEICHERN (v-1.7)
-- ----------------------------------------------------------------------------
-- Die Jeti-API serialisiert NUR Integer, Strings und SwitchItems. Ein Float
-- ist nicht darstellbar - pSave liefert dann nil und der Parameter wird
-- stillschweigend nicht geschrieben. Genau daran ist "sIntUsed" gescheitert.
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

-- Speichert unveraendert (SwitchItems, Strings, nil) und prueft das Ergebnis
pStore.save = function(key, value)
    local ok = system.pSave(key, value)
    if ok == nil and value ~= nil then
        pStore.failed = true
        pStore.failedKey = key
        if not pStore.warned then
            pStore.warned = true
            system.messageBox((trans and trans.msgSaveFailed or "Speicherfehler")
                              .. " " .. tostring(key), 5)
        end
    end
    return ok
end

-- Speichert einen Zahlenwert garantiert als Integer
pStore.saveInt = function(key, value)
    return pStore.save(key, pStore.toInt(value))
end

-- Default-Herkunft Flags
local valueIsDefault = {
    t00 = true, t25 = true, t50 = true, t75 = true, t100 = true
}

-- Leerlauf-Faktor pro Motortyp (Anteil des Vollgas-Verbrauchs)
-- Index 1=Methanol, 2=Gasoline, 3=JetCat, 4=Frank
local IDLE_FACTOR = {0.13, 0.13, 0.20, 0.20}

-- Alarm-Status
local alarm50, alarm25, alarm20, alarm15, alarm10
local alarmknockoff, alarmbingo

-- v-2.3: Countdown der Turbinen-Startsequenz (4..0, 0 = fertig). Frueher lag
-- der Wert in der Export-Tabelle; dort steht er weiterhin als Kopie (Feld
-- countdown). Geschrieben wird nur ueber setCountdown().
local startCountdown = 0

-- v-2.3: Farben der Anzeige, einmal angelegt (frueher bei jedem Zeichnen neue
-- Tabellen). W = weisser, B = schwarzer Hintergrund.
local COLOR = {
    textW = {0, 0, 0},      textB = {255, 255, 255},
    okW   = {0, 140, 0},    okB   = {0, 255, 0},
    preW  = {200, 140, 0},  preB  = {255, 165, 0},
    warnW = {200, 0, 0},    warnB = {255, 0, 0},
    multW = {180, 120, 0},  multB = {255, 255, 0}
}

-- Engine Type Names
local engineTypeName = {"Methanol", "Gasoline", "JetCat", "Frank"}

-- ============================================================================
-- FORWARD-DEKLARATIONEN
-- ============================================================================

local setLanguage
local initSwitches
local resetAlarm
local resetCountdown
local updateDispPercent
local jetStart
local checkReset
local getValues
local fill
local safeDatas
local checkSwitches
local initialize
local alarm
local checkState
local newValues
local printTelem
local initForm
local initFormPre
local initFormMain
local loop
local init
local updateGlobalData
local calculateDefaults
local saveDefaultBits

-- ============================================================================
-- GLOBALE VARIABLE FUER DATEN-EXPORT (VEREINFACHT)
-- ============================================================================

_G["calca-Fuel_G"] = {
    tankCapacity = 0,
    currentTank = 1,      -- v-2.2: 1 = Haupttank, 2 = alternativer Tank
    remainingPercent = 100,
    mainAlarmPercent = 25,
    preAlarmPercent = 30,
    fuelUsed = 0,    -- Verbrauchter Treibstoff in mL (totalUsedMl)
    fuelFlow = 0,    -- Aktueller Verbrauch in mL/min (currentFlowMl)
    loadAtThrottle = 0,   -- v-1.9: Verbrauch in mL/min bei aktueller Drosselstellung, auch wenn abgestellt
    loadAtFull = 0,       -- v-1.9: Verbrauch in mL/min bei Vollgas
    loadAtIdle = 0,       -- v-2.1: Verbrauch in mL/min im Leerlauf (Drossel 0 %)
    driveOff = true,      -- v-1.9: true = Triebwerk laeuft nicht
    engineType = 1,       -- v-2.0: 1..4 (Methanol, Gasoline, JetCat, Frank)
    engineName = "",      -- v-2.0: Name des Triebwerkstyps
    throttlePercent = 0,  -- v-2.0: Drosselstellung 0..100 %
    countdown = 0,        -- v-2.3: Turbinen-Startsequenz 4..0 (0 = fertig); Kopie, nur lesen
    switchSafe = nil,     -- v-2.0: true = S, false = R, nil = kein Sicherheitsschalter
    operationMode = 1,    -- v-2.0: 1 = Installation, 2 = Normal, 3 = Mehrere Fluege
    silent = false,       -- v-2.0: true = Alarme stumm
    -- v-1.6: Metadaten
    metadata = {
        -- Nur Startwert. updateGlobalData() traegt die echte App-Version
        -- (APP_VERSION) ein.
        version = APP_VERSION,
        programName = "calca-Fuel",
        lastUpdate = 0,            -- system.getTimeCounter() beim letzten Update
        heartbeat = true           -- v-2.3: lastUpdate wird in jedem Loop aufgefrischt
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
	declareGlobal("gCalcaFuel", _G["calca-Fuel_G"])
end
-- <<<<<

-- ============================================================================
-- SPRACHE
-- ============================================================================

setLanguage = function()
    local lng = system.getLocale()
    local file = io.readall("Apps/calca-Fuel/calca-Fuel.jsn")
    local obj = json.decode(file)
    if obj then
        trans = obj[lng] or obj[obj.default]
    end
    -- v-1.8: Speicher sofort freigeben. "file" ist der komplette Dateistring,
    -- "obj" die dekodierte Tabelle mit ALLEN 8 Sprachen. Nach der Zuweisung
    -- wird nur noch die eine Sprache gebraucht, auf die trans zeigt - der Rest
    -- ist Muell. Beide Locals muessen dafuer ausdruecklich geleert werden:
    -- solange sie im Stack-Frame stehen, sind die Objekte fuer den GC
    -- erreichbar und collectgarbage() liefe wirkungslos.
    file = nil
    obj = nil
    collectgarbage()
end

-- ============================================================================
-- HILFSFUNKTIONEN
-- ============================================================================

initSwitches = function()
    throttle = system.getInputsVal(sThrustControl)
    vss = system.getInputsVal(sSafetySwitch)
    vrs = system.getInputsVal(sResetSwitch)
    vgs = system.getInputsVal(sReport)
    acs = system.getInputsVal(sAccuSwitch)
    if vss == nil then vss = 0 end
    if vrs == nil then vrs = 0 end
    if vgs == nil then vgs = 0 end
    if acs == nil then acs = 0 end
end

resetAlarm = function()
    alarm50 = true
    alarm25 = true
    alarm20 = true
    alarm15 = true
    alarm10 = true
    alarmknockoff = true
    alarmbingo = true
end

-- v-2.3: setzt den Countdown und fuehrt die Kopie in der Export-Tabelle im
-- selben Augenblick nach (calca-Deck zeigt den Wert an).
local function setCountdown(n)
    startCountdown = n
    local g = _G["calca-Fuel_G"]
    if g then g.countdown = n end
end

resetCountdown = function()
    if sEngineType == 1 or sEngineType == 2 then
        setCountdown(0)
    elseif sEngineType == 3 then
        setCountdown(2)
    elseif sEngineType == 4 then
        setCountdown(4)
    end
end

jetStart = function()
    local countdown = startCountdown
    if countdown == 4 and throttle > 0.9 then
        setCountdown(3)
    end
    if countdown == 3 and throttle < -0.6 then
        setCountdown(2)
    end
    if countdown == 2 and throttle > 0.9 then
        setCountdown(1)
    end
    if countdown == 1 and throttle < -0.6 then
        setCountdown(0)
    end
end

checkReset = function()
    -- Reset: Voll tanken (usedFuel = 0)
    if resetCount > 0 then
        usedFuel = 0
        snd.file("/Apps/calca-Fuel/CalShortReset.wav", AUDIO_IMMEDIATE)
        resetAlarm()
    end
end

-- v-2.3: Anzeigeprozent aus dem verbrauchten Treibstoff. Laeuft in jedem
-- Durchlauf im loop; die Anzeige liest dispPercent nur noch.
updateDispPercent = function()
    local actualFuel = maxFuel - usedFuel
    if actualFuel < 0 then actualFuel = 0 end
    if actualFuel > maxFuel then actualFuel = maxFuel end
    if maxFuel > 0 then
        dispPercent = math.floor(actualFuel * 100 / maxFuel + 0.5)
    else
        dispPercent = 0
    end
end

getValues = function()
    -- Aktuellen Tank bestimmen
    if sAltEn == 1 and sAltCapacity > 0 then
        selTank = sAltCapacity
    else
        selTank = sCapacity
    end
    
    -- Maximale Fuelmenge in interner Einheit
    maxFuel = selTank * 1000
    
    -- Verbrauchstabelle berechnen (t[0] bis t[40] fuer Throttle 0% bis 100%)
    -- Korrekte Formel: ml/min * 1000 / 60 = interne Einheiten pro Sekunde
    -- Die loop() laeuft jede Sekunde, daher wird t[index] pro Sekunde zu usedFuel addiert
    t[0] = sThrust00 * 1000 / 60
    t[10] = sThrust25 * 1000 / 60
    t[20] = sThrust50 * 1000 / 60
    t[30] = sThrust75 * 1000 / 60
    t[40] = sThrust100 * 1000 / 60
end

calculateDefaults = function()
    -- Stützpunkte: Drossel-Prozent und zugehoerige Werte
    local pcts  = {0,    25,        50,        75,        100}
    local vals  = {sThrust00, sThrust25, sThrust50, sThrust75, sThrust100}
    local isDef = {valueIsDefault.t00, valueIsDefault.t25, valueIsDefault.t50,
                   valueIsDefault.t75, valueIsDefault.t100}
    
    -- Gemessene (nicht-default) Punkte sammeln
    local known = {}
    for i = 1, 5 do
        if not isDef[i] then
            known[#known + 1] = {pcts[i], vals[i]}
        end
    end
    
    -- Kein gemessener Wert: Vorgabewerte setzen
    if #known == 0 then
        local idleFactor = IDLE_FACTOR[sEngineType] or 0.13
        vals[5] = 500
        vals[1] = math.floor(vals[5] * idleFactor + 0.5)
        known = {{0, vals[1]}, {100, vals[5]}}
    end
    
    -- Nur ein Punkt und Leerlauf nicht gemessen: Leerlauf ableiten
    if #known == 1 and isDef[1] then
        local idleFactor = IDLE_FACTOR[sEngineType] or 0.13
        local kp, kv = known[1][1], known[1][2]
        local impliedFull
        if kp > 0 then
            -- flow = full * (idleFactor + (1 - idleFactor) * pct/100)
            impliedFull = kv / (idleFactor + (1 - idleFactor) * kp / 100)
        else
            impliedFull = kv / idleFactor
        end
        vals[1] = math.floor(impliedFull * idleFactor + 0.5)
        table.insert(known, 1, {0, vals[1]})
    end
    
    -- Default-Punkte linear interpolieren zwischen bekannten Nachbarn
    for i = 1, 5 do
        if isDef[i] then
            local pct = pcts[i]
            local below, above
            for _, k in ipairs(known) do
                if k[1] <= pct then below = k end
            end
            for _, k in ipairs(known) do
                if k[1] >= pct then above = k; break end
            end
            
            if below and above and below[1] ~= above[1] then
                local f = (pct - below[1]) / (above[1] - below[1])
                vals[i] = math.floor(below[2] + f * (above[2] - below[2]) + 0.5)
            elseif below then
                vals[i] = below[2]
            elseif above then
                vals[i] = above[2]
            end
        end
    end
    
    -- Zurueckschreiben
    sThrust00  = vals[1]
    sThrust25  = vals[2]
    sThrust50  = vals[3]
    sThrust75  = vals[4]
    sThrust100 = vals[5]
end

saveDefaultBits = function()
    local bits = 0
    if valueIsDefault.t00  then bits = bits + 1  end
    if valueIsDefault.t25  then bits = bits + 2  end
    if valueIsDefault.t50  then bits = bits + 4  end
    if valueIsDefault.t75  then bits = bits + 8  end
    if valueIsDefault.t100 then bits = bits + 16 end
    pStore.saveInt("defaultBits", bits)
end

fill = function()
    local diff = (t[10] - t[0]) / 10
    for i = 1, 9 do t[i] = t[i-1] + diff end
    
    diff = (t[20] - t[10]) / 10
    for i = 11, 19 do t[i] = t[i-1] + diff end
    
    diff = (t[30] - t[20]) / 10
    for i = 21, 29 do t[i] = t[i-1] + diff end
    
    diff = (t[40] - t[30]) / 10
    for i = 31, 39 do t[i] = t[i-1] + diff end
end

safeDatas = function()
    change = true
    pStore.saveInt("sAltEn", sAltEn)
end

checkSwitches = function()
    if vrs == 1 then
        resetCount = resetCount + 1
    else
        checkReset()
        resetCount = 0
    end
    
    if vgs == 1 then
        delay = delay + 1
        if delay == 1 then
            snd.number(dispPercent, 0, "%")
        end
        if delay == 100 then delay = 0 end
    else
        delay = 0
    end
    
    -- Tank-Umschaltung
    if acs ~= nil then
        local newSwitchState = acs > 0
        
        if sSwitchType == 0 then
            -- 2-Wege-Schalter: Position bestimmt den Tank
            if newSwitchState ~= lastAcsSwitchState then
                sAltEn = newSwitchState and 1 or 0
                safeDatas()
                lastAcsSwitchState = newSwitchState
            end
        else
            -- Momentschalter (Toggle): Jede steigende Flanke schaltet um
            if newSwitchState and not lastAcsSwitchState then
                -- Toggle: Tank umschalten
                sAltEn = 1 - sAltEn  -- Wechsel zwischen 0 und 1
                safeDatas()
            end
            lastAcsSwitchState = newSwitchState
        end
    end
end

initialize = function()
    -- Betriebsmodus:
    -- 1 = Installation (wie Normal, usedFuel = 0)
    -- 2 = Normal (usedFuel = 0)
    -- 3 = Mehrere Flüge (usedFuel = sIntUsed wird geladen)
    if sMultFlight == 3 then
        -- v-1.7: sIntUsed enthaelt jetzt ganze Milliliter (Integer).
        -- Intern rechnet die App weiterhin in Mikroliter (usedFuel).
        usedFuel = sIntUsed * 1000
        if type(usedFuel) ~= "number" or usedFuel < 0 then usedFuel = 0 end
    else
        usedFuel = 0
    end
    lastSavedMl = math.floor(usedFuel / 1000 + 0.5)
    actualTime = system.getTimeCounter()
    resetCountdown()
    state = 1
end

alarm = function()
    if sMainWarn ~= 0 then
        if dispPercent <= 50 and alarm50 then
            snd.number(50, 0, "%")
            alarm50 = false
        end
        if dispPercent <= (sMainWarn + 5) and alarmknockoff then
            snd.file("/Apps/calca-Fuel/CalPreWarn.wav", AUDIO_QUEUE)
            alarmknockoff = false
        end
        if dispPercent <= sMainWarn and alarmbingo then
            snd.file("/Apps/calca-Fuel/CalWarn.wav", AUDIO_IMMEDIATE)
            snd.number(sMainWarn, 0, "%")
            alarmbingo = false
        end
    else
        if dispPercent <= 50 and alarm50 then
            snd.number(50, 0, "%")
            alarm50 = false
        end
        if dispPercent <= 25 and alarm25 then
            snd.number(25, 0, "%")
            alarm25 = false
        end
        if dispPercent <= 20 and alarm20 then
            snd.number(20, 0, "%")
            alarm20 = false
        end
        if dispPercent <= 15 and alarm15 then
            snd.number(15, 0, "%")
            alarm15 = false
        end
        if dispPercent <= 10 and alarm10 then
            snd.number(10, 0, "%")
            alarm10 = false
        end
    end
end

checkState = function()
    if vss == 1 then
        state = 2
        resetCountdown()
    end
    
    if vss < 1 and startCountdown == 0 then
        state = 4
    end
    
    if vss < 1 and startCountdown > 0 then
        jetStart()
    end
end

newValues = function()
    getValues()
    fill()
    change = false
end

-- ============================================================================
-- TELEMETRIE DISPLAY
-- ============================================================================

printTelem = function(width, height)
    -- Hintergrund zeichnen
    if displayBgWhite == 1 then
        lcd.setColor(255, 255, 255)
    else
        lcd.setColor(0, 0, 0)
    end
	lcd.drawFilledRectangle(0, 0, width - 1, height - 1)
    
    -- Display-Groesse pruefen
    local isLargeDisplay = (height > 90)
    
    -- Standard Textfarbe
    local textColor = displayBgWhite == 1 and COLOR.textW or COLOR.textB
    
    if throttle then
        -- v-2.3: dispPercent rechnet der loop (updateDispPercent); hier wird
        -- nur noch gelesen.
        
        -- Prozentzahl farbcodiert ausgeben
        local preAlarm = sMainWarn + 5
        local percentColor
        if dispPercent > preAlarm then
            percentColor = displayBgWhite == 1 and COLOR.okW or COLOR.okB
        elseif dispPercent > sMainWarn then
            percentColor = displayBgWhite == 1 and COLOR.preW or COLOR.preB
        else
            percentColor = displayBgWhite == 1 and COLOR.warnW or COLOR.warnB
        end
        lcd.setColor(percentColor[1], percentColor[2], percentColor[3])
        
        lcd.drawText(4, 0, string.format("%d%%", dispPercent), FONT_MAXI)
        
        -- Rest in Textfarbe
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        lcd.drawNumber(5, 34, selTank, FONT_NORMAL)
        lcd.drawText(45, 34, "mL Fuel")
        
        -- v-1.7: Flag "M" fuer Betriebsmodus "Mehrere Fluege" (wie calca-Elec).
        -- Grosses Display: rechter Rand auf Hoehe der Tankanzeige (y=34).
        -- Kleines Display: gleiche Position wie in calca-Elec (y=36).
        if sMultFlight == 3 then
            local mColor = displayBgWhite == 1 and COLOR.multW or COLOR.multB
            lcd.setColor(mColor[1], mColor[2], mColor[3])
            lcd.drawText(width - 10, isLargeDisplay and 34 or 36, "M", FONT_MINI)
            lcd.setColor(textColor[1], textColor[2], textColor[3])
        end
        
        -- Fuel Used (mL) rechts oben
        local usedText = string.format("Used: %dmL", totalUsedMl)
        lcd.drawText(width - lcd.getTextWidth(FONT_MINI, usedText) - 2, 0, usedText, FONT_MINI)
        
        -- Aktueller Verbrauch (mL/min) rechts zweite Linie
        local flowText = string.format("Flow: %dmL", currentFlowMl)
        lcd.drawText(width - lcd.getTextWidth(FONT_MINI, flowText) - 2, 10, flowText, FONT_MINI)
        
        -- Motortyp rechts dritte Linie
        lcd.drawText(107, 20, engineTypeName[sEngineType], FONT_MINI)
        
        -- Countdown-Anzeige fuer Turbinen vierte Linie
        if sEngineType > 2 then
            lcd.drawText(116, 30, "-> " .. startCountdown, FONT_MINI)
        end
        
        local throttlePercent = math.floor((throttle * 100 + 100) / 2 + 0.5)
        lcd.drawNumber(15, 50, throttlePercent, FONT_NORMAL)
        lcd.drawText(45, 50, trans.throttle)
        
        -- Motorsicherheitsschalter-Anzeige
        if sSafetySwitch ~= nil then
            if vss ~= nil then
                local switchSafe = vss > 0  -- Safe wenn positiv
                local switchText = switchSafe and "S" or "R"
                local bgColor = switchSafe and COLOR.warnB or COLOR.okB  -- Rot=Safe, Gruen=Ready
                
                -- Hintergrund fuer Schalter-Anzeige
                lcd.setColor(bgColor[1], bgColor[2], bgColor[3])
                lcd.drawFilledRectangle(width - 20, 51, 15, 15)
                
                -- Invertierter Text (schwarz auf farbigem Hintergrund)
                lcd.setColor(0, 0, 0)
                lcd.drawText(width - 17, 49, switchText, FONT_BOLD)
            end
        end
        
        -- Fortschrittsbalken nur beim grossen Display
        if isLargeDisplay then
            local barX = 5
            local barY = 77  -- 3 Pixel nach oben (war 80)
            local barWidth = 146
            local barHeight = 10  -- 2 Pixel duenner (war 12)
            
            -- Rahmen: Textfarbe oder rot je nach Alarmlevel
            if dispPercent <= sMainWarn then
                lcd.setColor(255, 0, 0)  -- Rot bei Hauptalarm
            else
                lcd.setColor(textColor[1], textColor[2], textColor[3])
            end
            lcd.drawRectangle(barX, barY, barWidth, barHeight)
            
            -- Fuellstand mit Voralarm-basierter Farbcodierung
            local fillWidth = math.floor((barWidth - 2) * dispPercent / 100)
            if fillWidth > 0 then
                local preAlarm = sMainWarn + 5
                if dispPercent > preAlarm then
                    lcd.setColor(0, 255, 0)
                elseif dispPercent > sMainWarn then
                    lcd.setColor(255, 165, 0)
                else
                    lcd.setColor(255, 0, 0)
                end
                lcd.drawFilledRectangle(barX + 1, barY + 1, fillWidth, barHeight - 2)
            end
            
            -- Ticker beim Hauptalarm (gelbes Dreieck mit Spitze auf Oberkante)
            if sMainWarn > 0 and sMainWarn <= 100 then
                local tickerX = barX + 1 + math.floor((barWidth - 2) * sMainWarn / 100)
                lcd.setColor(255, 255, 0)
                -- Dreieck mit Spitze nach unten auf Oberkante
                local tickerWidth = 5
                local tickerHeight = 6
                local tickerTip = barY - 1  -- Spitze 1 Pixel ueber Balken-Oberkante
                local tickerBase = tickerTip - tickerHeight
                -- Nur Umriss zeichnen
                lcd.drawLine(tickerX, tickerTip, tickerX - tickerWidth, tickerBase)
                lcd.drawLine(tickerX, tickerTip, tickerX + tickerWidth, tickerBase)
                lcd.drawLine(tickerX - tickerWidth, tickerBase, tickerX + tickerWidth, tickerBase)
            end
            
            -- Beschriftung unter dem Balken
            lcd.setColor(textColor[1], textColor[2], textColor[3])
            local textY = barY + barHeight + 2
            
            -- Links: 0mL
            lcd.drawText(barX, textY, "0mL", FONT_MINI)
            
            -- Rechts: Tankkapazitaet
            local rightText = string.format("%dmL", selTank)
            local rightTextWidth = lcd.getTextWidth(FONT_MINI, rightText)
 --           lcd.drawText(barX + barWidth - rightTextWidth, textY, rightText, FONT_MINI)
			lcd.drawText(135, textY, "Full", FONT_MINI)
            
            -- Mitte: Fuel Used (gecachter Wert aus loop)
            local centerText = string.format("Fuel Used: %dmL", totalUsedMl)
            local centerTextWidth = lcd.getTextWidth(FONT_MINI, centerText)
            lcd.drawText(barX + (barWidth - centerTextWidth) / 2, textY, centerText, FONT_MINI)
        end
    else
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        lcd.drawText(10, 10, trans.missing, FONT_NORMAL)
    end
    
    -- v-1.7: Stummschaltung - rechter Rand auf Hoehe der Drosselanzeige (y=50).
    -- Dort sitzt bei zugewiesenem Motorsicherheitsschalter dessen Flag
    -- (width-20, 51). In dem Fall rueckt das Symbol eine Position nach links,
    -- damit sich beide nicht ueberdecken.
    if silentAlarms == 1 then
        local iconX = width - 17
        if sSafetySwitch ~= nil then iconX = width - 38 end
        drawMuteIcon(iconX, 50)
    end
end

-- ============================================================================
-- HAUPTSCHLEIFE
-- ============================================================================

loop = function()
    -- v-2.3: Lebenszeichen fuer Display-Apps (calca-Deck) in jedem Loop, auch
    -- solange kein Drosselgeber zugewiesen ist. Das Export-Feld countdown wird
    -- dabei auf den eigenen Wert zurueckgestellt, falls es fremd ueberschrieben
    -- wurde.
    local gBeat = _G["calca-Fuel_G"]
    if gBeat then
        gBeat.metadata.lastUpdate = system.getTimeCounter()
        gBeat.countdown = startCountdown
    end

    if state == 0 then initialize() end
    if change == true then newValues() end
    
    initSwitches()
    
    if throttle then
        updateDispPercent()   -- v-2.3: in jedem Durchlauf (frueher in der Anzeige)
        checkState()
        checkSwitches()
        
        local throttlePercent = math.floor((throttle * 100 + 100) / 2 + 0.5)
        
        -- v-2.0: Drosselstellung und Sicherheitsschalter fuer calca-Deck in
        -- jedem Loop frisch (die uebrigen Export-Felder nur einmal pro Sekunde)
        if _G["calca-Fuel_G"] then
            local g = _G["calca-Fuel_G"]
            g.throttlePercent = throttlePercent
            if sSafetySwitch ~= nil then
                g.switchSafe = (vss > 0)
            else
                g.switchSafe = nil
            end
        end
        
        if system.getTimeCounter() >= (actualTime + 1000) then
            actualTime = actualTime + 1000
            
            if LoopCount == 0 then LoopCount = 1 end
            avgThrottle = math.floor(addThrottle / LoopCount * 0.4 + 0.5)
            
            if maxFuel == 0 then maxFuel = 1 end
            
            -- HAUPTAENDERUNG: Verbrauch zu usedFuel addieren (wie bei calca-Elec)
            if state == 4 then
                usedFuel = usedFuel + t[avgThrottle]
            end
            
            -- Sicherheitsbegrenzung
            if usedFuel < 0 then usedFuel = 0 end
            if usedFuel > maxFuel then usedFuel = maxFuel end
            
            -- Anzeigeprozent berechnen (fuer Alarm-Funktion)
            updateDispPercent()
            
            -- Display-Werte fuer Telemetrie cachen
            totalUsedMl = math.floor(usedFuel / 1000 + 0.5)
            if state == 4 then
                currentFlowMl = math.floor(t[avgThrottle] * 60 / 1000 + 0.5)
            else
                currentFlowMl = 0
            end
            
            if selTank == 0 then selTank = 1 end
            
            alarm()
            
            LoopCount = 0
            addThrottle = 0
            
            -- Verbrauchten Fuel speichern
            -- v-1.7: usedFuel ist ein Float (Divisionskette in getValues/fill)
            -- und war fuer pSave gar nicht darstellbar - der Wert wurde NIE
            -- geschrieben. Neu als ganze Milliliter und nur dann, wenn sich
            -- der Wert tatsaechlich um mindestens 1 ml geaendert hat.
            if totalUsedMl ~= lastSavedMl then
                lastSavedMl = totalUsedMl
                pStore.saveInt("sUsedMl", totalUsedMl)
            end
            
            updateGlobalData()
        else
            addThrottle = addThrottle + throttlePercent
            LoopCount = LoopCount + 1
            if LoopCount == 10 then collectgarbage() end
        end
    end
end

-- ============================================================================
-- GLOBALE DATEN AKTUALISIEREN
-- ============================================================================

updateGlobalData = function()
    if _G["calca-Fuel_G"] then
        local globalData = _G["calca-Fuel_G"]
        
        globalData.tankCapacity = selTank
        -- v-2.2: Nummer des aktuellen Tanks (gleiche Bedingung wie in getValues)
        if sAltEn == 1 and sAltCapacity > 0 then
            globalData.currentTank = 2
        else
            globalData.currentTank = 1
        end
        globalData.remainingPercent = dispPercent
        globalData.mainAlarmPercent = sMainWarn
        globalData.preAlarmPercent = sMainWarn + 5
        globalData.fuelUsed = totalUsedMl    -- mL, im loop() berechnet
        globalData.fuelFlow = currentFlowMl  -- mL/min, im loop() berechnet
        -- v-1.9: Zusatzwerte fuer calca-Deck. t[] ist in internen Einheiten
        -- pro Sekunde, gleiche Umrechnung wie bei currentFlowMl.
        if avgThrottle ~= nil and t[avgThrottle] ~= nil then
            globalData.loadAtThrottle = math.floor(t[avgThrottle] * 60 / 1000 + 0.5)
        end
        globalData.loadAtFull = sThrust100 or 0
        if t[0] ~= nil then
            globalData.loadAtIdle = math.floor(t[0] * 60 / 1000 + 0.5)
        end
        globalData.driveOff = (state ~= 4)
        -- v-2.0: Einstellungen fuer calca-Deck
        globalData.engineType = sEngineType
        globalData.engineName = engineTypeName[sEngineType] or ""
        globalData.operationMode = sMultFlight
        globalData.silent = (silentAlarms == 1)
        -- v-1.6: Metadaten aktualisieren (programName bleibt statisch)
        -- Echte App-Version aus der Sprachtabelle; fuehrende/anhaengende
        -- Leerzeichen entfernen (die JSN enthaelt " v-1.6" mit Leerzeichen).
        globalData.metadata.version = APP_VERSION
        globalData.metadata.lastUpdate = system.getTimeCounter()
    end
end

-- ============================================================================
-- FORMULAR INITIALISIERUNG - PREFORM (ERSTE INSTALLATION)
-- ============================================================================

initFormPre = function()
    local engineOptions = {trans.methanol, trans.gasoline, trans.jetcat, trans.frank}
    
    form.setTitle(APP_TITLE)
    
    form.addRow(1)
    form.addLabel({label = trans.basicSettings, font = FONT_BOLD})
    
    -- Betriebsmodus (auf Installation voreingestellt)
    form.addRow(2)
    form.addLabel({label = trans.operationMode, width = 160})
    -- v-1.7: Jeder Eintrag ist ein Paar {Betriebsmodus, Stumm}.
    -- sMultFlight behaelt dadurch seine Werte 1/2/3.
    local modeOrder = {
        {1, 0},   -- Installation
        {2, 0},   -- Normal
        {2, 1},   -- Normal Stumm
        {3, 0},   -- Mehrere Fluege
        {3, 1}    -- Mehrere Fluege Stumm
    }
    local selectedIndex = 1
    for i, m in ipairs(modeOrder) do
        if m[1] == sMultFlight and m[2] == silentAlarms then
            selectedIndex = i
            break
        end
    end
    
    form.addSelectbox({
        trans.modeInstallation,
        trans.modeNormal,
        trans.modeNormalSilent,
        trans.modeMultiple,
        trans.modeMultipleSilent
    }, selectedIndex, true, function(value)
        local entry = modeOrder[value]
        if entry == nil then return end
        
        -- v-1.7: Stummschaltung ausdruecklich bestaetigen lassen. Ohne "Ja"
        -- springt die Auswahl auf den vorherigen Stand zurueck.
        if entry[2] == 1 and silentAlarms == 0 then
            local answer = form.question(
                trans.silentWarnTitle,
                trans.silentWarnLine1,
                trans.silentWarnLine2,
                0, false, 0
            )
            if answer ~= 1 then
                form.reinit(1)
                return
            end
        end
        
        silentAlarms = entry[2]
        sMultFlight = entry[1]
        pStore.saveInt("sMultFlight", sMultFlight)
        pStore.saveInt("silentAlarms", silentAlarms)
        form.reinit(1)
    end)
    
    -- Motortyp
    form.addRow(2)
    form.addLabel({label = trans.type, width = 185})
    form.addSelectbox(engineOptions, sEngineType, false, function(value)
        sEngineType = value
        pStore.saveInt("sEngineType", value)
        change = true
        resetCountdown()  -- NEU: Countdown sofort aktualisieren bei Jet-Triebwerken
    end)
    
    -- Haupttank-Kapazitaet
    form.addRow(2)
    form.addLabel({label = trans.capa, width = 185})
    form.addIntbox(sCapacity, 0, 10000, 2000, 0, 25, function(value)
        sCapacity = value
        pStore.saveInt("sCapacity", value)
        change = true
    end)
    
    form.addRow(1)
    form.addLabel({label = trans.mL, font = FONT_MINI})
    
    -- Drosselgeber
    form.addRow(2)
    form.addLabel({label = trans.throttleControl, width = 185})
    form.addInputbox(sThrustControl, true, function(value)
        sThrustControl = value
        pStore.save("sThrustControl", value)
        change = true
        
        -- v-1.7: Der Proportional-Check kam bisher nur beim ALLERERSTEN
        -- Zuweisen (oldThrustControl == nil). War das Setup-Flag einmal
        -- verloren gegangen, die Drossel aber noch gesetzt, liess sich das
        -- Hauptformular nicht mehr erreichen - eine Sackgasse ohne Ausweg.
        -- Neu: solange das Setup offen ist, kommt die Frage bei jedem
        -- Zuweisen einer Drossel.
        if sThrustControl ~= nil and sInitialSetupDone == 0 then
            local result = form.question(
                trans.proportionalCheckTitle,
                trans.proportionalCheckLine1,
                trans.proportionalCheckLine2,
                0, false, 0
            )
            
            -- Nur bei "Ja" (result == 1) Setup als abgeschlossen markieren
            if result == 1 then
                sInitialSetupDone = 1
                pStore.saveInt("sInitialSetupDone", 1)
                
                -- Betriebsmodus auf "Normal" setzen
                sMultFlight = 2
                pStore.saveInt("sMultFlight", 2)
                
                -- Formular neu laden
                form.reinit(1)
                
                system.messageBox("Setup OK", 2)
            else
                -- Bei "Nein" Drossel wieder zuruecksetzen
                sThrustControl = nil
                pStore.save("sThrustControl", nil)
            end
        end
    end)
    
    form.addRow(1)
    form.addLabel({label = trans.prop, font = FONT_MINI})
    
    -- Footer
    form.addSpacer(320, 10)
    form.addRow(1)
    form.addLabel({label = APP_TITLE .. "  " .. trans.footerText, font = FONT_MINI})
    
    collectgarbage()
end

-- ============================================================================
-- FORMULAR INITIALISIERUNG - MAINFORM (VOLLSTAENDIG)
-- ============================================================================

initFormMain = function()
    local engineOptions = {trans.methanol, trans.gasoline, trans.jetcat, trans.frank}
    
    form.setTitle(APP_TITLE)
    
    -- ========================================================================
    -- * GRUNDEINSTELLUNGEN *
    -- ========================================================================
    form.addRow(1)
    form.addLabel({label = trans.basicSettings, font = FONT_BOLD})
    
    -- Betriebsmodus
    form.addRow(2)
    form.addLabel({label = trans.operationMode, width = 185})
    -- v-1.7: Jeder Eintrag ist ein Paar {Betriebsmodus, Stumm}.
    -- sMultFlight behaelt dadurch seine Werte 1/2/3.
    local modeOrder = {
        {1, 0},   -- Installation
        {2, 0},   -- Normal
        {2, 1},   -- Normal Stumm
        {3, 0},   -- Mehrere Fluege
        {3, 1}    -- Mehrere Fluege Stumm
    }
    local selectedIndex = 1
    for i, m in ipairs(modeOrder) do
        if m[1] == sMultFlight and m[2] == silentAlarms then
            selectedIndex = i
            break
        end
    end
    
    form.addSelectbox({
        trans.modeInstallation,
        trans.modeNormal,
        trans.modeNormalSilent,
        trans.modeMultiple,
        trans.modeMultipleSilent
    }, selectedIndex, true, function(value)
        local entry = modeOrder[value]
        if entry == nil then return end
        
        -- v-1.7: Stummschaltung ausdruecklich bestaetigen lassen. Ohne "Ja"
        -- springt die Auswahl auf den vorherigen Stand zurueck.
        if entry[2] == 1 and silentAlarms == 0 then
            local answer = form.question(
                trans.silentWarnTitle,
                trans.silentWarnLine1,
                trans.silentWarnLine2,
                0, false, 0
            )
            if answer ~= 1 then
                form.reinit(1)
                return
            end
        end
        
        silentAlarms = entry[2]
        sMultFlight = entry[1]
        pStore.saveInt("sMultFlight", sMultFlight)
        pStore.saveInt("silentAlarms", silentAlarms)
        form.reinit(1)
    end)
    
    -- Motortyp
    form.addRow(2)
    form.addLabel({label = trans.type, width = 185})
    form.addSelectbox(engineOptions, sEngineType, false, function(value)
        sEngineType = value
        pStore.saveInt("sEngineType", value)
        change = true
        resetCountdown()  -- NEU: Countdown sofort aktualisieren bei Jet-Triebwerken
    end)
    
    -- Haupttank
    form.addRow(2)
    form.addLabel({label = trans.capa, width = 185})
    form.addIntbox(sCapacity, 0, 10000, 2000, 0, 25, function(value)
        sCapacity = value
        pStore.saveInt("sCapacity", value)
        change = true
    end)
    
    form.addRow(1)
    form.addLabel({label = trans.mL, font = FONT_MINI})
    
    -- Alternativer Tank
    form.addRow(2)
    form.addLabel({label = trans.other, width = 185})
    form.addIntbox(sAltCapacity, 0, 10000, 0, 0, 25, function(value)
        sAltCapacity = value
        pStore.saveInt("sAltCapacity", value)
        change = true
    end)
    
    -- Tank-Umschalter
    form.addRow(2)
    form.addLabel({label = trans.otherToggle, width = 185})
    form.addInputbox(sAccuSwitch, true, function(value)
        sAccuSwitch = value
        pStore.save("sAccuSwitch", value)
        change = true
    end)
    
    -- Schalter Typ (immer angezeigt)
    form.addRow(2)
    form.addLabel({label = trans.switchType, width = 170})
    form.addSelectbox({trans.switchType2Way, trans.switchTypeToggle}, sSwitchType + 1, true,
        function(value) 
            sSwitchType = value - 1
            pStore.saveInt("sSwitchType", sSwitchType)
        end)
    
    -- Drosselgeber
    form.addRow(2)
    form.addLabel({label = trans.throttleControl, width = 185})
    form.addInputbox(sThrustControl, true, function(value)
        sThrustControl = value
        pStore.save("sThrustControl", value)
        change = true
    end)
    form.addLabel({label = trans.prop, font = FONT_MINI})
    
    -- ========================================================================
    -- SEPARATOR
    -- ========================================================================
    form.addSpacer(320, 5)
    form.addRow(1)
    form.addLabel({label = trans.separator, font = FONT_MINI})
    
    -- ========================================================================
    -- * VERBRAUCH *
    -- ========================================================================
    form.addRow(1)
    form.addLabel({label = trans.consumption, font = FONT_BOLD})
    
    -- Hinweis: ~ = interpolierter Wert
    form.addRow(1)
    form.addLabel({label = trans.defaultHint, font = FONT_MINI})
    
    -- Drossel 100%
    form.addRow(2)
    local lbl100 = valueIsDefault.t100 and ("~" .. trans.throttle100) or (" " .. trans.throttle100)
    local lblIdx100 = form.addLabel({label = lbl100, width = 185})
    form.addIntbox(sThrust100, 0, 2000, 500, 0, 1, function(value)
        sThrust100 = value
        valueIsDefault.t100 = false
        form.setProperties(lblIdx100, {label = " " .. trans.throttle100})
        pStore.saveInt("sThrust100", value)
        saveDefaultBits()
        change = true
    end)
    
    -- Drossel 75%
    form.addRow(2)
    local lbl75 = valueIsDefault.t75 and ("~" .. trans.throttle75) or (" " .. trans.throttle75)
    local lblIdx75 = form.addLabel({label = lbl75, width = 185})
    form.addIntbox(sThrust75, 0, 2000, 375, 0, 1, function(value)
        sThrust75 = value
        valueIsDefault.t75 = false
        form.setProperties(lblIdx75, {label = " " .. trans.throttle75})
        pStore.saveInt("sThrust75", value)
        saveDefaultBits()
        change = true
    end)
    
    -- Drossel 50%
    form.addRow(2)
    local lbl50 = valueIsDefault.t50 and ("~" .. trans.throttle50) or (" " .. trans.throttle50)
    local lblIdx50 = form.addLabel({label = lbl50, width = 185})
    form.addIntbox(sThrust50, 0, 2000, 250, 0, 1, function(value)
        sThrust50 = value
        valueIsDefault.t50 = false
        form.setProperties(lblIdx50, {label = " " .. trans.throttle50})
        pStore.saveInt("sThrust50", value)
        saveDefaultBits()
        change = true
    end)
    
    -- Drossel 25%
    form.addRow(2)
    local lbl25 = valueIsDefault.t25 and ("~" .. trans.throttle25) or (" " .. trans.throttle25)
    local lblIdx25 = form.addLabel({label = lbl25, width = 185})
    form.addIntbox(sThrust25, 0, 2000, 125, 0, 1, function(value)
        sThrust25 = value
        valueIsDefault.t25 = false
        form.setProperties(lblIdx25, {label = " " .. trans.throttle25})
        pStore.saveInt("sThrust25", value)
        saveDefaultBits()
        change = true
    end)
    
    -- Drossel 0% (Leerlauf)
    form.addRow(2)
    local lbl00 = valueIsDefault.t00 and ("~" .. trans.throttle0) or (" " .. trans.throttle0)
    local lblIdx00 = form.addLabel({label = lbl00, width = 185})
    form.addIntbox(sThrust00, 0, 2000, 100, 0, 1, function(value)
        sThrust00 = value
        valueIsDefault.t00 = false
        form.setProperties(lblIdx00, {label = " " .. trans.throttle0})
        pStore.saveInt("sThrust00", value)
        saveDefaultBits()
        change = true
    end)
    
    form.addRow(1)
    form.addLabel({label = trans.mL, font = FONT_MINI})
    
    -- Angleichen: erscheint wenn mindestens 1 Wert gemessen ist
    local hasAnyMeasured = not valueIsDefault.t00 or not valueIsDefault.t25 or
                           not valueIsDefault.t50 or not valueIsDefault.t75 or
                           not valueIsDefault.t100
    
    if hasAnyMeasured then
        form.addRow(2)
        form.addLabel({label = trans.streamlineCalc, width = 220})
        form.addLink(function()
            local result = form.question(
                trans.streamlineQuestion,
                trans.streamlineInfo,
                trans.streamlineOverwrite,
                0, false, 1000)
            
            if result == 1 then
                calculateDefaults()
                saveDefaultBits()
                pStore.saveInt("sThrust100", sThrust100)
                pStore.saveInt("sThrust75", sThrust75)
                pStore.saveInt("sThrust50", sThrust50)
                pStore.saveInt("sThrust25", sThrust25)
                pStore.saveInt("sThrust00", sThrust00)
                change = true
                system.messageBox(trans.streamlineSuccess, 3)
                form.reinit(1)
            end
        end, {label = trans.streamlineButton, font = FONT_NORMAL, alignRight = true})
        
        form.addRow(1)
        form.addLabel({label = trans.streamlineHint, font = FONT_MINI})
    end
    
    -- ========================================================================
    -- SEPARATOR
    -- ========================================================================
    form.addSpacer(320, 5)
    form.addRow(1)
    form.addLabel({label = trans.separator, font = FONT_MINI})
    
    -- ========================================================================
    -- * WEITERE EINSTELLUNGEN *
    -- ========================================================================
    form.addRow(1)
    form.addLabel({label = trans.advancedSettings, font = FONT_BOLD})
    
    form.addRow(2)
    form.addLabel({label = trans.warn, width = 185})
    form.addIntbox(sMainWarn, 0, 75, 25, 0, 1, function(value)
        sMainWarn = value
        pStore.saveInt("sMainWarn", value)
    end)
    
    form.addRow(2)
    form.addLabel({label = trans.safety, width = 185})
    form.addInputbox(sSafetySwitch, true, function(value)
        sSafetySwitch = value
        pStore.save("sSafetySwitch", value)
        change = true
    end)
    
    form.addRow(2)
    form.addLabel({label = trans.reset, width = 185})
    form.addInputbox(sResetSwitch, true, function(value)
        sResetSwitch = value
        pStore.save("sResetSwitch", value)
        change = true
    end)
    form.addLabel({label = trans.toggle, font = FONT_MINI})
    
    form.addRow(2)
    form.addLabel({label = trans.report, width = 185})
    form.addInputbox(sReport, true, function(value)
        sReport = value
        pStore.save("sReport", value)
    end)
    
    -- Display Hintergrund
    form.addSpacer(320, 5)
    form.addRow(1)
    form.addLabel({label = trans.separator, font = FONT_MINI})
    
    form.addRow(2)
    form.addLabel({label = trans.displayBackground, width = 220})
    form.addSelectbox({trans.displayBgBlack, trans.displayBgWhite}, displayBgWhite + 1, true,
        function(value)
            displayBgWhite = value - 1
            pStore.saveInt("displayBgWhite", displayBgWhite)
        end)
    
    -- Footer
    form.addSpacer(320, 10)
    form.addRow(1)
    form.addLabel({label = APP_TITLE .. "  " .. trans.footerText, font = FONT_MINI})
    
    collectgarbage()
end

-- ============================================================================
-- FORMULAR INITIALISIERUNG - ROUTER
-- ============================================================================

initForm = function(subform)
    -- Wenn Grundkonfiguration noch nicht abgeschlossen ist, PreForm zeigen
    if sInitialSetupDone == 0 then
        initFormPre()
    else
        -- Sonst MainForm zeigen
        initFormMain()
    end
end

-- ============================================================================
-- INITIALISIERUNG
-- ============================================================================

init = function()
    for i = 0, 40 do t[i] = 0 end
    
    system.registerForm(1, MENU_MAIN, APP_TITLE, initForm)
    system.registerTelemetry(1, APP_TITLE, 2, printTelem)
    
    sThrustControl = system.pLoad("sThrustControl", nil)
    sEngineType = system.pLoad("sEngineType", 1)
    sCapacity = system.pLoad("sCapacity", 2000)
    sThrust100 = system.pLoad("sThrust100", 500)
    sThrust75 = system.pLoad("sThrust75", -1)
    sThrust50 = system.pLoad("sThrust50", -1)
    sThrust25 = system.pLoad("sThrust25", -1)
    sThrust00 = system.pLoad("sThrust00", 100)
    sMainWarn = system.pLoad("sMainWarn", 25)
    sSafetySwitch = system.pLoad("sSafetySwitch")
    sResetSwitch = system.pLoad("sResetSwitch")
    sMultFlight = system.pLoad("sMultFlight", 1)  -- Default: Installation
    sReport = system.pLoad("sReport")
    -- v-1.7: Neuer Integer-Schluessel in ganzen Millilitern, mit Rueckfall
    -- auf den alten. Der alte konnte wegen des Float-Problems zwar nie
    -- geschrieben werden, aber der Rueckfall kostet nichts und raeumt auf.
    local usedMl = system.pLoad("sUsedMl", nil)
    if usedMl ~= nil then
        sIntUsed = usedMl
    else
        local old = system.pLoad("sIntUsed", 0)
        sIntUsed = (type(old) == "number") and math.floor(old / 1000 + 0.5) or 0
        system.pSave("sIntUsed", nil)   -- alten Schluessel aufraeumen
    end
    if type(sIntUsed) ~= "number" or sIntUsed < 0 then sIntUsed = 0 end
    sAltCapacity = system.pLoad("sAltCapacity", 0)
    sAccuSwitch = system.pLoad("sAccuSwitch")
    sAltEn = system.pLoad("sAltEn", 0)
    sInitialSetupDone = system.pLoad("sInitialSetupDone", 0)
    sSwitchType = system.pLoad("sSwitchType", 0)  -- Default: 2-Way Switch
    displayBgWhite = system.pLoad("displayBgWhite", 0)
    -- v-1.7: Stummschaltung
    silentAlarms = system.pLoad("silentAlarms", 0)
    if silentAlarms ~= 0 and silentAlarms ~= 1 then silentAlarms = 0 end
    
    -- Default-Bits laden und Migration von altem -1 System
    local savedDefaultBits = system.pLoad("defaultBits", -1)
    
    if savedDefaultBits == -1 then
        -- Noch nie gespeichert: Migration oder Neuinstallation
        local allMiddleDefault = (sThrust75 < 0 and sThrust50 < 0 and sThrust25 < 0)
        
        if allMiddleDefault then
            -- Neuinstallation oder nie geaendert: alle Werte sind Defaults
            valueIsDefault = {t00=true, t25=true, t50=true, t75=true, t100=true}
        else
            -- Migration: -1 Werte sind Defaults, andere vom Benutzer
            valueIsDefault.t100 = false
            valueIsDefault.t75  = (sThrust75 < 0)
            valueIsDefault.t50  = (sThrust50 < 0)
            valueIsDefault.t25  = (sThrust25 < 0)
            valueIsDefault.t00  = false
        end
        -- Negative Werte durch interpolierte ersetzen
        calculateDefaults()
        -- Alle Werte und Bits speichern
        pStore.saveInt("sThrust100", sThrust100)
        pStore.saveInt("sThrust75", sThrust75)
        pStore.saveInt("sThrust50", sThrust50)
        pStore.saveInt("sThrust25", sThrust25)
        pStore.saveInt("sThrust00", sThrust00)
        saveDefaultBits()
    else
        -- Bereits migriert: Bits aus gespeichertem Wert rekonstruieren
        valueIsDefault.t00  = (savedDefaultBits % 2) >= 1
        valueIsDefault.t25  = (math.floor(savedDefaultBits / 2) % 2) >= 1
        valueIsDefault.t50  = (math.floor(savedDefaultBits / 4) % 2) >= 1
        valueIsDefault.t75  = (math.floor(savedDefaultBits / 8) % 2) >= 1
        valueIsDefault.t100 = (math.floor(savedDefaultBits / 16) % 2) >= 1
    end
    
    state = 0
    change = true
    resetCount = 0
    delay = 0
    lastAcsSwitchState = false
    LoopCount = 0
    addThrottle = 0
    avgThrottle = 0
    maxFuel = 1000000
    usedFuel = 0
    dispPercent = 100
    selTank = sCapacity
    currentFlowMl = 0
    totalUsedMl = 0
    
    resetAlarm()
    
    collectgarbage()
end

-- ============================================================================
-- HAUPTPROGRAMM
-- ============================================================================

setLanguage()
collectgarbage()

return {
    init = init,
    loop = loop,
    author = "Walter Loetscher",
    version = APP_VERSION,
    name = APP_NAME
}
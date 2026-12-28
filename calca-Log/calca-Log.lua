-- ============================================================================
-- calca-Log v-2.1 - Flugdaten-Recorder und Validierungs-Werkzeug
--
-- Für Jeti Sender mit freigegebenem Lua und Farbdisplays
-- Unterstützt DS/DC-24 (156x102px) und DS/DC-14/16 (151x69px)
--
-- DATENQUELLEN:
--   Drosselstellung, Spannung, Strom (gemessen+berechnet), Restkapazität,
--     berechnete Temperatur + Peak → aus calca-Plus (_G["calca-Plus_G"])
--   Temperatur (gemessen) → eigener Sensor in calca-Log
--
-- Liest Akku-Verzeichnis aus Apps/calca-Log/batteries.csv (am PC pflegen).
-- Akku im Formular wählen → Recording ist armiert. Sicherheits-Schalter:
-- EINGESCHALTET = gesichert (Antrieb steht), AUSGESCHALTET = scharf.
-- Recording startet auf der fallenden Flanke (scharf schalten).
--
-- Kühlungs-Skala 1-5 (persistent zwischen Flügen, Default 3).
--
-- CSV-Datei pro Flug in Apps/calca-Log/Logs/flight_NNN.csv mit 5 Hz.
-- Spalten v-1.9: t_ms, throttle, uRaw_cell, I_A(gem.), T_C(gem.),
--   capRem_pct, I_A_calc, T_C_calc, T_C_peak, c_dyn, uSmooth, armed
-- Aufzeichnung läuft nach Schalter-Sicherung weiter (Akku-Abkühlung), endet
-- erst bei Sender aus / Modellwechsel oder neuer fallender Flanke.
--
-- Autor: Walter Loetscher
-- Version: v-2.1 - Neu: Export-Tabelle _G["calca-Log_G"] für Display-Apps
--                  (calca-Deck), analog zu calca-Plus und calca-Box. Sie
--                  enthält die gemessene Temperatur des eigenen Sensors und
--                  den Zustand der Aufzeichnung (läuft / armiert / Fehler,
--                  Beginn, Anzahl Zeilen, Dateinummer, Akku). calca-Deck zeigt
--                  damit in der Variante "Plus, Box, Log" unten in der Mitte
--                  die Temperatur. Ab Firmware 6.03 bzw. 6.05 zusätzlich
--                  über declareGlobal("gCalcaLog", ...). Keine Änderung an
--                  Aufzeichnung, CSV-Format, Formular oder eigener Anzeige.
--
-- Version: v-2.0 - Umgebungstemperatur wird aus calca-Plus importiert
--                  (_G["calca-Plus_G"].ambientTemp), kein eigenes Eingabefeld
--                  mehr - so muss sie nur einmal (in calca-Plus) gesetzt werden
-- ============================================================================

collectgarbage()

-- ============================================================================
-- VERSIONS-KONSTANTEN
-- ============================================================================

local APP_VERSION = "v-2.1"
local APP_NAME    = "calca-Log"
local APP_TITLE   = APP_NAME .. " " .. APP_VERSION
local APP_AUTHOR  = "Walter Loetscher"

local LOG_DIR     = "Apps/calca-Log/Logs"      -- KEIN führender Slash für io.open/mkdir
local BATTERY_FILE = "Apps/calca-Log/batteries.csv"
local SAMPLE_MS   = 200    -- Sample-Periode (200 ms = 5 Hz)
local FLUSH_MS    = 5000   -- Datei alle 5 s flushen (Stromausfall-Sicherheit)

-- ============================================================================
-- EXPORT FÜR DISPLAY-APPS (v-2.1)
-- ----------------------------------------------------------------------------
-- Wird am Ende von loop() in jedem Durchlauf aufgefrischt (updateExport).
-- Andere Apps lesen nur. Über metadata.lastUpdate lässt sich prüfen, ob
-- calca-Log noch läuft.
-- ============================================================================
_G["calca-Log_G"] = {
    tempAssigned = false,   -- eigener Temperatursensor zugewiesen
    -- tempMeasured         -- gemessene Temperatur in °C; nil (fehlt), solange
                            -- kein gültiger Messwert vorliegt
    recState  = 0,          -- 0 = keine Aufzeichnung, 1 = Aufzeichnung läuft, 2 = Fehler
    armed     = false,      -- Akku gewählt und Schalter zugewiesen: Aufzeichnung
                            -- beginnt beim Scharfschalten
    recStart  = 0,          -- system.getTimeCounter() beim Start der Aufzeichnung
    samples   = 0,          -- geschriebene Zeilen der laufenden Aufzeichnung
    fileNo    = 0,          -- Nummer der laufenden bzw. letzten Datei
                            -- (flight_NNN.csv), 0 = noch keine Aufzeichnung
    batteryNo = "",         -- gewählter Akku, "" = keiner

    metadata = {
        version = APP_VERSION,
        programName = "calca-Log",
        lastUpdate = 0      -- system.getTimeCounter() beim letzten Update
    }
}

-- Vorbereitung auf die kommende Jeti-API (wie in calca-Plus und calca-Box):
-- der type()-Test fängt Firmwares ab, welche die Versionshürde nehmen, die
-- Funktion aber nicht kennen.
if type(declareGlobal) == "function"
   and ((system.getVersion() == "6.03") or (system.getVersion() >= "6.05")) then
    declareGlobal("gCalcaLog", _G["calca-Log_G"])
end

-- ============================================================================
-- LOKALE VARIABLEN
-- ============================================================================

local trans, lng

local function setLanguage()
    lng = system.getLocale()
    local f = io.readall("Apps/calca-Log/calca-Log.jsn")
    local obj = json.decode(f)
    if obj then
        trans = obj[lng] or obj[obj.default]
    end
end

-- Konfiguration (in pSave)
local motorSwitchInput   = nil
local nextFileNo         = 1
local selectedBatteryNo  = nil    -- z.B. "01" - oder nil wenn nichts gewählt

-- Eigener Temperatursensor (Drossel/Spannung/Strom kommen aus calca-Plus)
local tempSensorId    = nil
local tempParam       = nil

-- Aktuelle Messwerte (jeden loop aktualisiert, von writeSample + Telemetrie genutzt)
local meas_u_cell  = nil    -- Spannung pro Zelle (V)  - aus calca-Plus
local meas_I       = nil    -- Strom (A)               - aus calca-Plus
local meas_T       = nil    -- Temperatur (°C)         - eigener Sensor
local meas_thr     = nil    -- Drosselstellung (%)     - aus calca-Plus

-- Akku-Verzeichnis (aus batteries.csv geladen)
local batteries = {}              -- Liste {no, manufacturer, designation, cycles, c_eff}

-- Kühlungs-Skala 1-5 (persistent zwischen Flügen)
-- 1 = Keine Kühlung   (Akku isoliert eingebaut)
-- 2 = Schwache Kühlung
-- 3 = Normale Kühlung (Default)
-- 4 = Gute Kühlung
-- 5 = Starke Kühlung  (Akku im Propellerstrahl)
local COOL_MIN     = 1
local COOL_MAX     = 5
local COOL_DEFAULT = 3
local coolingSetting = COOL_DEFAULT     -- persistent in pSave

-- Umgebungstemperatur (v-2.0): wird aus calca-Plus importiert
-- (_G["calca-Plus_G"].ambientTemp) und nur im CSV-Header dokumentiert, damit
-- sie nicht zweimal eingetragen werden muss. Fallback 20 wenn calca-Plus fehlt.
local AMBIENT_DEFAULT = 20
local ambientTemp = AMBIENT_DEFAULT

-- Form-Komponenten-Indizes (für form.setProperties ohne reinit)
local fcBatteryDetails = nil      -- Label "X Zyklen, YC eff."

-- ============================================================================
-- CSV-PARSER FÜR AKKU-VERZEICHNIS
-- ============================================================================

-- Splittet eine CSV-Zeile, behält leere Felder bei (im Gegensatz zu gmatch)
local function splitCSV(s)
    local result = {}
    local pos    = 1
    while true do
        local nextComma = string.find(s, ",", pos, true)
        if nextComma then
            table.insert(result, string.sub(s, pos, nextComma - 1))
            pos = nextComma + 1
        else
            table.insert(result, string.sub(s, pos))
            break
        end
    end
    return result
end

-- Trimmt Whitespace
local function trim(s)
    return (string.gsub(s or "", "^%s*(.-)%s*$", "%1"))
end

-- Lädt das Akku-Verzeichnis aus der CSV-Datei
local function loadBatteries()
    batteries = {}
    
    local content = io.readall(BATTERY_FILE)
    if not content or content == "" then
        return  -- Datei fehlt oder leer
    end
    
    for line in string.gmatch(content, "([^\r\n]+)") do
        local trimmed = trim(line)
        -- Kommentare und leere Zeilen überspringen
        if trimmed ~= "" and string.sub(trimmed, 1, 1) ~= "#" then
            local fields = splitCSV(trimmed)
            if #fields >= 3 then
                local no       = trim(fields[1])
                local mfg      = trim(fields[2])
                local desig    = trim(fields[3])
                local cyclesS  = trim(fields[4] or "")
                local cEffS    = trim(fields[5] or "")
                
                if no ~= "" then
                    table.insert(batteries, {
                        no            = no,
                        manufacturer  = mfg,
                        designation   = desig,
                        cycles        = tonumber(cyclesS),  -- nil wenn leer
                        c_eff         = tonumber(cEffS)     -- nil wenn leer (= Nennwert)
                    })
                end
            end
        end
    end
end

-- Findet den Akku-Index (1-basiert in `batteries`) zur gespeicherten Nummer
-- Gibt nil zurück, wenn kein passender Akku im Verzeichnis steht
local function findBatteryByNo(no)
    if not no then return nil end
    for i, b in ipairs(batteries) do
        if b.no == no then return i end
    end
    return nil
end

-- Parst die Zellenzahl aus der Akku-Bezeichnung (z.B. "5300mAh 8S 35C" → 8)
local function parseCells(designation)
    if not designation then return nil end
    local s = string.match(designation, "(%d+)[sS]")
    return tonumber(s)
end

-- ============================================================================
-- SENSOR-LISTE (für Form-Dropdowns)
-- ============================================================================

local function getSensorList()
    local sensorList = {"..."}      -- Index 1 = kein Sensor
    local sensorData = {}
    local sensors = system.getSensors()
    if sensors then
        for _, sensor in ipairs(sensors) do
            if sensor.param > 0 then
                local sensorText = string.format("%s: %s (%s)",
                    sensor.sensorName or "?",
                    sensor.label or "?",
                    sensor.unit or "")
                table.insert(sensorList, sensorText)
                sensorData[#sensorList] = {id = sensor.id, param = sensor.param}
            end
        end
    end
    return sensorList, sensorData
end

-- ============================================================================
-- MESSUNG (eigene Sensoren, jeden loop aktualisiert)
-- ============================================================================

local function updateMeasurements()
    -- Drosselstellung, Spannung, Strom aus calca-Plus (Live-Block)
    meas_u_cell = nil
    meas_I      = nil
    meas_thr    = nil
    local now = system.getTimeCounter()
    local G = _G["calca-Plus_G"]
    if G and G.live then
        local L = G.live
        -- Frische prüfen (calca-Plus muss laufen)
        if L.timestamp_ms and (now - L.timestamp_ms) < 2000 then
            meas_u_cell = L.uRaw_cell
            meas_I      = L.I_A
            meas_thr    = L.throttle
        end
    end
    
    -- Temperatur aus eigenem Sensor (calca-Plus misst Temperatur künftig nicht)
    meas_T = nil
    if tempSensorId ~= nil and tempParam ~= nil then
        local s = system.getSensorByID(tempSensorId, tempParam)
        if s ~= nil and s.valid and s.value then
            meas_T = s.value
        end
    end
end

-- Laufzeit-Status
local recState         = 0    -- 0 = idle, 1 = recording, 2 = error
local recHandle        = nil  -- io.open Handle wenn aktiv
local recFileName      = ""   -- aktueller Dateiname
local recFileNo        = 0    -- Nummer der laufenden bzw. letzten Datei (v-2.1, nur Export)
local recStartTime     = 0    -- system.getTimeCounter() bei Aufzeichnungsstart
local recSampleCount   = 0
local nextSampleTime   = 0
local lastFlushTime    = 0
local lastSwitchState  = nil  -- letzte Schalterposition für Flankenerkennung
local errorMessage     = ""

-- Display-Geometrie (wird in Telemetrie ermittelt)
local isLargeDisplay = false

-- ============================================================================
-- SPEICHERN / LADEN
-- ============================================================================

local function saveSettings()
    system.pSave("motorSwitchInput", motorSwitchInput)
    system.pSave("cfg", { nextFileNo })
    system.pSave("battery", selectedBatteryNo or "")
    system.pSave("cooling", coolingSetting)
    -- Eigener Temperatursensor
    system.pSave("tempCfg", { tempSensorId or 0, tempParam or 0 })
end

local function loadSettings()
    motorSwitchInput = system.pLoad("motorSwitchInput", nil)
    local cfg = system.pLoad("cfg", 0)
    if type(cfg) == "table" then
        nextFileNo = cfg[1] or 1
    else
        nextFileNo = 1
    end
    if nextFileNo < 1 then nextFileNo = 1 end
    
    local b = system.pLoad("battery", "")
    if type(b) == "string" and b ~= "" then
        selectedBatteryNo = b
    else
        selectedBatteryNo = nil
    end
    
    -- Kühlung (persistent, Default 3 wenn nicht gesetzt oder ungültig)
    local c = system.pLoad("cooling", COOL_DEFAULT)
    if type(c) == "number" and c >= COOL_MIN and c <= COOL_MAX then
        coolingSetting = math.floor(c)
    else
        coolingSetting = COOL_DEFAULT
    end
    
    -- Eigener Temperatursensor
    local tc = system.pLoad("tempCfg", 0)
    if type(tc) == "table" then
        tempSensorId = (tc[1] or 0) == 0 and nil or tc[1]
        tempParam    = (tc[2] or 0) == 0 and nil or tc[2]
    end
end

-- ============================================================================
-- DATEINAMEN-HILFEN
-- ============================================================================

local function buildFileName(no)
    return string.format("%s/flight_%03d.csv", LOG_DIR, no)
end

-- Stellt sicher, dass /Apps/calca-Log/Logs existiert
local function ensureLogDir()
    -- io.mkdir ist seit FW 5.00 verfügbar; bei älteren Sendern muss der
    -- Ordner manuell angelegt werden. Wir versuchen mkdir und ignorieren
    -- den Rückgabewert (existiert bereits = ok).
    if io and io.mkdir then
        pcall(io.mkdir, LOG_DIR)
    end
end

-- ============================================================================
-- AUFZEICHNUNG STEUERN
-- ============================================================================

-- Fügt fehlenden Datums-/Zeitstempel im Header ein, falls verfügbar (DS-24 II)
local function dateTimeString()
    if system.getDateTime then
        local ok, dt = pcall(system.getDateTime)
        if ok and type(dt) == "table" and dt.year then
            return string.format("%04d-%02d-%02d %02d:%02d:%02d",
                dt.year, dt.mon or 0, dt.day or 0,
                dt.hour or 0, dt.min or 0, dt.sec or 0)
        end
    end
    return "n/a"
end

local function writeHeader()
    if not recHandle then return end
    
    -- calca-Plus Version (falls App parallel läuft, nur informativ)
    local plusVer = "n/a"
    local G = _G["calca-Plus_G"]
    if G and G.metadata then
        plusVer = tostring(G.metadata.version or "n/a")
    end
    
    -- v-2.0: Umgebungstemperatur aus calca-Plus importieren (Fallback 20),
    -- damit sie nur dort eingegeben werden muss
    if G and type(G.ambientTemp) == "number" then
        ambientTemp = G.ambientTemp
    end
    
    -- Aktuell ausgewählten Akku auflösen (Snapshot der Verzeichnis-Daten)
    local battNo, battMfg, battDesig, battCycles, battCEff = "n/a", "n/a", "n/a", "n/a", "n/a"
    local cells = "n/a"
    local capacity = "n/a"
    if selectedBatteryNo then
        battNo = selectedBatteryNo
        local idx = findBatteryByNo(selectedBatteryNo)
        if idx then
            local b = batteries[idx]
            battMfg    = b.manufacturer ~= "" and b.manufacturer or "n/a"
            battDesig  = b.designation  ~= "" and b.designation  or "n/a"
            battCycles = b.cycles and tostring(b.cycles) or "n/a"
            battCEff   = b.c_eff  and tostring(b.c_eff)  or "n/a"
            local c = parseCells(b.designation)
            if c then cells = tostring(c) end
            local cap = string.match(b.designation or "", "(%d+)[mM][aA][hH]")
            if cap then capacity = cap end
        end
    end
    
    io.write(recHandle, "# calca-Log " .. APP_VERSION .. "\n")
    io.write(recHandle, "# date: " .. dateTimeString() .. "\n")
    io.write(recHandle, "# battery_no: " .. battNo .. "\n")
    io.write(recHandle, "# battery_mfg: " .. battMfg .. "\n")
    io.write(recHandle, "# battery_designation: " .. battDesig .. "\n")
    io.write(recHandle, "# battery_cycles: " .. battCycles .. "\n")
    io.write(recHandle, "# battery_c_eff: " .. battCEff .. "\n")
    io.write(recHandle, "# cooling: " .. tostring(coolingSetting) .. "\n")
    io.write(recHandle, "# ambient_temp_c: " .. tostring(ambientTemp) .. "\n")
    io.write(recHandle, "# cells: " .. cells .. "\n")
    io.write(recHandle, "# capacity_mAh: " .. capacity .. "\n")
    io.write(recHandle, "# calca-Plus: " .. plusVer .. "\n")
    io.write(recHandle, "# sample_rate_hz: " .. tostring(1000 / SAMPLE_MS) .. "\n")
    io.write(recHandle, "# source: throttle/uRaw_cell/I_A(measured) = calca-Plus; T_C(measured) = calca-Log Sensor; I_A_calc/T_C_calc/T_C_peak/capRem_pct = calca-Plus (berechnet)\n")
    io.write(recHandle, "# columns: t_ms, throttle %, uRaw_cell V, I_A A (gemessen), T_C degC (gemessen), capRem_pct %, I_A_calc A (Modell), T_C_calc degC (Modell Oberflaeche), T_C_peak degC (Modell Kern/Peak), c_dyn (dynam. Belastbarkeits-C, ungefiltert), uSmooth V (geglaettete Zellspannung), armed (1=scharf/0=gesichert)\n")
    io.write(recHandle, "t_ms,throttle,uRaw_cell,I_A,T_C,capRem_pct,I_A_calc,T_C_calc,T_C_peak,c_dyn,uSmooth,armed\n")
end

local function closeRecording()
    if recHandle then
        pcall(function() io.close(recHandle) end)
        recHandle = nil
    end
    recState = 0
end

local function startRecording()
    -- Falls schon aktiv: alte Datei schliessen
    if recHandle then
        closeRecording()
    end
    
    ensureLogDir()
    
    local fname = buildFileName(nextFileNo)
    local f, err = io.open(fname, "w")
    if not f then
        recState     = 2
        errorMessage = tostring(err or "open failed")
        recHandle    = nil
        system.messageBox(trans.msgErrorOpen .. ": " .. errorMessage, 3)
        return
    end
    
    recHandle      = f
    recFileName    = fname
    recFileNo      = nextFileNo
    recState       = 1
    recStartTime   = system.getTimeCounter()
    recSampleCount = 0
    nextSampleTime = recStartTime
    lastFlushTime  = recStartTime
    errorMessage   = ""
    
    writeHeader()
    
    -- Counter inkrementieren und sofort speichern, damit kein Datei-Reuse
    -- bei Absturz/Reset zwischen Flügen passieren kann
    nextFileNo = nextFileNo + 1
    if nextFileNo > 999 then nextFileNo = 1 end
    saveSettings()
    
    system.messageBox(trans.msgStarted .. " #" .. tostring(nextFileNo - 1), 2)
end

-- ============================================================================
-- SAMPLING
-- ============================================================================

-- Formatiert einen Wert für CSV: nil → leer, Zahl mit fester Präzision
local function fmt(v, fmtStr)
    if v == nil then return "" end
    return string.format(fmtStr, v)
end

local function writeSample()
    if not recHandle then return end
    
    local now  = system.getTimeCounter()
    local t_ms = now - recStartTime
    
    -- Eigene Messwerte (in updateMeasurements jeden loop gesetzt)
    local thr = meas_thr
    local u   = meas_u_cell
    local i   = meas_I
    local t   = meas_T
    
    -- Scharf-Zustand (eigener Eingang). v-1.7: Schalter EIN = gesichert,
    -- AUS = scharf. Wir loggen "armed" (1 = scharf/Antrieb frei, 0 = gesichert),
    -- damit die Spalte konsistent "Motor aktiv möglich" bedeutet.
    local armed = nil
    if motorSwitchInput ~= nil then
        local v = system.getInputsVal(motorSwitchInput)
        if v ~= nil then armed = not (v > 0) end
    end
    
    -- Berechnete Restkapazität aus calca-Plus (zur Validierung), falls vorhanden.
    -- Frische-Check über live.timestamp_ms wenn vorhanden; sonst Wert direkt
    -- übernehmen (zukünftige calca-Plus hat evtl. keinen live-Block mehr).
    local capRem = nil
    local t_calc = nil       -- berechnete Oberflächentemperatur (calca-Plus v-4.x)
    local t_peak = nil       -- berechnete Peak-/Kerntemperatur (calca-Plus v-4.x)
    local i_calc = nil       -- berechneter Strom aus Drosselmodell (calca-Plus v-4.1)
    local c_dyn  = nil       -- dynamischer Belastbarkeits-C, ungefiltert (v-4.4)
    local usmooth = nil      -- geglättete Zellspannung (v-4.4)
    local G = _G["calca-Plus_G"]
    if G then
        local fresh = true
        if G.live and G.live.timestamp_ms then
            fresh = (now - G.live.timestamp_ms) < 2000
        end
        if fresh then
            capRem = G.remainingPercent
            if G.live then
                t_calc  = G.live.T_C
                t_peak  = G.live.T_C_peak
                i_calc  = G.live.I_A_calc
                c_dyn   = G.live.c_dyn
                usmooth = G.live.uSmooth
            end
        end
    end
    
    local swStr = ""
    if armed == true then  swStr = "1"
    elseif armed == false then swStr = "0" end
    
    -- v-1.9 Spalten:
    -- t_ms, throttle, uRaw_cell, I_A(gem.), T_C(gem.), capRem_pct,
    -- I_A_calc, T_C_calc, T_C_peak, c_dyn, uSmooth, armed
    local line = string.format("%d,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s\n",
        t_ms,
        fmt(thr,     "%.1f"),
        fmt(u,       "%.3f"),
        fmt(i,       "%.2f"),
        fmt(t,       "%.1f"),
        fmt(capRem,  "%.1f"),
        fmt(i_calc,  "%.2f"),
        fmt(t_calc,  "%.1f"),
        fmt(t_peak,  "%.1f"),
        fmt(c_dyn,   "%.1f"),
        fmt(usmooth, "%.3f"),
        swStr)
    
    -- Schreibfehler abfangen (z.B. SD voll)
    local ok = pcall(function() io.write(recHandle, line) end)
    if not ok then
        errorMessage = "write failed"
        recState     = 2
        closeRecording()
        return
    end
    
    recSampleCount = recSampleCount + 1
    
    -- Periodische Datensicherung: Da Jeti kein io.flush() kennt, schließen
    -- wir die Datei und öffnen sie im Append-Mode wieder. Das zwingt das OS,
    -- den Schreibpuffer aufs Medium zu schreiben.
    if (now - lastFlushTime) >= FLUSH_MS then
        pcall(function() io.close(recHandle) end)
        local f = io.open(recFileName, "a")
        if f then
            recHandle = f
        else
            -- Wiederöffnen fehlgeschlagen → Aufzeichnung beenden
            recHandle    = nil
            errorMessage = "reopen failed"
            recState     = 2
            return
        end
        lastFlushTime = now
    end
end

-- ============================================================================
-- EXPORT FÜR DISPLAY-APPS (v-2.1)
-- ============================================================================

-- Schreibt die gemessene Temperatur und den Zustand der Aufzeichnung in
-- _G["calca-Log_G"]. Liest nur Variablen, die loop() ohnehin führt - an der
-- Aufzeichnung selbst ändert sich nichts.
local function updateExport()
    local g = _G["calca-Log_G"]
    if type(g) ~= "table" then return end
    g.tempAssigned = (tempSensorId ~= nil and tempParam ~= nil)
    g.tempMeasured = meas_T
    g.recState     = recState
    g.armed        = (selectedBatteryNo ~= nil and motorSwitchInput ~= nil)
    g.recStart     = recStartTime
    g.samples      = recSampleCount
    g.fileNo       = recFileNo
    g.batteryNo    = selectedBatteryNo or ""
    if type(g.metadata) == "table" then
        g.metadata.lastUpdate = system.getTimeCounter()
    end
end

-- ============================================================================
-- HAUPT-LOOP
-- ============================================================================

local function loop()
    -- 0. Eigene Sensoren auslesen (für Aufzeichnung + Telemetrie)
    updateMeasurements()
    
    -- 1. Schalter-Flanke prüfen
    -- v-1.7: Polarität wie Motorsicherheits-Schalter — EINGESCHALTET = gesichert
    -- (Antrieb steht), AUSGESCHALTET = scharf. Recording startet auf der
    -- FALLENDEN Flanke (on → off = scharf schalten).
    if motorSwitchInput ~= nil then
        local v = system.getInputsVal(motorSwitchInput)
        if v ~= nil then
            local switchOn = v > 0          -- true = gesichert, false = scharf
            if lastSwitchState == nil then
                -- Beim ersten Mal nur Initialwert merken, NICHT triggern
                lastSwitchState = switchOn
            elseif (not switchOn) and lastSwitchState then
                -- FALLENDE Flanke (gesichert → scharf): neues Recording, sofern armiert
                -- Steigende Flanke (scharf → gesichert): nichts tun, Recording läuft
                -- weiter für Akku-Abkühlung. Datei wird erst beim destroy oder bei
                -- der nächsten fallenden Flanke geschlossen.
                if selectedBatteryNo then
                    startRecording()
                else
                    -- Nicht armiert: Akku im Formular auswählen
                    system.messageBox(trans.msgNoBattery, 2)
                end
            end
            lastSwitchState = switchOn
        end
    end
    
    -- 2. Sample-Tick
    if recState == 1 and recHandle then
        local now = system.getTimeCounter()
        if now >= nextSampleTime then
            writeSample()
            -- Driften vermeiden: feste Schrittweite ab letztem Sollzeitpunkt
            nextSampleTime = nextSampleTime + SAMPLE_MS
            -- Wenn schon stark im Rückstand (>3 Intervalle): zurücksetzen
            if (now - nextSampleTime) > (3 * SAMPLE_MS) then
                nextSampleTime = now + SAMPLE_MS
            end
        end
    end

    -- 3. Export für Display-Apps auffrischen (v-2.1)
    updateExport()
end

-- ============================================================================
-- DESTROY (Sender aus / Modellwechsel)
-- ============================================================================

local function destroy()
    closeRecording()
end

-- ============================================================================
-- TELEMETRIE-ANZEIGE
-- ============================================================================

local function printTelemetry(width, height)
    isLargeDisplay = (height > 90)
    
    -- Status-Linie
    local status = trans.statusIdle
    if recState == 1 then
        status = trans.statusRec
    elseif recState == 2 then
        status = trans.statusError
    elseif selectedBatteryNo and motorSwitchInput then
        status = trans.statusArmed
    end
    
    -- Welche Anzeige für die Kühlung:
    -- coolingSetting ist jetzt persistent → was angezeigt wird ist auch was
    -- aufgezeichnet wird. Kein recordedCooling-Workaround mehr nötig.
    local coolShort = tostring(coolingSetting)
    local coolLabels = { trans.cooling1, trans.cooling2, trans.cooling3, trans.cooling4, trans.cooling5 }
    local coolLong  = coolLabels[coolingSetting] or coolLabels[COOL_DEFAULT]
    
    if isLargeDisplay then
        -- Grosses Display (DS/DC-24 II): Mehr Platz
        lcd.drawText(0, 0, APP_NAME, FONT_BOLD)
        lcd.drawText(width - lcd.getTextWidth(FONT_BIG, status), 0, status, FONT_BIG)
        
        if recState == 1 then
            local elapsed = (system.getTimeCounter() - recStartTime) / 1000
            local mm = math.floor(elapsed / 60)
            local ss = math.floor(elapsed) % 60
            lcd.drawText(0, 22, string.format("%s: %02d:%02d  #%s  %s",
                trans.lblTime, mm, ss, selectedBatteryNo or "--", coolShort), FONT_NORMAL)
            lcd.drawText(0, 40, string.format("%s: %d", trans.lblSamples, recSampleCount), FONT_NORMAL)
            
            -- Aktuelle Datei
            local short = recFileName
            local sl = #short
            if sl > 20 then short = "..." .. string.sub(short, sl - 17) end
            lcd.drawText(0, 60, short, FONT_MINI)
            
            -- Eigene Messwerte (calca-Log Sensoren)
            local liveStr = string.format("%s %s %s",
                meas_u_cell and string.format("%.2fV", meas_u_cell) or "--",
                meas_I      and string.format("%.1fA", meas_I)      or "--",
                meas_T      and string.format("%.0f%sC", meas_T, "°") or "--")
            lcd.drawText(0, 78, liveStr, FONT_MINI)
            -- Berechnete Restkapazität aus calca-Plus rechts daneben (Validierung)
            local G = _G["calca-Plus_G"]
            if G and G.remainingPercent then
                local pctStr = string.format("%.0f%%", G.remainingPercent)
                lcd.drawText(width - lcd.getTextWidth(FONT_MINI, pctStr), 78,
                    pctStr, FONT_MINI)
            end
        else
            lcd.drawText(0, 22, string.format("Akku: %s", selectedBatteryNo or "--"), FONT_NORMAL)
            lcd.drawText(0, 42, string.format("%s: %s", trans.lblCooling, coolLong), FONT_NORMAL)
            lcd.drawText(0, 62, string.format("%s: %d", trans.lblNextFile, nextFileNo), FONT_MINI)
            if recState == 2 and errorMessage ~= "" then
                lcd.drawText(0, 82, errorMessage, FONT_MINI)
            end
        end
    else
        -- Kleines Display (DC/DS-14/16): Kompakt
        lcd.drawText(0, 0, APP_NAME .. " " .. status, FONT_BOLD)
        if recState == 1 then
            local elapsed = (system.getTimeCounter() - recStartTime) / 1000
            local mm = math.floor(elapsed / 60)
            local ss = math.floor(elapsed) % 60
            lcd.drawText(0, 18, string.format("#%s %s %02d:%02d  %dS  f%d",
                selectedBatteryNo or "--", coolShort, mm, ss, recSampleCount, nextFileNo - 1), FONT_NORMAL)
            
            lcd.drawText(0, 38, string.format("%s %s %s",
                meas_u_cell and string.format("%.2fV", meas_u_cell) or "--",
                meas_I      and string.format("%.1fA", meas_I)      or "--",
                meas_T      and string.format("%.0f%sC", meas_T, "°") or "--"),
                FONT_MINI)
        else
            lcd.drawText(0, 18, string.format("Akku: %s  %s: %s",
                selectedBatteryNo or "--", trans.lblCooling, coolLong), FONT_NORMAL)
            lcd.drawText(0, 38, string.format("f:%d", nextFileNo), FONT_MINI)
        end
    end
end

-- ============================================================================
-- FORMULAR
-- ============================================================================

local function initForm()
    -- ===== AKKU-AUSWAHL (zuoberst) =====
    form.addRow(2)
    form.addLabel({label = trans.lblBattery, width = 100})
    
    -- Selectbox-Liste aufbauen
    local battLabels = {trans.batteryNone}
    local currentIdx = 1
    if selectedBatteryNo then
        local idx = findBatteryByNo(selectedBatteryNo)
        if idx then
            currentIdx = idx + 1   -- +1 weil Index 1 = "(keiner)"
        end
    end
    for _, b in ipairs(batteries) do
        -- Kompakt formatiert: "01 - SLS XTRON 5000mAh"
        local desc = b.no
        if b.manufacturer ~= "" then desc = desc .. " - " .. b.manufacturer end
        if b.designation ~= ""  then desc = desc .. " " .. b.designation end
        table.insert(battLabels, desc)
    end
    
    form.addSelectbox(battLabels, currentIdx, true, function(value)
        if value == 1 then
            selectedBatteryNo = nil
        else
            local b = batteries[value - 1]
            if b then selectedBatteryNo = b.no end
        end
        saveSettings()
        form.reinit(1)   -- Form neu zeichnen, damit Detail-Zeile aktualisiert wird
    end, {width = 200})
    
    -- Detail-Zeile zum gewählten Akku
    if selectedBatteryNo then
        local idx = findBatteryByNo(selectedBatteryNo)
        if idx then
            local b = batteries[idx]
            local detail = ""
            if b.cycles then detail = tostring(b.cycles) .. " " .. trans.lblCycles end
            if b.c_eff then
                if detail ~= "" then detail = detail .. ", " end
                detail = detail .. tostring(b.c_eff) .. "C eff."
            end
            if detail == "" then detail = "-" end
            form.addRow(2)
            form.addLabel({label = "  " .. trans.lblBatteryDetails, width = 100, font = FONT_MINI})
            form.addLabel({label = detail, width = 200, font = FONT_MINI})
        else
            -- Akku-Nummer in Settings, aber nicht (mehr) im Verzeichnis
            form.addRow(1)
            form.addLabel({label = "  " .. trans.lblBatteryNotInList .. ": " .. selectedBatteryNo,
                           font = FONT_MINI})
        end
    end
    
    -- Hinweis falls Verzeichnis leer/fehlt
    if #batteries == 0 then
        form.addRow(1)
        form.addLabel({label = "  " .. trans.lblBatteryFileMissing, font = FONT_MINI})
    end
    
    -- ===== KÜHLUNGS-AUSWAHL 1-5 (persistent zwischen Flügen) =====
    form.addRow(2)
    form.addLabel({label = trans.lblCooling, width = 100})
    local coolLabels = {
        trans.cooling1,
        trans.cooling2,
        trans.cooling3,
        trans.cooling4,
        trans.cooling5
    }
    form.addSelectbox(coolLabels, coolingSetting, true, function(value)
        coolingSetting = value
        saveSettings()    -- JETZT persistent
    end, {width = 200})
    
    -- Umgebungstemperatur: v-2.0 kommt aus calca-Plus (kein eigenes Feld mehr)
    
    -- ===== EIGENER TEMPERATURSENSOR =====
    -- (Drosselstellung, Spannung, Strom kommen aus calca-Plus)
    local sensorList, sensorData = getSensorList()
    local curTempIdx = 1
    if tempSensorId and tempParam then
        for i = 2, #sensorList do
            local d = sensorData[i]
            if d and d.id == tempSensorId and d.param == tempParam then
                curTempIdx = i
                break
            end
        end
    end
    form.addRow(2)
    form.addLabel({label = trans.lblTempSensor, width = 150})
    form.addSelectbox(sensorList, curTempIdx, true, function(value)
        if value == 1 then
            tempSensorId = nil
            tempParam = nil
        else
            local d = sensorData[value]
            if d then tempSensorId = d.id; tempParam = d.param end
        end
        saveSettings()
    end, {width = 190})
    
    -- ===== MOTORSICHERHEITS-SCHALTER =====
    form.addRow(2)
    form.addLabel({label = trans.lblSwitch, width = 180})
    form.addInputbox(motorSwitchInput, false, function(value)
        motorSwitchInput = value
        lastSwitchState  = nil  -- Re-Init der Flankenerkennung
        saveSettings()
    end)
    
    -- ===== STATUS =====
    form.addSpacer(300, 5)
    form.addRow(2)
    form.addLabel({label = trans.lblStatus, width = 180})
    local statusText
    if recState == 1 then
        statusText = trans.statusRec
    elseif recState == 2 then
        statusText = trans.statusError
    elseif selectedBatteryNo and motorSwitchInput then
        statusText = trans.statusArmed
    else
        statusText = trans.statusIdle
    end
    form.addLabel({label = statusText, width = 120})
    
    -- Fehlermeldung anzeigen (falls vorhanden)
    if recState == 2 and errorMessage ~= "" then
        form.addRow(1)
        form.addLabel({label = "Err: " .. errorMessage, font = FONT_MINI})
    end
    
    -- Aktuelle Datei (falls aktiv)
    if recState == 1 then
        form.addRow(2)
        form.addLabel({label = trans.lblFile, width = 180})
        form.addLabel({label = string.format("flight_%03d.csv", nextFileNo - 1), width = 120})
        
        form.addRow(2)
        form.addLabel({label = trans.lblSamples, width = 180})
        form.addLabel({label = tostring(recSampleCount), width = 120})
    end
    
    -- Nächste Datei-Nr
    form.addRow(2)
    form.addLabel({label = trans.lblNextFile, width = 180})
    form.addLabel({label = string.format("flight_%03d.csv", nextFileNo), width = 120})
    
    -- Zähler-Reset
    form.addRow(2)
    form.addLabel({label = trans.lblResetCounter, width = 180})
    form.addLink(function()
        local result = form.question(trans.qResetCounter, trans.qResetWarn, "", 0, false, 1000)
        if result == 1 then
            nextFileNo = 1
            saveSettings()
            form.reinit(1)
        end
    end, {label = trans.btnReset, width = 120})
    
    -- Info / Pfad
    form.addSpacer(300, 5)
    form.addRow(1)
    form.addLabel({label = LOG_DIR, font = FONT_MINI})
    
    form.addRow(1)
    form.addLabel({label = trans.infoText, font = FONT_MINI})
    
    form.addRow(1)
    form.addLabel({label = APP_AUTHOR .. " - " .. APP_VERSION, font = FONT_MINI})
end

-- ============================================================================
-- INIT
-- ============================================================================

local function init()
    setLanguage()
    if not trans then return end
    
    loadSettings()
    loadBatteries()      -- Akku-Verzeichnis aus CSV laden
    ensureLogDir()
    
    system.registerForm(1, MENU_MAIN, APP_TITLE, initForm)
    system.registerTelemetry(1, APP_TITLE, 2, printTelemetry)
end

-- ============================================================================
-- EXPORT
-- ============================================================================

setLanguage()

return {
    init    = init,
    loop    = loop,
    destroy = destroy,
    author  = APP_AUTHOR,
    version = APP_VERSION,
    name    = APP_TITLE
}

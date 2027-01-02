-- ============================================================================
-- calca-Plus v-6.9 - Stromverbrauchsberechnung mit Messmodus und Datenimport
-- 
-- Für Jeti Sender mit freigegebenem Lua und Farbdisplays
-- Unterstützt DS/DC-24 (156x102px) und DS/DC-14/16 (151x69px)
-- 
-- Autor: Walter Loetscher
-- Version: v-6.9 - In der Liste "User Applications" des Senders steht beim
--                  Namen nicht mehr zusaetzlich die Version (sie steht dort
--                  schon in der Spalte "Version"; der Sender schnitt den
--                  langen Namen ab). Wie bei den anderen calca-Apps. Menue
--                  und Telemetriefenster heissen unveraendert
--                  "calca-Plus v-6.9". Am Verhalten aendert sich nichts.
-- Version: v-6.8 - metadata.lastUpdate der Export-Tabelle wird in jedem Loop
--                  aufgefrischt (bisher nur, solange Strom floss oder
--                  gespeichert wurde). Das neue Feld metadata.heartbeat =
--                  true zeigt das an: calca-Deck erkennt daran, ob
--                  calca-Plus noch laeuft. Aus der Sprachdatei sind 25
--                  Schluessel entfernt, die das Programm nicht benutzt.
--                  Am Verhalten aendert sich nichts. Keine neuen Locals
--                  auf Chunk-Ebene (weiterhin 190 von 200).
--
-- Version: v-6.7 - Die Funktionen getLongtermHysteresisInfluence und
--                  updateLongtermHysteresis hatten als einzige keine
--                  Vorwaertsdeklaration und lagen deshalb als echte
--                  Globale im gemeinsamen Lua-State aller Apps. Neu
--                  sind sie lokal wie alle anderen Funktionen. Am
--                  Verhalten aendert sich nichts.
--                  Zwei neue Locals auf Chunk-Ebene: neu 190 von 200.
--
-- Version: v-6.6 - Zwei Korrekturen fuer Modelle, bei denen der Empfaenger
--                  schon laeuft, wenn der Antriebsakku ein- oder ausgesteckt
--                  wird (eigene Empfaengerversorgung, z.B. Central Box):
--                  1) Startkapazitaet: Bisher wurde der allererste
--                     Spannungswert im gueltigen Bereich uebernommen. Beim
--                     Einstecken lag dieser Wert noch auf der Anstiegsrampe
--                     des Sensors (im Log 3.637 V, 0.5 s spaeter 3.843 V),
--                     das ergab 10 % statt 58 %. Neu wird gewartet, bis die
--                     Spannung 2 s lang nicht mehr gestiegen ist.
--                  2) Unplausibel tiefe Spannung (unter 2.80 V/Zelle, dieselbe
--                     Grenze wie bei den uRaw-Alarmen): Solche Werte kommen
--                     beim Abstecken (die Spannung klingt am Sensor langsam
--                     ab) und bei EX-Bus-Aussetzern als gueltige Messwerte
--                     an. Sie liefen bisher in die virtuelle Spannung und in
--                     uCorr, uSmooth fiel um bis zu 0.35 V und loeste den
--                     Kuckuck aus. Neu bleiben virtuelle Spannung, uCorr und
--                     damit uSmooth in dieser Zeit stehen. Damit rechnen
--                     auch die C-Raten-Korrektur (uDelta) und die Messung
--                     des Belastbarkeits-C nicht mehr mit solchen Werten.
--                     Die Anzeige von uRaw bleibt der Rohwert.
--                  Keine neuen Locals auf Chunk-Ebene (Zustand in uRawGuard).
--
-- Version: v-6.5 - Neues Export-Feld fuer Display-Apps (calca-Deck):
--                    cMaxEff  gemessener Belastbarkeits-C des Akkus, der
--                             Klammerwert neben dem C-Wert in der Anzeige
--                  Sonst keine Aenderung.
--
-- Version: v-6.4 - Zwei neue Export-Felder fuer Display-Apps (calca-Deck):
--                    voltageAlarm     Alarmschwelle der Zellspannung in V
--                    voltagePreAlarm  Voralarm (Alarmschwelle + 0.03 V)
--                  calca-Deck faerbt damit seinen Spannungsbalken. Sonst
--                  keine Aenderung.
--
-- Version: v-6.3 - Zwei neue Export-Felder fuer Display-Apps (calca-Deck):
--                    multipleFlights  true im Betriebsmodus "Mehrere Fluege"
--                    silent           true, wenn die Alarme stumm sind
--                  calca-Deck zeigt damit die Markierungen M und das
--                  Stumm-Symbol an. Sonst keine Aenderung.
--
-- Version: v-6.2 - Neues Export-Feld fuer Display-Apps (calca-Deck):
--                    throttlePercent  Drosselstellung 0..100 %, in jedem Loop
--                                     frisch; nil, solange kein Drosselgeber
--                                     zugewiesen ist
--                  calca-Deck zeigt damit die Drosselstellung neben dem
--                  Strombalken an. Keine Aenderung an Messung, Modell oder
--                  Verbrauchsrechnung, bestehende Export-Felder bleiben.
--
-- Version: v-6.1 - Drei neue Export-Felder fuer Display-Apps (calca-Deck):
--                    loadAtThrottle  Strom in A bei der aktuellen
--                                    Drosselstellung, auch bei gesichertem
--                                    Motor (was fliessen WUERDE, aus dem
--                                    Drosselmodell)
--                    loadAtFull      Strom in A bei Vollgas (Stuetzpunkt 100%)
--                    driveOff        true = Motor gesichert
--                  getCurrentConsumption() hat dafuer den optionalen Parameter
--                  ignoreSafety. Alle bisherigen Aufrufe sind unveraendert,
--                  die Verbrauchsrechnung ebenfalls. Keine neuen Locals auf
--                  Chunk-Ebene. Bestehende Export-Felder bleiben wie sie sind.
--
-- Version: v-6.0 - Vorschlaege von Holger Ahmels:
--                  1) Die 13 Einzel-Locals cached_* sind zu EINER Tabelle
--                     "cached" zusammengefasst. Das spart 12 Locals gegen das
--                     harte 200-Locals-Limit von Lua; der Zugriff heisst
--                     jetzt cached.uSmooth statt cached_uSmooth.
--                  2) Vorbereitung auf die kommende Jeti-API: die Export-
--                     Tabelle _G["calca-Plus_G"] wird ab Firmware 6.03 bzw.
--                     6.05 zusaetzlich ueber declareGlobal() bereitgestellt.
--                     Zusaetzlich wird geprueft, ob declareGlobal ueberhaupt
--                     existiert - sonst wuerde eine Firmware, welche die
--                     Versionshuerde nimmt die Funktion aber nicht kennt,
--                     beim Laden auf nil aufrufen und die App nicht starten.
--                     Auf aelteren Firmwares bleibt alles wie bisher.
--                  Keine funktionalen Aenderungen gegenueber v-5.9.
--
-- Version: v-5.9 - Robustheit der persistenten Daten (Fix "nur Basic Settings"):
--                  1) "initialSetupDone" als eigener Zustand entfernt - die
--                     Formularweiche haengt jetzt allein an throttleInput.
--                     Damit ist die Sackgasse (Flag 0, Drossel gesetzt,
--                     kein Weg zurueck ins Hauptformular) strukturell weg.
--                  2) Der Migrationszweig in loadSettings() ueberschreibt und
--                     loescht nur noch dann, wenn tatsaechlich alte Parameter
--                     gefunden werden. Ein Lesefehler bleibt folgenlos.
--                     Bei Verdacht auf Datenverlust: Schreibschutz + Meldung.
--                  3) Alle pSave-Aufrufe laufen ueber app.pSave*: Rueckgabewert
--                     wird geprueft, Fehler werden gemeldet.
--                  4) Typkorrektur - flightStartCapacity war ein Float und fuer
--                     pSave gar nicht darstellbar; defaultBits kam aus 2^n und
--                     war deshalb ebenfalls Float. Beides jetzt Integer.
--                     Tabellen werden immer mit voller Laenge geschrieben.
--
-- Version: v-5.8 - Bodenmessung vereinheitlicht: Die Aufteilung in "Bodenmessung
--                  Propeller" und "Bodenmessung Impeller" war ohne Wirkung - beide
--                  Modi liefen identisch ab und trugen dieselben Standwerte ins
--                  Formular ein; sie setzten danach nur den Reduktions-Modus. Neu
--                  gibt es nur noch EINE "Bodenmessung". Die Antriebsart wird dort
--                  gewaehlt, wo sie wirkt: bei "Stromreduktion Flug" mit Aus /
--                  Propeller / Impeller. Die Bodenmessung ueberschreibt diese
--                  Wahl nicht mehr. Anzeige der aktiven Reduktion weiterhin ueber
--                  das gelbe "C". Basiert auf v-5.7.
-- ============================================================================

-- ============================================================================
-- VERSIONS-KONSTANTEN (einzige Stelle für Versionsänderungen)
-- ============================================================================

local APP_VERSION = "v-6.9"
local APP_NAME = "calca-Plus"
local APP_TITLE = APP_NAME .. " " .. APP_VERSION
local APP_AUTHOR = "Walter Loetscher"
local APP_URL = "www.swiss-aerodesign.com"

-- ============================================================================
-- LOKALE VARIABLEN UND SPRACHUNTERSTÜTZUNG
-- ============================================================================

local trans11, lng

local function setLanguage()
    lng = system.getLocale()
    local file = io.readall("Apps/calca-Plus/calca-Plus.jsn")
    local obj = json.decode(file)
    if obj then
        trans11 = obj[lng] or obj[obj.default]
    end
    -- v-6.0: Speicher sofort freigeben. "file" ist der komplette Dateistring
    -- (rund 76 kB), "obj" die dekodierte Tabelle mit ALLEN 11 Sprachen. Nach
    -- der Zuweisung wird nur noch die eine Sprache gebraucht, auf die trans11
    -- zeigt - der Rest ist Muell. Beide Locals muessen dafuer ausdruecklich
    -- geleert werden: solange sie im Stack-Frame stehen, sind die Objekte fuer
    -- den GC erreichbar und collectgarbage() liefe wirkungslos.
    file = nil
    obj = nil
    collectgarbage()
end

-- ============================================================================
-- BETRIEBSMODUS-KONSTANTEN
-- ============================================================================

-- ============================================================================
-- STUMMSCHALTUNG (v-5.9)
-- ----------------------------------------------------------------------------
-- Externe Display-Apps koennen die Alarme selbst erzeugen. Damit es keine
-- Doppelansagen gibt, laesst sich die akustische Ausgabe dieser App abschalten.
--
-- WICHTIG - Designentscheidung: "Stumm" ist BEWUSST kein eigener Betriebsmodus,
-- sondern ein zusaetzliches Flag. OPERATION_MODES wird an 22 Stellen abgefragt;
-- neue Enum-Werte haetten jede davon betroffen und alle gespeicherten
-- Konfigurationen braeuchten eine Migration. Mit dem Flag verhaelt sich
-- "Normal Stumm" garantiert exakt wie "Normal".
-- Im Auswahlfeld erscheinen die Kombinationen trotzdem als eigene Eintraege.
-- ============================================================================

-- Der Haupt-Chunk liegt am Lua-Limit von 200 Locals - deshalb steckt alles
-- (Flag, Tonausgabe, Symbol) und weiter unten auch das robuste Speichern
-- (app.pSave...) in EINER Tabelle statt in mehreren Variablen.
local app = {}
app.silent = 0              -- 0 = Alarme aktiv, 1 = stumm

-- Alle Tonausgaben der App laufen ueber diese drei Wrapper.
-- Die globalen system.playX bleiben unangetastet - andere Apps auf dem
-- Sender duerfen davon nicht betroffen sein.
app.playFile = function(...)
    if app.silent == 0 then system.playFile(...) end
end
app.playNumber = function(...)
    if app.silent == 0 then system.playNumber(...) end
end
app.playBeep = function(...)
    if app.silent == 0 then system.playBeep(...) end
end

-- Kleines durchgestrichenes Lautsprechersymbol, 15x15, rot hinterlegt.
-- Muss aus einer Anzeigefunktion heraus aufgerufen werden (lcd-Kontext).
app.muteIcon = function(x, y)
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

local OPERATION_MODES = {
    NORMAL = 0,                 -- Normal: Reset bei Empfänger-Erkennung
    MULTIPLE_FLIGHTS = 1,       -- Mehrere Flüge: Kein Reset
    DATA_IMPORT_ELEC = 2,       -- Datenimport von calca-Elec
    MEASUREMENT_GROUND = 3,     -- Bodenmessung (sequenziell)
    MEASUREMENT_FLIGHT = 4      -- Flugmessung (beliebige Reihenfolge)
}

-- v-5.8: Der frühere Modus 5 (Bodenmessung Impeller) ist entfallen. Beim Laden
-- alter Einstellungen wird er auf die einheitliche Bodenmessung (3) migriert -
-- siehe loadSettings(). Bewusst keine eigene Migrations-Funktion: der Haupt-Chunk
-- liegt am Lua-Limit von 200 Locals.

-- v-5.8: Es gibt nur noch eine Bodenmessung.
local function isGroundMode(m)
    return m == OPERATION_MODES.MEASUREMENT_GROUND
end
local function isMeasurementMode(m)
    return isGroundMode(m) or m == OPERATION_MODES.MEASUREMENT_FLIGHT
end

-- ============================================================================
-- KONFIGURATIONS-KONSTANTEN
-- ============================================================================

-- Faktoren für automatische Stromwert-Berechnung
local CURRENT_FACTORS = {
    maxRate = 17.0,             -- Max C-Rate für Berechnung
    idle = 0.004,               -- Faktor für Leerlauf
    throttle25 = 0.08,          -- Faktor für 25% Gas
    throttle50 = 0.28,          -- Faktor für 50% Gas
    throttle75 = 0.66           -- Faktor für 75% Gas
}

-- Spannungskorrektur: Motor verbraucht weniger bei niedriger Spannung
local VOLTAGE_CORRECTION = {
    enabled = true,
    factor = 0.80,              -- Basisreduktion
    minVoltage = 0.10,          -- Min. Spannungsfaktor
    maxCorrection = 0.30        -- Max. Korrektur
}

-- Stromkorrektur: Stand vs. Flug (reduziert Stand-Messwerte im Flug)
-- v-4.5: Modus 0=Off, 1=Propeller, 2=Impeller. Propeller-Antriebe entlasten
-- im Flug stark (bis ~25% bei Vollgas), Impeller kaum (~5% bei Vollgas).
-- 'enabled' bleibt als abgeleitetes Flag erhalten (Anzeige "C").
-- v-5.8: Dies ist neu die EINZIGE Stelle, an der die Antriebsart gewählt wird.
-- Die Bodenmessung trägt unverändert die im Stand gemessenen Werte ins Formular
-- ein und lässt diese Wahl unangetastet.
local CURRENT_CORRECTION = {
    enabled = false,            -- abgeleitet: true wenn mode ~= 0
    mode = 0,                   -- 0=Off, 1=Propeller, 2=Impeller
    -- Faktoren bei 25 / 50 / 75 / 100 % Gas
    -- v-4.6: Propeller konservativer (~30% weniger Reduktion, Vollgas 0.83
    -- statt 0.75). Feinabgleich danach über die Prozent-Korrektur aller Werte.
    propFactors = {0.93, 0.90, 0.86, 0.83},   -- Propeller: moderate Entlastung
    impFactors  = {0.99, 0.98, 0.97, 0.95}    -- Impeller: geringe Entlastung
}

-- v-4.5: Reduktions-Modus setzen und abgeleitetes 'enabled'-Flag synchron halten
local function setReductionMode(m)
    CURRENT_CORRECTION.mode = m
    CURRENT_CORRECTION.enabled = (m ~= 0)
end

-- Prozentuale Korrektur aller Stromwerte
local PERCENTAGE_CORRECTION = {
    enabled = true,
    value = 0                   -- Wird nach Anwendung zurückgesetzt
}

-- Akku-Temperatur: physikalisches 2-Knoten-Modell (v-4.0)
-- Kalibriert aus 15 Flugaufzeichnungen (calca-Log) über 4 Modelle und
-- Kühlstufen 1, 2, 3 und 5. Median-Abweichung ~3°C.
--   Kern:       dT_core/dt = (I²·R_pack − k·(T_core − T_amb)) / C_th
--   Oberfläche: dT_surf/dt = (T_core − T_surf) / TAU_CS
-- T_surf entspricht der fühl-/messbaren Akku-Temperatur (Anzeige),
-- T_core der zu erwartenden Peak-Temperatur nach Motor-Aus (Alarm).
local TEMPERATURE_SETTINGS = {
    ambientTemp = 20.0,             -- Umgebungstemperatur (°C); v-4.5: aus
                                    -- ambientTempSetting (Formular), persistent
    maxTempDifference = 60.0,       -- Sicherheits-Obergrenze über Ambient
    tempVoltageMaxInfluence = 0.04, -- Max. Spannungseinfluss durch Temperatur
    -- Modell-Parameter (kalibriert):
    rSpecOhmAh = 0.022,             -- Fallback-Innenwiderstand: R_pack = rSpec*Zellen/Ah [Ohm]
    -- v-4.7: Der Innenwiderstand wird primär aus dem Belastbarkeits-C abgeleitet
    -- (Ri_Zelle = (U_voll - U_grenze)/(C*Ah)). U_voll nominal für diese Umrechnung:
    thermalUFull = 4.15,            -- nominale Vollladespannung/Zelle [V]
    -- v-5.4: Nur ein Teil des Spannungseinbruchs unter Dauerlast wird als
    -- Waerme frei. Der Belastbarkeits-Ri (full-sag) enthaelt auch die
    -- Konzentrations-Polarisation (reversibel, erholt sich nach Lastende);
    -- heizend wirkt der ohmsche Anteil plus ein Teil der Polarisation.
    -- Kalibriert an 8 Fluegen (Viper 6S Impeller, Extra 10S Propeller,
    -- 3 Akkutypen): mittlerer Peak-Fehler 1.1 Grad C.
    heatFactor = 0.6,               -- heizender Anteil des Belastbarkeits-Ri
    cthPerCellAh = 26.0,            -- Wärmekapazität: C_th = 26*Zellen*Ah [J/K]
    tauCoreSurf = 100.0,            -- Kern→Oberfläche Zeitkonstante [s]
    motorOnCurrent = 1.0            -- Strom-Schwelle [A] für "Motor läuft" (aktive Kühlung)
}

-- Kühlraten pro Stufe [1/min], normiert auf C_th: {aktiv (Motor läuft), passiv}
-- 1 = keine Kühlung (Schaumstoff), 3 = normal (Default), 5 = stark (Propellerstrahl)
local COOLING_RATES = {
    [1] = {0.004, 0.004},
    [2] = {0.030, 0.009},
    [3] = {0.140, 0.016},
    [4] = {0.400, 0.024},
    [5] = {0.900, 0.030}
}

-- UVirt-Filter: Glättet virtuelle Spannung
local UVIRT_FILTER = {
    filterFactor = 0.017,       -- Filterstärke (niedriger = glatter)
    enabled = true
}

-- UDelta-Stabilisierung: Dreistufige C-Rate-Korrektur während Flug
-- Arbeitet mit verbrauchs-relativen Schwellen (unabhängig vom Flug-Startwert).
-- Verteilt auf drei Korrekturen über den Flugverlauf, damit spätere warme Messungen
-- zu aggressive frühe kalte Korrekturen teilweise zurückholen können.
-- v-3.13: Load-Filter + Tot-Zone gegen Fehl-Korrekturen bei sehr tiefem Load
local UDELTA_STABILIZATION = {
    enabled = true,
    waitingCapacityPercent = 10.0,             -- Einschwingphase: Warten bis X% verbraucht
    correction1ConsumedPercent = 20.0,         -- 1. Korrektur nach 20% Verbrauch (kalt)
    correction2ConsumedPercent = 40.0,         -- 2. Korrektur nach 40% Verbrauch (warm)
    correction3ConsumedPercent = 60.0,         -- 3. Korrektur nach 60% Verbrauch (heiss)
    correction1Factor = 0.5,                   -- Gewicht 1. Korrektur
    correction2Factor = 1.0,                   -- Gewicht 2. Korrektur (Haupt-Korrektur)
    correction3Factor = 0.5,                   -- Gewicht 3. Korrektur
    correctionStrength = 0.10,                 -- v-3.15: halbiert (war 0.20) für sanftere Korrekturen
    minMeasurements = 100,                     -- Mindest-Messpunkte pro Messphase
    minCurrentFactorForMeasurement = 0.15,     -- v-3.13: Messung nur bei cf > 0.15
    deadzoneUDelta = 0.03                      -- v-3.13: |uDelta| unter Schwelle ignorieren
}

-- Hysterese: Spannungsanstieg nach Belastung
local HYSTERESIS_SETTINGS = {
    enabled = true,
    maxVoltage = 0.05,                  -- Max. Hysterese-Spannung
    activationCurrentFactor = 0.2,      -- Ab diesem Stromfaktor aktiv
    buildupTimeMinutes = 1.0,           -- Aufbauzeit
    decayTimeMinutes = 10.0             -- Abbauzeit
}

-- Langzeit-Hysterese: Hebt uSmooth im Flug an für realistischere Werte
local LONGTERM_HYSTERESIS_SETTINGS = {
    enabled = true,
    maxVoltage = 0.05,                  -- Max. Anhebung bei 0% Restkapazität
    decayTimeHours = 5.0                -- Abbauzeit zurück auf 0V
}

-- Load-Mittelung: Skaliert Hysterese mit typischer Belastung
-- Bei niedrigem Load entsteht physikalisch weniger Spannungserholung (Heizleistung ~I²)
local LOAD_AVERAGING = {
    enabled = true,
    filterFactor = 0.002,               -- Filter-α (τ≈25s bei 20Hz)
    activationCfMin = 0.05,             -- Nur updaten wenn cf > 0.05 (Motor läuft)
    scaleThreshold = 0.8,               -- Ab avgCf=0.8 voller Hysterese-Wert
    minScaleFactor = 0.0,               -- Minimum (bei quadr. Skalierung nicht nötig)
    exponent = 2.0                      -- Quadratisch: loadScale = (avgCf/thresh)²
}

-- UCorr-Stabilisierung: Intelligente Spannungskorrektur
local UCORR_STABILIZATION = {
    enabled = true,
    waitingCapacityPercent = 3.0,       -- Warten auf X% Verbrauch
    rampCapacityPercent = 10.0,         -- Rampe über X%
    throttleStableThreshold = 0.02,     -- Gas-Stabilität
    throttleStableTime = 1.5,           -- Zeit für stabil (s)
    timeConstant = 60.0,                -- Integrator-Zeitkonstante
    minWeight = 0.05,                   -- Min. Gewicht
    maxWeight = 1.0,                    -- Max. Gewicht
    historySize = 30                    -- Anzahl Historie-Werte
}

-- ============================================================================
-- SPANNUNGS-DROP-TABELLE
-- Format: {currentFactor, drop100%, drop90%, drop50%, drop20%}
-- v-3.14: drop100, drop90, drop50 mit Faktor 1.4, drop20 mit Faktor 1.2 erhöht.
--         Korrigiert systematische Unterschätzung bei mittlerer Restkapazität;
--         drop20 leicht angehoben für sanfteren Übergang bei 50% Rest.
-- ============================================================================

local VOLTAGE_DROP_TABLE = {
    {0.01, 0.000, 0.000, 0.000, 0.000},
    {0.04, 0.036, 0.028, 0.027, 0.017},
    {0.18, 0.183, 0.144, 0.129, 0.096},
    {0.36, 0.336, 0.255, 0.199, 0.137},
    {0.45, 0.354, 0.294, 0.286, 0.240},
    {0.50, 0.405, 0.333, 0.321, 0.268},
    {0.53, 0.437, 0.356, 0.343, 0.288},
    {0.55, 0.545, 0.451, 0.440, 0.358},
    {0.73, 0.725, 0.577, 0.522, 0.406},
    {1.00, 0.906, 0.708, 0.605, 0.455}
}

-- ============================================================================
-- LIPO-KAPAZITÄTSBESTIMMUNG
-- Format: {Spannung/Zelle, Kapazität%}
-- ============================================================================

local LIPO_TABLE_COLD = {
    {4.30, 105}, {4.20, 100}, {4.16, 99}, {4.1, 95}, {4.09, 90}, {4.04, 85}, {3.99, 80},
    {3.96, 75}, {3.93, 70}, {3.89, 65}, {3.85, 60}, {3.83, 55},
    {3.81, 50}, {3.80, 45}, {3.79, 40}, {3.78, 35}, {3.77, 30},
    {3.75, 25}, {3.72, 20}, {3.68, 15}, {3.64, 10}, {3.53, 5}, {3.42, 0}
}

local LIPO_TABLE_WARM = {
    {4.20, 105}, {4.15, 100}, {4.09, 95}, {4.02, 90}, {3.98, 85}, {3.93, 80},
    {3.90, 75}, {3.87, 70}, {3.84, 65}, {3.81, 60}, {3.79, 55},
    {3.77, 50}, {3.76, 45}, {3.74, 40}, {3.71, 35}, {3.69, 30},
    {3.685, 25}, {3.68, 20}, {3.66, 15}, {3.63, 10}, {3.53, 5}, {3.42, 0}
}

-- Berechnet theoretische Spannung aus Restkapazität
local function getTheoreticalVoltageFromCapacity(capacityPercent, useWarmTable)
    if capacityPercent <= 0 then return 3.42 end
    
    -- Tabelle wählen basierend auf useWarmTable Parameter
    local lipoTable = useWarmTable and LIPO_TABLE_WARM or LIPO_TABLE_COLD
    
    -- Extrapolation über 105% hinaus: Steigung zwischen 100% und 105% verwenden
    if capacityPercent > 105 then
        local v1, c1 = lipoTable[1][1], lipoTable[1][2]  -- z.B. 4.20V/4.30V, 105%
        local v2, c2 = lipoTable[2][1], lipoTable[2][2]  -- z.B. 4.15V/4.20V, 100%
        local slope = (v1 - v2) / (c1 - c2)  -- Steigung berechnen
        return v1 + slope * (capacityPercent - c1)  -- Linear extrapolieren
    end
    
    -- Lineare Interpolation in der Tabelle
    for i = 1, #lipoTable - 1 do
        local v1, c1 = lipoTable[i][1], lipoTable[i][2]
        local v2, c2 = lipoTable[i + 1][1], lipoTable[i + 1][2]
        
        if capacityPercent <= c1 and capacityPercent >= c2 then
            local factor = (capacityPercent - c2) / (c1 - c2)
            return v2 + factor * (v1 - v2)
        end
    end
    
    -- Fallback: Maximalwert der jeweiligen Tabelle
    return lipoTable[1][1]
end

-- Entscheidet basierend auf Temperatur, ob warme oder kalte Tabelle verwendet wird
-- Wird verwendet für Logik-Entscheidungen (z.B. Kalt-Alarm bei T<21°C)
local function shouldUseWarmTable(temperature)
    -- Schwellwerte für Tabellenwechsel
    local coldThreshold = 21.0  -- Unter 21°C: definitiv kalt
    local warmThreshold = 30.0  -- Über 30°C: definitiv warm
    
    if temperature <= coldThreshold then
        return false  -- Kalte Tabelle verwenden
    elseif temperature >= warmThreshold then
        return true   -- Warme Tabelle verwenden
    else
        -- Zwischen 21°C und 30°C: Linear interpolieren
        -- Bei 25.5°C ist der Übergang (50/50)
        local transitionFactor = (temperature - coldThreshold) / (warmThreshold - coldThreshold)
        return transitionFactor >= 0.5
    end
end

-- Mischfaktor 0..1 für sanften Übergang zwischen Kalt- und Warm-Tabelle (v-3.13)
-- 0.0 = komplett kalte Tabelle, 1.0 = komplett warme Tabelle
local function getWarmTableBlend(temperature)
    local coldThreshold = 21.0
    local warmThreshold = 30.0
    
    if temperature <= coldThreshold then return 0.0 end
    if temperature >= warmThreshold then return 1.0 end
    return (temperature - coldThreshold) / (warmThreshold - coldThreshold)
end

-- Berechnet theoretische Spannung mit sanftem Temperatur-Übergang (v-3.13)
-- Vermeidet den Sprung bei 25.5°C, der vorher in shouldUseWarmTable() entstand
local function getTheoreticalVoltageBlended(capacityPercent, temperature)
    local blend = getWarmTableBlend(temperature)
    
    -- Schnellpfad: keine Interpolation nötig wenn am Rand
    if blend <= 0.0 then
        return getTheoreticalVoltageFromCapacity(capacityPercent, false)
    elseif blend >= 1.0 then
        return getTheoreticalVoltageFromCapacity(capacityPercent, true)
    end
    
    -- Beide Tabellen abfragen und gewichtet mischen
    local voltageCold = getTheoreticalVoltageFromCapacity(capacityPercent, false)
    local voltageWarm = getTheoreticalVoltageFromCapacity(capacityPercent, true)
    return voltageCold * (1.0 - blend) + voltageWarm * blend
end

-- Berechnet Kapazität aus Spannung
local function interpolateCapacityFromVoltage(voltagePerCell, useWarmTable)
    local lipoTable = useWarmTable and LIPO_TABLE_WARM or LIPO_TABLE_COLD
    
    if voltagePerCell <= lipoTable[#lipoTable][1] then return lipoTable[#lipoTable][2] end
    
    -- Extrapolation über maximale Spannung hinaus
    if voltagePerCell > lipoTable[1][1] then
        local v1, c1 = lipoTable[1][1], lipoTable[1][2]  -- 4.20V, 105%
        local v2, c2 = lipoTable[2][1], lipoTable[2][2]  -- 4.15V, 100%
        local slope = (c1 - c2) / (v1 - v2)  -- Steigung berechnen
        local extrapolated = c1 + slope * (voltagePerCell - v1)
        return math.floor(extrapolated + 0.5)
    end
    
    -- Lineare Interpolation
    for i = 1, #lipoTable - 1 do
        local v1, c1 = lipoTable[i][1], lipoTable[i][2]
        local v2, c2 = lipoTable[i + 1][1], lipoTable[i + 1][2]
        
        if voltagePerCell <= v1 and voltagePerCell >= v2 then
            local factor = (voltagePerCell - v2) / (v1 - v2)
            return math.floor(c2 + factor * (c1 - c2) + 0.5)
        end
    end
    
    return 0
end

-- ============================================================================
-- TELEMETRIE-VARIABLEN
-- ============================================================================

local voltageSensorId = nil
local voltageParam = nil
local currentSensorId = nil
local currentParam = nil
-- (Temperatursensor in v-4.0 entfernt - Temperatur wird berechnet)
local batteryCells = 3

-- ============================================================================
-- PROGRAMM-VARIABLEN
-- ============================================================================

-- Akku-Konfiguration
local batteryCapacity1 = 2000
local batteryCapacity2 = 2000
local batteryCRate1 = 30
local batteryCRate2 = 30
local batteryCRateDyn = 30

-- v-4.1: Einheitliche Stromquelle und Belastbarkeits-C-Wert
local currentSourceIsSensor = false   -- true wenn aktueller Wert vom Stromsensor stammt
-- Belastbarkeits-C (Klammerwert): max. möglicher C-Wert, errechnet aus dem
-- Innenwiderstand (Spannungseinbruch unter Last). Theoretisch = Akku-Angabe;
-- ist er dauerhaft tiefer, ist der Akku schwächer/gealtert. Persistent.
local CMAX_U_LIMIT = 3.0    -- V/Zelle, Dauerlast-Grenzspannung (Belastbarkeits-Definition)
local CMAX_I_MIN   = 5.0    -- A, Mindeststrom für Ri-Akkumulation
local CMAX_II_MIN  = 5000.0 -- Mindest-ΣI² bevor Wert angezeigt wird (genug Lastdaten)
local CMAX_SOC_MIN  = 60.0   -- nur bei Restkapazität > 60% akkumulieren (volle Akku-
                            -- Definition; vermeidet Entladungs-Bias im Ri)
local CMAX_SHOW_SOC = 70.0   -- v-4.4: angezeigten/gespeicherten Wert erst ab
                            -- Restkapazität <= 70% aktualisieren. Der Wert driftet
                            -- glatt von hoch nach unten und konvergiert gegen 60%;
                            -- darüber wären die Anzeigen unrealistisch hoch.
local uRestCell   = 0.0     -- erfasste Ruhespannung pro Zelle (höchster Wert ohne Last)
local cMaxSumUI   = 0.0     -- Akkumulator Σ(ΔU·I)
local cMaxSumII   = 0.0     -- Akkumulator Σ(I²)
local cMaxEff     = 0.0     -- angezeigter/gespeicherter Belastbarkeits-C (gefiltert)
local cMaxCandidate = 0.0   -- v-4.4: ungefilterter Live-Wert (Export für calca-Log)
local batterySwitch = nil
local switchType = 1  -- 0 = Umschalter (2-Way), 1 = Momentschalter (Toggle)
local currentBattery = 1
local batteryCapacity = 2000
local batteryCRate = 30

-- Geber
local throttleInput = nil
local motorSwitchInput = nil
local capacityQueryInput = nil
local resetCapacityInput = nil

-- Stromverbrauchswerte (Ampere)
local currentValues = {
    idle = 0.13,
    low = 2.7,
    mid = 9.5,
    high = 22.4,
    full = 34.0
}

-- Tracking ob Stromwerte berechnet (true) oder manuell/gemessen (false) sind
-- Reihenfolge: {idle, low, mid, high, full}
local valueIsDefault = {true, true, true, true, true}

-- Temperatur-Modell (v-4.0): 2-Knoten-Zustand
local batteryTemperature  = 20.0   -- Oberflächentemperatur (Anzeige, Warm/Kalt-Tabellen)
local batteryTempCore     = 20.0   -- Kerntemperatur = erwartete Peak-Temperatur (Alarm)
local lastTemperatureUpdate = 0
local coolingSetting      = 3      -- Kühlungs-Skala 1-5 (1=keine, 3=normal, 5=stark)

-- Initialisierung
local isFirstRun = true
local defaultsCalculated = false

-- Betriebsmodus und Alarme
local operationMode = OPERATION_MODES.NORMAL

-- v-4.5: Umgebungstemperatur (Start-/Aussentemperatur fürs Wärmemodell).
-- Persistent; Default 20°C. Setzt TEMPERATURE_SETTINGS.ambientTemp.
local AMBIENT_TEMP_MIN     = -10
local AMBIENT_TEMP_MAX     = 45
local AMBIENT_TEMP_DEFAULT = 20
local ambientTempSetting   = AMBIENT_TEMP_DEFAULT
local mainAlarmPercent = 25
local displayBgWhite = 0  -- Display Hintergrund: 0=Schwarz (Default), 1=Weiss
local tempAlarmDegrees = 60
local uSmoothAlarmVoltage = 3.75
local uRawMinAlarmVoltage = 3.10           -- Absolutes Minimum pro Zelle
local uRawColdAlarmVoltage = 3.30          -- Minimum bei kaltem Akku (Anfangsphase)
-- v-5.7: Schutz gegen EX-Bus-Telemetrie-Aussetzer (Centralbox + Assist-Empfänger).
-- Bei dieser Konfiguration bricht die über EX-Bus übertragene Spannung sporadisch
-- für mehrere Sekunden auf physikalisch unmögliche Werte ein (in Logs bis 0.3 V/
-- Zelle bei Leerlauf und ~0 A, während uSmooth stabil bei 4 V bleibt). Solche
-- Werte lösten fälschlich den Kuckuck-Tiefspannungsalarm aus. In einer Tabelle
-- gebündelt (Konstanten + Entprell-Zeitstempel), um das 200-Local-Limit des
-- Hauptchunks nicht zu sprengen.
local uRawGuard = {
    plausibleMin = 2.80,       -- Werte darunter = Telemetrie-Glitch, für Alarme
                               -- verwerfen (echte Zelle liegt im Flug nie darunter)
    debounceMs   = 800,        -- Tiefspannung muss so lange ununterbrochen anliegen,
                               -- bevor der Alarm ertönt (filtert einzelne Lastspitzen-
                               -- Sags und Rest-Glitches im plausiblen Band; zeit-
                               -- basiert = loop-raten-unabhängig)
    minLowSince  = 0,          -- Zeitpunkt, seit dem uRaw <= Min-Schwelle anliegt
    coldLowSince = 0,          -- Zeitpunkt, seit dem uRaw <= Kalt-Schwelle anliegt
    -- v-6.6: Startkapazitaet erst aus einer eingeschwungenen Spannung bestimmen
    settleMs     = 2000,       -- so lange darf die Spannung nicht mehr gestiegen sein
    riseEps      = 0.004,      -- V/Zelle: mehr Anstieg heisst, die Rampe laeuft noch
    dropTol      = 0.06,       -- V/Zelle: liegt der Wert am Ende tiefer unter dem
                               -- Hoechstwert, war dieser ein Ausreisser -> neu warten
    capRef       = 0,          -- hoechster Wert seit Beginn der Wartezeit (V/Zelle),
                               -- 0 = Wartezeit laeuft nicht
    capSince     = 0,          -- Beginn der Wartezeit (Zeitstempel in ms)
}

-- v-6.6: Ist die gemessene Gesamtspannung als Zellspannung brauchbar?
-- Unter plausibleMin liegt sie nur beim Ein-/Abstecken des Akkus und bei
-- EX-Bus-Aussetzern; solche Werte duerfen nicht in uCorr und uSmooth laufen.
uRawGuard.usable = function(voltage)
    return voltage > 0 and batteryCells > 0
       and (voltage / batteryCells) >= uRawGuard.plausibleMin
end

-- Filter und Korrekturen
local uvirtFiltered = 0.0
local uCorrValue = 0.0
local uCorrIntegrator = 0.0

-- UCorr-Berechnung
local uVirtHistory = {}
local lastThrottleValue = 0
local throttleStableTime = 0
local lastUCorrUpdateTime = 0

-- Hysterese
local hysteresisValue = 0.0
local lastHysteresisUpdate = 0
local hysteresisActive = false

-- Langzeit-Hysterese
local longtermHysteresisValue = 0.0
local lastLongtermHysteresisUpdate = 0

-- Load-Mittelung (für last-abhängige Hysterese-Skalierung)
local avgCurrentFactor = 0.0

-- UDelta-Stabilisierung
local uDeltaSum = 0.0
local uDeltaCount = 0
local uDeltaState = "waiting"                   -- waiting → measuring → done
local flightStartCapacity = 0
local correctionsApplied = 0                    -- 0..3 Durchgänge angewendet

-- Status
local lastBatterySwitchState = false
local preAlarmPlayed = false
local mainAlarmPlayed = false
local fiftyPercentPlayed = false
local uvirtPreAlarmPlayed = false
local uvirtMainAlarmPlayed = false
local uRawMinAlarmPlayed = false
local uRawColdAlarmPlayed = false
-- v-5.7: Entprell-Zeitstempel liegen in uRawGuard.minLowSince/coldLowSince
-- (siehe Deklaration oben), um das 200-Local-Limit nicht zu überschreiten.
-- Persistente Trigger-Flags für Hintergrund-Anzeige nach Flug
local uRawMinAlarmTriggered = false        -- Rot: Tiefspannung am Flugende
local uRawColdAlarmTriggered = false       -- Blau: Kalter Akku am Flugbeginn
local tempAlarmPlayed = false

-- Verbrauch
local consumedCapacity = 0
local remainingPercent = 100
local lastCalculationTime = 0

-- Schalter-Status
local lastResetState = false
local lastCapacityQueryState = false

-- UI-Steuerung
local reinitTimer = 0
local reinitRequested = false

-- Empfänger-Erkennung
local rxVoltageLastState = 0
local rxConnectedTime = 0
local capacityDeterminationDone = false
local capacityDeterminationAttempts = 0
local capacityDeterminationMaxAttempts = 10

-- ============================================================================
-- MESSMODUS-VARIABLEN
-- ============================================================================

local measurementStep = 1
local measurementType = 0
local measurementWaitingFor10Percent = false
local measurementStartCapacity = 0
local measurementAnnouncementTimer = 0
local measurementLastAnnouncement = 0

-- Messstatus für 5 Punkte (0%, 25%, 50%, 75%, 100%)
local measurementStatus = {
    {percent = 0,   measured = false, samples = 0, allSamples = {}, settlingStartTime = 0, inRange = false},
    {percent = 25,  measured = false, samples = 0, allSamples = {}, settlingStartTime = 0, inRange = false},
    {percent = 50,  measured = false, samples = 0, allSamples = {}, settlingStartTime = 0, inRange = false},
    {percent = 75,  measured = false, samples = 0, allSamples = {}, settlingStartTime = 0, inRange = false},
    {percent = 100, measured = false, samples = 0, allSamples = {}, settlingStartTime = 0, inRange = false}
}

local measurementTotalSamples = 30      -- Gesamtanzahl Samples
local measurementBestSamples = 15       -- Beste N Samples verwenden
local measurementSettlingTimeMs = 300   -- Einschwingzeit
local measurementComplete = false
local measurementSummaryTimer = 0
local showMeasurementSummary = false
-- v-4.3: Auto-Abschluss der Flugmessung für Schalterantriebe.
-- Sind idle (0%) und full (100%) gemessen und wird 3 Minuten lang kein
-- Zwischenpunkt (25/50/75%) aktiv gemessen, schliesst die Messung ab.
local FLIGHT_MEAS_TIMEOUT_MS = 180000   -- 3 Minuten
local flightMeasTimeoutStart = 0        -- 0 = Timer nicht aktiv
local measuredCurrents = {0, 0, 0, 0, 0}

-- ============================================================================
-- v-4.8: STATISTISCHER MESSFLUG
-- Die Flugmessung loggt den ganzen Flug in 21 Bins à 5% Gasweg (0..100%).
-- Pro Bin: Anzahl Samples + Summe der auf 4.2V/Zelle normierten Ströme.
-- Die Normierung pro Sample kompensiert den Spannungsrückgang während des
-- Flugs; unterschiedliche Fluglagen (Steig-/Sinkflug) bei gleicher Knüppel-
-- stellung werden durch die Mittelung im Bin automatisch ausgeglichen.
-- Auswertung am Flugende: Sicherungsschalter 10s gesichert (bzw. ohne
-- Schalter: 3 Min Gas auf 0%). Fehlende Zielpunkte werden per Potenzgesetz
-- (I = a * x^n, wie beim Angleichen) aus den Nachbar-Bins berechnet.
-- ============================================================================

-- Konstanten, Zustand UND Funktionen in EINER Tabelle gebündelt (Lua-Limit:
-- max. 200 lokale Variablen pro Funktion - der Hauptchunk ist an der Grenze!)
-- v-5.1: Schalter-getriebener Messflug. Sammeln solange Sicherung SCHARF
-- (Schalter aus, Motor kann laufen), Auswertung sobald Sicherung wieder
-- GESICHERT (Schalter ein). Konvention wie in der ganzen App:
--   getInputsVal(motorSwitch) > 0  = gesichert (Schalter EIN, Motor aus)
--   getInputsVal(motorSwitch) <= 0 = scharf    (Schalter AUS, Motor bereit)
local fstat = {
    -- Konstanten
    NUM_BINS      = 21,        -- Bins bei 0,5,10,...,100%
    BIN_STEP      = 5,         -- Bin-Breite in %
    STABLE_TOL    = 4,         -- Knüppel gilt als "gehalten", wenn er sich seit
                               -- dem letzten Tick um <= 4% bewegt hat
    SETTLE_MS     = 1800,      -- v-5.6: Nach einer Gas-ABSENKUNG so lange keine
                               -- Samples aufnehmen, bis der Strom abgeklungen ist.
                               -- Der gemessene Strom hinkt der Knüppelstellung
                               -- nach (Motor/Impeller-Auslauf + Sensorträgheit):
                               -- der Knüppel steht sofort auf Leerlauf, der Strom
                               -- fällt aber erst über ~1-1.4s ab. Ohne diese Sperre
                               -- landen die Auslauf-Samples faelschlich im Leerlauf-
                               -- Bin und verfälschen ihn massiv (>1A statt ~0.05A).
                               -- Ein erneutes GASGEBEN hebt die Sperre sofort auf,
                               -- damit die echte Einschaltspitze erhalten bleibt.
    MIN_BIN       = 4,         -- Bin zählt zur Kurve ab N Samples
    END_CONFIRM_MS = 2000,     -- Schalter gesichert so lange = Messende
    MAX_PERIOD_MS  = 1800000,  -- 30 Min Maximaldauer (Segler!), dann Auto-Ende
    LOW_LAST_BIN   = 3,        -- "um 0%": Bins 1..3  = 0..10%
    HIGH_FIRST_BIN = 19,       -- "um 100%": Bins 19..21 = 90..100%
    ENDPOINT_MIN   = 6,        -- Mindest-Samples je Endbereich für gültige Kurve
    -- Zustand
    counts      = {},          -- [1..21] Anzahl Samples pro Bin
    sums        = {},          -- [1..21] Summe (normierter) Ströme pro Bin
    total       = 0,           -- Samples gesamt
    started     = false,       -- Sicherung war schon einmal scharf (Sammeln aktiv)
    startTime   = 0,           -- Zeitpunkt des Sammelbeginns (für 30-Min-Limit)
    prevThrottle = nil,        -- v-5.3: Gasposition des letzten Ticks (Halte-Erkennung)
    settleUntil  = 0,          -- v-5.6: Zeitpunkt, bis zu dem nach Gas-Absenkung
                               -- keine Samples aufgenommen werden (Strom klingt ab)
    endSince    = 0,           -- Zeitpunkt, seit dem Schalter gesichert ist (0 = nicht)
    direct      = {false, false, false, false, false},  -- (Kompatibilität: nach Auswertung alle true)
    pending     = nil,         -- v-5.5: ausgewertete 5 Werte, warten auf Ja/Nein-Übernahme
    -- Cache für die Telemetrie-Anzeige (Berechnung NUR in loop()!)
    binCovered  = {},          -- [1..21] hat Bin genug Samples? (Abdeckungs-Balken)
    lowOk       = false,       -- Daten um 0% vorhanden?
    highOk      = false        -- Daten um 100% vorhanden?
}

-- ============================================================================
-- CACHE-VARIABLEN FÜR TELEMETRIE-ANZEIGE
-- KRITISCH: Diese werden in loop() berechnet, damit Berechnungen IMMER laufen!
-- ============================================================================

-- v-6.0: 13 Einzel-Locals durch EINE Tabelle ersetzt (Holger-Vorschlag).
-- Spart 12 Locals gegen das 200-Locals-Limit von Lua.
local cached = {
    theoreticalVoltage          = 0.0,
    virtualVoltage              = 0.0,
    voltageDrop                 = 0.0,
    tempVoltageInfluence        = 0.0,
    hysteresisInfluence         = 0.0,
    longtermHysteresisInfluence = 0.0,
    uDelta                      = 0.0,
    uCorr                       = 0.0,
    uSmooth                     = 0.0,
    currentFactor               = 0.0,
    currentCurrent              = 0.0,
    telVoltage                  = 0.0,
    uRaw                        = 0.0
}

-- ============================================================================
-- FORWARD-DEKLARATIONEN
-- Funktionen müssen vor Aufruf definiert sein!
-- ============================================================================

local saveSettings
local updateGlobalData
local loadSettings
local getCurrentConsumption
local checkReceiverConnection
local getVoltageFromTelemetry
local getCurrentFromTelemetry
local getEffectiveCurrent
local calculateVirtualVoltagePerCell
local calculateAndManageUDelta
local calculateUSmooth
local getTemperatureVoltageInfluence
local getHysteresisVoltageInfluence
local getLongtermHysteresisInfluence   -- v-6.7: war global
local getVoltageDrop
-- v-5.9: "initialSetupDone" wurde als eigener Zustand ENTFERNT.
-- Einzige Wahrheitsquelle fuer "Grundkonfiguration fertig" ist jetzt
-- (throttleInput ~= nil). Damit koennen Flag und Drossel nicht mehr
-- auseinanderlaufen -> das war die Ursache des "nur Basic Settings"-Bugs.
-- In battCfg[8] wird der abgeleitete Wert weiterhin mitgeschrieben,
-- damit aeltere Versionen die Daten noch lesen koennen.
local initFormPre
local initFormMain
local getUCorr
local performDataImportFromElec
local measurementLoop
local updateBatteryTemperature
local calculateDynamicCRate
local updateHysteresisVoltage
local updateLongtermHysteresis         -- v-6.7: war global
local updateUCorr
local updateLiveTelemetry

-- ============================================================================
-- GLOBALE VARIABLE FÜR DATEN-EXPORT
-- Ermöglicht Datenaustausch mit anderen calca-Apps
-- ============================================================================

_G["calca-Plus_G"] = {
    batteryCapacity = 0,
    batteryCapacity1 = 2000,
    batteryCapacity2 = 2000,
    batteryCRate1 = 30,
    batteryCRate2 = 30,
    batteryCRateDyn = 30,
    currentBattery = 1,
    batteryCells = 3,
    batteryCRate = 30,
    remainingPercent = 100,
    consumedCapacity = 0,
    actualCurrent = 0.0,        -- v-5.8: aktuell fliessender Strom in A (Anzeige-Istwert)
    loadAtThrottle = 0.0,       -- v-6.1: Strom in A bei aktueller Drosselstellung, auch wenn gesichert
    loadAtFull = 0.0,           -- v-6.1: Strom in A bei Vollgas
    driveOff = false,           -- v-6.1: true = Motor gesichert
    -- throttlePercent          -- v-6.2: Drosselstellung 0..100 %; nil (fehlt), solange kein Drosselgeber zugewiesen ist
    multipleFlights = false,    -- v-6.3: true im Betriebsmodus "Mehrere Fluege"
    silent = false,             -- v-6.3: true, wenn die Alarme stumm sind
    voltageAlarm = 3.75,        -- v-6.4: Alarmschwelle der Zellspannung in V
    voltagePreAlarm = 3.78,     -- v-6.4: Voralarm der Zellspannung in V (Alarmschwelle + 0.03)
    cMaxEff = 0.0,              -- v-6.5: gemessener Belastbarkeits-C (Klammerwert der Anzeige)
    uSmooth = 0.0,              -- v-5.8: geglaettete Ruhespannung pro Zelle in V (Anzeigewert, gross oben links)
    batteryTempCore = 20.0,     -- v-5.8: Akku-Kerntemperatur in °C (Anzeigewert, Klammerwert)
    mainAlarmPercent = 25,
    preAlarmPercent = 30,
    
    currentValues = {
        idle = 0.5,
        low = 8.0,
        mid = 15.0,
        high = 25.0,
        full = 35.0
    },
    
    inputs = {
        throttleInput = nil,
        batterySwitch = nil,
        switchType = 1,             -- 0 = 2-Way, 1 = Toggle (Default: Toggle)
        motorSwitchInput = nil,
        capacityQueryInput = nil,
        resetCapacityInput = nil
    },
    
    telemetry = {
        voltageSensorId = nil,
        voltageParam = nil,
        currentSensorId = nil,
        currentParam = nil
    },
    
    -- Live-Roh-Telemetrie für externe Aufzeichnung (calca-Log)
    -- Wird einmal pro loop() aktualisiert. nil = Sensor ungültig oder nicht zugewiesen.
    live = {
        timestamp_ms = 0,        -- system.getTimeCounter() bei letztem Update
        uRaw_cell    = nil,      -- Spannung pro Zelle (V)
        I_A          = nil,      -- Strom (A) - gemessen vom Sensor
        I_A_calc     = nil,      -- Strom (A) - berechnet aus Drosselmodell (v-4.1)
        T_C          = nil,      -- Akkutemperatur (°C) - v-4.0: berechnet (Oberfläche)
        T_C_peak     = nil,      -- erwartete Peak-Temperatur (°C) - v-4.0: berechnet (Kern)
        throttle     = nil,      -- Drosselstellung (-100..+100)
        motorSwitch  = nil,      -- Motorsicherheit: true=safe, false=ready
        c_dyn        = nil,      -- v-4.4: dynamischer Belastbarkeits-C (ungefiltert)
        uSmooth      = nil       -- v-4.4: geglättete Zellspannung (V)
    },
    
    corrections = {
        currentCorrectionEnabled = false,   -- abgeleitet (Rückwärts-Kompatibilität)
        currentCorrectionMode = 0,          -- v-5.8: 0=Aus, 1=Propeller, 2=Impeller
        percentageCorrectionValue = 0
    },
    
    valueIsDefault = {true, true, true, true, true},
    
    ambientTemp = 20,            -- v-4.6: Umgebungstemperatur (°C) für calca-Log
    
    metadata = {
        -- v-5.8: Version wird automatisch aus APP_VERSION uebernommen.
        -- updateGlobalData() haelt sie zusaetzlich aktuell.
        version = APP_VERSION,
        programName = "calca-Plus",
        lastUpdate = 0,
        heartbeat = true         -- v-6.8: lastUpdate wird in jedem Loop aufgefrischt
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
	declareGlobal("gCalcaPlus", _G["calca-Plus_G"])
end
-- <<<<<

-- ============================================================================
-- DATENÜBERNAHME-FUNKTIONEN
-- Import von calca-Elec
-- ============================================================================

local function importDataFromElec()
    if not _G["calca-Elec_G"] then
        return false, "calca-Elec ist nicht aktiv"
    end
    
    local sourceData = _G["calca-Elec_G"]
    
    if not sourceData.batteryCapacity or sourceData.batteryCapacity <= 0 then
        return false, "Keine gültigen Daten verfügbar"
    end
    
    return true, sourceData
end

-- Erstellt Vorschau-Text für Datenimport
local function showDataImportPreview(sourceData, sourceName)
    local cellInfo = sourceData.batteryCells and string.format(" (%dS)", sourceData.batteryCells) or ""
    local cRateInfo = sourceData.batteryCRate and string.format(", %dC", sourceData.batteryCRate) or ""
    
    return string.format(
        "DATENÜBERNAHME VON %s\n\n" ..
        "Folgende Daten werden übernommen:\n\n" ..
        "â€¢ Akku %d: %d mAh%s%s\n" ..
        "â€¢ Verbrauch: %.0f mAh (%.0f%%)\n" ..
        "â€¢ Hauptalarm: %d%%\n" ..
        "â€¢ Stromwerte: %.1f/%.1f/%.1f/%.1f/%.1fA\n\n" ..
        "ACHTUNG: Alle eigenen Einstellungen\n" ..
        "werden überschrieben!\n\n" ..
        "Geber-Zuweisungen bleiben erhalten.",
        sourceName,
        sourceData.currentBattery or currentBattery,
        sourceData.batteryCapacity or 0,
        cellInfo,
        cRateInfo,
        sourceData.consumedCapacity or 0,
        sourceData.remainingPercent or 100,
        sourceData.mainAlarmPercent or 25,
        (sourceData.currentValues and sourceData.currentValues.idle) or 0,
        (sourceData.currentValues and sourceData.currentValues.low) or 0,
        (sourceData.currentValues and sourceData.currentValues.mid) or 0,
        (sourceData.currentValues and sourceData.currentValues.high) or 0,
        (sourceData.currentValues and sourceData.currentValues.full) or 0
    )
end

-- Führt Datenimport von calca-Elec durch
performDataImportFromElec = function()
    local success, sourceDataOrMessage = importDataFromElec()
    
    if not success then
        system.messageBox("Fehler: " .. sourceDataOrMessage, 3)
        operationMode = OPERATION_MODES.NORMAL
        saveSettings()
        return
    end
    
    local sourceData = sourceDataOrMessage
    local previewText = showDataImportPreview(sourceData, "CALCA-ELEC")
    local result = form.question(
        "DATENÜBERNAHME BESTÄTIGEN?", 
        previewText,
        "Alle eigenen Daten werden überschrieben!",
        0, false, 1000
    )
    
    if result ~= 1 then
        system.messageBox("Datenübernahme abgebrochen", 2)
        operationMode = OPERATION_MODES.NORMAL
        saveSettings()
        return
    end
    
    -- Akku-Daten übernehmen
    if sourceData.currentBattery then currentBattery = sourceData.currentBattery end
    
    if currentBattery == 1 then
        batteryCapacity1 = sourceData.batteryCapacity
    else
        batteryCapacity2 = sourceData.batteryCapacity
    end
    batteryCapacity = sourceData.batteryCapacity
    
    if sourceData.batteryCapacity1 then batteryCapacity1 = sourceData.batteryCapacity1 end
    if sourceData.batteryCapacity2 then batteryCapacity2 = sourceData.batteryCapacity2 end
    if sourceData.batteryCells then batteryCells = sourceData.batteryCells end
    
    -- Verbrauch übernehmen
    if sourceData.consumedCapacity then consumedCapacity = sourceData.consumedCapacity end
    if sourceData.remainingPercent then remainingPercent = sourceData.remainingPercent end
    if sourceData.mainAlarmPercent then mainAlarmPercent = sourceData.mainAlarmPercent end
    
    -- Stromwerte übernehmen
    if sourceData.currentValues then
        currentValues.idle = sourceData.currentValues.idle or currentValues.idle
        currentValues.low = sourceData.currentValues.low or currentValues.low
        currentValues.mid = sourceData.currentValues.mid or currentValues.mid
        currentValues.high = sourceData.currentValues.high or currentValues.high
        currentValues.full = sourceData.currentValues.full or currentValues.full
    end
    
    -- valueIsDefault-Status übernehmen (berechnet/gemessen)
    if sourceData.valueIsDefault then
        for i = 1, 5 do
            valueIsDefault[i] = sourceData.valueIsDefault[i] or false
        end
    else
        -- Ältere calca-Elec Version ohne valueIsDefault: alle als nicht-Standard markieren
        valueIsDefault = {false, false, false, false, false}
    end
    
    -- Geber nur übernehmen wenn nicht gesetzt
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
    
    -- Korrekturen übernehmen
    if sourceData.corrections then
        -- v-5.8: Bevorzugt den Modus (0/1/2); ältere calca-Elec-Versionen liefern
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
    
    -- Alarm-Flags setzen
    local preAlarmPercent = mainAlarmPercent + 5
    preAlarmPlayed = remainingPercent <= preAlarmPercent
    mainAlarmPlayed = remainingPercent <= mainAlarmPercent
    fiftyPercentPlayed = remainingPercent <= 50
    
    -- v-5.9: Kein eigenes Setup-Flag mehr noetig - sobald throttleInput
    -- gesetzt ist, zeigt initForm() automatisch das vollstaendige Formular.
    
    system.messageBox("Daten von calca-Elec erfolgreich übernommen!", 3)
    
    operationMode = OPERATION_MODES.NORMAL
    saveSettings()
    
    reinitTimer = system.getTimeCounter() + 500
    reinitRequested = true
end

-- ============================================================================
-- MESSMODUS-FUNKTIONEN
-- ============================================================================

-- Akustisches Feedback bei Messung
local function signal(targetPercent, currentPercent)
    local diff = math.abs(currentPercent - targetPercent)
    
    if diff <= 1 then 
        app.playFile("/Apps/calca-Plus/ping100.wav", AUDIO_IMMEDIATE)
    elseif diff == 2 then
        app.playFile("/Apps/calca-Plus/ping80.wav", AUDIO_IMMEDIATE)
    elseif diff == 3 then
        app.playFile("/Apps/calca-Plus/ping78.wav", AUDIO_IMMEDIATE)
    elseif diff == 4 then
        app.playFile("/Apps/calca-Plus/ping76.wav", AUDIO_IMMEDIATE)
    elseif diff == 5 or diff == 6 then
        app.playFile("/Apps/calca-Plus/silence.wav", AUDIO_IMMEDIATE)
    end
end

-- Setzt Messung zurück
local function resetMeasurement()
    measurementStep = 1
    measurementType = 0
    measurementComplete = false
    showMeasurementSummary = false
    measurementSummaryTimer = 0
    flightMeasTimeoutStart = 0
    measurementWaitingFor10Percent = false
    measurementStartCapacity = 0
    measurementAnnouncementTimer = 0
    measurementLastAnnouncement = 0
    
    for i = 1, 5 do
        measurementStatus[i].measured = false
        measurementStatus[i].samples = 0
        measurementStatus[i].allSamples = {}
        measurementStatus[i].settlingStartTime = 0
        measurementStatus[i].inRange = false
        measuredCurrents[i] = 0
    end
    
    -- v-5.1: Schalter-getriebenen Messflug zurücksetzen
    for i = 1, fstat.NUM_BINS do
        fstat.counts[i] = 0
        fstat.sums[i] = 0.0
        fstat.binCovered[i] = false
    end
    fstat.total = 0
    fstat.started = false
    fstat.startTime = 0
    fstat.prevThrottle = nil
    fstat.settleUntil = 0
    fstat.endSince = 0
    fstat.lowOk = false
    fstat.highOk = false
    fstat.pending = nil
    for i = 1, 5 do
        fstat.direct[i] = false
    end
end

-- Wählt beste Samples aus (entfernt Ausreißer)
local function selectBestSamples(allSamples, bestCount)
    -- Kopie erstellen
    local samples = {}
    for i, v in ipairs(allSamples) do
        samples[i] = v
    end
    
    -- Median berechnen
    table.sort(samples)
    local median = samples[math.ceil(#samples / 2)]
    
    -- Samples nach Abweichung vom Median sortieren
    local sampleData = {}
    for i, v in ipairs(allSamples) do
        table.insert(sampleData, {
            value = v,
            deviation = math.abs(v - median)
        })
    end
    
    table.sort(sampleData, function(a, b) return a.deviation < b.deviation end)
    
    -- Beste N Samples extrahieren
    local bestSamples = {}
    for i = 1, math.min(bestCount, #sampleData) do
        table.insert(bestSamples, sampleData[i].value)
    end
    
    return bestSamples
end

-- ============================================================================
-- v-4.8: STATISTISCHER MESSFLUG - SAMMELN UND AUSWERTEN
-- ============================================================================

-- Potenzgesetz-Hilfsfunktion: I = a * x^n durch die Punkte (p1,v1) und (p2,v2),
-- ausgewertet bei 'target'. p1 < p2. clampN begrenzt den Exponenten bei
-- Extrapolation, damit Ausreisser keine absurden Werte erzeugen.
fstat.powerLaw = function(p1, v1, p2, v2, target, clampN)
    if p1 <= 0 or v1 <= 0.05 or v2 <= 0.0 or p2 <= p1 then
        -- Potenzgesetz nicht definiert: linearer Fallback
        return v1 + (v2 - v1) * (target - p1) / (p2 - p1)
    end
    local n = math.log(v2 / v1) / math.log(p2 / p1)
    if clampN then
        if n < 0.8 then n = 0.8 elseif n > 3.5 then n = 3.5 end
    end
    return v1 * (target / p1) ^ n
end

-- Wertet die gesammelten Bins am Messende aus, extrahiert die fünf Punkte
-- (0/25/50/75/100%) aus der Strom-über-Gas-Kurve und speichert sie OHNE Tilde
-- als vollwertige Messwerte. 'valid' = Endbereiche 0% und 100% waren belegt.
fstat.evaluate = function(valid)
    if valid then
        -- Kurvenpunkte aus ausreichend belegten Bins (I über Gasweg)
        local curvePct, curveVal = {}, {}
        for b = 1, fstat.NUM_BINS do
            if fstat.counts[b] >= fstat.MIN_BIN then
                table.insert(curvePct, (b - 1) * fstat.BIN_STEP)
                table.insert(curveVal, fstat.sums[b] / fstat.counts[b])
            end
        end
        
        local oldVals = {currentValues.idle, currentValues.low, currentValues.mid,
                         currentValues.high, currentValues.full}
        local newVals = {}
        
        for i = 1, 5 do
            local target = measurementStatus[i].percent
            local tBin = math.floor(target / fstat.BIN_STEP) + 1
            
            -- Direktwert: gewichtetes Mittel im Fenster Ziel-Bin +/- 1 (= +/-5%)
            local wCnt, wSum = 0, 0.0
            for b = math.max(1, tBin - 1), math.min(fstat.NUM_BINS, tBin + 1) do
                wCnt = wCnt + fstat.counts[b]
                wSum = wSum + fstat.sums[b]
            end
            
            if wCnt >= fstat.MIN_BIN then
                newVals[i] = wSum / wCnt
            else
                -- Kein direktes Fenster: aus der Kurve inter-/extrapolieren.
                -- Da 0% und 100% garantiert belegt sind, gibt es für die
                -- mittleren Punkte immer umschliessende Kurvenpunkte.
                local loIdx, hiIdx = nil, nil
                for k = 1, #curvePct do
                    if curvePct[k] < target then loIdx = k end
                    if curvePct[k] > target and hiIdx == nil then hiIdx = k end
                end
                if target == 0 then
                    newVals[i] = (#curveVal > 0) and curveVal[1] or oldVals[i]
                elseif loIdx and hiIdx and curvePct[loIdx] > 0 then
                    newVals[i] = fstat.powerLaw(curvePct[loIdx], curveVal[loIdx],
                                                curvePct[hiIdx], curveVal[hiIdx],
                                                target, false)
                elseif loIdx and hiIdx then
                    -- Unterer Nachbar ist der 0%-Bin: linear interpolieren
                    local f = (target - curvePct[loIdx]) / (curvePct[hiIdx] - curvePct[loIdx])
                    newVals[i] = curveVal[loIdx] + (curveVal[hiIdx] - curveVal[loIdx]) * f
                elseif hiIdx then
                    newVals[i] = curveVal[hiIdx]
                elseif loIdx then
                    newVals[i] = curveVal[loIdx]
                else
                    newVals[i] = oldVals[i]
                end
            end
        end
        
        -- Strom muss mit dem Gasweg steigen: nicht-fallend erzwingen
        -- (glättet Rausch-Ausreisser in der Kurve).
        for i = 2, 5 do
            if newVals[i] < newVals[i - 1] then newVals[i] = newVals[i - 1] end
        end
        
        -- v-5.5: Werte NICHT mehr direkt übernehmen, sondern in fstat.pending
        -- parken. Nach der Zusammenfassung fragt eine Ja/Nein-Abfrage, ob die
        -- Werte ins Formular eingetragen werden sollen (Schutz bei falschem
        -- Sensor oder Trockentest ohne Antrieb). measuredCurrents wird nur
        -- für die Anzeige der Zusammenfassung befüllt.
        fstat.pending = newVals
        for i = 1, 5 do
            measuredCurrents[i] = newVals[i]
            fstat.direct[i] = true
        end
        
        setReductionMode(0)
        app.playBeep(3, 4500, 300)
        app.playFile("/Apps/calca-Plus/CalPreWarn.wav", AUDIO_IMMEDIATE)
        showMeasurementSummary = true
        measurementSummaryTimer = system.getTimeCounter() + 8000
    else
        -- Ungültig: Endbereiche fehlen. Alte Werte bleiben unverändert.
        setReductionMode(0)
        app.playBeep(2, 1500, 400)
        system.messageBox(trans11.msgMeasFailData, 4)
        operationMode = OPERATION_MODES.NORMAL
        saveSettings()
    end
end

-- v-5.5: Geparkte Messflug-Werte endgültig ins Formular übernehmen.
-- Wird nach der Ja/Nein-Abfrage aufgerufen (nur bei "Ja").
fstat.apply = function()
    local nv = fstat.pending
    if nv == nil then return end
    
    currentValues.idle = nv[1]
    currentValues.low  = nv[2]
    currentValues.mid  = nv[3]
    currentValues.high = nv[4]
    currentValues.full = nv[5]
    for i = 1, 5 do
        measuredCurrents[i] = nv[i]
        measurementStatus[i].measured = true
        valueIsDefault[i] = false          -- keine Tilde
    end
    measurementComplete = true
    fstat.pending = nil
    system.messageBox(trans11.msgMeasApplied, 3)
end

-- v-5.5: Geparkte Messflug-Werte verwerfen (Abfrage mit "Nein" beantwortet).
-- Die bisherigen Formularwerte bleiben unverändert erhalten.
fstat.discard = function()
    fstat.pending = nil
    for i = 1, 5 do
        measuredCurrents[i] = 0
        fstat.direct[i] = false
    end
    system.messageBox(trans11.msgMeasDiscarded, 3)
end

-- Sammel-Loop des Messflugs. Wird aus measurementLoop() aufgerufen, läuft also
-- garantiert in loop() - NIE in der Telemetrie-Anzeige.
-- Ablauf: Sammeln solange Sicherung SCHARF (Schalter aus). Sobald die
-- Sicherung wieder GESICHERT ist (Schalter ein, >=2s stabil) oder 30 Min
-- erreicht sind: auswerten. Gültig nur, wenn Daten um 0% UND 100% vorliegen.
fstat.loop = function()
    local nowT = system.getTimeCounter()
    
    -- Sicherungsschalter lesen (Konvention: >0 = gesichert, <=0 = scharf)
    local secured = true
    if motorSwitchInput ~= nil then
        local sw = system.getInputsVal(motorSwitchInput)
        if sw ~= nil and sw <= 0 then secured = false end
    else
        secured = false   -- kein Schalter zugewiesen: dauerhaft "scharf"
    end
    
    -- Endbereichs-Abdeckung für Anzeige und Gültigkeit (im loop berechnet!)
    local lowCnt, highCnt = 0, 0
    for b = 1, fstat.LOW_LAST_BIN do lowCnt = lowCnt + fstat.counts[b] end
    for b = fstat.HIGH_FIRST_BIN, fstat.NUM_BINS do highCnt = highCnt + fstat.counts[b] end
    fstat.lowOk  = (lowCnt  >= fstat.ENDPOINT_MIN)
    fstat.highOk = (highCnt >= fstat.ENDPOINT_MIN)
    for b = 1, fstat.NUM_BINS do
        fstat.binCovered[b] = (fstat.counts[b] >= fstat.MIN_BIN)
    end
    
    if not fstat.started then
        -- Warten, bis die Sicherung das erste Mal scharf ist = Sammelbeginn
        if not secured then
            fstat.started = true
            fstat.startTime = nowT
        end
        return
    end
    
    -- Ende 1: Sicherung wieder gesichert (>=2s stabil) -> auswerten
    if secured then
        if fstat.endSince == 0 then
            fstat.endSince = nowT
        elseif (nowT - fstat.endSince) >= fstat.END_CONFIRM_MS then
            fstat.evaluate(fstat.lowOk and fstat.highOk)
        end
        return
    end
    fstat.endSince = 0
    
    -- Ende 2: 30-Minuten-Limit (Segler) -> auswerten
    if (nowT - fstat.startTime) >= fstat.MAX_PERIOD_MS then
        fstat.evaluate(fstat.lowOk and fstat.highOk)
        return
    end
    
    -- Gasposition lesen
    if throttleInput == nil then return end
    local throttleValue = system.getInputsVal(throttleInput)
    if throttleValue == nil then return end
    local throttlePercent = (throttleValue + 1) * 50
    if throttlePercent < 0 then throttlePercent = 0 end
    if throttlePercent > 100 then throttlePercent = 100 end
    
    -- v-5.3: Nur während einer GEHALTENEN Gasstellung sammeln, damit die
    -- Samples der richtigen Stellung zugeordnet werden - aber OHNE Einschwing-
    -- Sperre. Sobald der Knüppel steht, zählen ALLE Samples inklusive der
    -- Aufschwingphase (Einschaltspitze). Über die ganze Haltedauer und über
    -- alle Gasstösse des Flugs wird gemittelt, sodass nicht ein einzelner
    -- Spitzensample bestimmt, sondern der Mittelwert ALLER Samples der Stellung.
    -- "Gehalten" = der Knüppel hat sich seit dem letzten Tick um <= STABLE_TOL
    -- bewegt. Damit werden schnelle Gasrampen (Durchfahren von 25/50/75) nicht
    -- fälschlich einsortiert; das Halten bei 100% inkl. Spitze dagegen schon,
    -- weil der Knüppel dort steht.
    local held = (fstat.prevThrottle ~= nil
                  and math.abs(throttlePercent - fstat.prevThrottle) <= fstat.STABLE_TOL)
    
    -- v-5.6: Richtung des Gas-Schritts auswerten (VOR dem Aktualisieren von
    -- prevThrottle). Eine Absenkung startet die Einschwing-Sperre, weil der
    -- gemessene Strom der Knüppelstellung nachhinkt und sonst als Auslauf-
    -- Sample im falschen (tieferen) Bin landet. Ein Gasgeben hebt die Sperre
    -- sofort auf - die Einschaltspitze ist echte Last und soll gezählt werden.
    if fstat.prevThrottle ~= nil then
        local delta = throttlePercent - fstat.prevThrottle
        if delta < -fstat.STABLE_TOL then
            fstat.settleUntil = nowT + fstat.SETTLE_MS
        elseif delta > fstat.STABLE_TOL then
            fstat.settleUntil = 0
        end
    end
    
    fstat.prevThrottle = throttlePercent
    if not held then return end
    
    -- v-5.6: Innerhalb der Einschwing-Sperre nach einer Absenkung nichts sammeln
    if nowT < fstat.settleUntil then return end
    
    -- Sample erfassen
    local current = getCurrentFromTelemetry()
    if current == nil or current < 0 then return end
    
    -- Spannung ist nicht zwingend: wenn eine plausible Zellspannung vorliegt,
    -- auf 4.2V/Zelle normieren (kompensiert den Spannungsrückgang über den
    -- Flug - im Formular stehen die Ströme des vollen Akkus); sonst Rohstrom.
    local corrected = current
    local uTheo = getTheoreticalVoltageBlended(remainingPercent, batteryTemperature)
    if uTheo ~= nil and uTheo > 2.5 then
        corrected = current / uTheo * 4.2
    end
    
    local bin = math.floor(throttlePercent / fstat.BIN_STEP + 0.5) + 1
    if bin < 1 then bin = 1 elseif bin > fstat.NUM_BINS then bin = fstat.NUM_BINS end
    fstat.counts[bin] = fstat.counts[bin] + 1
    fstat.sums[bin] = fstat.sums[bin] + corrected
    fstat.total = fstat.total + 1
end

-- Hauptloop für Messmodus
measurementLoop = function()
    -- Nur im Messmodus aktiv
    if not isMeasurementMode(operationMode) then
        return
    end
    
    -- Zusammenfassung anzeigen (gilt für alle Messtypen)
    if showMeasurementSummary then
        if system.getTimeCounter() >= measurementSummaryTimer then
            showMeasurementSummary = false
            
            -- v-5.5: Flugmessung - Übernahme der 5 Werte bestätigen lassen.
            -- form.question blockiert; das ist hier unkritisch, weil die
            -- Auswertung nur bei GESICHERTEM Motor (Schalter ein) ausgelöst
            -- wird - es fliesst also praktisch kein Strom während der Abfrage.
            if measurementType == 2 and fstat.pending ~= nil then
                local answer = form.question(
                    trans11.msgApplyMeasTitle,
                    trans11.msgApplyMeasLine1,
                    trans11.msgApplyMeasLine2,
                    0, false, 0
                )
                if answer == 1 then
                    fstat.apply()
                else
                    fstat.discard()
                end
            end
            
            operationMode = OPERATION_MODES.NORMAL
            saveSettings()
        end
        return
    end
    
    -- v-4.8: Statistischer Messflug - eigener Sammel-Loop
    if measurementType == 2 then
        fstat.loop()
        return
    end
    
    -- Bodenmessung: Motor-Sicherheit prüfen
    local safetyOff = false
    if measurementType == 1 then
        if motorSwitchInput ~= nil then
            local motorSwitch = system.getInputsVal(motorSwitchInput)
            if motorSwitch ~= nil and motorSwitch <= 0 then
                safetyOff = true
            end
        else
            safetyOff = true
        end
        
        -- Warten auf Motor-Sicherheit aus
        if measurementStep == 1 then
            if safetyOff then
                measurementStep = 2
                app.playBeep(1, 3000, 200)
            end
            return
        end
    end
    
    -- Bodenmessung: Motor-Sicherheit muss aus bleiben
    if measurementType == 1 and not safetyOff then
        return
    end
    
    -- Ab Schritt 2: Messungen durchführen
    if measurementStep >= 2 then
        -- Messung durchführen
        if measurementType == 1 then
            -- Bodenmessung: Sequenziell 0% -> 25% -> 50% -> 75% -> 100%
            local currentIndex = measurementStep - 1
            if currentIndex > 5 then return end
            
            if not measurementStatus[currentIndex].measured then
                local targetPercent = measurementStatus[currentIndex].percent
                
                if throttleInput ~= nil then
                    local throttleValue = system.getInputsVal(throttleInput)
                    if throttleValue ~= nil then
                        local throttlePercent = math.floor((throttleValue + 1) * 50 + 0.5)
                        
                        -- Feedback wenn in Nähe
                        if math.abs(throttlePercent - targetPercent) <= 6 then
                            signal(targetPercent, throttlePercent)
                        end
                        
                        -- Prüfen ob im Messbereich (Â±1%)
                        local inRange = math.abs(throttlePercent - targetPercent) <= 1
                        
                        if inRange then
                            local current = getCurrentFromTelemetry()
                            
                            -- Bei 0% darf Strom 0 sein
                            if current > 0 or targetPercent == 0 then
                                local currentTime = system.getTimeCounter()
                                
                                -- Einschwingzeit starten
                                if measurementStatus[currentIndex].settlingStartTime == 0 then
                                    measurementStatus[currentIndex].settlingStartTime = currentTime
                                    measurementStatus[currentIndex].inRange = true
                                    app.playBeep(0, 2000, 30)
                                end
                                
                                local elapsedTime = currentTime - measurementStatus[currentIndex].settlingStartTime
                                
                                -- Während Einschwingzeit: Piepen
                                if elapsedTime < measurementSettlingTimeMs then
                                    if math.floor(elapsedTime / 100) ~= math.floor((elapsedTime - 10) / 100) then
                                        app.playBeep(0, 2000, 30)
                                    end
                                else
                                    -- Nach Einschwingzeit: Samples sammeln
                                    table.insert(measurementStatus[currentIndex].allSamples, current)
                                    measurementStatus[currentIndex].samples = measurementStatus[currentIndex].samples + 1
                                    
                                    -- Alle 5 Samples: Bestätigung
                                    if measurementStatus[currentIndex].samples % 5 == 0 then
                                        app.playBeep(0, 2500, 30)
                                    end
                                    
                                    -- Genug Samples gesammelt?
                                    if measurementStatus[currentIndex].samples >= measurementTotalSamples then
                                        -- Beste Samples auswählen
                                        local bestSamples = selectBestSamples(
                                            measurementStatus[currentIndex].allSamples, 
                                            measurementBestSamples
                                        )
                                        
                                        -- Mittelwert berechnen
                                        local sum = 0
                                        for _, v in ipairs(bestSamples) do
                                            sum = sum + v
                                        end
                                        local average = sum / #bestSamples
                                        
                                        -- Korrigieren auf 4.2V/Zelle
                                        local voltageAtCurrentCapacity = getTheoreticalVoltageBlended(remainingPercent, batteryTemperature)
                                        local correctedCurrent = average / voltageAtCurrentCapacity * 4.2
                                        
                                        measuredCurrents[currentIndex] = correctedCurrent
                                        
                                        -- Stromwert speichern
                                        if currentIndex == 1 then
                                            currentValues.idle = correctedCurrent
                                        elseif currentIndex == 2 then
                                            currentValues.low = correctedCurrent
                                        elseif currentIndex == 3 then
                                            currentValues.mid = correctedCurrent
                                        elseif currentIndex == 4 then
                                            currentValues.high = correctedCurrent
                                        elseif currentIndex == 5 then
                                            currentValues.full = correctedCurrent
                                        end
                                        valueIsDefault[currentIndex] = false
                                        saveSettings()  -- Sofort speichern, Wert erscheint im Formular
                                        
                                        measurementStatus[currentIndex].measured = true
                                        app.playFile("/Apps/calca-Plus/CalPreWarn.wav", AUDIO_IMMEDIATE)
                                        
                                        -- Nächster Schritt oder fertig?
                                        if measurementStep < 6 then
                                            measurementStep = measurementStep + 1
                                        else
                                            measurementComplete = true
                                            -- v-5.8: Reduktions-Modus NICHT mehr
                                            -- automatisch setzen. Die Bodenmessung
                                            -- liefert Standwerte; ob und wie diese
                                            -- im Flug reduziert werden, bestimmt
                                            -- allein die Formular-Auswahl
                                            -- (Aus/Propeller/Impeller).
                                            saveSettings()
                                            app.playBeep(3, 4500, 300)
                                            showMeasurementSummary = true
                                            measurementSummaryTimer = system.getTimeCounter() + 5000
                                        end
                                    end
                                end
                            end
                        else
                            -- Aus Range: Einschwingzeit zurücksetzen wenn noch nicht eingeschwungen
                            if measurementStatus[currentIndex].settlingStartTime > 0 then
                                local currentTime = system.getTimeCounter()
                                local elapsedTime = currentTime - measurementStatus[currentIndex].settlingStartTime
                                
                                if elapsedTime < measurementSettlingTimeMs then
                                    measurementStatus[currentIndex].settlingStartTime = 0
                                    measurementStatus[currentIndex].inRange = false
                                end
                            end
                        end
                    end
                end
            end
        
        end
    end
end

-- ============================================================================
-- uDelta STABILISIERUNG
-- Passt C-Rate während des Flugs an basierend auf Spannungsabweichung
-- ============================================================================

local function initializeUDeltaStabilization()
    flightStartCapacity = remainingPercent
    uDeltaSum = 0.0
    uDeltaCount = 0
    uDeltaState = "waiting"
    correctionsApplied = 0
    
    -- UCorr zurücksetzen
    uCorrValue = 0.0
    uCorrIntegrator = 0.0
    uVirtHistory = {}
    throttleStableTime = 0
    lastThrottleValue = 0
    lastUCorrUpdateTime = 0
    
    -- Langzeit-Hysterese zurücksetzen
    longtermHysteresisValue = 0.0
    lastLongtermHysteresisUpdate = 0
    
    -- Load-Mittelung zurücksetzen
    avgCurrentFactor = 0.0
end

-- Berechnet gefilterten UVirt-Wert (Median der letzten Werte)
local function getFilteredUVirt()
    if #uVirtHistory < 5 then
        return calculateVirtualVoltagePerCell()
    end
    
    local sorted = {}
    for i, v in ipairs(uVirtHistory) do
        sorted[i] = v
    end
    table.sort(sorted)
    
    return sorted[math.ceil(#sorted / 2)]  -- Median
end

-- Aktualisiert UCorr-Wert (intelligente Spannungskorrektur)
updateUCorr = function()
    -- KRITISCH: Ohne Telemetrie keine Korrektur durchführen
    local telVoltage = getVoltageFromTelemetry()
    if telVoltage <= 0 then
        uCorrValue = 0.0
        uCorrIntegrator = 0.0
        return
    end
    
    -- v-6.6: Unplausibel tiefe Spannung (Abstecken des Akkus, EX-Bus-Aussetzer):
    -- Korrektur einfrieren statt mit diesen Werten weiterzurechnen. Die
    -- Zeitbasis wird neu angesetzt, damit es danach keinen Zeitsprung gibt.
    if not uRawGuard.usable(telVoltage) then
        lastUCorrUpdateTime = 0
        return
    end

    if not UCORR_STABILIZATION.enabled then
        return
    end
    
    -- Warten auf Mindestverbrauch
    local capacityConsumed = flightStartCapacity - remainingPercent
    if capacityConsumed < UCORR_STABILIZATION.waitingCapacityPercent then
        return
    end
    
    -- Zeitdelta berechnen
    local currentTime = system.getTimeCounter()
    if lastUCorrUpdateTime == 0 then
        lastUCorrUpdateTime = currentTime
        return
    end
    
    local deltaTime = (currentTime - lastUCorrUpdateTime) / 1000.0
    if deltaTime <= 0 then return end
    lastUCorrUpdateTime = currentTime
    
    -- Aktuelle virtuelle Spannung speichern
    local currentUVirt = calculateVirtualVoltagePerCell()
    table.insert(uVirtHistory, currentUVirt)
    if #uVirtHistory > UCORR_STABILIZATION.historySize then
        table.remove(uVirtHistory, 1)
    end
    
    local uVirtFiltered = getFilteredUVirt()
    
    -- Gas-Stabilität prüfen
    local throttleStable = false
    if throttleInput ~= nil then
        local throttleValue = system.getInputsVal(throttleInput)
        if throttleValue ~= nil then
            local throttleChange = math.abs(throttleValue - lastThrottleValue)
            
            if throttleChange < UCORR_STABILIZATION.throttleStableThreshold then
                throttleStableTime = throttleStableTime + deltaTime
            else
                throttleStableTime = 0
            end
            
            lastThrottleValue = throttleValue
            throttleStable = (throttleStableTime >= UCORR_STABILIZATION.throttleStableTime)
        end
    end
    
    -- Nur bei stabilem Gas und genug Historie: Integrator anpassen
    if throttleStable and #uVirtHistory >= 10 then
        local theoreticalVoltage = getTheoreticalVoltageBlended(remainingPercent, batteryTemperature)
        local targetUCorr = theoreticalVoltage - uVirtFiltered
        local uCorrError = targetUCorr - uCorrIntegrator
        
        -- Gewicht basierend auf Stromfaktor
        local currentCurrent = getEffectiveCurrent()
        local maxAvailableCurrent = (batteryCapacity / 1000.0) * batteryCRateDyn
        local currentFactor = maxAvailableCurrent > 0 and (currentCurrent / maxAvailableCurrent) or 0.0
        
        local weight = UCORR_STABILIZATION.maxWeight
        if currentFactor > 0.05 then
            weight = math.max(
                UCORR_STABILIZATION.minWeight, 
                UCORR_STABILIZATION.maxWeight - (currentFactor - 0.05) * 1.0
            )
        end
        
        -- Rampe basierend auf Restkapazität
        local rampFactor = 1.0
        local rampStart = 100.0 - UCORR_STABILIZATION.waitingCapacityPercent
        local rampEnd = rampStart - UCORR_STABILIZATION.rampCapacityPercent
        
        if remainingPercent > rampStart then
            rampFactor = 0.0
        elseif remainingPercent > rampEnd then
            rampFactor = (rampStart - remainingPercent) / UCORR_STABILIZATION.rampCapacityPercent
        end
        
        weight = weight * rampFactor
        
        -- Integrator aktualisieren
        local integrationRate = weight / UCORR_STABILIZATION.timeConstant
        uCorrIntegrator = uCorrIntegrator + uCorrError * integrationRate * deltaTime
        uCorrIntegrator = math.max(-0.35, math.min(0.35, uCorrIntegrator))  -- Begrenzen
    end
    
    uCorrValue = uCorrIntegrator
end

getUCorr = function()
    return uCorrValue
end

-- Wendet C-Rate-Korrektur an (je nach Durchgang unterschiedlich gewichtet)
local function applyCRateCorrection(averageUDelta)
    if correctionsApplied >= 3 then return end
    
    correctionsApplied = correctionsApplied + 1
    
    -- Korrekturfaktor je nach Durchgang
    local correctionFactor = 0.5
    if correctionsApplied == 1 then
        correctionFactor = UDELTA_STABILIZATION.correction1Factor
    elseif correctionsApplied == 2 then
        correctionFactor = UDELTA_STABILIZATION.correction2Factor
    elseif correctionsApplied == 3 then
        correctionFactor = UDELTA_STABILIZATION.correction3Factor
    end
    
    -- C-Rate anpassen: Basisstärke × Gewicht des aktuellen Durchgangs
    local cRateChange = (averageUDelta / 0.1) * UDELTA_STABILIZATION.correctionStrength * correctionFactor
    cRateChange = math.max(-0.30, math.min(cRateChange, 0.30))  -- Max ±30%
    
    batteryCRate = math.max(1.0, batteryCRate * (1.0 - cRateChange))
end

-- Berechnet und verwaltet UDelta (Differenz zwischen theo. und virtueller Spannung)
calculateAndManageUDelta = function()
    if not UDELTA_STABILIZATION.enabled then
        return 0.0
    end
    
    local theoreticalVoltage = getTheoreticalVoltageBlended(remainingPercent, batteryTemperature)
    local virtualVoltage = calculateVirtualVoltagePerCell()
    local currentUDelta = theoreticalVoltage - virtualVoltage
    
    local capacityConsumed = flightStartCapacity - remainingPercent
    
    -- Zustandsmaschine mit verbrauchs-relativen Schwellen (Segler-tauglich)
    -- waiting → measuring (×3 Durchgänge) → done
    if uDeltaState == "waiting" then
        -- Einschwingphase: Akku einlaufen lassen
        if capacityConsumed >= UDELTA_STABILIZATION.waitingCapacityPercent then
            uDeltaState = "measuring"
            uDeltaSum = 0.0
            uDeltaCount = 0
        end
        return 0.0
        
    elseif uDeltaState == "measuring" then
        -- Messphase: uDelta zwischen zwei Korrekturen mitteln
        -- v-3.13 Load-Filter: Nur bei ausreichender Last messen, sonst überspringen
        -- (bei sehr tiefem cf liefert die Drop-Tabelle keine aussagekräftige Information)
        local currentCurrent = getEffectiveCurrent()
        local maxAvailableCurrent = (batteryCapacity / 1000.0) * batteryCRate
        local cf = maxAvailableCurrent > 0 and (currentCurrent / maxAvailableCurrent) or 0.0
        
        if cf >= UDELTA_STABILIZATION.minCurrentFactorForMeasurement then
            uDeltaSum = uDeltaSum + currentUDelta
            uDeltaCount = uDeltaCount + 1
        end
        
        -- Aktuellen Schwellwert bestimmen (je nach Durchgang)
        local nextThreshold = 0
        if correctionsApplied == 0 then
            nextThreshold = UDELTA_STABILIZATION.correction1ConsumedPercent
        elseif correctionsApplied == 1 then
            nextThreshold = UDELTA_STABILIZATION.correction2ConsumedPercent
        elseif correctionsApplied == 2 then
            nextThreshold = UDELTA_STABILIZATION.correction3ConsumedPercent
        end
        
        -- Schwelle erreicht: Korrektur anwenden oder überspringen
        if correctionsApplied < 3 and capacityConsumed >= nextThreshold then
            if uDeltaCount >= UDELTA_STABILIZATION.minMeasurements then
                -- Genug valide Messpunkte: Korrektur erwägen
                local averageUDelta = uDeltaSum / uDeltaCount
                
                -- v-3.13 Tot-Zone: Kleine uDelta-Werte ignorieren (Rauschen)
                if math.abs(averageUDelta) >= UDELTA_STABILIZATION.deadzoneUDelta then
                    applyCRateCorrection(averageUDelta)
                end
                -- Korrektur als angewendet werten (auch wenn in Tot-Zone)
                -- damit die Zustandsmaschine fortschreitet
                if math.abs(averageUDelta) < UDELTA_STABILIZATION.deadzoneUDelta then
                    correctionsApplied = correctionsApplied + 1
                end
            else
                -- Zu wenig valide Messpunkte (Load war zu tief): Phase überspringen
                correctionsApplied = correctionsApplied + 1
            end
            
            -- Messwerte für nächsten Durchgang zurücksetzen
            uDeltaSum = 0.0
            uDeltaCount = 0
            
            -- Nach der dritten Korrektur: fertig
            if correctionsApplied >= 3 then
                uDeltaState = "done"
            end
            return uDeltaCount > 0 and (uDeltaSum / uDeltaCount) or 0.0
        end
        
        return uDeltaCount > 0 and (uDeltaSum / uDeltaCount) or 0.0
    end
    
    -- uDeltaState == "done": keine weiteren Anpassungen
    return 0.0
end

-- Berechnet USmooth (glatte theoretische Spannung minus UCorr plus Langzeit-Hysterese)
calculateUSmooth = function()
    -- KRITISCH: Ohne Telemetrie immer kalte Tabelle verwenden (höhere Spannungswerte)
    local telVoltage = getVoltageFromTelemetry()
    
    local theoreticalVoltage
    if telVoltage > 0 then
        theoreticalVoltage = getTheoreticalVoltageBlended(remainingPercent, batteryTemperature)
    else
        theoreticalVoltage = getTheoreticalVoltageFromCapacity(remainingPercent, false)  -- kalt
    end
    
    -- v-3.15: Konstanter Offset +0.02V kalibriert uSmooth auf 12h-Ruhespannung
    -- (LIPO-Tabelle wurde direkt nach Last gemessen, Ruhewert liegt 0.02V höher)
    local longtermHyst = getLongtermHysteresisInfluence()
    return theoreticalVoltage - getUCorr() + longtermHyst + 0.02
end

-- ============================================================================
-- SPANNUNGS-DROP-FUNKTIONEN
-- ============================================================================

-- Temperatur-Einfluss auf Spannung
getTemperatureVoltageInfluence = function(temperature)
    local maxTemp = TEMPERATURE_SETTINGS.ambientTemp + 60.0
    
    if temperature <= TEMPERATURE_SETTINGS.ambientTemp then
        return 0.0
    elseif temperature >= maxTemp then
        return TEMPERATURE_SETTINGS.tempVoltageMaxInfluence
    else
        local tempFactor = (temperature - TEMPERATURE_SETTINGS.ambientTemp) / 
                          (maxTemp - TEMPERATURE_SETTINGS.ambientTemp)
        return tempFactor * TEMPERATURE_SETTINGS.tempVoltageMaxInfluence
    end
end

getHysteresisVoltageInfluence = function()
    return hysteresisValue
end

getLongtermHysteresisInfluence = function()
    return longtermHysteresisValue
end

-- Berechnet Spannungsdrop aus Tabelle
getVoltageDrop = function(currentFactor, remainingPercent)
    if currentFactor <= 0 then return 0 end
    
    local drop = 0
    
    -- Bei max. Strom: Extrapolation über cf=1.0 hinaus (alte Akkus)
    if currentFactor >= 1.0 then 
        local row9 = VOLTAGE_DROP_TABLE[#VOLTAGE_DROP_TABLE - 1]  -- cf=0.73
        local row10 = VOLTAGE_DROP_TABLE[#VOLTAGE_DROP_TABLE]     -- cf=1.00
        local cfExcess = math.min(currentFactor - 1.0, 1.5)      -- Cap bei cf=2.5
        
        -- Steigung aus letztem Tabellensegment extrapolieren
        local dCF = row10[1] - row9[1]  -- 0.27
        local drop100 = row10[2] + ((row10[2] - row9[2]) / dCF) * cfExcess
        local drop90  = row10[3] + ((row10[3] - row9[3]) / dCF) * cfExcess
        local drop50  = row10[4] + ((row10[4] - row9[4]) / dCF) * cfExcess
        local drop20  = row10[5] + ((row10[5] - row9[5]) / dCF) * cfExcess
        
        -- Nach Restkapazität interpolieren
        if remainingPercent >= 100 then 
            drop = drop100
        elseif remainingPercent >= 90 then
            local factor = (remainingPercent - 90) / 10
            drop = drop90 + factor * (drop100 - drop90)
        elseif remainingPercent >= 50 then
            local factor = (remainingPercent - 50) / 40
            drop = drop50 + factor * (drop90 - drop50)
        elseif remainingPercent >= 20 then
            local factor = (remainingPercent - 20) / 30
            drop = drop20 + factor * (drop50 - drop20)
        else
            drop = drop20
        end
    else
        -- Tabellenindex finden
        local lowerIndex, upperIndex = 1, #VOLTAGE_DROP_TABLE
        for i = 1, #VOLTAGE_DROP_TABLE - 1 do
            if currentFactor >= VOLTAGE_DROP_TABLE[i][1] and 
               currentFactor <= VOLTAGE_DROP_TABLE[i + 1][1] then
                lowerIndex = i
                upperIndex = i + 1
                break
            end
        end
        
        -- Interpolation zwischen zwei Tabellenzeilen
        local row1 = VOLTAGE_DROP_TABLE[lowerIndex]
        local row2 = VOLTAGE_DROP_TABLE[upperIndex]
        
        local cfFactor = 0
        if row2[1] ~= row1[1] then
            cfFactor = (currentFactor - row1[1]) / (row2[1] - row1[1])
        end
        
        -- Drops für verschiedene Kapazitäten interpolieren
        local drop100 = row1[2] + cfFactor * (row2[2] - row1[2])
        local drop90 = row1[3] + cfFactor * (row2[3] - row1[3])
        local drop50 = row1[4] + cfFactor * (row2[4] - row1[4])
        local drop20 = row1[5] + cfFactor * (row2[5] - row1[5])
        
        -- Nach Restkapazität interpolieren
        if remainingPercent >= 100 then
            drop = drop100
        elseif remainingPercent >= 90 then
            local factor = (remainingPercent - 90) / 10
            drop = drop90 + factor * (drop100 - drop90)
        elseif remainingPercent >= 50 then
            local factor = (remainingPercent - 50) / 40
            drop = drop50 + factor * (drop90 - drop50)
        elseif remainingPercent >= 20 then
            local factor = (remainingPercent - 20) / 30
            drop = drop20 + factor * (drop50 - drop20)
        else
            drop = drop20
        end
    end
    
    -- WICHTIG: Voltage Drop kann niemals negativ sein!
    return math.max(0, drop)
end

-- Aktualisiert Hysterese-Wert
updateHysteresisVoltage = function()
    if not HYSTERESIS_SETTINGS.enabled then
        hysteresisValue = 0.0
        return
    end
    
    local currentTime = system.getTimeCounter()
    if lastHysteresisUpdate == 0 then
        lastHysteresisUpdate = currentTime
        return
    end
    
    local timeDelta = (currentTime - lastHysteresisUpdate) / 1000.0
    if timeDelta <= 0 then return end
    
    -- Stromfaktor berechnen
    local currentCurrent = getEffectiveCurrent()
    local maxAvailableCurrent = (batteryCapacity / 1000.0) * batteryCRateDyn
    local currentFactor = maxAvailableCurrent > 0 and (currentCurrent / maxAvailableCurrent) or 0.0
    
    -- Max. Hysterese abhängig von Restkapazität
    local capacityBasedMaxHyst = HYSTERESIS_SETTINGS.maxVoltage
    if remainingPercent <= 20.0 then
        capacityBasedMaxHyst = 0.04
    elseif remainingPercent < 100.0 then
        local factor = (remainingPercent - 20.0) / 80.0
        capacityBasedMaxHyst = 0.04 + factor * (HYSTERESIS_SETTINGS.maxVoltage - 0.04)
    end
    
    -- Load-Skalierung (quadratisch): Bei niedrigem avg-Load weniger Hysterese
    -- Physikalisch: Spannungserholung skaliert mit Heizleistung (~I²)
    if LOAD_AVERAGING.enabled and avgCurrentFactor > 0 then
        local loadRatio = math.min(avgCurrentFactor / LOAD_AVERAGING.scaleThreshold, 1.0)
        local loadScale = loadRatio ^ LOAD_AVERAGING.exponent
        loadScale = math.max(loadScale, LOAD_AVERAGING.minScaleFactor)
        capacityBasedMaxHyst = capacityBasedMaxHyst * loadScale
    end
    
    -- Aufbau oder Abbau
    if currentFactor > HYSTERESIS_SETTINGS.activationCurrentFactor then
        hysteresisActive = true
        local buildupRate = capacityBasedMaxHyst / (HYSTERESIS_SETTINGS.buildupTimeMinutes * 60.0)
        hysteresisValue = math.min(capacityBasedMaxHyst, hysteresisValue + buildupRate * timeDelta)
    else
        if hysteresisActive then
            local decayRate = HYSTERESIS_SETTINGS.maxVoltage / (HYSTERESIS_SETTINGS.decayTimeMinutes * 60.0)
            hysteresisValue = math.max(0.0, hysteresisValue - decayRate * timeDelta)
            
            if hysteresisValue <= 0.0 then
                hysteresisActive = false
            end
        end
    end
    
    lastHysteresisUpdate = currentTime
end

-- Aktualisiert Langzeit-Hysterese-Wert
-- Diese Hysterese hebt uSmooth während des Flugs an und baut sich über 5 Stunden ab
-- WICHTIG: Wird erst aktiv nachdem tatsächlich Kapazität verbraucht wurde,
-- damit beim Einschalten uSmooth = Raw Voltage
updateLongtermHysteresis = function()
    if not LONGTERM_HYSTERESIS_SETTINGS.enabled then
        longtermHysteresisValue = 0.0
        return
    end
    
    local currentTime = system.getTimeCounter()
    if lastLongtermHysteresisUpdate == 0 then
        lastLongtermHysteresisUpdate = currentTime
        return
    end
    
    local timeDelta = (currentTime - lastLongtermHysteresisUpdate) / 1000.0
    if timeDelta <= 0 then return end
    
    -- Warten auf Mindestverbrauch (gleiche Schwelle wie uCorr)
    -- Verhindert sofortigen Aufbau beim Einschalten
    local capacityConsumed = flightStartCapacity - remainingPercent
    local waitingPercent = UCORR_STABILIZATION.waitingCapacityPercent  -- 3%
    
    -- Ziel-Hysterese basierend auf Restkapazität berechnen
    -- Linear von 0V bei 100% auf 0.05V bei 0%
    local targetHysteresis = 0.0
    if capacityConsumed >= waitingPercent and remainingPercent < 100 then
        targetHysteresis = LONGTERM_HYSTERESIS_SETTINGS.maxVoltage * (1.0 - remainingPercent / 100.0)
        
        -- Load-Skalierung (quadratisch): Bei typisch niedrigem Load weniger Langzeit-Hysterese
        -- Physikalisch: Akku-Erwärmung ~I² → Spannungserholung skaliert quadratisch mit Last
        if LOAD_AVERAGING.enabled and avgCurrentFactor > 0 then
            local loadRatio = math.min(avgCurrentFactor / LOAD_AVERAGING.scaleThreshold, 1.0)
            local loadScale = loadRatio ^ LOAD_AVERAGING.exponent
            loadScale = math.max(loadScale, LOAD_AVERAGING.minScaleFactor)
            targetHysteresis = targetHysteresis * loadScale
        end
    end
    
    -- Abbaurate (über 5 Stunden)
    local decayRate = LONGTERM_HYSTERESIS_SETTINGS.maxVoltage / (LONGTERM_HYSTERESIS_SETTINGS.decayTimeHours * 3600.0)
    
    -- Aufbaurate: über 5 Minuten (statt sofort)
    local buildupRate = LONGTERM_HYSTERESIS_SETTINGS.maxVoltage / (5.0 * 60.0)
    
    -- Aktualisierung: Aufbau rate-begrenzt, Abbau langsam
    if targetHysteresis > longtermHysteresisValue then
        -- Rate-begrenzter Aufbau
        local buildup = buildupRate * timeDelta
        longtermHysteresisValue = math.min(targetHysteresis, longtermHysteresisValue + buildup)
    else
        -- Langsamer Abbau zum Zielwert
        local decay = decayRate * timeDelta
        if longtermHysteresisValue > targetHysteresis then
            longtermHysteresisValue = math.max(targetHysteresis, longtermHysteresisValue - decay)
        end
    end
    
    lastLongtermHysteresisUpdate = currentTime
end

-- Berechnet virtuelle Spannung pro Zelle
calculateVirtualVoltagePerCell = function()
    local measuredVoltage = getVoltageFromTelemetry()
    if measuredVoltage <= 0 or batteryCells <= 0 then
        return uvirtFiltered
    end
    
    -- v-6.6: Unplausibel tiefe Werte nicht in den Filter aufnehmen, der letzte
    -- gefilterte Wert bleibt stehen
    if not uRawGuard.usable(measuredVoltage) then
        return uvirtFiltered
    end

    local measuredVoltagePerCell = measuredVoltage / batteryCells
    
    -- Stromfaktor
    local currentCurrent = getEffectiveCurrent()
    local maxAvailableCurrent = (batteryCapacity / 1000.0) * batteryCRateDyn
    local currentFactor = maxAvailableCurrent > 0 and (currentCurrent / maxAvailableCurrent) or 0.0
    
    -- Alle Einflüsse addieren
    local voltageDrop = getVoltageDrop(currentFactor, remainingPercent)
    local tempVoltageInfluence = getTemperatureVoltageInfluence(batteryTemperature)
    local hysteresisInfluence = getHysteresisVoltageInfluence()
    
    local virtualVoltagePerCell = measuredVoltagePerCell + voltageDrop + 
                                   tempVoltageInfluence + hysteresisInfluence
    
    -- Filter anwenden
    if UVIRT_FILTER.enabled then
        if uvirtFiltered <= 0 then
            uvirtFiltered = virtualVoltagePerCell
        else
            uvirtFiltered = uvirtFiltered * (1.0 - UVIRT_FILTER.filterFactor) + 
                           virtualVoltagePerCell * UVIRT_FILTER.filterFactor
        end
        return uvirtFiltered
    else
        return virtualVoltagePerCell
    end
end

-- ============================================================================
-- DYNAMISCHE C-RATE UND TEMPERATUR
-- ============================================================================

-- Berechnet dynamische C-Rate (sinkt mit Spannung)
calculateDynamicCRate = function()
    local theoreticalVoltagePerCell = getTheoreticalVoltageBlended(remainingPercent, batteryTemperature)
    local cRateDyn = batteryCRate * (theoreticalVoltagePerCell / 4.2)
    return math.floor(cRateDyn * 10 + 0.5) / 10
end

-- Aktualisiert simulierte Akku-Temperatur
updateBatteryTemperature = function()
    local currentTime = system.getTimeCounter()
    if lastTemperatureUpdate == 0 then
        lastTemperatureUpdate = currentTime
        return
    end
    
    local timeDelta = (currentTime - lastTemperatureUpdate) / 1000.0
    if timeDelta <= 0 then return end
    if timeDelta > 5.0 then timeDelta = 5.0 end  -- Schutz bei langen Pausen
    lastTemperatureUpdate = currentTime
    
    local T_amb = TEMPERATURE_SETTINGS.ambientTemp
    
    -- Akku-Konstanten aus Konfiguration
    local ah = batteryCapacity / 1000.0
    if ah <= 0 or batteryCells <= 0 then return end
    
    -- v-5.0: Innenwiderstand (= Wärmequelle) aus dem Belastbarkeits-C ableiten.
    -- Ein 25C-Akku hat rund den doppelten Ri und damit die doppelte Verlustwärme
    -- eines 50C-Akkus - ein fester rSpec unterschaetzt schwaechere/gealterte Akkus.
    --
    -- PRIMAER der GEMESSENE Belastbarkeits-C (cMaxEff): er ist selbst-
    -- kalibrierend, bildet Alterung ab und entspricht dem real gemessenen
    -- Innenwiderstand. Er wird nur bei Restkapazitaet <=70% aktualisiert und
    -- ist persistent, bleibt also waehrend der Aufheizphase stabil.
    -- FALLBACK der eingegebene C-Wert (erster Flug, noch keine Messung).
    -- Der eingegebene Wert allein war unzuverlaessig: ist er konservativ zu
    -- tief angesetzt, wird der Ri und damit die Temperatur zu hoch gerechnet
    -- (Log-Validierung: mit cMaxEff liegen alle Fluege innerhalb 1°C).
    local cForThermal = 0
    if cMaxEff and cMaxEff >= 5.0 and cMaxEff <= 100.0 then
        cForThermal = cMaxEff                       -- gemessen (bevorzugt)
    else
        local enteredC = (currentBattery == 2) and batteryCRate2 or batteryCRate1
        if enteredC and enteredC > 0 then cForThermal = enteredC end
    end
    local R_pack
    if cForThermal > 0 then
        -- Ri pro Zelle = (U_voll - U_grenze)/(C*Ah);  R_pack = Ri * Zellen
        -- v-5.4: mal heatFactor - nur der ohmsche Anteil (+ Teil der
        -- Polarisation) des Belastbarkeits-Ri erzeugt Waerme.
        local riCell = (TEMPERATURE_SETTINGS.thermalUFull - CMAX_U_LIMIT)
                       / (cForThermal * ah)
        R_pack = riCell * batteryCells * TEMPERATURE_SETTINGS.heatFactor
    else
        R_pack = TEMPERATURE_SETTINGS.rSpecOhmAh * batteryCells / ah  -- Fallback
    end
    local C_th   = TEMPERATURE_SETTINGS.cthPerCellAh * batteryCells * ah  -- [J/K]
    
    -- Heizleistung aus effektivem Strom (v-4.1: Sensor vor Drosselmodell)
    local I = getEffectiveCurrent()
    if I == nil or I < 0 then I = 0 end
    local P = I * I * R_pack  -- [W]
    
    -- Kühlrate: aktiv (Motor läuft → Fahrtwind/Propellerstrahl) oder passiv
    local rates = COOLING_RATES[coolingSetting] or COOLING_RATES[3]
    local motorOn = I >= TEMPERATURE_SETTINGS.motorOnCurrent
    local kPerMin = motorOn and rates[1] or rates[2]
    local k = kPerMin / 60.0 * C_th  -- [W/K]
    
    -- Kern: Wärmebilanz
    batteryTempCore = batteryTempCore + 
        timeDelta * (P - k * (batteryTempCore - T_amb)) / C_th
    
    -- Oberfläche folgt dem Kern mit Tiefpass (Wärmediffusion durch den Akku)
    batteryTemperature = batteryTemperature + 
        timeDelta * (batteryTempCore - batteryTemperature) / TEMPERATURE_SETTINGS.tauCoreSurf
    
    -- Begrenzungen
    local maxTemp = T_amb + TEMPERATURE_SETTINGS.maxTempDifference
    if batteryTempCore < T_amb then batteryTempCore = T_amb end
    if batteryTempCore > maxTemp then batteryTempCore = maxTemp end
    if batteryTemperature < T_amb then batteryTemperature = T_amb end
    if batteryTemperature > maxTemp then batteryTemperature = maxTemp end
end

-- ============================================================================
-- TELEMETRIE-FUNKTIONEN
-- ============================================================================

-- Liest Strom von Sensor
getCurrentFromTelemetry = function()
    if currentSensorId ~= nil and currentParam ~= nil then
        local sensor = system.getSensorByID(currentSensorId, currentParam)
        if sensor ~= nil and sensor.valid then
            return sensor.value or 0.0
        end
    end
    
    return 0.0
end

-- ============================================================================
-- EINHEITLICHE STROMQUELLE (v-4.1)
-- Priorität: 1. Stromsensor (falls zugewiesen und gültig)
--            2. Drosselmodell (getCurrentConsumption, aus Angleich-Punkten)
-- Wird verwendet von: Coulomb-Zählung, Temperaturmodell, C-Wert, Anzeige.
-- Setzt currentSourceIsSensor für nachgelagerte Logik.
-- ============================================================================
getEffectiveCurrent = function()
    if currentSensorId ~= nil and currentParam ~= nil then
        local sensor = system.getSensorByID(currentSensorId, currentParam)
        if sensor ~= nil and sensor.valid and sensor.value ~= nil then
            currentSourceIsSensor = true
            local v = sensor.value
            if v < 0 then v = 0 end
            return v
        end
    end
    currentSourceIsSensor = false
    return getCurrentConsumption()
end

-- Liest Spannung von Sensor
getVoltageFromTelemetry = function()
    if not batteryCells or batteryCells <= 0 then
        batteryCells = 3
        return 0.0
    end
    
    if voltageSensorId ~= nil and voltageParam ~= nil then
        local sensor = system.getSensorByID(voltageSensorId, voltageParam)
        if sensor ~= nil and sensor.valid and sensor.value then
            return sensor.value
        end
    end
    
    return 0.0
end

-- ============================================================================
-- LIVE-TELEMETRIE-EXPORT (für calca-Log)
-- Schreibt Roh-Sensorwerte einmal pro loop() in _G["calca-Plus_G"].live
-- nil = Sensor ungültig oder nicht zugewiesen → Empfänger aus, Sensor fehlt etc.
-- Andere calca-Apps lesen passiv und werten timestamp_ms zur Frische-Prüfung aus.
-- ============================================================================
updateLiveTelemetry = function()
    if not _G["calca-Plus_G"] then return end
    local L = _G["calca-Plus_G"].live
    if not L then return end
    
    L.timestamp_ms = system.getTimeCounter()
    
    -- Spannung pro Zelle (Roh, vor allen Korrekturen)
    L.uRaw_cell = nil
    if voltageSensorId ~= nil and voltageParam ~= nil and batteryCells and batteryCells > 0 then
        local s = system.getSensorByID(voltageSensorId, voltageParam)
        if s ~= nil and s.valid and s.value then
            L.uRaw_cell = s.value / batteryCells
        end
    end
    
    -- Strom (A): I_A = gemessen (Sensor), I_A_calc = berechnet (Drosselmodell)
    -- calca-Log kann beide nebeneinander aufzeichnen (Modell-Validierung)
    L.I_A = nil
    if currentSensorId ~= nil and currentParam ~= nil then
        local s = system.getSensorByID(currentSensorId, currentParam)
        if s ~= nil and s.valid and s.value then
            L.I_A = s.value
        end
    end
    L.I_A_calc = getCurrentConsumption()
    
    -- Temperatur (°C) - v-4.0: berechnete Oberflächentemperatur
    -- (kein Sensor mehr; calca-Log misst mit eigenem Sensor zur Validierung)
    L.T_C = batteryTemperature
    L.T_C_peak = batteryTempCore
    
    -- Drosselstellung in % (-100..+100)
    L.throttle = nil
    if throttleInput ~= nil then
        local t = system.getInputsVal(throttleInput)
        if t ~= nil then
            L.throttle = t * 100.0
        end
    end
    
    -- Motorsicherheits-Schalter (true = safe/gesichert, false = ready/scharf)
    L.motorSwitch = nil
    if motorSwitchInput ~= nil then
        local m = system.getInputsVal(motorSwitchInput)
        if m ~= nil then
            L.motorSwitch = m > 0
        end
    end
    
    -- v-4.4: dynamischer Belastbarkeits-C (ungefiltert, zur Studie der
    -- Konvergenz) und geglättete Spannung
    L.c_dyn = (cMaxCandidate > 0) and cMaxCandidate or nil
    L.uSmooth = (cached.uSmooth > 0) and cached.uSmooth or nil
end

-- ============================================================================
-- KAPAZITÄTSBESTIMMUNG AUS SPANNUNG (nicht mehr verwendet, Logik ist jetzt in checkReceiverConnection)
-- ============================================================================

-- Diese Funktion ist jetzt OBSOLET - die Logik wurde in checkReceiverConnection integriert
local function determineCapacityFromVoltage()
    -- Diese Funktion wird nicht mehr aufgerufen
    return false
end

-- ============================================================================
-- HILFSFUNKTIONEN
-- ============================================================================

-- Berechnet intelligente Standardwerte für Stromverbrauch
local function calculateSmartDefaults(capacity)
    local capacityAh = capacity / 1000.0
    local maxCurrent = capacityAh * CURRENT_FACTORS.maxRate
    
    return {
        idle = maxCurrent * CURRENT_FACTORS.idle,
        low = maxCurrent * CURRENT_FACTORS.throttle25,
        mid = maxCurrent * CURRENT_FACTORS.throttle50,
        high = maxCurrent * CURRENT_FACTORS.throttle75,
        full = maxCurrent
    }
end

-- Aktualisiert Akku-Kapazität nach Wechsel
local function updateCurrentBatteryCapacity()
    if currentBattery == 1 then
        batteryCapacity = batteryCapacity1
        batteryCRate = batteryCRate1
    else
        batteryCapacity = batteryCapacity2
        batteryCRate = batteryCRate2
    end
    
    batteryCRateDyn = calculateDynamicCRate()
end

-- Aktualisiert globale Exportvariable
updateGlobalData = function()
    if not _G["calca-Plus_G"] then return end
    
    local globalData = _G["calca-Plus_G"]
    
    -- Akku-Daten
    globalData.batteryCapacity = batteryCapacity
    globalData.batteryCapacity1 = batteryCapacity1
    globalData.batteryCapacity2 = batteryCapacity2
    globalData.batteryCRate1 = batteryCRate1
    globalData.batteryCRate2 = batteryCRate2
    globalData.batteryCRateDyn = batteryCRateDyn
    globalData.currentBattery = currentBattery
    globalData.batteryCells = batteryCells
    globalData.batteryCRate = batteryCRate
    globalData.remainingPercent = remainingPercent
    globalData.consumedCapacity = consumedCapacity
    globalData.actualCurrent = cached.currentCurrent  -- v-5.8: Ist-Strom in A
    globalData.uSmooth = cached.uSmooth               -- v-5.8: Ruhespannung/Zelle in V
    globalData.batteryTempCore = batteryTempCore      -- v-5.8: Kerntemperatur in °C
    globalData.mainAlarmPercent = mainAlarmPercent
    globalData.preAlarmPercent = mainAlarmPercent + 5
    
    -- Stromwerte
    globalData.currentValues.idle = currentValues.idle
    globalData.currentValues.low = currentValues.low
    globalData.currentValues.mid = currentValues.mid
    globalData.currentValues.high = currentValues.high
    globalData.currentValues.full = currentValues.full
    
    -- Geber
    globalData.inputs.throttleInput = throttleInput
    globalData.inputs.batterySwitch = batterySwitch
    globalData.inputs.switchType = switchType
    globalData.inputs.motorSwitchInput = motorSwitchInput
    globalData.inputs.capacityQueryInput = capacityQueryInput
    globalData.inputs.resetCapacityInput = resetCapacityInput
    
    -- Telemetrie
    globalData.telemetry.voltageSensorId = voltageSensorId
    globalData.telemetry.voltageParam = voltageParam
    globalData.telemetry.currentSensorId = currentSensorId
    globalData.telemetry.currentParam = currentParam
    
    -- Korrekturen
    globalData.corrections.currentCorrectionEnabled = CURRENT_CORRECTION.enabled
    globalData.corrections.currentCorrectionMode = CURRENT_CORRECTION.mode  -- v-5.8
    globalData.corrections.percentageCorrectionValue = PERCENTAGE_CORRECTION.value
    
    -- Status berechnet/gemessen
    for i = 1, 5 do
        globalData.valueIsDefault[i] = valueIsDefault[i]
    end
    
    globalData.metadata.version = APP_VERSION  -- v-5.8: Version automatisch uebernehmen
    globalData.metadata.lastUpdate = system.getTimeCounter()
    -- v-4.6: Umgebungstemperatur exportieren (calca-Log liest sie statt
    -- eigener Eingabe, damit sie nur einmal gesetzt werden muss)
    globalData.ambientTemp = ambientTempSetting
end

-- Prüft ob Antriebsakku-Spannung verfügbar ist und bestimmt Kapazität
checkReceiverConnection = function()
    -- Nur im Normal-Modus und nur einmal ausführen
    if operationMode ~= OPERATION_MODES.NORMAL or capacityDeterminationDone then
        return
    end
    
    -- Mehrfachflug-Modus: Keine automatische Kapazitätsbestimmung
    if operationMode == OPERATION_MODES.MULTIPLE_FLIGHTS then
        return
    end
    
    -- Prüfe ob gültige Spannung vorhanden ist
    if not voltageSensorId or not voltageParam or batteryCells <= 0 then
        return
    end
    
    local voltage = getVoltageFromTelemetry()
    
    -- Keine Spannung verfügbar - warten
    if voltage <= 0 then 
        uRawGuard.capRef = 0
        return 
    end
    
    local voltagePerCell = voltage / batteryCells
    
    -- Spannung muss im realistischen Bereich sein (3.5 - 4.4V pro Zelle)
    if voltagePerCell < 3.5 or voltagePerCell > 4.4 then
        uRawGuard.capRef = 0
        return
    end
    
    -- v-6.6: Nicht mehr den allerersten Wert uebernehmen. Laeuft der Empfaenger
    -- schon, wenn der Akku eingesteckt wird, liegt dieser Wert noch auf der
    -- Anstiegsrampe des Sensors und ergibt eine viel zu tiefe Kapazitaet.
    -- Gewartet wird, bis die Spannung settleMs lang nicht mehr gestiegen ist.
    local nowT = system.getTimeCounter()
    if uRawGuard.capRef <= 0 or voltagePerCell > uRawGuard.capRef + uRawGuard.riseEps then
        -- erster Wert im Bereich oder die Spannung steigt noch: Wartezeit (neu) starten
        uRawGuard.capRef = voltagePerCell
        uRawGuard.capSince = nowT
        return
    end
    if nowT - uRawGuard.capSince < uRawGuard.settleMs then
        return
    end
    if voltagePerCell < uRawGuard.capRef - uRawGuard.dropTol then
        -- der Hoechstwert war ein Ausreisser (oder es liegt schon Last an): neu warten
        uRawGuard.capRef = voltagePerCell
        uRawGuard.capSince = nowT
        return
    end
    uRawGuard.capRef = 0

    -- EINGESCHWUNGENE SPANNUNG ERKANNT - Kapazität bestimmen
    
    -- Kapazität aus Spannung bestimmen (mit kalter Tabelle)
    local capacityPercent = interpolateCapacityFromVoltage(voltagePerCell, false)
    
    remainingPercent = capacityPercent
    consumedCapacity = batteryCapacity * (100 - capacityPercent) / 100
    
    -- Alarm-Flags setzen
    local preAlarmPercent = mainAlarmPercent + 5
    preAlarmPlayed = remainingPercent <= preAlarmPercent
    mainAlarmPlayed = remainingPercent <= mainAlarmPercent
    fiftyPercentPlayed = remainingPercent <= 50
    
    -- Fertig - nie wieder überschreiben!
    capacityDeterminationDone = true
    
    -- Stabilisierung initialisieren
    initializeUDeltaStabilization()
    
    -- Meldung an Benutzer
    system.messageBox(string.format(trans11.msgCapacityDetermined, remainingPercent), 3)
    
    -- Speichern
    saveSettings()
    updateGlobalData()
end

-- ============================================================================
-- ROBUSTES SPEICHERN (v-5.9)
-- ----------------------------------------------------------------------------
-- Die Jeti-API serialisiert NUR Integer, Strings und SwitchItems. Ein Float in
-- einer pSave-Tabelle (z.B. 87.3) ist nicht darstellbar und kann den ganzen
-- Parameter unbrauchbar machen. Ausserdem gibt pSave im Fehlerfall nil zurueck,
-- was bisher nirgends geprueft wurde - ein fehlgeschlagener Save fiel erst beim
-- naechsten Modellwechsel auf.
--
-- Die Wrapper erzwingen deshalb:
--   * jeder Zahlenwert wird hart auf einen 32-Bit-Integer gerundet
--   * nil-Luecken in Tabellen werden mit 0 aufgefuellt (keine Abschneidung!)
--   * der Rueckgabewert von pSave wird geprueft und gemeldet
-- Alle Zustaende stecken in EINER Tabelle, weil der Haupt-Chunk das
-- 200-Local-Limit von Lua bereits vollstaendig ausschoepft.
-- ============================================================================

-- Persistenz-Teil derselben Tabelle (siehe oben, 200-Local-Limit)
app.pFailed     = false    -- mindestens ein pSave ist fehlgeschlagen
app.pFailedKey  = nil      -- Name des betroffenen Parameters
app.pWarned     = false    -- Fehlermeldung wurde bereits angezeigt
app.pLost       = false    -- Verdacht auf Datenverlust beim Laden
app.pFormOpened = false    -- Einstellungsformular wurde in dieser Sitzung geoeffnet

-- Erzwingt einen gueltigen 32-Bit-Integer (Jeti: lua_Integer = 4 Byte)
app.pToInt = function(v, default)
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
    if v ~= v then return default end                       -- NaN abfangen
    if v >  2000000000 then return  2000000000 end          -- +/-inf und Ausreisser
    if v < -2000000000 then return -2000000000 end
    return math.floor(v + 0.5)                              -- liefert Integer-Subtyp
end

-- Einzelparameter speichern (auch SwitchItems und Strings)
app.pSave = function(key, value)
    local ok = system.pSave(key, value)
    if ok == nil and value ~= nil then
        app.pFailed = true
        app.pFailedKey = key
    end
    return ok
end

-- Tabelle speichern: n Elemente, alles ausser Strings wird zu Integer gezwungen
app.pSaveTable = function(key, t, n)
    for i = 1, n do
        local v = t[i]
        if type(v) == "string" then
            if #v > 60 then t[i] = string.sub(v, 1, 60) end  -- Jeti-Limit 64 Byte
        else
            t[i] = app.pToInt(v)                           -- fuellt auch nil mit 0
        end
    end
    return app.pSave(key, t)
end

-- ============================================================================
-- SPEICHERN - Tabellen-Format (max. 11 Parameter statt 50+)
-- Jeti API erlaubt max. 30 Parameter pro App!
-- SwitchItems müssen einzeln bleiben, Integer/Strings werden in Tabellen gepackt.
-- ============================================================================

saveSettings = function()
    -- v-5.9 SCHREIBSCHUTZ: Wenn beim Laden ein Datenverlust vermutet wurde
    -- (SwitchItems vorhanden, Konfiguration aber weg), darf NICHT automatisch
    -- mit Defaults ueberschrieben werden. Ein einmaliger Lesefehler bleibt so
    -- folgenlos und der naechste Start kann die Daten wieder korrekt lesen.
    -- Sobald der Benutzer das Einstellungsformular oeffnet, wird wieder normal
    -- gespeichert.
    if app.pLost and not app.pFormOpened then
        updateGlobalData()
        return
    end

    -- Tabelle 1: Akku-Konfiguration (8 Elemente)
    -- {capacity1, capacity2, cRate1, cRate2, switchType, currentBattery, cells, setupDone}
    -- v-5.9: [8] wird nur noch aus throttleInput abgeleitet (Rueckwaertskompatibilitaet)
    app.pSaveTable("battCfg", {
        batteryCapacity1,                                   -- [1]
        batteryCapacity2,                                   -- [2]
        batteryCRate1,                                      -- [3]
        batteryCRate2,                                      -- [4]
        switchType,                                         -- [5]
        currentBattery,                                     -- [6]
        batteryCells,                                       -- [7]
        (throttleInput ~= nil) and 1 or 0                   -- [8]
    }, 8)
    
    -- Tabelle 2: Alarm- und Modus-Einstellungen (6 Elemente)
    -- {opMode, mainAlarm%, tempAlarm°, uSmoothAlarm*100, displayBgWhite, cooling}
    app.pSaveTable("alarmCfg", {
        operationMode,                                      -- [1]
        mainAlarmPercent,                                    -- [2]
        tempAlarmDegrees,                                    -- [3]
        math.floor(uSmoothAlarmVoltage * 100 + 0.5),       -- [4]
        displayBgWhite,                                     -- [5]
        coolingSetting,                                     -- [6] Kühlung 1-5 (v-4.0)
        ambientTempSetting,                                 -- [7] Umgebungstemp °C (v-4.5)
        app.silent                                          -- [8] Stummschaltung (v-5.9)
    }, 8)
    
    -- Tabelle 3: Sensor-IDs (4 Elemente, v-4.0: Temperatursensor entfernt)
    -- {voltSensorId, voltParam, currSensorId, currParam}
    app.pSaveTable("sensCfg", {
        voltageSensorId or 0,                               -- [1]
        voltageParam or 0,                                  -- [2]
        currentSensorId or 0,                               -- [3]
        currentParam or 0                                   -- [4]
    }, 4)
    
    -- Tabelle 4: Stromwerte und Korrekturen (10 Elemente)
    -- {idle*100, low*10, mid*10, high*10, full*10, corrEnabled, corrValue, firstRun, defaultsCalc, defaultBits}
    -- v-5.9: 2^n liefert in Lua 5.3 IMMER einen Float (31.0 statt 31).
    -- Deshalb feste Integer-Wertigkeiten statt Potenzrechnung.
    local defaultBits = 0
    local bitValue = 1
    for i = 1, 5 do
        if valueIsDefault[i] then
            defaultBits = defaultBits + bitValue
        end
        bitValue = bitValue * 2
    end
    app.pSaveTable("currCfg", {
        math.floor(currentValues.idle * 100),               -- [1]
        math.floor(currentValues.low * 10 + 0.5),          -- [2]
        math.floor(currentValues.mid * 10 + 0.5),          -- [3]
        math.floor(currentValues.high * 10 + 0.5),         -- [4]
        math.floor(currentValues.full * 10 + 0.5),         -- [5]
        CURRENT_CORRECTION.mode,                            -- [6] 0=Off,1=Prop,2=Imp
        PERCENTAGE_CORRECTION.value,                        -- [7]
        isFirstRun and 1 or 0,                             -- [8]
        defaultsCalculated and 1 or 0,                     -- [9]
        defaultBits                                         -- [10]
    }, 10)
    
    -- Tabelle 5: Laufzeit-Status (6 Elemente, Integer + String gemischt)
    -- {flightStartCap, uCorrInt*10000, consumed*10, remaining*10, uDeltaState, cMaxEff*10}
    -- v-5.9: [1] war bisher ein Float (= remainingPercent, z.B. 87.3) und damit
    -- fuer pSave gar nicht darstellbar. Jetzt ganze Prozent (Integer).
    app.pSaveTable("stateCfg", {
        flightStartCapacity,                                -- [1] ganze % (v-5.9)
        math.floor(uCorrIntegrator * 10000),               -- [2]
        math.floor(consumedCapacity * 10 + 0.5),           -- [3]
        math.floor(remainingPercent * 10 + 0.5),           -- [4]
        uDeltaState,                                       -- [5] (String)
        math.floor(cMaxEff * 10 + 0.5)                      -- [6] Belastbarkeits-C *10 (v-4.1)
    }, 6)
    
    -- SwitchItems: Müssen einzeln bleiben (5 Parameter)
    app.pSave("batterySwitch", batterySwitch)
    app.pSave("throttleInput", throttleInput)
    app.pSave("motorSwitchInput", motorSwitchInput)
    app.pSave("capacityQueryInput", capacityQueryInput)
    app.pSave("resetCapacityInput", resetCapacityInput)
    
    -- Tabelle 6: Messmodus-Daten (19 Elemente, nur bei Bedarf)
    if isMeasurementMode(operationMode) then
        local measTable = {
            measurementStep,                                -- [1]
            measurementType,                                -- [2]
            measurementWaitingFor10Percent and 1 or 0,     -- [3]
            math.floor(measurementStartCapacity * 10)      -- [4]
        }
        for i = 1, 5 do
            measTable[4 + i] = measurementStatus[i].measured and 1 or 0    -- [5]-[9]
            measTable[9 + i] = measurementStatus[i].samples                -- [10]-[14]
            measTable[14 + i] = math.floor(measuredCurrents[i] * 100)     -- [15]-[19]
        end
        app.pSaveTable("measData", measTable, 19)
    end
    
    -- Total: 5 SwitchItems + 5 Tabellen = 10 Parameter (11 im Messmodus)
    
    -- v-5.9: Fehlgeschlagenes pSave einmalig melden statt still zu ignorieren
    if app.pFailed and not app.pWarned then
        app.pWarned = true
        system.messageBox((trans11 and trans11.msgSaveFailed or "Speicherfehler")
                          .. " " .. tostring(app.pFailedKey), 5)
    end
    
    updateGlobalData()
end

-- Wendet prozentuale Korrektur an (kumulativ)
local function applyPercentageCorrection(correctionPercent)
    if correctionPercent == 0 or not currentValues or not currentValues.idle then
        return
    end
    
    local correctionFactor = 1.0 + (correctionPercent / 100.0)
    
    -- Alle Stromwerte anpassen
    currentValues.idle = currentValues.idle * correctionFactor
    currentValues.low = currentValues.low * correctionFactor
    currentValues.mid = currentValues.mid * correctionFactor
    currentValues.high = currentValues.high * correctionFactor
    currentValues.full = currentValues.full * correctionFactor
    
    -- Korrigierte Werte sind keine Defaults mehr
    valueIsDefault = {false, false, false, false, false}
    
    PERCENTAGE_CORRECTION.value = 0  -- Zurücksetzen
    
    saveSettings()
    
    -- UI neu laden
    reinitTimer = system.getTimeCounter() + 200
    reinitRequested = true
end

-- Wendet Stromkorrektur an (Stand vs. Flug), je nach Modus Propeller/Impeller
local function applyCurrentCorrection(baseCurrent, throttlePercent)
    if not CURRENT_CORRECTION.enabled or baseCurrent <= currentValues.idle then
        return baseCurrent
    end
    
    -- Faktorsatz je nach Antriebsart
    local factors = (CURRENT_CORRECTION.mode == 2)
        and CURRENT_CORRECTION.impFactors
        or  CURRENT_CORRECTION.propFactors
    
    -- Korrekturfaktor je nach Gas (Index 1=25%, 2=50%, 3=75%, 4=100%)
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
    
    -- Nur Motor-Anteil korrigieren
    local motorCurrent = baseCurrent - currentValues.idle
    return currentValues.idle + (motorCurrent * correctionFactor)
end

-- ============================================================================
-- LADEN - Tabellen-Format mit Migration von altem Einzel-Parameter-Format
-- ============================================================================

loadSettings = function()
    -- Prüfen ob neues Tabellen-Format existiert
    local testBattCfg = system.pLoad("battCfg", 0)
    local useNewFormat = (type(testBattCfg) == "table")
    
    if useNewFormat then
        -- ================================================================
        -- NEUES FORMAT: Aus Tabellen laden
        -- ================================================================
        
        -- Tabelle 1: Akku-Konfiguration
        local bc = testBattCfg  -- bereits geladen
        batteryCapacity1    = bc[1] or 2000
        batteryCapacity2    = bc[2] or 2000
        batteryCRate1       = bc[3] or 30
        batteryCRate2       = bc[4] or 30
        switchType          = bc[5] or 1
        currentBattery      = bc[6] or 1
        batteryCells        = bc[7] or 3
        -- bc[8] (altes initialSetupDone) wird bewusst ignoriert (v-5.9)
        
        -- v-5.9: Plausibilitaet - unsinnige Werte auf Default statt 0 setzen
        if batteryCapacity1 < 100 or batteryCapacity1 > 20000 then batteryCapacity1 = 2000 end
        if batteryCapacity2 < 100 or batteryCapacity2 > 20000 then batteryCapacity2 = 2000 end
        if batteryCRate1 < 1 or batteryCRate1 > 200 then batteryCRate1 = 30 end
        if batteryCRate2 < 1 or batteryCRate2 > 200 then batteryCRate2 = 30 end
        if switchType ~= 0 and switchType ~= 1 then switchType = 1 end
        if currentBattery ~= 1 and currentBattery ~= 2 then currentBattery = 1 end
        if batteryCells < 1 or batteryCells > 14 then batteryCells = 3 end
        
        -- Tabelle 2: Alarm- und Modus-Einstellungen
        local ac = system.pLoad("alarmCfg", 0)
        if type(ac) == "table" then
            operationMode       = ac[1] or OPERATION_MODES.NORMAL
            -- v-5.8: Migration des entfallenen Modus 5 (Bodenmessung Impeller)
            if operationMode == 5 then operationMode = OPERATION_MODES.MEASUREMENT_GROUND end
            mainAlarmPercent    = ac[2] or 25
            tempAlarmDegrees    = ac[3] or 60
            uSmoothAlarmVoltage = (ac[4] or 375) / 100.0
            displayBgWhite      = ac[5] or 0
            coolingSetting      = ac[6] or 3
            if coolingSetting < 1 or coolingSetting > 5 then coolingSetting = 3 end
            -- v-4.5: Umgebungstemperatur (Default 20 wenn fehlend/ungültig)
            ambientTempSetting  = ac[7] or AMBIENT_TEMP_DEFAULT
            if ambientTempSetting < AMBIENT_TEMP_MIN or ambientTempSetting > AMBIENT_TEMP_MAX then
                ambientTempSetting = AMBIENT_TEMP_DEFAULT
            end
            -- v-5.9: Stummschaltung (fehlt in aelteren Daten -> 0)
            app.silent = ac[8] or 0
            if app.silent ~= 0 and app.silent ~= 1 then app.silent = 0 end
            TEMPERATURE_SETTINGS.ambientTemp = ambientTempSetting
        else
            operationMode = OPERATION_MODES.NORMAL
            mainAlarmPercent = 25
            tempAlarmDegrees = 60
            uSmoothAlarmVoltage = 3.75
            displayBgWhite = 0
            coolingSetting = 3
            ambientTempSetting = AMBIENT_TEMP_DEFAULT
            TEMPERATURE_SETTINGS.ambientTemp = AMBIENT_TEMP_DEFAULT
        end
        
        -- Tabelle 3: Sensor-IDs
        local sc = system.pLoad("sensCfg", 0)
        if type(sc) == "table" then
            voltageSensorId = (sc[1] or 0) == 0 and nil or sc[1]
            voltageParam    = (sc[2] or 0) == 0 and nil or sc[2]
            currentSensorId = (sc[3] or 0) == 0 and nil or sc[3]
            currentParam    = (sc[4] or 0) == 0 and nil or sc[4]
            -- sc[5]/sc[6] (alter Temperatursensor) werden ignoriert (v-4.0)
        else
            voltageSensorId = nil
            voltageParam = nil
            currentSensorId = nil
            currentParam = nil
        end
        
        -- Tabelle 4: Stromwerte und Korrekturen
        local cc = system.pLoad("currCfg", 0)
        if type(cc) == "table" then
            currentValues.idle  = (cc[1] or 50) / 100
            currentValues.low   = (cc[2] or 80) / 10
            currentValues.mid   = (cc[3] or 150) / 10
            currentValues.high  = (cc[4] or 250) / 10
            currentValues.full  = (cc[5] or 350) / 10
            -- v-4.5: [6] ist jetzt der Reduktions-Modus (0/1/2). Alte Logs mit
            -- 0/1 migrieren automatisch (1 = altes "enabled" = Propeller).
            local redMode = cc[6] or 1
            if redMode < 0 or redMode > 2 then redMode = 1 end
            setReductionMode(redMode)
            PERCENTAGE_CORRECTION.value  = cc[7] or 0
            isFirstRun          = ((cc[8] or 0) == 1)
            defaultsCalculated  = ((cc[9] or 0) == 1)
            
            -- defaultBits entpacken (31 = 11111 binär = alle Defaults)
            local bits = cc[10] or 31
            for i = 1, 5 do
                valueIsDefault[i] = (bits % 2) == 1
                bits = math.floor(bits / 2)
            end
        else
            currentValues.idle = 0.50
            currentValues.low = 8.0
            currentValues.mid = 15.0
            currentValues.high = 25.0
            currentValues.full = 35.0
            setReductionMode(1)
            PERCENTAGE_CORRECTION.value = 0
            isFirstRun = true
            defaultsCalculated = false
            valueIsDefault = {true, true, true, true, true}
        end
        
        -- Tabelle 5: Laufzeit-Status
        local st = system.pLoad("stateCfg", 0)
        if type(st) == "table" then
            flightStartCapacity = st[1] or 100
            uCorrIntegrator     = (st[2] or 0) / 10000.0
            consumedCapacity    = (st[3] or 0) / 10.0
            remainingPercent    = (st[4] or 1000) / 10.0
            uDeltaState         = st[5] or "waiting"
            cMaxEff             = (st[6] or 0) / 10.0
        else
            flightStartCapacity = 100
            uCorrIntegrator = 0
            consumedCapacity = 0
            remainingPercent = 100
            uDeltaState = "waiting"
        end
        
        -- SwitchItems (einzeln)
        batterySwitch      = system.pLoad("batterySwitch", nil)
        throttleInput      = system.pLoad("throttleInput", nil)
        motorSwitchInput   = system.pLoad("motorSwitchInput", nil)
        capacityQueryInput = system.pLoad("capacityQueryInput", nil)
        resetCapacityInput = system.pLoad("resetCapacityInput", nil)
        
    else
        -- ================================================================
        -- ALTES FORMAT: Migration von Einzel-Parametern
        -- ----------------------------------------------------------------
        -- v-5.9 WICHTIG: Fehlendes battCfg heisst NICHT automatisch
        -- "altes Format". Es kann auch ein Lesefehler oder ein verlorener
        -- Datensatz sein. Frueher wurde in diesem Fall bedingungslos mit
        -- Defaults ueberschrieben UND die alten Keys geloescht - damit war
        -- der Schaden endgueltig. Jetzt wird nur migriert, wenn wirklich
        -- ein alter Einzelparameter existiert.
        -- ================================================================
        
        local hasOldData = (system.pLoad("currentIdle", nil) ~= nil)
                        or (system.pLoad("batteryCapacity1", nil) ~= nil)
                        or (system.pLoad("operationMode", nil) ~= nil)
                        or (system.pLoad("isFirstRun", nil) ~= nil)
        
        batteryCapacity1 = system.pLoad("batteryCapacity1", 2000)
        batteryCapacity2 = system.pLoad("batteryCapacity2", 2000)
        batteryCRate1 = system.pLoad("batteryCRate1", 30)
        batteryCRate2 = system.pLoad("batteryCRate2", 30)
        batterySwitch = system.pLoad("batterySwitch", nil)
        switchType = system.pLoad("switchType", 1)
        currentBattery = system.pLoad("currentBattery", 1)
        
        throttleInput = system.pLoad("throttleInput", nil)
        motorSwitchInput = system.pLoad("motorSwitchInput", nil)
        capacityQueryInput = system.pLoad("capacityQueryInput", nil)
        resetCapacityInput = system.pLoad("resetCapacityInput", nil)
        
        operationMode = system.pLoad("operationMode", OPERATION_MODES.NORMAL)
        -- v-5.8: Migration des entfallenen Modus 5 (Bodenmessung Impeller)
        if operationMode == 5 then operationMode = OPERATION_MODES.MEASUREMENT_GROUND end
        mainAlarmPercent = system.pLoad("mainAlarmPercent", 25)
        tempAlarmDegrees = system.pLoad("tempAlarmDegrees", 60)
        local uSmoothAlarmInt = system.pLoad("uSmoothAlarmVoltage", 375)
        uSmoothAlarmVoltage = uSmoothAlarmInt / 100.0
        
        local loadedVoltageSensorId = system.pLoad("voltageSensorId", 0)
        local loadedVoltageParam = system.pLoad("voltageParam", 0)
        local loadedCurrentSensorId = system.pLoad("currentSensorId", 0)
        local loadedCurrentParam = system.pLoad("currentParam", 0)
        voltageSensorId = loadedVoltageSensorId == 0 and nil or loadedVoltageSensorId
        voltageParam = loadedVoltageParam == 0 and nil or loadedVoltageParam
        currentSensorId = loadedCurrentSensorId == 0 and nil or loadedCurrentSensorId
        currentParam = loadedCurrentParam == 0 and nil or loadedCurrentParam
        
        batteryCells = system.pLoad("batteryCells", 3)
        -- v-4.5: Reduktions-Modus laden; Migration vom alten 0/1-Flag (1→Propeller)
        local loadedRedMode = system.pLoad("currentReductionMode", nil)
        if loadedRedMode == nil then
            loadedRedMode = (system.pLoad("currentCorrectionEnabled", 1) == 1) and 1 or 0
        end
        setReductionMode(loadedRedMode)
        PERCENTAGE_CORRECTION.value = system.pLoad("percentageCorrectionValue", 0)
        
        uDeltaState = system.pLoad("uDeltaState", "waiting")
        flightStartCapacity = system.pLoad("flightStartCapacity", 100)
        uCorrIntegrator = system.pLoad("uCorrIntegrator", 0) / 10000.0
        
        isFirstRun = (system.pLoad("isFirstRun", 1) == 1)
        defaultsCalculated = (system.pLoad("defaultsCalculated", 0) == 1)
        
        local idleInt = system.pLoad("currentIdle", 50)
        currentValues.idle = idleInt / 100
        currentValues.low = system.pLoad("currentLow", 80) / 10
        currentValues.mid = system.pLoad("currentMid", 150) / 10
        currentValues.high = system.pLoad("currentHigh", 250) / 10
        currentValues.full = system.pLoad("currentFull", 350) / 10
        
        -- Bei Migration: Status unbekannt, als Defaults behandeln
        valueIsDefault = {true, true, true, true, true}
        
        consumedCapacity = 0
        remainingPercent = 100
        if operationMode == OPERATION_MODES.MULTIPLE_FLIGHTS then
            consumedCapacity = system.pLoad("consumedCapacity", 0)
            remainingPercent = system.pLoad("remainingPercent", 100)
        end
        
        -- v-5.9: Kein alter Datensatz gefunden, aber SwitchItems sind da?
        -- Dann ist die Konfiguration verloren gegangen. In diesem Fall NICHTS
        -- speichern und NICHTS loeschen - sonst wird der Verlust zementiert.
        -- Der Benutzer bekommt in init() eine Meldung, ein Aus/Einschalten
        -- kann die Daten wieder lesbar machen.
        if not hasOldData and (throttleInput ~= nil or batterySwitch ~= nil) then
            app.pLost = true
        end
        
        -- Migration: Im neuen Format speichern
        -- (saveSettings() schreibt bei app.pLost nichts - siehe Schreibschutz)
        saveSettings()
        
        -- Alte Einzel-Parameter löschen (Speicher freigeben)
        local oldParams = {
            "batteryCapacity1", "batteryCapacity2", "batteryCRate1", "batteryCRate2",
            "switchType", "currentBattery", "batteryCells", "initialSetupDone",
            "operationMode", "mainAlarmPercent", "tempAlarmDegrees", "uSmoothAlarmVoltage",
            "voltageSensorId", "voltageParam", "currentSensorId", "currentParam",
            "currentCorrectionEnabled", "percentageCorrectionValue",
            "currentIdle", "currentLow", "currentMid", "currentHigh", "currentFull",
            "isFirstRun", "defaultsCalculated",
            "uDeltaState", "flightStartCapacity", "uCorrIntegrator",
            "consumedCapacity", "remainingPercent",
            "measurementStep", "measurementType", 
            "measurementWaitingFor10Percent", "measurementStartCapacity"
        }
        -- v-5.9: Nur loeschen, wenn tatsaechlich alte Daten migriert wurden
        if hasOldData then
            for _, param in ipairs(oldParams) do
                system.pSave(param, nil)
            end
            for i = 1, 5 do
                system.pSave("measStatus" .. i .. "_measured", nil)
                system.pSave("measStatus" .. i .. "_samples", nil)
                system.pSave("measCurrent" .. i, nil)
            end
        end
        -- SwitchItems behalten (gleiche Namen im neuen Format)
    end
    
    -- ================================================================
    -- GEMEINSAME NACHBEARBEITUNG (beide Formate)
    -- ================================================================
    
    -- Bei 2-Way Switch: Position beim Start bestimmt den Akku
    if switchType == 0 and batterySwitch ~= nil then
        local switchState = system.getInputsVal(batterySwitch)
        if switchState ~= nil then
            currentBattery = switchState > 0 and 2 or 1
        end
    end
    
    -- Messmodus zurücksetzen nach Neustart
    local loadedAsMeasurementMode = false
    if isMeasurementMode(operationMode) then
        loadedAsMeasurementMode = true
        operationMode = OPERATION_MODES.NORMAL
        saveSettings()
    end
    
    updateCurrentBatteryCapacity()
    
    -- Empfänger-Erkennung zurücksetzen
    rxVoltageLastState = 0
    rxConnectedTime = 0
    capacityDeterminationDone = false
    capacityDeterminationAttempts = 0
    
    -- Beim ersten Start: Intelligente Defaults berechnen
    if isFirstRun then
        local smartDefaults = calculateSmartDefaults(batteryCapacity)
        currentValues.idle = smartDefaults.idle
        currentValues.low = smartDefaults.low
        currentValues.mid = smartDefaults.mid
        currentValues.high = smartDefaults.high
        currentValues.full = smartDefaults.full
        defaultsCalculated = true
        isFirstRun = false
        saveSettings()
    end
    
    -- Mehrfachflug-Modus oder Rückkehr aus Messmodus: Gespeicherte Werte verwenden
    if operationMode ~= OPERATION_MODES.MULTIPLE_FLIGHTS and not loadedAsMeasurementMode then
        consumedCapacity = 0
        remainingPercent = 100
        initializeUDeltaStabilization()
    end
    
    updateGlobalData()
end

-- Berechnet aktuellen Stromverbrauch
-- v-6.1: ignoreSafety = true liefert den Strom der aktuellen Drosselstellung
-- auch bei gesichertem Motor (nur fuer die Anzeige in calca-Deck). Ohne
-- Parameter verhaelt sich die Funktion wie bisher.
getCurrentConsumption = function(ignoreSafety)
    if throttleInput == nil then
        return 0.0
    end
    
    local throttleValue = system.getInputsVal(throttleInput)
    if throttleValue == nil then
        return 0.0
    end
    
    -- Motor-Sicherheit prüfen
    if not ignoreSafety and motorSwitchInput ~= nil then
        local motorSwitch = system.getInputsVal(motorSwitchInput)
        if motorSwitch ~= nil and motorSwitch > 0 then
            return currentValues.idle  -- Motor gesichert
        end
    end
    
    -- Gas-Prozent berechnen (-1..1 â†’ 0..100%)
    local throttlePercent = (throttleValue + 1) * 50
    
    -- Lineare Interpolation zwischen Stützpunkten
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
    
    -- Stromkorrektur anwenden
    baseCurrent = applyCurrentCorrection(baseCurrent, throttlePercent)
    
    -- Spannungskorrektur: Motor verbraucht weniger bei niedriger Spannung
    if VOLTAGE_CORRECTION.enabled and baseCurrent > currentValues.idle then
        local voltagePercent = remainingPercent / 100.0
        local minReduction = math.max(voltagePercent, VOLTAGE_CORRECTION.minVoltage)
        
        local voltageReductionFactor = VOLTAGE_CORRECTION.factor + 
                                      (1.0 - VOLTAGE_CORRECTION.factor) * minReduction
        voltageReductionFactor = math.max(voltageReductionFactor, 
                                         1.0 - VOLTAGE_CORRECTION.maxCorrection)
        
        local motorCurrent = baseCurrent - currentValues.idle
        baseCurrent = currentValues.idle + (motorCurrent * voltageReductionFactor)
    end
    
    return baseCurrent
end

-- ============================================================================
-- TELEMETRIE-ANZEIGE (NUR ANZEIGE, KEINE BERECHNUNGEN!)
-- WICHTIG: Alle Werte werden aus der cached-Tabelle gelesen!
-- ============================================================================

-- Zeichnet uSmooth-Text mit optionalem Alarm-Hintergrund
-- Rot-Hintergrund: uRaw unter Min-Schwelle (Flugende)
-- Blau-Hintergrund: uRaw unter Kalt-Schwelle (kalter Akku)
-- Rot hat Priorität über Blau
-- Rückgabe: true wenn Hintergrund gezeichnet wurde (Text wurde dann auch gezeichnet)
local function drawUSmoothWithBackground(x, y, voltageText, normalColor, font)
    local bgColor = nil
    if uRawMinAlarmTriggered then
        bgColor = {220, 0, 0}          -- Kräftiges Rot
    elseif uRawColdAlarmTriggered then
        bgColor = {0, 110, 220}        -- Kräftiges Blau
    end
    
    if bgColor ~= nil then
        local textW = lcd.getTextWidth(font, voltageText)
        local textH = lcd.getTextHeight(font)
        -- Hintergrund mit kleinem Padding
        lcd.setColor(bgColor[1], bgColor[2], bgColor[3])
        lcd.drawFilledRectangle(x - 1, y, textW + 3, textH)
        -- Text in Weiss für Kontrast
        lcd.setColor(255, 255, 255)
        lcd.drawText(x, y, voltageText, font)
        return true
    end
    
    -- Kein Alarm-Hintergrund: normale Farbe
    lcd.setColor(normalColor[1], normalColor[2], normalColor[3])
    lcd.drawText(x, y, voltageText, font)
    return false
end

-- v-5.5: Einheitliche Statuszeile am unteren Rand für ALLE Messanzeigen
-- (Boden und Flug): drei Flags Sicherung (S/R), Spannung (V), Strom (A)
-- im Stil des Hauptdisplays, rechts die Restkapazität.
-- big = true (Flugmessung): eine Schriftstufe grösser (FONT_NORMAL, grössere
-- Flag-Kästchen), Restkapazität nur in Prozent, rechtsbündig am Rand.
-- big = false/nil (Bodenmessung): FONT_MINI, Restkapazität in % und mAh.
-- Reine Anzeige - liest nur Eingaben/Sensoren und loop()-Zustandsvariablen.
local function drawMeasStatusLine(width, height, textColor, big)
    local colorGreen = displayBgWhite == 1 and {0, 140, 0} or {0, 255, 0}
    local colorRed   = displayBgWhite == 1 and {200, 0, 0} or {255, 0, 0}
    local font       = big and FONT_NORMAL or FONT_MINI
    local flagWidth  = big and 14 or 12
    local flagHeight = big and 14 or 8
    local flagY      = height - (big and 15 or 11)
    local flagStep   = flagWidth + 2
    local textInset  = big and 2 or 3
    local textLift   = 2
    
    -- Flag 1: Motorsicherheit (S/R)
    if motorSwitchInput ~= nil then
        local motorSwitch = system.getInputsVal(motorSwitchInput)
        if motorSwitch ~= nil then
            local switchSafe = motorSwitch > 0
            local switchText = switchSafe and trans11.telemetrySafe or trans11.telemetryReady
            local bgColor = switchSafe and colorRed or colorGreen
            lcd.setColor(bgColor[1], bgColor[2], bgColor[3])
            lcd.drawFilledRectangle(0, flagY, flagWidth, flagHeight)
            lcd.setColor(0, 0, 0)
            lcd.drawText(textInset, flagY - textLift, switchText, font)
        end
    end
    
    -- Flag 2: Spannungssensor (V)
    local voltageColor = colorRed
    if voltageSensorId ~= nil and voltageParam ~= nil then
        local sensor = system.getSensorByID(voltageSensorId, voltageParam)
        if sensor ~= nil and sensor.valid then
            voltageColor = colorGreen
        end
    end
    lcd.setColor(voltageColor[1], voltageColor[2], voltageColor[3])
    lcd.drawFilledRectangle(flagStep, flagY, flagWidth, flagHeight)
    lcd.setColor(0, 0, 0)
    lcd.drawText(flagStep + textInset, flagY - textLift, "V", font)
    
    -- Flag 3: Stromsensor (A)
    local currentColor = colorRed
    if currentSensorId ~= nil and currentParam ~= nil then
        local sensor = system.getSensorByID(currentSensorId, currentParam)
        if sensor ~= nil and sensor.valid then
            currentColor = colorGreen
        end
    end
    lcd.setColor(currentColor[1], currentColor[2], currentColor[3])
    lcd.drawFilledRectangle(2 * flagStep, flagY, flagWidth, flagHeight)
    lcd.setColor(0, 0, 0)
    lcd.drawText(2 * flagStep + textInset, flagY - textLift, "A", font)
    
    -- Rechts: Restkapazität (rechtsbündig)
    -- big: nur Prozent, ganz am rechten Rand; sonst: % und mAh
    local restText
    if big then
        restText = string.format("%d%%", math.floor(remainingPercent + 0.5))
    else
        local restMah = batteryCapacity - consumedCapacity
        if restMah < 0 then restMah = 0 end
        restText = string.format("%d%% %dmAh",
            math.floor(remainingPercent + 0.5), math.floor(restMah + 0.5))
    end
    local restWidth = lcd.getTextWidth(font, restText)
    local restX = width - restWidth
    if height > 70 then restX = restX - 2 end   -- Randabschnitt grosses Display
    lcd.setColor(textColor[1], textColor[2], textColor[3])
    lcd.drawText(restX, flagY - textLift, restText, font)
end

-- Messmodus-Anzeige
local function printMeasurementTelemetry(width, height)
    if displayBgWhite == 1 then
        lcd.setColor(255, 255, 255)
    else
        lcd.setColor(0, 0, 0)
    end
    lcd.drawFilledRectangle(0, 0, width, height)
    
    local measTextColor = displayBgWhite == 1 and {0, 0, 0} or {255, 255, 255}
    local isLargeDisplay = (height > 70)
    
    -- Zusammenfassung anzeigen. v-4.8: abgeleitete (nicht direkt gemessene)
    -- Werte werden mit Tilde markiert.
    if showMeasurementSummary then
        lcd.setColor(measTextColor[1], measTextColor[2], measTextColor[3])
        local titleY = isLargeDisplay and 5 or 2
        lcd.drawText(5, titleY, trans11.measComplete, FONT_MINI)
        
        local startY = isLargeDisplay and 16 or 10
        local lineHeight = isLargeDisplay and 13 or 11
        
        for i = 1, 5 do
            local marker = " "
            if measurementType == 2 and not fstat.direct[i] then
                marker = "~"
            end
            lcd.drawText(5, startY + (i-1) * lineHeight, 
                        string.format("%3d%%:%s%.2fA", measurementStatus[i].percent, marker, measuredCurrents[i]), 
                        FONT_NORMAL)
        end
        return
    end
    
    -- v-5.1: Messflug-Anzeige - kein Quadrat-Raster, sondern ein
    -- Abdeckungsbalken (Ausnützung des Gasweges) plus Status der zwingenden
    -- Endpunkte 0% und 100%. Alle Werte kommen aus dem loop()-Cache.
    if measurementType == 2 then
        local titleY = isLargeDisplay and 4 or 2
        lcd.setColor(measTextColor[1], measTextColor[2], measTextColor[3])
        if not fstat.started then
            lcd.drawText(5, titleY, trans11.measFlightArm, FONT_NORMAL)
        else
            lcd.drawText(5, titleY, trans11.measFlightLogging, FONT_NORMAL)
        end
        
        -- Abdeckungsbalken: 21 Segmente über die Breite (0..100% Gasweg)
        local barX = 5
        local barY = isLargeDisplay and 24 or 18
        local barH = isLargeDisplay and 20 or 14
        local barW = width - 10
        local segW = barW / fstat.NUM_BINS
        local coveredCount = 0
        for b = 1, fstat.NUM_BINS do
            local sx = barX + math.floor((b - 1) * segW)
            local sw = math.max(1, math.floor(segW) - 1)
            if fstat.binCovered[b] then
                coveredCount = coveredCount + 1
                lcd.setColor(0, 210, 0, 200)   -- grün = genug Daten
            else
                lcd.setColor(120, 120, 120, 120)  -- grau = noch offen
            end
            lcd.drawFilledRectangle(sx, barY, sw, barH)
        end
        lcd.setColor(measTextColor[1], measTextColor[2], measTextColor[3])
        lcd.drawRectangle(barX, barY, barW, barH)
        
        -- Endpunkt-Status 0% / 100% (zwingend für gültige Auswertung)
        local statY = barY + barH + (isLargeDisplay and 6 or 3)
        local col0  = fstat.lowOk  and {0, 200, 0} or {230, 0, 0}
        local col100 = fstat.highOk and {0, 200, 0} or {230, 0, 0}
        lcd.setColor(col0[1], col0[2], col0[3])
        lcd.drawText(barX, statY, "0%", FONT_NORMAL)
        lcd.setColor(col100[1], col100[2], col100[3])
        lcd.drawText(barX + (isLargeDisplay and 44 or 38), statY, "100%", FONT_NORMAL)
        
        -- Abdeckung in Prozent + Samplezahl
        lcd.setColor(measTextColor[1], measTextColor[2], measTextColor[3])
        local pct = math.floor(coveredCount / fstat.NUM_BINS * 100 + 0.5)
        lcd.drawText(barX + (isLargeDisplay and 110 or 96), statY,
                     string.format("%d%%", pct), FONT_NORMAL)
        
        if isLargeDisplay then
            local infoY = statY + 22
            local thr = 0
            if throttleInput ~= nil then
                local tv = system.getInputsVal(throttleInput)
                if tv ~= nil then thr = (tv + 1) * 50 end
            end
            lcd.drawText(barX, infoY,
                         string.format("Gas %.0f%%   n=%d", thr, fstat.total), FONT_MINI)
        end
        
        -- v-5.5: Einheitliche Statuszeile unten - Flugmessung in grosser
        -- Schrift, Restkapazität nur in Prozent am rechten Rand
        drawMeasStatusLine(width, height, measTextColor, true)
        return
    end
    
    -- Messstatus-Quadrate für die Bodenmessung (5 Stück: 0/25/50/75/100%)
    local quadSize = isLargeDisplay and 26 or 22
    local quadGap = 3
    local startX = 5
    local startY = 5
    
    for i = 1, 5 do
        local x = startX + (i - 1) * (quadSize + quadGap)
        
        if measurementStatus[i].measured then
            lcd.setColor(0, 220, 0, 170)  -- Grün = fertig
        else
            lcd.setColor(220, 0, 0, 170)  -- Rot = offen
        end
        
        lcd.drawFilledRectangle(x, startY, quadSize, quadSize)
        lcd.setColor(measTextColor[1], measTextColor[2], measTextColor[3])
        lcd.drawRectangle(x, startY, quadSize, quadSize)
        
        local quadNumber = measurementTotalSamples - measurementStatus[i].samples
        local textX = x + (quadSize / 2) - (isLargeDisplay and 6 or 5)
        local textY = startY + (quadSize / 2) - 6
        lcd.setColor(measTextColor[1], measTextColor[2], measTextColor[3])
        lcd.drawText(textX, textY, tostring(quadNumber), FONT_NORMAL)
    end
    
    -- Anweisungen (nur Bodenmessung)
    -- v-5.5: leicht nach oben verschoben, damit die Statuszeile unten Platz hat
    local textY = isLargeDisplay and 38 or 33
    lcd.setColor(measTextColor[1], measTextColor[2], measTextColor[3])
    
    do
        -- Bodenmessung: Sequenziell
        if measurementStep == 1 then
            -- Warten auf Motor-Sicherheit aus
            if motorSwitchInput ~= nil then
                local motorSwitch = system.getInputsVal(motorSwitchInput)
                if motorSwitch ~= nil and motorSwitch > 0 then
                    lcd.drawText(5, textY, trans11.measSafetyOff, FONT_NORMAL)
                else
                    lcd.drawText(5, textY, trans11.measThrottleTo .. " 0%", FONT_NORMAL)
                end
            else
                lcd.drawText(5, textY, trans11.measThrottleTo .. " 0%", FONT_NORMAL)
            end
        elseif measurementStep >= 2 and measurementStep <= 6 then
            local currentIndex = measurementStep - 1
            local targetPercent = measurementStatus[currentIndex].percent
            lcd.drawText(5, textY, string.format("%s %d%%", trans11.measThrottleTo, targetPercent), FONT_NORMAL)
            
            -- Zusatzinfos bei großem Display
            if isLargeDisplay and measurementStatus[currentIndex].settlingStartTime > 0 then
                local currentTime = system.getTimeCounter()
                local elapsedTime = currentTime - measurementStatus[currentIndex].settlingStartTime
                
                if elapsedTime < measurementSettlingTimeMs then
                    local remainingMs = measurementSettlingTimeMs - elapsedTime
                    lcd.drawText(5, textY + 16, string.format(trans11.measStabilizing, remainingMs / 1000), FONT_MINI)
                else
                    local samples = measurementStatus[currentIndex].samples
                    lcd.drawText(5, textY + 16, string.format(trans11.measCollecting, samples, measurementTotalSamples), FONT_MINI)
                    
                    -- Fortschrittsbalken
                    -- v-5.5: feste Position (statt height-25), damit unten
                    -- Platz für Gas/Strom-Zeile und Statuszeile bleibt
                    local progress = (samples / measurementTotalSamples) * 100
                    local barWidth = width - 20
                    local barHeight = 8
                    local barX = 10
                    local barY = 65
                    
                    lcd.setColor(100, 100, 100)
                    lcd.drawRectangle(barX, barY, barWidth, barHeight)
                    
                    if progress > 0 then
                        lcd.setColor(0, 255, 0)
                        local fillWidth = math.floor((barWidth - 2) * progress / 100)
                        lcd.drawFilledRectangle(barX + 1, barY + 1, fillWidth, barHeight - 2)
                    end
                    lcd.setColor(measTextColor[1], measTextColor[2], measTextColor[3])
                end
            end
        end
    end
    
    -- v-5.5: Aktuelle Gas-Position und Live-Strom auf einer Zeile.
    -- Das frühere einzelne A-Flag entfällt hier - alle drei Flags stehen
    -- jetzt in der einheitlichen Statuszeile ganz unten.
    local infoY = isLargeDisplay and 76 or 47
    local infoFont = isLargeDisplay and FONT_NORMAL or FONT_MINI
    if throttleInput ~= nil then
        local throttleValue = system.getInputsVal(throttleInput)
        if throttleValue ~= nil then
            local throttlePercent = (throttleValue + 1) * 50
            local currentCurrent = getCurrentFromTelemetry()
            lcd.drawText(5, infoY,
                string.format("%.0f%%  %.2fA", throttlePercent, currentCurrent),
                infoFont)
        end
    end
    
    -- v-5.5: Einheitliche Statuszeile unten (Flags + Restkapazität)
    drawMeasStatusLine(width, height, measTextColor)
end

-- Einfache Telemetrie-Anzeige: Nur Restkapazität in %
local function printSimpleTelemetry(width, height)
    -- Hintergrund zeichnen
    if displayBgWhite == 1 then
        lcd.setColor(255, 255, 255)
    else
        lcd.setColor(0, 0, 0)
    end
    lcd.drawFilledRectangle(0, 0, width - 1, height - 1)
    
    local textColor = displayBgWhite == 1 and {0, 0, 0} or {255, 255, 255}
    local colorGreen = displayBgWhite == 1 and {0, 140, 0} or {0, 255, 0}
    local colorYellow = displayBgWhite == 1 and {200, 140, 0} or {255, 255, 0}
    local colorRed = displayBgWhite == 1 and {200, 0, 0} or {255, 0, 0}
    local colorOrange = displayBgWhite == 1 and {200, 120, 0} or {255, 165, 0}
    local colorBlue = displayBgWhite == 1 and {0, 100, 200} or {0, 150, 255}
    local isLargeDisplay = (height > 70)
    
    -- Prüfen ob Telemetrie-Spannung verfügbar ist
    local hasMeasuredVoltage = cached.telVoltage > 0
    
    -- ========================================================================
    -- LINKS OBEN: ZELLSPANNUNG (wie im Hauptdisplay)
    -- ========================================================================
    if hasMeasuredVoltage then
        -- Gemessene Spannung verfügbar: uSmooth anzeigen (wie im Hauptdisplay)
        if cached.uSmooth > 0 then
            local cellColor = textColor
            
            -- Farbcodierung für uSmooth (Text, falls kein Alarm-Hintergrund)
            if lcd.setColor then
                local preAlarmVoltage = uSmoothAlarmVoltage + 0.03
                if cached.uSmooth > preAlarmVoltage then
                    cellColor = colorGreen
                elseif cached.uSmooth > uSmoothAlarmVoltage then
                    cellColor = colorOrange
                else
                    cellColor = colorRed
                end
            end
            
            drawUSmoothWithBackground(0, 0, string.format("%.2fV", cached.uSmooth), cellColor, FONT_NORMAL)
            lcd.setColor(textColor[1], textColor[2], textColor[3])
        else
            -- Beim Start, wenn cached.uSmooth noch 0 ist: cached.uRaw anzeigen
            if cached.uRaw > 0 then
                lcd.setColor(colorOrange[1], colorOrange[2], colorOrange[3])  -- Orange = Warnung: Noch nicht initialisiert
                lcd.drawText(0, 0, string.format("%.2fV*", cached.uRaw), FONT_NORMAL)
                lcd.setColor(textColor[1], textColor[2], textColor[3])
            end
        end
    else
        -- Keine gemessene Spannung: Theoretische Spannung anzeigen (bereits pro Zelle)
        if cached.theoreticalVoltage > 0 then
            local voltageColor = colorBlue  -- Blau für theoretische Spannung
            
            -- Farbcodierung für theoretische Spannung
            if lcd.setColor then
                local preAlarmVoltage = uSmoothAlarmVoltage + 0.03
                if cached.theoreticalVoltage <= uSmoothAlarmVoltage then
                    voltageColor = colorRed
                elseif cached.theoreticalVoltage <= preAlarmVoltage then
                    voltageColor = colorOrange
                end
            end
            
            lcd.setColor(voltageColor[1], voltageColor[2], voltageColor[3])
            lcd.drawText(0, 0, string.format("%.2fV", cached.theoreticalVoltage), FONT_NORMAL)
            lcd.setColor(textColor[1], textColor[2], textColor[3])
        end
    end
    
    -- ========================================================================
    -- RECHTS OBEN: TEMPERATUR (wie im Hauptdisplay)
    -- ========================================================================
    local tempColor = textColor
    if lcd.setColor then
        local preAlarmTemp = tempAlarmDegrees - 10
        if batteryTempCore < preAlarmTemp then
            tempColor = colorGreen
        elseif batteryTempCore < tempAlarmDegrees then
            tempColor = colorOrange
        else
            tempColor = colorRed
        end
    end
    
    lcd.setColor(tempColor[1], tempColor[2], tempColor[3])
    local tempText = string.format("%.0f (%.0f)°C", batteryTemperature, batteryTempCore)
    local tempX = width - lcd.getTextWidth(FONT_NORMAL, tempText)
    -- Im großen Display 2 Pixel weiter nach links wegen Randabschnitt
    if isLargeDisplay then
        tempX = tempX - 2
    end
    lcd.drawText(tempX, 0, tempText, FONT_NORMAL)
    lcd.setColor(textColor[1], textColor[2], textColor[3])
    
    -- ========================================================================
    -- MITTE: PROZENTZAHL IN MAXIMALER GRÖSSE
    -- ========================================================================
    local percentColor = textColor
    if lcd.setColor then
        local preAlarmPercent = mainAlarmPercent + 5
        if remainingPercent > preAlarmPercent then
            percentColor = colorGreen
        elseif remainingPercent > mainAlarmPercent then
            percentColor = colorYellow
        else
            percentColor = colorRed
        end
    end
    
    lcd.setColor(percentColor[1], percentColor[2], percentColor[3])
    local percentText = string.format("%.0f%%", remainingPercent)
    local textWidth = lcd.getTextWidth(FONT_MAXI, percentText)
    
    -- Position anpassen je nach Display-Größe
    local x = (width - textWidth) / 2
    local y
    if isLargeDisplay then
        -- Großes Display: 20 Pixel höher als Mitte
        y = (height / 2) - 30
    else
        -- Kleines Display: Mittig
        local textHeight = 38
        y = (height - textHeight) / 2
    end
    
    lcd.drawText(x, y, percentText, FONT_MAXI)
    lcd.setColor(textColor[1], textColor[2], textColor[3])
    
    -- ========================================================================
    -- LINKS MITTE: STATUS-SYMBOLE "C" UND "M" IN GELB
    -- ========================================================================
    local leftSymbolX = 0
    local leftSymbolY
    if isLargeDisplay then
        -- Großes Display: 20 Pixel höher als Mitte
        leftSymbolY = (height / 2) - 27
    else
        -- Kleines Display: 10 Pixel höher als Mitte
        leftSymbolY = (height / 2) - 17
    end
    
    if CURRENT_CORRECTION.enabled then
        lcd.setColor(colorYellow[1], colorYellow[2], colorYellow[3])
        lcd.drawText(leftSymbolX, leftSymbolY, trans11.telemetryCorrection, FONT_NORMAL)
        leftSymbolY = leftSymbolY + 14  -- Nächstes Symbol 14 Pixel tiefer
    end
    
    if operationMode == OPERATION_MODES.MULTIPLE_FLIGHTS then
        -- v-5.9: Das Lautsprechersymbol sitzt links ueber den Flags. Auf dem
        -- kleinen Display (151x69) liegt es genau auf dem "M" und wuerde es
        -- verdecken. In dem Fall rueckt das "M" nach rechts daneben.
        local mX = leftSymbolX
        if app.silent == 1 then
            local iconY = (isLargeDisplay and 85 or (height - 18)) - 17
            if leftSymbolY + 14 > iconY and leftSymbolY < iconY + 15 then
                mX = leftSymbolX + 18
            end
        end
        lcd.setColor(colorYellow[1], colorYellow[2], colorYellow[3])
        lcd.drawText(mX, leftSymbolY, trans11.telemetryMultiple, FONT_NORMAL)
    end
    
    lcd.setColor(textColor[1], textColor[2], textColor[3])
    
    -- ========================================================================
    -- RECHTS MITTE: AKKU-NUMMER
    -- ========================================================================
    local batteryLabel = (lng == "de") and "A" or "B"
    local batteryText = string.format("%s%d", batteryLabel, currentBattery)
    local batteryX = width - lcd.getTextWidth(FONT_NORMAL, batteryText)
    local batteryY
    if isLargeDisplay then
        -- Großes Display: 15 Pixel höher als Mitte
        batteryY = (height / 2) - 22
    else
        -- Kleines Display: Zentriert (gut positioniert)
        batteryY = (height / 2) - 7
    end
    
    -- Im großen Display 2 Pixel weiter nach links wegen Randabschnitt
    if isLargeDisplay then
        batteryX = batteryX - 2
    end
    
    lcd.drawText(batteryX, batteryY, batteryText, FONT_NORMAL)
    
    -- ========================================================================
    -- UNTEN LINKS: STATUS-FLAGS (R, V, A) IN NORMALSCHRIFT
    -- ========================================================================
    -- Position angepasst für Display-Größe
    local flagY
    if isLargeDisplay then
        -- Großes Display: Feste Position wie im Hauptdisplay (y=85)
        flagY = 85
    else
        -- Kleines Display: 2 Pixel höher als vorher
        flagY = height - 18
    end
    
    local flagSpacing = 0
    
    -- Flag 1: Motorsicherheit (S/R)
    if motorSwitchInput ~= nil then
        local motorSwitch = system.getInputsVal(motorSwitchInput)
        if motorSwitch ~= nil then
            local switchSafe = motorSwitch > 0
            local switchText = switchSafe and trans11.telemetrySafe or trans11.telemetryReady
            local flagColor = switchSafe and colorRed or colorGreen
            lcd.setColor(flagColor[1], flagColor[2], flagColor[3])
            lcd.drawText(flagSpacing, flagY, switchText, FONT_NORMAL)
            flagSpacing = flagSpacing + lcd.getTextWidth(FONT_NORMAL, switchText) + 2
        end
    end
    
    -- Flag 2: Spannungssensor (V)
    local voltageColor = colorRed
    if voltageSensorId ~= nil and voltageParam ~= nil then
        local sensor = system.getSensorByID(voltageSensorId, voltageParam)
        if sensor ~= nil and sensor.valid then
            voltageColor = colorGreen
        end
    end
    lcd.setColor(voltageColor[1], voltageColor[2], voltageColor[3])
    lcd.drawText(flagSpacing, flagY, "V", FONT_NORMAL)
    flagSpacing = flagSpacing + lcd.getTextWidth(FONT_NORMAL, "V") + 2
    
    -- Flag 3: Stromsensor (A)
    if currentSensorId ~= nil then
        local currentColor = colorRed
        if currentSensorId ~= nil and currentParam ~= nil then
            local sensor = system.getSensorByID(currentSensorId, currentParam)
            if sensor ~= nil and sensor.valid then
                currentColor = colorGreen
            end
        end
        lcd.setColor(currentColor[1], currentColor[2], currentColor[3])
        lcd.drawText(flagSpacing, flagY, "A", FONT_NORMAL)
    end
    
    lcd.setColor(textColor[1], textColor[2], textColor[3])
    
    -- ========================================================================
    -- UNTEN RECHTS: DROSSELSTELLUNG (ausgeschriebenes Label)
    -- ========================================================================
    if throttleInput ~= nil then
        local throttleValue = system.getInputsVal(throttleInput)
        if throttleValue ~= nil then
            local throttlePercent = math.floor((throttleValue + 1) * 50)
            local throttleText = string.format("%s %d%%", trans11.telemetryThrottle, throttlePercent)
            local throttleX = width - lcd.getTextWidth(FONT_NORMAL, throttleText)
            -- Im großen Display 2 Pixel weiter nach links wegen Randabschnitt
            if isLargeDisplay then
                throttleX = throttleX - 2
            end
            lcd.drawText(throttleX, flagY, throttleText, FONT_NORMAL)
        end
    end
    
    -- v-5.9: Stummschaltung - links ueber den Flags
    if app.silent == 1 then
        app.muteIcon(0, flagY - 17)
    end
end

-- Haupt-Telemetrie-Anzeige
local function printMainTelemetry(width, height)
    -- Im Messmodus: Spezielle Anzeige
    if isMeasurementMode(operationMode) then
        printMeasurementTelemetry(width, height)
        return
    end
    
    -- Hintergrund zeichnen
    if displayBgWhite == 1 then
        lcd.setColor(255, 255, 255)
    else
        lcd.setColor(0, 0, 0)
    end
    lcd.drawFilledRectangle(0, 0, width - 1, height - 1)
    
    local textColor = displayBgWhite == 1 and {0, 0, 0} or {255, 255, 255}
    local colorGreen = displayBgWhite == 1 and {0, 140, 0} or {0, 255, 0}
    local colorYellow = displayBgWhite == 1 and {200, 140, 0} or {255, 255, 0}
    local colorRed = displayBgWhite == 1 and {200, 0, 0} or {255, 0, 0}
    local colorOrange = displayBgWhite == 1 and {200, 120, 0} or {255, 165, 0}
    local colorBlue = displayBgWhite == 1 and {0, 100, 200} or {0, 150, 255}
    local colorGray = displayBgWhite == 1 and {150, 150, 150} or {100, 100, 100}
    local colorBarBg = displayBgWhite == 1 and {200, 200, 200} or {40, 40, 40}
    local isLargeDisplay = (height > 70)
    
    -- ========================================================================
    -- WICHTIG: NUR GECACHTE WERTE VERWENDEN!
    -- ========================================================================
    
    -- Prüfen ob Telemetrie-Spannung verfügbar ist
    local hasMeasuredVoltage = cached.telVoltage > 0
    
    -- ========================================================================
    -- DISPLAY-SPEZIFISCHE LAYOUTS
    -- ========================================================================
    
    if isLargeDisplay then
        -- ====================================================================
        -- GROßES DISPLAY (DS/DC 24-II): KOMPLETTES LAYOUT
        -- ====================================================================
        
        -- uSmooth mit Farbcodierung (oder theoreticalVoltage wenn keine Spannung)
        if hasMeasuredVoltage then
            if cached.uSmooth > 0 then
                local uSmoothColor = textColor
                if lcd.setColor then
                    local preAlarmVoltage = uSmoothAlarmVoltage + 0.03
                    if cached.uSmooth > preAlarmVoltage then
                        uSmoothColor = colorGreen
                    elseif cached.uSmooth > uSmoothAlarmVoltage then
                        uSmoothColor = colorOrange
                    else
                        uSmoothColor = colorRed
                    end
                end
                
                drawUSmoothWithBackground(0, 0, string.format("%.2fV", cached.uSmooth), uSmoothColor, FONT_NORMAL)
                lcd.setColor(textColor[1], textColor[2], textColor[3])
            else
                -- Beim Start, wenn cached.uSmooth noch 0 ist: cached.uRaw anzeigen
                if cached.uRaw > 0 then
                    lcd.setColor(colorOrange[1], colorOrange[2], colorOrange[3])  -- Orange = Warnung: Noch nicht initialisiert
                    lcd.drawText(0, 0, string.format("%.2fV*", cached.uRaw), FONT_NORMAL)
                    lcd.setColor(textColor[1], textColor[2], textColor[3])
                end
            end
        else
            local voltageColor = colorBlue
            if lcd.setColor then
                local preAlarmVoltage = uSmoothAlarmVoltage + 0.03
                if cached.theoreticalVoltage <= uSmoothAlarmVoltage then
                    voltageColor = colorRed
                elseif cached.theoreticalVoltage <= preAlarmVoltage then
                    voltageColor = colorOrange
                end
            end
            
            lcd.setColor(voltageColor[1], voltageColor[2], voltageColor[3])
            lcd.drawText(0, 0, string.format("%.2fV", cached.theoreticalVoltage), FONT_NORMAL)
            lcd.setColor(textColor[1], textColor[2], textColor[3])
        end
        
        -- Restkapazität in % (groß, zentriert)
        local percentColor = textColor
        if lcd.setColor then
            local preAlarmPercent = mainAlarmPercent + 5
            if remainingPercent > preAlarmPercent then
                percentColor = colorGreen
            elseif remainingPercent > mainAlarmPercent then
                percentColor = colorYellow
            else
                percentColor = colorRed
            end
        end
        
        lcd.setColor(percentColor[1], percentColor[2], percentColor[3])
        local percentX = width / 2 - 22
        lcd.drawText(percentX, 17, string.format("%.0f%%", remainingPercent), FONT_BIG)
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        
        -- Aktueller Strom und Verbrauch
        lcd.drawText(0, 19, string.format("%.1fA", cached.currentCurrent), FONT_MINI)
        lcd.drawText(0, 29, string.format("%.0f %s", consumedCapacity, trans11.telemetryBattery), FONT_MINI)
        
        -- Torque-Faktor
        if hasMeasuredVoltage then
            local factorColor = colorBlue
            if lcd.setColor then
                if cached.currentFactor >= 0.9 then
                    factorColor = colorRed
                elseif cached.currentFactor >= 0.8 then
                    factorColor = colorOrange
                end
            end
            
            lcd.setColor(factorColor[1], factorColor[2], factorColor[3])
            lcd.drawText(42, 0, string.format("L: %.2f", cached.currentFactor), FONT_NORMAL)
            lcd.setColor(textColor[1], textColor[2], textColor[3])
        else
            lcd.setColor(textColor[1], textColor[2], textColor[3])
            lcd.drawText(42, 0, "NoVolt", FONT_NORMAL)
        end
        
        -- Rohe Spannung
        if cached.telVoltage > 0 and batteryCells > 0 then
            lcd.drawText(102, 18, "Raw:", FONT_MINI)
            lcd.drawText(102, 28, string.format("%.2fV", cached.uRaw), FONT_MINI)
        end
        
        -- Spannungssensor-Flag
        local voltageColor = colorRed
        if voltageSensorId ~= nil and voltageParam ~= nil then
            local sensor = system.getSensorByID(voltageSensorId, voltageParam)
            if sensor ~= nil and sensor.valid then
                voltageColor = colorGreen
            end
        end
        
        local flagX = width - 28
        local flagY = 1
        lcd.setColor(voltageColor[1], voltageColor[2], voltageColor[3])
        lcd.drawFilledRectangle(flagX, flagY, 12, 14)
        lcd.setColor(0, 0, 0)
        lcd.drawText(flagX + 2, flagY - 2, "V", FONT_NORMAL)
        
        -- Stromsensor-Flag
        local currentColor = colorRed
        if currentSensorId ~= nil and currentParam ~= nil then
            local sensor = system.getSensorByID(currentSensorId, currentParam)
            if sensor ~= nil and sensor.valid then
                currentColor = colorGreen
            end
        end
        
        if currentSensorId ~= nil then
            lcd.setColor(currentColor[1], currentColor[2], currentColor[3])
            lcd.drawFilledRectangle(flagX + 14, flagY, 12, 14)
            lcd.setColor(0, 0, 0)
            lcd.drawText(flagX + 16, flagY - 2, "A", FONT_NORMAL)
        end
        
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        
        -- Temperatur mit Farbcodierung (rechtsbündig)
        local tempColor = textColor
        if lcd.setColor then
            local preAlarmTemp = tempAlarmDegrees - 10
            if batteryTempCore < preAlarmTemp then
                tempColor = colorGreen
            elseif batteryTempCore < tempAlarmDegrees then
                tempColor = colorOrange
            else
                tempColor = colorRed
            end
        end
        
        lcd.setColor(tempColor[1], tempColor[2], tempColor[3])
        local tempText = string.format("%.0f (%.0f)°C", batteryTemperature, batteryTempCore)
        -- v-4.1: Temperatur 15px nach unten (unter die V/A-Flags) und an den
        -- rechten Rand, damit sie die Flags nicht mehr überlagert.
        local tempX = width - lcd.getTextWidth(FONT_NORMAL, tempText) - 2
        lcd.drawText(tempX, 15, tempText, FONT_NORMAL)
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        
        -- Kapazitäts-Balken (horizontal)
        local barWidth = 110
        local barHeight = 10
        local barX = 35
        local barY = 42
        
        lcd.drawText(10, barY, trans11.telemetryCap or "Cap", FONT_MINI)
        lcd.setColor(colorGray[1], colorGray[2], colorGray[3])
        lcd.drawRectangle(barX, barY, barWidth, barHeight)
        
        if remainingPercent > 0 then
            local fillWidth = math.floor((barWidth - 2) * remainingPercent / 100)
            local preAlarmPercent = mainAlarmPercent + 5
            local capColor = colorGreen
            if remainingPercent <= mainAlarmPercent then
                capColor = colorRed
            elseif remainingPercent <= preAlarmPercent then
                capColor = colorOrange
            end
            
            lcd.setColor(capColor[1], capColor[2], capColor[3])
            lcd.drawFilledRectangle(barX + 1, barY + 1, fillWidth, barHeight - 2)
        end
        
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        
        -- Torque-Balken
        local torqueY = barY + 15
        lcd.drawText(10, torqueY - 1, trans11.telemetryTrq or "Load", FONT_MINI)
        lcd.setColor(colorGray[1], colorGray[2], colorGray[3])
        lcd.drawRectangle(barX, torqueY, barWidth, barHeight)
        
        if cached.currentFactor > 0 then
            local fillWidth = math.floor((barWidth - 2) * math.min(cached.currentFactor, 1.0))
            local torqueColor = colorBlue
            if cached.currentFactor >= 0.9 then
                torqueColor = colorRed
            elseif cached.currentFactor >= 0.8 then
                torqueColor = colorOrange
            end
            
            lcd.setColor(torqueColor[1], torqueColor[2], torqueColor[3])
            lcd.drawFilledRectangle(barX + 1, torqueY + 1, fillWidth, barHeight - 2)
        end
        
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        
        -- Status-Symbole (v-4.1: zwischen Stromanzeige links und Restkapazität
        -- Mitte verschoben, da der rechte Rand jetzt die Temperatur trägt)
        local symbolX = width / 2 - 32
        local symbolY = 18
        
        if CURRENT_CORRECTION.enabled then
            lcd.setColor(colorYellow[1], colorYellow[2], colorYellow[3])
            lcd.drawText(symbolX, symbolY, trans11.telemetryCorrection, FONT_MINI)
            symbolY = symbolY + 11
        end
        
        if operationMode == OPERATION_MODES.MULTIPLE_FLIGHTS then
            lcd.setColor(colorYellow[1], colorYellow[2], colorYellow[3])
            lcd.drawText(symbolX, symbolY, trans11.telemetryMultiple, FONT_MINI)
        end
        
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        
        -- Motorsicherheit
        if motorSwitchInput ~= nil then
            local motorSwitch = system.getInputsVal(motorSwitchInput)
            if motorSwitch ~= nil then
                local switchSafe = motorSwitch > 0
                local switchText = switchSafe and trans11.telemetrySafe or trans11.telemetryReady
                local bgColor = switchSafe and colorRed or colorGreen
                
                local switchX = width - 16
                local switchY = 88
                
                lcd.setColor(bgColor[1], bgColor[2], bgColor[3])
                lcd.drawFilledRectangle(switchX, switchY, 12, 12)
                lcd.setColor(0, 0, 0)
                lcd.drawText(switchX + 3, switchY, switchText, FONT_MINI)
            end
        end
        
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        
        -- Gas-Position
        if throttleInput ~= nil then
            local throttleValue = system.getInputsVal(throttleInput)
            if throttleValue ~= nil then
                local throttlePercent = (throttleValue + 1) * 50
                lcd.drawText(0, 85, string.format("%s %.0f%%", trans11.telemetryThrottle, throttlePercent), FONT_NORMAL)
            else
                lcd.drawText(0, 85, trans11.telemetryThrottleNA, FONT_NORMAL)
            end
        else
            lcd.drawText(0, 85, trans11.telemetryThrottleNotAssigned, FONT_NORMAL)
        end
        
        -- Akku-Info (v-4.1: Klammer-Wert = gemittelter C-Wert des Flugs)
        local batteryName = string.format("%s %d:%dmAh %dS %dC(%dC)", 
            trans11.bat, currentBattery, batteryCapacity, batteryCells, 
            (currentBattery == 1) and batteryCRate1 or batteryCRate2, 
            math.floor(cMaxEff + 0.5))
        lcd.drawText(0, 72, batteryName, FONT_MINI)
    else
        -- ====================================================================
        -- KLEINES DISPLAY (alte Sender DS/DC-14/16): MINIMALISTISCHES LAYOUT
        -- ====================================================================
        
        -- OBEN LINKS: uSmooth mit Farbcodierung
        if hasMeasuredVoltage then
            if cached.uSmooth > 0 then
                local uSmoothColor = textColor
                if lcd.setColor then
                    local preAlarmVoltage = uSmoothAlarmVoltage + 0.03
                    if cached.uSmooth > preAlarmVoltage then
                        uSmoothColor = colorGreen
                    elseif cached.uSmooth > uSmoothAlarmVoltage then
                        uSmoothColor = colorOrange
                    else
                        uSmoothColor = colorRed
                    end
                end
                
                drawUSmoothWithBackground(0, 0, string.format("%.2fV", cached.uSmooth), uSmoothColor, FONT_NORMAL)
                lcd.setColor(textColor[1], textColor[2], textColor[3])
            else
                -- Beim Start, wenn cached.uSmooth noch 0 ist: cached.uRaw anzeigen
                if cached.uRaw > 0 then
                    lcd.setColor(colorOrange[1], colorOrange[2], colorOrange[3])  -- Orange = Warnung: Noch nicht initialisiert
                    lcd.drawText(0, 0, string.format("%.2fV*", cached.uRaw), FONT_NORMAL)
                    lcd.setColor(textColor[1], textColor[2], textColor[3])
                end
            end
        else
            local voltageColor = colorBlue
            if lcd.setColor then
                local preAlarmVoltage = uSmoothAlarmVoltage + 0.03
                if cached.theoreticalVoltage <= uSmoothAlarmVoltage then
                    voltageColor = colorRed
                elseif cached.theoreticalVoltage <= preAlarmVoltage then
                    voltageColor = colorOrange
                end
            end
            
            lcd.setColor(voltageColor[1], voltageColor[2], voltageColor[3])
            lcd.drawText(0, 0, string.format("%.2fV", cached.theoreticalVoltage), FONT_NORMAL)
            lcd.setColor(textColor[1], textColor[2], textColor[3])
        end
        
        -- OBEN RECHTS: Temperatur (rechtsbündig mit mehr Abstand)
        local tempColor = textColor
        if lcd.setColor then
            local preAlarmTemp = tempAlarmDegrees - 10
            if batteryTempCore < preAlarmTemp then
                tempColor = colorGreen
            elseif batteryTempCore < tempAlarmDegrees then
                tempColor = colorOrange
            else
                tempColor = colorRed
            end
        end
        
        lcd.setColor(tempColor[1], tempColor[2], tempColor[3])
        -- Format mit Grad-Symbol und C
        local tempText = string.format("%.0f (%.0f)°C", batteryTemperature, batteryTempCore)
        local tempX = width - lcd.getTextWidth(FONT_NORMAL, tempText) - 5
        lcd.drawText(tempX, 0, tempText, FONT_NORMAL)
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        
        -- Balken-Dimensionen
        local capBarWidth = 8       -- Breite Kapazitäts-Balken
        local loadBarWidth = 5      -- Breite Load-Balken
        local barSpacing = 5        -- Abstand zwischen Balken
        local barHeight = 45        -- Höhe der Balken
        
        -- Position berechnen (zentriert)
        local totalBarWidth = capBarWidth + barSpacing + loadBarWidth
        local barStartX = math.floor((width - totalBarWidth) / 2)
        local capBarX = barStartX
        local loadBarX = barStartX + capBarWidth + barSpacing
        
        -- Vertikale Position der Balken
        local barY = 10
        
        -- LINKS VON DEN BALKEN: Restkapazität in % (y=15, rechtsbündig)
        local percentColor = textColor
        if lcd.setColor then
            local preAlarmPercent = mainAlarmPercent + 5
            if remainingPercent > preAlarmPercent then
                percentColor = colorGreen
            elseif remainingPercent > mainAlarmPercent then
                percentColor = colorYellow
            else
                percentColor = colorRed
            end
        end
        
        lcd.setColor(percentColor[1], percentColor[2], percentColor[3])
        local percentText = string.format("%.0f%%", remainingPercent)
        local percentTextWidth = lcd.getTextWidth(FONT_BOLD, percentText)
        local percentX = capBarX - percentTextWidth - 2
        lcd.drawText(percentX, 15, percentText, FONT_BOLD)
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        
        -- KAPAZITÄTS-BALKEN (LINKS)
        -- Hintergrund
        lcd.setColor(colorBarBg[1], colorBarBg[2], colorBarBg[3])
        lcd.drawFilledRectangle(capBarX, barY, capBarWidth, barHeight)
        
        -- Füllung
        if remainingPercent > 0 then
            local fillHeight = math.floor(barHeight * remainingPercent / 100)
            local fillY = barY + barHeight - fillHeight
            
            local preAlarmPercent = mainAlarmPercent + 5
            local capColor = colorGreen
            if remainingPercent <= mainAlarmPercent then
                capColor = colorRed
            elseif remainingPercent <= preAlarmPercent then
                capColor = colorOrange
            end
            
            lcd.setColor(capColor[1], capColor[2], capColor[3])
            lcd.drawFilledRectangle(capBarX, fillY, capBarWidth, fillHeight)
        end
        
        -- Rahmen
        lcd.setColor(colorGray[1], colorGray[2], colorGray[3])
        lcd.drawRectangle(capBarX, barY, capBarWidth, barHeight)
        
        -- LOAD-BALKEN (RECHTS)
        -- Hintergrund
        lcd.setColor(colorBarBg[1], colorBarBg[2], colorBarBg[3])
        lcd.drawFilledRectangle(loadBarX, barY, loadBarWidth, barHeight)
        
        -- Füllung
        if cached.currentFactor > 0 then
            local limitedFactor = math.min(cached.currentFactor, 1.0)
            local fillHeight = math.floor(barHeight * limitedFactor)
            local fillY = barY + barHeight - fillHeight
            
            local loadColor = colorBlue
            if cached.currentFactor >= 0.9 then
                loadColor = colorRed
            elseif cached.currentFactor >= 0.8 then
                loadColor = colorOrange
            end
            
            lcd.setColor(loadColor[1], loadColor[2], loadColor[3])
            lcd.drawFilledRectangle(loadBarX, fillY, loadBarWidth, fillHeight)
        end
        
        -- Rahmen
        lcd.setColor(colorGray[1], colorGray[2], colorGray[3])
        lcd.drawRectangle(loadBarX, barY, loadBarWidth, barHeight)
        
        -- LINKS: Aktueller Strom und Verbrauch
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        local currentText = string.format("%.1fA", cached.currentCurrent)
        lcd.drawText(0, 30, currentText, FONT_MINI)
        
        -- "C" Symbol in gelb hinter Strom (wenn Korrektur aktiv)
        if CURRENT_CORRECTION.enabled then
            local currentTextWidth = lcd.getTextWidth(FONT_MINI, currentText)
            lcd.setColor(colorYellow[1], colorYellow[2], colorYellow[3])
            lcd.drawText(currentTextWidth + 3, 30, trans11.telemetryCorrection, FONT_MINI)
            lcd.setColor(textColor[1], textColor[2], textColor[3])
        end
        
        local consumedText = string.format("%.0f %s", consumedCapacity, trans11.telemetryBattery)
        lcd.drawText(0, 38, consumedText, FONT_MINI)
        
        -- "M" Symbol in gelb hinter Verbrauch (wenn Mehrfachflug-Modus)
        if operationMode == OPERATION_MODES.MULTIPLE_FLIGHTS then
            local consumedTextWidth = lcd.getTextWidth(FONT_MINI, consumedText)
            lcd.setColor(colorYellow[1], colorYellow[2], colorYellow[3])
            lcd.drawText(consumedTextWidth + 3, 38, trans11.telemetryMultiple, FONT_MINI)
            lcd.setColor(textColor[1], textColor[2], textColor[3])
        end
        
        -- RECHTS VON DEN BALKEN: Load-Wert (y=15, linksbündig)
        local factorColor = colorBlue
        if lcd.setColor then
            if cached.currentFactor >= 0.9 then
                factorColor = colorRed
            elseif cached.currentFactor >= 0.8 then
                factorColor = colorOrange
            end
        end
        
        lcd.setColor(factorColor[1], factorColor[2], factorColor[3])
        local loadText = string.format("L:%.2f", cached.currentFactor)
        local loadTextX = loadBarX + loadBarWidth + 2
        lcd.drawText(loadTextX, 15, loadText, FONT_BOLD)
        
        -- RECHTS: Rohe Spannung pro Zelle
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        if cached.telVoltage > 0 and batteryCells > 0 then
            local rawLabel = "Raw:"
            local rawLabelWidth = lcd.getTextWidth(FONT_MINI, rawLabel)
            lcd.drawText(width - rawLabelWidth, 30, rawLabel, FONT_MINI)
            
            local rawVoltage = string.format("%.2fV", cached.uRaw)
            local rawVoltageWidth = lcd.getTextWidth(FONT_MINI, rawVoltage)
            lcd.drawText(width - rawVoltageWidth, 38, rawVoltage, FONT_MINI)
        end
        
        -- UNTERE INFO-ZEILEN
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        
        -- LINKS UNTEN: Status-Flags nebeneinander
        local flagY = 57
        local flagHeight = 8
        local flagWidth = 12
        
        -- Flag 1: Motorsicherheit
        if motorSwitchInput ~= nil then
            local motorSwitch = system.getInputsVal(motorSwitchInput)
            if motorSwitch ~= nil then
                local switchSafe = motorSwitch > 0
                local switchText = switchSafe and trans11.telemetrySafe or trans11.telemetryReady
                local bgColor = switchSafe and colorRed or colorGreen
                
                lcd.setColor(bgColor[1], bgColor[2], bgColor[3])
                lcd.drawFilledRectangle(0, flagY, flagWidth, flagHeight)
                lcd.setColor(0, 0, 0)
                lcd.drawText(3, flagY - 2, switchText, FONT_MINI)
            end
        end
        
        -- Flag 2: Spannungssensor
        local voltageColor = colorRed
        if voltageSensorId ~= nil and voltageParam ~= nil then
            local sensor = system.getSensorByID(voltageSensorId, voltageParam)
            if sensor ~= nil and sensor.valid then
                voltageColor = colorGreen
            end
        end
        
        lcd.setColor(voltageColor[1], voltageColor[2], voltageColor[3])
        lcd.drawFilledRectangle(14, flagY, flagWidth, flagHeight)
        lcd.setColor(0, 0, 0)
        lcd.drawText(17, flagY - 2, "V", FONT_MINI)
        
        -- Flag 3: Stromsensor
        local currentColor = colorRed
        if currentSensorId ~= nil and currentParam ~= nil then
            local sensor = system.getSensorByID(currentSensorId, currentParam)
            if sensor ~= nil and sensor.valid then
                currentColor = colorGreen
            end
        end
        
        if currentSensorId ~= nil then
            lcd.setColor(currentColor[1], currentColor[2], currentColor[3])
            lcd.drawFilledRectangle(28, flagY, flagWidth, flagHeight)
            lcd.setColor(0, 0, 0)
            lcd.drawText(31, flagY - 2, "A", FONT_MINI)
        end
        
        lcd.setColor(textColor[1], textColor[2], textColor[3])
        
        -- ZENTRIERT UNTER DEN BALKEN: Drosselstellung
        if throttleInput ~= nil then
            local throttleValue = system.getInputsVal(throttleInput)
            if throttleValue ~= nil then
                local throttlePercent = math.floor((throttleValue + 1) * 50)
                
                -- Prozentwert in FONT_NORMAL, 10 Pixel nach links verschoben
                local percentText = string.format("%d%%", throttlePercent)
                local percentWidth = lcd.getTextWidth(FONT_NORMAL, percentText)
                local percentX = math.floor((width - percentWidth) / 2) - 10
                lcd.drawText(percentX, 52, percentText, FONT_NORMAL)
            end
        end
        
        -- RECHTS UNTEN: Akku-Nummer und Kapazität (rechtsbündig)
        local batteryLabel = (lng == "de") and "A" or "B"
        local batteryInfo = string.format("%s%d:%dmAh", batteryLabel, currentBattery, batteryCapacity)
        local batteryInfoWidth = lcd.getTextWidth(FONT_MINI, batteryInfo)
        lcd.drawText(width - batteryInfoWidth, 47, batteryInfo, FONT_MINI)
        
        -- Unterste Zeile rechts: Zellenzahl und C-Werte (rechtsbündig)
        -- v-4.1: Klammer-Wert = gemittelter C-Wert des Flugs
        local cRateInfo = string.format("%dS-%dC (%dC)", 
            batteryCells, 
            (currentBattery == 1) and batteryCRate1 or batteryCRate2,
            math.floor(cMaxEff + 0.5))
        local cRateInfoWidth = lcd.getTextWidth(FONT_MINI, cRateInfo)
        lcd.drawText(width - cRateInfoWidth, 55, cRateInfo, FONT_MINI)
    end
    
    -- v-5.9: Stummschaltung - rechter Rand.
    -- Grosses Display: direkt ueber dem Flag des Motorsicherheitsschalters
    -- (das sitzt dort bei y = 88). Kleines Display: auf halber Hoehe.
    if app.silent == 1 then
        if height > 70 then
            app.muteIcon(width - 17, 71)
        else
            app.muteIcon(width - 17, math.floor(height / 2) - 8)
        end
    end
end

-- ============================================================================
-- EINGABE-FORMULAR
-- ============================================================================

-- Erstellt Sensor-Liste für Dropdown
local function getSensorList()
    local sensorList = {trans11.noSensorSelected}
    local sensorData = {}
    
    local sensors = system.getSensors()
    if sensors then
        for i, sensor in ipairs(sensors) do
            if sensor.param > 0 then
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

-- Initialisiert Formular
local function initForm(subform)
    -- v-5.9: Das Oeffnen des Formulars hebt einen evtl. aktiven Schreibschutz auf
    app.pFormOpened = true
    
    -- v-5.9: Einzige Wahrheitsquelle ist throttleInput. Kein separates
    -- initialSetupDone mehr, das damit auseinanderlaufen koennte.
    if throttleInput == nil then
        initFormPre()
    else
        initFormMain()
    end
end

-- ============================================================================
-- FORMULAR INITIALISIERUNG - PREFORM (NUR GRUNDEINSTELLUNGEN)
-- ============================================================================

initFormPre = function()
    form.setTitle(APP_TITLE .. " -- " .. trans11.formTitleSuffix)
    
    form.addRow(1)
    form.addLabel({label=trans11.basicSettings, font=FONT_BOLD})
    
    -- Akku-Konfiguration
    form.addRow(2)
    form.addLabel({label=trans11.capacity, width=220})
    form.addIntbox(batteryCapacity1, 100, 20000, 2000, 0, 25, 
        function(value) 
            batteryCapacity1 = value
            if currentBattery == 1 then batteryCapacity = value end
            saveSettings()
        end)
    
    form.addRow(2)
    form.addLabel({label=trans11.capacityCRate, width=220})
    form.addIntbox(batteryCRate1, 1, 200, 30, 0, 1,
        function(value)
            batteryCRate1 = value
            if currentBattery == 1 then batteryCRate = value end
            saveSettings()
        end)
    
    form.addRow(2)
    form.addLabel({label=trans11.capacity2, width=220})
    form.addIntbox(batteryCapacity2, 100, 20000, 2000, 0, 25, 
        function(value) 
            batteryCapacity2 = value
            if currentBattery == 2 then batteryCapacity = value end
            saveSettings()
        end)
    
    form.addRow(2)
    form.addLabel({label=trans11.capacityCRate2, width=220})
    form.addIntbox(batteryCRate2, 1, 200, 30, 0, 1,
        function(value)
            batteryCRate2 = value
            if currentBattery == 2 then batteryCRate = value end
            saveSettings()
        end)
    
    form.addRow(2)
    form.addLabel({label=trans11.batterySwitch, width=220})
    form.addInputbox(batterySwitch, true, 
        function(value) 
            batterySwitch = value
            saveSettings()
            form.reinit(1)  -- Formular neu laden für Switch Type
        end)
    
    -- Schalter Typ (immer sichtbar wenn batterySwitch gesetzt ist)
    if batterySwitch ~= nil then
        form.addRow(2)
        form.addLabel({label=trans11.switchType, width=160})
        form.addSelectbox({trans11.switchType2Way, trans11.switchTypeToggle}, switchType + 1, true,
            function(value) 
                switchType = value - 1
                saveSettings() 
            end)
    end
    
    form.addRow(2)
    form.addLabel({label=trans11.batteryCells, width=220})
    form.addIntbox(batteryCells, 1, 14, 3, 0, 1,
        function(value) batteryCells = value; saveSettings() end)
    
    form.addRow(2)
    form.addLabel({label=trans11.throttleInput, width=220})
    form.addInputbox(throttleInput, true, 
        function(value) 
            local oldThrottleInput = throttleInput
            throttleInput = value
            
            -- v-5.9: Smart-Defaults nur beim ERSTEN Setzen der Drossel,
            -- aber der Wechsel ins MainForm erfolgt IMMER, sobald eine Drossel
            -- zugewiesen ist. Bisher hing beides an derselben Bedingung -
            -- deshalb liess sich die Sackgasse nicht durch erneutes Zuweisen
            -- der Drossel verlassen.
            if throttleInput ~= nil then
                if oldThrottleInput == nil and not defaultsCalculated then
                    local smartDefaults = calculateSmartDefaults(batteryCapacity)
                    currentValues.idle = smartDefaults.idle
                    currentValues.low = smartDefaults.low
                    currentValues.mid = smartDefaults.mid
                    currentValues.high = smartDefaults.high
                    currentValues.full = smartDefaults.full
                    defaultsCalculated = true
                    valueIsDefault = {true, true, true, true, true}
                end
                
                saveSettings()
                form.reinit(1)  -- Formular neu laden -> zeigt MainForm
                return
            end
            
            saveSettings()
        end)
    
    form.addRow(1)
    form.addLabel({label=trans11.importantHint, font=FONT_BOLD})
end

-- ============================================================================
-- FORMULAR INITIALISIERUNG - MAINFORM (VOLLSTÄNDIG)
-- ============================================================================

initFormMain = function()
    form.setTitle(APP_TITLE .. " -- " .. trans11.formTitleSuffix)
    
    form.addRow(1)
    form.addLabel({label=trans11.basicSettings, font=FONT_BOLD})
    
    -- Betriebsmodus (nur wenn Drossel zugewiesen)
    if throttleInput ~= nil then
        -- v-4.6: Anzeige-Reihenfolge entkoppelt von den Enum-Werten.
        -- v-5.8: nur noch eine Bodenmessung.
        -- v-5.9: Jeder Eintrag ist ein Paar {Betriebsmodus, Stumm}.
        -- Die Enum-Werte bleiben dadurch unveraendert.
        local modeOrder = {
            {OPERATION_MODES.NORMAL,              0},
            {OPERATION_MODES.NORMAL,              1},
            {OPERATION_MODES.MULTIPLE_FLIGHTS,    0},
            {OPERATION_MODES.MULTIPLE_FLIGHTS,    1},
            {OPERATION_MODES.DATA_IMPORT_ELEC,    0},
            {OPERATION_MODES.MEASUREMENT_GROUND,  0},
            {OPERATION_MODES.MEASUREMENT_FLIGHT,  0}
        }
        local selectedIndex = 1
        for i, m in ipairs(modeOrder) do
            if m[1] == operationMode and m[2] == app.silent then
                selectedIndex = i
                break
            end
        end
        
        form.addRow(2)
        form.addLabel({label=trans11.operationMode, width=220})
        form.addSelectbox({
            trans11.modeNormal, 
            trans11.modeNormalSilent,
            trans11.modeMultiple, 
            trans11.modeMultipleSilent,
            trans11.modeDataImportElec,
            trans11.modeGroundMeasurement, 
            trans11.modeFlightMeasurement
        }, selectedIndex, true,
            function(value) 
                local entry = modeOrder[value]
                if entry == nil then return end
                local newMode = entry[1]
                
                -- v-5.9: Stummschaltung ausdruecklich bestaetigen lassen.
                -- Ohne "Ja" springt die Auswahl auf den vorherigen Stand
                -- zurueck (form.reinit zeichnet das Feld neu).
                if entry[2] == 1 and app.silent == 0 then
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
                app.silent = entry[2]
                
                -- Datenimport
                if newMode == OPERATION_MODES.DATA_IMPORT_ELEC then
                    operationMode = newMode
                    performDataImportFromElec()
                    return
                end
                
                -- Messmodus
                if isMeasurementMode(newMode) then
                    -- Voraussetzungen prüfen
                    local errors = {}
                    if throttleInput == nil then
                        table.insert(errors, trans11.msgMeasErrorThrottle)
                    end
                    if currentSensorId == nil or currentParam == nil then
                        table.insert(errors, trans11.msgMeasErrorCurrent)
                    end
                    
                    if #errors > 0 then
                        local errorMsg = trans11.msgMeasErrorTitle
                        for i, err in ipairs(errors) do
                            errorMsg = errorMsg .. "- " .. err .. "\n"
                        end
                        errorMsg = errorMsg .. trans11.msgMeasErrorConfig
                        system.messageBox(errorMsg, 5)
                        return
                    end
                    
                    -- Bestätigung
                    local result
                    if isGroundMode(newMode) then
                        result = form.question(
                            trans11.msgStartGroundMeasTitle,
                            trans11.msgStartGroundMeasLine1,
                            trans11.msgStartGroundMeasLine2,
                            0, false, 0
                        )
                    else
                        result = form.question(
                            trans11.msgStartFlightMeasTitle,
                            trans11.msgStartFlightMeasLine1,
                            trans11.msgStartFlightMeasLine2,
                            0, false, 0
                        )
                    end
                    
                    if result == 1 then
                        if isGroundMode(newMode) then
                            measurementType = 1
                            operationMode = OPERATION_MODES.MEASUREMENT_GROUND
                            resetMeasurement()
                            measurementType = 1
                            saveSettings()
                            system.messageBox(trans11.msgMeasGroundStarted, 3)
                        else
                            -- v-5.1: Messflug - sammelt sobald Sicherung scharf
                            measurementType = 2
                            operationMode = OPERATION_MODES.MEASUREMENT_FLIGHT
                            resetMeasurement()
                            measurementType = 2
                            measurementStep = 2
                            saveSettings()
                            system.messageBox(trans11.msgMeasFlightStarted, 4)
                        end
                    end
                else
                    local previousMode = operationMode
                    operationMode = newMode
                    
                    if operationMode == OPERATION_MODES.NORMAL then
                        if isMeasurementMode(previousMode) then
                            -- Von Messmodus zurück: Kapazitätszähler beibehalten!
                            -- Nur Alarm-Flags an aktuellen Stand anpassen
                            local preAlarmPercent = mainAlarmPercent + 5
                            preAlarmPlayed = remainingPercent <= preAlarmPercent
                            mainAlarmPlayed = remainingPercent <= mainAlarmPercent
                            fiftyPercentPlayed = remainingPercent <= 50
                        else
                            consumedCapacity = 0
                            remainingPercent = 100
                            preAlarmPlayed = false
                            mainAlarmPlayed = false
                            fiftyPercentPlayed = false
                            initializeUDeltaStabilization()
                        end
                    end
                    
                    saveSettings()
                end
                
                -- v-5.9: Auswahlfeld auf den neuen Stand bringen
                form.reinit(1)
            end)
        
        form.addRow(1)
        form.addLabel({label=trans11.operationModeHint, font=FONT_MINI})
        
        -- v-4.6: Umgebungstemperatur direkt nach Operation Mode + Remark,
        -- noch vor dem Trenner (Start-/Aussentemperatur fürs Wärmemodell)
        form.addRow(2)
        form.addLabel({label=trans11.ambientTemp, width=220})
        form.addIntbox(ambientTempSetting, AMBIENT_TEMP_MIN, AMBIENT_TEMP_MAX,
            AMBIENT_TEMP_DEFAULT, 0, 1,
            function(value)
                ambientTempSetting = value
                TEMPERATURE_SETTINGS.ambientTemp = value
                saveSettings()
            end)
        
        form.addSpacer(320, 5)
        form.addRow(1)
        form.addLabel({label=trans11.separator, font=FONT_MINI})
    end
    
    -- Akku-Konfiguration
    form.addRow(2)
    form.addLabel({label=trans11.capacity, width=220})
    form.addIntbox(batteryCapacity1, 100, 20000, 2000, 0, 25, 
        function(value) 
            batteryCapacity1 = value
            if currentBattery == 1 then batteryCapacity = value end
            saveSettings()
        end)
    
    form.addRow(2)
    form.addLabel({label=trans11.capacityCRate, width=220})
    form.addIntbox(batteryCRate1, 1, 200, 30, 0, 1,
        function(value)
            batteryCRate1 = value
            if currentBattery == 1 then batteryCRate = value end
            saveSettings()
        end)
    
    form.addRow(2)
    form.addLabel({label=trans11.capacity2, width=220})
    form.addIntbox(batteryCapacity2, 100, 20000, 2000, 0, 25, 
        function(value) 
            batteryCapacity2 = value
            if currentBattery == 2 then batteryCapacity = value end
            saveSettings()
        end)
    
    form.addRow(2)
    form.addLabel({label=trans11.capacityCRate2, width=220})
    form.addIntbox(batteryCRate2, 1, 200, 30, 0, 1,
        function(value)
            batteryCRate2 = value
            if currentBattery == 2 then batteryCRate = value end
            saveSettings()
        end)
    
    form.addRow(2)
    form.addLabel({label=trans11.batterySwitch, width=220})
    form.addInputbox(batterySwitch, true, 
        function(value) batterySwitch = value; saveSettings() end)
    
    -- Schalter Typ (nur sichtbar wenn batterySwitch gesetzt ist)
    if batterySwitch ~= nil then
        form.addRow(2)
        form.addLabel({label=trans11.switchType, width=160})
        form.addSelectbox({trans11.switchType2Way, trans11.switchTypeToggle}, switchType + 1, true,
            function(value) 
                switchType = value - 1
                saveSettings() 
            end)
    end
    
    form.addRow(2)
    form.addLabel({label=trans11.batteryCells, width=220})
    form.addIntbox(batteryCells, 1, 14, 3, 0, 1,
        function(value) batteryCells = value; saveSettings() end)
    
    form.addRow(2)
    form.addLabel({label=trans11.throttleInput, width=220})
    form.addInputbox(throttleInput, true, 
        function(value) 
            local oldThrottleInput = throttleInput
            throttleInput = value
            
            if oldThrottleInput == nil and throttleInput ~= nil then
                local smartDefaults = calculateSmartDefaults(batteryCapacity)
                currentValues.idle = smartDefaults.idle
                currentValues.low = smartDefaults.low
                currentValues.mid = smartDefaults.mid
                currentValues.high = smartDefaults.high
                currentValues.full = smartDefaults.full
                defaultsCalculated = true
                valueIsDefault = {true, true, true, true, true}
                saveSettings()
                form.reinit(1)
            elseif throttleInput ~= nil then
                form.reinit(1)
            end
            
            saveSettings()
        end)
    
    form.addRow(1)
    form.addLabel({label=trans11.importantHint, font=FONT_BOLD})

    -- Weitere Einstellungen nur wenn Drossel zugewiesen
    if throttleInput ~= nil then
        form.addSpacer(320, 5)
        form.addRow(1)
        form.addLabel({label=trans11.separator, font=FONT_MINI})
        
        -- Telemetrie-Sensoren
        form.addRow(1)
        form.addLabel({label=trans11.telemetrySensors, font=FONT_BOLD})
        
        local sensorList, sensorData = getSensorList()
        
        -- Spannungssensor
        local currentVoltageIndex = 1
        if voltageSensorId and voltageParam then
            for i = 2, #sensorList do
                local data = sensorData[i]
                if data and data.id == voltageSensorId and data.param == voltageParam then
                    currentVoltageIndex = i
                    break
                end
            end
        end
        
        form.addRow(2)
        form.addLabel({label=trans11.voltageSensor, width=150})
        form.addSelectbox(sensorList, currentVoltageIndex, true,
            function(value)
                if value == 1 then
                    voltageSensorId = nil
                    voltageParam = nil
                else
                    local data = sensorData[value]
                    if data then
                        voltageSensorId = data.id
                        voltageParam = data.param
                    end
                end
                saveSettings()
            end, {width=190})
        
        -- Stromsensor
        local currentCurrentIndex = 1
        if currentSensorId and currentParam then
            for i = 2, #sensorList do
                local data = sensorData[i]
                if data and data.id == currentSensorId and data.param == currentParam then
                    currentCurrentIndex = i
                    break
                end
            end
        end
        
        form.addRow(2)
        form.addLabel({label=trans11.currentSensor, width=150})
        form.addSelectbox(sensorList, currentCurrentIndex, true,
            function(value)
                if value == 1 then
                    currentSensorId = nil
                    currentParam = nil
                else
                    local data = sensorData[value]
                    if data then
                        currentSensorId = data.id
                        currentParam = data.param
                    end
                end
                saveSettings()
            end, {width=190})
        
        -- Kühlung des Akkus 1-5 (v-4.0: ersetzt den Temperatursensor;
        -- Temperatur wird jetzt berechnet)
        form.addRow(2)
        form.addLabel({label=trans11.coolingLabel, width=150})
        local coolLabels = {
            trans11.cooling1, trans11.cooling2, trans11.cooling3,
            trans11.cooling4, trans11.cooling5
        }
        form.addSelectbox(coolLabels, coolingSetting, true,
            function(value)
                coolingSetting = value
                saveSettings()
            end, {width=190})
        
        -- Stromverbrauch
        form.addSpacer(320, 5)
        form.addRow(1)
        form.addLabel({label=trans11.separator, font=FONT_MINI})
        
        form.addRow(1)
        form.addLabel({label=trans11.currentConsumption, font=FONT_BOLD})
        
        form.addRow(2)
        form.addLabel({label=trans11.autoCalc, width=220})
        form.addLink(function()
            local result = form.question(trans11.calcQuestion, 
                trans11.calcBased .. " " .. batteryCapacity .. " mAh", 
                trans11.calcOverwrite, 
                0, false, 1000)
            
            if result == 1 then
                local smartDefaults = calculateSmartDefaults(batteryCapacity)
                currentValues.idle = smartDefaults.idle
                currentValues.low = smartDefaults.low
                currentValues.mid = smartDefaults.mid
                currentValues.high = smartDefaults.high
                currentValues.full = smartDefaults.full
                defaultsCalculated = true
                valueIsDefault = {true, true, true, true, true}
                saveSettings()
                system.messageBox(trans11.calcSuccess, 3)
                form.reinit(1)
            end
        end, {label=trans11.calcButton, font=FONT_NORMAL, alignRight=true})
        
        form.addRow(1)
        form.addLabel({label=trans11.recalcHint, font=FONT_MINI})
        
        form.addRow(2)
        form.addLabel({label=trans11.currentCorrection, width=220})
        -- v-4.5: Off / On Propeller / On Impeller (Index 1/2/3 → Modus 0/1/2)
        form.addSelectbox(
            {trans11.off, trans11.onPropeller, trans11.onImpeller},
            CURRENT_CORRECTION.mode + 1, true,
            function(value)
                setReductionMode(value - 1)
                saveSettings()
            end)
        
        form.addRow(1)
        form.addLabel({label=trans11.correctionHint, font=FONT_MINI})
        
        -- Hinweis: ~ = berechneter Standardwert
        form.addRow(1)
        form.addLabel({label=trans11.defaultHint, font=FONT_MINI})
        
        -- Stromwerte (~ Prefix für berechnete Werte)
        local lbl100 = valueIsDefault[5] and ("~" .. trans11.throttle100) or (" " .. trans11.throttle100)
        local lbl75  = valueIsDefault[4] and ("~" .. trans11.throttle75) or (" " .. trans11.throttle75)
        local lbl50  = valueIsDefault[3] and ("~" .. trans11.throttle50) or (" " .. trans11.throttle50)
        local lbl25  = valueIsDefault[2] and ("~" .. trans11.throttle25) or (" " .. trans11.throttle25)
        local lblIdl = valueIsDefault[1] and ("~" .. trans11.throttleIdle) or (" " .. trans11.throttleIdle)
        
        form.addRow(2)
        local lblIdx100 = form.addLabel({label=lbl100, width=220})
        form.addIntbox(math.floor(currentValues.full * 10), 0, 3000, 350, 1, 1, 
            function(value) 
                currentValues.full = value / 10
                valueIsDefault[5] = false
                form.setProperties(lblIdx100, {label=" " .. trans11.throttle100})
                saveSettings()
            end)
        
        form.addRow(2)
        local lblIdx75 = form.addLabel({label=lbl75, width=220})
        form.addIntbox(math.floor(currentValues.high * 10), 0, 3000, 250, 1, 1,
            function(value) 
                currentValues.high = value / 10
                valueIsDefault[4] = false
                form.setProperties(lblIdx75, {label=" " .. trans11.throttle75})
                saveSettings()
            end)
        
        form.addRow(2)
        local lblIdx50 = form.addLabel({label=lbl50, width=220})
        form.addIntbox(math.floor(currentValues.mid * 10), 0, 3000, 150, 1, 1,
            function(value) 
                currentValues.mid = value / 10
                valueIsDefault[3] = false
                form.setProperties(lblIdx50, {label=" " .. trans11.throttle50})
                saveSettings()
            end)
        
        form.addRow(2)
        local lblIdx25 = form.addLabel({label=lbl25, width=220})
        form.addIntbox(math.floor(currentValues.low * 10), 0, 3000, 80, 1, 1,
            function(value) 
                currentValues.low = value / 10
                valueIsDefault[2] = false
                form.setProperties(lblIdx25, {label=" " .. trans11.throttle25})
                saveSettings()
            end)
        
        form.addRow(2)
        local lblIdxIdle = form.addLabel({label=lblIdl, width=220})
        form.addIntbox(math.floor(currentValues.idle * 100), 1, 300, 50, 2, 1,
            function(value) 
                currentValues.idle = value / 100
                valueIsDefault[1] = false
                form.setProperties(lblIdxIdle, {label=" " .. trans11.throttleIdle})
                saveSettings()
            end)
        
        -- Angleichen: Alle gemessenen Werte als Stützpunkte verwenden
        -- Index: [1]=0%, [2]=25%, [3]=50%, [4]=75%, [5]=100%
        local hasMeasuredRef = not valueIsDefault[5] or not valueIsDefault[4] 
            or not valueIsDefault[3] or not valueIsDefault[2]
        local hasDefaultValues = valueIsDefault[1] or valueIsDefault[2] 
            or valueIsDefault[3] or valueIsDefault[4] or valueIsDefault[5]
        
        if hasMeasuredRef and hasDefaultValues then
            -- Referenz-String für Dialog aufbauen
            local refParts = {}
            if not valueIsDefault[1] then refParts[#refParts+1] = "0%" end
            if not valueIsDefault[2] then refParts[#refParts+1] = "25%" end
            if not valueIsDefault[3] then refParts[#refParts+1] = "50%" end
            if not valueIsDefault[4] then refParts[#refParts+1] = "75%" end
            if not valueIsDefault[5] then refParts[#refParts+1] = "100%" end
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
                        {throttle=0,   factor=CURRENT_FACTORS.idle,       idx=1, val=currentValues.idle, def=valueIsDefault[1]},
                        {throttle=25,  factor=CURRENT_FACTORS.throttle25, idx=2, val=currentValues.low,  def=valueIsDefault[2]},
                        {throttle=50,  factor=CURRENT_FACTORS.throttle50, idx=3, val=currentValues.mid,  def=valueIsDefault[3]},
                        {throttle=75,  factor=CURRENT_FACTORS.throttle75, idx=4, val=currentValues.high, def=valueIsDefault[4]},
                        {throttle=100, factor=1.0,                        idx=5, val=currentValues.full, def=valueIsDefault[5]},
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
                                if p.idx == 1 then currentValues.idle = newVal
                                elseif p.idx == 2 then currentValues.low = newVal
                                elseif p.idx == 3 then currentValues.mid = newVal
                                elseif p.idx == 4 then currentValues.high = newVal
                                elseif p.idx == 5 then currentValues.full = newVal
                                end
                            end
                        end
                    end
                    -- valueIsDefault bleibt unverändert: gemessene = false, abgeleitete = true
                    
                    saveSettings()
                    system.messageBox(trans11.streamlineSuccess, 3)
                    form.reinit(1)
                end
            end, {label=trans11.streamlineButton, font=FONT_NORMAL, alignRight=true})
            
            form.addRow(1)
            form.addLabel({label=trans11.streamlineHint, font=FONT_MINI})
        end
        
        form.addRow(2)
        form.addLabel({label=trans11.percentageCorrection, width=220})
        form.addIntbox(PERCENTAGE_CORRECTION.value, -10, 10, 0, 0, 1,
            function(value) PERCENTAGE_CORRECTION.value = value; saveSettings() end)
        
        form.addRow(1)
        form.addLabel({label=trans11.percentageCorrectionHint, font=FONT_MINI})
        
        form.addRow(1)
        form.addLink(function()
            applyPercentageCorrection(PERCENTAGE_CORRECTION.value)
        end, {label=trans11.applyCorrectionButton, font=FONT_NORMAL})
        
        -- Weitere Einstellungen
        form.addSpacer(320, 5)
        form.addRow(1)
        form.addLabel({label=trans11.separator, font=FONT_MINI})
        
        form.addRow(1)
        form.addLabel({label=trans11.furtherSettings, font=FONT_BOLD})
        
        form.addRow(2)
        form.addLabel({label=trans11.motorSafety, width=220})
        form.addInputbox(motorSwitchInput, true, 
            function(value) motorSwitchInput = value; saveSettings() end)
        
        form.addRow(1)
        form.addLabel({label=trans11.motorSafetyHint, font=FONT_MINI})
        
        form.addRow(2)
        form.addLabel({label=trans11.mainAlarm, width=220})
        form.addIntbox(mainAlarmPercent, 10, 50, 25, 0, 1, 
            function(value) mainAlarmPercent = value; saveSettings() end)
        
        form.addRow(1)
        form.addLabel({label=trans11.preAlarmHint, font=FONT_MINI})
        
        form.addRow(2)
        form.addLabel({label=trans11.tempAlarm, width=220})
        form.addIntbox(tempAlarmDegrees, 30, 99, 60, 0, 1,
            function(value) tempAlarmDegrees = value; saveSettings() end)
        
        form.addRow(1)
        form.addLabel({label=trans11.tempAlarmHint, font=FONT_MINI})
        
        form.addRow(2)
        form.addLabel({label=trans11.uSmoothAlarm, width=220})
        form.addIntbox(math.floor(uSmoothAlarmVoltage * 100), 350, 400, 375, 2, 1,
            function(value) 
                uSmoothAlarmVoltage = value / 100
                saveSettings()
            end)
        
        form.addRow(1)
        form.addLabel({label=trans11.uSmoothAlarmHint, font=FONT_MINI})
        
        form.addRow(2)
        form.addLabel({label=trans11.capacityQuery, width=220})
        form.addInputbox(capacityQueryInput, true, 
            function(value) capacityQueryInput = value; saveSettings() end)
        
        form.addRow(2)
        form.addLabel({label=trans11.resetCapacity, width=220})
        form.addInputbox(resetCapacityInput, true, 
            function(value) resetCapacityInput = value; saveSettings() end)
    end
    
    -- **DISPLAY EINSTELLUNGEN**
    form.addSpacer(320, 5)
    form.addRow(1)
    form.addLabel({label=trans11.separator, font=FONT_MINI})
    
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
    form.addLabel({label=APP_TITLE .. "  " .. APP_URL, font=FONT_MINI})
end  -- Ende von initFormMain

-- ============================================================================
-- HAUPTLOOP (MIT ALLEN BERECHNUNGEN!)
-- ============================================================================

local function loop()
    -- v-6.8: Lebenszeichen fuer Display-Apps (calca-Deck) in jedem Loop, auch
    -- wenn kein Strom fliesst (updateGlobalData laeuft nur bei Verbrauch).
    local gBeat = _G["calca-Plus_G"]
    if gBeat then gBeat.metadata.lastUpdate = system.getTimeCounter() end

    -- Live-Telemetrie für externe Aufzeichnung (calca-Log) aktualisieren
    updateLiveTelemetry()
    
    -- Empfänger-Verbindung prüfen
    checkReceiverConnection()
    
    -- Messmodus
    measurementLoop()
    
    -- UI-Steuerung
    if reinitRequested and system.getTimeCounter() >= reinitTimer then
        form.reinit(1)
        reinitRequested = false
    end
    
    -- Batteriewechsel
    if batterySwitch ~= nil then
        local switchState = system.getInputsVal(batterySwitch)
        if switchState ~= nil then
            local newBatterySwitchState = switchState > 0
            
            if switchType == 0 then
                -- Umschalter (2-Way): Position bestimmt den Akku
                if newBatterySwitchState ~= lastBatterySwitchState then
                    currentBattery = newBatterySwitchState and 2 or 1
                    updateCurrentBatteryCapacity()
                    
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
    
    -- ========================================================================
    -- KRITISCH: ALLE BERECHNUNGEN HIER AUSFÜHREN!
    -- Diese müssen IMMER laufen, unabhängig vom sichtbaren Display!
    -- ========================================================================
    
    batteryCRateDyn = calculateDynamicCRate()
    updateBatteryTemperature()
    updateUCorr()
    updateHysteresisVoltage()
    updateLongtermHysteresis()
    
    -- Stromverbrauch und Kapazität (v-4.1: einheitliche Stromquelle,
    -- Sensor vor Drosselmodell - Coulomb-Zählung ist der Berechnungskern)
    local currentCurrent = getEffectiveCurrent()
    local currentTime = system.getTimeCounter()
    
    if lastCalculationTime > 0 and currentCurrent > 0 then
        local timeDelta = currentTime - lastCalculationTime
        if timeDelta > 0 then
            local hoursElapsed = timeDelta / 3600000
            consumedCapacity = consumedCapacity + (currentCurrent * hoursElapsed * 1000)
            remainingPercent = math.max(0, 100 - (consumedCapacity / batteryCapacity * 100))
            updateGlobalData()
        end
    end
    lastCalculationTime = currentTime
    
    -- Telemetrie-Spannung zuerst holen
    cached.telVoltage = getVoltageFromTelemetry()
    
    -- Werte für Telemetrie cachen
    -- KRITISCH: Ohne Telemetrie immer kalte Tabelle verwenden (höhere Spannungswerte)
    if cached.telVoltage > 0 then
        cached.theoreticalVoltage = getTheoreticalVoltageBlended(remainingPercent, batteryTemperature)
    else
        cached.theoreticalVoltage = getTheoreticalVoltageFromCapacity(remainingPercent, false)
    end
    cached.virtualVoltage = calculateVirtualVoltagePerCell()
    cached.uDelta = calculateAndManageUDelta()
    cached.uCorr = getUCorr()
    cached.uSmooth = calculateUSmooth()
    cached.currentCurrent = currentCurrent
    -- v-5.8: Anzeigewerte fuer Display-Apps in jedem Loop frisch halten (auch bei
    -- Strom = 0, wo updateGlobalData() wegen des >0-Guards nicht aufgerufen wird)
    if _G["calca-Plus_G"] then
        local g = _G["calca-Plus_G"]
        g.actualCurrent   = currentCurrent
        g.uSmooth         = cached.uSmooth
        g.batteryTempCore = batteryTempCore
        -- v-6.1: Zusatzwerte fuer calca-Deck
        local secured = false
        if motorSwitchInput ~= nil then
            local ms = system.getInputsVal(motorSwitchInput)
            secured = (ms ~= nil and ms > 0)
        end
        g.driveOff = secured
        g.loadAtFull = currentValues.full
        if secured then
            g.loadAtThrottle = getCurrentConsumption(true)
        else
            g.loadAtThrottle = currentCurrent
        end
        -- v-6.2: Drosselstellung 0..100 % fuer calca-Deck, nil ohne Drosselgeber
        local tp = nil
        if throttleInput ~= nil then
            local tv = system.getInputsVal(throttleInput)
            if tv ~= nil then
                tp = (tv + 1) * 50
                if tp < 0 then tp = 0 end
                if tp > 100 then tp = 100 end
            end
        end
        g.throttlePercent = tp
        -- v-6.3: Betriebsmodus und Stummschaltung fuer die Markierungen
        g.multipleFlights = (operationMode == OPERATION_MODES.MULTIPLE_FLIGHTS)
        g.silent = (app.silent == 1)
        -- v-6.4: Schwellen der Zellspannung fuer den Spannungsbalken
        g.voltageAlarm = uSmoothAlarmVoltage
        g.voltagePreAlarm = uSmoothAlarmVoltage + 0.03
        -- v-6.5: gemessener Belastbarkeits-C (Klammerwert der Anzeige)
        g.cMaxEff = cMaxEff
    end
    
    if cached.telVoltage > 0 and batteryCells > 0 then
        cached.uRaw = cached.telVoltage / batteryCells
        
        -- ====================================================================
        -- BELASTBARKEITS-C (v-4.2): max. möglicher C-Wert aus Innenwiderstand
        -- Ruhespannung erfassen (höchste Zellspannung ohne Last), dann unter
        -- Last Ri = Σ(ΔU·I)/Σ(I²) schätzen und auf die Grenzspannung
        -- extrapolieren:  Imax = (uRest - uLimit)/Ri ,  cMax = Imax/Ah
        -- currentCurrent stammt aus getEffectiveCurrent(): Stromsensor falls
        -- vorhanden, sonst berechneter Strom aus dem Drosselmodell. Damit
        -- funktioniert die Belastbarkeits-Messung auch nur mit Spannungssensor
        -- (Normalfall). Ohne Stromsensor ist der Wert wegen der Modell-
        -- Ungenauigkeit ~8% konservativer.
        -- ====================================================================
        local ahC = batteryCapacity / 1000.0
        if currentCurrent < 2.0 then
            -- Ruhespannung: höchsten Wert ohne Last merken (= vollster Zustand)
            if cached.uRaw > uRestCell then uRestCell = cached.uRaw end
        elseif currentCurrent >= CMAX_I_MIN and uRestCell >= 4.05 and ahC > 0
               and remainingPercent >= CMAX_SOC_MIN
               and cached.uRaw >= uRawGuard.plausibleMin then
            -- (v-6.6: unplausibel tiefe Spannungswerte ueberspringen, sie
            -- wuerden einen viel zu hohen Innenwiderstand ergeben)
            -- Unter Last und bei hohem Ladestand: Effektivwiderstand
            -- akkumulieren (I²-gewichtet). Die SoC-Schranke hält die
            -- Leerlaufspannung nahe der Ruhespannung → kein Entladungs-Bias.
            -- v-5.0: uRest-Guard von 3.7 auf 4.05 V/Zelle angehoben - ein
            -- teilgeladener Start würde sonst die Ruhespannung zu tief
            -- ansetzen und den Belastbarkeits-C dauerhaft verfälschen.
            local du = uRestCell - cached.uRaw
            if du > 0 then
                cMaxSumUI = cMaxSumUI + du * currentCurrent
                cMaxSumII = cMaxSumII + currentCurrent * currentCurrent
                if cMaxSumII >= CMAX_II_MIN and cMaxSumUI > 0 then
                    local riEff = cMaxSumUI / cMaxSumII          -- Ohm/Zelle
                    if riEff > 0.0005 then
                        local iMax = (uRestCell - CMAX_U_LIMIT) / riEff
                        cMaxCandidate = iMax / ahC               -- Live-Wert (ungefiltert)
                        -- Angezeigten/gespeicherten Wert erst übernehmen, wenn der
                        -- Wert konvergiert ist (Restkapazität <= 70%). Vorher bleibt
                        -- der Wert vom letzten Flug stehen statt überhöht anzuzeigen.
                        if remainingPercent <= CMAX_SHOW_SOC then
                            cMaxEff = cMaxCandidate
                        end
                    end
                end
            end
        end
        
        local maxAvailableCurrent = (batteryCapacity / 1000.0) * batteryCRateDyn
        cached.currentFactor = maxAvailableCurrent > 0 and (currentCurrent / maxAvailableCurrent) or 0.0
        
        cached.voltageDrop = getVoltageDrop(cached.currentFactor, remainingPercent)
        cached.tempVoltageInfluence = getTemperatureVoltageInfluence(batteryTemperature)
        cached.hysteresisInfluence = getHysteresisVoltageInfluence()
        cached.longtermHysteresisInfluence = getLongtermHysteresisInfluence()
    else
        cached.uRaw = 0.0
        cached.currentFactor = 0.0
        cached.voltageDrop = 0.0
        cached.tempVoltageInfluence = 0.0
        cached.hysteresisInfluence = 0.0
        cached.longtermHysteresisInfluence = 0.0
    end
    
    -- Load-Mittelung: gleitender Durchschnitt des currentFactor
    -- Nur updaten wenn Motor aktiv ist (sonst friert der Wert ein)
    if LOAD_AVERAGING.enabled and cached.currentFactor > LOAD_AVERAGING.activationCfMin then
        if avgCurrentFactor <= 0 then
            avgCurrentFactor = cached.currentFactor  -- Initialisieren
        else
            avgCurrentFactor = avgCurrentFactor * (1.0 - LOAD_AVERAGING.filterFactor) + 
                               cached.currentFactor * LOAD_AVERAGING.filterFactor
        end
    end
     
    -- ========================================================================
    -- ALARME
    -- ========================================================================
    
    local preAlarmPercent = mainAlarmPercent + 5
    local uSmoothPreAlarmVoltage = uSmoothAlarmVoltage + 0.03
    
    -- Voralarm-Reset: Erst wenn BEIDE Werte wieder im grünen Bereich sind
    if preAlarmPlayed then
        local capacityOK = remainingPercent > preAlarmPercent
        local voltageOK = cached.uSmooth > uSmoothPreAlarmVoltage or cached.uSmooth == 0
        
        if capacityOK and voltageOK then
            preAlarmPlayed = false
        end
    end
    
    if remainingPercent <= 50 and not fiftyPercentPlayed then
        app.playNumber(50, 0, "%")
        fiftyPercentPlayed = true
    end
    
    -- GEMEINSAMER VORALARM für Restkapazität UND uSmooth
    -- Ertönt nur einmal, egal welcher Wert die Schwelle überschreitet
    if not preAlarmPlayed then
        local capacityPreAlarm = remainingPercent <= preAlarmPercent and remainingPercent > mainAlarmPercent
        local voltagePreAlarm = cached.uSmooth > 0 and cached.uSmooth <= uSmoothPreAlarmVoltage and cached.uSmooth > uSmoothAlarmVoltage
        
        if capacityPreAlarm or voltagePreAlarm then
            app.playFile("/Apps/calca-Plus/CalPreWarn.wav", AUDIO_QUEUE)
            preAlarmPlayed = true
        end
    end
    
    if remainingPercent <= mainAlarmPercent and not mainAlarmPlayed then
        app.playFile("/Apps/calca-Plus/CalWarn.wav", AUDIO_QUEUE)
        mainAlarmPlayed = true
    end
    
    -- uSmooth Hauptalarm
    if cached.uSmooth > 0 then
        if cached.uSmooth <= uSmoothAlarmVoltage and not uvirtMainAlarmPlayed then
            app.playFile("/Apps/calca-Plus/cuckoo.wav", AUDIO_QUEUE)
            uvirtMainAlarmPlayed = true
        end
    end
    
    -- v-5.7: uRaw-Tiefspannungsalarm mit Glitch-Filter und Entprellung.
    -- Verwirft EX-Bus-Aussetzer (unplausibel tiefe Werte) und verlangt, dass
    -- die echte Tiefspannung mindestens URAW_DEBOUNCE_MS ununterbrochen anliegt.
    local nowT = system.getTimeCounter()
    
    -- uRaw Tiefspannungs-Alarm (Sicherheitsnetz für alte Akkus)
    -- Ertönt unabhängig von uSmooth wenn Zellenspannung unter Minimum fällt
    -- Rot-Trigger: Tiefspannung am Flugende
    if cached.uRaw < uRawGuard.plausibleMin then
        uRawGuard.minLowSince = 0                 -- Glitch/kein Sensor -> verwerfen
    elseif cached.uRaw <= uRawMinAlarmVoltage then
        if uRawGuard.minLowSince == 0 then uRawGuard.minLowSince = nowT end
        if nowT - uRawGuard.minLowSince >= uRawGuard.debounceMs and not uRawMinAlarmPlayed then
            app.playFile("/Apps/calca-Plus/cuckoo.wav", AUDIO_QUEUE)
            uRawMinAlarmPlayed = true
            uRawMinAlarmTriggered = true  -- Persistent für Hintergrund-Anzeige
        end
    else
        uRawGuard.minLowSince = 0                  -- Spannung wieder gesund
    end
    
    -- uRaw Kalt-Alarm (unterkühlter Akku am Flugbeginn)
    -- Nur aktiv wenn Akku noch kalt (batteryTemperature unter Warm-Schwelle)
    -- Blau-Trigger: Spannungseinbruch durch Kälte
    if cached.uRaw < uRawGuard.plausibleMin or shouldUseWarmTable(batteryTemperature) then
        uRawGuard.coldLowSince = 0                 -- Glitch oder Akku warm -> kein Kaltalarm
    elseif cached.uRaw <= uRawColdAlarmVoltage then
        if uRawGuard.coldLowSince == 0 then uRawGuard.coldLowSince = nowT end
        if nowT - uRawGuard.coldLowSince >= uRawGuard.debounceMs and not uRawColdAlarmPlayed then
            app.playFile("/Apps/calca-Plus/cuckoo.wav", AUDIO_QUEUE)
            uRawColdAlarmPlayed = true
            uRawColdAlarmTriggered = true  -- Persistent für Hintergrund-Anzeige
        end
    else
        uRawGuard.coldLowSince = 0                 -- Spannung wieder gesund
    end
    
    -- Temperatur-Alarm (v-4.0: auf Peak-Temperatur = Kern, da diese nach
    -- Motor-Aus an der Oberfläche ankommen wird)
    if batteryTempCore >= tempAlarmDegrees and not tempAlarmPlayed then
        local tempAlarmFile = lng == "de" and "/Apps/calca-Plus/CalAkkuTemp_de.wav" or 
                                              "/Apps/calca-Plus/CalBatTemp_en.wav"
        app.playFile(tempAlarmFile, AUDIO_QUEUE)
        tempAlarmPlayed = true
    end
    
    -- Reset-Schalter
    if resetCapacityInput ~= nil then
        local resetState = system.getInputsVal(resetCapacityInput)
        if resetState ~= nil then
            local currentResetState = resetState > 0
            
            if currentResetState and not lastResetState then
                consumedCapacity = 0
                remainingPercent = 100
                preAlarmPlayed = false
                mainAlarmPlayed = false
                fiftyPercentPlayed = false
                uvirtPreAlarmPlayed = false
                uvirtMainAlarmPlayed = false
                uRawMinAlarmPlayed = false
                uRawColdAlarmPlayed = false
                uRawGuard.minLowSince = 0
                uRawGuard.coldLowSince = 0
                uRawMinAlarmTriggered = false
                uRawColdAlarmTriggered = false
                tempAlarmPlayed = false
                -- Akkuwechsel: neuer Akku hat Umgebungstemperatur
                batteryTemperature = TEMPERATURE_SETTINGS.ambientTemp
                batteryTempCore = TEMPERATURE_SETTINGS.ambientTemp
                -- Belastbarkeits-C: Akkumulatoren + Ruhespannung nullen für
                -- neuen Akku; Anzeige-Wert (cMaxEff) bleibt bis neue Lastdaten
                cMaxSumUI = 0.0
                cMaxSumII = 0.0
                uRestCell = 0.0
                cMaxCandidate = 0.0
                initializeUDeltaStabilization()
                app.playBeep(1, 2500, 100)
                saveSettings()
            end
            
            lastResetState = currentResetState
        end
    end
    
    -- Kapazitäts-Abfrage
    if capacityQueryInput ~= nil then
        local queryState = system.getInputsVal(capacityQueryInput)
        if queryState ~= nil then
            local currentQueryState = queryState > 0
            if currentQueryState and not lastCapacityQueryState then
                app.playNumber(math.floor(remainingPercent + 0.5), 0, "%")
                -- Ausgabe spiegelt den Wert oben links im Display (blau):
                -- Mit Spannungssensor -> uSmooth (bzw. uRaw beim Start),
                -- ohne Sensor -> theoretische Spannung. Sonst weichen
                -- Ausgabe und Anzeige um uCorr/Hysterese/Offset voneinander ab.
                local queryVoltage
                if cached.telVoltage > 0 then
                    queryVoltage = (cached.uSmooth > 0) and cached.uSmooth or cached.uRaw
                else
                    queryVoltage = cached.theoreticalVoltage
                end
                app.playNumber(queryVoltage, 2, "V")
            end
            lastCapacityQueryState = currentQueryState
        end
    end
    
    -- Mehrfachflug-Modus: Speichern
    if operationMode == OPERATION_MODES.MULTIPLE_FLIGHTS then
        saveSettings()
    end
end

-- ============================================================================
-- INITIALISIERUNG
-- ============================================================================

local function init()
    setLanguage()
    
    if not trans11 then
        return  -- Fehler in Sprachdatei
    end
    
    loadSettings()
    
    -- v-5.9: Konfiguration war nicht lesbar, obwohl Geber zugewiesen sind.
    -- Es wird nichts ueberschrieben. Ein Aus-/Einschalten kann helfen; sonst
    -- muessen die Werte im Formular neu gesetzt werden (das hebt den
    -- Schreibschutz automatisch auf).
    if app.pLost then
        system.messageBox(trans11.msgDataLost, 5)
    elseif operationMode == OPERATION_MODES.NORMAL then
        system.messageBox(trans11.msgWaitingReceiver, 2)
    end
    
    system.registerForm(1, MENU_MAIN, APP_TITLE, initForm)
    system.registerTelemetry(1, APP_TITLE, 2, printMainTelemetry)
    system.registerTelemetry(2, APP_TITLE .. " S", 2, printSimpleTelemetry)
    
    updateGlobalData()
end

-- ============================================================================
-- EXPORT
-- ============================================================================

setLanguage()

return {
    init = init, 
    loop = loop, 
    author = APP_AUTHOR, 
    version = APP_VERSION, 
    name = APP_NAME
}
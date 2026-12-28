# calca-Plus – Datenexport-Schnittstelle

**Entwickler-Dokumentation für Display-Apps**
Stand: calca-Plus v-5.8

> **Hinweis (Dezember 2026):** Die vollständige und aktuelle Feldliste aller calca-Apps steht in
> [Export-Schnittstelle.md](Export-Schnittstelle.md). Dieses Dokument beschreibt den Stand v-5.8; seither sind
> Felder dazugekommen, und ab v-6.8 meldet calca-Plus ein Lebenszeichen. Die Beispiele gelten weiterhin.

---

## 1. Überblick

calca-Plus stellt seine wichtigsten Werte über eine **globale Lua-Tabelle** zur
Verfügung. Jede andere Lua-App auf demselben Sender kann diese Tabelle lesen,
solange calca-Plus geladen ist und läuft:

```lua
local calcaData = _G["calca-Plus_G"]
```

Die Tabelle wird beim Laden von calca-Plus **einmalig angelegt** (mit
Startwerten) und danach laufend aktualisiert. Eine Display-App muss die Tabelle
also nur **lesen** – niemals selbst anlegen oder verändern.

### Aktualisierungsrhythmus

| Bereich | Aktualisiert durch | Häufigkeit |
| --- | --- | --- |
| Konfiguration + Zustand (Kapazität, Restkapazität, Alarme, Geber …) | `updateGlobalData()` | jeder `loop()`, sobald Strom fliesst, sowie bei jeder Formular-Änderung |
| `actualCurrent` (Strom-Istwert) | `loop()` direkt | **jeder** `loop()`, auch bei Strom = 0 |
| `live` (Roh-Telemetrie) | `updateLiveTelemetry()` | **jeder** `loop()` |
| `metadata.lastUpdate` | `updateGlobalData()` | mit `updateGlobalData()` |

Der `loop()` läuft ca. **einmal pro Sekunde** (Jeti-Rhythmus). Alle Werte sind
somit „live genug" für eine Telemetrie-Anzeige.

---

## 2. Zugriff – die drei Grundregeln

### Regel 1: Immer auf `nil` prüfen

Die Display-App kann geladen werden, **bevor** calca-Plus geladen ist – oder
calca-Plus ist gar nicht installiert. Ohne `nil`-Prüfung stürzt die App ab:

```lua
local calcaData = _G["calca-Plus_G"]
if calcaData then
    -- Zugriff erlaubt
end
```

### Regel 2: Keine Berechnungen im Telemetrie-Callback

Die Funktion, die mit `system.registerTelemetry(...)` registriert wird, läuft
**nur, wenn das Telemetriefenster gerade angezeigt wird** – nicht immer.
Berechnungen gehören deshalb in den `loop()` (der immer läuft) und **nicht** in
den Anzeige-Block. Der Anzeige-Block soll ausschliesslich vorbereitete Werte
zeichnen.

```lua
-- FALSCH: Rechnen im Anzeige-Callback
local function printTelemetry(w, h)
    local rest = berechneIrgendwas()      -- läuft nur bei sichtbarem Fenster!
    lcd.drawText(0, 0, tostring(rest))
end

-- RICHTIG: Rechnen im loop(), nur zeichnen im Callback
local anzeigeWert = 0
local function loop()
    local d = _G["calca-Plus_G"]
    if d then anzeigeWert = d.remainingPercent end
end
local function printTelemetry(w, h)
    lcd.drawText(0, 0, string.format("%d%%", anzeigeWert))
end
```

### Regel 3: Funktionen vor dem ersten Aufruf definieren

In Lua muss jede Funktion **vor** ihrem ersten Aufruf definiert sein, sonst gibt
es eine Fehlermeldung. Wo das nicht möglich ist (gegenseitige Aufrufe), am
Anfang eine `local funktionsName` als Vorwärtsdeklaration setzen.

---

## 3. Displaygrössen

| Sender | Large Window |
| --- | --- |
| Neue Sender (DS/DC-24 II) | **156 × 102 px** |
| Ältere Sender | **151 × 69 px** |

Auf den älteren Sendern passen mit dem Font Mini **max. ca. 30 Zeichen pro
Zeile** – nicht mehr. Die Anzeige entsprechend knapp halten.

---

## 4. Vollständige Feldreferenz

`nil` bedeutet bei Live-Feldern immer: **Sensor ungültig, nicht zugewiesen oder
Empfänger aus.** Vor der Verwendung prüfen.

### 4.1 Akku- und Zustandsdaten (Top-Level)

| Feld | Typ | Einheit | Bedeutung |
| --- | --- | --- | --- |
| `batteryCapacity` | number | mAh | Kapazität des **aktuell gewählten** Akkus |
| `batteryCapacity1` | number | mAh | Kapazität Akku 1 |
| `batteryCapacity2` | number | mAh | Kapazität Akku 2 |
| `currentBattery` | number | – | Aktuell gewählter Akku (1 oder 2) |
| `batteryCells` | number | – | Anzahl Zellen (calca-Plus variabel) |
| `batteryCRate` | number | C | C-Wert des aktuellen Akkus (Eingabe) |
| `batteryCRate1` | number | C | C-Wert Akku 1 |
| `batteryCRate2` | number | C | C-Wert Akku 2 |
| `batteryCRateDyn` | number | C | dynamisch berechneter C-Wert |
| `remainingPercent` | number | % | **Restkapazität** (Hauptanzeige) |
| `consumedCapacity` | number | mAh | verbrauchte Energie |
| `actualCurrent` | number | A | **Strom-Istwert** – aktuell fliessender Strom (v-5.8) |
| `uSmooth` | number | V | **Ruhespannung pro Zelle** – geglätteter Anzeigewert (v-5.8) |
| `batteryTempCore` | number | °C | **Akku-Kerntemperatur** – Anzeigewert (v-5.8) |
| `mainAlarmPercent` | number | % | Schwelle Hauptalarm |
| `preAlarmPercent` | number | % | Schwelle Voralarm (= Hauptalarm + 5 %) |

> **`actualCurrent`** ist der effektive Strom, den calca-Plus auch selbst
> anzeigt: er stammt vom Stromsensor, falls einer zugewiesen und gültig ist,
> sonst aus dem Drosselmodell. Wird in **jedem** `loop()` aktualisiert.

> **`uSmooth`** und **`batteryTempCore`** sind die im Display gezeigten Werte:
> - `uSmooth` ist die grosse Ruhespannung oben links, im Display formatiert als
>   `string.format("%.2fV", uSmooth)` (z. B. `4.05V`). Beim Start `0`, bis eine
>   gültige geglättete Spannung vorliegt.
> - `batteryTempCore` ist die Kerntemperatur – im Display der **Klammerwert** in
>   `string.format("%.0f (%.0f)°C", Oberfläche, batteryTempCore)` (z. B.
>   `35 (42)°C`). Der Export liefert den Rohwert als Zahl; die Formatierung
>   (`%.0f`) macht die Display-App selbst.
> Beide werden in **jedem** `loop()` aktualisiert.

### 4.2 `currentValues` – Stromwerte über den Gasweg

Die fünf Stützpunkte der Strom-über-Gas-Kurve (in Ampere):

| Feld | Drossel | Einheit |
| --- | --- | --- |
| `currentValues.idle` | 0 % | A |
| `currentValues.low` | 25 % | A |
| `currentValues.mid` | 50 % | A |
| `currentValues.high` | 75 % | A |
| `currentValues.full` | 100 % | A |

### 4.3 `inputs` – Geber-Zuweisungen

Primär für den **Datenimport** durch andere calca-Apps gedacht; eine reine
Anzeige-App braucht diese Felder normalerweise nicht.

| Feld | Typ | Bedeutung |
| --- | --- | --- |
| `inputs.throttleInput` | input / nil | Drosselgeber |
| `inputs.batterySwitch` | input / nil | Akku-Umschalter |
| `inputs.switchType` | number | 0 = 2-Weg, 1 = Moment (Default) |
| `inputs.motorSwitchInput` | input / nil | Motorsicherheitsschalter |
| `inputs.capacityQueryInput` | input / nil | Kapazitätsabfrage-Geber |
| `inputs.resetCapacityInput` | input / nil | Reset-Geber |

### 4.4 `telemetry` – Sensor-Zuweisungen

Ebenfalls primär für den Import. IDs/Parameter des Spannungs- und
Stromsensors.

| Feld | Typ | Bedeutung |
| --- | --- | --- |
| `telemetry.voltageSensorId` | id / nil | Sensor-ID Spannung |
| `telemetry.voltageParam` | param / nil | Parameter Spannung |
| `telemetry.currentSensorId` | id / nil | Sensor-ID Strom |
| `telemetry.currentParam` | param / nil | Parameter Strom |

### 4.5 `live` – Roh-Telemetrie (für Aufzeichnung, z. B. calca-Log)

Wird **jeden** `loop()` geschrieben. Jedes Feld kann `nil` sein (Sensor
ungültig/nicht zugewiesen). Über `live.timestamp_ms` lässt sich die Frische der
Daten prüfen.

| Feld | Typ | Einheit | Bedeutung |
| --- | --- | --- | --- |
| `live.timestamp_ms` | number | ms | Zeitstempel (`system.getTimeCounter()`) beim letzten Update |
| `live.uRaw_cell` | number / nil | V | Roh-Spannung pro Zelle (vor Korrekturen) |
| `live.I_A` | number / nil | A | Strom **gemessen** (Sensor) |
| `live.I_A_calc` | number / nil | A | Strom **berechnet** (Drosselmodell) |
| `live.T_C` | number / nil | °C | berechnete Akku-Oberflächentemperatur |
| `live.T_C_peak` | number / nil | °C | erwartete Peak-/Kerntemperatur |
| `live.throttle` | number / nil | % | Drosselstellung (−100 … +100) |
| `live.motorSwitch` | bool / nil | – | Motorsicherheit: `true` = gesichert, `false` = scharf |
| `live.c_dyn` | number / nil | C | dynamischer Belastbarkeits-C (ungefiltert) |
| `live.uSmooth` | number / nil | V | geglättete Zellspannung |

### 4.6 `corrections` – Stromkorrektur

| Feld | Typ | Bedeutung |
| --- | --- | --- |
| `corrections.currentCorrectionEnabled` | bool | abgeleitet, Rückwärts-Kompatibilität (`true`, sobald Modus ≠ 0) |
| `corrections.currentCorrectionMode` | number | **0 = Aus, 1 = Propeller, 2 = Impeller** (v-5.8) |
| `corrections.percentageCorrectionValue` | number | prozentuale Korrektur aller Stromwerte |

### 4.7 `valueIsDefault` – Herkunft der Stromwerte

Array mit 5 Booleans in der Reihenfolge `{idle, low, mid, high, full}`.
`true` = Standard-/berechneter Wert, `false` = manuell eingegeben oder gemessen.

```lua
-- Beispiel: ist der 100 %-Wert gemessen?
if calcaData.valueIsDefault[5] == false then ... end
```

### 4.8 Sonstige Top-Level-Felder

| Feld | Typ | Einheit | Bedeutung |
| --- | --- | --- | --- |
| `ambientTemp` | number | °C | Umgebungstemperatur (für Temperaturmodell / calca-Log) |

### 4.9 `metadata`

| Feld | Typ | Bedeutung |
| --- | --- | --- |
| `metadata.version` | string | App-Version, **automatisch** aus `APP_VERSION` (z. B. `"v-5.8"`) |
| `metadata.programName` | string | `"calca-Plus"` |
| `metadata.lastUpdate` | number (ms) | Zeitstempel des letzten `updateGlobalData()` |

> Über `metadata.lastUpdate` kann eine Display-App erkennen, ob calca-Plus noch
> aktiv rechnet: liegt der Wert deutlich in der Vergangenheit, laufen keine
> Updates mehr.

---

## 5. Frische-Prüfung (empfohlen)

Wenn die Anzeige sicher sein soll, dass die Daten aktuell sind:

```lua
local calcaData = _G["calca-Plus_G"]
local frisch = false
if calcaData and calcaData.metadata then
    local alter = system.getTimeCounter() - calcaData.metadata.lastUpdate
    frisch = (alter < 3000)   -- jünger als 3 s
end
```

Für die reinen Live-Felder analog über `calcaData.live.timestamp_ms`.

---

## 6. Vollständiges Minimalbeispiel einer Display-App

```lua
-- Display-App, die Restkapazität, Strom und Version von calca-Plus zeigt
local cached = { rest = 0, strom = 0, uSmooth = 0, tCore = 0, ver = "?" }

-- loop() läuft immer -> hier lesen und cachen
local function loop()
    local d = _G["calca-Plus_G"]
    if d then
        cached.rest    = d.remainingPercent or 0
        cached.strom   = d.actualCurrent or 0
        cached.uSmooth = d.uSmooth or 0
        cached.tCore   = d.batteryTempCore or 0
        if d.metadata then cached.ver = d.metadata.version end
    end
end

-- Anzeige-Callback: NUR zeichnen, nicht rechnen
local function printTelemetry(width, height)
    lcd.drawText(5,  5, string.format("Rest: %d%%", cached.rest), FONT_BIG)
    lcd.drawText(5, 35, string.format("%.2fV  %.1fA", cached.uSmooth, cached.strom), FONT_MINI)
    lcd.drawText(5, 50, string.format("Kern: %.0f°C   %s", cached.tCore, cached.ver), FONT_MINI)
end

local function init()
    system.registerTelemetry(1, "Meine Anzeige", 2, printTelemetry)
end

return { init = init, loop = loop, author = "…", version = "1.0", name = "Anzeige" }
```

---

## 7. Kompatibilitäts-Hinweise

- Neue Felder werden **additiv** ergänzt; bestehende Feldnamen bleiben erhalten.
  Eine Display-App, die nur bekannte Felder liest, bleibt kompatibel.
- Felder können in älteren calca-Plus-Versionen fehlen. Deshalb bei neueren
  Feldern (`actualCurrent`, `uSmooth`, `batteryTempCore`,
  `corrections.currentCorrectionMode`, `live.*`) mit `nil`-Prüfung bzw. Default
  arbeiten.
- Feldnamen folgen der **camelCase**-Konvention und sind mit calca-Elec
  abgeglichen (z. B. `actualCurrent`, `currentCorrectionMode`), damit sich
  gemeinsame Anzeige-Logik über beide Apps verwenden lässt.

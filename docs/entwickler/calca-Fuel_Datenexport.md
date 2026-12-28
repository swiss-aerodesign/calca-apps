# calca-Fuel – Datenexport (Schnittstellen-Dokumentation)

Stand: calca-Fuel **v-1.6**

> **Hinweis (Dezember 2026):** Die vollstaendige und aktuelle Feldliste aller calca-Apps steht in
> [Export-Schnittstelle.md](Export-Schnittstelle.md). Dieses Dokument beschreibt den Stand v-1.6; seither sind
> Felder dazugekommen. Die Beispiele gelten weiterhin.

calca-Fuel legt seine Werte in einer globalen Lua-Tabelle ab. Ein anderes Programm
(z.B. eine eigene Display-App) kann diese Tabelle lesen, **solange calca-Fuel auf
demselben Sender laeuft**. Laeuft calca-Fuel nicht, existiert die Tabelle nicht
(`nil`).

---

## 1. Zugriff

```lua
local fuelData = _G["calca-Fuel_G"]   -- Referenz auf die Export-Tabelle
```

Wichtig: `_G["calca-Fuel_G"]` ist erst vorhanden, nachdem calca-Fuel geladen
wurde. Deshalb die Referenz **in jedem Anzeige-/Loop-Durchgang neu holen** und auf
`nil` pruefen – nicht einmalig in `init()` merken (dort koennte calca-Fuel noch
nicht geladen sein):

```lua
local fuelData = _G["calca-Fuel_G"]
if not fuelData then
    lcd.drawText(5, 5, "calca-Fuel laeuft nicht", FONT_NORMAL)
    return
end
```

Die Tabelle wird beim Laden **einmal** erzeugt und danach von calca-Fuel in
`loop()` laufend *am selben Objekt* aktualisiert. Die Referenz bleibt also stabil;
die Feldwerte aendern sich live.

---

## 2. Vollstaendige Feldliste

### 2.1 Basis-Daten

Alle Felder liegen direkt auf der obersten Ebene und werden in jedem
Loop-Durchgang aktualisiert.

| Feld | Typ | Einheit | Bedeutung |
|------|-----|---------|-----------|
| `fuelData.tankCapacity`     | Zahl | mL     | Groesse des **aktuell gewaehlten** Tanks |
| `fuelData.remainingPercent` | Zahl | %      | Restmenge (ganzzahlig gerundet) |
| `fuelData.fuelUsed`         | Zahl | mL     | Verbrauchter Treibstoff |
| `fuelData.fuelFlow`         | Zahl | mL/min | Aktueller Durchfluss |
| `fuelData.mainAlarmPercent` | Zahl | %      | Hauptalarm-Schwelle |
| `fuelData.preAlarmPercent`  | Zahl | %      | Voralarm-Schwelle (= `mainAlarmPercent + 5`) |

calca-Fuel rundet alle diese Werte bereits intern auf **Ganzzahlen** (auch
`fuelUsed` und `fuelFlow` werden per `math.floor(... + 0.5)` gerundet). Fuer die
Anzeige daher durchgehend `%d` verwenden.

### 2.2 `fuelData.metadata` – Metadaten (Unter-Tabelle)

| Feld | Typ | Bedeutung |
|------|-----|-----------|
| `metadata.version`     | String | Echte App-Version, z.B. `"v-1.6"` (an die JSN-Version gekoppelt, ohne fuehrendes Leerzeichen) |
| `metadata.programName` | String | Immer `"calca-Fuel"` |
| `metadata.lastUpdate`  | Zahl   | Zeitstempel des letzten Updates (`system.getTimeCounter()`, in ms) |

`metadata.lastUpdate` eignet sich als „Lebenszeichen": Der Wert steigt bei jedem
Loop-Durchgang. Aendert er sich ueber laengere Zeit nicht mehr, liefert calca-Fuel
keine frischen Daten.

Hinweis zum Versionsvergleich: Der Wert hat das Format `v-1.6` (mit Bindestrich),
nicht `v1.6` wie auf der Website.

---

## 3. Stolperstellen (Kurzfassung)

1. **Tabelle kann fehlen** – `_G["calca-Fuel_G"]` ist `nil`, wenn calca-Fuel nicht
   laeuft. Immer pruefen.
2. **Referenz frisch holen** – in jedem Durchgang neu lesen, nicht in `init()`
   zwischenspeichern.
3. **Zahl ≠ String** – alle Felder sind Zahlen; fuer `lcd.drawText` mit
   `string.format(...)` in einen String wandeln.
4. **`%d` verlangt einen Integer (Lua 5.3)** – `string.format("%d", 42.7)` loest
   auf dem Sender einen Fehler aus (*number has no integer representation*). Die
   Export-Werte sind bereits ganzzahlig, daher unkritisch. Wer aber **eigene**
   Berechnungen anstellt (z.B. Umrechnungen), muss das Ergebnis vor `%d` runden:
   `math.floor(x + 0.5)`. Alternativ `%.0f`, das auch mit Fliesskommazahlen
   funktioniert.
5. **Feld `countdown`** – Schritt der Turbinen-Startsequenz (4 bis 0, 0 = fertig).
   Bis v-2.2 war das der Arbeitsspeicher von calca-Fuel und nicht zur externen
   Verwendung gedacht. Seit v-2.3 ist es ein gewoehnliches Export-Feld (nur lesen);
   calca-Deck zeigt damit den Countdown an.
6. **Tabelle vorhanden heisst nicht "laeuft"** – stoppt der Sender calca-Fuel nach
   einer Fehlermeldung, bleibt die Tabelle mit den letzten Werten im Speicher.
   Ab v-2.3 zeigt `metadata.lastUpdate` zusammen mit `metadata.heartbeat`, ob die
   App noch laeuft; siehe Export-Schnittstelle.md.

---

## 4. Beispiel 1 – Kompakte Anzeige

```lua
local function printTelemetry()
    local fuelData = _G["calca-Fuel_G"]
    if not fuelData then
        lcd.drawText(5, 5, "calca-Fuel laeuft nicht", FONT_NORMAL)
        return
    end

    -- Restmenge gross
    lcd.drawText(5, 0, string.format("%d%%", fuelData.remainingPercent), FONT_MAXI)

    -- Durchfluss und Verbrauch
    lcd.drawText(5, 40, string.format("Flow: %d mL/min", fuelData.fuelFlow), FONT_NORMAL)
    lcd.drawText(5, 55, string.format("Verbraucht: %d mL", fuelData.fuelUsed), FONT_MINI)
end
```

## 5. Beispiel 2 – Mit Tankgroesse und Alarmschwellen

```lua
local function printTelemetry()
    local fuelData = _G["calca-Fuel_G"]
    if not fuelData then
        lcd.drawText(5, 5, "calca-Fuel laeuft nicht", FONT_NORMAL)
        return
    end

    -- Restmenge und Tankgroesse
    lcd.drawText(5, 0, string.format("Rest: %d%%", fuelData.remainingPercent), FONT_NORMAL)
    lcd.drawText(5, 18, string.format("Tank: %d mL", fuelData.tankCapacity), FONT_MINI)

    -- Alarmschwellen
    lcd.drawText(5, 30, string.format("Alarm %d%% / Vor %d%%",
        fuelData.mainAlarmPercent, fuelData.preAlarmPercent), FONT_MINI)

    -- Aktueller Durchfluss
    lcd.drawText(5, 42, string.format("Flow: %d mL/min", fuelData.fuelFlow), FONT_MINI)

    -- Metadaten: Programmname (Lebenszeichen ueber metadata.lastUpdate moeglich)
    lcd.drawText(5, 54, fuelData.metadata.programName, FONT_MINI)
end
```

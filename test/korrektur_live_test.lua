-- Korrekturen aus dem Live-Test (G1 bis G4), ohne Simulator, für beide Widgets:
--  G1 gelöschte Quelle («---», Wert 0) gilt sofort als «kein Wert»: keine Ansage, kein Alarm, kein «Motor aus»
--  G2 nach Alarm-Ende (3 s Anzeige-Nachlauf) keine Wiederholungs-Ansage und keine Vibration mehr
--  G3 Sammelzeile (mehrere Meldungen) englisch: jede Meldung einzeln übersetzt
--  G4 Empfang: VFR an der AppID (Einheit egal), Werte ausserhalb 0 bis 100 % als Strich
-- Aufruf aus dem Projektordner:  lua test/korrektur_live_test.lua
local T = 100.0
os.clock = function() return T end
local nFehler, nFaelle = 0, 0
local echtPrint = print
print = function(t, ...)
  if type(t) == "string" and t:find("Datei konnte nicht geschrieben werden") then return end
  if type(t) == "string" and t:find("Sensor gelöscht") then return end
  echtPrint(t, ...)
end
local function leer() end
local stumm = setmetatable({}, { __index = function() return leer end })
local gespielt, haptik = {}, 0
system = setmetatable({ getLocale = function() return "de" end, getSource = function() return nil end,
  playFile = function(f) gespielt[#gespielt + 1] = f end, playNumber = function(x) gespielt[#gespielt + 1] = "zahl" .. tostring(x) end,
  playHaptic = function() haptik = haptik + 1 end }, { __index = stumm })
lcd = setmetatable({ isVisible = function() return false end }, { __index = stumm })
model = setmetatable({ name = function() return "TEST" end }, { __index = stumm })
UNIT_CELSIUS, UNIT_VOLT, UNIT_PERCENT, UNIT_MILLILITER = 1, 2, 3, 4
CATEGORY_TELEMETRY_SENSOR, CATEGORY_NONE = 4, 0
local function pruefe(name, ist, soll)
  nFaelle = nFaelle + 1
  if ist ~= soll then
    nFehler = nFehler + 1
    io.write("FEHLER  ", name, ": erwartet ", tostring(soll), ", ist ", tostring(ist), "\n")
  end
end

-- Quelle: d.z = "da" (Wert f), "geloescht" (Name «---», appId nil, Wert 0), "kein_signal" (Wert nil)
local function Q(f, lo, hi, id, einheit)
  local q = { z = "da" }
  q.value = function() if q.z == "geloescht" then return 0 elseif q.z == "kein_signal" then return nil end return f() end
  q.name = function() return q.z == "geloescht" and "---" or "q" end
  q.appId = function() if q.z == "geloescht" then return nil end return id end
  q.minimum = function() return lo or 0 end; q.maximum = function() return hi or 10000 end
  q.stringUnit = function() return einheit or "" end; q.decimals = function() return 0 end
  q.category = function() return q.z == "geloescht" and 0 or 4 end
  return q
end

for _, ordner in ipairs({ "gas_ecu", "gas_carb" }) do
  local DIR = "src/" .. ordner .. "/"
  local echtLoad = loadfile
  loadfile = function(p, ...) if p:sub(1, 1) ~= "/" then return echtLoad(DIR .. p, ...) end return echtLoad(p, ...) end
  local K = loadfile("kern.lua")()
  K.VERSION = "test"
  local P = ordner .. ": "
  local d
  local function neu(mitAnsage)
    d = { z1 = 150, z2 = 148, rpm = 6000, sw = 0, gas = 0, fluss = 0, akku = 20, rssi = 90, vfr = 90 }
    local w = K.neu()
    local c = w.cfg
    c.cht1 = Q(function() return d.z1 end, 0, 300); c.cht2 = Q(function() return d.z2 end, 0, 300)
    c.rpm = Q(function() return d.rpm end, 0, 10000)
    c.motorSw = Q(function() return d.sw end, -100, 100)
    c.gas = Q(function() return d.gas end, -1024, 1024)
    c.fluss = Q(function() return d.fluss end, 0, 500)
    c.lipo1 = Q(function() return d.akku end, 0, 30)
    c.rssi = Q(function() return d.rssi end, 0, 100, 0xF101, "dB")
    c.laeuftAb = 800; c.chtWarn = 170; c.chtAlarm = 190; c.chtDiff = 25; c.sperre = 10
    c.tank = 2000; c.tankRes = 10; c.tankLeer = 5
    c.rpmWarn = 7000; c.rpmAlarm = 8000
    c.rssiWarn = 60; c.rssiAlarm = 40
    c.swAus = 1; c.swChoke = 3
    c.ansage = mitAnsage; c.zahl = true; c.vibration = true; c.pause = 2
    w.qTele = Q(function() return 1 end)
    w.autoOffen, w.autoNach = false, false
    K.grenzen(w)
    return w
  end
  local function lauf(w, s) for _ = 1, math.floor(s * 10 + 0.5) do T = T + 0.1; K.wecke(w) end end
  local function aktive(w) local n = 0 for _, m in pairs(w.meld) do if m.an then n = n + 1 end end return n end
  -- Die gedrosselte Löschprüfung ausschalten: das Feld bleibt gefüllt, nur die Quelle meldet «---»
  local pruefOrig = K.pruefeGeloescht
  local function loeschpruefung_aus() K.pruefeGeloescht = function() end end
  local function loeschpruefung_ein() K.pruefeGeloescht = pruefOrig end

  -- G1a: gelöschter Drehzahlsensor: kein «Motor aus», keine Ansage, auch bevor das Feld geleert wird
  do
    local w = neu(true)
    lauf(w, 15)
    pruefe(P .. "G1 Ausgangslage: Motor läuft", w.lauf, true)
    gespielt, haptik = {}, 0
    loeschpruefung_aus(w)
    w.cfg.rpm.z = "geloescht"
    lauf(w, 40)
    pruefe(P .. "G1 gelöschte Drehzahl, Feld noch nicht leer: Wert fehlt", w.v.rpm, nil)
    pruefe(P .. "G1 gelöschte Drehzahl: kein «MOTOR AUS»", w.motorAus == true or (w.meld.motorAus and w.meld.motorAus.an) == true, false)
    pruefe(P .. "G1 gelöschte Drehzahl: keine Ansage, keine Vibration", #gespielt + haptik, 0)
    -- Feld wird später geleert: weiterhin keine Meldung
    loeschpruefung_ein()
    lauf(w, 40)
    pruefe(P .. "G1 Feld leer", w.cfg.rpm, nil)
    pruefe(P .. "G1 Feld leer: kein «MOTOR AUS»", (w.meld.motorAus and w.meld.motorAus.an) == true, false)
    pruefe(P .. "G1 Feld leer: Zustand «keine Daten»", w.zustand, "keine")
    pruefe(P .. "G1 Feld leer: keine Ansage, keine Vibration", #gespielt + haptik, 0)
  end

  -- G1b: alle anderen Quellen gelöscht (Zylinder, Akku, Empfang, Durchfluss): kein Alarm, keine Ansage
  do
    local w = neu(true)
    lauf(w, 15)
    gespielt, haptik = {}, 0
    loeschpruefung_aus(w)
    for _, f in ipairs({ "cht1", "cht2", "lipo1", "rssi", "fluss" }) do w.cfg[f].z = "geloescht" end
    lauf(w, 40)
    pruefe(P .. "G1 alle gelöscht: keine aktive Meldung", aktive(w), 0)
    pruefe(P .. "G1 alle gelöscht: keine Ansage, keine Vibration", #gespielt + haptik, 0)
    pruefe(P .. "G1 gelöschter Akku: kein Wert", w.akku[1].summe, nil)
    loeschpruefung_ein()
  end

  -- G1c: Motor wirklich aus (Wert 0 einer vorhandenen Quelle) meldet weiter «MOTOR AUS»
  do
    local w = neu(true)
    lauf(w, 15)
    d.rpm = 0
    lauf(w, 5)
    pruefe(P .. "G1 Drehzahl echt 0 bei Zündung: «MOTOR AUS» kommt weiter", w.meld.motorAus ~= nil and w.meld.motorAus.an, true)
  end

  -- G1d: Drehzahlquelle fehlt ganz (Feld leer): kein «Motor aus»
  do
    local w = neu(true)
    lauf(w, 15)
    gespielt, haptik = {}, 0
    w.cfg.rpm = nil
    lauf(w, 30)
    pruefe(P .. "G1 ohne Drehzahlquelle: kein «MOTOR AUS»", (w.meld.motorAus and w.meld.motorAus.an) == true, false)
    pruefe(P .. "G1 ohne Drehzahlquelle: keine Ansage", #gespielt + haptik, 0)
  end

  -- G2: Nachlauf nach Alarm-Ende: keine Wiederholung mehr, solange die Meldung nur noch nachläuft
  do
    local w = neu(true)
    d.z2 = 100                                             -- Unterschied 50 °C
    lauf(w, 15)
    pruefe(P .. "G2 Alarm steht", w.meld.zDiff ~= nil and w.meld.zDiff.an, true)
    d.z2 = 148
    lauf(w, 0.5)
    gespielt, haptik = {}, 0
    lauf(w, 2.4)                                           -- Nachlauf (AUS_S 3 s), Wiederholpause 2 s läuft ab
    pruefe(P .. "G2 Meldung läuft noch nach (Anzeige)", w.meld.zDiff.an, true)
    pruefe(P .. "G2 Nachlauf: keine Ansage", #gespielt, 0)
    d.z1 = 240                                             -- Alarmstufe mit Vibration
    lauf(w, 15)
    pruefe(P .. "G2 Alarm Zylinder", w.meld.zA1 ~= nil and w.meld.zA1.an, true)
    d.z1 = 120
    lauf(w, 0.5)
    gespielt, haptik = {}, 0
    lauf(w, 2.4)
    pruefe(P .. "G2 Nachlauf Alarmstufe: keine Ansage, keine Vibration", #gespielt + haptik, 0)
    -- solange die Bedingung besteht, wird weiter wiederholt
    d.z1 = 240
    lauf(w, 6)
    gespielt, haptik = {}, 0
    lauf(w, 5)
    pruefe(P .. "G2 Bedingung besteht: Wiederholung kommt", #gespielt > 0 and haptik > 0, true)
  end

  -- G3: Sammelzeile in der gewählten Sprache
  do
    local tr = loadfile("texte.lua")()
    pruefe(P .. "G3 Sammelzeile englisch", tr("SERVOSTROM HOCH  |  TANK FAST LEER  |  TELEMETRIE WEG"),
      "SERVO CURRENT HIGH  |  TANK ALMOST EMPTY  |  TELEMETRY LOST")
    pruefe(P .. "G3 Sammelzeile mit Motor aus und Zylinder", tr("MOTOR AUS  |  ZYL UNGLEICH"), "ENGINE OFF  |  CYL UNEVEN")
    pruefe(P .. "G3 Sammelzeile mit Zylindernummer", tr("ZYL 1 HEISS  |  AKKU 2 TIEF"), "CYL 1 HOT  |  BATTERY 2 LOW")
    pruefe(P .. "G3 einzelne Meldung unverändert", tr("TELEMETRIE WEG"), "TELEMETRY LOST")
  end

  -- G4: Empfang: VFR an der AppID, Bereich 0 bis 100
  do
    local w = neu(false)
    w.cfg.rssi = Q(function() return d.vfr end, 0, 100, 0xF010, "dB")   -- VFR-Sensor, aber Einheit dB
    lauf(w, 5)
    pruefe(P .. "G4 AppID 0xF010 mit Einheit dB: Art VFR", w.rssiArt, "VFR")
    pruefe(P .. "G4 AppID 0xF010 mit Einheit dB: Einheit %", w.eh.rssi, "%")
    d.vfr = -1
    lauf(w, 3)
    pruefe(P .. "G4 VFR -1: kein Wert (Strich)", w.v.rssi, nil)
    d.vfr = 101
    lauf(w, 3)
    pruefe(P .. "G4 VFR 101: kein Wert (Strich)", w.v.rssi, nil)
    d.vfr = 0
    lauf(w, 3)
    pruefe(P .. "G4 VFR 0: gültig", w.v.rssi, 0)
    w.cfg.rssi = Q(function() return d.rssi end, 0, 100, 0xF101, "")      -- RSSI-Sensor ohne Einheit
    d.rssi = 80
    lauf(w, 5)
    pruefe(P .. "G4 RSSI bleibt RSSI in dB", w.rssiArt .. w.eh.rssi, "RSSIdB")
    -- Vfr-Felder der Empfänger
    local c = w.cfg
    c.rx1Vfr = Q(function() return d.vfr end, 0, 100, 0xF010, "%")
    c.rx2R24 = Q(function() return d.vfr end, 0, 100, 0xF011, "dB")      -- VFR-Sensor im Feld RSSI 2,4 GHz
    d.vfr = -1
    lauf(w, 3)
    pruefe(P .. "G4 rx1Vfr -1: kein Wert", w.v.rx1Vfr, nil)
    pruefe(P .. "G4 rx2R24 (VFR) -1: kein Wert", w.v.rx2R24, nil)
    d.vfr = 55
    lauf(w, 3)
    pruefe(P .. "G4 rx1Vfr 55: gültig", w.v.rx1Vfr, 55)
    pruefe(P .. "G4 rx2R24 mit VFR-AppID als VFR geführt", w.vfrFeld and w.vfrFeld.rx2R24, true)
    -- Alarm: ungültiger Wert löst keinen Alarm aus
    d.vfr = -1
    lauf(w, 6)
    pruefe(P .. "G4 VFR -1: kein Empfangsalarm", (w.meld.rxA1 and w.meld.rxA1.an) == true or (w.meld.rxA2 and w.meld.rxA2.an) == true, false)
  end

  -- B5 (ECU): Zellenspannung 20,3999 V (angezeigt 20,40) bei 6S wird als 3,40 V angesagt (Ethos schneidet ab), nicht als 3,39 V
  do
    local w = neu(true)
    w.cfg.lipo1 = Q(function() return 20.3999 end, 0, 30)
    w.cfg.a1S, w.cfg.zAlarm1 = 6, 3.5
    w.cfg.a1Rolle = 2
    K.grenzen(w)
    w.g.zAlarm[1] = 3.5
    local gesagt = {}
    local pn = system.playNumber
    system.playNumber = function(x, e, dez) gesagt[#gesagt + 1] = { x, dez } end
    lauf(w, 6)
    system.playNumber = pn
    local ok = gesagt[1] ~= nil and gesagt[1][2] == 2 and math.floor(gesagt[1][1] * 100) == 340
    pruefe(P .. "B5 Zellenspannung 3,40 V wird nicht als 3,39 V angesagt", ok, true)
  end

  -- B6 (beide Live-Berichte): Neues Widget (Ethos ruft kein read) liest die vorhandene Datei des Modells und
  -- überschreibt sie nicht mit Werkwerten
  do
    local dateien = {}
    local ioAlt, rmAlt, mvAlt, mkAlt = io.open, os.remove, os.rename, os.mkdir
    io.open = function(p, m)
      if type(p) == "string" and p:find("^daten/") then
        if m == "w" then
          local buf = {}
          return { write = function(_, t) buf[#buf + 1] = t; dateien[p] = buf; return true end, close = function() return true end }
        end
        local buf = dateien[p]
        if not buf then return nil end
        local fertig = false
        return { read = function() if fertig then return nil end fertig = true return table.concat(buf) end, close = function() end }
      end
      return ioAlt(p, m)
    end
    os.remove = function(p) dateien[p] = nil end
    os.rename = function(a, b) dateien[b] = dateien[a]; dateien[a] = nil end
    os.mkdir = function() end
    dateien["daten/TEST.txt"] = { "tank=1500\nchtWarn=177\nverbr=250.0\nnschlepp=0\n" }
    local w = neu(false)
    w.cfg.chtWarn, w.cfg.tank = nil, nil
    lauf(w, 3)
    pruefe(P .. "B6 neues Widget: Tank aus der Datei", w.cfg.tank, 1500)
    pruefe(P .. "B6 neues Widget: Grenze aus der Datei", w.cfg.chtWarn, 177)
    pruefe(P .. "B6 neues Widget: Verbrauch aus der Datei", w.tk.verbr, 250.0)
    pruefe(P .. "B6 neues Widget: Sensoren bleiben", w.cfg.cht1 ~= nil and w.cfg.rpm ~= nil, true)
    w.dateiOffen, w.dateiJetzt = true, true
    lauf(w, 3)
    local txt = table.concat(dateien["daten/TEST.txt"] or {})
    pruefe(P .. "B6 gespeicherte Datei behält Tank und Grenze", txt:find("tank=1500", 1, true) ~= nil and txt:find("chtWarn=177", 1, true) ~= nil, true)
    io.open, os.remove, os.rename, os.mkdir = ioAlt, rmAlt, mvAlt, mkAlt
  end
  loadfile = echtLoad
end
print = echtPrint
print(string.format("korrektur_live_test: %d Fälle, %d Fehler", nFaelle, nFehler))
print(nFehler == 0 and "ERGEBNIS: kein Fehler" or "ERGEBNIS: FEHLER")
os.exit(nFehler == 0 and 0 or 1)

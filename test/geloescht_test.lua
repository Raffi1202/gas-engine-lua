-- Gelöschte Telemetriesensoren (Korrektur 3, Vorgabe 2), ohne Simulator, für beide Widgets.
-- Ethos-Messung (Simulator 26.2.0): Ist der Sensor gelöscht, liefert eine gemerkte Quelle name() == "---", appId() == nil
-- und value() == 0, auch wenn danach ein gleichnamiger Sensor neu angelegt wird. Fehlt nur das Signal, bleibt der Name.
-- Aufruf aus dem Projektordner:  /opt/homebrew/opt/lua@5.4/bin/lua test/geloescht_test.lua
local T = 100.0
os.clock = function() return T end
local nFehler, nFaelle = 0, 0
local echtPrint = print
print = function() end
local function leer() end
local stumm = setmetatable({}, { __index = function() return leer end })
local liste = {}
system = setmetatable({ getLocale = function() return "de" end, getSource = function() return nil end,
  getSources = function() return liste end }, { __index = stumm })
lcd = setmetatable({ isVisible = function() return false end }, { __index = stumm })
local dirty = 0
model = setmetatable({ name = function() return "TEST" end, dirty = function() dirty = dirty + 1 end }, { __index = stumm })
CATEGORY_TELEMETRY_SENSOR, CATEGORY_NONE, UNIT_VOLT, UNIT_AMPERE = 4, 0, 1, 2
local function pruefe(name, ist, soll)
  nFaelle = nFaelle + 1
  if ist ~= soll then
    nFehler = nFehler + 1
    io.write("FEHLER  ", name, ": erwartet ", tostring(soll), ", ist ", tostring(ist), "\n")
  end
end

-- Quelle mit Zustand: "da" (Wert kommt), "kein_signal" (Name bleibt, Wert nil), "geloescht" (---, appId nil, Wert 0)
local function Q(id, name, zustand)
  local q = { zustand = zustand or "da" }
  q.name = function() return q.zustand == "geloescht" and "---" or name end
  q.appId = function() return q.zustand ~= "geloescht" and id or nil end
  q.value = function() if q.zustand == "da" then return 50 end return q.zustand == "geloescht" and 0 or nil end
  q.minimum = function() return 0 end; q.maximum = function() return 10000 end
  q.stringUnit = function() return "" end; q.decimals = function() return 0 end
  q.category = function() return q.zustand == "geloescht" and 0 or 4 end
  return q
end

for _, ordner in ipairs({ "gas_ecu", "gas_carb" }) do
  local DIR = "src/" .. ordner .. "/"
  local echtLoad = loadfile
  loadfile = function(p, ...) if p:sub(1, 1) ~= "/" then return echtLoad(DIR .. p, ...) end return echtLoad(p, ...) end
  local K = loadfile("kern.lua")()
  K.VERSION = "test"
  local P = ordner .. ": "
  local function neu()
    local w = K.neu()
    w.autoOffen, w.autoNach = false, false
    w.qTele = Q(0xF101, "RSSI", "da")
    return w
  end
  local function lauf(w, n) for _ = 1, n do T = T + 0.1; K.wecke(w) end end

  -- 1. Gelöschter Sensor: Feld wird leer, Merker weg, zur Speicherung vorgemerkt; Schalter und Kanäle bleiben
  do
    local w = neu()
    local c = w.cfg
    local rssi, rpm, hoehe = Q(0xF101, "RSSI", "da"), Q(0x0500, "RPM", "da"), Q(0x0100, "Alt", "da")
    c.rssi, c.rssiAuto, c.rpm, c.hoehe = rssi, true, rpm, hoehe
    local motorSw, gas = Q(nil, "SF", "geloescht"), Q(nil, "Ail", "geloescht")   -- Geber/Schalter melden hier ebenfalls «---»
    c.motorSw, c.gas = motorSw, gas
    lauf(w, 60)
    pruefe(P .. "vorhandene Sensoren bleiben", c.rssi == rssi and c.rpm == rpm and c.hoehe == hoehe, true)
    rssi.zustand = "geloescht"
    dirty, w.dateiOffen = 0, false
    local ticks = 0
    while c.rssi ~= nil and ticks < 100 do lauf(w, 1); ticks = ticks + 1 end   -- bis zum Leeren (ein Feld je Aufruf)
    pruefe(P .. "Änderung wird gespeichert (Datei und model.dirty)", w.dateiOffen == true and dirty > 0, true)
    lauf(w, 60)
    pruefe(P .. "gelöschter RSSI-Sensor: Feld leer", c.rssi, nil)
    pruefe(P .. "Merker rssiAuto gelöscht", c.rssiAuto, false)
    pruefe(P .. "andere Telemetrie-Felder bleiben", c.rpm == rpm and c.hoehe == hoehe, true)
    pruefe(P .. "Schalter und Geber werden nicht angefasst", c.motorSw == motorSw and c.gas == gas, true)
    rpm.zustand = "geloescht"; lauf(w, 60)
    pruefe(P .. "zweiter gelöschter Sensor: Feld leer", c.rpm, nil)
    pruefe(P .. "Anzeige: Wert fehlt (Strich)", w.v.rpm, nil)
  end

  -- 2. Telemetrieverlust im Flug leert nie ein Feld (Name bleibt, Wert nil), auch nicht nach langer Zeit
  do
    local w = neu()
    local c = w.cfg
    local a = { Q(0xF101, "RSSI", "da"), Q(0x0500, "RPM", "da"), Q(0x0100, "Alt", "da"), Q(0x0300, "Zellen", "da") }
    c.rssi, c.rpm, c.hoehe, c.lipo1 = a[1], a[2], a[3], a[4]
    lauf(w, 20)
    for _, q in ipairs(a) do q.zustand = "kein_signal" end
    w.qTele.zustand = "kein_signal"
    lauf(w, 3000)
    pruefe(P .. "Telemetrieverlust: alle Felder bleiben", c.rssi == a[1] and c.rpm == a[2] and c.hoehe == a[3] and c.lipo1 == a[4], true)
    -- Signal kommt zurück
    for _, q in ipairs(a) do q.zustand = "da" end
    lauf(w, 100)
    pruefe(P .. "Signal zurück: Felder bleiben", c.rssi == a[1] and c.rpm == a[2], true)
  end

  -- 3. Gleichnamiger Sensor neu angelegt: die alte Quelle zeigt weiter auf «---», also leer; die Suche füllt wieder
  do
    local w = neu()
    local c = w.cfg
    local alt = Q(0xF101, "RSSI", "da")
    c.rssi = alt
    alt.zustand = "geloescht"
    lauf(w, 60)
    pruefe(P .. "gelöscht und neu angelegt: altes Feld leer", c.rssi, nil)
    local neuer = Q(0xF101, "RSSI", "da")
    liste = { neuer }
    w.suchZ, w.suchArt, w.suchLaeuft = nil, "menue", true
    lauf(w, 60)
    pruefe(P .. "«Suchen» füllt das leere Feld mit dem neuen Sensor", c.rssi, neuer)
    liste = {}
  end

  -- 3b. Nachprüfung 11.12.: gelöschter Drehzahlsensor setzt das «Max» unter der Kachel zurück
  do
    local w = neu()
    local c = w.cfg
    local rpm = Q(0x0500, "RPM", "da")
    c.rpm = rpm
    w.hoch.rpm, w.hoch.hoehe = 2100, 120
    rpm.zustand = "geloescht"
    lauf(w, 60)
    pruefe(P .. "gelöschter RPM: Feld leer", c.rpm, nil)
    pruefe(P .. "gelöschter RPM: Max zurück", w.hoch.rpm, nil)
    pruefe(P .. "anderes Max (Höhe) bleibt", w.hoch.hoehe, 120)
  end

  -- 4. Last: Prüfung belastet einen Aufruf nur wenig (Befehlsgrenze 10'000)
  do
    local w = neu()
    local c = w.cfg
    for _, f in ipairs({ "cht1", "rpm", "hoehe", "rssi", "rx1Vfr", "rbK8" }) do c[f] = Q(0x0100, f, "da") end
    lauf(w, 20)
    local mx = 0
    for _ = 1, 100 do
      local n = 0
      debug.sethook(function() n = n + 1 end, "", 1)
      K.pruefeGeloescht(w)
      debug.sethook()
      if n > mx then mx = n end
    end
    pruefe(P .. "Prüfung unter 1000 Befehlen je Aufruf (" .. mx .. ")", mx < 1000, true)
  end
  loadfile = echtLoad
end
print = echtPrint
print(string.format("%d Fälle, %d Fehler", nFaelle, nFehler))
print(nFehler == 0 and "ERGEBNIS: kein Fehler" or "ERGEBNIS: FEHLER")
os.exit(nFehler == 0 and 0 or 1)

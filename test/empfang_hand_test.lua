-- Empfang von Hand auf RSSI (Prüfbefund B4, Entscheid User 12.12.2026), ohne Simulator, für beide Widgets:
-- Ist die Quelle der Statusleiste RSSI (keine VFR-AppID), gilt RSSI auch für das Kopfleistenfeld «VFR», die
-- Empfängerseite, den Studio-Platz rx1_rssi und die Empfangsalarme, auch wenn «Suchen» die Felder «RX1 VFR» füllt.
-- VFR der Empfänger gilt nur noch, wo ein Empfänger kein RSSI hat. Ist die Statusleiste VFR oder leer: VFR zuerst wie bisher.
-- Aufruf aus dem Projektordner:  /opt/homebrew/opt/lua@5.4/bin/lua test/empfang_hand_test.lua
local T = 100.0
os.clock = function() return T end
local nFehler, nFaelle = 0, 0
print = function() end
local function leer() end
local stumm = setmetatable({}, { __index = function() return leer end })
system = setmetatable({ getLocale = function() return "de" end, getSource = function() return nil end,
  getSources = function() return {} end }, { __index = stumm })
local nR = 0
lcd = setmetatable({ isVisible = function() return true end,
  RGB = function() nR = nR + 1; return nR end }, { __index = stumm })   -- jede Farbe eine eigene Zahl
model = setmetatable({ name = function() return "TEST" end }, { __index = stumm })
CATEGORY_TELEMETRY_SENSOR, CATEGORY_NONE, UNIT_VOLT, UNIT_AMPERE = 4, 0, 1, 2
local function pruefe(name, ist, soll)
  nFaelle = nFaelle + 1
  if ist ~= soll then
    nFehler = nFehler + 1
    io.write("FEHLER  ", name, ": erwartet ", tostring(soll), ", ist ", tostring(ist), "\n")
  end
end
local function Q(id, name, wert, einh)
  local q = {}
  q.name = function() return name end
  q.appId = function() return id end
  q.value = function() return wert end
  q.minimum = function() return 0 end; q.maximum = function() return 100 end
  q.stringUnit = function() return einh or "" end; q.decimals = function() return 0 end
  q.category = function() return 4 end
  return q
end

for _, ordner in ipairs({ "gas_ecu", "gas_carb" }) do
  local DIR = "src/" .. ordner .. "/"
  local echtLoad = loadfile
  loadfile = function(p, ...) if p:sub(1, 1) ~= "/" then return echtLoad(DIR .. p, ...) end return echtLoad(p, ...) end
  local K = loadfile("kern.lua")()
  K.VERSION = "test"
  local A = loadfile("ansicht.lua")()
  local P = ordner .. ": "
  local function lauf(w, n) for _ = 1, n do T = T + 0.1; K.wecke(w) end end
  -- r24 = RSSI 2,4 GHz (50 dB, unter der Alarmgrenze 60), vfr = RX1 VFR (97 %, über der Grenze)
  local function fall(rssiQuelle, mitR24)
    local w = K.neu()
    w.autoOffen, w.autoNach = false, false
    w.qTele = Q(0xF101, "RSSI", 50, "dB")
    local c = w.cfg
    local r24, vfr = Q(0xF101, "RSSI 2.4G", 50, "dB"), Q(0xF010, "VFR", 97, "%")
    c.rssi, c.rssiAuto = (rssiQuelle == "rssi" and r24) or (rssiQuelle == "vfr" and vfr) or nil, false
    c.rx1R24 = mitR24 and r24 or nil
    c.rx1Vfr = vfr
    c.kf1, c.kf2, c.kf3 = 1, 0, 0
    lauf(w, 5)
    w.g.rssiAlarm, w.g.rssiWarn = 60, nil
    lauf(w, 60)
    return w
  end
  local function alarm(w) local m = w.meld.rxA1; return (m and m.an) and true or false end

  -- (a) Befund B4: Statusleiste von Hand auf RSSI, «Suchen» hat RX1 VFR gefüllt
  local w = fall("rssi", true)
  pruefe(P .. "(a) Handwahl RSSI: Kopfleiste ohne VFR-Wert (Feld zeigt RSSI)", w.v.vfr, nil)
  pruefe(P .. "(a) Handwahl RSSI: Statusleiste bleibt RSSI", w.rssiArt, "RSSI")
  pruefe(P .. "(a) Handwahl RSSI: Alarm nach RSSI 50 < 60", alarm(w), true)
  local function platz(w)
    local alt = w.studio
    w.studio = { WERTE = {}, st = { werte = {} } }
    local x, e = A.wert(w, "lua:rx1_rssi")
    w.studio = alt
    return tostring(x) .. " " .. tostring(e)
  end
  pruefe(P .. "(a) Studio-Platz rx1_rssi zeigt RSSI in dB", platz(w), "50 dB")
  -- (a2) Empfänger ohne RSSI-Feld: VFR bleibt der Ersatz
  w = fall("rssi", false)
  pruefe(P .. "(a2) Handwahl RSSI, Empfänger nur mit VFR: Alarm nach VFR (97, kein Alarm)", alarm(w), false)
  -- (b) Statusleiste ist selbst VFR: unverändert VFR zuerst
  w = fall("vfr", true)
  pruefe(P .. "(b) Statusleiste VFR: Kopfleiste VFR 97", w.v.vfr, 97)
  pruefe(P .. "(b) Statusleiste VFR: Alarm nach VFR (kein Alarm)", alarm(w), false)
  pruefe(P .. "(b) Studio-Platz rx1_rssi zeigt VFR in %", platz(w), "97 %")
  -- (c) Statusleiste leer: VFR der Empfänger wie bisher
  w = fall(nil, true)
  pruefe(P .. "(c) Statusleiste leer: Kopfleiste VFR 97", w.v.vfr, 97)
  pruefe(P .. "(c) Statusleiste leer: Alarm nach VFR (kein Alarm)", alarm(w), false)
  loadfile = echtLoad
end
io.write(string.format("%d Fälle, %d Fehler\n", nFaelle, nFehler))
io.write(nFehler == 0 and "ERGEBNIS: kein Fehler\n" or "ERGEBNIS: FEHLER\n")
os.exit(nFehler == 0 and 0 or 1)

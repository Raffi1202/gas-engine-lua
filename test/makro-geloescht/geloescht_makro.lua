-- Simulator-Makro: gelöschter Sensor auf echter Firmware (Ethos 26.2). Läuft über test/geloescht_ablauf.json.
-- Teil 1 misst das Verhalten der Firmware (model.createSensor, sensor:drop()), Teil 2 prüft damit beide Widgets:
-- gelöschter Telemetriesensor -> Feld leer; Schalter und Geber bleiben; Suche füllt das leere Feld wieder.
local aus, fehler = {}, 0
local function melde(t) aus[#aus + 1] = t end
local function pruefe(name, ok) if not ok then fehler = fehler + 1; melde("FEHLER " .. name) else melde("ok " .. name) end end
local function neu(id, ph) return model.createSensor({ type = SENSOR_TYPE_SPORT, appId = id, physId = ph }) end
local function name(q) local ok, v = pcall(q.name, q) return ok and v or "?" end
local function app(q) local ok, v = pcall(q.appId, q) if not ok then return "Fehler" end return v end
local function wert(q) local ok, v = pcall(q.value, q) if not ok then return "Fehler" end return v end
local function phys(q) local ok, v = pcall(q.physId, q) if not ok then return nil end return v end

-- Teil 1: Firmware-Messung
local s1 = neu(0x0500, 0x04)
local liste = system.getSources(CATEGORY_TELEMETRY_SENSOR) or {}
local q1
for _, q in ipairs(liste) do if app(q) == 0x0500 then q1 = q end end
pruefe("Sensor 0x0500 angelegt und als Quelle gefunden", q1 ~= nil)
local name0 = q1 and name(q1)
melde("Name vor dem Löschen: " .. tostring(name0))
s1:drop()
pruefe("gelöscht: name() == «---»", q1 and name(q1) == "---")
pruefe("gelöscht: appId() == nil", q1 and app(q1) == nil)
pruefe("gelöscht: value() == 0", q1 and wert(q1) == 0)
local s2 = neu(0x0500, 0x04)
pruefe("gleichnamiger Sensor neu angelegt: alte Quelle bleibt «---»", q1 and name(q1) == "---" and app(q1) == nil)

-- Teil 2: beide Widgets
local echt = loadfile
for _, o in ipairs({ "gas_ecu", "gas_carb" }) do
  loadfile = function(n) return echt("/scripts/" .. o .. "/" .. n) or echt("scripts/" .. o .. "/" .. n) end
  local okK, K = pcall(function() return loadfile("kern.lua")() end)
  if not okK or type(K) ~= "table" then
    fehler = fehler + 1; melde("FEHLER " .. o .. ": kern.lua nicht ladbar: " .. tostring(K))
  else
    local w = K.neu()
    local c = w.cfg
    local s3, s4 = neu(0x0500, 0x05), neu(0x0100, 0x05)
    local rpm, hoehe
    for _, q in ipairs(system.getSources(CATEGORY_TELEMETRY_SENSOR) or {}) do
      if app(q) == 0x0500 and phys(q) == 0x05 then rpm = q end
      if app(q) == 0x0100 then hoehe = q end
    end
    c.rpm, c.hoehe, c.rssiAuto = rpm, hoehe, true
    c.rssi = rpm   -- Merker mit irgendeiner Telemetriequelle
    pruefe(o .. ": Felder gesetzt", c.rpm ~= nil and c.hoehe ~= nil)
    for _ = 1, 60 do K.pruefeGeloescht(w) end
    pruefe(o .. ": vorhandene Sensoren bleiben", c.rpm ~= nil and c.hoehe ~= nil and c.rssi ~= nil)
    s4:drop()
    for _ = 1, 60 do K.pruefeGeloescht(w) end
    pruefe(o .. ": gelöschter Sensor 0x0100: Feld leer", c.hoehe == nil)
    pruefe(o .. ": anderer Sensor bleibt", c.rpm ~= nil)
    s3:drop()
    for _ = 1, 60 do K.pruefeGeloescht(w) end
    pruefe(o .. ": gelöschter Sensor 0x0500: Feld leer, Merker aus", c.rpm == nil and c.rssi == nil and c.rssiAuto == false)
    -- Die Suche darf das leere Feld wieder füllen (neuer Sensor)
    neu(0x0100, 0x05)
    local ws = { cfg = c, suchArt = "menue" }
    local n, k = nil, 0
    repeat
      local f = loadfile("suche.lua")
      local ok, r = pcall(function() return f()(ws) end)
      if not ok then melde("FEHLER Suche: " .. tostring(r)); fehler = fehler + 1; break end
      n = r; k = k + 1
    until n ~= nil or k > 1000
    pruefe(o .. ": «Suchen» füllt die Höhe mit dem neuen Sensor", c.hoehe ~= nil and app(c.hoehe) == 0x0100)
  end
  loadfile = echt
end
melde(fehler == 0 and "SIMTEST: kein Fehler" or ("SIMTEST: " .. fehler .. " Fehler"))
for _, z in ipairs(aus) do print(z) end
return "ok"

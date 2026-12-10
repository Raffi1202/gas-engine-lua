-- Zufallstest für Ethos-Widgets nach dem Bauplan (Skill ethos-lua). Läuft auf dem Mac ohne Simulator:
-- Ethos wird nachgestellt (lcd, system, form, storage, model), die Sensoren liefern absichtlich Unsinn
-- (nil, 0, negativ, riesig, NaN, unendlich, Text, Fehler), dazu zufällige Berührungen, Menü-Änderungen,
-- Neustarts, kaputter Speicher und wechselnde Fenstergrössen. Geschrieben wird nur im Arbeitsspeicher.
--
-- Aufruf:  /opt/homebrew/opt/lua@5.4/bin/lua zufallstest.lua <Skriptordner> [Durchläufe=5000] [Saat=1]
-- Ergebnis: Zeile «ERGEBNIS …» und Rückgabewert 0 (kein Fehler) oder 1 (Fehler gefunden).
-- Der Test ersetzt den Simulator nicht: Aussehen, echte Ethos-Aufrufe und Speicherbedarf prüft nur der Simulator.
-- Gleiche Saat = gleiches Ergebnis, solange das geprüfte Skript selbst nicht von der pairs()-Reihenfolge abhängt
-- (Lua 5.4 mischt sie bei jedem Start neu). «Mitte» und «Ende» der Speicherzeile sind der kleinste Wert aus je
-- 20 Messungen vor der Mitte und am Ende (seit 20.11.2026); kurz geladene Module lösen so keine Leck-Warnung aus.

local DIR = arg[1]
local N = tonumber(arg[2]) or 5000
local SAAT = tonumber(arg[3]) or 1
if not DIR then
  print("Aufruf: lua zufallstest.lua <Skriptordner> [Durchläufe] [Saat]")
  os.exit(2)
end
math.randomseed(SAAT)
local rnd = math.random
local echt = { loadfile = loadfile, print = print, open = io.open }

-- ------------------------------------------------------------ Zeit, Dateien, Laden
local T = 100.0
os.clock = function() return T end
os.mkdir = function() return true end

local MEM = {}                                   -- geschriebene Dateien (nur im Arbeitsspeicher)
local function relativ(p) return type(p) == "string" and p:sub(1, 1) ~= "/" end
io.open = function(pfad, modus)
  if not relativ(pfad) then return echt.open(pfad, modus) end
  modus = modus or "r"
  if modus:find("w") or modus:find("a") then
    local teile = { modus:find("a") and MEM[pfad] or nil }
    return {
      write = function(self, ...) for _, s in ipairs({ ... }) do teile[#teile + 1] = tostring(s) end return self end,
      close = function() MEM[pfad] = table.concat(teile) return true end,
    }
  end
  local inhalt = MEM[pfad]
  if inhalt == nil then
    local f = echt.open(DIR .. "/" .. pfad, "rb")       -- mitgelieferte Datei (z. B. Bild) nur lesen
    if not f then return nil, pfad .. ": nicht gefunden" end
    inhalt = f:read("a")
    f:close()
  end
  local pos = 1
  return {
    read = function(_, n)
      if type(n) ~= "number" then n = #inhalt end
      if pos > #inhalt then return nil end
      local s = inhalt:sub(pos, pos + n - 1)
      pos = pos + n
      return s
    end,
    close = function() return true end,
  }
end
-- Sicheres Speichern (.neu → remove → rename): wie am X18RS überschreibt rename kein vorhandenes Ziel (30.11.2026)
local echtOs = { remove = os.remove, rename = os.rename }
os.remove = function(pfad)
  if not relativ(pfad) then return echtOs.remove(pfad) end
  if MEM[pfad] == nil then return nil, pfad .. ": nicht gefunden" end
  MEM[pfad] = nil
  return true
end
os.rename = function(alt, neu)
  if not relativ(alt) then return echtOs.rename(alt, neu) end
  if MEM[alt] == nil then return nil, alt .. ": nicht gefunden" end
  if MEM[neu] ~= nil then return nil, neu .. ": existiert schon" end
  MEM[neu], MEM[alt] = MEM[alt], nil
  return true
end
loadfile = function(pfad, ...)
  if relativ(pfad) then return echt.loadfile(DIR .. "/" .. pfad, ...) end
  return echt.loadfile(pfad, ...)
end

-- ------------------------------------------------------------ Meldungen und Zähler
local meldungen, nMeld, gemeldet = {}, 0, 0
local zaehler = { ansagen = 0, bilder = 0, zeichenMax = 0, zeichen = 0, datei = 0 }
print = function(...)
  local t = {}
  for i = 1, select("#", ...) do t[#t + 1] = tostring((select(i, ...))) end
  local s = table.concat(t, " ")
  nMeld = nMeld + 1
  meldungen[s] = (meldungen[s] or 0) + 1
  -- Fehler, die das Skript selbst abfängt und nur meldet (Suche, Datei), zählen auch
  if s:find("Fehler", 1, true) or s:find("konnte nicht", 1, true) then gemeldet = gemeldet + 1 end
end

-- ------------------------------------------------------------ Unsinn
local NAN, INF = 0 / 0, math.huge
local TEXTE = { "", "abc", "--", "12,5", "nan" }
local function unsinn()
  local k = rnd(14)
  if k == 1 then return nil end
  if k == 2 then return 0 end
  if k == 3 then return -rnd() * 1000 end
  if k == 4 then return 1e30 end
  if k == 5 then return NAN end
  if k == 6 then return INF end
  if k == 7 then return -INF end
  if k == 8 then return TEXTE[rnd(#TEXTE)] end
  if k == 9 then return rnd(2) == 1 end
  if k == 10 then return rnd(0, 20000) end
  if k == 11 then return -1024 + rnd(0, 2048) end
  return rnd() * 200                               -- gewöhnlicher krummer Wert
end

-- Grossgeschriebene Namen sind Ethos-Konstanten (FONT_S, UNIT_VOLT, EVT_TOUCH, …): jede bekommt eine feste Zahl.
local konst = 1000
setmetatable(_G, { __index = function(t, k)
  if type(k) == "string" and k:match("^[A-Z][A-Z0-9_]*$") then
    konst = konst + 1
    rawset(t, k, konst)
    return konst
  end
  return nil
end })

local NAMEN = { "RSSI", "VFAS", "RPM", "Temp1", "ESC Temp", "Current", "Höhe", "VSpd", "Cell", "Fuel", "Bat1 Spannung", "",
  "RSSI 2.4G", "Consumption", "Headspeed", "BEC" }
local function quelle()
  local q = { name_ = NAMEN[rnd(#NAMEN)], bricht = rnd(12) == 1 }
  return setmetatable(q, { __index = function(_, methode)
    return function(self)
      if q.bricht and rnd(3) == 1 then error("Quelle nicht mehr vorhanden", 0) end
      if methode == "name" then return rnd(15) == 1 and unsinn() or q.name_ end
      if methode == "stringUnit" or methode == "stringValue" then return rnd(6) == 1 and unsinn() or "V" end
      return unsinn()
    end
  end })
end

-- ------------------------------------------------------------ Ethos nachgestellt
-- alle Displayklassen (800x480, 640x360, 480x320, 480x272) und kleine Felder
local FENSTER = { { 800, 480 }, { 800, 480 }, { 640, 360 }, { 480, 320 }, { 480, 272 }, { 784, 316 }, { 388, 132 }, { 256, 100 } }
local fenster = FENSTER[1]

local function endlich(x) return type(x) == "number" and x == x and x ~= INF and x ~= -INF end
lcd = setmetatable({
  getWindowSize = function() return fenster[1], fenster[2] end,
  getTextSize = function(t)
    if type(t) ~= "string" and type(t) ~= "number" then error("lcd.getTextSize: Text ist " .. type(t), 2) end
    return #tostring(t) * 9, 18
  end,
  RGB = function(r, g, b) return (r or 0) * 65536 + (g or 0) * 256 + (b or 0) end,
  isVisible = function() return rnd(20) ~= 1 end,
  loadBitmap = function() return {} end,
  invalidate = function() zaehler.bilder = zaehler.bilder + 1 end,
}, { __index = function(_, name)
  return function(...)
    zaehler.zeichen = zaehler.zeichen + 1
    if name:sub(1, 4) == "draw" then
      local a = { ... }
      for i = 1, select("#", ...) do
        if type(a[i]) == "number" and not endlich(a[i]) then error("lcd." .. name .. ": Wert " .. i .. " ist keine endliche Zahl", 2) end
      end
      if not endlich(a[1]) or not endlich(a[2]) then error("lcd." .. name .. ": x/y fehlt", 2) end
      if name == "drawText" and type(a[3]) ~= "string" and type(a[3]) ~= "number" then
        error("lcd.drawText: Text ist " .. type(a[3]), 2)
      end
    end
  end
end })

local angemeldet = nil
system = setmetatable({
  registerWidget = function(t) angemeldet = t end,
  getSource = function() if rnd(4) == 1 then return nil end return quelle() end,
  getSources = function()
    local l = {}
    for i = 1, rnd(0, 25) do l[i] = quelle() end
    return l
  end,
  getMemoryUsage = function() return { luaRamAvailable = 500000 } end,
  getLocale = function() return ({ "de", "en", "de_CH", 5 })[rnd(4)] end,   -- auch Unsinn
  getVersion = function() return { major = 26, minor = 1, revision = 2, board = "X18RS", version = "26.1.2" } end,
  playFile = function() zaehler.ansagen = zaehler.ansagen + 1 end,
  playNumber = function(wert)
    if not endlich(wert) then error("system.playNumber: Wert ist keine endliche Zahl", 2) end
    zaehler.ansagen = zaehler.ansagen + 1
  end,
  playTone = function() zaehler.ansagen = zaehler.ansagen + 1 end,
  playHaptic = function() end,
}, { __index = function() return function() return nil end end })

model = setmetatable({
  path = function() return "MOTOR/zufall test.bin" end,
  name = function() return "Zufall" end,
  dirty = function() end,
}, { __index = function() return function() return nil end end })

-- storage wie Ethos 26.1.2: nach Reihenfolge, der Schlüssel zählt nicht, höchstens 51 Werte
local speicher, lesePos, zuViel = {}, 0, false
storage = {
  write = function(_, v)
    if #speicher >= 51 then zuViel = true return end
    speicher[#speicher + 1] = v
  end,
  read = function()
    lesePos = lesePos + 1
    return speicher[lesePos]
  end,
}

local felder = {}                                 -- Menüfelder des letzten configure()
local ding = setmetatable({}, { __index = function() return function() return nil end end })
form = setmetatable({
  addSourceField = function(_, _, get, set) felder[#felder + 1] = { "q", get, set } return ding end,
  addNumberField = function(_, _, lo, hi, get, set) felder[#felder + 1] = { "z", get, set, lo, hi } return ding end,
  addBooleanField = function(_, _, get, set) felder[#felder + 1] = { "b", get, set } return ding end,
  addChoiceField = function(_, _, wahl, get, set) felder[#felder + 1] = { "w", get, set, wahl } return ding end,
  addButton = function(_, _, t) if type(t) == "table" and t.press then felder[#felder + 1] = { "k", t.press } end return ding end,
  -- Rückfrage im Menü: Texte müssen da sein, dann drückt der Test zufällig einen der Knöpfe
  openDialog = function(d)
    if type(d) ~= "table" or type(d.title) ~= "string" or type(d.message) ~= "string" then
      error("form.openDialog: Titel oder Text fehlt", 2)
    end
    local b = d.buttons
    if type(b) ~= "table" or #b == 0 then error("form.openDialog: keine Knöpfe", 2) end
    for _, k in ipairs(b) do
      if type(k.label) ~= "string" or type(k.action) ~= "function" then error("form.openDialog: Knopf unvollständig", 2) end
    end
    b[rnd(#b)].action()
    return ding
  end,
}, { __index = function() return function() return ding end end })

-- ------------------------------------------------------------ Ablauf
local frei, gefangen, ersteFehler = 0, 0, {}
local function merke(art, wo, text)
  local s = art .. " in " .. wo .. ": " .. tostring(text)
  if #ersteFehler < 12 then
    for _, alt in ipairs(ersteFehler) do if alt == s then return end end
    ersteFehler[#ersteFehler + 1] = s
  end
end

local w = nil
local function ruf(name, ...)
  local f = angemeldet[name]
  if type(f) ~= "function" then return nil end
  local ok, a = pcall(f, ...)
  if not ok then
    frei = frei + 1                                -- Fehler kam bis zu Ethos durch: das darf nie passieren
    merke("NICHT ABGEFANGEN", name, a)
    return nil
  end
  if type(w) == "table" and w.fehler then
    gefangen = gefangen + 1                        -- vom Skript abgefangen, aber trotzdem ein Fehler im Skript
    merke("abgefangen", name, w.fehler)
    w.fehler = nil
  end
  return a
end

local haupt, fehlerLaden = echt.loadfile(DIR .. "/main.lua")
if not haupt then
  echt.print("ERGEBNIS: main.lua lässt sich nicht laden: " .. tostring(fehlerLaden))
  os.exit(1)
end
local modul = haupt()
if type(modul) == "table" and type(modul.init) == "function" then modul.init() end
if not angemeldet then
  echt.print("ERGEBNIS: main.lua meldet kein Widget an (system.registerWidget fehlt)")
  os.exit(1)
end

-- Werte aller Menüfelder ausser Quellen und Knöpfen (für den Vergleich vor und nach einem Neustart)
local function menueWerte()
  local r = {}
  for i, f in ipairs(felder) do
    if f[1] == "z" or f[1] == "b" or f[1] == "w" then
      local ok, v = pcall(f[2])
      r[i] = ok and tostring(v) or "?"
    end
  end
  return r
end

local verloren = 0
local function neustart(kaputt)
  local vorher = nil
  if w then
    if kaputt == 0 then
      -- sauberer Neustart: dem Skript Zeit zum Schreiben geben, dann müssen alle Einstellungen wieder da sein
      for _ = 1, 4 do
        T = T + 3
        ruf("wakeup", w)
      end
      felder = {}
      ruf("configure", w)
      vorher = menueWerte()
    end
    speicher, zuViel = {}, false
    ruf("write", w)
  end
  if kaputt == 1 then
    for i = 1, #speicher do if rnd(3) == 1 then speicher[i] = unsinn() end end
  elseif kaputt == 2 then
    table.remove(speicher, rnd(math.max(1, #speicher)))
  elseif kaputt == 3 then
    local pfade = {}                             -- sortiert: pairs() hat keine feste Reihenfolge, so bleibt
    for p in pairs(MEM) do pfade[#pfade + 1] = p end   -- der Lauf mit derselben Saat wiederholbar
    table.sort(pfade)
    for _, p in ipairs(pfade) do local s = MEM[p]; MEM[p] = s:sub(1, rnd(0, #s)) .. "\n=;x=\nzahl=abc\n" .. string.rep("z", rnd(0, 40)) end
  end
  lesePos = 0
  local ok, neu = pcall(angemeldet.create)
  if not ok then
    frei = frei + 1
    merke("NICHT ABGEFANGEN", "create", neu)
    return
  end
  w = neu
  ruf("read", w)
  felder = {}
  ruf("configure", w)
  if vorher then
    local nachher = menueWerte()
    for i, v in pairs(vorher) do
      if nachher[i] ~= v then
        verloren = verloren + 1
        merke("NICHT GESPEICHERT", "Menüfeld " .. i, "vor dem Neustart " .. v .. ", danach " .. tostring(nachher[i]))
      end
    end
  end
end

-- Ab hier darf das Skript keine globale Variable mehr anlegen (Konstanten legt der Test mit rawset an).
local globale = 0
getmetatable(_G).__newindex = function(t, k, v)
  rawset(t, k, v)
  globale = globale + 1
  merke("GLOBALE VARIABLE", tostring(k), "im Skript fehlt «local»")
end

neustart(0)
collectgarbage()
collectgarbage()
local speicherStart = collectgarbage("count")
local speicherMitte = nil
-- Leck-Messung: Minimum über je ein Messfenster (20 Messungen) vor der Mitte und am Ende. Ein einzelner Messpunkt
-- schlägt fälschlich an, wenn gerade ein Modul (Menü, Suche, Seite) kurz geladen ist.
local MESSUNGEN = 20
local ABSTAND = math.max(1, math.floor(N / 200))
local function miss()
  collectgarbage()
  collectgarbage()
  return collectgarbage("count")
end
local speicherEnde = nil

local BER = { "TOUCH_START", "TOUCH_MOVE", "TOUCH_END" }
for i = 1, N do
  local r = rnd(1000)
  T = T + rnd() * 0.3
  if r <= 4 then T = T + 120 elseif r == 5 then T = T - 5 end          -- lange Pause, Uhr springt zurück
  if r <= 520 then
    ruf("wakeup", w)
  elseif r <= 800 then
    zaehler.zeichen = 0
    ruf("paint", w)
    if zaehler.zeichen > zaehler.zeichenMax then zaehler.zeichenMax = zaehler.zeichen end
  elseif r <= 930 then
    local x, y = rnd(-20, 820), rnd(-20, 500)
    if rnd(25) == 1 then x = unsinn() end
    if rnd(25) == 1 then y = unsinn() end
    local kat = rnd(12) == 1 and rnd(0, 5) or _G.EVT_TOUCH
    ruf("event", w, kat, _G[BER[rnd(3)]], x, y)
  elseif r <= 975 and #felder > 0 then
    local f = felder[rnd(#felder)]
    local ok, e = true, nil
    if f[1] == "q" then
      ok, e = pcall(f[3], rnd(4) == 1 and nil or quelle())
    elseif f[1] == "z" then
      local lo, hi = tonumber(f[4]) or 0, tonumber(f[5]) or 100
      if hi < lo then lo, hi = hi, lo end
      ok, e = pcall(f[3], rnd(3) == 1 and lo or (rnd(3) == 1 and hi or rnd(math.floor(lo), math.floor(hi))))
    elseif f[1] == "b" then
      ok, e = pcall(f[3], rnd(2) == 1)
    elseif f[1] == "w" and type(f[4]) == "table" and #f[4] > 0 then
      ok, e = pcall(f[3], f[4][rnd(#f[4])][2])
    elseif f[1] == "k" then
      ok, e = pcall(f[2])
    end
    if ok and f[1] ~= "k" then ok, e = pcall(f[2]) end
    if not ok then
      frei = frei + 1
      merke("NICHT ABGEFANGEN", "Menüfeld", e)
    end
  elseif r <= 985 then
    fenster = FENSTER[rnd(#FENSTER)]
  elseif r <= 995 then
    neustart(rnd(0, 3))
  else
    felder = {}
    ruf("configure", w)
  end
  local mitte, vorMitte, vorEnde = math.floor(N / 2), math.floor(N / 2) - i, N - i
  if vorMitte >= 0 and vorMitte < MESSUNGEN * ABSTAND and vorMitte % ABSTAND == 0 then
    local m = miss()
    speicherMitte = speicherMitte and math.min(speicherMitte, m) or m
  end
  if i > mitte and vorEnde < MESSUNGEN * ABSTAND and vorEnde % ABSTAND == 0 then
    local m = miss()
    speicherEnde = speicherEnde and math.min(speicherEnde, m) or m
  end
end

speicherEnde = math.min(speicherEnde or math.huge, miss())
local nDateien = 0
for _ in pairs(MEM) do nDateien = nDateien + 1 end

local P = echt.print
P(string.format("Zufallstest %s: %d Durchläufe, Saat %d", DIR, N, SAAT))
P(string.format("  nicht abgefangene Fehler: %d   vom Skript abgefangene Fehler: %d   nur gemeldete Fehler: %d", frei, gefangen, gemeldet))
P(string.format("  nach Neustart verlorene Einstellungen: %d   globale Variablen: %d", verloren, globale))
for _, s in ipairs(ersteFehler) do P("    " .. s) end
P(string.format("  Lua-Speicher: Start %.0f KB, Mitte %.0f KB, Ende %.0f KB", speicherStart, speicherMitte or 0, speicherEnde))
P(string.format("  Ansagen/Töne: %d   Bild-Anforderungen: %d   meiste Zeichenbefehle in einem Bild: %d", zaehler.ansagen,
  zaehler.bilder, zaehler.zeichenMax))
P(string.format("  Dateien im Speicher: %d   storage zu voll (über 51 Werte): %s", nDateien, zuViel and "JA" or "nein"))
local zeilen = {}
for s, n in pairs(meldungen) do zeilen[#zeilen + 1] = string.format("    %5d×  %s", n, s) end
table.sort(zeilen)
P("  Meldungen des Skripts (print): " .. nMeld)
for i = 1, math.min(#zeilen, 15) do P(zeilen[i]) end
local waechst = speicherMitte and (speicherEnde - speicherMitte) > 64
if waechst then P("  ACHTUNG: Speicher wächst in der zweiten Hälfte um mehr als 64 KB (Leck?)") end
local gut = frei == 0 and gefangen == 0 and gemeldet == 0 and verloren == 0 and globale == 0 and not zuViel and not waechst
P("ERGEBNIS: " .. (gut and "kein Fehler" or "FEHLER GEFUNDEN"))
os.exit(gut and 0 or 1)

-- Speicher über den echten Kern-Weg (main.lua: create, read, configure, wakeup, write), ab ECU 1.18.0 / Carb 0.18.0.
-- Aufruf aus dem Projektordner:
--   /opt/homebrew/opt/lua@5.4/bin/lua test/kern_speicher_test.lua [<Ordner Vorversion ECU> <Ordner Vorversion Carb>]
-- Ohne Ordner holt der Test die letzte veröffentlichte Vorversion selbst aus dem Git-Tag (gas-ecu-v1.17.0,
-- gas-carb-v0.17.0, git archive); braucht git.
-- Fälle (Kanäle und Schalter gas, motorSw, stumm, winde, bremse; A = alte Belegung, B = neue):
--   a) Schalter im Menü ändern, Ethos speichert (write) ohne wakeup danach, Neustart: die neuen Schalter gelten.
--   b) Update von der Vorversion: write ohne wakeup; und Datei nicht schreibbar, wakeups, write: nach dem Neustart nichts verloren.
--   c) Vorrang: alter Widget-Speicher (B) gilt vor den q_-Zeilen der Datei (A, z. B. nach einem Rückweg).
-- Eingebaute Gegenprobe: derselbe Fall mit absichtlich entfernter Absicherung (Text im geladenen Kern bzw. in felder.lua
-- ersetzt) muss fehlschlagen, sonst prüft der Test nichts.
local echtLoad, echtOpen, echtPopen, tmpname, echtRemove = loadfile, io.open, io.popen, os.tmpname, os.remove
local fehler, faelle = 0, 0
local function pruefe(name, ok)
  faelle = faelle + 1
  if not ok then fehler = fehler + 1; io.write("FEHLER: " .. name .. "\n") end
end

-- Vorversion aus dem Git-Tag holen
local TAG = { gas_ecu = "gas-ecu-v1.17.0", gas_carb = "gas-carb-v0.17.0" }
local TEMP = {}
local function vorversion(widget, pfad, ref)
  if pfad and pfad ~= "" then return pfad end
  local d = tmpname()
  TEMP[#TEMP + 1] = d
  echtRemove(d)
  local p = echtPopen(string.format("mkdir -p '%s' && git archive %s src/%s | tar -x -C '%s' && echo ok", d, ref or TAG[widget], widget, d))
  local r = p and p:read("a") or ""
  if p then p:close() end
  if not r:find("ok") then io.stderr:write("Vorversion aus dem Git-Tag fehlt (git archive)\n") os.exit(2) end
  return d .. "/src/" .. widget
end

-- Ethos nachgestellt
local function nichts() end
lcd = setmetatable({ RGB = function(r, g, b) return (r or 0) * 65536 + (g or 0) * 256 + (b or 0) end,
  getTextSize = function(t) return #tostring(t) * 9, 18 end, getWindowSize = function() return 800, 480 end,
  isVisible = function() return true end, loadBitmap = function() return {} end, loadMask = function() return {} end,
  themeColor = function() return 0 end, darkMode = function() return true end }, { __index = function() return nichts end })
setmetatable(_G, { __index = function(_, k) if type(k) == "string" and k:match("^[A-Z][A-Z0-9_]+$") then return 1 end return nil end })
CATEGORY_NONE, CATEGORY_CHANNEL, CATEGORY_SWITCH, CATEGORY_SWITCH_POSITION, CATEGORY_LOGIC_SWITCH = 0, 2, 3, 4, 6
CATEGORY_TELEMETRY_SENSOR = 7
local uhr = 100
os.clock = function() return uhr end
os.mkdir = function() return true end
local dirty = 0
model = setmetatable({ name = function() return "Test" end, path = function() return "MOTOR/test.bin" end,
  dirty = function() dirty = dirty + 1 end }, { __index = function() return nichts end })
local REG = {}
local function Q(kat, m, name)
  local x = { value = function() return 0 end, category = function() return kat end, member = function() return m end,
    options = function() return 0 end, name = function() return name end, stringValue = function() return "" end,
    unit = function() return 0 end, decimals = function() return 0 end, appId = function() return nil end }
  REG[kat .. "," .. m .. ",0"] = x
  return x
end
local STRICH = { value = function() return 0 end, name = function() return "---" end, category = function() return 0 end,
  member = function() return 0 end, options = function() return 0 end }
local reg = nil
system = setmetatable({ getLocale = function() return "de" end,
  getVersion = function() return { board = "X18RS", major = 26, minor = 2 } end,
  getSources = function() return {} end, listFiles = function() return {} end,
  registerWidget = function(t) reg = t end,
  getSource = function(s)
    if type(s) == "table" and s.category and s.member then return REG[s.category .. "," .. s.member .. "," .. (s.options or 0)] or STRICH end
    return nil
  end }, { __index = function() return nichts end })
-- Menü: Quellfelder nach ihrer Zeile (deutscher Text) merken, damit der Test sie wie am Sender setzt
local zeile, quellFeld = nil, {}
local ding = setmetatable({}, { __index = function() return function() return nil end end })
form = setmetatable({
  addLine = function(t) zeile = t return ding end,
  addSourceField = function(_, _, get, set) quellFeld[zeile] = set return ding end,
}, { __index = function() return function() return ding end end })
-- Widget-Speicher nach Reihenfolge, höchstens 51 Werte
local band, pos = {}, 0
storage = { read = function() pos = pos + 1 return band[pos] end,
  write = function(_, v) if #band < 51 then band[#band + 1] = v end end }
-- Dateien: Skripte vom Mac (nur lesen), daten/ im Arbeitsspeicher; «sperre» = Datei nicht schreibbar
local CUR, MEM, sperre = "", {}, false
local ersatz = nil   -- Gegenprobe: { datei, alt, neu, Ordner (nur neue Version) }
local function abs(p) return (type(p) == "string" and not p:match("^/") and not p:match(":")) and (CUR .. "/" .. p) or p end
loadfile = function(p, ...)
  if ersatz and type(p) == "string" and p == ersatz[1] and CUR == ersatz[4] then
    local f = echtOpen(abs(p), "r")
    local t = f:read("a") f:close()
    local a, b = t:find(ersatz[2], 1, true)
    if not a then error("Gegenprobe: Text nicht gefunden in " .. p) end
    t = t:sub(1, a - 1) .. ersatz[3] .. t:sub(b + 1)
    return load(t, "@" .. abs(p))
  end
  return echtLoad(abs(p), ...)
end
io.open = function(p, m)
  m = m or "r"
  if type(p) == "string" and p:find("^daten/") then
    if m:find("w") then
      if sperre then return nil, "gesperrt" end
      local t = {}
      return { write = function(self, s) t[#t + 1] = s return self end, close = function() MEM[p] = table.concat(t) return true end }
    end
    local s, i = MEM[p], 1
    if not s then return nil end
    return { read = function(_, n) if i > #s then return nil end local r = s:sub(i, i + n - 1) i = i + n return r end,
      close = function() return true end }
  end
  if type(p) == "string" and p:find(":") then return nil end
  return echtOpen(abs(p), m)
end
os.remove = function(p) if type(p) == "string" and p:find("^daten/") then MEM[p] = nil return true end return nil end
os.rename = function(a, b)
  if type(a) == "string" and a:find("^daten/") then
    if MEM[a] == nil or MEM[b] ~= nil then return nil end
    MEM[b], MEM[a] = MEM[a], nil
    return true
  end
  return nil
end
print = function() end   -- Meldungen des Widgets nicht ausgeben
local ausgabe = io.write

local FELDER = { "gas", "motorSw", "stumm", "winde", "bremse" }
local A = { Q(CATEGORY_CHANNEL, 3, "CH4"), Q(CATEGORY_SWITCH, 5, "SF"), Q(CATEGORY_SWITCH_POSITION, 15, "SF↑"),
  Q(CATEGORY_LOGIC_SWITCH, 2, "L3"), Q(CATEGORY_SWITCH_POSITION, 1, "SA-") }
local B = { Q(CATEGORY_CHANNEL, 7, "CH8"), Q(CATEGORY_SWITCH, 6, "SG"), Q(CATEGORY_SWITCH_POSITION, 20, "SG↓"),
  Q(CATEGORY_LOGIC_SWITCH, 4, "L5"), Q(CATEGORY_SWITCH_POSITION, 2, "SA↓") }

local function laden(dir)
  reg, CUR = nil, dir
  local f = assert(loadfile("main.lua"))
  f().init()
  reg.__dir = dir
  return reg
end
local function wecke(R, w, n) CUR = R.__dir for _ = 1, n do uhr = uhr + 0.3 R.wakeup(w) end end
local function start(R) CUR = R.__dir local w = R.create() pos = 0 R.read(w) return w end
local function speichere(R, w) band = {} CUR = R.__dir R.write(w) return band[1] end
local function gleich(w, S)
  for i, n in ipairs(FELDER) do if w.cfg[n] ~= S[i] then return false end end
  return true
end
-- Schalter im Menü setzen wie am Sender (configure, dann die Setz-Funktion des Quellfelds)
local function menue(R, w, S, F)
  quellFeld = {}
  CUR = R.__dir
  R.configure(w)
  for i, n in ipairs(FELDER) do
    local set = quellFeld[F.feld(n)[3]]
    if not set then error("Menüfeld fehlt: " .. n) end
    set(S[i])
  end
end

local function lauf(widget, alt)
  local NEU = "src/" .. widget
  local F = dofile(NEU .. "/felder.lua")
  local function frisch() MEM, band, pos, sperre, dirty = {}, {}, 0, false, 0 end
  -- Vorversion belegt A und speichert (Widget-Speicher und Datei)
  local function vorversion_belegt()
    local RO = laden(alt)
    local wo = start(RO)
    if not wo.cfg then error("Vorversion: " .. tostring(wo.fehler)) end
    for i, n in ipairs(FELDER) do wo.cfg[n] = A[i] end
    wo.wahl = "1:Alt"
    wo.dateiOffen = true
    wecke(RO, wo, 30)
    return speichere(RO, wo)
  end

  -- a) Menüänderung, write ohne wakeup, Neustart
  local function fallA()
    frisch()
    local RN = laden(NEU)
    local w = start(RN)
    for i, n in ipairs(FELDER) do w.cfg[n] = A[i] end
    w.dateiOffen = true
    wecke(RN, w, 30)
    speichere(RN, w)
    w = start(RN)
    wecke(RN, w, 30)
    menue(RN, w, B, F)
    local fmt = speichere(RN, w)
    w = start(RN)
    return gleich(w, B), fmt
  end
  local ok, fmt = fallA()
  pruefe(widget .. " a) Schalter im Menü geändert, write ohne wakeup, Neustart: neue Schalter gelten", ok)
  pruefe(widget .. " a) Widget-Speicher im neuen FORMAT", fmt == F.FORMAT)

  -- b1) Update von der Vorversion, write ohne wakeup
  local function fallB1()
    frisch()
    local fAlt = vorversion_belegt()
    local RN = laden(NEU)
    local w = start(RN)
    local gelesen = gleich(w, A)
    local fmt1 = speichere(RN, w)
    w = start(RN)
    return gelesen and gleich(w, A) and w.wahl == "1:Alt", fAlt, fmt1
  end
  local okB1, fAlt, fmt1 = fallB1()
  pruefe(widget .. " b1) Update von der Vorversion (FORMAT " .. tostring(fAlt) .. "), write ohne wakeup, Neustart: nichts verloren", okB1)
  ausgabe(string.format("%s b1) write nach dem Update ohne wakeup: FORMAT %s\n", widget, tostring(fmt1)))
  -- b2) Update von der Vorversion, Datei nicht schreibbar
  local function fallB2()
    frisch()
    vorversion_belegt()
    local RN = laden(NEU)
    local w = start(RN)
    sperre = true
    wecke(RN, w, 60)
    local fmt2 = speichere(RN, w)
    sperre = false
    w = start(RN)
    return gleich(w, A) and w.wahl == "1:Alt", fmt2
  end
  local okB2, fmt2 = fallB2()
  pruefe(widget .. " b2) Update von der Vorversion, Datei nicht schreibbar, write, Neustart: nichts verloren", okB2)
  pruefe(widget .. " b2) Widget-Speicher bleibt im vorigen FORMAT", fmt2 ~= F.FORMAT)
  -- b3) Update, danach normal: erstes Schreiben der Datei meldet model.dirty, dann neues FORMAT
  frisch()
  vorversion_belegt()
  local RN = laden(NEU)
  local w = start(RN)
  wecke(RN, w, 60)
  local d = dirty
  local fmt3 = speichere(RN, w)
  w = start(RN)
  pruefe(widget .. " b3) nach dem Update: model.dirty einmal, dann neues FORMAT, alles gleich",
    d == 1 and fmt3 == F.FORMAT and gleich(w, A) and w.wahl == "1:Alt")

  -- c) Vorrang: neue Version schreibt A in die Datei, Rückweg auf die Vorversion mit B (nur Widget-Speicher), wieder neu
  local function fallC()
    frisch()
    local RN2 = laden(NEU)
    local w2 = start(RN2)
    for i, n in ipairs(FELDER) do w2.cfg[n] = A[i] end
    w2.wahl = "1:Neu"
    w2.dateiOffen = true
    wecke(RN2, w2, 30)
    speichere(RN2, w2)                         -- Datei mit q_-Zeilen A, Widget-Speicher neues FORMAT
    local RO = laden(alt)
    local wo = start(RO)                       -- Vorversion liest den neuen Speicher nicht
    for i, n in ipairs(FELDER) do wo.cfg[n] = B[i] end
    wo.wahl = "2:Rueckweg"
    speichere(RO, wo)                          -- nur Widget-Speicher (B), Datei bleibt mit A
    RN2 = laden(NEU)
    w2 = start(RN2)
    return gleich(w2, B) and w2.wahl == "2:Rueckweg"
  end
  pruefe(widget .. " c) alter Widget-Speicher (B) gilt vor den Zeilen der Datei (A)", fallC())

  -- Gegenproben: ohne Absicherung muss der jeweilige Fall fehlschlagen
  ersatz = { "kern.lua", "if w.dateiOffen or w.dateiF or w.speicherAlt then", "if false then", NEU }
  pruefe(widget .. " Gegenprobe a) ohne Datei in K.schreibe schlägt an", not fallA())
  ersatz = { "felder.lua", "w.dateiOffen, w.dateiJetzt, w.speicherAlt = true, true, true", "w.dateiOffen, w.dateiJetzt = true, true", NEU }
  pruefe(widget .. " Gegenprobe b2) ohne speicherAlt schlägt an", not fallB2())
  ersatz = { "felder.lua", "    if not altFormat then", "    if true then", NEU }
  pruefe(widget .. " Gegenprobe c) ohne Vorrang schlägt an", not fallC())
  ersatz = nil
end

-- Vorversion: ohne Argument der letzte Tag und der Stand auf main (beide), sonst der angegebene Ordner
for i, widget in ipairs({ "gas_ecu", "gas_carb" }) do
  if arg[i] and arg[i] ~= "" then lauf(widget, arg[i])
  else
    lauf(widget, vorversion(widget, nil, TAG[widget]))
    lauf(widget, vorversion(widget, nil, "main"))
  end
end
for _, d in ipairs(TEMP) do os.execute("rm -rf '" .. d .. "'") end   -- eigene Temp-Ordner wegräumen
ausgabe(string.format("kern_speicher_test: %d Fälle, %d Fehler\n", faelle, fehler))
ausgabe(fehler == 0 and "ERGEBNIS: kein Fehler\n" or "ERGEBNIS: FEHLER\n")
os.exit(fehler == 0 and 0 or 1)

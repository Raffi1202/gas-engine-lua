-- Design Hell/Dunkel (ab ECU 1.15.0 / Carb 0.15.0), ohne Simulator.
-- Aufruf aus dem Projektordner:
--   /opt/homebrew/opt/lua@5.4/bin/lua test/design_test.lua [<felder.lua der Vorversion ECU> <felder.lua der Vorversion Carb>]
-- Der Widget-Speicher wird nachgebildet wie Ethos ihn liest: nach Reihenfolge der Aufrufe, nicht nach Namen.
-- 1. Update: Die Vorversion schreibt Widget-Speicher (alle Quellen belegt, Studio-Wahl) und Einstellungsdatei
--    (alle Zahlen, Ja/Nein, Auswahlen geändert); die neue Version liest beides: alle Werte gleich, «Design» = Wie Funke.
-- 2. Rundlauf: «Design» Hell und Dunkel werden geschrieben und wieder gelesen.
local vorversion = dofile("test/vorversion.lua")   -- vor den Attrappen laden
local fehler, faelle = 0, 0
local function pruefe(name, ok)
  faelle = faelle + 1
  if not ok then fehler = fehler + 1; io.write("FEHLER: ", name, "\n") end
end
local DATEI = {}
-- sicheres Speichern (ab 1.16.1): .neu schreiben, Ziel löschen, umbenennen – im Speicher nachgebildet
os.remove = function(p) DATEI[p] = nil return true end
os.rename = function(a, b) DATEI[b] = DATEI[a]; DATEI[a] = nil return true end
io.open = function(p, m)
  if m == "w" then
    local t = {}
    return { write = function(_, s) t[#t + 1] = s end, close = function() DATEI[p] = table.concat(t) end }
  end
  local s, pos = DATEI[p], 1
  if not s then return nil end
  return { read = function(_, n) local r = s:sub(pos, pos + n - 1); pos = pos + n; return r end, close = function() end }
end
model = { path = function() return "DEMO/test.bin" end, name = function() return "TEST" end }
-- Widget-Speicher: Schreiben hängt an, Lesen holt den nächsten Wert in Aufruf-Reihenfolge (Name egal)
local SP, LP = {}, 0
storage = {
  write = function(_, v) SP[#SP + 1] = v end,
  read = function() LP = LP + 1; return SP[LP] end,
}
local function neuerSpeicher() SP, LP = {}, 0 end
local function zumLesen() LP = 0 end
-- Quellen mit category/member/options (ab ECU 1.18.0 / Carb 0.18.0 stehen Kanäle und Schalter mit diesen Zahlen in der
-- Datei des Modells und werden mit system.getSource wieder gesucht)
local QUELLE = {}
local function quelle(n)
  local q = { value = function() return n end, name = function() return "Q" .. n end, category = function() return 1 end,
    member = function() return n end, options = function() return 0 end }
  QUELLE[n] = q
  return q
end
system = { getSource = function(t) if type(t) == "table" and t.category == 1 then return QUELLE[t.member] end end }
-- Vorversion (Tag im Git-Verlauf; ohne Argument holt der Test sie selbst, vollen Clone mit Tags vorausgesetzt)
local VORVERSION = { gas_ecu = "gas-ecu-v1.14.0", gas_carb = "gas-carb-v0.14.0" }
for i, d in ipairs({ "gas_ecu", "gas_carb" }) do
  DATEI = {}
  neuerSpeicher()
  local alt, neu = dofile(vorversion(arg[i], VORVERSION[d], d)), dofile("src/" .. d .. "/felder.lua")
  -- 1. Vorversion schreibt
  local wa = { tk = { verbr = 77.5 }, ue = {}, schlepps = {}, nSchlepp = 0, wahl = "1:Test" }
  wa.cfg = alt.standard()
  local erwartet, gespeichert, nq = {}, {}, 0
  for _, k in ipairs(alt.folge) do gespeichert[k] = true end
  for _, g in ipairs(alt.gruppen) do for _, f in ipairs(g[2]) do
    local v
    if f[2] == "q" then nq = nq + 1; v = quelle(nq)
    elseif f[2] == "b" then v = not f[4]
    elseif f[2] == "z" then v = (f[4] == f[6]) and f[5] or f[6]
    elseif f[2] == "w" then v = f[5][#f[5]][2]; if v == f[4] then v = f[5][1][2] end
    elseif f[2] == "t" then v = "Test" end
    if v ~= nil and gespeichert[f[1]] then wa.cfg[f[1]] = v; erwartet[f[1]] = v end
  end end
  pruefe(d .. " Vorversion kennt design nicht", alt.feld("design") == nil)
  alt.schreibe(wa)
  pruefe(d .. " Vorversion schreibt Datei", alt.schreibeDatei(wa))
  zumLesen()
  local wn = { tk = {}, ue = {}, schlepps = {} }
  pruefe(d .. " Update: gelesen", neu.lies(wn))
  local n, falsch, nqn = 0, {}, 0
  for k, v in pairs(erwartet) do
    n = n + 1
    if type(v) == "table" then nqn = nqn + 1 end
    if wn.cfg[k] ~= v then falsch[#falsch + 1] = k end
  end
  pruefe(d .. " Update: alle " .. n .. " Werte gleich, davon " .. nqn .. " Quellen (" .. table.concat(falsch, ",") .. ")",
    #falsch == 0 and n > 50 and nqn > 30)
  pruefe(d .. " Update: Studio-Wahl bleibt", wn.wahl == "1:Test")
  pruefe(d .. " Update: Design = Wie Funke", wn.cfg.design == 0)
  -- 2. Rundlauf
  for _, wert in ipairs({ 1, 2, 0 }) do
    DATEI = {}
    neuerSpeicher()
    wn.cfg.design = wert
    neu.schreibe(wn)
    pruefe(d .. " Rundlauf schreibt Datei", neu.schreibeDatei(wn))
    zumLesen()
    local w2 = { tk = {}, ue = {}, schlepps = {} }
    pruefe(d .. " Rundlauf gelesen", neu.lies(w2))
    pruefe(d .. " Rundlauf: Design " .. wert, w2.cfg.design == wert)
  end
  local f = neu.feld("design")
  pruefe(d .. " Feld Design in Gruppe Anzeige nach Sprache", f ~= nil and f[2] == "w" and f[4] == 0 and #f[5] == 3)
  -- direkt nach den Feldern der Vorversion (spätere Versionen hängen weitere Felder dahinter an)
  pruefe(d .. " Feld nach den Feldern der Vorversion in der Speicherfolge", neu.folge[#alt.folge + 1] == "design")
  -- FORMAT: «Design» ist keine Quelle und belegt keinen Platz im Widget-Speicher (das FORMAT selbst ist ab ECU 1.18.0 /
  -- Carb 0.18.0 wegen des neuen Speicher-Aufbaus erhöht)
  pruefe(d .. " Design ist keine Quelle", f ~= nil and f[2] ~= "q")
end
print(("design_test: %d Fälle, %d Fehler"):format(faelle, fehler))
os.exit(fehler == 0 and 0 or 1)

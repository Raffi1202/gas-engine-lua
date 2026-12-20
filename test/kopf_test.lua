-- Kopfleiste wählbar (ab ECU 1.17.0 / Carb 0.17.0), Update-Test ohne Simulator.
-- Aufruf aus dem Projektordner:
--   /opt/homebrew/opt/lua@5.4/bin/lua test/kopf_test.lua [<felder.lua der Vorversion ECU> <felder.lua der Vorversion Carb>]
-- Vorversion: gas-ecu-v1.16.1 / gas-carb-v0.16.1. Der Widget-Speicher wird nachgebildet wie Ethos ihn liest: nach
-- Reihenfolge der Aufrufe, nicht nach Namen.
-- 1. Update: Die Vorversion schreibt Widget-Speicher und Datei, jede Einstellung ungleich Werk; die neue Version liest:
--    nichts verloren, Kopfleiste kp1..kp3 / kf1..kf3 auf Werk (Zustand · Motor | VFR · Flugzeit).
-- 2. Rundlauf: Kopfleiste ungleich Werk schreiben und wieder lesen.
-- 3. Rückweg: Die Vorversion liest, was die neue Version geschrieben hat: keine Zahl und keine Auswahl verloren. Die
--    Sensoren findet sie ab ECU 1.18.0 / Carb 0.18.0 nicht mehr (neues FORMAT des Widget-Speichers, im CHANGELOG genannt).
local vorversion = dofile("test/vorversion.lua")   -- vor den Attrappen laden
local fehler, faelle = 0, 0
local function pruefe(name, ok)
  faelle = faelle + 1
  if not ok then fehler = fehler + 1; io.write("FEHLER: ", name, "\n") end
end
local DATEI = {}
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
local KOPF = { "kp1", "kp2", "kp3", "kf1", "kf2", "kf3" }
local WERK = { kp1 = 1, kp2 = 3, kp3 = 0, kf1 = 1, kf2 = 7, kf3 = 0 }

-- jede Einstellung ungleich Werk
local function belege(F, cfg)
  local erwartet, gespeichert, nq = {}, {}, 0
  for _, k in ipairs(F.folge) do gespeichert[k] = true end
  for _, g in ipairs(F.gruppen) do for _, f in ipairs(g[2]) do
    local v
    if f[2] == "q" then nq = nq + 1; v = quelle(nq)
    elseif f[2] == "b" then v = not f[4]
    elseif f[2] == "z" then v = (f[4] == f[6]) and f[5] or f[6]
    elseif f[2] == "w" then v = f[5][#f[5]][2]; if v == f[4] then v = f[5][1][2] end
    elseif f[2] == "t" then v = "Test" end
    if v ~= nil and gespeichert[f[1]] then cfg[f[1]] = v; erwartet[f[1]] = v end
  end end
  return erwartet
end

-- Vorversion (Tag im Git-Verlauf; ohne Argument holt der Test sie selbst, vollen Clone mit Tags vorausgesetzt)
local VORVERSION = { gas_ecu = "gas-ecu-v1.16.1", gas_carb = "gas-carb-v0.16.1" }
for i, d in ipairs({ "gas_ecu", "gas_carb" }) do
  DATEI = {}
  neuerSpeicher()
  local alt, neu = dofile(vorversion(arg[i], VORVERSION[d], d)), dofile("src/" .. d .. "/felder.lua")
  -- 1. Update
  local wa = { tk = { verbr = 77.5 }, ue = {}, schlepps = {}, nSchlepp = 0, wahl = "1:Test" }
  wa.cfg = alt.standard()
  local erwartet = belege(alt, wa.cfg)
  pruefe(d .. " Vorversion kennt die Kopfleiste nicht", alt.feld("kp1") == nil)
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
  pruefe(d .. " Update: Tankstand bleibt", wn.tk.verbr == 77.5)
  for _, k in ipairs(KOPF) do pruefe(d .. " Update: " .. k .. " = Werk " .. WERK[k], wn.cfg[k] == WERK[k]) end
  -- 2. Rundlauf mit Kopfleiste ungleich Werk
  DATEI = {}
  neuerSpeicher()
  local soll = { kp1 = 13, kp2 = 10, kp3 = 12, kf1 = 6, kf2 = 5, kf3 = 9 }
  for k, v in pairs(soll) do wn.cfg[k] = v end
  neu.schreibe(wn)
  pruefe(d .. " Rundlauf schreibt Datei", neu.schreibeDatei(wn))
  zumLesen()
  local w2 = { tk = {}, ue = {}, schlepps = {} }
  pruefe(d .. " Rundlauf gelesen", neu.lies(w2))
  for k, v in pairs(soll) do pruefe(d .. " Rundlauf: " .. k .. " = " .. v, w2.cfg[k] == v) end
  for k, v in pairs(erwartet) do if w2.cfg[k] ~= v then pruefe(d .. " Rundlauf: " .. k .. " bleibt", false) end end
  -- 3. Rückweg: Vorversion liest den Stand der neuen Version
  zumLesen()
  local w3 = { tk = {}, ue = {}, schlepps = {} }
  pruefe(d .. " Rückweg: Vorversion liest", alt.lies(w3))
  local fq = {}
  for k, v in pairs(erwartet) do if type(v) ~= "table" and w3.cfg[k] ~= v then fq[#fq + 1] = k end end
  pruefe(d .. " Rückweg: Vorversion verliert keine Zahl und Auswahl (" .. table.concat(fq, ",") .. ")", #fq == 0)
  -- Felder, Folge, FORMAT
  for _, k in ipairs(KOPF) do
    local f = neu.feld(k)
    pruefe(d .. " Feld " .. k .. " Auswahl mit Werk " .. WERK[k], f ~= nil and f[2] == "w" and f[4] == WERK[k])
  end
  local hinten = true
  for j, k in ipairs(KOPF) do if neu.folge[#alt.folge + j] ~= k then hinten = false end end
  -- danach folgt höchstens der Merker «rssiAuto» (Empfang, Unveröffentlicht), sonst nichts
  pruefe(d .. " Kopfleiste hinten an der Speicherfolge", hinten and (#neu.folge == #alt.folge + 6 or (#neu.folge == #alt.folge + 7 and neu.folge[#neu.folge] == "rssiAuto")))
  -- FORMAT: die Kopfleiste ist keine Quelle und belegt keinen Platz im Widget-Speicher (das FORMAT selbst ist ab
  -- ECU 1.18.0 / Carb 0.18.0 wegen des neuen Speicher-Aufbaus erhöht)
  local keineQ = true
  for _, k in ipairs(KOPF) do local f = neu.feld(k); if not f or f[2] == "q" then keineQ = false end end
  pruefe(d .. " Kopfleiste ist keine Quelle", keineQ)
end
print(("kopf_test: %d Fälle, %d Fehler"):format(faelle, fehler))
os.exit(fehler == 0 and 0 or 1)

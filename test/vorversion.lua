-- Holt die felder.lua einer Vorversion aus der Git-Geschichte (braucht einen vollen Clone mit Tags: git fetch --tags).
-- Aufruf in den Tests:  local vorversion = dofile("test/vorversion.lua")
--   vorversion(arg[i], "gas-ecu-v1.14.0", "gas_ecu")  -> Pfad der Datei; mit gesetztem arg[i] gilt dieser Pfad.
-- Ein Tag mit «^» am Ende meint die Version davor (gas-ecu-v1.13.1^ = Eltern des Commits von Tag 1.13.1).
local io_open, io_popen, os_tmpname, os_exit = io.open, io.popen, os.tmpname, os.exit   -- Tests ersetzen io/os später durch Attrappen
return function(pfad, tag, widget)
  if pfad and pfad ~= "" then return pfad end
  local aus = os_tmpname()
  local p = io_popen(string.format("git show '%s:src/%s/felder.lua' > '%s' ", tag, widget, aus))
  if p then p:close() end
  local f = io_open(aus, "r")
  local kopf = f and f:read(3)
  if f then f:close() end
  if kopf ~= "-- " then
    io.stderr:write(string.format("Vorversion %s fehlt: vollen Git-Clone mit Tags brauchen (git fetch --tags) oder den Pfad der felder.lua als Argument geben.\n", tag))
    os_exit(2)
  end
  return aus
end

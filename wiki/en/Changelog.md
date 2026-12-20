🇬🇧 English · [🇩🇪 Deutsch](../de/Versionen.md)

# Changelog

Full list: [CHANGELOG.md](../../CHANGELOG.md) (older entries in German).

| Version | Date | Main points |
|---|---|---|
| Gas Engine ECU 1.18.0 / Carb 0.18.0 | 20.12.2026 | One line for all widgets: three pages engine, electrics, flights (also change pages by tapping the page counter, the rotary encoder selects the flights on page 3), flights page without a detail window (tapped flight on the left instead of TOTAL, buttons TOTAL, DELETE FLIGHT n, RESET SUMMARY; after a flight ends, that flight is selected), state pill OK and WARM-UP in the engine pill, compact view with 4 rings, 8 fields and pages 2 and 3, menu «Switches» and «Fields and scales». Also: Reception VFR first (VFR instead of RSSI on first setup and on «Search», the source never changes during operation, hand choice stays; a status bar RSSI also counts for the header, receiver page and alarms), deleted telemetry sensors empty their field, «VFR 97 %» / «RSSI 80 dB» everywhere, header field falls back to RSSI without a VFR sensor, docs and tests. Storage like all widgets: the widget storage holds only the telemetry sensors (ECU 41, Carb 39 of about 51 values), channels, switches and the Studio layout choice are in the model's data file; going back to an older version: the search assigns the sensors again, channels, switches and the Studio layout must be set again. See CHANGELOG.md. |
| Gas Engine ECU 1.17.0 / Carb 0.17.0 | 30.11.2026 | Selectable header bar: widget menu › Display › «Header pill 1–3» and «Header field 1–3»; default: status · engine \| VFR · flight time, the page number is always on the right. Stable release since 05.12.2026. |
| Gas Engine ECU 1.16.1 / Carb 0.16.1 | 30.11.2026 | Less load (flight list in chunks, English menu translated in advance), safe saving, «HIGH» translated, Lua-Studio «Min»/«Max». |
| Gas Engine ECU 1.16.0 / Carb 0.16.0 | 30.11.2026 | Common look: colours like Ethos 26.2 (accent instead of blue), Max/Min, value and unit with a space, thousands from 10,000, new menu order (storage unchanged). |
| Gas Engine ECU 1.15.1 / Carb 0.15.1 | 29.11.2026 | Cylinder 5: on alarm only «CYL 5 HOT» is shown, no longer also «CYL 5 WARM» (like cylinders 1–4). |
| Gas Engine ECU 1.15.0 / Carb 0.15.0 | 29.11.2026 | Light and dark theme: follows the radio's theme, new setting «Theme» (like radio / light / dark); dark theme unchanged |
| Gas Engine ECU 1.14.0 / Carb 0.14.0 | 27.11.2026 | Up to 5 cylinders (sensor field «Cylinder 5 temp.», warning, alarm, voice announcements), fewer Lua commands on page 1, German announcements for cylinders 1 and 2 pronounced like the others, fixed a crash on page 2 before the first reading. |
| Gas Engine ECU 1.13.1 / Carb 0.13.1 | 24.11.2026 | «Reverse throttle» for throttle reverse (full throttle = stick back), off by default. |
| Gas Engine ECU 1.13.0 / Carb 0.13.0 | 22.11.2026 | One layout for all models: `Standard.gas_ecu.lua` / `Standard.gas_carb.lua`; changes on the radio stay per model. |
| Gas Engine ECU 1.12.0 / Carb 0.12.0 | 22.11.2026 | Studio layout always found: three places, menu «Studio layout», scaling to other window sizes, note line; fix for the menu error mark |
| Gas Engine ECU 1.11.0 / Carb 0.11.0 | 21.11.2026 | Lua-Studio display types `zylinder` and `tank` for your own layout |
| Gas Engine ECU 1.10.0 / Carb 0.10.0 | 21.11.2026 | **Renamed from Motoren ECU / Vergaser (breaking, see Installation)**. Alarm also with motor off (per limit, menu and Lua-Studio), Lua-Studio limit without a number keeps the factory limit, includes 1.8.1 / 0.8.1 |
| ECU 1.8.1 / Vergaser 0.8.1 | 21.11.2026 | Not released separately: cylinder difference also after shutdown, time left only while the engine runs, memory freed on model change |
| ECU 1.8.0 / Vergaser 0.8.0 | 20.11.2026 | Lua-Studio settings file |

---
[← Home](../Home.md) | [Previous](Troubleshooting.md) | Next →

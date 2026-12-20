🇬🇧 English · [🇩🇪 Deutsch](../de/Anzeige.md)

# Display

Three pages: 1 engine, 2 electrics, 3 flights. Next: swipe left, turn the rotary encoder right or tap the page counter at the top right (n/3, full screen only); back: swipe right or turn it left. On page 3 the rotary encoder selects the flights. All pages use the same tiles as the other widgets (radius 8, a stripe on the left: for monitored values in the state colour, green = OK, otherwise in the accent colour).

## Page 1 Engine
| Part | What it shows |
|---|---|
| Header bar | Up to three pills on the left, by default status (OK, NO DATA, WARNING, ALARM) and engine (IGNITION OFF, IGNITION ON, ENGINE RUNNING; WARM-UP in the same colour while a cylinder is below «Cylinder cold below»; without an ignition switch ENGINE RUNNING or WARM-UP from the RPM, otherwise no pill); up to three fields on the right, by default VFR and flight time; the page number is always on the far right. Selectable in the widget menu › Display › «Header pill 1–3» and «Header field 1–3» (from ECU 1.17.0 / Carb 0.17.0) |
| Message line | All active warnings (orange) and alarms (red) as text |
| Cylinders | 1 to 5 columns with temperature and peak mark, below them «Diff \| Max» |
| RPM | Large gauge with colour zones, peak mark and MAX, below it the throttle bar in percent |
| Fuel | Pressure bar (ECU only, only with a sensor), tank column with reserve mark, tank in % and ml, fuel used, flow, time left, button REFUELLED |
| Bottom row | Altitude (with MAX), climb, speed; only values with a sensor, without all three it is left out |

## Page 2 Electrics
![Page 2 Electrics (English, simulator)](../../docs/bilder-simulator/Gas%20Engine%20ECU%20-%20Sim%20800x480%2013%20Englisch%20Seite%202%20Elektrik.png)

Up to three batteries side by side at the top: with a cell sensor one bar per cell with its value (from 7 cells in two rows), total voltage, Δ = difference and MIN; with a plain voltage sensor one bar of the average cell («Ø … V per cell»). At the bottom the reception per receiver (VFR, 2.4 GHz, 900 MHz, each only with a sensor, plus MIN) and, as boxes of their own, power switch (only if sensors are assigned: status, battery voltages and currents, channel currents), RXBATT and ignition battery. Also in the compact view.

## Page 3 Flights
![Page 3 flights (English, simulator)](../../docs/bilder-simulator/Gas%20Engine%20Carb%20-%20Sim%20800x480%2012%20Englisch%20Seite%203%20Flug%20gewaehlt.png)

Values on the left, flights on the right (newest at the top, a running or paused flight first with an accent frame, «FLIGHT n - RUNNING» or «FLIGHT n - PAUSED»), below them «Ø … ml per flight». With nothing selected the left side shows **TOTAL** (highest and average values since the last reset). A tapped flight (or one selected with the rotary encoder) shows its values on the left: duration (engine run time), fuel used, Ø flow, max. cylinder, max. RPM, max. flow, max. altitude, max. climb, max. sink, min. cell, min. ECU battery (ECU); values without a sensor are left out. There is no detail window any more. After a flight ends, that flight is selected.

Buttons at the bottom: **TOTAL** shows the total values again, **DELETE FLIGHT n** deletes the selected flight after a question (the numbers move up), **RESET SUMMARY** deletes the highest values and the flight list after a question; the tank stays. Also in the compact view.

## Compact view
![Compact view (English, simulator)](../../docs/bilder-simulator/Gas%20Engine%20Carb%20-%20Sim%20630x258%2015%20Kompakt%20Englisch.png)
![Compact view page 2 electrics (German, simulator)](../../docs/bilder-simulator/Gas%20Engine%20Carb%20-%20Sim%20784x316%2024%20Kompakt%20Seite%202%20Elektrik.png)
![Compact view page 3 flights (German, simulator)](../../docs/bilder-simulator/Gas%20Engine%20Carb%20-%20Sim%20784x316%2025%20Kompakt%20Seite%203%20Fluege.png)

Engine run time, state, engine pill (IGN. OFF, IGN. ON, WARM-UP, RUNNING; plus CHOKE if chosen) and reception at the top. Page 1: four rings (RPM, hottest cylinder, tank with time left or, without tank capacity, fuel used, first battery with lowest cell or, without a battery, RXBATT) and eight fields, the first eight with a sensor (ECU: pressure, ECU, cyl. diff, flow, fuel used, throttle, altitude, climb, speed, RXBATT; Carb without pressure and ECU). Pages 2 and 3 are available here too (swipe or rotary encoder, no page counter). Questions are shown in the compact view too.

## Light or dark theme

From ECU 1.15.0 / Carb 0.15.0 the widget follows the radio's light or dark theme, within about one second after switching. Under **Display › Theme** it can be set fixed: **Like radio** (default), **Light** or **Dark**. From ECU 1.16.0 / Carb 0.16.0 the colours are those of Ethos 26.2 and mean the same in both themes: green good, orange warning, red alarm, accent colour (dark: amber, light: orange) marks and notes, grey no value.

## Operation
| | |
|---|---|
| Start a flight | Engine switch off → ignition. A paused flight continues. |
| End a flight | Engine switch → off, question «Flight finished?»: YES saves, NO keeps it open as a pause. |
| Refuelled | REFUELLED on page 1, then YES: fuel used 0, tank 100 %. |
| Without touch | The rotary encoder changes pages and selects the flights on page 3. Questions, REFUELLED and the buttons on page 3 need touch. |

---
[← Home](../Home.md) | [Previous](Setup.md) | [Next →](Alarms.md)

🇬🇧 English · [🇩🇪 Deutsch](../de/FAQ.md)

# FAQ

**ECU or Carb?** Gas Engine ECU for fuel-injected engines with an ECU (fuel pressure, ECU voltage), Gas Engine Carb for carburettor engines (e.g. FrSky AES). Both can be installed at the same time.

**Does the motor switch mute alarms?** No. By default every warning and alarm also comes with the motor switch at Off. You can silence single limits in «Alarm also with motor off»; the display keeps its colour.

**Can I use it without touch?** Yes, the rotary encoder changes pages and selects the flights on page 3. Questions, REFUELLED and the buttons on page 3 need touch.

**Where are my settings?** The sensors in the model; channels, switches, the Studio layout choice and all other values in `daten/<model file>.txt` in the script folder (named after the model file, e.g. `model01.txt`). They stay when you update. When a model is copied in Ethos, the sensors come along, but numbers, channels and switches do not (the model file belongs to the original).

**Which language?** Setting «Sprache / Language»: as radio, Deutsch or English. Display, menu and announcements follow it.

**Light or dark?** From ECU 1.15.0 / Carb 0.15.0 the widget follows the radio's light or dark theme, within about one second after switching. Setting «Theme» under Display: like radio (default), light or dark.

**Why is there no time left with the engine stopped?** A stopped engine uses no fuel. The percent limit of the tank always applies.

**Which radios?** 800×480: X20 family (scripts may be in the internal memory `SCRIPTS:`), X18R, X18RS; 640×360: X14; 480×320: X18, X18S, Twin X Lite; 480×272: X10, X12S.

---
[← Home](../Home.md) | [Previous](Lua-Studio.md) | [Next →](Troubleshooting.md)

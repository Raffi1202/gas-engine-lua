🇬🇧 English · [🇩🇪 Deutsch](../de/Einrichten.md)

# Setup

## Screen
1. Select the model, press **DISP** and add a new screen with the layout **full screen** (the tile labelled «Full screen»; the single unlabelled area shows Ethos' own top and bottom bar and so the compact view).
2. Tap the empty area and choose **Gas Engine ECU** or **Gas Engine Carb**. Without sensors there are dashes everywhere, which is correct.
3. In the layout with top and bottom bar (one widget) the widget shows a **compact view** by itself. In an even smaller area it shows «full screen only».

## Sensors
1. Let Ethos find the sensors first: Model › Telemetry › **Discover sensors**.
2. Tap the widget (short press) or long-press it, depending on the screen (on a full-screen layout a long press or long ENTER opens the Ethos menu instead: then DISP › Screen › tap the widget area) › **Configure widget** › **Search** next to «Find sensors automatically». The search runs a few seconds and only fills empty fields.
3. Close the menu. The widget briefly shows «n sensors newly assigned».
4. If several sensors match a field, the top of the menu shows «Several sensors match, please check:». Check these fields and choose by hand if needed.

The search recognises sensors by their FrSky ID (application ID) and by known names. If a sensor is deleted («---»), the widget empties the matching field (telemetry sensors only, not switches or channels); «Search» fills it again, because the search only fills empty fields. Losing telemetry in flight never empties a field. A deleted source counts as «no value» (dash) immediately, even before the field is emptied: no announcement, no alarm, no «ENGINE OFF». A new widget on a model that already has a settings file reads that file and does not overwrite it.

## Reception
**Reception rule:** the search takes VFR (0xF010) first, then RX VFR (0xF011), otherwise RSSI. The display shows VFR in %, without VFR the RSSI in dB. On first setup and on «Search» the widget takes VFR instead of an RSSI set by the search; during operation the source never changes. A source you chose by hand in the menu stays. If the status bar source is RSSI (chosen by hand or by the search, no VFR AppID), the header field «VFR», the receiver page and the reception alarms show RSSI too; the receivers' VFR then only counts where a receiver has no RSSI. A reception sensor with AppID 0xF010/0xF011 always counts as VFR (shown as «VFR … %»), even if its unit is not «%». VFR values outside 0 to 100 appear as a dash. The alarm limits apply to the displayed value (VFR in %, RSSI in dB).

## By hand
- **Engine switch (3 positions)** with «Position off (kill)» and «Position choke»: off → ignition starts a flight, ignition → off asks «Flight finished?».
- **Throttle (channel)**, **Mute (switch)** and the two status bar switches (name max. 12 characters, «reverse» if the pill lights the wrong way round).
- **Reverse throttle** (directly below «Throttle (channel)»): switch on if you fly throttle reverse (full throttle = stick back). Off by default.
- **Fuel pressure** (ECU only): the search never assigns it (no sensor with a known ID), choose the sensor by hand.
- **Number of cylinders**, **Tank capacity**, **ml per pulse** of the flow sensor (0.100 ml for the FrSky flow meter).
- For each battery: **role** (receiver, ignition, starter, ECU, battery), **cells** (needed for a plain voltage sensor) and **type** (LiPo, LiFe, NiMH; changing it sets the two cell limits).

## Menu groups
Engine · Fuel · Flight and reception · Batteries (cell or voltage sensor) · Power switch (RB, if present) · Receiver · Engine: limits (0 = off) · Warnings · Alarm also with motor off · Switches · Fields and scales · Display (language, theme, header bar). From ECU 1.18.0 / Carb 0.18.0 «Switches in the status bar» is just «Switches» and «Engine: display scales» is «Fields and scales»; the settings and their values stay.

The sensors are stored in the model, channels, switches, the Studio layout choice and all other values in `daten/<model file>.txt` in the script folder (named after the model file, e.g. `daten/model01.txt`, not after the model name). When a model is copied in Ethos, the sensors come along, but numbers, channels and switches do not (the model file belongs to the original). Every setting with default and range is listed in chapter 8 of the manual.

---
[← Home](../Home.md) | [Previous](Installation.md) | [Next →](Display.md)

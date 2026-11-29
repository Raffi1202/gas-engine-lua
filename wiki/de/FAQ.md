[🇬🇧 English](../en/FAQ.md) · 🇩🇪 Deutsch

# FAQ

**ECU oder Carb?** Gas Engine ECU für Einspritzmotoren mit ECU (Spritdruck, ECU-Spannung), Gas Engine Carb für Vergasermotoren (z. B. FrSky AES). Beide lassen sich gleichzeitig installieren.

**Schaltet der Motorschalter Alarme stumm?** Nein. Standardmässig kommt jede Warnung und jeder Alarm auch mit Motorschalter auf Aus. Einzelne Grenzen lassen sich unter «Alarm auch bei Motor aus» still stellen; die Anzeige behält ihre Farbe.

**Geht es ohne Berührung?** Ja, das Drehrad blättert die Seiten. Rückfragen, VOLLGETANKT und die Flugliste brauchen in dieser Version Berührung.

**Wo sind meine Einstellungen?** Sensoren, Kanäle und Schalter im Modell; alle übrigen Werte in `daten/<Modellname>.txt` im Skriptordner. Sie bleiben beim Aktualisieren erhalten.

**Welche Sprache?** Einstellung «Sprache / Language»: wie Sender, Deutsch oder English. Anzeige, Menü und Ansagen folgen ihr.

**Hell oder dunkel?** Ab ECU 1.15.0 / Carb 0.15.0 folgt das Widget dem Design der Funke (System › Allgemein › Design: Hell / Dunkel), nach dem Umstellen innerhalb von etwa einer Sekunde. Einstellung «Design» unter Anzeige: Wie Funke (ab Werk), Hell oder Dunkel.

**Warum keine Restzeit bei stehendem Motor?** Ein stehender Motor verbraucht nichts. Die Prozent-Grenze des Tanks gilt immer.

**Welche Sender?** Am echten Sender getestet: X18RS (Ethos 26.2.0). X20-Familie nur im Simulator (Skripte können im internen Speicher `SCRIPTS:` liegen); X14 und X10 / Twin X Lite nicht getestet.

---
[← Start](../Home.md) | [Zurück](Lua-Studio.md) | [Weiter →](Fehlerbehebung.md)

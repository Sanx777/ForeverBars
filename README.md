# ForeverBars (WoW: Forever AddOn)

Erweitert die Namensplaketten (`V` / `Shift+V`) in **World of Warcraft: Forever** (`Interface: 16001`) um HP-Zahlen, League-of-Legends-Staffelung, hellblaue Gruppenbalken, animierte Wellen-Kante, Armor-Shred-Risse und Crit-Wackeln — 100 % Taint-frei und kompatibel mit Blizzards *Secret Values*.

## Features

- **HP-Zahlen direkt in der Nameplate-HP-Bar:** Frei wählbares Format (*Zahl + Prozent*, *Nur Zahl*, *Aktuell / Max*, *Nur Prozent*) und einstellbare Schriftgröße.
- **League-of-Legends-Staffelung:** Trennstriche mit hervorgehobenen Hauptstrichen — einstellbar auf **Auto (Smart)**, **10 %-Schritte**, **100er**, **500er**, **1000er** oder **Aus**.
- **Hellblaue Gruppenmitglieder-Balken:** Färbt Gruppen- und Raidmitglieder (`Shift+V`) automatisch in Hellblau.
- **Schwimmendes Ende & Schadens-Nachlauf:** 6-Frame-Flüssigkeitswelle am rechten Rand der HP-Bar (Position & Breite manuell justierbar, bei 100 % HP automatisch deaktiviert) + weich nachgleitender Schadens-Balken — passt sich automatisch der Einheitenfarbe an (**Rot** feindlich, **Gelb** neutral, **Hellblau** Gruppe, **Grün** freundlich, **Grau** getapped).
- **Armor-Shred-Effekt:** Zerrissene/rissige HP-Bar + zersplittertes Schild-Icon bei Rüstungs-Debuffs (*Rüstung zerreißen / Sunder Armor*, *Rüstung schwächen / Expose Armor*, *Feenfeuer / Faerie Fire*, *Fluch der Tollkühnheit* u. a.).
- **Crit-Wackeln & Tod-Zerspringen:** Bei kritischen Treffern wackelt die Anzeige kurz und blitzt golden auf; beim Tod eines Gegners zerspringt die HP-Bar in 12 fliegende Splitter mit Schwerkraft-Animation.
- **Satisfying Floating Combat-Text:** Wuchtige Schadenszahlen mit eigenen Gaming-Schriftarten (*Russo One*, *Anton*, *Bangers* — SIL OFL), 3D-Schatten-Extrusion, **`CRIT!`**-Header, elastischem Pop-In-Overshoot, Zauberschul-Farben, manuell verschiebbarer X/Y-Position, 3 Flugbahnen (*Springbrunnen-Bogen*, *Klassisch*, *Radial-Explosion*), goldenem **Starburst-Lichtblitz** und optionalem Crit-Sound.
- **Einstellungen & Minimap-Icon:** Vollständig integriert unter **ESC → Optionen → AddOns → ForeverBars**, über das verschiebbare **Minimap-Icon** oben rechts sowie über **`/fb`** (inkl. interaktiver Live-Vorschau).

## Installation

### Option A: Automatisch über WowUp (empfohlen — inkl. Auto-Updates)
1. Öffne **WowUp** (ab Version 2.24) und wähle als Client **World of Warcraft: Forever**.
2. Gehe auf **AddOns holen** (*Get Addons*) → **Von URL installieren** (*Install from URL*).
3. Füge diesen Link ein:
   ```text
   https://github.com/Sanx777/ForeverBars
   ```

### Option B: Manuell per fertiger Release-ZIP (ohne Umbenennen)
1. Lade unter [**Releases**](https://github.com/Sanx777/ForeverBars/releases/latest) die aktuelle **`ForeverBars-v1.3.0.zip`** herunter.
2. Entpacke den Ordner `ForeverBars` direkt nach:
   ```text
   World of Warcraft\_forever_\Interface\AddOns\
   ```

## Bedienung im Spiel
- **Minimap-Icon (oben rechts an der Karte):**
  - *Linksklick:* Live-Vorschau & Schnell-Einstellungen (`/fb`)
  - *Rechtsklick:* Direkt zu **Optionen → AddOns → ForeverBars**
  - *Linksklick + Ziehen:* Icon frei um den Minimap-Rand verschieben
- **Chat-Befehle:** `/fb` (oder `/foreverbars`), `/fb mode auto|10%|100|500|1000|off`, `/fb text both|num|curmax|pct`, `/fb minimap`

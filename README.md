# Ghost Recon Wildlands Intro Manager

A small Windows batch script that finds local **Tom Clancy's Ghost Recon Wildlands** installations and lets you disable or restore the startup intro videos.

## Deutsch

Ein kleines Windows-Batch-Skript, das lokale **Tom Clancy's Ghost Recon Wildlands**-Installationen findet und die Start-Intros deaktivieren oder wiederherstellen kann.

### Funktionen

- Fordert automatisch **Administratorrechte** an
- Durchsucht ausschließlich **lokale Festplatten** — Netzwerklaufwerke werden ignoriert
- Sucht zuerst nach Ordnern mit dem exakten Namen:
  `Tom Clancy's Ghost Recon Wildlands`
- Wird kein solcher Ordner gefunden, erfolgt eine Fallback-Suche nach `GRW.exe`
- Unterstützt **mehrere Installationen** und verarbeitet sie nacheinander
- Prüft die Installation anhand von:
  - `GRW.exe`
  - `GRW_Upp.exe`
  - `videos\`
- Prüft folgende Intro-Dateien:
  - `Nvidia.bk2`
  - `Ubisoft_Logo.bk2`
  - `VIDEO_EXPERIENCE.bk2`
- Deaktiviert die Intros durch Umbenennen zu:
  - `Nvidia.bk2.bak`
  - `Ubisoft_Logo.bk2.bak`
  - `VIDEO_EXPERIENCE.bk2.bak`
- Kann die **originalen Intro-Dateien wiederherstellen**
- Bereits vorhandene `.bak`-Dateien werden beim erneuten Deaktivieren ersetzt
- Zeigt den Suchfortschritt direkt im Konsolenfenster an

### Verwendung

1. `GRW_Intro_Manager.bat` herunterladen.
2. Die Datei per Doppelklick starten.
3. Die Windows-UAC-Abfrage bestätigen.
4. Warten, bis die Wildlands-Installation(en) gefunden wurden.
5. Auswählen, ob die Intros deaktiviert oder wiederhergestellt werden sollen.

Es werden keine Spieldateien inhaltlich verändert. Das Skript benennt ausschließlich die drei `.bk2`-Intro-Dateien um.

> Ghost Recon Wildlands sollte während der Verwendung des Skripts geschlossen sein.

---

## English

### Features

- Automatically requests **Administrator privileges**
- Searches **local fixed drives only** — network drives are ignored
- First searches for folders named exactly:
  `Tom Clancy's Ghost Recon Wildlands`
- If no matching folder is found, falls back to searching for `GRW.exe`
- Supports **multiple installations** and processes them one after another
- Verifies the installation using:
  - `GRW.exe`
  - `GRW_Upp.exe`
  - `videos\`
- Checks these intro files:
  - `Nvidia.bk2`
  - `Ubisoft_Logo.bk2`
  - `VIDEO_EXPERIENCE.bk2`
- Disables intros by renaming them to:
  - `Nvidia.bk2.bak`
  - `Ubisoft_Logo.bk2.bak`
  - `VIDEO_EXPERIENCE.bk2.bak`
- Can **restore the original intro files**
- Existing `.bak` files are replaced when disabling the intros again
- Shows search progress directly in the console

### Usage

1. Download `GRW_Intro_Manager.bat`.
2. Double-click the file.
3. Confirm the Windows UAC prompt.
4. Wait for the script to find your Wildlands installation(s).
5. Choose whether to disable or restore the intro videos.

No game files are modified internally. The script only renames the three `.bk2` intro files.

> It is recommended to close Ghost Recon Wildlands before using the script.

@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul 2>&1

rem ============================================================
rem  Ghost Recon Wildlands - Intro Manager v4
rem ============================================================
rem  - Startet sich bei Bedarf als Administrator neu
rem  - Durchsucht nur lokale feste Laufwerke (keine Netzlaufwerke)
rem  - Phase 1: reine Verzeichnissuche nach exakt:
rem      Tom Clancy's Ghost Recon Wildlands
rem  - Phase 2 nur wenn Phase 1 KEINEN Treffer hatte:
rem      Verzeichnisbaum durchlaufen und pro Ordner nur pruefen,
rem      ob exakt GRW.exe vorhanden ist
rem  - Kein separater Such-Worker / kein START /B
rem  - Sichtbarer Spinner, Ordnerzaehler und aktueller Pfad
rem ============================================================

rem --- Administratorrechte pruefen ---
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$p=New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent());if($p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){exit 0}else{exit 1}" >nul 2>&1
if errorlevel 1 goto :Elevate
goto :Main

:Elevate
cls
echo ============================================================
echo   Ghost Recon Wildlands - Intro Manager v4
echo ============================================================
echo.
echo Administratorrechte werden angefordert ...
echo.
set "GRW_SELF=%~f0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "try{$q=[char]34;$a=$q+$q+$env:GRW_SELF+$q+' --elevated'+$q;$p=Start-Process -FilePath $env:ComSpec -ArgumentList '/d','/c',$a -Verb RunAs -PassThru -Wait -ErrorAction Stop;exit $p.ExitCode}catch{Write-Host ('UAC-Fehler: '+$_.Exception.Message);exit 5}"
set "ELEVATE_RC=%errorlevel%"
if "%ELEVATE_RC%"=="0" exit /b 0

echo.
echo ============================================================
echo FEHLER: Die Admin-Instanz konnte nicht gestartet oder
echo erfolgreich beendet werden.
echo Fehlercode: %ELEVATE_RC%
echo ============================================================
echo.
echo Dieses Fenster bleibt geoeffnet.
echo.
pause
exit /b %ELEVATE_RC%

:Main
cls
title Ghost Recon Wildlands - Intro Manager v4

echo ============================================================
echo   Ghost Recon Wildlands - Intro Manager v4
echo ============================================================
echo.
echo Suche nur auf lokalen festen Laufwerken.
echo Netzwerklaufwerke werden NICHT durchsucht.
echo.
echo PHASE 1 durchsucht nur den Verzeichnisbaum nach dem exakten
echo Ordnernamen:
echo   "Tom Clancy's Ghost Recon Wildlands"
echo.

set "BASE_TMP=%TEMP%\GRW_Intro_Manager_%RANDOM%_%RANDOM%"
set "DRIVE_FILE=%BASE_TMP%_drives.tmp"
set "SEARCH_OUT=%BASE_TMP%_search.tmp"
set "NAMED_ALL=%BASE_TMP%_named.tmp"
set "EXE_ALL=%BASE_TMP%_exe.tmp"
set "VALID_INSTALLS=0"
set "USER_ABORT="
set "FATAL_OPERATION="

>"%NAMED_ALL%" type nul
>"%EXE_ALL%" type nul

rem --- Lokale feste Laufwerke: DriveType 3 = Fixed ---
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "try{[System.IO.DriveInfo]::GetDrives()|Where-Object{$_.IsReady -and [int]$_.DriveType -eq 3}|ForEach-Object{$_.RootDirectory.FullName};exit 0}catch{exit 1}" >"%DRIVE_FILE%" 2>nul
if errorlevel 1 goto :DriveListFailed
if not exist "%DRIVE_FILE%" goto :DriveListFailed

set "DRIVE_COUNT=0"
for /f "usebackq delims=" %%D in ("%DRIVE_FILE%") do call :CountDrive
if "%DRIVE_COUNT%"=="0" goto :NoDrives

echo Gefundene lokale Festplatten: %DRIVE_COUNT%
echo.
echo ------------------------------------------------------------
echo PHASE 1: Suche nach dem exakten Spielordner
echo ------------------------------------------------------------
echo.

for /f "usebackq delims=" %%D in ("%DRIVE_FILE%") do (
    call :RunSearch Named "%%D"
    if errorlevel 1 goto :SearchFailed
)

set "NAMED_COUNT=0"
for /f "usebackq delims=" %%P in ("%NAMED_ALL%") do call :CountNamed

echo.
if not "%NAMED_COUNT%"=="0" (
    echo ============================================================
    echo Gefundene Ordner mit exaktem Namen: %NAMED_COUNT%
    echo Alle Treffer werden nacheinander geprueft.
    echo ============================================================
    echo.
    for /f "usebackq delims=" %%P in ("%NAMED_ALL%") do (
        call :ProcessInstall "%%P"
        if defined USER_ABORT goto :UserAbortEnd
        if defined FATAL_OPERATION goto :FatalEnd
    )
    goto :Finished
)

echo ============================================================
echo Kein Ordner mit dem exakten Namen wurde gefunden.
echo ============================================================
echo.
echo Starte deshalb den Fallback nach GRW.exe.
echo Dabei wird der Verzeichnisbaum durchlaufen und pro Ordner nur
echo die Existenz von GRW.exe geprueft. Es findet keine komplette
echo Dateiauflistung des Laufwerks statt.
echo.
echo ------------------------------------------------------------
echo PHASE 2: Fallback-Suche nach GRW.exe
echo ------------------------------------------------------------
echo.

for /f "usebackq delims=" %%D in ("%DRIVE_FILE%") do (
    call :RunSearch Exe "%%D"
    if errorlevel 1 goto :SearchFailed
)

set "EXE_COUNT=0"
for /f "usebackq delims=" %%P in ("%EXE_ALL%") do (
    call :CheckExeCandidate "%%P"
    if defined USER_ABORT goto :UserAbortEnd
    if defined FATAL_OPERATION goto :FatalEnd
)

goto :Finished

:CountDrive
set /a DRIVE_COUNT+=1
exit /b 0

:CountNamed
set /a NAMED_COUNT+=1
exit /b 0

:RunSearch
set "GRW_PS_MODE=%~1"
set "GRW_PS_ROOT=%~2"
set "GRW_PS_OUT=%SEARCH_OUT%"
set "GRW_SELF=%~f0"
del /f /q "%SEARCH_OUT%" >nul 2>&1

echo Suche auf %GRW_PS_ROOT%
if /I "%GRW_PS_MODE%"=="Named" (
    echo   Modus: nur Verzeichnisnamen
) else (
    echo   Modus: GRW.exe-Existenzpruefung pro Verzeichnis
)
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$c=Get-Content -LiteralPath $env:GRW_SELF;$s=-1;$e=-1;for($i=0;$i -lt $c.Count;$i++){if($c[$i] -eq '#::PS-BEGIN'){$s=$i+1};if($c[$i] -eq '#::PS-END'){$e=$i-1}};if($s -lt 0 -or $e -lt $s){Write-Host 'Interner Suchcode nicht gefunden.';exit 20}; & ([scriptblock]::Create(($c[$s..$e]-join [Environment]::NewLine)))"
set "SEARCH_RC=%errorlevel%"
if not "%SEARCH_RC%"=="0" (
    echo.
    echo FEHLER: Suchroutine fuer %GRW_PS_ROOT% ist mit Code %SEARCH_RC% fehlgeschlagen.
    exit /b 1
)

if exist "%SEARCH_OUT%" (
    if /I "%GRW_PS_MODE%"=="Named" (
        for /f "usebackq delims=" %%P in ("%SEARCH_OUT%") do (
            >>"%NAMED_ALL%" echo %%P
            echo   GEFUNDEN: %%P
        )
    ) else (
        for /f "usebackq delims=" %%P in ("%SEARCH_OUT%") do (
            >>"%EXE_ALL%" echo %%P
            echo   GRW.exe gefunden in: %%P
        )
    )
)
echo.
exit /b 0

:CheckExeCandidate
set "EXE_DIR=%~1"
if not exist "%EXE_DIR%\GRW.exe" exit /b 0
if not exist "%EXE_DIR%\GRW_Upp.exe" (
    echo Uebersprungen: GRW_Upp.exe fehlt in
    echo   %EXE_DIR%
    echo.
    exit /b 0
)
set /a EXE_COUNT+=1
call :ProcessInstall "%EXE_DIR%"
exit /b 0

:ProcessInstall
set "GAME_DIR=%~1"
set "VIDEO_DIR=%~1\videos"

echo ------------------------------------------------------------
echo Gefundener Kandidat:
echo   %GAME_DIR%
echo.

if not exist "%GAME_DIR%\GRW.exe" (
    echo   Uebersprungen: GRW.exe fehlt.
    echo.
    exit /b 0
)
if not exist "%GAME_DIR%\GRW_Upp.exe" (
    echo   Uebersprungen: GRW_Upp.exe fehlt.
    echo.
    exit /b 0
)
if not exist "%VIDEO_DIR%\." (
    echo   Uebersprungen: Ordner "videos" fehlt.
    echo.
    exit /b 0
)

set /a VALID_INSTALLS+=1

set "ORIGINALS_ALL=1"
if not exist "%VIDEO_DIR%\Nvidia.bk2" set "ORIGINALS_ALL="
if not exist "%VIDEO_DIR%\Ubisoft_Logo.bk2" set "ORIGINALS_ALL="
if not exist "%VIDEO_DIR%\VIDEO_EXPERIENCE.bk2" set "ORIGINALS_ALL="

set "BACKUPS_ALL=1"
if not exist "%VIDEO_DIR%\Nvidia.bk2.bak" set "BACKUPS_ALL="
if not exist "%VIDEO_DIR%\Ubisoft_Logo.bk2.bak" set "BACKUPS_ALL="
if not exist "%VIDEO_DIR%\VIDEO_EXPERIENCE.bk2.bak" set "BACKUPS_ALL="

if defined ORIGINALS_ALL goto :OriginalsFound
if defined BACKUPS_ALL goto :BackupsFound

echo Die Installation ist gueltig, aber die Intro-Dateien befinden
echo sich in einem gemischten oder unvollstaendigen Zustand:
echo.
call :ShowStatus
echo.
choice /C WN /N /M "[W]eiter zur naechsten Installation oder [N]ein/Beenden? "
if errorlevel 2 goto :UserExitFromSub
exit /b 0

:OriginalsFound
echo Originale Intro-Dateien gefunden:
echo   Nvidia.bk2
echo   Ubisoft_Logo.bk2
echo   VIDEO_EXPERIENCE.bk2
echo.
if defined BACKUPS_ALL (
    echo Es existieren bereits .bak-Dateien.
    echo Bei Deaktivierung werden diese alten Backups ueberschrieben.
    echo.
)
choice /C JN /N /M "Intros deaktivieren? [J]a  [N]ein/Beenden: "
if errorlevel 2 goto :UserExitFromSub
call :DisableIntros
exit /b %errorlevel%

:BackupsFound
echo Die drei Backup-Dateien wurden gefunden:
echo   Nvidia.bk2.bak
echo   Ubisoft_Logo.bk2.bak
echo   VIDEO_EXPERIENCE.bk2.bak
echo.
echo Damit koennen die Intros wiederhergestellt werden.
echo.
choice /C JN /N /M "Intros wiederherstellen / rueckgaengig machen? [J]a  [N]ein/Beenden: "
if errorlevel 2 goto :UserExitFromSub
call :RestoreIntros
exit /b %errorlevel%

:DisableIntros
echo.
echo Deaktiviere Intros ...
call :MoveReplace "%VIDEO_DIR%\Nvidia.bk2" "%VIDEO_DIR%\Nvidia.bk2.bak"
if errorlevel 1 goto :OperationFailed
call :MoveReplace "%VIDEO_DIR%\Ubisoft_Logo.bk2" "%VIDEO_DIR%\Ubisoft_Logo.bk2.bak"
if errorlevel 1 goto :OperationFailed
call :MoveReplace "%VIDEO_DIR%\VIDEO_EXPERIENCE.bk2" "%VIDEO_DIR%\VIDEO_EXPERIENCE.bk2.bak"
if errorlevel 1 goto :OperationFailed

echo Erfolgreich: Die Intros wurden deaktiviert.
echo.
exit /b 0

:RestoreIntros
echo.
echo Stelle Intro-Dateien wieder her ...
call :MoveReplace "%VIDEO_DIR%\Nvidia.bk2.bak" "%VIDEO_DIR%\Nvidia.bk2"
if errorlevel 1 goto :OperationFailed
call :MoveReplace "%VIDEO_DIR%\Ubisoft_Logo.bk2.bak" "%VIDEO_DIR%\Ubisoft_Logo.bk2"
if errorlevel 1 goto :OperationFailed
call :MoveReplace "%VIDEO_DIR%\VIDEO_EXPERIENCE.bk2.bak" "%VIDEO_DIR%\VIDEO_EXPERIENCE.bk2"
if errorlevel 1 goto :OperationFailed

echo Erfolgreich: Die Intro-Dateien wurden wiederhergestellt.
echo.
exit /b 0

:MoveReplace
set "MOVE_SOURCE=%~1"
set "MOVE_DEST=%~2"
if not exist "%MOVE_SOURCE%" exit /b 1
if exist "%MOVE_DEST%" (
    attrib -R -S -H "%MOVE_DEST%" >nul 2>&1
    del /F /Q "%MOVE_DEST%" >nul 2>&1
    if exist "%MOVE_DEST%" exit /b 1
)
move /Y "%MOVE_SOURCE%" "%MOVE_DEST%" >nul 2>&1
if errorlevel 1 exit /b 1
exit /b 0

:OperationFailed
echo.
echo FEHLER: Mindestens eine Datei konnte nicht umbenannt werden.
echo Aktueller Zustand:
echo.
call :ShowStatus
echo.
echo Die Verarbeitung wird beendet, damit keine weiteren Dateien
echo unbeabsichtigt veraendert werden.
set "FATAL_OPERATION=1"
exit /b 1

:ShowStatus
call :ShowOne "Nvidia.bk2"
call :ShowOne "Ubisoft_Logo.bk2"
call :ShowOne "VIDEO_EXPERIENCE.bk2"
exit /b 0

:ShowOne
set "CHECK_NAME=%~1"
if exist "%VIDEO_DIR%\%CHECK_NAME%" (
    echo   [ORIGINAL] %CHECK_NAME%
) else (
    echo   [FEHLT]    %CHECK_NAME%
)
if exist "%VIDEO_DIR%\%CHECK_NAME%.bak" (
    echo   [BACKUP]   %CHECK_NAME%.bak
) else (
    echo   [FEHLT]    %CHECK_NAME%.bak
)
exit /b 0

:UserExitFromSub
set "USER_ABORT=1"
exit /b 0

:DriveListFailed
echo.
echo FEHLER: Die Liste der lokalen Festplatten konnte nicht ermittelt werden.
goto :FatalEnd

:NoDrives
echo.
echo FEHLER: Es wurde keine lokale feste Festplatte erkannt.
goto :FatalEnd

:SearchFailed
echo.
echo FEHLER: Die Suche konnte nicht vollstaendig ausgefuehrt werden.
goto :FatalEnd

:Finished
title Ghost Recon Wildlands - Intro Manager v4
if defined USER_ABORT goto :UserAbortEnd
if defined FATAL_OPERATION goto :FatalEnd

echo.
echo ============================================================
if not "%VALID_INSTALLS%"=="0" (
    echo Verarbeitung abgeschlossen.
    echo Gueltige Wildlands-Installation^(en^): %VALID_INSTALLS%
) else (
    echo Keine gueltige Wildlands-Installation gefunden.
    echo.
    echo Erwartet werden im selben Spielordner:
    echo   GRW.exe
    echo   GRW_Upp.exe
    echo   videos\
    echo sowie die drei Intro-Dateien bzw. deren .bak-Versionen.
)
echo ============================================================
echo.
call :Cleanup
pause
exit /b 0

:UserAbortEnd
echo.
echo Vorgang auf Benutzerwunsch beendet.
echo.
call :Cleanup
pause
exit /b 0

:FatalEnd
echo.
echo ============================================================
echo Das Fenster bleibt fuer die Fehlersuche geoeffnet.
echo ============================================================
echo.
call :Cleanup
pause
exit /b 1

:Cleanup
del /f /q "%DRIVE_FILE%" "%SEARCH_OUT%" "%NAMED_ALL%" "%EXE_ALL%" >nul 2>&1
exit /b 0

rem ============================================================
rem Ab hier folgt eingebetteter PowerShell-Suchcode.
rem Dieser Abschnitt wird von CMD nie direkt ausgefuehrt.
rem ============================================================
goto :eof
#::PS-BEGIN
$ErrorActionPreference = 'Stop'
$mode = $env:GRW_PS_MODE
$root = $env:GRW_PS_ROOT
$outFile = $env:GRW_PS_OUT
$targetName = "Tom Clancy's Ghost Recon Wildlands"

if ([string]::IsNullOrWhiteSpace($mode) -or [string]::IsNullOrWhiteSpace($root) -or [string]::IsNullOrWhiteSpace($outFile)) {
    Write-Host 'Interner Fehler: Suchparameter fehlen.'
    exit 21
}

try {
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $writer = New-Object System.IO.StreamWriter($outFile, $false, $utf8NoBom)
    $stack = New-Object 'System.Collections.Generic.Stack[string]'
    $stack.Push($root)
    $spinner = @('|','/','-','\')
    $spinIndex = 0
    [long]$checked = 0
    [long]$found = 0
    [long]$skipped = 0
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $refresh = [Diagnostics.Stopwatch]::StartNew()

    while ($stack.Count -gt 0) {
        $current = $stack.Pop()
        $checked++
        $matchedNamed = $false

        if ($mode -ieq 'Named') {
            $trimmed = $current.TrimEnd('\')
            $leaf = [IO.Path]::GetFileName($trimmed)
            if ($leaf -ieq $targetName) {
                $writer.WriteLine($trimmed)
                $writer.Flush()
                $found++
                $matchedNamed = $true
            }
        }
        elseif ($mode -ieq 'Exe') {
            if ([IO.File]::Exists([IO.Path]::Combine($current, 'GRW.exe'))) {
                $writer.WriteLine($current.TrimEnd('\'))
                $writer.Flush()
                $found++
            }
        }
        else {
            $writer.Close()
            Write-Host "Unbekannter Suchmodus: $mode"
            exit 22
        }

        # Wenn der exakt benannte Spielordner gefunden wurde, muss dessen
        # riesiger Inhalt fuer die Namenssuche nicht weiter durchsucht werden.
        if (-not $matchedNamed) {
            try {
                foreach ($dir in [IO.Directory]::EnumerateDirectories($current)) {
                    try {
                        $attr = [IO.File]::GetAttributes($dir)
                        if (($attr -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
                            $skipped++
                            continue
                        }

                        $name = [IO.Path]::GetFileName($dir.TrimEnd('\'))
                        if ($name -ieq '$Recycle.Bin' -or
                            $name -ieq 'System Volume Information' -or
                            $name -ieq 'Recovery') {
                            $skipped++
                            continue
                        }

                        $stack.Push($dir)
                    }
                    catch {
                        $skipped++
                    }
                }
            }
            catch {
                $skipped++
            }
        }

        if ($refresh.ElapsedMilliseconds -ge 200) {
            $display = $current
            if ($display.Length -gt 72) {
                $display = '...' + $display.Substring($display.Length - 69)
            }
            $s = $spinner[$spinIndex % $spinner.Count]
            $spinIndex++
            $msg = ('  [{0}] Ordner: {1:N0}  Treffer: {2:N0}  {3}' -f $s,$checked,$found,$display)
            Write-Host -NoNewline ("`r" + $msg.PadRight(118))
            $refresh.Restart()
        }
    }

    $writer.Close()
    $done = ('  [OK] Ordner geprueft: {0:N0}  Treffer: {1:N0}  Uebersprungen: {2:N0}  Zeit: {3:n1}s' -f $checked,$found,$skipped,$sw.Elapsed.TotalSeconds)
    Write-Host ("`r" + $done.PadRight(118))
    exit 0
}
catch {
    try { if ($writer) { $writer.Close() } } catch {}
    Write-Host ''
    Write-Host ('Suchfehler: ' + $_.Exception.Message)
    exit 23
}
#::PS-END

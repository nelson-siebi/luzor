@echo off
title LUZOR - Deblocage Pare-feu LAN (UDP 47777-47778)
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo Demande des droits Administrateur pour autoriser LUZOR sur le reseau local...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)
echo Suppression des anciennes regles LUZOR LAN...
netsh advfirewall firewall delete rule name="LUZOR LAN" >nul 2>&1
netsh advfirewall firewall delete rule name="LUZOR LAN App" >nul 2>&1
echo Ajout des regles Pare-feu Windows (UDP 47777-47778, Profils Prive + Public)...
netsh advfirewall firewall add rule name="LUZOR LAN" dir=in action=allow protocol=UDP localport=47777-47778 profile=any
netsh advfirewall firewall add rule name="LUZOR LAN" dir=out action=allow protocol=UDP localport=47777-47778 profile=any
if exist "%~dp0build\windows\LUZOR.exe" (
    netsh advfirewall firewall add rule name="LUZOR LAN App" dir=in action=allow program="%~dp0build\windows\LUZOR.exe" profile=any
)
if exist "%~dp0LUZOR.exe" (
    netsh advfirewall firewall add rule name="LUZOR LAN App" dir=in action=allow program="%~dp0LUZOR.exe" profile=any
)
echo.
echo [OK] Pare-feu Windows debloque pour LUZOR LAN !
echo Vous pouvez maintenant heberger et rejoindre un salon LAN entre 2 PC.
pause

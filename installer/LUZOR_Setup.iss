; LUZOR Official Windows Installer (Inno Setup 6)
; Installs LUZOR.exe, creates Desktop & Start Menu shortcuts, and automatically
; registers Windows Firewall LAN rules (UDP 47777-47778) just like Blur / Steam games.

[Setup]
AppId={{8E9D5C21-7A4F-4E91-B7F2-LUZOR2026001}
AppName=LUZOR — Nelsius Studio
AppVersion=1.2.0
AppPublisher=Nelsius Studio
AppPublisherURL=https://luzor.izyboost.site/
DefaultDirName={autopf}\Nelsius Studio\LUZOR
DefaultGroupName=LUZOR
OutputDir=..\build\windows
OutputBaseFilename=LUZOR_Setup
Compression=lzma2/fast
SolidCompression=yes
PrivilegesRequired=admin
WizardStyle=modern
SetupIconFile=..\assets\ui\luzor_icon.ico

[Languages]
Name: "french"; MessagesFile: "compiler:Languages\French.isl"

[Tasks]
Name: "desktopicon"; Description: "Créer un raccourci sur le Bureau"; GroupDescription: "Raccourcis :"

[Files]
Source: "..\build\windows\LUZOR.exe"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\LUZOR"; Filename: "{app}\LUZOR.exe"
Name: "{autodesktop}\LUZOR"; Filename: "{app}\LUZOR.exe"; Tasks: desktopicon

[Run]
Filename: "netsh"; Parameters: "advfirewall firewall delete rule name=""LUZOR LAN"""; Flags: runhidden
Filename: "netsh"; Parameters: "advfirewall firewall add rule name=""LUZOR LAN"" dir=in action=allow program=""{app}\LUZOR.exe"" protocol=UDP localport=47777-47778 profile=any"; Flags: runhidden
Filename: "{app}\LUZOR.exe"; Description: "Lancer LUZOR maintenant"; Flags: nowait postinstall skipifsilent

[UninstallRun]
Filename: "netsh"; Parameters: "advfirewall firewall delete rule name=""LUZOR LAN"""; Flags: runhidden

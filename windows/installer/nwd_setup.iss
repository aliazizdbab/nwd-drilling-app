#ifndef MyAppVersion
  #define MyAppVersion "2.1.3"
#endif

[Setup]
AppId={{B48C19A2-7D31-4E5F-92B4-71E0F81C4D99}
AppName=NWD Drilling Suite
AppVersion={#MyAppVersion}
AppPublisher=NWD Operations
DefaultDirName={autopf}\NWD Drilling Suite
DefaultGroupName=NWD Drilling Suite
OutputDir=output
OutputBaseFilename=NWD-Drilling-Windows-Setup
SetupIconFile=..\..\windows\runner\resources\app_icon.ico
Compression=lzma2
SolidCompression=yes
ArchitecturesInstallIn64BitMode=x64compatible
WizardStyle=modern

[Files]
Source: "..\..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\NWD Drilling Suite"; Filename: "{app}\nwd_drilling_app.exe"; IconFilename: "{app}\nwd_drilling_app.exe"
Name: "{autodesktop}\NWD Drilling Suite"; Filename: "{app}\nwd_drilling_app.exe"; IconFilename: "{app}\nwd_drilling_app.exe"

[Run]
Filename: "{app}\nwd_drilling_app.exe"; Description: "Launch NWD Drilling Suite"; Flags: nowait postinstall skipifsilent

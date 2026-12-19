#define V "1.1"
[Setup]
AppName=Nora's Key TikTok
AppVersion={#V}
AppPublisher=Nora's Build
DefaultDirName={autopf}\NorasKeyTikTok
DefaultGroupName=Nora's Key TikTok
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=..\salida
OutputBaseFilename=NorasKeyTikTok-Setup
Compression=lzma2
SolidCompression=yes
UninstallDisplayIcon={app}\NorasKeyTikTok.exe
DisableProgramGroupPage=yes
WizardStyle=modern
[Languages]
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"
[Tasks]
Name: "desktopicon"; Description: "Crear acceso directo en el escritorio"; Flags: checkedonce
[Files]
Source: "..\dist\NorasKeyTikTok.exe"; DestDir: "{app}"; Flags: ignoreversion
[Icons]
Name: "{autoprograms}\Nora's Key TikTok"; Filename: "{app}\NorasKeyTikTok.exe"
Name: "{autodesktop}\Nora's Key TikTok"; Filename: "{app}\NorasKeyTikTok.exe"; Tasks: desktopicon
[Run]
Filename: "{app}\NorasKeyTikTok.exe"; Description: "Abrir Nora's Key TikTok"; Flags: nowait postinstall skipifsilent

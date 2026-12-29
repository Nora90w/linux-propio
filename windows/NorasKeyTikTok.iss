#define V "1.3"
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
UninstallDisplayIcon={app}\noras-key.ico
SetupIconFile=..\dist\noras-key.ico
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
DisableProgramGroupPage=yes
WizardStyle=modern
UsedUserAreasWarning=no
[Languages]
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"
[Tasks]
Name: "desktopicon"; Description: "Crear acceso directo en el escritorio"; Flags: checkedonce
[Files]
; Python oficial (binarios firmados por la Python Software Foundation) + el programa en texto legible; sin .exe propio empaquetado
Source: "..\dist\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs
[InstallDelete]
Type: files; Name: "{app}\NorasKeyTikTok.exe"
[Icons]
Name: "{autoprograms}\Nora's Key TikTok"; Filename: "{app}\python\pythonw.exe"; Parameters: """{app}\NorasKeyTikTok.pyw"""; WorkingDir: "{app}"; IconFilename: "{app}\noras-key.ico"
Name: "{autodesktop}\Nora's Key TikTok"; Filename: "{app}\python\pythonw.exe"; Parameters: """{app}\NorasKeyTikTok.pyw"""; WorkingDir: "{app}"; IconFilename: "{app}\noras-key.ico"; Tasks: desktopicon
; Al desinstalar se borra la cuenta recordada de este PC
[UninstallDelete]
Type: filesandordirs; Name: "{app}\python"
Type: files; Name: "{userappdata}\NorasBuild\tiktok-sesion.bin"
Type: files; Name: "{userappdata}\NorasBuild\tiktok-estado.bin"
[Run]
Filename: "{app}\python\pythonw.exe"; Parameters: """{app}\NorasKeyTikTok.pyw"""; WorkingDir: "{app}"; Description: "Abrir Nora's Key TikTok"; Flags: nowait postinstall skipifsilent

#define AppName "UAC PartnerHub"
#define AppVersion "2.0.1"
#define AppPublisher "SPTIC"
#define AppExeName "uac_app.exe"
#define SourceDir "..\build\windows\x64\runner\Release"

[Setup]
AppId={{F3A1B2C3-D4E5-6789-ABCD-EF0123456789}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL=https://partnership.uac.bj
DefaultDirName={autopf}\UAC PartnerHub
DefaultGroupName={#AppName}
OutputDir=output
OutputBaseFilename=UAC-PartnerHub-Setup
SetupIconFile=..\windows\runner\resources\app_icon.ico
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=admin
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\{#AppExeName}
UninstallDisplayName={#AppName}
DisableProgramGroupPage=yes
ShowLanguageDialog=no
CloseApplications=yes
RestartApplications=no
CloseApplicationsFilter=*.exe

[Languages]
Name: "french"; MessagesFile: "compiler:Languages\French.isl"

[Tasks]
Name: "desktopicon"; Description: "Créer une icône sur le Bureau"; GroupDescription: "Icônes supplémentaires :"; Flags: checkedonce

[Files]
; Application principale et DLLs locales (inclut flutter_windows, plugins, et VC++ runtime msvcp140, vcruntime140, vcruntime140_1)
Source: "{#SourceDir}\{#AppExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\*.dll";         DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\data\*";        DestDir: "{app}\data"; Flags: ignoreversion recursesubdirs createallsubdirs

; Installeur officiel Microsoft Visual C++ 2015-2022 Redistributable (décompressé temporairement si manquant)
Source: "redist\vc_redist.x64.exe";   DestDir: "{tmp}"; Flags: deleteafterinstall; Check: not IsVCRedistInstalled

[Icons]
Name: "{group}\{#AppName}";           Filename: "{app}\{#AppExeName}"
Name: "{group}\Désinstaller {#AppName}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}";     Filename: "{app}\{#AppExeName}"; Tasks: desktopicon

[Run]
; Installation silencieuse du VC++ Redistributable si non détecté sur le système
Filename: "{tmp}\vc_redist.x64.exe"; Parameters: "/install /quiet /norestart"; StatusMsg: "Installation des composants système Microsoft Visual C++ requis..."; Flags: waituntilterminated; Check: not IsVCRedistInstalled

; Lancement de l'application
Filename: "{app}\{#AppExeName}"; Description: "Lancer {#AppName}"; Flags: nowait postinstall skipifsilent

[Code]
// Vérifie si le runtime Microsoft Visual C++ 2015-2022 (x64) est déjà installé sur le système
function IsVCRedistInstalled: Boolean;
var
  Installed: Cardinal;
begin
  Result := False;
  // Vérification de la clé 64-bit officielle de Microsoft
  if RegQueryDWordValue(HKLM64, 'SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64', 'Installed', Installed) then
  begin
    Result := (Installed = 1);
  end;
  // Fallback clé standard si 32-bit redirection
  if not Result then
  begin
    if RegQueryDWordValue(HKLM, 'SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64', 'Installed', Installed) then
    begin
      Result := (Installed = 1);
    end;
  end;
end;

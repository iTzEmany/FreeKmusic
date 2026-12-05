; Inno Setup script: per-user installer, no administrator rights.
; Built by .github/workflows/release.yml with:
;   iscc /DAppVersion=1.2.0 packaging\windows\freekmusic.iss
; Expects, next to the release build, the third-party tools in build\windows\tools\
; (yt-dlp.exe, ffmpeg.exe and their licence texts: see the workflow).
#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif

[Setup]
AppId={{EF5C9312-ED39-4531-983B-7B08205ECC81}
AppName=FreeKmusic
AppVersion={#AppVersion}
AppPublisher=FreeKmusic
DefaultDirName={localappdata}\Programs\FreeKmusic
DefaultGroupName=FreeKmusic
PrivilegesRequired=lowest
ChangesAssociations=yes
OutputDir=..\..\build
OutputBaseFilename=FreeKmusic-Setup-{#AppVersion}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayIcon={app}\freekmusic.exe
ArchitecturesInstallIn64BitMode=x64compatible

[Languages]
Name: "italian"; MessagesFile: "compiler:Languages\Italian.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "audioassoc"; Description: "{cm:AssocFileExtension,FreeKmusic,audio}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion
; yt-dlp (Unlicense) and ffmpeg (LGPL build) go next to freekmusic.exe, where the app looks first.
Source: "..\..\build\windows\tools\yt-dlp.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\build\windows\tools\ffmpeg.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\build\windows\tools\licenses\*"; DestDir: "{app}\licenses"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{group}\FreeKmusic"; Filename: "{app}\freekmusic.exe"
Name: "{autodesktop}\FreeKmusic"; Filename: "{app}\freekmusic.exe"; Tasks: desktopicon

; «Apri con» (F-601): the file path arrives as the first argument, read by main() into OpenFiles.
; Per-user keys; the extensions only list FreeKmusic in «Apri con», the default player is the user's choice.
[Registry]
Root: HKCU; Subkey: "Software\Classes\FreeKmusic.Audio"; ValueType: string; ValueData: "FreeKmusic"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\FreeKmusic.Audio\DefaultIcon"; ValueType: string; ValueData: "{app}\freekmusic.exe,0"
Root: HKCU; Subkey: "Software\Classes\FreeKmusic.Audio\shell\open\command"; ValueType: string; ValueData: """{app}\freekmusic.exe"" ""%1"""
Root: HKCU; Subkey: "Software\Classes\.mp3\OpenWithProgids"; ValueType: string; ValueName: "FreeKmusic.Audio"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.mp3"; ValueType: string; ValueData: "FreeKmusic.Audio"; Tasks: audioassoc; Flags: createvalueifdoesntexist
Root: HKCU; Subkey: "Software\Classes\.m4a\OpenWithProgids"; ValueType: string; ValueName: "FreeKmusic.Audio"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.m4a"; ValueType: string; ValueData: "FreeKmusic.Audio"; Tasks: audioassoc; Flags: createvalueifdoesntexist
Root: HKCU; Subkey: "Software\Classes\.flac\OpenWithProgids"; ValueType: string; ValueName: "FreeKmusic.Audio"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.flac"; ValueType: string; ValueData: "FreeKmusic.Audio"; Tasks: audioassoc; Flags: createvalueifdoesntexist
Root: HKCU; Subkey: "Software\Classes\.ogg\OpenWithProgids"; ValueType: string; ValueName: "FreeKmusic.Audio"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.ogg"; ValueType: string; ValueData: "FreeKmusic.Audio"; Tasks: audioassoc; Flags: createvalueifdoesntexist
Root: HKCU; Subkey: "Software\Classes\.opus\OpenWithProgids"; ValueType: string; ValueName: "FreeKmusic.Audio"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.opus"; ValueType: string; ValueData: "FreeKmusic.Audio"; Tasks: audioassoc; Flags: createvalueifdoesntexist
Root: HKCU; Subkey: "Software\Classes\.wav\OpenWithProgids"; ValueType: string; ValueName: "FreeKmusic.Audio"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.wav"; ValueType: string; ValueData: "FreeKmusic.Audio"; Tasks: audioassoc; Flags: createvalueifdoesntexist

[Run]
Filename: "{app}\freekmusic.exe"; Description: "{cm:LaunchProgram,FreeKmusic}"; Flags: nowait postinstall skipifsilent
Filename: "{app}\freekmusic.exe"; Flags: nowait runasoriginaluser; Check: WizardSilent

[Code]
// The user's data (library database, covers, downloads index) lives in
// %APPDATA% and is kept unless the user says otherwise.
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then
    if MsgBox('Eliminare anche i dati di FreeKmusic (libreria, playlist, copertine)?', mbConfirmation, MB_YESNO or MB_DEFBUTTON2) = IDYES then
      DelTree(ExpandConstant('{userappdata}\com.freekmusic\FreeKmusic'), True, True, True);
end;

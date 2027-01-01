; Crimson Windows Installer (Inno Setup 6.7+)
; Installs Crimson (GPU Terminal + AI Coding Agent) and crsh (Crimson Shell)
; into %LOCALAPPDATA%\Programs\Crimson (per-user, zero UAC) or C:\Program Files\Crimson (all users).

#ifndef MyAppVersion
  #define MyAppVersion "0.3.1"
#endif

#define MyAppName "Crimson"
#define MyAppPublisher "Crimson"
#define MyAppURL "https://velumix.github.io/crimson/"
#define MyAppRepoURL "https://github.com/velumix/crimson"
#define MyAppExeName "crimson.exe"
#define MyCliExeName "crimson-cli.exe"
#define MyShellExeName "crsh.exe"

[Setup]
AppId={{B4E7F2A1-8C3D-4E91-9A56-7D1F3C8E2B04}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppRepoURL}
AppUpdatesURL={#MyAppRepoURL}/releases
AppComments=Pure-Blood GPU terminal, AI coding agent, Blood Code Mode runtime, and crsh shell
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=auto
AllowNoIcons=yes
LicenseFile=..\LICENSE
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\dist
OutputBaseFilename=Crimson-Setup-{#MyAppVersion}-x64
SetupIconFile=assets\crimson.ico
UninstallDisplayIcon={app}\crimson.ico
UninstallDisplayName={#MyAppName}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern dynamic
WizardImageFile=assets\wizard-sidebar.bmp
WizardSmallImageFile=assets\wizard-small.bmp
WizardImageFileDynamicDark=assets\wizard-sidebar.bmp
WizardSmallImageFileDynamicDark=assets\wizard-small.bmp
ChangesEnvironment=yes
ChangesAssociations=yes
CloseApplications=yes
RestartApplications=no
VersionInfoVersion={#MyAppVersion}.0
VersionInfoCompany={#MyAppPublisher}
VersionInfoProductName={#MyAppName}
VersionInfoDescription={#MyAppName} Setup

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a &Desktop shortcut for Crimson"; GroupDescription: "Shortcuts:"
Name: "desktopcrsh"; Description: "Create a Desktop shortcut for Crimson &Shell (crsh)"; GroupDescription: "Shortcuts:"; Flags: unchecked
Name: "addtopath"; Description: "Add Crimson (&crimson and crsh) to PATH"; GroupDescription: "System integration:"
Name: "contextmenu"; Description: "Add ""Open &Crimson here"" to folder right-click menu"; GroupDescription: "System integration:"
Name: "bloodicon"; Description: "Register .&blood source file icon in Windows Explorer"; GroupDescription: "System integration:"

[Files]
Source: "..\{#MyAppExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\{#MyCliExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\{#MyShellExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\README.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "assets\crimson.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "assets\crsh.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "assets\blood-file.ico"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
; Start Menu shortcuts (both launch GUI crimson.exe with zero background console)
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{userdocs}"; IconFilename: "{app}\crimson.ico"; Comment: "Crimson GPU Terminal & AI Coding Agent"
Name: "{group}\Crimson Shell (crsh)"; Filename: "{app}\{#MyAppExeName}"; Parameters: "--shell-window"; WorkingDir: "{userdocs}"; IconFilename: "{app}\crsh.ico"; Comment: "Crimson Pure-Blood Shell"
Name: "{group}\Uninstall {#MyAppName}"; Filename: "{uninstallexe}"; IconFilename: "{app}\crimson.ico"

; Desktop shortcuts
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{userdocs}"; IconFilename: "{app}\crimson.ico"; Comment: "Crimson GPU Terminal & AI Coding Agent"; Tasks: desktopicon
Name: "{autodesktop}\Crimson Shell"; Filename: "{app}\{#MyAppExeName}"; Parameters: "--shell-window"; WorkingDir: "{userdocs}"; IconFilename: "{app}\crsh.ico"; Comment: "Crimson Pure-Blood Shell"; Tasks: desktopcrsh

[Registry]
; Register .blood file icon in Windows Explorer (HKA = HKCU for user install, HKLM for all-users install)
Root: HKA; Subkey: "Software\Classes\.blood"; ValueType: string; ValueName: ""; ValueData: "BloodSourceFile"; Flags: uninsdeletevalue; Tasks: bloodicon
Root: HKA; Subkey: "Software\Classes\.blood"; ValueType: string; ValueName: "PerceivedType"; ValueData: "text"; Flags: uninsdeletevalue; Tasks: bloodicon
Root: HKA; Subkey: "Software\Classes\.blood"; ValueType: string; ValueName: "Content Type"; ValueData: "text/plain"; Flags: uninsdeletevalue; Tasks: bloodicon
Root: HKA; Subkey: "Software\Classes\BloodSourceFile"; ValueType: string; ValueName: ""; ValueData: "Blood Source File"; Flags: uninsdeletekey; Tasks: bloodicon
Root: HKA; Subkey: "Software\Classes\BloodSourceFile\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: """{app}\blood-file.ico"",0"; Flags: uninsdeletekey; Tasks: bloodicon

; Explorer "Open Crimson here" folder context menu
Root: HKA; Subkey: "Software\Classes\Directory\Background\shell\OpenCrimsonHere"; ValueType: string; ValueName: ""; ValueData: "Open Crimson here"; Flags: uninsdeletekey; Tasks: contextmenu
Root: HKA; Subkey: "Software\Classes\Directory\Background\shell\OpenCrimsonHere"; ValueType: string; ValueName: "Icon"; ValueData: "{app}\crimson.ico"; Flags: uninsdeletekey; Tasks: contextmenu
Root: HKA; Subkey: "Software\Classes\Directory\Background\shell\OpenCrimsonHere\command"; ValueType: string; ValueName: ""; ValueData: """{app}\{#MyAppExeName}"" --workspace ""%V"""; Flags: uninsdeletekey; Tasks: contextmenu

Root: HKA; Subkey: "Software\Classes\Directory\shell\OpenCrimsonHere"; ValueType: string; ValueName: ""; ValueData: "Open Crimson here"; Flags: uninsdeletekey; Tasks: contextmenu
Root: HKA; Subkey: "Software\Classes\Directory\shell\OpenCrimsonHere"; ValueType: string; ValueName: "Icon"; ValueData: "{app}\crimson.ico"; Flags: uninsdeletekey; Tasks: contextmenu
Root: HKA; Subkey: "Software\Classes\Directory\shell\OpenCrimsonHere\command"; ValueType: string; ValueName: ""; ValueData: """{app}\{#MyAppExeName}"" --workspace ""%1"""; Flags: uninsdeletekey; Tasks: contextmenu

; App Paths registration so Win+R -> "crimson" or "crsh" works immediately
Root: HKA; Subkey: "Software\Microsoft\Windows\CurrentVersion\App Paths\{#MyAppExeName}"; ValueType: string; ValueName: ""; ValueData: "{app}\{#MyAppExeName}"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Microsoft\Windows\CurrentVersion\App Paths\{#MyAppExeName}"; ValueType: string; ValueName: "Path"; ValueData: "{app}"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Microsoft\Windows\CurrentVersion\App Paths\{#MyShellExeName}"; ValueType: string; ValueName: ""; ValueData: "{app}\{#MyShellExeName}"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Microsoft\Windows\CurrentVersion\App Paths\{#MyShellExeName}"; ValueType: string; ValueName: "Path"; ValueData: "{app}"; Flags: uninsdeletekey

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Launch {#MyAppName}"; Flags: nowait postinstall skipifsilent

[Code]
procedure GetEnvKey(var RootKey: Integer; var SubKey: String);
begin
  if IsAdminInstallMode then
  begin
    RootKey := HKEY_LOCAL_MACHINE;
    SubKey := 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment';
  end
  else
  begin
    RootKey := HKEY_CURRENT_USER;
    SubKey := 'Environment';
  end;
end;

function NormalizePathEntry(const S: String): String;
var
  R: String;
begin
  R := Trim(S);
  while (Length(R) > 3) and (R[Length(R)] = '\') do
    Delete(R, Length(R), 1);
  Result := Uppercase(R);
end;

procedure AddDirToPath(const Dir: String);
var
  RootKey: Integer;
  SubKey, Paths, Remaining, Entry, TargetNorm: String;
  P: Integer;
begin
  GetEnvKey(RootKey, SubKey);
  if not RegQueryStringValue(RootKey, SubKey, 'Path', Paths) then
    Paths := '';

  TargetNorm := NormalizePathEntry(Dir);
  Remaining := Paths;
  while Length(Remaining) > 0 do
  begin
    P := Pos(';', Remaining);
    if P > 0 then
    begin
      Entry := Copy(Remaining, 1, P - 1);
      Delete(Remaining, 1, P);
    end
    else
    begin
      Entry := Remaining;
      Remaining := '';
    end;
    if NormalizePathEntry(Entry) = TargetNorm then
      Exit;
  end;

  if (Length(Paths) > 0) and (Paths[Length(Paths)] <> ';') then
    Paths := Paths + ';';
  Paths := Paths + Dir;
  RegWriteExpandStringValue(RootKey, SubKey, 'Path', Paths);
end;

procedure RemoveDirFromPath(const Dir: String);
var
  RootKey: Integer;
  SubKey, Paths, Remaining, Entry, NewPaths, TargetNorm: String;
  P: Integer;
  Changed: Boolean;
begin
  GetEnvKey(RootKey, SubKey);
  if not RegQueryStringValue(RootKey, SubKey, 'Path', Paths) then
    Exit;

  TargetNorm := NormalizePathEntry(Dir);
  Remaining := Paths;
  NewPaths := '';
  Changed := False;

  while Length(Remaining) > 0 do
  begin
    P := Pos(';', Remaining);
    if P > 0 then
    begin
      Entry := Copy(Remaining, 1, P - 1);
      Delete(Remaining, 1, P);
    end
    else
    begin
      Entry := Remaining;
      Remaining := '';
    end;

    if NormalizePathEntry(Entry) = TargetNorm then
      Changed := True
    else if Length(Trim(Entry)) > 0 then
    begin
      if Length(NewPaths) > 0 then
        NewPaths := NewPaths + ';';
      NewPaths := NewPaths + Entry;
    end;
  end;

  if Changed then
    RegWriteExpandStringValue(RootKey, SubKey, 'Path', NewPaths);
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if (CurStep = ssPostInstall) and WizardIsTaskSelected('addtopath') then
    AddDirToPath(ExpandConstant('{app}'));
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then
    RemoveDirFromPath(ExpandConstant('{app}'));
end;

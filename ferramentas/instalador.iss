#ifndef MyAppVersion
  #define MyAppVersion "2026.12.17"
#endif

[Setup]
AppId={{7D29A61E-48C3-4F02-9B15-8E3A6C94D2F1}
AppName=CorePulse
AppVersion={#MyAppVersion}
AppVerName=CorePulse
AppPublisher=CorePulse
AppPublisherURL=https://github.com/kaykyoncode/corepulse
AppSupportURL=https://github.com/kaykyoncode/corepulse
AppUpdatesURL=https://github.com/kaykyoncode/corepulse/releases
DefaultDirName={autopf}\CorePulse
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
SetupIconFile=..\assets\icone.ico
UninstallDisplayIcon={app}\CorePulse.exe
UninstallDisplayName=CorePulse
OutputDir=..\dist
OutputBaseFilename=CorePulse-Instalador-Windows-x64
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes

[Languages]
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Tasks]
Name: "startup"; Description: "Iniciar o CorePulse com o Windows"; GroupDescription: "Opções adicionais:"
Name: "desktopicon"; Description: "Criar atalho na Área de Trabalho"; GroupDescription: "Opções adicionais:"; Flags: unchecked

[Files]
Source: "..\dist\CorePulse\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\CorePulse"; Filename: "{app}\CorePulse.exe"; WorkingDir: "{app}"; IconFilename: "{app}\assets\icone.ico"; Comment: "CorePulse (widget de recursos)"
Name: "{userstartup}\CorePulse"; Filename: "{app}\CorePulse.exe"; WorkingDir: "{app}"; IconFilename: "{app}\assets\icone.ico"; Comment: "CorePulse (widget de recursos)"; Tasks: startup
Name: "{autodesktop}\CorePulse"; Filename: "{app}\CorePulse.exe"; WorkingDir: "{app}"; IconFilename: "{app}\assets\icone.ico"; Comment: "CorePulse (widget de recursos)"; Tasks: desktopicon

[Run]
Filename: "{app}\CorePulse.exe"; Description: "Abrir o CorePulse agora"; Flags: nowait postinstall skipifsilent

[Code]
procedure CloseRunningCorePulse();
var
  ResultCode: Integer;
begin
  Exec('taskkill.exe', '/F /IM CorePulse.exe', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  Exec('powershell.exe', '-NoProfile -NonInteractive -WindowStyle Hidden -Command "Get-CimInstance Win32_Process -Filter ''Name=''''pythonw.exe'''''' -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match ''corepulse\.pyw'' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  Sleep(400);
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  CloseRunningCorePulse();
  Result := '';
end;

function InitializeUninstall(): Boolean;
begin
  CloseRunningCorePulse();
  Result := True;
end;

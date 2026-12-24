#define ProductName "Lemon串口监控"
#define ProductVersion "0.1.3"
#define ProductAppId "{F5B0783F-74F4-4058-90D1-5A4ACC4254A7}"
#define PayloadRoot "..\artifacts\phase1"

[Setup]
AppId={{F5B0783F-74F4-4058-90D1-5A4ACC4254A7}
AppName=Lemon串口监控
AppVersion={#ProductVersion}
AppVerName={#ProductName} {#ProductVersion}
AppPublisher=qingningmneg
AppPublisherURL=https://github.com/qingningmneg/LemonSerialMonitor
AppSupportURL=https://github.com/qingningmneg/LemonSerialMonitor/issues
AppUpdatesURL=https://github.com/qingningmneg/LemonSerialMonitor/releases
DefaultDirName={autopf}\Lemon串口监控
DisableDirPage=no
UsePreviousAppDir=yes
DefaultGroupName=Lemon串口监控
DisableProgramGroupPage=yes
PrivilegesRequired=admin
PrivilegesRequiredOverridesAllowed=
ArchitecturesAllowed=x64os
ArchitecturesInstallIn64BitMode=x64os
MinVersion=10.0.10240
LicenseFile=TEST_CERTIFICATE_AGREEMENT.zh-CN.txt
OutputDir=..\artifacts\installer
OutputBaseFilename=Lemon串口监控-安装程序-x64
; Inno reads both its EXE and DAT before requesting elevation. Keep them
; outside the admin-only state and the trees removed before a reboot.
UninstallFilesDir={commonpf64}\LemonSerialMonitor Uninstall
UninstallDisplayName=Lemon串口监控
UninstallDisplayIcon={app}\app\Lemon.SerialMonitor.exe
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
SetupLogging=yes
CloseApplications=yes
RestartApplications=no
ChangesEnvironment=no
ChangesAssociations=no
DisableWelcomePage=no
DisableReadyPage=no
DisableFinishedPage=no
AllowNoIcons=yes
VersionInfoVersion={#ProductVersion}.0
VersionInfoProductName=Lemon串口监控
VersionInfoProductVersion={#ProductVersion}
VersionInfoDescription=Lemon串口监控安装程序
VersionInfoCompany=qingningmneg
VersionInfoCopyright=Copyright (C) 2026 qingningmneg

[Languages]
Name: "chinesesimplified"; MessagesFile: "third-party\ChineseSimplified.isl"

[Tasks]
Name: "desktopicon"; Description: "创建桌面快捷方式"; GroupDescription: "附加快捷方式："; Flags: unchecked

[Files]
Source: "{#PayloadRoot}\app\*"; DestDir: "LemonPayload\app"; Flags: dontcopy noencryption recursesubdirs createallsubdirs
Source: "{#PayloadRoot}\service\*"; DestDir: "LemonPayload\service"; Flags: dontcopy noencryption recursesubdirs createallsubdirs
Source: "{#PayloadRoot}\ai\*"; DestDir: "LemonPayload\ai"; Flags: dontcopy noencryption recursesubdirs createallsubdirs
Source: "{#PayloadRoot}\helper\*"; DestDir: "LemonPayload\helper"; Flags: dontcopy noencryption recursesubdirs createallsubdirs
Source: "{#PayloadRoot}\driver\*"; DestDir: "LemonPayload\driver"; Flags: dontcopy noencryption recursesubdirs createallsubdirs
Source: "{#PayloadRoot}\scripts\*"; DestDir: "LemonPayload\scripts"; Flags: dontcopy noencryption recursesubdirs createallsubdirs
Source: "{#PayloadRoot}\docs\*"; DestDir: "LemonPayload\docs"; Flags: dontcopy noencryption recursesubdirs createallsubdirs
Source: "{#PayloadRoot}\examples\*"; DestDir: "LemonPayload\examples"; Flags: dontcopy noencryption recursesubdirs createallsubdirs
Source: "{#PayloadRoot}\manual\*"; DestDir: "LemonPayload\manual"; Flags: dontcopy noencryption recursesubdirs createallsubdirs
Source: "{#PayloadRoot}\README.md"; DestDir: "LemonPayload"; Flags: dontcopy noencryption
Source: "{#PayloadRoot}\README.en.md"; DestDir: "LemonPayload"; Flags: dontcopy noencryption
Source: "{#PayloadRoot}\LICENSE"; DestDir: "LemonPayload"; Flags: dontcopy noencryption
Source: "{#PayloadRoot}\SHA256SUMS.txt"; DestDir: "LemonPayload"; Flags: dontcopy noencryption

; These protected copies are tracked by Inno so its own final uninstall removes
; the bootstrap files after the PowerShell transaction has completed.
Source: "{#PayloadRoot}\helper\*"; DestDir: "{commonappdata}\LemonSerialMonitor\Installer\bin"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#PayloadRoot}\scripts\*"; DestDir: "{commonappdata}\LemonSerialMonitor\Installer\scripts"; Flags: ignoreversion recursesubdirs createallsubdirs

[Dirs]
Name: "{commonappdata}\LemonSerialMonitor\Installer\state\results"; Flags: uninsalwaysuninstall

[UninstallDelete]
Type: dirifempty; Name: "{commonappdata}\LemonSerialMonitor\Installer\bin"
Type: dirifempty; Name: "{commonappdata}\LemonSerialMonitor\Installer\scripts"
Type: dirifempty; Name: "{commonappdata}\LemonSerialMonitor\Installer"
Type: dirifempty; Name: "{commonappdata}\LemonSerialMonitor"

[Icons]
Name: "{commondesktop}\Lemon串口监控"; Filename: "{app}\app\Lemon.SerialMonitor.exe"; WorkingDir: "{app}\app"; Tasks: desktopicon; Check: ShouldCreateDesktopIcon
Name: "{commonprograms}\Lemon串口监控 完整操作手册"; Filename: "{app}\manual\Lemon串口监控-完整操作手册.pdf"; WorkingDir: "{app}\manual"; Check: ShouldCreateManualShortcut

[Code]
const
  InstallerRoot = '{commonappdata}\LemonSerialMonitor\Installer';
  TaskEnumHidden = 1;
  FirmwareTypeBios = 1;
  FirmwareTypeUefi = 2;

var
  EnvironmentPage: TWizardPage;
  EnvironmentSummary: TNewStaticText;
  EnvironmentReport: TNewMemo;
  PayloadExtracted: Boolean;
  SystemInstallCompleted: Boolean;
  SetupFullyCompleted: Boolean;
  RestartAfterInstall: Boolean;
  InstalledId: String;
  AuthorizedUserSid: String;
  InstallMode: String;
  UninstallId: String;
  ResumeUninstall: Boolean;
  UninstallTransactionStarted: Boolean;
  UninstallRestartRequired: Boolean;

procedure ExitProcess(uExitCode: Integer);
  external 'ExitProcess@kernel32.dll stdcall';

function GetFirmwareType(var Firmware: Cardinal): Integer;
  external 'GetFirmwareType@kernel32.dll stdcall';

function QuoteArgument(const Value: String): String;
begin
  Result := '"' + Value + '"';
end;

function PowerShellPath: String;
begin
  Result := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
end;

function CheckSecureBoot(var Detail: String): Boolean;
var
  State, Firmware: Cardinal;
begin
  Result := False;
  Detail := '安全启动：无法确认状态，请打开系统信息核对。';
  if RegQueryDWordValue(HKLM64,
    'SYSTEM\CurrentControlSet\Control\SecureBoot\State',
    'UEFISecureBootEnabled', State) then
  begin
    Result := State = 0;
    if Result then
      Detail := '安全启动：已关闭。'
    else if State = 1 then
      Detail := '安全启动：已开启，Windows 无法加载本地测试签名的驱动。';
    Exit;
  end;

  { A missing registry value alone does not mean Secure Boot is off. }
  if GetFirmwareType(Firmware) <> 0 then
  begin
    if Firmware = FirmwareTypeBios then
    begin
      Result := True;
      Detail := '安全启动：传统 BIOS 不支持此功能。';
    end
    else if Firmware = FirmwareTypeUefi then
      Detail := '安全启动：未能读取 UEFI 状态，请打开系统信息核对。';
  end;
end;

procedure AddEnvironmentResult(var Details: String; var Passed: Boolean;
  OK: Boolean; const Description: String);
begin
  if Details <> '' then
    Details := Details + #13#10#13#10;
  if OK then
    Details := Details + '【通过】'
  else
  begin
    Passed := False;
    Details := Details + '【未通过】';
  end;
  Details := Details + Description;
end;

function CheckInstallEnvironment(var Details: String): Boolean;
var
  Version: TWindowsVersion;
  Detail: String;
  BootOK, WindowsOK, Passed: Boolean;
begin
  Details := '';
  Passed := True;
  BootOK := CheckSecureBoot(Detail);
  AddEnvironmentResult(Details, Passed, BootOK, Detail);

  GetWindowsVersionEx(Version);
  WindowsOK := (Version.Major > 10) or
    ((Version.Major = 10) and (Version.Build >= 10240));
  Detail := 'Windows 版本：' + GetWindowsVersionString;
  if not WindowsOK then
    Detail := Detail + '，至少需要 Windows 10（构建 10240）。';
  AddEnvironmentResult(Details, Passed, WindowsOK, Detail);

  if IsX64OS then
    Detail := '系统架构：原生 x64。'
  else
    Detail := '系统架构：驱动需要原生 x64，不支持 ARM64 或 x86。';
  AddEnvironmentResult(Details, Passed, IsX64OS, Detail);

  if IsAdmin then
    Detail := '管理员权限：已获得。'
  else
    Detail := '管理员权限：请以管理员身份重新运行安装程序。';
  AddEnvironmentResult(Details, Passed, IsAdmin, Detail);

  if FileExists(PowerShellPath) then
    AddEnvironmentResult(Details, Passed, True, 'Windows PowerShell：已找到。')
  else
    AddEnvironmentResult(Details, Passed, False, '缺少文件：' + PowerShellPath);
  Result := Passed;
end;

function RefreshEnvironment: Boolean;
var
  Details: String;
begin
  Result := CheckInstallEnvironment(Details);
  EnvironmentReport.Lines.Text := Details;
  if Result then
    EnvironmentSummary.Caption := '基本检查通过，可以继续安装。'
  else
    EnvironmentSummary.Caption := '暂时无法安装，请查看未通过的项目。';
  WizardForm.NextButton.Enabled := Result;
end;

procedure RecheckClick(Sender: TObject);
begin
  RefreshEnvironment;
end;

procedure SystemInfoClick(Sender: TObject);
var
  ResultCode: Integer;
begin
  if not ExecAsOriginalUser(ExpandConstant('{sys}\msinfo32.exe'), '',
    ExpandConstant('{sys}'), SW_SHOWNORMAL, ewNoWait, ResultCode) then
    MsgBox('无法打开系统信息。' + SysErrorMessage(ResultCode), mbError, MB_OK);
end;

procedure EnvironmentHelpClick(Sender: TObject);
begin
  MsgBox(
    '安全启动' + #13#10 +
    '在“系统信息”的“系统摘要”中查看“安全启动状态”。若已开启或无法确认，' +
    '请保留当前安全设置并取消安装。当前驱动只有本地测试签名，' +
    '若后续发布经微软签名的驱动，请使用该版本。' + #13#10#13#10 +
    '不建议为安装驱动降低安全设置。固件变更可能触发 BitLocker 恢复，' +
    '请妥善保管恢复密钥。企业设备请联系管理员。' + #13#10#13#10 +
    '其他项目' + #13#10 +
    '请使用受支持的原生 x64 系统，以管理员身份运行安装程序。' +
    '若缺少 Windows PowerShell，请联系管理员修复系统组件。' + #13#10#13#10 +
    '处理后点击“重新检测”。本页不会修改系统设置或重启电脑。',
    mbInformation, MB_OK);
end;

procedure AddEnvironmentButton(Index: Integer; const Title: String;
  Handler: TNotifyEvent);
var
  Button: TNewButton;
  Gap, ButtonWidth, ButtonHeight: Integer;
begin
  Gap := ScaleX(8);
  ButtonWidth := (EnvironmentPage.SurfaceWidth - 2 * Gap) div 3;
  ButtonHeight := WizardForm.NextButton.Height;
  Button := TNewButton.Create(EnvironmentPage);
  Button.Parent := EnvironmentPage.Surface;
  Button.SetBounds(Index * (ButtonWidth + Gap),
    EnvironmentPage.SurfaceHeight - ButtonHeight, ButtonWidth, ButtonHeight);
  Button.Anchors := [akLeft, akBottom];
  Button.Caption := Title;
  Button.OnClick := Handler;
end;

procedure InitializeWizard;
var
  ReportTop: Integer;
begin
  if WizardSilent then
    Exit;
  EnvironmentPage := CreateCustomPage(wpLicense, '安装环境检查',
    '检查驱动所需的系统条件。本页只读取信息，不会修改安全设置。');
  EnvironmentSummary := TNewStaticText.Create(EnvironmentPage);
  EnvironmentSummary.Parent := EnvironmentPage.Surface;
  EnvironmentSummary.AutoSize := False;
  EnvironmentSummary.Font.Style := [fsBold];
  EnvironmentSummary.SetBounds(0, 0, EnvironmentPage.SurfaceWidth,
    WizardForm.NextButton.Height);
  EnvironmentSummary.Anchors := [akLeft, akTop, akRight];

  ReportTop := EnvironmentSummary.Height + ScaleY(4);
  EnvironmentReport := TNewMemo.Create(EnvironmentPage);
  EnvironmentReport.Parent := EnvironmentPage.Surface;
  EnvironmentReport.SetBounds(0, ReportTop, EnvironmentPage.SurfaceWidth,
    EnvironmentPage.SurfaceHeight - ReportTop - WizardForm.NextButton.Height - ScaleY(12));
  EnvironmentReport.Anchors := [akLeft, akTop, akRight, akBottom];
  EnvironmentReport.ReadOnly := True;
  EnvironmentReport.WordWrap := True;
  EnvironmentReport.ScrollBars := ssVertical;

  AddEnvironmentButton(0, '重新检测', @RecheckClick);
  AddEnvironmentButton(1, '打开系统信息', @SystemInfoClick);
  AddEnvironmentButton(2, '查看处理方法', @EnvironmentHelpClick);
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if WizardSilent then
    Exit;
  if CurPageID = EnvironmentPage.ID then
    RefreshEnvironment;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if WizardSilent then
    Exit;
  if CurPageID = EnvironmentPage.ID then
    Result := RefreshEnvironment;
end;

function PayloadPath: String;
begin
  Result := ExpandConstant('{tmp}\LemonPayload');
end;

function ProtectedInstallerPath(const RelativePath: String): String;
begin
  Result := ExpandConstant(InstallerRoot + '\' + RelativePath);
end;

function LoadTextFile(const FileName: String; var Value: String): Boolean;
var
  Bytes: AnsiString;
begin
  Result := LoadStringFromFile(FileName, Bytes);
  if Result then
    Value := Utf8Decode(Bytes)
  else
    Value := '';
end;

function IsJsonSpace(Value: Char): Boolean;
begin
  Result := (Value = ' ') or (Value = #9) or
    (Value = #10) or (Value = #13);
end;

function JsonStringValue(const Json, PropertyName: String): String;
var
  KeyText: String;
  KeyPosition: Integer;
  Cursor: Integer;
  Decoded: String;
begin
  Result := '';
  KeyText := '"' + PropertyName + '"';
  KeyPosition := Pos(KeyText, Json);
  if KeyPosition = 0 then
    Exit;

  Cursor := KeyPosition + Length(KeyText);
  while (Cursor <= Length(Json)) and IsJsonSpace(Json[Cursor]) do
    Cursor := Cursor + 1;
  if (Cursor > Length(Json)) or (Json[Cursor] <> ':') then
    Exit;
  Cursor := Cursor + 1;
  while (Cursor <= Length(Json)) and IsJsonSpace(Json[Cursor]) do
    Cursor := Cursor + 1;
  if (Cursor > Length(Json)) or (Json[Cursor] <> '"') then
    Exit;
  Cursor := Cursor + 1;
  Decoded := '';
  while Cursor <= Length(Json) do
  begin
    if Json[Cursor] = '"' then
    begin
      Result := Decoded;
      Exit;
    end;
    if Json[Cursor] = '\' then
    begin
      Cursor := Cursor + 1;
      if Cursor > Length(Json) then
        Exit;
      case Json[Cursor] of
        '"', '\', '/': Decoded := Decoded + Json[Cursor];
        'r': Decoded := Decoded + #13;
        'n': Decoded := Decoded + #10;
        't': Decoded := Decoded + #9;
      else
        Decoded := Decoded + '\' + Json[Cursor];
      end;
    end
    else
      Decoded := Decoded + Json[Cursor];
    Cursor := Cursor + 1;
  end;
end;

function IsCanonicalUserSid(const Value: String): Boolean;
var
  Index: Integer;
begin
  Result := False;
  if Pos('S-1-5-21-', Value) <> 1 then
    Exit;
  if Length(Value) < 20 then
    Exit;
  for Index := 10 to Length(Value) do
    if not (((Value[Index] >= '0') and (Value[Index] <= '9')) or
      (Value[Index] = '-')) then
      Exit;
  Result := True;
end;

function ExecutePowerShellFile(const ScriptPath, Arguments: String;
  var ResultCode: Integer): Boolean;
var
  Parameters: String;
begin
  Parameters := '-NoLogo -NoProfile -NonInteractive ' +
    '-ExecutionPolicy Bypass -File ' + QuoteArgument(ScriptPath);
  if Arguments <> '' then
    Parameters := Parameters + ' ' + Arguments;
  Log('Executing protected PowerShell file entrypoint: ' + ScriptPath);
  Result := Exec(PowerShellPath, Parameters, '', SW_HIDE,
    ewWaitUntilTerminated, ResultCode);
end;

function ResolveAuthorizedUser(var ErrorText: String): Boolean;
var
  ResultCode: Integer;
  SidPath: String;
  ResolverPath: String;
  Arguments: String;
begin
  Result := False;
  ErrorText := '';
  SidPath := ExpandConstant('{tmp}\lemon-authorized-user.sid');
  ResolverPath := PayloadPath + '\scripts\Resolve-LemonInteractiveUserSid.ps1';
  Arguments := '-AccountName ' + QuoteArgument(GetUserNameString) +
    ' -ResultPath ' + QuoteArgument(SidPath);
  if not ExecutePowerShellFile(ResolverPath, Arguments, ResultCode) then
  begin
    ErrorText := '无法启动 Windows 用户身份检查。错误代码：' +
      IntToStr(ResultCode);
    Exit;
  end;
  if ResultCode <> 0 then
  begin
    ErrorText := '无法确定要授权使用本机 AI 接口的 Windows 用户。';
    Exit;
  end;
  if not LoadTextFile(SidPath, AuthorizedUserSid) then
  begin
    ErrorText := 'Windows 用户身份检查没有生成结果。';
    Exit;
  end;
  AuthorizedUserSid := Trim(AuthorizedUserSid);
  if not IsCanonicalUserSid(AuthorizedUserSid) then
  begin
    ErrorText := 'Windows 用户身份检查返回了无效的 SID。';
    Exit;
  end;
  Result := True;
end;

function DetectInstallMode: String;
var
  LegacyMarkerPath: String;
  ProtectedStatePath: String;
begin
  ProtectedStatePath := ExpandConstant(
    '{commonappdata}\LemonSerialMonitor\Installer\state\install-state.v1.json');
  LegacyMarkerPath := ExpandConstant(
    '{autopf}\CommMonitor\.commmonitor-install.json');
  if FileExists(ProtectedStatePath) then
    Result := 'Fresh'
  else if FileExists(LegacyMarkerPath) then
    Result := 'Migrate'
  else
    Result := 'Fresh';
end;

function RunInstallTransaction(var NeedsRestart: Boolean;
  var ErrorText: String): Boolean;
var
  ResultCode: Integer;
  ResultPath: String;
  ResultJson: String;
  TransactionMessage: String;
  ScriptPath: String;
  Arguments: String;
begin
  Result := False;
  ErrorText := '';
  ResultPath := ExpandConstant('{tmp}\lemon-install-result.json');
  ScriptPath := PayloadPath + '\scripts\Install-CommMonitor.ps1';
  InstallMode := DetectInstallMode;
  Arguments := '-PackageRoot ' + QuoteArgument(PayloadPath) +
    ' -AppRoot ' + QuoteArgument(WizardDirValue) +
    ' -AuthorizedUserSid ' + QuoteArgument(AuthorizedUserSid) +
    ' -ResultPath ' + QuoteArgument(ResultPath) +
    ' -Mode ' + InstallMode + ' -AcceptTestCertificate';

  if FileExists(ResultPath) and (not DeleteFile(ResultPath)) then
  begin
    ErrorText := '无法清理上一次安装事务的结果文件。请关闭安装程序后重试。';
    Exit;
  end;

  if not ExecutePowerShellFile(ScriptPath, Arguments, ResultCode) then
  begin
    ErrorText := '无法启动安装事务。错误代码：' + IntToStr(ResultCode);
    Exit;
  end;
  if not LoadTextFile(ResultPath, ResultJson) then
  begin
    if (ResultCode <> 0) and (ResultCode <> 3010) then
      ErrorText := '底层安装事务失败。请查看安装日志后重试。'
    else
      ErrorText := '安装事务没有生成可验证的结果文件。';
    Exit;
  end;
  if (ResultCode <> 0) and (ResultCode <> 3010) then
  begin
    TransactionMessage := JsonStringValue(ResultJson, 'Message');
    if TransactionMessage = 'Secure Boot is enabled and blocks this local test-signed driver.' then
      ErrorText := '此电脑已开启安全启动。当前驱动只有本地测试签名，Windows 无法加载该驱动。' + #13#10 +
        '不建议更改安全设置。若后续发布经微软签名的驱动，请使用该版本安装。'
    else if TransactionMessage <> '' then
      ErrorText := '底层安装事务失败：' + TransactionMessage
    else
      ErrorText := '底层安装事务失败。请查看安装日志后重试。';
    Exit;
  end;

  SystemInstallCompleted := True;
  InstalledId := JsonStringValue(ResultJson, 'InstallId');
  if InstalledId = '' then
  begin
    ErrorText := '安装事务结果缺少安装标识。';
    Exit;
  end;

  RestartAfterInstall := ResultCode = 3010;
  NeedsRestart := RestartAfterInstall;
  Result := True;
end;

function UninstallDirectoryOverlapsApp(const AppDir: String): Boolean;
var
  AppPath, UninstallPath: String;
begin
  AppPath := AddBackslash(ExpandFileName(AppDir));
  UninstallPath := AddBackslash(ExpandFileName(
    ExpandConstant('{#SetupSetting("UninstallFilesDir")}')));
  Result := (CompareText(Copy(AppPath, 1, Length(UninstallPath)), UninstallPath) = 0) or
    (CompareText(Copy(UninstallPath, 1, Length(AppPath)), AppPath) = 0);
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  ExtractedCount: Integer;
  ErrorText: String;
begin
  Result := '';
  NeedsRestart := False;
  try
    if not CheckInstallEnvironment(ErrorText) then
    begin
      Result := '安装环境检查未通过。' + #13#10 + ErrorText;
      Exit;
    end;
    if UninstallDirectoryOverlapsApp(WizardDirValue) then
    begin
      Result := '安装位置与卸载程序目录重叠。请返回并选择其他安装位置。';
      Exit;
    end;
    if not PayloadExtracted then
    begin
      ExtractedCount := ExtractTemporaryFiles('LemonPayload\*');
      if ExtractedCount < 1 then
      begin
        Result := '安装包载荷为空，无法继续。';
        Exit;
      end;
      PayloadExtracted := True;
    end;

    if not ResolveAuthorizedUser(ErrorText) then
    begin
      Result := ErrorText;
      Exit;
    end;
    if not RunInstallTransaction(NeedsRestart, ErrorText) then
    begin
      Result := ErrorText;
      Exit;
    end;
  except
    Result := '准备安装时发生错误：' + GetExceptionMessage;
  end;
end;

function NeedRestart: Boolean;
begin
  Result := RestartAfterInstall;
end;

function ShouldCreateDesktopIcon: Boolean;
begin
  Result := FileExists(ExpandConstant('{app}\app\Lemon.SerialMonitor.exe'));
end;

function ShouldCreateManualShortcut: Boolean;
begin
  Result := FileExists(ExpandConstant(
    '{app}\manual\Lemon串口监控-完整操作手册.pdf'));
end;

function UpdateReadyMemo(Space, NewLine, MemoUserInfoInfo, MemoDirInfo,
  MemoTypeInfo, MemoComponentsInfo, MemoGroupInfo, MemoTasksInfo: String): String;
begin
  Result := MemoDirInfo + NewLine + NewLine +
    '授权用户：' + GetUserNameString + NewLine +
    '安装模式：' + DetectInstallMode + NewLine +
    '驱动签名：安装本地测试证书，并在需要时启用 TESTSIGNING' +
    NewLine + NewLine + MemoTasksInfo;
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssDone then
    SetupFullyCompleted := True;
end;

procedure RollBackSystemInstall;
var
  ResultCode: Integer;
  ScriptPath: String;
  ResultPath: String;
  Arguments: String;
begin
  if (not SystemInstallCompleted) or (InstalledId = '') then
    Exit;
  ScriptPath := PayloadPath + '\scripts\Uninstall-CommMonitor.ps1';
  ResultPath := ExpandConstant('{tmp}\lemon-install-rollback.json');
  Arguments := '-InstallId ' + QuoteArgument(InstalledId) +
    ' -ResultPath ' + QuoteArgument(ResultPath);
  if not ExecutePowerShellFile(ScriptPath, Arguments, ResultCode) then
    Log('Unable to start setup rollback, error ' + IntToStr(ResultCode))
  else
    Log('Setup rollback returned ' + IntToStr(ResultCode));
end;

procedure DeinitializeSetup;
begin
  if SystemInstallCompleted and (not SetupFullyCompleted) then
    RollBackSystemInstall;
end;

function CommandLineValue(const Name: String): String;
var
  Index: Integer;
  Prefix: String;
begin
  Result := '';
  Prefix := '/' + Name + '=';
  for Index := 1 to ParamCount do
    if CompareText(Copy(ParamStr(Index), 1, Length(Prefix)), Prefix) = 0 then
    begin
      Result := Copy(ParamStr(Index), Length(Prefix) + 1,
        Length(ParamStr(Index)) - Length(Prefix));
      Exit;
    end;
end;

function LoadProtectedInstallId(var Value: String): Boolean;
var
  StateJson: String;
begin
  Result := LoadTextFile(
    ProtectedInstallerPath('state\install-state.v1.json'), StateJson);
  if Result then
  begin
    Value := JsonStringValue(StateJson, 'InstallId');
    Result := Value <> '';
  end;
end;

function UninstallTaskName: String;
begin
  Result := 'LemonSerialMonitor\Finalize-' + UninstallId;
end;

function ScheduleUninstallContinuation: Boolean;
var
  ResultCode: Integer;
  TaskAction: String;
  Parameters: String;
begin
  TaskAction := '\"' + ExpandConstant('{uninstallexe}') + '\" ' +
    '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /resume=' + UninstallId;
  Parameters := '/Create /TN ' + QuoteArgument(UninstallTaskName) +
    ' /SC ONSTART /RU SYSTEM /RL HIGHEST /TR ' +
    QuoteArgument(TaskAction) + ' /F';
  Result := Exec(ExpandConstant('{sys}\schtasks.exe'), Parameters, '',
    SW_HIDE, ewWaitUntilTerminated, ResultCode) and (ResultCode = 0);
end;

procedure DeleteUninstallContinuation;
var
  ResultCode: Integer;
  Parameters: String;
begin
  Parameters := '/Delete /TN ' + QuoteArgument(UninstallTaskName) + ' /F';
  if Exec(ExpandConstant('{sys}\schtasks.exe'), Parameters, '', SW_HIDE,
    ewWaitUntilTerminated, ResultCode) then
    Log('Continuation task delete returned ' + IntToStr(ResultCode));
end;

function DeleteEmptyUninstallTaskFolder: Boolean;
var
  TaskService: Variant;
  RootFolder: Variant;
  RootFolders: Variant;
  ProductFolder: Variant;
  FolderTasks: Variant;
  FolderChildren: Variant;
  Index: Integer;
begin
  Result := False;
  try
    TaskService := CreateOleObject('Schedule.Service');
    TaskService.Connect;
    RootFolder := TaskService.GetFolder('\');
    RootFolders := RootFolder.GetFolders(0);
    for Index := 1 to RootFolders.Count do
    begin
      ProductFolder := RootFolders.Item(Index);
      if CompareText(ProductFolder.Name, 'LemonSerialMonitor') = 0 then
      begin
        FolderTasks := ProductFolder.GetTasks(TaskEnumHidden);
        FolderChildren := ProductFolder.GetFolders(0);
        if (FolderTasks.Count = 0) and (FolderChildren.Count = 0) then
        begin
          RootFolder.DeleteFolder('LemonSerialMonitor', 0);
          Result := True;
        end
        else
          Log('The uninstall task folder is not empty and was preserved.');
        Exit;
      end;
    end;
    Result := True;
  except
    Log('Unable to verify the empty uninstall task folder: ' +
      GetExceptionMessage);
  end;
end;

function InitializeUninstall: Boolean;
var
  ResumeId: String;
begin
  Result := False;
  if not LoadProtectedInstallId(UninstallId) then
  begin
    Log('Protected installation record missing or unreadable. Uninstall stopped.');
    if not UninstallSilent then
      MsgBox('受保护的安装记录不存在或无法读取，卸载已停止。',
        mbError, MB_OK);
    Exit;
  end;

  ResumeId := CommandLineValue('resume');
  ResumeUninstall := ResumeId <> '';
  if ResumeUninstall then
  begin
    if CompareText(ResumeId, UninstallId) <> 0 then
      Exit;
    Result := True;
    Exit;
  end;

  Result := MsgBox(
    '警告：完整卸载会永久删除 Lemon串口监控 的全部会话数据、' +
    '导出文件、设置、日志和 AI 状态，同时删除本软件的服务、驱动和证书。' +
    Chr(13) + Chr(10) + Chr(13) + Chr(10) +
    '该操作不可恢复。确定继续吗？',
    mbError, MB_YESNO) = IDYES;
end;

procedure DeleteFinalProtectedState(const ResultPath: String);
var
  CompletionPath: String;
begin
  CompletionPath := ProtectedInstallerPath(
    'state\results\' + UninstallId + '.completion.v1.json');
  DeleteFile(ResultPath);
  DeleteFile(CompletionPath);
  DeleteFile(ProtectedInstallerPath('state\uninstall-work.v1.json'));
  DeleteFile(ProtectedInstallerPath('state\install-state.v1.json'));
  RemoveDir(ProtectedInstallerPath('state\results'));
  RemoveDir(ProtectedInstallerPath('state'));
end;

function UninstallFailureText(const ResultJson, ResultPath: String): String;
var
  Detail: String;
begin
  Result := '卸载尚未完成。';
  Detail := JsonStringValue(ResultJson, 'Message');
  if Detail <> '' then
    Result := Result + #13#10 + Detail;
  Result := Result + #13#10 + '请保留安装目录。若文件被占用，请关闭相关程序后重试。' + #13#10 +
    '管理员可查看详细记录：' + #13#10 + ResultPath;
end;

procedure RunUninstallTransaction;
var
  ResultCode: Integer;
  ResultPath: String;
  ResultJson: String;
  ResultStatus: String;
  ScriptPath: String;
  Arguments: String;
begin
  ResultPath := ProtectedInstallerPath(
    'state\results\' + UninstallId + '.inno-uninstall.v1.json');
  ScriptPath := ProtectedInstallerPath('scripts\Uninstall-CommMonitor.ps1');
  Arguments := '-InstallId ' + QuoteArgument(UninstallId) +
    ' -ResultPath ' + QuoteArgument(ResultPath);
  if ResumeUninstall then
    Arguments := Arguments + ' -Resume';

  if FileExists(ResultPath) and (not DeleteFile(ResultPath)) then
    RaiseException('无法清理上一次卸载结果，请检查文件是否被占用。');
  if not ExecutePowerShellFile(ScriptPath, Arguments, ResultCode) then
    RaiseException('无法启动完整卸载事务。错误代码：' +
      IntToStr(ResultCode));

  if not LoadTextFile(ResultPath, ResultJson) then
    RaiseException('完整卸载事务没有生成可验证的结果文件。');
  ResultStatus := JsonStringValue(ResultJson, 'Status');

  if ResultCode = 3010 then
  begin
    if ResultStatus <> 'PendingReboot' then
      RaiseException('卸载退出状态与结果文件不一致。');
    UninstallRestartRequired := True;
    if not ScheduleUninstallContinuation then
      RaiseException('卸载需要重启，但无法创建安全的重启续办任务。');
    if not UninstallSilent then
      MsgBox('Windows 正在完成驱动或设备栈的安全清理。请重新启动计算机，卸载会自动继续。',
        mbInformation, MB_OK);
    ExitProcess(3010);
  end;
  if ResultCode <> 0 then
    RaiseException(UninstallFailureText(ResultJson, ResultPath));
  if ResultStatus <> 'Completed' then
    RaiseException('卸载完成状态与结果文件不一致。');

  DeleteUninstallContinuation;
  if not DeleteEmptyUninstallTaskFolder then
    RaiseException(
      'Unable to remove the empty uninstall continuation task folder safely.');
  DeleteFinalProtectedState(ResultPath);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if (CurUninstallStep = usUninstall) and
    (not UninstallTransactionStarted) then
  begin
    UninstallTransactionStarted := True;
    RunUninstallTransaction;
  end;
end;

function UninstallNeedRestart: Boolean;
begin
  Result := UninstallRestartRequired;
end;

; TWIND · Inno Setup script for the Windows installer.
; Build with tools\build_installer.ps1 (stages build\payload, then calls ISCC.exe).
; Output: ..\releases\TWIND-Setup-0.1.0+9.exe

#define AppName "TWIND"
#define AppVersion "0.1.0"
#define AppBuild "10"
#define AppExe "TwindPhoneInstall.exe"

[Setup]
AppId={{7C3B1E7A-2F6D-4B9A-9E54-0D7C0B8B4E11}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion} (build {#AppBuild})
AppPublisher=TWIND
AppComments=Установщик TWIND для Android-телефона: установка по USB или сохранение APK.
VersionInfoVersion=0.1.0.10
VersionInfoCompany=TWIND
VersionInfoDescription=TWIND setup — Больше, чем дорога.
VersionInfoProductName=TWIND
VersionInfoProductVersion=0.1.0.9
DefaultDirName={localappdata}\Programs\TWIND
DefaultGroupName=TWIND
DisableProgramGroupPage=yes
DisableDirPage=auto
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
MinVersion=10.0.17763
OutputDir=build\out
OutputBaseFilename=TWIND-Setup-0.1.0+10
SetupIconFile=..\assets\branding\app_icon.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName} {#AppVersion}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no
SetupLogging=yes
ShowLanguageDialog=no

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"

[Tasks]
Name: "desktopicon"; Description: "Создать значок «TWIND — установить на телефон» на рабочем столе"; GroupDescription: "Дополнительно:"; Flags: checkedonce

[Files]
Source: "..\releases\twind-v0.1.0+9-release.apk"; DestDir: "{app}"; DestName: "twind.apk"; Flags: ignoreversion
Source: "build\payload\{#AppExe}"; DestDir: "{app}"; Flags: ignoreversion
Source: "build\payload\adb.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "build\payload\AdbWinApi.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "build\payload\AdbWinUsbApi.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\releases\README.md"; DestDir: "{app}"; DestName: "README.md"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\TWIND\TWIND — установить на телефон"; Filename: "{app}\{#AppExe}"; Comment: "Установить TWIND на подключённый Android-телефон по USB"
Name: "{autoprograms}\TWIND\Удалить TWIND"; Filename: "{uninstallexe}"
Name: "{userdesktop}\TWIND — установить на телефон"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon; Comment: "Установить TWIND на подключённый Android-телефон по USB"

[Run]
Filename: "{app}\{#AppExe}"; Description: "Открыть установку TWIND на телефон"; Flags: nowait postinstall skipifsilent

[UninstallRun]
Filename: "{app}\adb.exe"; Parameters: "kill-server"; Flags: runhidden; RunOnceId: "StopAdbServer"

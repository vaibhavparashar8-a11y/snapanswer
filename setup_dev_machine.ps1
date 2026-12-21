<#
.SYNOPSIS
  One-time setup of a Windows laptop for SnapAnswer development.
  Installs: Git, JDK 17 (Temurin), Node.js 22, Flutter (pinned), Android SDK
  command-line tools + platform 37, and the Firebase CLI.

.NOTES
  Run in PowerShell (not as admin is fine; winget may prompt for elevation):
    Set-ExecutionPolicy -Scope Process Bypass; .\setup_dev_machine.ps1
  Safe to re-run: every step skips what is already installed.
#>
$ErrorActionPreference = 'Stop'

$FlutterVersion = '3.50.3'          # keep in sync with .github/workflows/build.yml
$AndroidPlatform = 'android-37.0'   # Android 17, newest stable API level
$BuildTools = '37.0.0'
$CmdlineTools = 'commandlinetools-win-17093898_latest.zip'
$SdkRoot = Join-Path $env:LOCALAPPDATA 'Android\Sdk'
$FlutterRoot = Join-Path $env:USERPROFILE 'dev\flutter'

function Step($msg) { Write-Host "==> $msg" -ForegroundColor Cyan }
function Has($cmd) { [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }

function Add-UserPath($dir) {
  $current = [Environment]::GetEnvironmentVariable('Path', 'User')
  if (($current -split ';') -notcontains $dir) {
    [Environment]::SetEnvironmentVariable('Path', "$current;$dir", 'User')
  }
  if (($env:Path -split ';') -notcontains $dir) { $env:Path = "$env:Path;$dir" }
}

Step 'Git, JDK 17, Node.js 22 (winget)'
if (-not (Has git))  { winget install --id Git.Git -e --accept-source-agreements --accept-package-agreements }
if (-not (Has java)) { winget install --id EclipseAdoptium.Temurin.17.JDK -e --accept-source-agreements --accept-package-agreements }
if (-not (Has node)) { winget install --id OpenJS.NodeJS.22 -e --accept-source-agreements --accept-package-agreements }

Step "Flutter $FlutterVersion"
if (-not (Test-Path (Join-Path $FlutterRoot 'bin\flutter.bat'))) {
  New-Item -ItemType Directory -Force -Path (Split-Path $FlutterRoot) | Out-Null
  $zip = Join-Path $env:TEMP 'flutter.zip'
  Invoke-WebRequest "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_$FlutterVersion-stable.zip" -OutFile $zip
  Expand-Archive $zip -DestinationPath (Split-Path $FlutterRoot) -Force
  Remove-Item $zip
}
Add-UserPath (Join-Path $FlutterRoot 'bin')

Step 'Android SDK command-line tools'
$sdkManager = Join-Path $SdkRoot 'cmdline-tools\latest\bin\sdkmanager.bat'
if (-not (Test-Path $sdkManager)) {
  New-Item -ItemType Directory -Force -Path (Join-Path $SdkRoot 'cmdline-tools') | Out-Null
  $zip = Join-Path $env:TEMP 'cmdline-tools.zip'
  Invoke-WebRequest "https://dl.google.com/android/repository/$CmdlineTools" -OutFile $zip
  Expand-Archive $zip -DestinationPath (Join-Path $SdkRoot 'cmdline-tools') -Force
  Rename-Item (Join-Path $SdkRoot 'cmdline-tools\cmdline-tools') 'latest'
  Remove-Item $zip
}
[Environment]::SetEnvironmentVariable('ANDROID_HOME', $SdkRoot, 'User')
$env:ANDROID_HOME = $SdkRoot
Add-UserPath (Join-Path $SdkRoot 'platform-tools')
("y`n" * 10) | & $sdkManager --licenses | Out-Null
& $sdkManager 'platform-tools' "platforms;$AndroidPlatform" "build-tools;$BuildTools"

Step 'Firebase CLI'
if (-not (Has firebase)) { npm install -g firebase-tools }

Step 'Flutter config + project packages'
flutter config --android-sdk $SdkRoot --no-analytics | Out-Null
flutter pub get
Push-Location functions; npm ci; Pop-Location

Step 'Done. flutter doctor:'
flutter doctor

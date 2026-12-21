<#
.SYNOPSIS
  Builds the signed release APK on Windows. Runs analyze + all tests first and
  aborts on any failure.

.NOTES
  Needs android\key.properties and the keystore it points to (never committed),
  and android\app\google-services.json. Output:
    build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
#>
$ErrorActionPreference = 'Stop'

function Run($what, [scriptblock]$cmd) {
  Write-Host "==> $what" -ForegroundColor Cyan
  & $cmd
  if ($LASTEXITCODE -ne 0) { Write-Host "FAILED: $what" -ForegroundColor Red; exit $LASTEXITCODE }
}

if (-not (Test-Path 'android\key.properties')) {
  Write-Host 'android\key.properties missing: the APK would be signed with debug keys. Aborting.' -ForegroundColor Red
  exit 1
}

Run 'flutter pub get'  { flutter pub get }
Run 'flutter analyze'  { flutter analyze }
Run 'flutter test'     { flutter test }
Run 'functions tests'  { Push-Location functions; npm ci; node --test; $code = $LASTEXITCODE; Pop-Location; $global:LASTEXITCODE = $code }
Run 'build APK (arm64)' { flutter build apk --release --split-per-abi --target-platform android-arm64 }

$apk = 'build\app\outputs\flutter-apk\app-arm64-v8a-release.apk'
Write-Host "APK ready: $apk" -ForegroundColor Green

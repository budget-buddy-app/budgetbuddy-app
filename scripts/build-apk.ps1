# BudgetBuddy - APK Build Script
# Usage:
#   Debug:   npm run build:apk
#   Release: npm run build:apk:release

param(
    [ValidateSet("debug","release")]
    [string]$BuildType = "debug"
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path $PSScriptRoot -Parent
Set-Location $ProjectRoot

function Write-Step($n, $msg) { Write-Host "`n[$n] $msg" -ForegroundColor Yellow }
function Write-OK($msg)        { Write-Host "    OK  $msg" -ForegroundColor Green }
function Write-Fail($msg)      { Write-Host "    ERR $msg" -ForegroundColor Red; exit 1 }

Write-Host "`n============================================" -ForegroundColor Cyan
Write-Host "  BudgetBuddy - Android APK Build ($BuildType)" -ForegroundColor Cyan
Write-Host "============================================`n" -ForegroundColor Cyan

# â”€â”€â”€ 1. CONFIGURE JAVA & ANDROID â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
Write-Step "1/5" "Configuring environment..."

# Detect JAVA_HOME (Android Studio bundled JBR preferred)
if (-not $env:JAVA_HOME) {
    $candidates = @(
        "C:\Program Files\Android\Android Studio\jbr",
        "C:\Program Files\Java\jdk-17",
        "C:\Program Files\Eclipse Adoptium\jdk-17.0.11.9-hotspot"
    )
    foreach ($c in $candidates) {
        if (Test-Path "$c\bin\java.exe") { $env:JAVA_HOME = $c; break }
    }
}
if (-not $env:JAVA_HOME) { Write-Fail "Java not found. Install JDK 17+ or Android Studio." }
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
Write-OK "JAVA_HOME = $env:JAVA_HOME"

# Detect ANDROID_HOME
if (-not $env:ANDROID_HOME) {
    $candidates = @(
        "$env:LOCALAPPDATA\Android\Sdk",
        "C:\Android\sdk",
        "$env:USERPROFILE\AppData\Local\Android\Sdk"
    )
    foreach ($c in $candidates) {
        if (Test-Path $c) { $env:ANDROID_HOME = $c; $env:ANDROID_SDK_ROOT = $c; break }
    }
}
if (-not $env:ANDROID_HOME) { Write-Fail "Android SDK not found. Run: npm run setup:android" }
Write-OK "ANDROID_HOME = $env:ANDROID_HOME"

# Write local.properties for Gradle
"sdk.dir=$($env:ANDROID_HOME -replace '\\','/')" | Set-Content "$ProjectRoot\android\local.properties" -Encoding UTF8

# â”€â”€â”€ 2. VITE BUILD â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
Write-Step "2/5" "Building web app with Vite..."
& npm run build
if ($LASTEXITCODE -ne 0) { Write-Fail "Vite build failed." }
Write-OK "Web app built to dist/"

# â”€â”€â”€ 3. CAPACITOR SYNC â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
Write-Step "3/5" "Syncing with Capacitor..."
& npx cap sync android
if ($LASTEXITCODE -ne 0) { Write-Fail "Capacitor sync failed." }
Write-OK "Capacitor synced."

# â”€â”€â”€ 4. GRADLE BUILD â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
Write-Step "4/5" "Building $BuildType APK with Gradle..."
Set-Location "$ProjectRoot\android"
$gradleTask = if ($BuildType -eq "release") { "assembleRelease" } else { "assembleDebug" }

if ($BuildType -eq "release") {
    # Passwords come from env vars only - never hardcode them here
    if (-not $env:KEYSTORE_FILE) { $ksFile = "$ProjectRoot\android\budgetbuddy.keystore" } else { $ksFile = $env:KEYSTORE_FILE }
    if (-not $env:KEYSTORE_PASSWORD) { Set-Location $ProjectRoot; Write-Fail "Set KEYSTORE_PASSWORD before a release build." } else { $ksPass = $env:KEYSTORE_PASSWORD }
    if (-not $env:KEYSTORE_ALIAS) { $ksAlias = "budgetbuddy" } else { $ksAlias = $env:KEYSTORE_ALIAS }
    if (-not $env:KEYSTORE_KEY_PASSWORD) { $keyPass = $ksPass } else { $keyPass = $env:KEYSTORE_KEY_PASSWORD }
    & .\gradlew.bat $gradleTask --no-daemon `
        "-Pandroid.injected.signing.store.file=$($ksFile -replace '\\','/')" `
        "-Pandroid.injected.signing.store.password=$ksPass" `
        "-Pandroid.injected.signing.key.alias=$ksAlias" `
        "-Pandroid.injected.signing.key.password=$keyPass"
} else {
    & .\gradlew.bat $gradleTask --no-daemon
}

if ($LASTEXITCODE -ne 0) { Set-Location $ProjectRoot; Write-Fail "Gradle build failed." }
Set-Location $ProjectRoot

# â”€â”€â”€ 5. SHOW RESULT â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
Write-Step "5/5" "Locating APK..."
$apkDir  = "android\app\build\outputs\apk\$BuildType"
$apkFile = Get-ChildItem "$ProjectRoot\$apkDir" -Filter "*.apk" -ErrorAction SilentlyContinue | Select-Object -First 1

if ($apkFile) {
    Write-Host "`n============================================" -ForegroundColor Green
    Write-Host "  BUILD SUCCESSFUL!" -ForegroundColor Green
    Write-Host "============================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "  APK Path : $($apkFile.FullName)" -ForegroundColor White
    Write-Host "  APK Size : $([math]::Round($apkFile.Length/1MB,2)) MB" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  Transfer to phone and install:" -ForegroundColor Yellow
    Write-Host "  adb install `"$($apkFile.FullName)`"" -ForegroundColor White
    Write-Host ""
} else {
    Write-Fail "APK not found after build."
}


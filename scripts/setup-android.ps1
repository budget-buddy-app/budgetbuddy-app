# BudgetBuddy - Android Development Environment Setup
# Installs: JDK 17 (Temurin), Android SDK Command-line Tools
# Run as: powershell -ExecutionPolicy Bypass -File ./scripts/setup-android.ps1

param(
    [string]$InstallDir = "C:\Android"
)

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "  BudgetBuddy - Android Setup Script" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

$ErrorActionPreference = "Stop"

function Write-Step($msg) { Write-Host "[STEP] $msg" -ForegroundColor Yellow }
function Write-OK($msg)   { Write-Host "[OK]   $msg" -ForegroundColor Green }
function Write-Info($msg) { Write-Host "[INFO] $msg" -ForegroundColor Cyan }

# ─── 1. CHECK JAVA ───────────────────────────────────────────────────────────
Write-Step "Checking Java installation..."
$javaOk = $false
try {
    $jv = & java -version 2>&1 | Select-String "version"
    if ($jv) { Write-OK "Java found: $jv"; $javaOk = $true }
} catch {}

if (-not $javaOk) {
    Write-Step "Java not found. Downloading JDK 17 (Temurin)..."
    $jdkUrl = "https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.11%2B9/OpenJDK17U-jdk_x64_windows_hotspot_17.0.11_9.msi"
    $jdkMsi = "$env:TEMP\jdk17.msi"
    Write-Info "Downloading JDK 17 from adoptium.net..."
    Invoke-WebRequest -Uri $jdkUrl -OutFile $jdkMsi -UseBasicParsing
    Write-Step "Installing JDK 17 (this may take 2-3 minutes)..."
    Start-Process msiexec.exe -ArgumentList "/i `"$jdkMsi`" /quiet /norestart ADDLOCAL=FeatureMain,FeatureEnvironment,FeatureJarFileRunWith,FeatureJavaHome" -Wait
    Remove-Item $jdkMsi -Force
    Write-OK "JDK 17 installed."

    # Refresh environment
    $env:JAVA_HOME = (Get-ItemProperty "HKLM:\SOFTWARE\Eclipse Adoptium\JDK\17*\hotspot\MSI" -ErrorAction SilentlyContinue)?.Path
    if (-not $env:JAVA_HOME) {
        $env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-17.0.11.9-hotspot"
    }
    $env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
}

# ─── 2. ANDROID SDK ──────────────────────────────────────────────────────────
Write-Step "Setting up Android SDK..."
$sdkRoot = "$InstallDir\sdk"
New-Item -ItemType Directory -Force $sdkRoot | Out-Null

$cmdlineToolsDir = "$sdkRoot\cmdline-tools\latest"
if (-not (Test-Path "$cmdlineToolsDir\bin\sdkmanager.bat")) {
    Write-Step "Downloading Android Command-line Tools..."
    $clToolsUrl = "https://dl.google.com/android/repository/commandlinetools-win-11076708_latest.zip"
    $clToolsZip = "$env:TEMP\cmdline-tools.zip"
    Invoke-WebRequest -Uri $clToolsUrl -OutFile $clToolsZip -UseBasicParsing
    Write-Step "Extracting Android SDK tools..."
    $extractDir = "$env:TEMP\android-tools"
    if (Test-Path $extractDir) { Remove-Item $extractDir -Recurse -Force }
    Expand-Archive -Path $clToolsZip -DestinationPath $extractDir
    # SDK manager extracts to cmdline-tools/bin
    New-Item -ItemType Directory -Force "$sdkRoot\cmdline-tools" | Out-Null
    Move-Item "$extractDir\cmdline-tools" "$cmdlineToolsDir"
    Remove-Item $clToolsZip, $extractDir -Recurse -Force -ErrorAction SilentlyContinue
    Write-OK "Android command-line tools extracted."
}

# ─── 3. SET ENV VARS ─────────────────────────────────────────────────────────
Write-Step "Configuring environment variables..."
$env:ANDROID_HOME = $sdkRoot
$env:ANDROID_SDK_ROOT = $sdkRoot
$env:PATH = "$sdkRoot\cmdline-tools\latest\bin;$sdkRoot\platform-tools;$sdkRoot\build-tools\34.0.0;$env:PATH"

[System.Environment]::SetEnvironmentVariable("ANDROID_HOME", $sdkRoot, "User")
[System.Environment]::SetEnvironmentVariable("ANDROID_SDK_ROOT", $sdkRoot, "User")
$currentPath = [System.Environment]::GetEnvironmentVariable("PATH", "User")
if ($currentPath -notlike "*$sdkRoot*") {
    [System.Environment]::SetEnvironmentVariable("PATH", "$sdkRoot\cmdline-tools\latest\bin;$sdkRoot\platform-tools;$currentPath", "User")
}
Write-OK "ANDROID_HOME = $sdkRoot"

# ─── 4. ACCEPT LICENSES & INSTALL SDK PACKAGES ───────────────────────────────
Write-Step "Accepting Android SDK licenses and installing packages..."
Write-Info "This may take 5-10 minutes on first run..."

$sdkmanager = "$cmdlineToolsDir\bin\sdkmanager.bat"
"yes" | & $sdkmanager --sdk_root=$sdkRoot --licenses 2>&1 | Out-Null

$packages = @(
    "platform-tools",
    "platforms;android-34",
    "build-tools;34.0.0"
)
foreach ($pkg in $packages) {
    Write-Info "Installing: $pkg"
    "yes" | & $sdkmanager --sdk_root=$sdkRoot $pkg 2>&1 | Select-String -NotMatch "Downloading|Unzipping|\[=" | Write-Host
}
Write-OK "Android SDK packages installed."

# ─── 5. WRITE local.properties for Gradle ────────────────────────────────────
Write-Step "Writing android/local.properties..."
$localPropsPath = Join-Path $PSScriptRoot "..\android\local.properties"
if (Test-Path (Split-Path $localPropsPath)) {
    "sdk.dir=$($sdkRoot -replace '\\','/')" | Set-Content $localPropsPath -Encoding UTF8
    Write-OK "local.properties written."
}

# ─── 6. SUMMARY ──────────────────────────────────────────────────────────────
Write-Host "`n========================================" -ForegroundColor Green
Write-Host "  Setup Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "JAVA_HOME   : $env:JAVA_HOME" -ForegroundColor Cyan
Write-Host "ANDROID_HOME: $env:ANDROID_HOME" -ForegroundColor Cyan
Write-Host ""
Write-Host "NEXT STEPS:" -ForegroundColor Yellow
Write-Host "  1. Restart your terminal to reload PATH" -ForegroundColor White
Write-Host "  2. Run: npm run build:apk" -ForegroundColor White
Write-Host ""

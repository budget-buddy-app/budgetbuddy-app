# BudgetBuddy - Generate Release Keystore
# Run ONCE to create a signing keystore for release APK
# Keep the keystore file and passwords SAFE - never commit to git!

param(
    [string]$Alias      = "budgetbuddy",
    [string]$StorePass  = "",
    [string]$KeyPass    = "",
    [string]$Dname      = "CN=BudgetBuddy, OU=Dev, O=IndusUniversity, L=Karachi, S=Sindh, C=PK"
)

$KeystorePath = Join-Path (Split-Path $PSScriptRoot -Parent) "android\budgetbuddy.keystore"

if (-not $StorePass) {
    $sp = Read-Host "Enter keystore password (min 6 chars)" -AsSecureString
    $StorePass = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sp))
}
if (-not $KeyPass) { $KeyPass = $StorePass }

try {
    $keytool = & keytool -version 2>&1
} catch {
    Write-Host "keytool not found. Make sure JDK is installed and in PATH." -ForegroundColor Red
    exit 1
}

Write-Host "Generating keystore at: $KeystorePath" -ForegroundColor Yellow
& keytool -genkeypair `
    -v `
    -keystore $KeystorePath `
    -alias $Alias `
    -keyalg RSA `
    -keysize 2048 `
    -validity 10000 `
    -storepass $StorePass `
    -keypass $KeyPass `
    -dname $Dname

if ($LASTEXITCODE -eq 0) {
    Write-Host "`nKeystore generated successfully!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Set these environment variables for release builds:" -ForegroundColor Yellow
    Write-Host '  $env:KEYSTORE_PASSWORD    = "<your-store-password>"'
    Write-Host '  $env:KEYSTORE_ALIAS       = "budgetbuddy"'
    Write-Host '  $env:KEYSTORE_KEY_PASSWORD = "<your-key-password>"'
    Write-Host ""
    Write-Host "For GitHub Actions, add them as repository Secrets." -ForegroundColor Cyan
    Write-Host "NEVER commit budgetbuddy.keystore or passwords to git!" -ForegroundColor Red
} else {
    Write-Host "Keystore generation failed." -ForegroundColor Red
}

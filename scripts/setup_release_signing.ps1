param([switch]$BuildAfterSetup)

$ErrorActionPreference = 'Stop'
$projectRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$signingDirectory = Join-Path $env:USERPROFILE 'outflow-signing'
$keystorePath = Join-Path $signingDirectory 'outflow-release.jks'
$propertiesPath = Join-Path $projectRoot 'android/key.properties'
$fingerprintPath = Join-Path $signingDirectory 'release-certificate.txt'
if ((Test-Path -LiteralPath $keystorePath) -or (Test-Path -LiteralPath $propertiesPath)) {
    throw 'Existing signing files found. They were preserved. Do not replace a release key used for installed apps.'
}
$keytoolCommand = (Get-Command keytool -ErrorAction Stop).Source

function ConvertTo-PropertiesValue([string]$Value) {
    return (($Value.ToCharArray() | ForEach-Object { '\u{0:x4}' -f [int]$_ }) -join '')
}

$password = $null
$confirmation = $null
$firstPointer = [IntPtr]::Zero
$secondPointer = [IntPtr]::Zero
try {
    Write-Host 'Outflow private release signing setup' -ForegroundColor Cyan
    Write-Host 'Choose a strong password (at least 12 characters). Keep it in your password manager.'
    Write-Host 'Your input stays in this local prompt; do not send it in chat.'
    $securePassword = Read-Host 'Keystore password' -AsSecureString
    $secureConfirmation = Read-Host 'Repeat password' -AsSecureString
    $firstPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
    $secondPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureConfirmation)
    $password = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($firstPointer)
    $confirmation = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($secondPointer)
    if ($password.Length -lt 12) { throw 'Password must contain at least 12 characters. Run setup again.' }
    if (-not [string]::Equals($password, $confirmation, [StringComparison]::Ordinal)) {
        throw 'Passwords differ. No key was generated. Run setup again.'
    }
    New-Item -ItemType Directory -Path $signingDirectory -Force | Out-Null
    $env:OUTFLOW_SIGNING_PASSWORD = $password
    & $keytoolCommand -genkeypair -noprompt -keystore $keystorePath -alias outflow -keyalg RSA -keysize 2048 -validity 10000 -storepass:env OUTFLOW_SIGNING_PASSWORD -keypass:env OUTFLOW_SIGNING_PASSWORD -dname 'CN=Outflow Personal Release'
    if ($LASTEXITCODE -ne 0) { throw 'Key generation failed. Review keytool output; no properties were written.' }
    $properties = @(
        'storeFile=' + $keystorePath.Replace('\', '/')
        'storePassword=' + (ConvertTo-PropertiesValue $password)
        'keyAlias=outflow'
        'keyPassword=' + (ConvertTo-PropertiesValue $password)
    )
    [IO.File]::WriteAllLines($propertiesPath, [string[]]$properties, [Text.UTF8Encoding]::new($false))
    & $keytoolCommand -list -v -keystore $keystorePath -alias outflow -storepass:env OUTFLOW_SIGNING_PASSWORD | Tee-Object -FilePath $fingerprintPath
    if ($LASTEXITCODE -ne 0) { throw 'Certificate inspection failed; signing files were retained.' }
    Write-Host "Signing files created. Public certificate details: $fingerprintPath" -ForegroundColor Green
    Write-Host 'Register the SHA-1 above in your Google Android OAuth client with package com.dhanush.outflow.'
    Write-Host 'Back up your keystore and password securely. Do not commit or share key.properties.'
} finally {
    Remove-Item Env:OUTFLOW_SIGNING_PASSWORD -ErrorAction SilentlyContinue
    if ($firstPointer -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($firstPointer) }
    if ($secondPointer -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($secondPointer) }
    if ($null -ne $securePassword) { $securePassword.Dispose() }
    if ($null -ne $secureConfirmation) { $secureConfirmation.Dispose() }
    $password = $null
    $confirmation = $null
    $properties = $null
}
if ($BuildAfterSetup) {
    Write-Host 'Starting the compact ARM64 release build...' -ForegroundColor Cyan
    & (Join-Path $PSScriptRoot 'build_compact_apk.ps1')
}

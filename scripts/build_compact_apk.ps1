param(
    [ValidateSet('android-arm64', 'android-arm', 'android-x64')]
    [string]$TargetPlatform = 'android-arm64'
)

$ErrorActionPreference = 'Stop'
$projectRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$signingFile = Join-Path $projectRoot 'android/key.properties'
$configFile = Join-Path $projectRoot 'config/production.json'
if (-not (Test-Path -LiteralPath $signingFile -PathType Leaf)) {
    throw 'Private release signing is not configured. Follow docs/RELEASE_GUIDE.md. No build was started.'
}
if (-not (Test-Path -LiteralPath $configFile -PathType Leaf)) {
    throw 'Create config/production.json with the three public client values. See docs/RELEASE_GUIDE.md.'
}
$versionLine = Get-Content -LiteralPath (Join-Path $projectRoot 'pubspec.yaml') | Where-Object { $_ -match '^version:\s+' } | Select-Object -First 1
$releaseVersion = ($versionLine -replace '^version:\s+', '').Trim()
if ($releaseVersion -notmatch '^\d+\.\d+\.\d+\+\d+$') { throw 'Invalid release version in pubspec.yaml.' }
$symbolDirectory = "artifacts/symbols/$releaseVersion"
Push-Location $projectRoot
try {
    & flutter build apk --release --split-per-abi "--target-platform=$TargetPlatform" --dart-define-from-file=config/production.json "--split-debug-info=$symbolDirectory"
    if ($LASTEXITCODE -ne 0) { throw 'Compact release build failed. Review the Flutter error above.' }
    $abi = switch ($TargetPlatform) {
        'android-arm64' { 'arm64-v8a' }
        'android-arm' { 'armeabi-v7a' }
        'android-x64' { 'x86_64' }
    }
    $apkPath = Join-Path $projectRoot "build/app/outputs/flutter-apk/app-$abi-release.apk"
    if (-not (Test-Path -LiteralPath $apkPath -PathType Leaf)) { throw 'Expected APK was not generated.' }
    $apkFile = Get-Item -LiteralPath $apkPath
    Write-Output ("APK: {0} ({1:N1} MiB)" -f $apkFile.FullName, ($apkFile.Length / 1MB))
    Write-Output "Release symbols: $symbolDirectory"
} finally {
    Pop-Location
}

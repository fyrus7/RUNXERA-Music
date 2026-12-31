param([string]$SdkBin="", [string]$KeyPath="")
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
if (-not $SdkBin) {
    $cfg = Join-Path $env:APPDATA 'Garmin\ConnectIQ\current-sdk.cfg'
    if (Test-Path -LiteralPath $cfg) {
        $SdkBin = Join-Path ((Get-Content -LiteralPath $cfg -Raw).Trim()) 'bin'
    } else {
        $cmd = Get-Command monkeyc.bat -ErrorAction SilentlyContinue
        if ($cmd) { $SdkBin = Split-Path $cmd.Source }
    }
}
if (-not $SdkBin) { throw 'Install Connect IQ SDK Manager and activate an SDK with Forerunner 265, or provide -SdkBin.' }
$compiler = Join-Path $SdkBin 'monkeyc.bat'
if (-not (Test-Path -LiteralPath $compiler)) {throw 'Pass the full SDK bin folder using -SdkBin.'}
if (-not (Get-Command java.exe -ErrorAction SilentlyContinue)) {throw 'Install a JDK and add java.exe to PATH.'}
if (-not $KeyPath) {
    $keyFolder = Join-Path $env:LOCALAPPDATA 'RunxeraMusic'
    New-Item -Force -ItemType Directory -Path $keyFolder | Out-Null
    $KeyPath = Join-Path $keyFolder 'rxlink.der'
    if (-not (Test-Path -LiteralPath $KeyPath)) {
        $params = [System.Security.Cryptography.CngKeyCreationParameters]::new()
        $params.ExportPolicy = [System.Security.Cryptography.CngExportPolicies]::AllowPlaintextExport -bor [System.Security.Cryptography.CngExportPolicies]::AllowExport
        $params.Parameters.Add([System.Security.Cryptography.CngProperty]::new("Length",[BitConverter]::GetBytes([int]4096),[System.Security.Cryptography.CngPropertyOptions]::None))
        $key = [System.Security.Cryptography.CngKey]::Create([System.Security.Cryptography.CngAlgorithm]::Rsa,$null,$params)
        try {
            $bytes = $key.Export([System.Security.Cryptography.CngKeyBlobFormat]::Pkcs8PrivateBlob)
            [System.IO.File]::WriteAllBytes($KeyPath, $bytes)
        } finally { $key.Dispose() }
        Write-Host "Private signing key saved outside the repository. Back it up privately: $KeyPath"
    }
}
if (-not (Test-Path -LiteralPath $KeyPath)) { throw 'Signing key not found.' }
New-Item -ItemType Directory -Force -Path bin | Out-Null
& $compiler -d fr265 -f monkey.jungle -y $KeyPath -l 1 -r -o bin\RXLINK.PRG
if ($LASTEXITCODE -ne 0) { throw 'Build failed. Check that Forerunner 265 (fr265) is installed in SDK Manager.' }
Write-Host "Copy $PSScriptRoot\bin\RXLINK.PRG to GARMIN\APPS on the FR265."

param([string]$Godot = "godot")
$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$engine = (Get-Command $Godot -CommandType Application | Select-Object -First 1).Source
$base = Join-Path ([IO.Path]::GetTempPath()) ("breakwater-crash-recovery-" + [guid]::NewGuid().ToString("N"))
$profile = Join-Path $base "profile"
New-Item -ItemType Directory -Path $profile -ErrorAction Stop | Out-Null
$prior = $env:APPDATA
$priorLocal = $env:LOCALAPPDATA
$priorGuard = $env:BREAKWATER_CRASH_PROFILE
$child = $null
try {
    $env:APPDATA = $profile
    $env:LOCALAPPDATA = Join-Path $base "local"
    $env:BREAKWATER_CRASH_PROFILE = $profile
    & $engine --headless --path $root --import *> (Join-Path $base "import.log")
    if ($LASTEXITCODE -ne 0) { throw "Isolated import failed." }
    $godotArgs = @("--headless","--path",$root,"--fixed-fps","60","--script","res://tests/inlet/test_process_recovery.gd","--","--isolated-crash-recovery")
    $argsText = ($godotArgs | ForEach-Object { '"' + $_ + '"' }) -join " "
    $child = Start-Process -FilePath $engine -ArgumentList ($argsText + " --write-and-wait") -PassThru -WindowStyle Hidden -RedirectStandardOutput (Join-Path $base "writer.log") -RedirectStandardError (Join-Path $base "writer.err")
    $ready = $null
    for ($i=0; $i -lt 160; $i++) {
        if ($child.HasExited) { throw "Disposable writer exited before its checkpoint." }
        $ready = Get-ChildItem -LiteralPath $profile -Recurse -Filter writer-ready -File | Select-Object -First 1
        if ($ready) { break }
        Start-Sleep -Milliseconds 250
    }
    if (!$ready) { throw "Disposable writer did not reach the closed-file checkpoint." }
    if ($child.HasExited) { throw "Disposable writer died before explicit termination." }
    $child.Kill()
    if (!$child.WaitForExit(8000)) { throw "Disposable process did not terminate." }
    Write-Host "Terminated only disposable writer PID $($child.Id)"
    foreach ($stage in @("--reopen","--read-after-ranked")) {
        $log = Join-Path $base ($stage.TrimStart('-') + ".log")
        $lines = & $engine @godotArgs $stage 2>&1
        $exitCode = $LASTEXITCODE
        $lines | Tee-Object -FilePath $log | Out-Host
        if ($exitCode -ne 0 -or !($lines -match 'Rapier2D v0\.35\.2') -or ($lines -match 'CHECK FAILED|SCRIPT ERROR|ERROR:')) {
            throw "Qualification failed at $stage."
        }
    }
    Write-Host "Disposable qualification receipts: $base"
} finally {
    if ($child -and !$child.HasExited) { $child.Kill(); [void]$child.WaitForExit(8000) }
    $env:APPDATA = $prior
    $env:LOCALAPPDATA = $priorLocal
    $env:BREAKWATER_CRASH_PROFILE = $priorGuard
}

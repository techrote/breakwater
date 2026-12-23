param([string]$Godot = "godot", [switch]$Verify, [string[]]$Flags = @())
$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$engine = (Get-Command $Godot -CommandType Application | Select-Object -First 1).Source
function Invoke-BreakwaterCheck([string[]]$Options) {
    $lines = & $engine --headless --path $root @Options 2>&1
    $status = $LASTEXITCODE
    $lines | Out-Host
    if ($status -ne 0 -or ($lines -match "SCRIPT ERROR|ERROR:") -or !($lines -match "Rapier2D v0.35.2")) {
        throw "Godot failed or expected Rapier backend missing. Use the Godot 4.7 console executable."
    }
}
if ($Verify) {
    $profileRoot = Join-Path ([IO.Path]::GetTempPath()) ("breakwater-" + [guid]::NewGuid())
    $prior = $env:APPDATA
    try {
        $env:APPDATA = (New-Item -ItemType Directory -Path $profileRoot).FullName
        Write-Host "Test files in $profileRoot"
        Invoke-BreakwaterCheck @("--import")
        Invoke-BreakwaterCheck @("--quit-after","30")
        # The Outer Bar test seeds and then mutates records; give it a second isolated profile.
        $mainVerifyProfile = $env:APPDATA
        try {
            $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $profileRoot "safe-config-isolated")).FullName
            Invoke-BreakwaterCheck @("--script","res://tests/inlet/test_safe_config.gd","--","--mute","--isolated-safe-config")
            $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $profileRoot "outer-bar-isolated")).FullName
            Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_outer_bar_game.gd","--","--mute","--isolated-outer-bar-profile")
            $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $profileRoot "heavy-crew-isolated")).FullName
            Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_heavy_crew_game.gd","--","--mute","--isolated-heavy-crew-profile")
            $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $profileRoot "cargo-job-isolated")).FullName
            Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_cargo_job.gd","--","--mute","--isolated-cargo-profile")
            $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $profileRoot "lee-tow-isolated")).FullName
            Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_lee_tow.gd","--","--mute","--isolated-cargo-profile")
            $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $profileRoot "amber-reef-isolated")).FullName
            Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_amber_reef.gd","--","--mute","--isolated-reef-profile")
            $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $profileRoot "cinder-acid-isolated")).FullName
            Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_cinder_acid.gd","--","--mute","--isolated-acid-profile")
            $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $profileRoot "intercept-job-isolated")).FullName
            Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_intercept.gd","--","--mute","--isolated-intercept-profile","--simple-intercept")
            $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $profileRoot "heroic-game-isolated")).FullName
            Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_heroic_game.gd","--","--mute","--isolated-heroic-profile")
            $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $profileRoot "split-hud-isolated")).FullName
            Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_split_hud.gd","--","--mute","--isolated-split-profile")
            $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $profileRoot "dock-51-isolated")).FullName
            Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_dock_51.gd","--","--mute","--isolated-dock-51-profile")
            $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $profileRoot "deep-survey-isolated")).FullName
            Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_deep_survey_raw.gd","--","--mute","--isolated-deep-survey-profile")
            $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $profileRoot "black-cape-isolated")).FullName
            Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_black_cape.gd","--","--mute","--isolated-black-cape-profile","--brace-trial")
            $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $profileRoot "palm-cut-isolated")).FullName
            Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_palm_cut.gd","--","--mute","--isolated-palm-profile")
            $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $profileRoot "outboard-game-isolated")).FullName
            Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_outboard_game.gd","--","--mute","--isolated-outboard-profile")
        } finally { $env:APPDATA = $mainVerifyProfile }
        Invoke-BreakwaterCheck @("--script","res://tests/inlet/test_heroic_ledger.gd")
        Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_outboard_contact.gd")
        Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_outboard_gibs.gd")
        foreach ($test in "test_crew","soundcheck","check","drive","test_ui","test_ordnance","test_practice","test_enemy_actors","test_rescue_trim","test_stern_boost","test_sandbox_boost","test_jet_retry","test_jet_pause","test_route_throws","test_salvage_capture_order","test_lab_dive_recovery","test_underkeel_game","test_underkeel_raw","courses") {
            $options = @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/$test.gd")
            if ($test -in "test_ui","test_ordnance","test_practice","test_sandbox_boost","test_jet_pause","test_salvage_capture_order","test_underkeel_game","test_underkeel_raw") { $options += @("--","--mute") }
            if ($test -eq "drive") { $options += @("--","--classic-helm") }
            Invoke-BreakwaterCheck $options
        }
        Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_outer_bar_drive.gd","--","--mute")
        Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_heavy_crew_drive.gd","--","--mute")
        Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_heavy_crew_contact.gd","--","--mute")
        Invoke-BreakwaterCheck @("--disable-vsync","--fixed-fps","60","--script","res://tests/inlet/test_stern_boost.gd","--","--native-swat")
        $reference = @(Get-ChildItem "$root/evidence/helm3/*.csv")
        $actual = @(Get-ChildItem $profileRoot -Recurse -Filter *.csv)
        if ($reference.Count -ne 24 -or $actual.Count -ne 24) { throw "Incomplete driving matrix" }
        foreach ($trace in $reference) {
            $path = ($actual | Where-Object Name -eq $trace.Name).FullName
            if (!$path -or (Get-FileHash $path).Hash -ne (Get-FileHash $trace.FullName).Hash) {
                throw "Trace differs from Windows baseline at $($trace.Name)"
            }
        }
        Write-Host "All 24 Blend traces match."
    } finally { $env:APPDATA = $prior }
} else {
    if (!(Test-Path "$root/.godot/extension_list.cfg")) { Invoke-BreakwaterCheck @("--import") }
    & $engine --path $root -- @Flags
}

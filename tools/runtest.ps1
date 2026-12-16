# Copies the project to N scratch folders, appends the harness to main.gd and runs them in parallel.
param(
    [int]$Runs = 4,
    [int]$Days = 28,
    [int]$Seed = 0,
    [string]$MinSucc = "0.35",
    [string[]]$Every = @("0", "0", "0", "150"),
    [string[]]$Styles = @("spender", "saver", "jobs", "lazy"),
    [string]$Harness = "harness.gd",
    [int]$TimeoutSec = 900,
    [string]$Scratch = "$env:TEMP\cs_runtest"
)
$src = (Get-Location).Path # run from the project folder (its path has Korean in it; this file is read as ANSI)
$scratch = $Scratch
New-Item -ItemType Directory -Force $scratch | Out-Null
$lockFile = "$scratch\run.lock"
if (Test-Path $lockFile) {
    $oldPid = (Get-Content $lockFile -ErrorAction SilentlyContinue | Select-Object -First 1)
    if ($oldPid -and (Get-Process -Id $oldPid -ErrorAction SilentlyContinue)) {
        Write-Error "Another runtest is already active (pid $oldPid)."
        exit 2
    }
}
"$PID" | Set-Content $lockFile -Encoding ascii
$godot = "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
$procs = @()
try {
    $env:CS_DAYS = "$Days"
    $env:CS_SEED = "$Seed"
    $env:CS_MIN_SUCC = "$MinSucc"
    for ($i = 1; $i -le $Runs; $i++) {
        $dst = "$scratch\cstest$i"
        $fresh = -not (Test-Path "$dst\.godot")
        New-Item -ItemType Directory -Force $dst | Out-Null
        robocopy $src $dst /E /XD build keycounter .claude .git balance-runs /XF keycounter.exe CLAUDE.md /NFL /NDL /NJH /NJS /NP | Out-Null
        (Get-Content "$dst\project.godot" -Encoding utf8) -replace 'config/name=".*"', "config/name=`"CS Test $i`"" | Set-Content "$dst\project.godot" -Encoding utf8
        $main = [IO.File]::ReadAllText("$src\main.gd") + [IO.File]::ReadAllText("$src\tools\$Harness")
        [IO.File]::WriteAllText("$dst\main.gd", $main, (New-Object Text.UTF8Encoding $false))
        if ($fresh) { & $godot --headless --path $dst --import 2>$null | Out-Null }
        Remove-Item "$env:APPDATA\Godot\app_userdata\CS Test $i\save*.json" -ErrorAction SilentlyContinue
        $env:CS_EVERY = $Every[$i - 1]
        $env:CS_STYLE = $Styles[$i - 1]
        $procs += Start-Process $godot -ArgumentList "--headless", "--fixed-fps", "60", "--path", "`"$dst`"" -RedirectStandardOutput "$scratch\out$i.txt" -RedirectStandardError "$scratch\err$i.txt" -PassThru -WindowStyle Hidden
    }
    foreach ($p in $procs) {
        if (-not $p.WaitForExit($TimeoutSec * 1000)) { $p.Kill(); "TIMEOUT pid $($p.Id)" }
    }
} finally {
    Remove-Item $lockFile -ErrorAction SilentlyContinue
}
for ($i = 1; $i -le $Runs; $i++) {
    "=== run $i ==="
    Get-Content "$scratch\out$i.txt" -Encoding utf8 | Select-String "^(COND|D\d|ALIVE|END|UPG|MERC|SOLD|MATS|LEARNED)"
    Get-Content "$scratch\err$i.txt" -Encoding utf8 | Select-String "SCRIPT|ERROR|at: " | Select-Object -First 12
}

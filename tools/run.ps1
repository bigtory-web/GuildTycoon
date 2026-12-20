# Runs ONE scratch copy of the game with a harness appended to main.gd. Never touches the real save.
# Usage (from the project folder): tools\run.ps1 -Harness C:\path\h.gd [-Window] [-TimeoutSec 120] [-Name "CS Test"]
param([Parameter(Mandatory)][string]$Harness, [switch]$Window, [int]$TimeoutSec = 120, [string]$Name = "CS Test", [string]$Scratch = "$env:TEMP\cs_run")
$src = (Get-Location).Path
if (-not (Test-Path "$src\main.gd")) { throw "run from the project folder" }
$godot = "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
$dst = "$Scratch\copy"
$fresh = -not (Test-Path "$dst\.godot")
New-Item -ItemType Directory -Force $dst | Out-Null
robocopy $src $dst /E /XD build keycounter .claude tools /XF keycounter.exe CLAUDE.md /NFL /NDL /NJH /NJS /NP | Out-Null
(Get-Content "$dst\project.godot" -Encoding utf8) -replace 'config/name=".*"', "config/name=`"$Name`"" | Set-Content "$dst\project.godot" -Encoding utf8
$main = [IO.File]::ReadAllText("$src\main.gd") + "`n" + [IO.File]::ReadAllText($Harness)
[IO.File]::WriteAllText("$dst\main.gd", $main, (New-Object Text.UTF8Encoding $false))
if ($fresh) { & $godot --headless --path $dst --import 2>$null | Out-Null }
Remove-Item "$env:APPDATA\Godot\app_userdata\$Name\save*.json" -ErrorAction SilentlyContinue
$args_ = @("--path", "`"$dst`"")
if (-not $Window) { $args_ = @("--headless") + $args_ }
else { # on the monitor the user is not working on (12-20): the one that is not the main one
	Add-Type -AssemblyName System.Windows.Forms
	$other = [System.Windows.Forms.Screen]::AllScreens | Where-Object { -not $_.Primary } | Select-Object -First 1
	if ($other) { $args_ += @("--position", "$($other.Bounds.X + 16),$($other.Bounds.Y + 16)") }
}
$p = Start-Process $godot -ArgumentList $args_ -RedirectStandardOutput "$Scratch\out.txt" -RedirectStandardError "$Scratch\err.txt" -PassThru -WindowStyle Hidden
if (-not $p.WaitForExit($TimeoutSec * 1000)) { $p.Kill(); "TIMEOUT" }
"=== out ($Scratch\out.txt) ==="
Get-Content "$Scratch\out.txt" -Encoding utf8 | Select-Object -Last 40
"=== errors ==="
Get-Content "$Scratch\err.txt" -Encoding utf8 | Select-String "SCRIPT|ERROR|at: " | Select-Object -First 15

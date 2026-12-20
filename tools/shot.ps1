# Output: %TEMP%\cs_shot\shot_N.png. Runs the game (with a window) from a scratch copy and saves one screenshot per tab: shot_0.png, shot_1.png, ...
param([string]$Tabs = "", [string]$Hour = "13", [string]$Start = "40")
$src = (Get-Location).Path
$scratch = "$env:TEMP\cs_shot"
New-Item -ItemType Directory -Force $scratch | Out-Null
$godot = "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
$dst = "$scratch\csshot"
$fresh = -not (Test-Path "$dst\.godot")
New-Item -ItemType Directory -Force $dst | Out-Null
robocopy $src $dst /E /XD build keycounter .claude tools /XF keycounter.exe CLAUDE.md /NFL /NDL /NJH /NJS /NP | Out-Null
(Get-Content "$dst\project.godot" -Encoding utf8) -replace 'config/name=".*"', 'config/name="CS Shot"' | Set-Content "$dst\project.godot" -Encoding utf8
$main = [IO.File]::ReadAllText("$src\main.gd") + [IO.File]::ReadAllText("$src\tools\shot.gd")
[IO.File]::WriteAllText("$dst\main.gd", $main, (New-Object Text.UTF8Encoding $false))
if ($fresh) { & $godot --headless --path $dst --import 2>$null | Out-Null }
Remove-Item "$env:APPDATA\Godot\app_userdata\CS Shot\save*.json" -ErrorAction SilentlyContinue
$env:CS_TABS = $Tabs; $env:CS_OUT = $scratch.Replace("\", "/"); $env:CS_HOUR = $Hour; $env:CS_START = $Start
$args_ = @("--path", "`"$dst`"")
Add-Type -AssemblyName System.Windows.Forms
$other = [System.Windows.Forms.Screen]::AllScreens | Where-Object { -not $_.Primary } | Select-Object -First 1 # not the monitor the user works on (12-20)
if ($other) { $args_ += @("--position", "$($other.Bounds.X + 16),$($other.Bounds.Y + 16)") }
$p = Start-Process $godot -ArgumentList $args_ -RedirectStandardOutput "$scratch\shot_out.txt" -RedirectStandardError "$scratch\shot_err.txt" -PassThru -WindowStyle Hidden
if (-not $p.WaitForExit(60000)) { $p.Kill(); "TIMEOUT" }
Get-Content "$scratch\shot_err.txt" -Encoding utf8 | Select-String "SCRIPT|ERROR|at: " | Select-Object -First 12

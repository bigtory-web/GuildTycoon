# Copy the project and the real save into a separate "Guild Trial" game, then open it (the real save is only read).
# -Keep: go on with the trial's own save when there is one (the desktop shortcut, tools/PC임시판.bat).
param([string]$Name = "Guild Trial", [switch]$Keep)
$src = (Get-Location).Path
if (-not (Test-Path "$src\main.gd")) { throw "run from the project folder" }
$godot = "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
$dst = "$env:TEMP\guild_trial\copy"
New-Item -ItemType Directory -Force $dst | Out-Null
robocopy $src $dst /MIR /XD build keycounter .claude tools docs 문서 개발일지 .git .godot /XF keycounter.exe CLAUDE.md /NFL /NDL /NJH /NJS /NP | Out-Null
(Get-Content "$dst\project.godot" -Encoding utf8) -replace 'config/name=".*"', "config/name=`"$Name`"" | Set-Content "$dst\project.godot" -Encoding utf8
# every time: new pictures show only once imported
& "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path $dst --import 2>$null | Out-Null
$real = "$env:APPDATA\Godot\app_userdata\Desktop Convenience Store\save.json"
$ud = "$env:APPDATA\Godot\app_userdata\$Name"
New-Item -ItemType Directory -Force $ud | Out-Null
if (-not ($Keep -and (Test-Path "$ud\save.json"))) { Copy-Item $real "$ud\save.json" -Force }
Copy-Item "$env:APPDATA\Godot\app_userdata\Desktop Convenience Store\fx.cfg" "$ud\fx.cfg" -Force -ErrorAction SilentlyContinue
$args_ = @("--path", "`"$dst`"")
Add-Type -AssemblyName System.Windows.Forms
$other = [System.Windows.Forms.Screen]::AllScreens | Where-Object { -not $_.Primary } | Select-Object -First 1 # not the monitor the user works on (12-20)
if ($other) { $args_ += @("--position", "$($other.Bounds.X + 16),$($other.Bounds.Y + 16)") }
Start-Process $godot -ArgumentList $args_
"started: $Name"

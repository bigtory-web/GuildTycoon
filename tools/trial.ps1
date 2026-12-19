# Copy the project and the real save into a separate "Guild Trial" game, then open it (the real save is only read).
param([string]$Name = "Guild Trial")
$src = (Get-Location).Path
if (-not (Test-Path "$src\main.gd")) { throw "run from the project folder" }
$godot = "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
$dst = "$env:TEMP\guild_trial\copy"
$fresh = -not (Test-Path "$dst\.godot")
New-Item -ItemType Directory -Force $dst | Out-Null
robocopy $src $dst /MIR /XD build keycounter .claude tools docs .git .godot /XF keycounter.exe CLAUDE.md /NFL /NDL /NJH /NJS /NP | Out-Null
(Get-Content "$dst\project.godot" -Encoding utf8) -replace 'config/name=".*"', "config/name=`"$Name`"" | Set-Content "$dst\project.godot" -Encoding utf8
if ($fresh) { & "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path $dst --import 2>$null | Out-Null }
$real = "$env:APPDATA\Godot\app_userdata\Desktop Convenience Store\save.json"
$ud = "$env:APPDATA\Godot\app_userdata\$Name"
New-Item -ItemType Directory -Force $ud | Out-Null
Copy-Item $real "$ud\save.json" -Force
Copy-Item "$env:APPDATA\Godot\app_userdata\Desktop Convenience Store\fx.cfg" "$ud\fx.cfg" -Force -ErrorAction SilentlyContinue
Start-Process $godot -ArgumentList @("--path", "`"$dst`"")
"started: $Name (save copied from the real one)"

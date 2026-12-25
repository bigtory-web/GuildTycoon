# 의뢰 중심 플레이 시험(문서/기획_의뢰중심.md): 임시판(%USERPROFILE%\guild_trade) 사본에 봇과 실험 규칙을 붙여 돌린다.
# 예: & .\tools\playtest\play.ps1 -Days 100 -Par 8 -Jobs base:all:1,gate:all:1 -Tag a ; node tools\playtest\sum.js a
# shortcut: patch.js가 임시판 main.gd의 글자를 그대로 찾아 바꿈, 그 줄이 바뀌면 "0 ×" 오류가 나니 patch.js를 고친다.
param([int]$Days = 60, [int]$Par = 7, [string[]]$Styles = @("all","nobox","nogym","bare","lazy"), [int[]]$Seeds = @(1,2,3,4), [int]$TimeoutSec = 1800, [string]$Tag = "r", [string[]]$Modes = @("base"), [string]$Hp = "", [int]$From = 1, [string[]]$Jobs = @())
$src = "$env:USERPROFILE\guild_trade"; $here = $PSScriptRoot; $sc = "$env:TEMP\cs_play"
$godot = "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
New-Item -ItemType Directory -Force "$sc\out" | Out-Null
$q = New-Object System.Collections.Queue
if ($Jobs.Count) { foreach ($j in $Jobs) { $a = $j.Split(":"); $q.Enqueue(@($a[1], $a[2], $a[0])) } } else { foreach ($s in $Seeds) { foreach ($mo in $Modes) { foreach ($st in $Styles) { $q.Enqueue(@($st, $s, $mo)) } } } }
node "$here\patch.js" $src "$sc\main_$Tag.gd"; if ($LASTEXITCODE) { throw "patch" }
$main = [IO.File]::ReadAllText("$sc\main_$Tag.gd")
for ($i = $From; $i -lt $From + $Par; $i++) {
  $d = "$sc\c$i"; $fresh = -not (Test-Path "$d\.godot"); New-Item -ItemType Directory -Force $d | Out-Null
  robocopy $src $d /E /XD build keycounter .claude .git tools docs 문서 개발일지 /XF keycounter.exe CLAUDE.md .git /NFL /NDL /NJH /NJS /NP | Out-Null
  (Get-Content "$d\project.godot" -Encoding utf8) -replace 'config/name=".*"', "config/name=`"CS Play $i`"" | Set-Content "$d\project.godot" -Encoding utf8
  [IO.File]::WriteAllText("$d\main.gd", $main, (New-Object Text.UTF8Encoding $false))
  if ($fresh) { & $godot --headless --path $d --import 2>$null | Out-Null }
}
$slot = @{}
while ($q.Count -gt 0 -or $slot.Count -gt 0) {
  for ($i = $From; $i -lt $From + $Par; $i++) {
    if ($slot.ContainsKey($i)) { $e = $slot[$i]
      if ($e.p.HasExited) { $slot.Remove($i) } elseif (((Get-Date) - $e.t).TotalSeconds -gt $TimeoutSec) { $e.p.Kill(); "TIMEOUT $($e.n)"; $slot.Remove($i) } }
    if (-not $slot.ContainsKey($i) -and $q.Count -gt 0) {
      $x = $q.Dequeue(); $n = "$Tag-$($x[2])-$($x[0])-$($x[1])"; $env:PL_MODE = $x[2]; $env:PL_HP = $Hp
      Remove-Item "$env:APPDATA\Godot\app_userdata\CS Play $i\save*.json" -ErrorAction SilentlyContinue
      $env:PL_DAYS = "$Days"; $env:PL_STYLE = $x[0]; $env:PL_SEED = "$($x[1])"; $env:PL_EVERY = $(if ($x[0] -eq "lazy") { "300" } else { "12" })
      $p = Start-Process $godot -ArgumentList "--headless","--fixed-fps","60","--path","`"$sc\c$i`"" -RedirectStandardOutput "$sc\out\$n.txt" -RedirectStandardError "$sc\out\$n.err" -PassThru -WindowStyle Hidden
      $p.PriorityClass = "BelowNormal"; $slot[$i] = @{ p = $p; t = Get-Date; n = $n } } }
  Start-Sleep 2 }
Get-ChildItem "$sc\out\$Tag-*.txt" | ForEach-Object { "$($_.BaseName) " + (Select-String -Path $_.FullName -Pattern "^END" -Quiet) }

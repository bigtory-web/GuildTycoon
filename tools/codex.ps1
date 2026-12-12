# Ask Codex (OpenAI Codex app, signed in) to draw pictures. Images are Codex's job (2026-12-12 user).
# Usage: tools\codex.ps1 -Dir <scratch folder with PROMPT.md, ref\*.png> [-Images a.png,b.png]
# Codex works only inside -Dir (workspace-write) and saves to <Dir>\out; copy the results into art\ yourself, then --import.
param([Parameter(Mandatory)][string]$Dir, [string[]]$Images = @())
$pkg = Get-AppxPackage OpenAI.Codex
if (-not $pkg) { throw "Codex app not installed" }
$codex = Join-Path $pkg.InstallLocation "app\resources\codex.exe" # the path changes with every app update
if ($Images.Count -eq 0) { $Images = @(Get-ChildItem (Join-Path $Dir "ref\*.png") -ErrorAction SilentlyContinue | ForEach-Object FullName) }
New-Item -ItemType Directory -Force (Join-Path $Dir "out") | Out-Null
$args2 = @("exec", "-C", $Dir, "-s", "workspace-write", "--skip-git-repo-check", "-o", (Join-Path $Dir "last.txt"))
foreach ($i in $Images) { $args2 += @("-i", $i) } # -i takes several files: "--" below ends the list
$args2 += "--"
$args2 += "Read PROMPT.md and do exactly what it says. The attached pictures are the reference art from ref/."
& $codex @args2 2>&1 | Out-File -Encoding utf8 (Join-Path $Dir "log.txt")
Get-Content (Join-Path $Dir "last.txt") -ErrorAction SilentlyContinue

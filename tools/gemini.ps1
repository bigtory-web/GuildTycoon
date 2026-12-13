# Ask Gemini (Google Antigravity CLI "agy", signed in once by the user) to do a job, the same way as tools\codex.ps1.
# Usage: tools\gemini.ps1 -Dir <scratch folder with PROMPT.md, ref\*> [-Model <name>] [-Effort low|medium|high] [-Yolo]
# agy runs with -Dir as its workspace and should save to <Dir>\out. Default mode "auto": edits inside the workspace and safe
# commands run, risky ones are skipped; -Yolo approves everything (only when the job really needs it).
param([Parameter(Mandatory)][string]$Dir, [string]$Model = "", [string]$Effort = "", [switch]$Yolo)
$agy = Join-Path $env:LOCALAPPDATA "agy\bin\agy.exe"
if (-not (Test-Path $agy)) { throw "Antigravity CLI not installed (irm https://antigravity.google/cli/install.ps1 | iex)" }
New-Item -ItemType Directory -Force (Join-Path $Dir "out") | Out-Null
$args2 = @("--mode", "auto", "--output-format", "text")
if ($Yolo) { $args2 += "--dangerously-skip-permissions" }
if ($Model -ne "") { $args2 += @("--model", $Model) }
if ($Effort -ne "") { $args2 += @("--effort", $Effort) }
$args2 += @("-p", "Read PROMPT.md in this folder and do exactly what it says. Reference files are in ref/. Save every result in out/.")
Push-Location $Dir
try {
	& $agy @args2 2>&1 | Out-File -Encoding utf8 (Join-Path $Dir "log.txt")
} finally {
	Pop-Location
}
Get-Content (Join-Path $Dir "log.txt") -Tail 20 -ErrorAction SilentlyContinue

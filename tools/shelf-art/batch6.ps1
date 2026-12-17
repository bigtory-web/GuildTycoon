$S = $PSScriptRoot; $proj = (Get-Location).Path
Add-Type -AssemblyName System.Drawing
$t = Get-Content -Raw -Encoding utf8 "$proj\main.gd"
$run = @()
$shapes = [ordered]@{
  ice_jelly = @('00','10'); frost_shroom = @('00','01','11'); ice_arrows = @('00','10','20'); frost_fan = @('00','10','20','11'); ice_statue = @('00','10','01','11')
  sulfur_candle = @('00','01'); lava_shroom = @('00','01','11'); fire_pot = @('00','10','20'); scale_brazier = @('00','10','01','11'); tail_bbq = @('00','10','20','11')
}
foreach ($k in $shapes.Keys) {
  $d = "$S\b6\shape_$k"
  if (Test-Path "$d\out\sheet.png") { continue }
  New-Item -ItemType Directory -Force "$d\ref", "$d\out" | Out-Null
  Copy-Item "$S\s1\ref\stew.png" "$d\ref"
  $cs = $shapes[$k]; [int]$w = 1 + ($cs | % { [int]"$($_[0])" } | Measure-Object -Max).Maximum; [int]$h = 1 + ($cs | % { [int]"$($_[1])" } | Measure-Object -Max).Maximum
  $o = New-Object Drawing.Bitmap ($w * 256), ($h * 256)
  $g = [Drawing.Graphics]::FromImage($o); $g.Clear([Drawing.Color]::Magenta)
  foreach ($c in $cs) { $g.FillRectangle([Drawing.Brushes]::LightGray, [int]"$($c[0])" * 256 + 3, [int]"$($c[1])" * 256 + 3, 250, 250) }
  $g.Dispose(); $o.Save("$d\ref\shape.png"); $o.Dispose()
  if (Test-Path "$proj\art\shelf\$k.png") {
    $b = [Drawing.Bitmap]::FromFile("$proj\art\shelf\$k.png"); $o = New-Object Drawing.Bitmap ($b.Width * 16), ($b.Height * 16)
    $g = [Drawing.Graphics]::FromImage($o); $g.Clear([Drawing.Color]::Magenta); $g.InterpolationMode = 'NearestNeighbor'; $g.PixelOffsetMode = 'Half'
    $g.DrawImage($b, 0, 0, $o.Width, $o.Height); $g.Dispose(); $o.Save("$d\ref\old.png"); $o.Dispose(); $b.Dispose()
  } else {
    Copy-Item $(if (Test-Path "$S\new5\items\$k.png") { "$S\new5\items\$k.png" } else { "$proj\art\items\$k.png" }) "$d\ref\old.png"
  }
  $ko = [regex]::Match($t, '"' + $k + '": \{"name": "([^"]+)"').Groups[1].Value
  $txt = @"
Use your built-in image_gen tool to generate 1 pixel-art game sprite. Do NOT draw with code.
This is an item for a Tetris-like shop shelf (backpack-inventory style): '$k' ($ko). ref/shape.png shows the cells it occupies (light gray squares; magenta = not part of the item), $w columns x $h rows.
Draw ONE picture of this item (or a neat arrangement of it) whose silhouette fills exactly those gray cells: it must reach into every gray cell and stay out of the magenta cells. Choose a pose or arrangement that makes this shape look natural. ref/old.png is the current low-quality art, for subject and colors only; improve the design if it looks odd.
Style: ref/stew.png (a 24x24 pixel-art icon at 16x). Same pixel density: each cell is 24x24 logical pixels, so the whole sprite is $($w*24)x$($h*24). Dark warm 1-pixel outline, rich 3-tone shading per part, light from top-left, no dithering, no anti-aliasing.
Flat solid magenta #FF00FF everywhere outside the item, no gray cells, no grid, no text, no shadow. Save the raw image as out/sheet.png. Do not resize or post-process.
"@
  Set-Content -Encoding utf8 "$d\PROMPT.md" $txt
  while (@($run | ? State -eq 'Running').Count -ge 4) { Start-Sleep 5 }
  $run += Start-Job -ArgumentList $proj, $d -ScriptBlock { param($p, $d) & "$p\tools\codex.ps1" -Dir $d | Out-Null }
}
if ($run) { $run | Wait-Job | Out-Null }
Get-ChildItem "$S\b6" -Directory | % { "{0}: {1}" -f $_.Name, (Test-Path "$($_.FullName)\out\sheet.png") }

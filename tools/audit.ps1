# audit.ps1 - integrity check for funperiodictable (pure ASCII, PS 5.1 safe)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$jsDir = Join-Path $root "www\js"
$imgDir = Join-Path $root "www\img"

Write-Output "=== DATA FILES (www\js\data-*.js) ==="
$zs = @{}
$names = @{}
$fileCount = 0
$pushCount = 0
foreach ($f in (Get-ChildItem -Path $jsDir -Filter "data-*.js" | Sort-Object Name)) {
    $fileCount++
    $text = Get-Content -Path $f.FullName -Raw
    $pushes = [regex]::Matches($text, "window\.ELEMENTS\.push\(").Count
    $pushCount += $pushes
    $zMatches = [regex]::Matches($text, '\{z:(\d+),sym:"([^"]+)",name:"([^"]+)"')
    foreach ($m in $zMatches) {
        $z = [int]$m.Groups[1].Value
        if ($zs.ContainsKey($z)) { Write-Output ("DUP z={0} in {1}" -f $z, $f.Name) } else { $zs[$z] = $f.Name }
        if ($names.ContainsKey($m.Groups[3].Value)) { Write-Output ("DUP name: {0}" -f $m.Groups[3].Value) } else { $names[$m.Groups[3].Value] = $z }
    }
}
Write-Output ("data files: {0}, push() calls: {1}, unique elements: {2}" -f $fileCount, $pushCount, $zs.Count)
$gaps = @()
for ($z = 1; $z -le 118; $z++) { if (-not $zs.ContainsKey($z)) { $gaps += $z } }
if ($gaps.Count -eq 0) { Write-Output "z-range 1..118: OK, no gaps, no dupes" } else { Write-Output ("GAPS: " + ($gaps -join ",")) }

Write-Output ""
Write-Output "=== IMAGES.JS ==="
$imgText = Get-Content -Path (Join-Path $jsDir "images.js") -Raw
$entries = [regex]::Matches($imgText, '^(\d+): \{ f: "([^"]+)"', 'Multiline')
Write-Output ("entries: {0}" -f $entries.Count)
$missingFiles = @()
$entryFiles = @{}
foreach ($m in $entries) {
    $z = [int]$m.Groups[1].Value
    $file = $m.Groups[2].Value
    $entryFiles[$file] = $z
    if (-not (Test-Path (Join-Path $imgDir $file))) { $missingFiles += ("z={0} -> {1}" -f $z, $file) }
}
if ($missingFiles.Count -eq 0) { Write-Output "all referenced image files exist: OK" } else { Write-Output ("MISSING FILES: " + ($missingFiles -join "; ")) }

Write-Output ""
Write-Output "=== IMG FOLDER ==="
$actualFiles = @()
foreach ($f in (Get-ChildItem -Path $imgDir -Filter "*.jpg" | Sort-Object Name)) { $actualFiles += $f.Name }
Write-Output ("jpg files on disk: {0}" -f $actualFiles.Count)
$orphans = $actualFiles | Where-Object { -not $entryFiles.ContainsKey($_) }
if ($orphans.Count -eq 0) { Write-Output "orphans (on disk, not in images.js): none" } else { Write-Output ("ORPHANS: " + ($orphans -join "; ")) }

Write-Output ""
Write-Output "=== SITE NAME / SEO ==="
$index = Get-Content -Path (Join-Path $root "www\index.html") -Raw
$checks = [ordered]@{
  "title = Interactive Periodic Table" = [regex]::IsMatch($index, '<title>Interactive Periodic Table')
  "h1 = Interactive Periodic Table"    = $index.Contains(">    Interactive Periodic Table")
  "JSON-LD name"                       = [regex]::IsMatch($index, '"name":"Interactive Periodic Table"')
  "og:title"                           = [regex]::IsMatch($index, 'og:title" content="Interactive Periodic Table"')
  "twitter:title"                      = [regex]::IsMatch($index, 'twitter:title" content="Interactive Periodic Table"')
  "keywords meta present"              = $index.Contains('name="keywords"')
}
foreach ($k in $checks.Keys) { Write-Output ("{0}: {1}" -f $k, $(if ($checks[$k]) { "OK" } else { "FAIL" })) }

Write-Output ""
Write-Output "=== LICENSE SANITY (images.js) ==="
$badLic = [regex]::Matches($imgText, 'l: "([^"]*)"') | Where-Object {
    ($_.Groups[1].Value -notmatch 'CC BY|Public domain|GFDL|FAL|Attribution|FairUse|PD')
} | ForEach-Object { $_.Groups[1].Value }
if ($badLic.Count -eq 0) { Write-Output "all licenses in allowed set: OK" } else { Write-Output ("UNEXPECTED LICENSES: " + (($badLic | Select-Object -Unique) -join "; ")) }
Write-Output ""
Write-Output "AUDIT DONE"

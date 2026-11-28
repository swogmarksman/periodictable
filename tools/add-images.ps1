# Download user-supplied images for 8 elements, license-gate them,
# save to img\el-XXX.jpg, and merge entries into js\images.js.
$ErrorActionPreference = "Stop"
$base   = "D:\AI\Claude-FPT"
$imgDir = Join-Path $base "img"
$ua   = "PeriodicTableWebApp/1.0 (personal static site, one-time image cache)"
$hdrs = @{ "User-Agent" = $ua }

# z -> host/filename (plain array: [ordered] lookup is broken in this PS 5.1)
$items = @(
  @{ z = 61; host = "commons.wikimedia.org"; name = "Promethium_Metal_Buttons_(cropped).png" },
  @{ z = 72; host = "en.wikipedia.org";      name = "Hf-crystal_bar.jpg" },
  @{ z = 80; host = "en.wikipedia.org";      name = "Pouring_liquid_mercury_bionerd.jpg" },
  @{ z = 86; host = "en.wikipedia.org";      name = "Radon86(1).jpg" },
  @{ z = 96; host = "en.wikipedia.org";      name = "Curium.jpg" },
  @{ z = 97; host = "commons.wikimedia.org"; name = "Berkelium_metal.jpg" },
  @{ z = 98; host = "commons.wikimedia.org"; name = "Californium.jpg" },
  @{ z = 99; host = "commons.wikimedia.org"; name = "Einsteinium.jpg" }
)

function Api([string]$url) {
  $delay = 3
  for ($a = 1; $a -le 4; $a++) {
    try { return (Invoke-RestMethod -Uri $url -Headers $hdrs -TimeoutSec 30) }
    catch {
      if ($a -eq 4 -or $_.Exception.Message -match '\(400\)') { throw }
      if ($_.Exception.Message -match '429') { Start-Sleep -Seconds 15 } else { Start-Sleep -Seconds $delay }
      $delay += 5
    }
  }
}

function Get-ToFile([string]$url, [string]$dest) {
  $delay = 3
  for ($a = 1; $a -le 4; $a++) {
    try {
      Invoke-WebRequest -Uri $url -OutFile $dest -Headers $hdrs -TimeoutSec 90 -UseBasicParsing
      return
    } catch {
      if ($a -eq 4 -or $_.Exception.Message -match '\(400\)') { throw }
      if ($_.Exception.Message -match '429') { Start-Sleep -Seconds 15 } else { Start-Sleep -Seconds $delay }
      $delay += 5
    }
  }
}

function Clean-Text([string]$t) {
  if ($null -eq $t) { return "" }
  $t = $t -replace '<[^>]+>', ' '
  return [regex]::Replace($t, '\s+', ' ').Trim()
}

function Lic-Ok([string]$lic) {
  $t = $lic.ToLower().Trim()
  if ($t.Length -eq 0) { return $false }
  if ($t -match 'nonfree|all\s*rights|copyright') { return $false }
  return ($t -match '^(cc0|cc\s*by|pd|public\s*domain|fal|free\s*art\s*license|gfdl|attribution|fair\s*use)')
}

function Js-Esc([string]$s) {
  if ($null -eq $s) { return "" }
  $s = $s.Replace('&#39;', "'").Replace('&quot;', '"').Replace('&amp;', '&')
  $s = [regex]::Replace($s, '\\', '\\\\')
  $s = [regex]::Replace($s, '"', '\"')
  return $s
}

function To-Thumb([string]$url, [int]$w) {
  $u = ($url -split '\?')[0]
  if ($u -match '^https://(?:upload|thumb)\.wikimedia\.org/wikipedia/(commons|en)/thumb/([^/]+)/([^/]+)/([^/]+)/\d+px-.+$') {
    $u = "https://upload.wikimedia.org/wikipedia/" + $Matches[1] + "/" + $Matches[2] + "/" + $Matches[3] + "/" + $Matches[4]
  }
  if ($u -match '^https://upload\.wikimedia\.org/wikipedia/(commons|en)/(.+)$') {
    $rel = $Matches[2].Split('/')
    if ($rel.Count -ge 3) {
      $name = $rel[$rel.Count - 1]
      $rest = $rel[0..($rel.Count - 2)] -join '/'
      return "https://upload.wikimedia.org/wikipedia/" + $Matches[1] + "/thumb/" + $rest + "/" + $name + "/" + $w + "px-" + $name
    }
  }
  return $null
}

$new = @{}
foreach ($m in $items) {
  $z = $m.z
  $file = "el-{0:D3}.jpg" -f $z
  $dest = Join-Path $imgDir $file
  try {
    $url = "https://" + $m.host + "/w/api.php?action=query&format=json&prop=imageinfo&iiprop=extmetadata|url&titles=" + [uri]::EscapeDataString("File:" + $m.name)
    $j = Api $url
    $pages = $j.query.pages
    if ($null -eq $pages) { Write-Output "$z FAIL no page info"; continue }
    $pid_ = ($pages | Get-Member -MemberType NoteProperty | Select-Object -First 1 -ExpandProperty Name)
    $ii = $pages."$pid_".imageinfo
    if ($ii -is [array]) { $ii = $ii[0] }
    if ($null -eq $ii) { Write-Output "$z FAIL no imageinfo"; continue }
    $em = $ii.extmetadata
    $lic = if ($em.LicenseShortName.value) { Clean-Text $em.LicenseShortName.value } else { "" }
    $artist = if ($em.Artist.value) { Clean-Text $em.Artist.value } else { "" }
    if (-not (Lic-Ok $lic)) { Write-Output "$z LICENSE-SKIP :: $lic"; continue }
    $orig = $ii.url
    $src = To-Thumb $orig 480
    if (-not $src) { $src = $orig }
    try { Get-ToFile $src $dest } catch { if ($src -ne $orig) { Get-ToFile $orig $dest } else { throw } }
    if (-not ((Test-Path $dest) -and ((Get-Item $dest).Length -gt 1KB))) { Write-Output "$z FAIL download"; Remove-Item $dest -ErrorAction SilentlyContinue; continue }
    $kb = [int]((Get-Item $dest).Length / 1KB)
    $u = "https://" + $m.host + "/wiki/File:" + $m.name
    Write-Output "$z OK (${kb} KB, $lic) - $artist"
    $new[$z] = '  ' + $z + ': { f: "' + $file + '", a: "' + (Js-Esc $artist) + '", l: "' + (Js-Esc $lic) + '", u: "' + $u + '" },'
  } catch {
    Write-Output "$z FAIL :: $($_.Exception.Message)"
  }
  Start-Sleep -Milliseconds 1000
}

# Merge into existing images.js (keep its 90 entries, add these, sort by z).
$jsPath = Join-Path $base "js\images.js"
$entries = @{}
foreach ($line in (Get-Content $jsPath)) {
  if ($line -match '^\s*(\d+): \{ f:') { $entries[[int]$Matches[1]] = $line.TrimEnd().TrimEnd(",") }
}
foreach ($z in $new.Keys) { $entries[$z] = $new[$z].TrimEnd().TrimEnd(",") }
$keys = @($entries.Keys | Sort-Object)
$lines = @($keys | ForEach-Object { $entries[$_] })
$lines[-1] = $lines[-1].TrimEnd(",")
$head = "/* element photos + licenses: z -> { f: file, a: author, l: license, u: source } */`nwindow.ELIMAGES = {`n"
$body = ""; for ($i = 0; $i -lt $lines.Count; $i++) { if ($i -gt 0) { $body += ",`n" }; $body += $lines[$i] }
Set-Content -Path $jsPath -Value ($head + $body + "`n};`n") -Encoding utf8
Write-Output "TOTAL ENTRIES: $($entries.Count)"

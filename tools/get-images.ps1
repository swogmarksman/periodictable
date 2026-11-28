# Download one photo per element (Wikipedia lead image, 480px-wide thumbnail),
# save to img\el-XXX.jpg, and write js\images.js mapping z -> { f, a, l, u }.
# Licensing rule: accept images licensed CC0, PD-*, CC-BY, CC-BY-SA, FAL,
# GFDL, or "Attribution" (fair-use, non-free, all-rights-reserved, or unknown
# are rejected and the existing file, if any, is deleted). Author, license, and source URL
# are recorded alongside the image for display in the detail panel.
# Idempotent: existing img\el-XXX.jpg files with an allowed license are reused.
$ErrorActionPreference = "Stop"

$base   = "D:\AI\Claude-FPT"
$imgDir = Join-Path $base "img"
New-Item -ItemType Directory -Force -Path $imgDir | Out-Null

$names = @()
for ($f = 1; $f -le 12; $f++) {
  $path = Join-Path $base ("js\data-{0:D2}.js" -f $f)
  [regex]::Matches((Get-Content $path -Raw), 'name:"([^"]+)"') | ForEach-Object { $names += $_.Groups[1].Value }
}
Write-Output "Elements found: $($names.Count)"
if ($names.Count -ne 118) { throw "expected 118 names" }

$ua   = "PeriodicTableWebApp/1.0 (personal static site, one-time image cache)"
$hdrs = @{ "User-Agent" = $ua }

function Api([string]$url) {
  $delay = 3
  for ($a = 1; $a -le 4; $a++) {
    try { return (Invoke-RestMethod -Uri $url -Headers $hdrs -TimeoutSec 30) }
    catch {
      if ($a -eq 4 -or $_.Exception.Message -match '\(400\)') { throw }
      Write-Output ("  api retry $a/4: " + $_.Exception.Message)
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
      Write-Output ("  download retry $a/4: " + $_.Exception.Message)
      if ($_.Exception.Message -match '429') { Start-Sleep -Seconds 15 } else { Start-Sleep -Seconds $delay }
      $delay += 5
    }
  }
}

# Strip HTML tags and collapse whitespace.
function Clean-Text([string]$t) {
  if ($null -eq $t) { return "" }
  $t = $t -replace '<[^>]+>', ' '
  $t = [regex]::Replace($t, '\s+', ' ').Trim()
  return $t
}

# Accept CC0, PD-*, CC-BY, CC-BY-SA, FAL, GFDL, or "Attribution". Reject fair-use / non-free / unknown.
function Lic-Ok([string]$lic) {
  $t = $lic.ToLower().Trim()
  if ($t.Length -eq 0) { return $false }
  if ($t -match 'fair|nonfree|all\s*rights|copyright') { return $false }
  if ($t -match '^(cc0|cc\s*by|pd|public\s*domain|fal|free\s*art\s*license|gfdl|attribution)') { return $true }
  return $false
}

# Escape a value for use inside a JS double-quoted string.
function Js-Esc([string]$s) {
  if ($null -eq $s) { return "" }
  $s = $s.Replace('&#39;', "'").Replace('&quot;', '"')
  $s = $s.Replace('&amp;', '&')
  $s = [regex]::Replace($s, '\\', '\\\\')
  $s = [regex]::Replace($s, '"', '\"')
  return $s
}

# Rewrite an original upload URL into a fixed-width thumbnail URL.
# Handles upload.wikimedia.org and thumb.wikimedia.org hosts; if the URL is
# already a thumbnail, it is first reduced back to the original.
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

# Extract host + file name from an original or thumbnail URL.
# Accepts upload.wikimedia.org and thumb.wikimedia.org; query strings stripped.
function Get-FilePart([string]$url) {
  $u = ($url -split '\?')[0]
  if ($u -match '^https://(?:upload|thumb)\.wikimedia\.org/wikipedia/(commons|en)/thumb/[^/]+/[^/]+/([^/]+)/\d+px-.+$') {
    return [pscustomobject]@{ wiki = $Matches[1]; name = [uri]::UnescapeDataString($Matches[2]) }
  }
  if ($u -match '^https://(?:upload|thumb)\.wikimedia\.org/wikipedia/(commons|en)/[^/]+/([^/]+)$') {
    return [pscustomobject]@{ wiki = $Matches[1]; name = [uri]::UnescapeDataString($Matches[2]) }
  }
  return $null
}

# Query imageinfo for license + author.
function Get-License([pscustomobject]$part) {
  $host_ = if ($part.wiki -eq "commons") { "commons.wikimedia.org" } else { "en.wikipedia.org" }
  $url = "https://" + $host_ + "/w/api.php?action=query&format=json&prop=imageinfo&iiprop=extmetadata&titles=" + [uri]::EscapeDataString("File:" + $part.name)
  $j = Api $url
  $pages = $j.query.pages
  if ($null -eq $pages) { return $null }
  $pid_ = ($pages | Get-Member -MemberType NoteProperty | Select-Object -First 1 -ExpandProperty Name)
  if ($null -eq $pid_) { return $null }
  $page = $pages."$pid_"
  if ($null -eq $page) { return $null }
  $ii = $page.imageinfo
  if ($null -eq $ii) { return $null }
  if ($ii -is [array]) { $ii = $ii[0] }
  $em = $ii.extmetadata
  if ($null -eq $em) { return $null }
  $lic   = if ($em.LicenseShortName.value) { Clean-Text $em.LicenseShortName.value } else { "" }
  $terms = if ($em.UsageTerms.value)       { Clean-Text $em.UsageTerms.value } else { "" }
  $artist = if ($em.Artist.value)          { Clean-Text $em.Artist.value } else { "" }
  return [pscustomobject]@{ lic = $lic; terms = $terms; artist = $artist; host = $host_; name = $part.name }
}

$avail = @{}
$failed = @()

for ($i = 0; $i -lt $names.Count; $i++) {
  $z = $i + 1
  $name = $names[$i]
  $file = "el-{0:D3}.jpg" -f $z
  $dest = Join-Path $imgDir $file

  try {
    $s = Api ("https://en.wikipedia.org/api/rest_v1/page/summary/" + [uri]::EscapeDataString($name))

    $src = $null
    if ($s.originalimage -and $s.originalimage.source) { $src = $s.originalimage.source }
    $thumb = $null
    if ($s.thumbnail -and $s.thumbnail.source) { $thumb = $s.thumbnail.source }

    # Derive File: name for imageinfo query.
    $part = $null
    if ($src) { $part = Get-FilePart $src }
    if ($null -eq $part -and $thumb) { $part = Get-FilePart $thumb }

    # Licensing gate: an allowed license is required before any download.
    $auth = ""; $lic = ""; $u = ""
    if ($null -eq $part) {
      Remove-Item $dest -ErrorAction SilentlyContinue
      Write-Output "$z NO-LICENSE $name (no Wikimedia image)"
      $failed += $z
      Start-Sleep -Milliseconds 1000
      continue
    }
    $licInfo = Get-License $part
    if ($null -eq $licInfo) {
      Remove-Item $dest -ErrorAction SilentlyContinue
      Write-Output "$z NO-LICENSE $name (imageinfo missing)"
      $failed += $z
      Start-Sleep -Milliseconds 1000
      continue
    }
    $lic = $licInfo.lic
    if (-not (Lic-Ok $lic)) {
      Remove-Item $dest -ErrorAction SilentlyContinue
      Write-Output "$z LICENSE-SKIP $name :: $lic"
      $failed += $z
      Start-Sleep -Milliseconds 1000
      continue
    }
    $auth = $licInfo.artist
    $u = "https://" + $licInfo.host + "/wiki/File:" + $licInfo.name

    # If we have a license-OK file already, keep it.
    if ((Test-Path $dest) -and ((Get-Item $dest).Length -gt 1KB)) {
      $kb = [int]((Get-Item $dest).Length / 1KB)
      Write-Output "$z REUSE $name (${kb} KB, $lic)"
      $avail[$z] = [pscustomobject]@{ f = $file; a = $auth; l = $lic; u = $u }
      Start-Sleep -Milliseconds 500
      continue
    }

    # Build download candidates: 480px thumb of original (if not SVG), then summary thumb.
    $cands = @()
    if ($src -and ($src -notmatch '\.svg$')) {
      $t480 = To-Thumb $src 480
      if ($t480) { $cands += $t480 }
    }
    if ($thumb) { $cands += $thumb }
    if ($cands.Count -eq 0) {
      Write-Output "$z NOIMAGE $name"
      $failed += $z
      Start-Sleep -Milliseconds 500
      continue
    }

    $lastErr = ""
    $ok = $false
    foreach ($c in $cands) {
      try {
        Get-ToFile $c $dest
        if ((Test-Path $dest) -and ((Get-Item $dest).Length -gt 1KB)) { $ok = $true; break }
        Remove-Item $dest -ErrorAction SilentlyContinue
      } catch { $lastErr = $_.Exception.Message }
    }
    if ($ok) {
      $kb = [int]((Get-Item $dest).Length / 1KB)
      Write-Output "$z OK $name (${kb} KB, $lic)"
      $avail[$z] = [pscustomobject]@{ f = $file; a = $auth; l = $lic; u = $u }
    } else {
      $m2 = if ($lastErr) { $lastErr } else { "no candidate downloaded" }
      Write-Output "$z FAIL $name :: $m2"
      $failed += $z
    }
  } catch {
    Write-Output "$z FAIL $name :: $($_.Exception.Message)"
    $failed += $z
  }
  Start-Sleep -Milliseconds 1000
}

# Write js\images.js (always, even if empty) — object shape { f, a, l, u }.
$keys = @()
if ($avail.Count -gt 0) { $keys = @($avail.Keys | Sort-Object { [int]$_ }) }
$lines = @()
if ($keys.Count -gt 0) {
  $lines = @($keys | ForEach-Object {
    $v = $avail[$_]
    '  ' + $_ + ': { f: "' + $v.f + '", a: "' + (Js-Esc $v.a) + '", l: "' + (Js-Esc $v.l) + '", u: "' + $v.u + '" },'
  })
}
if ($lines.Count -gt 0) { $lines[-1] = $lines[-1].TrimEnd(",") }
$head = "/* element photos + licenses: z -> { f: file, a: author, l: license, u: source } */`nwindow.ELIMAGES = {`n"
$tail = "`n};`n"
$body = ""; for ($i = 0; $i -lt $lines.Count; $i++) { if ($i -gt 0) { $body += ",`n" }; $body += $lines[$i] }
$content = $head + $body + $tail
Set-Content -Path (Join-Path $base "js\images.js") -Value $content -Encoding utf8

Write-Output "DONE: $($avail.Count)/118 images"
if ($failed.Count -gt 0) { Write-Output "Failed z: " + ($failed -join ", ") }

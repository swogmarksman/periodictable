# One-shot metadata-only fetch (no image download) for the two manually-placed files.
$ErrorActionPreference = "Stop"
$hdrs = @{ "User-Agent" = "PeriodicTableWebApp/1.0 (personal static site, one-time image cache)" }
function Clean-Text([string]$t) {
  if ($null -eq $t) { return "" }
  $t = $t -replace '<[^>]+>', ' '
  return [regex]::Replace($t, '\s+', ' ').Trim()
}
$items = @(
  @{ host = "commons.wikimedia.org"; name = "Promethium_Metal_Buttons_(cropped).png" },
  @{ host = "en.wikipedia.org"; name = "Hf-crystal_bar.jpg" }
)
foreach ($m in $items) {
  try {
    $url = "https://" + $m.host + "/w/api.php?action=query&format=json&prop=imageinfo&iiprop=extmetadata&titles=" + [uri]::EscapeDataString("File:" + $m.name)
    $j = Invoke-RestMethod -Uri $url -Headers $hdrs -TimeoutSec 30
    $pages = $j.query.pages
    $pid_ = ($pages | Get-Member -MemberType NoteProperty | Select-Object -First 1 -ExpandProperty Name)
    $ii = $pages."$pid_".imageinfo
    if ($ii -is [array]) { $ii = $ii[0] }
    $em = $ii.extmetadata
    $lic = if ($em.LicenseShortName.value) { Clean-Text $em.LicenseShortName.value } else { "" }
    $art = if ($em.Artist.value) { Clean-Text $em.Artist.value } else { "" }
    Write-Output "NAME=" + $m.name
    Write-Output "LIC=" + $lic
    Write-Output "ART=" + $art
  } catch {
    Write-Output "NAME=" + $m.name
    Write-Output "FAIL :: " + $_.Exception.Message
  }
  Start-Sleep -Seconds 5
}

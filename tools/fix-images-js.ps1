# Rewrite images.js with a comma after every entry line except the last.
$ErrorActionPreference = "Stop"
$p = "D:\AI\Claude-FPT\js\images.js"
$raw = @(Get-Content $p)
$ent = @()
foreach ($l in $raw) {
  if ($l -match '^\s*\d+: \{ f:') { $ent += $l.Trim().TrimEnd(",") }
}
if ($ent.Count -lt 2) { throw "too few entries found: $($ent.Count)" }
$out = ""
for ($i = 0; $i -lt $ent.Count; $i++) {
  if ($i -gt 0) { $out += ",`n" }
  $out += $ent[$i]
}
$head = "/* element photos + licenses: z -> { f: file, a: author, l: license, u: source } */`nwindow.ELIMAGES = {`n"
Set-Content -Path $p -Value ($head + $out + "`n};`n") -Encoding utf8
Write-Output "ENTRIES: $($ent.Count)"

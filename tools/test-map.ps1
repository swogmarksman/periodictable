# diagnostic: does [ordered] map lookup work in this PS 5.1?
$map = [ordered]@{
  61 = @{ host = "commons.wikimedia.org"; name = "TestFile.png" }
  99 = @{ host = "en.wikipedia.org";      name = "Other.jpg" }
}
foreach ($z in $map.Keys) {
  $m = $map[$z]
  Write-Output ("z=" + $z + " type=" + $z.GetType().Name)
  Write-Output ("m-null=" + ($null -eq $m) + " host=[" + $m.host + "] name=[" + $m.name + "]")
}
# also test plain array-of-arrays pattern (the planned fallback)
$items = @(
  @("61", "commons.wikimedia.org", "TestFile.png"),
  @("99", "en.wikipedia.org", "Other.jpg")
)
foreach ($it in $items) {
  Write-Output ("arr z=" + $it[0] + " host=[" + $it[1] + "] name=[" + $it[2] + "]")
}
Write-Output "TEST-DONE"

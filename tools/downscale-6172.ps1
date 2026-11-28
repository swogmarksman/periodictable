# Downscale el-061.jpg / el-072.jpg to under 1 MB (white bg for any alpha).
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

function Downscale([string]$path, [int]$maxW, [int]$q) {
  $was = (Get-Item $path).Length
  $src = [System.Drawing.Image]::FromFile($path)
  try {
    if ($src.Width -le $maxW) { $w = $src.Width; $h = $src.Height }
    else { $w = $maxW; $h = [int]([double]$src.Height * ([double]$maxW / [double]$src.Width)) }
    $bmp = New-Object System.Drawing.Bitmap($w, $h)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.Clear([System.Drawing.Color]::White)
    $g.DrawImage($src, 0, 0, $w, $h)
    $g.Dispose()
    $enc = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq "image/jpeg" }
    $ep = New-Object System.Drawing.Imaging.EncoderParameters(1)
    $ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, [long]$q)
    $tmp = $path + ".tmp"
    $bmp.Save($tmp, $enc, $ep)
    $bmp.Dispose()
    $src.Dispose()
    Move-Item -Path $tmp -Destination $path -Force
  } catch {
    try { $src.Dispose() } catch { }
    throw
  }
  Write-Output ("{0} now {1} bytes (was {2})" -f $path, (Get-Item $path).Length, $was)
}

Downscale "D:\AI\Claude-FPT\img\el-061.jpg" 1280 85
Downscale "D:\AI\Claude-FPT\img\el-072.jpg" 1280 85

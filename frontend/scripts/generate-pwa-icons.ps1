$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Drawing

$outputDir = Join-Path $PSScriptRoot "..\\public"
$sourceImagePath = Join-Path $outputDir "app-icon-source.jpg"
[System.IO.Directory]::CreateDirectory($outputDir) | Out-Null

function New-ExpenseTrackerIcon {
  param(
    [int]$Size,
    [string]$OutputPath
  )

  $sourceImage = [System.Drawing.Image]::FromFile($sourceImagePath)

  $bitmap = New-Object System.Drawing.Bitmap $Size, $Size
  $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
  $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $graphics.Clear([System.Drawing.Color]::White)

  $sourceSize = [Math]::Min($sourceImage.Width, $sourceImage.Height)
  $sourceX = [int](($sourceImage.Width - $sourceSize) / 2)
  $sourceY = [int](($sourceImage.Height - $sourceSize) / 2)
  $sourceRect = [System.Drawing.Rectangle]::new($sourceX, $sourceY, $sourceSize, $sourceSize)
  $targetRect = [System.Drawing.Rectangle]::new(0, 0, $Size, $Size)

  $graphics.DrawImage($sourceImage, $targetRect, $sourceRect, [System.Drawing.GraphicsUnit]::Pixel)

  $bitmap.Save($OutputPath, [System.Drawing.Imaging.ImageFormat]::Png)

  $graphics.Dispose()
  $bitmap.Dispose()
  $sourceImage.Dispose()
}

New-ExpenseTrackerIcon -Size 180 -OutputPath (Join-Path $outputDir "apple-touch-icon.png")
New-ExpenseTrackerIcon -Size 192 -OutputPath (Join-Path $outputDir "pwa-192.png")
New-ExpenseTrackerIcon -Size 512 -OutputPath (Join-Path $outputDir "pwa-512.png")

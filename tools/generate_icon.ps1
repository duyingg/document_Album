$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$sourcePath = Join-Path $root 'assets/branding/app-icon.png'
$background = [System.Drawing.Color]::FromArgb(24, 88, 86)

function Write-Icon([System.Drawing.Image]$source, [int]$size, [string]$path, [bool]$opaque) {
    $pixelFormat = if ($opaque) {
        [System.Drawing.Imaging.PixelFormat]::Format24bppRgb
    } else {
        [System.Drawing.Imaging.PixelFormat]::Format32bppArgb
    }

    $bitmap = [System.Drawing.Bitmap]::new($size, $size, $pixelFormat)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    try {
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        if ($opaque) { $graphics.Clear($background) }
        $graphics.DrawImage($source, 0, 0, $size, $size)
        $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $graphics.Dispose()
        $bitmap.Dispose()
    }
}

$source = [System.Drawing.Image]::FromFile($sourcePath)
try {
    $android = Join-Path $root 'android/app/src/main/res'
    $densities = @{ mdpi = 48; hdpi = 72; xhdpi = 96; xxhdpi = 144; xxxhdpi = 192 }
    foreach ($density in $densities.Keys) {
        Write-Icon $source $densities[$density] (Join-Path $android "mipmap-$density/ic_launcher.png") $false
    }

    $ios = Join-Path $root 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
    $contents = Get-Content -LiteralPath (Join-Path $ios 'Contents.json') -Raw | ConvertFrom-Json
    foreach ($entry in $contents.images) {
        if (-not $entry.filename) { continue }
        $points = [double]::Parse(($entry.size -split 'x')[0], [System.Globalization.CultureInfo]::InvariantCulture)
        $scale = [int]($entry.scale -replace 'x$', '')
        $size = [int][Math]::Round($points * $scale)
        Write-Icon $source $size (Join-Path $ios $entry.filename) $true
    }
} finally {
    $source.Dispose()
}

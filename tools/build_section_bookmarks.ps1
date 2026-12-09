param([string] $PreviewPath)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

# Draw original ribbon and icon silhouettes into the power-of-two atlas used by
# ProfessionCatalog.lua. Generate on Windows with .NET's built-in System.Drawing.
function Draw-Polygon($graphics, $color, [int[]] $coordinates) {
    $points = for ($i = 0; $i -lt $coordinates.Count; $i += 2) {
        [Drawing.Point]::new($coordinates[$i], $coordinates[$i + 1])
    }
    $brush = [Drawing.SolidBrush]::new($color)
    try { $graphics.FillPolygon($brush, [Drawing.Point[]] $points) }
    finally { $brush.Dispose() }
}

function Draw-Ribbon($graphics, [bool] $active) {
    $points = @(
        [Drawing.Point]::new(2, 6), [Drawing.Point]::new(6, 2),
        [Drawing.Point]::new(44, 2), [Drawing.Point]::new(48, 6),
        [Drawing.Point]::new(48, 156), [Drawing.Point]::new(25, 144),
        [Drawing.Point]::new(2, 156)
    )
    $bounds = [Drawing.Rectangle]::new(1, 1, 49, 157)
    if ($active) {
        $edge = [Drawing.Color]::FromArgb(251, 191, 61)
        $light = [Drawing.Color]::FromArgb(50, 36, 16)
        $dark = [Drawing.Color]::FromArgb(21, 15, 8)
    } else {
        $edge = [Drawing.Color]::FromArgb(131, 94, 44)
        $light = [Drawing.Color]::FromArgb(34, 28, 20)
        $dark = [Drawing.Color]::FromArgb(16, 13, 9)
    }
    $fill = [Drawing.Drawing2D.LinearGradientBrush]::new($bounds, $light, $dark, 90)
    $outline = [Drawing.Pen]::new($edge, 1.4)
    try {
        $outline.LineJoin = [Drawing.Drawing2D.LineJoin]::Round
        $graphics.FillPolygon($fill, [Drawing.Point[]] $points)
        $graphics.DrawPolygon($outline, [Drawing.Point[]] $points)
    } finally {
        $outline.Dispose()
        $fill.Dispose()
    }
}

function Draw-Book($graphics, $color) {
    Draw-Polygon $graphics $color @(3,7, 7,7, 7,5, 11,5, 15,7, 15,23, 10,20, 7,20, 7,22, 3,23)
    Draw-Polygon $graphics $color @(29,7, 25,7, 25,5, 21,5, 17,7, 17,23, 22,20, 25,20, 25,22, 29,23)
    Draw-Polygon $graphics $color @(3,24, 10,22, 16,25, 22,22, 29,24, 29,26, 22,25, 16,28, 10,25, 3,26)
}

function Draw-Professions($graphics, $color) {
    Draw-Polygon $graphics $color @(2,8, 24,8, 24,11, 19,13, 17,18, 19,21, 23,23, 23,25, 7,25, 7,23, 11,20, 12,15, 6,13)
    Draw-Polygon $graphics $color @(25,15, 30,15, 30,17, 29,17, 29,20, 32,26, 31,28, 24,28, 23,26, 26,20, 26,17, 25,17)
}

$atlas = [Drawing.Bitmap]::new(128, 256, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
$graphics = [Drawing.Graphics]::FromImage($atlas)
$graphics.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
$root = Split-Path -Parent $PSScriptRoot
try {
    Draw-Ribbon $graphics $false
    $graphics.TranslateTransform(64, 0)
    Draw-Ribbon $graphics $true
    $graphics.ResetTransform()
    $graphics.TranslateTransform(0, 176)
    Draw-Book $graphics ([Drawing.Color]::White)
    $graphics.TranslateTransform(32, 0)
    Draw-Professions $graphics ([Drawing.Color]::White)
    $graphics.Flush()

    $path = Join-Path $root 'Foreverpedia/Media/SectionBookmarks.tga'
    $writer = [IO.BinaryWriter]::new([IO.File]::Create($path))
    try {
        # Uncompressed true color, BGRA pixels, top-left origin and 8 alpha bits.
        $writer.Write([byte[]] @(0,0,2, 0,0,0,0,0, 0,0,0,0, 128,0,0,1, 32,40))
        for ($y = 0; $y -lt $atlas.Height; $y++) {
            for ($x = 0; $x -lt $atlas.Width; $x++) {
                $pixel = $atlas.GetPixel($x, $y)
                $writer.Write([byte[]] @($pixel.B, $pixel.G, $pixel.R, $pixel.A))
            }
        }
    } finally { $writer.Dispose() }

    if ($PreviewPath) {
        $preview = [Drawing.Bitmap]::new(356, 346)
        $view = [Drawing.Graphics]::FromImage($preview)
        $font = [Drawing.Font]::new('Georgia', 12, [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
        $format = [Drawing.StringFormat]::new()
        $format.Alignment = [Drawing.StringAlignment]::Center
        $format.LineAlignment = [Drawing.StringAlignment]::Center
        $localization = Get-Content -Raw -Encoding UTF8 (Join-Path $root 'Foreverpedia/Localization.lua')
        $labels = [regex]::Matches($localization, 'catalog_items_tab = "([^"]+)", catalog_professions_tab = "([^"]+)"')
        try {
            $view.Clear([Drawing.Color]::FromArgb(16, 12, 8))
            $view.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
            $view.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $view.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
            for ($column = 0; $column -lt 4; $column++) {
                $rail = 20 + 84 * $column
                $panelEdge = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(60, 42, 19))
                try { $view.FillRectangle($panelEdge, $rail + 50, 20, 1, 306) }
                finally { $panelEdge.Dispose() }
                for ($tab = 0; $tab -lt 2; $tab++) {
                    $top = @(20, 166)[$tab]
                    $height = @(132, 160)[$tab]
                    $active = $column % 2 -eq $tab
                    $left = if ($active) { $rail - 5 } else { $rail }
                    $sourceX = if ($active) { 64 } else { 0 }
                    $color = if ($active) { [Drawing.Color]::FromArgb(242, 184, 69) }
                        else { [Drawing.Color]::FromArgb(179, 168, 145) }
                    $view.DrawImage($atlas, [Drawing.Rectangle]::new($left, $top, 50, $height),
                        $sourceX, 0, 50, 160, [Drawing.GraphicsUnit]::Pixel)
                    $view.TranslateTransform($left + 10, $top + 10)
                    if ($tab -eq 0) { Draw-Book $view $color } else { Draw-Professions $view $color }
                    $view.ResetTransform()
                    $brush = [Drawing.SolidBrush]::new($color)
                    try {
                        $view.TranslateTransform($left + 25, $top + ($height + 33) / 2)
                        $view.RotateTransform(90)
                        $view.DrawString($labels[[math]::Floor($column / 2)].Groups[$tab + 1].Value,
                            $font, $brush, [Drawing.PointF]::new(0, 0), $format)
                    } finally {
                        $view.ResetTransform()
                        $brush.Dispose()
                    }
                }
            }
            $preview.Save($PreviewPath, [Drawing.Imaging.ImageFormat]::Png)
        } finally {
            $format.Dispose()
            $font.Dispose()
            $view.Dispose()
            $preview.Dispose()
        }
    }
} finally {
    $graphics.Dispose()
    $atlas.Dispose()
}

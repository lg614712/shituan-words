Add-Type -AssemblyName System.Drawing

function New-IconBitmap([int]$size, [bool]$drawGlyph) {
  $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'
  $g.TextRenderingHint = 'AntiAliasGridFit'
  $g.Clear([System.Drawing.Color]::Transparent)

  $pad = [double]$size * 0.02
  $rect = New-Object System.Drawing.RectangleF($pad, $pad, ($size - 2*$pad), ($size - 2*$pad))
  $r = [double]$size * 0.24
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $path.AddArc($rect.X, $rect.Y, 2*$r, 2*$r, 180, 90)
  $path.AddArc($rect.Right - 2*$r, $rect.Y, 2*$r, 2*$r, 270, 90)
  $path.AddArc($rect.Right - 2*$r, $rect.Bottom - 2*$r, 2*$r, 2*$r, 0, 90)
  $path.AddArc($rect.X, $rect.Bottom - 2*$r, 2*$r, 2*$r, 90, 90)
  $path.CloseFigure()

  $c1 = [System.Drawing.Color]::FromArgb(255, 255, 138, 152)
  $c2 = [System.Drawing.Color]::FromArgb(255, 168, 92, 242)
  $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, $c1, $c2, 45.0)
  $g.FillPath($brush, $path)

  if ($size -ge 32) {
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(60, 255, 255, 255), ([double]$size * 0.012))
    $g.DrawPath($pen, $path)
    $pen.Dispose()
  }

  # 右侧留白，放一个半透明星点，呼应 WORDS & STARS
  if ($drawGlyph) {
    $starBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(120, 255, 255, 255))
    $sr = [double]$size * 0.055
    $g.FillEllipse($starBrush, ($size * 0.70 - $sr), ($size * 0.24 - $sr), 2*$sr, 2*$sr)
    $sr2 = [double]$size * 0.032
    $g.FillEllipse($starBrush, ($size * 0.80 - $sr2), ($size * 0.35 - $sr2), 2*$sr2, 2*$sr2)
    $starBrush.Dispose()

    $txt = "屿"
    $fsz = [double]$size * 0.52
    $font = New-Object System.Drawing.Font("Microsoft YaHei", $fsz, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
    $sf = New-Object System.Drawing.StringFormat
    $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
    $tb = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $tRect = New-Object System.Drawing.RectangleF(0, 0, ($size * 0.86), $size)
    $g.DrawString($txt, $font, $tb, $tRect, $sf)
    $font.Dispose(); $tb.Dispose(); $sf.Dispose()
  }

  $brush.Dispose(); $path.Dispose(); $g.Dispose()
  return $bmp
}

$out = Join-Path $env:TEMP 'wv2\app.ico'
$sizes = @(256, 64, 48, 32, 16)
$pngs = @()
foreach ($s in $sizes) {
  $bmp = New-IconBitmap -size $s -drawGlyph ($s -ge 32)
  $ms = New-Object System.IO.MemoryStream
  $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
  $pngs += ,@($s, $ms.ToArray())
  $bmp.Dispose(); $ms.Dispose()
}

$fs = [System.IO.File]::Create($out)
$bw = New-Object System.IO.BinaryWriter($fs)
$bw.Write([UInt16]0); $bw.Write([UInt16]1); $bw.Write([UInt16]$sizes.Count)
$offset = 6 + 16 * $sizes.Count
foreach ($p in $pngs) {
  $sz = $p[0]; $data = $p[1]
  $b = if ($sz -ge 256) { 0 } else { $sz }
  $bw.Write([Byte]$b); $bw.Write([Byte]$b)
  $bw.Write([Byte]0); $bw.Write([Byte]0)
  $bw.Write([UInt16]1); $bw.Write([UInt16]32)
  $bw.Write([UInt32]$data.Length); $bw.Write([UInt32]$offset)
  $offset += $data.Length
}
foreach ($p in $pngs) { $bw.Write($p[1]) }
$bw.Flush(); $bw.Close(); $fs.Close()
"ico written: $out (" + (Get-Item $out).Length + " bytes)"
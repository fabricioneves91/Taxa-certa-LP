# Gera os ícones PNG do app (mesmo desenho de app/icons/icon.svg) com GDI+.
# Uso: powershell -File scripts\mkicons.ps1 -Dir <pasta do projeto>
param([string]$Dir)
Add-Type -AssemblyName System.Drawing
function New-Icon([int]$S, [double]$Scale, [bool]$Round, [string]$Out) {
  $bmp = New-Object Drawing.Bitmap $S, $S
  $g = [Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'; $g.PixelOffsetMode = 'HighQuality'
  $g.Clear([Drawing.Color]::Transparent)
  $shape = New-Object Drawing.Drawing2D.GraphicsPath
  if ($Round) {
    $r = $S * 112 / 512; $d = 2 * $r
    $shape.AddArc(0, 0, $d, $d, 180, 90); $shape.AddArc($S - $d, 0, $d, $d, 270, 90)
    $shape.AddArc($S - $d, $S - $d, $d, $d, 0, 90); $shape.AddArc(0, $S - $d, $d, $d, 90, 90); $shape.CloseFigure()
  } else { $shape.AddRectangle((New-Object Drawing.RectangleF 0, 0, $S, $S)) }
  # fundo escuro com brilho violeta no canto superior esquerdo (igual à logo do site)
  $g.FillPath((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(255, 12, 12, 16))), $shape)
  $g.SetClip($shape)
  $glow = New-Object Drawing.Drawing2D.GraphicsPath
  $gr = $S * 0.95; $glow.AddEllipse([float]($S * 0.35 - $gr), [float]($S * 0.30 - $gr), [float](2 * $gr), [float](2 * $gr))
  $pb = New-Object Drawing.Drawing2D.PathGradientBrush $glow
  $pb.CenterPoint = New-Object Drawing.PointF ([float]($S * 0.35)), ([float]($S * 0.30))
  $pb.CenterColor = [Drawing.Color]::FromArgb(255, 58, 47, 110)
  $pb.SurroundColors = @([Drawing.Color]::FromArgb(0, 12, 12, 16))
  $g.FillPath($pb, $glow)
  # desenho da logo em coordenadas 44x44, centralizado
  $k = $S / 512 * $Scale
  $tx = { param($x) [float]($S / 2 + ($x - 22) * $k) }
  $line = @(@(11, 33.5), @(18, 27.5), @(22, 30.5), @(33, 20.5)) | ForEach-Object { New-Object Drawing.PointF (& $tx $_[0]), (& $tx $_[1]) }
  $pur = [Drawing.Color]::FromArgb(255, 139, 114, 255)
  foreach ($i in 6..1) {   # halo suave da linha
    $p = New-Object Drawing.Pen ([Drawing.Color]::FromArgb(14, 139, 114, 255)), ([float](2.6 * $k + $i * 2.2 * $k))
    $p.StartCap = 'Round'; $p.EndCap = 'Round'; $p.LineJoin = 'Round'; $g.DrawLines($p, $line)
  }
  $w = New-Object Drawing.Pen ([Drawing.Color]::White), ([float](3.1 * $k)); $w.StartCap = 'Round'; $w.EndCap = 'Round'
  $g.DrawLine($w, (& $tx 13), (& $tx 14), (& $tx 31), (& $tx 14))
  $g.DrawLine($w, (& $tx 22), (& $tx 14), (& $tx 22), (& $tx 31))
  $p = New-Object Drawing.Pen $pur, ([float](2.6 * $k)); $p.StartCap = 'Round'; $p.EndCap = 'Round'; $p.LineJoin = 'Round'
  $g.DrawLines($p, $line)
  $bmp.Save($Out, [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()
  "$Out"
}
$o = "$Dir\app\icons"
New-Icon 192 8.6 $true  "$o\icon-192.png"
New-Icon 512 8.6 $true  "$o\icon-512.png"
New-Icon 512 6.4 $false "$o\icon-maskable-512.png"
New-Icon 180 7.6 $false "$o\apple-touch-icon.png"

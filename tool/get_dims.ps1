Add-Type -AssemblyName System.Drawing
$pages = @(1, 2, 3, 50, 300, 604)
foreach ($p in $pages) {
    $path = "d:\moamen_app\assets\data\quran_images\$p.png"
    $img = [System.Drawing.Image]::FromFile($path)
    Write-Host "Page $p : $($img.Width) x $($img.Height)"
    $img.Dispose()
}

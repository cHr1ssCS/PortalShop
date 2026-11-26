param(
  [Parameter(Mandatory = $true)]
  [string]$Version
)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$tocPath = Join-Path $root 'PortalShop.toc'
$toc = Get-Content $tocPath -Raw
$luaFiles = ($toc -split "`r?`n") | ForEach-Object { $_.Trim() } | Where-Object { $_ -like '*.lua' }
$files = @('PortalShop.toc') + $luaFiles + @('README.md', 'CHANGELOG.md', 'LICENSE', 'Libs\Ace3-LICENSE.txt')

$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force $dist | Out-Null
$zipPath = Join-Path $dist "PortalShop-$Version.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath -Confirm:$false }

Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$stream = [System.IO.File]::Open($zipPath, [System.IO.FileMode]::Create)
$count = 0
$archive = New-Object System.IO.Compression.ZipArchive($stream, [System.IO.Compression.ZipArchiveMode]::Create)
try {
  foreach ($file in $files) {
    $text = Get-Content (Join-Path $root $file) -Raw
    $text = $text.Replace('@project-version@', $Version)
    $entry = $archive.CreateEntry("PortalShop/$($file.Replace('\', '/'))",[System.IO.Compression.CompressionLevel]::Optimal)
    $writer = New-Object System.IO.StreamWriter($entry.Open(), (New-Object System.Text.UTF8Encoding($false)))
    $writer.Write($text)
    $writer.Dispose()
  }
  foreach ($folder in @('fonts', 'media')) {
    foreach ($asset in Get-ChildItem (Join-Path $root $folder) -File) {
      [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $asset.FullName, "PortalShop/$folder/$($asset.Name)") | Out-Null
      $count++
    }
  }
} finally {
  $archive.Dispose()
  $stream.Dispose()
}

Write-Output "$zipPath ($($files.Count + $count) files)"

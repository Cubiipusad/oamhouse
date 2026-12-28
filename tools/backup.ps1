[CmdletBinding()]
param(
    [ValidatePattern('^[a-zA-Z0-9 _-]+$')][string]$Label='Snapshot',
    [string]$Destination,
    [switch]$IncludeReview
)
# Run from any folder. Godot regenerates the .godot cache on import.
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$project=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
if (!(Test-Path -LiteralPath (Join-Path $project 'project.godot'))) {throw 'Missing project.godot'}
if (!$Destination) {$Destination=Join-Path (Split-Path -Parent $project) 'OAM House backups'}
[IO.Directory]::CreateDirectory($Destination) | Out-Null
$folder=(Resolve-Path -LiteralPath $Destination).Path
$stamp=[DateTime]::UtcNow.ToString('yyyy-MM-dd HHmmss')
$file=Join-Path $folder ("OAM House $stamp UTC - $Label.zip")
$items=@(Get-ChildItem -LiteralPath $project -Force -File | Where-Object {$_.Extension -in '.gd','.gdshader','.gdshaderinc','.godot','.md','.uid','.tscn','.cfg','.tres','.res','.gdextension' -or $_.Name -eq '.gitignore'})
foreach ($subfolder in @('art','rooms','interface','tools','review')) {
    $items+=Get-ChildItem -LiteralPath (Join-Path $project $subfolder) -Recurse -Force -File | Where-Object { $_.FullName -notmatch '\\__pycache__\\' -and $_.Extension -notin '.log','.tmp','.bak','.pyc' }
}
foreach ($relative in @('Windows\.gdignore','Windows\Notices.txt','Linux\.gdignore','Edition 03\.gdignore','Edition 04\.gdignore','Edition 05\.gdignore')) {
    if(Test-Path -LiteralPath (Join-Path $project $relative)) {$items+=Get-Item -LiteralPath (Join-Path $project $relative) -Force}
}
if ($IncludeReview) {
    foreach ($edition in @('Edition 03','Edition 04','Edition 05')) {
        $dir = Join-Path $project $edition
        if (Test-Path -LiteralPath $dir) {
            $items+=Get-ChildItem -LiteralPath $dir -Force -Recurse -File | Where-Object {$_.Name -ne '.gdignore'}
        }
    }
}
if (($items.Name -notcontains 'house.gd') -or ($items.Name -notcontains 'project.godot')) {throw 'Project not found'}
$archive=[IO.Compression.ZipFile]::Open($file,[IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($source in $items) {
        $path='OAM House/'+$source.FullName.Substring($project.Length+1).Replace('\','/')
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,$source.FullName,$path,[IO.Compression.CompressionLevel]::Optimal) | Out-Null
    }
} finally { $archive.Dispose() }
$archive=[IO.Compression.ZipFile]::OpenRead($file)
try {
    if ($archive.Entries.Count -ne $items.Count) {throw 'File count mismatch'}
    foreach($entry in $archive.Entries) {
        $stream=$entry.Open()
        try { $stream.CopyTo([IO.Stream]::Null) } finally { $stream.Dispose() }
    }
} finally { $archive.Dispose() }
$sum=(Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
[IO.File]::WriteAllText($file+'.sha256',($sum+'  '+(Split-Path -Leaf $file)+[Environment]::NewLine))
Write-Output ("Verified "+$items.Count+" entries in "+$file)
Write-Output ("SHA256 "+$sum)

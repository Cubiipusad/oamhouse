param([Parameter(ValueFromRemainingArguments=$true)][string[]]$ArgList)
$ErrorActionPreference = "Stop"
$engine = $env:GODOT_BIN
if (!$engine) {
    foreach ($bin in @("godot","godot4","Godot_v4.7.2-stable_win64_console.exe")) {
        $found = Get-Command -Name $bin -CommandType Application -ErrorAction SilentlyContinue
        if ($found) { $engine = ($found | Select-Object -First 1).Source; break }
    }
}
if (!$engine) {
    $documents = [Environment]::GetFolderPath([Environment+SpecialFolder]::MyDocuments)
    foreach ($file in @("Godot_v4.7.2-stable_win64_console.exe","Godot_v4.7.2-stable_win64.exe")) {
        $bin = Join-Path $documents $file
        if (Test-Path -LiteralPath $bin -PathType Leaf) { $engine = $bin; break }
    }
}
if (!$engine) { throw "Set GODOT_BIN to the full path of your Godot executable." }
Push-Location (Join-Path $PSScriptRoot "..")
try { & $engine @ArgList } finally { Pop-Location }

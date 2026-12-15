# Copies final art from a source folder into assets/ with the right names (Windows).
# Usage: powershell -ExecutionPolicy Bypass -File tools\import_art.ps1 -Source "C:\path\to\game-art\final"
# Understands: oguri_neutral.png, oguri-smug.png, oguri\shocked.png -> assets\characters\oguri\<expr>.png
#              bg_tok.png or tok.png (anything that is not a character) -> assets\bg\tok.png
param([Parameter(Mandatory = $true)][string]$Source)
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$ids = (Get-Content data/characters.json -Raw | ConvertFrom-Json).PSObject.Properties.Name
$exprs = @((Get-Content data/art.json -Raw | ConvertFrom-Json).expressions) + @("smile", "surprised", "sad", "serious")
$copied = 0; $skipped = 0
Get-ChildItem -Path $Source -Recurse -File -Filter *.png | ForEach-Object {
	$stem = $_.BaseName.ToLower()
	$parent = $_.Directory.Name.ToLower()
	$dest = $null
	foreach ($id in $ids) {
		foreach ($e in $exprs) {
			if ($stem -eq "${id}_$e" -or $stem -eq "${id}-$e" -or ($parent -eq $id -and $stem -eq $e)) { $dest = "assets/characters/$id/$e.png" }
		}
	}
	if (-not $dest) {
		$bg = $stem -replace '^bg[_-]', ''
		if ($bg -match '^[a-z0-9_]+$') { $dest = "assets/bg/$bg.png" }
	}
	if (-not $dest) { Write-Host "skipped (name not understood): $($_.FullName)"; $script:skipped++; return }
	New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
	Copy-Item $_.FullName $dest -Force
	Write-Host "$($_.FullName) -> $dest"
	$script:copied++
}
Write-Host "Copied $copied file(s), skipped $skipped. Open the project in Godot once so it imports the new art."

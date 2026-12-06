$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$env:PATH = "$env:USERPROFILE\.rokit\bin;$env:PATH"

Push-Location $root
try {
	rojo build default.project.json -o Crownfall.rbxlx
	if ($LASTEXITCODE -ne 0) { throw "rojo build failed" }
	Write-Host "Built $root\Crownfall.rbxlx"
}
finally {
	Pop-Location
}

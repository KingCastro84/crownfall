$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$env:PATH = "$env:USERPROFILE\.rokit\bin;$env:PATH"

Push-Location $root
try {
	rojo serve default.project.json
	if ($LASTEXITCODE -ne 0) { throw "rojo serve exited with an error" }
}
finally {
	Pop-Location
}

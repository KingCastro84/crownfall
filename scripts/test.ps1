$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$env:PATH = "$env:USERPROFILE\.rokit\bin;$env:PATH"

Push-Location $root
try {
	lune run tests/run.luau
	if ($LASTEXITCODE -ne 0) { throw "tests failed" }
}
finally {
	Pop-Location
}

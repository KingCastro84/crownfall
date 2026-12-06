--!strict

-- Shared greeting used by the M0 boot check. Both realms require this module
-- so a successful print proves Rojo mapping and shared module loading work.

local Hello = {}

function Hello.greet(origin: string): string
	return string.format("[Crownfall] Hello from %s", origin)
end

return Hello

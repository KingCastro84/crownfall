local process = require("@lune/process")
local Harness = require("./support/Harness")

require("./smoke.spec")

local failed = Harness.run()
if failed > 0 then
	process.exit(1)
end

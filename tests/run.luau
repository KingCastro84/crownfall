local process = require("@lune/process")
local Harness = require("./support/Harness")

require("./Syntax.spec")
require("./smoke.spec")
require("./Domain/Chronicle.spec")
require("./Domain/CreatureData.spec")
require("./Domain/Inventory.spec")
require("./Domain/Migrations.spec")
require("./Domain/PlayerData.spec")
require("./Services/DataService.spec")
require("./Services/ChronicleService.spec")
require("./Dev/DevHarness.spec")

local failed = Harness.run()
if failed > 0 then
	process.exit(1)
end

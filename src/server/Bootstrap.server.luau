--!strict

-- Server entry point. Wires real Roblox implementations into the injectable
-- services, registers the Studio dev harness, then starts loading players.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Hello = require(Shared:WaitForChild("Hello"))

local Domain = Shared:WaitForChild("Domain")
local Chronicle = require(Domain:WaitForChild("Chronicle"))
local CreatureData = require(Domain:WaitForChild("CreatureData"))
local Inventory = require(Domain:WaitForChild("Inventory"))
local Migrations = require(Domain:WaitForChild("Migrations"))
local PlayerData = require(Domain:WaitForChild("PlayerData"))

local Services = script.Parent:WaitForChild("Services")
local Packages = script.Parent:WaitForChild("Packages")
local Dev = script.Parent:WaitForChild("Dev")

local ProfileStore = require(Packages:WaitForChild("ProfileStore"))
local DataService = require(Services:WaitForChild("DataService"))
local ChronicleService = require(Services:WaitForChild("ChronicleService"))
local DevHarness = require(Dev:WaitForChild("DevHarness"))

local function log(message: string, ...: any)
	print(message, ...)
end

local function generateId(): string
	return HttpService:GenerateGUID(false)
end

local dataService = DataService.new({
	Config = Config,
	ProfileStore = ProfileStore,
	PlayerData = PlayerData,
	CreatureData = CreatureData,
	Chronicle = Chronicle,
	Inventory = Inventory,
	Migrations = Migrations,
	MigrationRegistry = Migrations.Registry,
	Players = Players,
	BindToClose = function(callback: () -> ())
		game:BindToClose(callback)
	end,
	Wait = task.wait,
	Now = os.time,
	GenerateId = generateId,
	Log = log,
	Kick = function(player: any, message: string)
		player:Kick(message)
	end,
})

local chronicleService = ChronicleService.new({
	DataService = dataService,
	Chronicle = Chronicle,
	Now = os.time,
	MaxEvents = Config.Data.MaxChronicleEvents,
	Log = log,
})

DevHarness.start({
	Config = Config,
	DataService = dataService,
	ChronicleService = chronicleService,
	PlayerData = PlayerData,
	CreatureData = CreatureData,
	GenerateId = generateId,
	Now = os.time,
	IsStudio = function(): boolean
		return RunService:IsStudio()
	end,
	Log = log,
})

dataService:start()

print(Hello.greet("server"))
log(string.format("[Crownfall] data schema v%d ready", Config.Data.SchemaVersion))

--!strict

-- Every tuning number in Crownfall lives here. Gameplay code reads Config;
-- it never hardcodes a balance value. Provisional values are marked.

local Config = {}

-- Persistence and data safety.
Config.Data = {
	StoreName = "Crownfall_PlayerData",
	SchemaVersion = 1,

	-- Loading is retried because ProfileStore can briefly return nil while a
	-- previous server is handing the session lock over.
	LoadAttempts = 3,
	LoadRetryDelaySeconds = 2,
	ShutdownTimeoutSeconds = 20,

	-- Safety cap. The Chronicle is append-only, so overflow is an error rather
	-- than a silent deletion of history.
	MaxChronicleEvents = 500,

	LoadFailedMessage = "Your save data could not be loaded. Please rejoin.",
	CorruptDataMessage = "Your save data could not be read safely, so it was left untouched. Please contact support.",
	SessionLostMessage = "Your data session ended. Please rejoin.",
}

-- Creature defaults and hard limits.
Config.Creature = {
	DefaultHunger = 100,
	MaxHunger = 100,
	DefaultBond = 0,
	DefaultGrowth = 0,
	MaxGrowth = 100,
	DefaultLevel = 1,
	MaxInjuries = 2,
}

-- Personality shapes food preference. Keys must match CreatureData.Personalities.
Config.Creature.FoodPreferenceByPersonality = {
	Fierce = { favorite = "Meat", disliked = "Plant" },
	Loyal = {},
	Greedy = { favorite = "NestScrap" },
	Timid = { favorite = "Plant", disliked = "Meat" },
}

-- Pet-stage pacing. Provisional until the M3 feed-loop prototype is played.
-- 8-12 meals with ~10% growth each, first meal under a minute.
Config.Feeding = {
	TargetMealCountMin = 8,
	TargetMealCountMax = 12,
	GrowthPerMealPercent = 10,
	FirstMealTargetSeconds = 60,
}

-- Inventory capacities. Provisional until the M3 feed-loop prototype.
Config.Inventory = {
	CarrySlots = 6,
	LarderSlots = 8,
}

-- Developer-only switches. These must never be enabled in a live place.
Config.Debug = {
	DevHarness = true,
	CreatePlaceholderCreature = true,
}

return Config

--!strict

-- Studio-only harness for the Milestone 1 checkpoint. It creates one
-- placeholder creature per profile and appends a session event, so a rejoin
-- proves that the profile, the creature, and the Chronicle all persisted.
--
-- Gated twice: Config.Debug.DevHarness and RunService:IsStudio(). It must never
-- run in the live place.

local DevHarness = {}

export type Dependencies = {
	Config: any,
	DataService: any,
	ChronicleService: any,
	PlayerData: any,
	CreatureData: any,
	GenerateId: () -> string,
	Now: () -> number,
	IsStudio: () -> boolean,
	Log: (message: string, ...any) -> (),
}

local function firstCreature(data: any): any?
	if data.activeCreatureId ~= nil then
		local active = data.creatures[data.activeCreatureId]
		if active ~= nil then
			return active
		end
	end
	for _, creature in data.creatures do
		return creature
	end
	return nil
end

function DevHarness.start(deps: Dependencies)
	if not deps.Config.Debug.DevHarness then
		return
	end
	if not deps.IsStudio() then
		return
	end

	deps.DataService:onProfileLoaded(function(player: any, data: any)
		local creature = firstCreature(data)

		if creature == nil and deps.Config.Debug.CreatePlaceholderCreature then
			local preference = deps.Config.Creature.FoodPreferenceByPersonality["Loyal"] or {}
			local created, newCreature, createErr = deps.CreatureData.new({
				id = deps.GenerateId(),
				ownerUserId = player.UserId,
				name = "Placeholder",
				personality = "Loyal",
				now = deps.Now(),
				hunger = deps.Config.Creature.DefaultHunger,
				bond = deps.Config.Creature.DefaultBond,
				growth = deps.Config.Creature.DefaultGrowth,
				level = deps.Config.Creature.DefaultLevel,
				foodPreference = preference,
			})
			if not created then
				deps.Log(string.format("[DevHarness] could not create a creature: %s", tostring(createErr)))
				return
			end

			local added, addErr = deps.PlayerData.addCreature(data, newCreature, deps.Now())
			if not added then
				deps.Log(string.format("[DevHarness] could not add the creature: %s", tostring(addErr)))
				return
			end

			deps.PlayerData.setActiveCreature(data, newCreature.id, deps.Now())
			creature = newCreature
			deps.Log(string.format("[DevHarness] created placeholder creature %s", newCreature.id))
		end

		if creature == nil then
			deps.Log("[DevHarness] profile has no creature and creation is disabled")
			return
		end

		local logged, logErr = deps.ChronicleService:log(creature.id, "DevSession", {
			place = "studio",
			userId = player.UserId,
		})
		if not logged then
			deps.Log(string.format("[DevHarness] chronicle log failed: %s", tostring(logErr)))
		end

		-- Print the checkpoint line before saving so a slow save cannot hide it.
		deps.Log(
			string.format(
				"[DevHarness] creature=%s stage=%s level=%d hunger=%d bond=%d chronicle=%d",
				creature.id,
				creature.stage,
				creature.level,
				creature.hunger,
				creature.bond,
				#creature.chronicle
			)
		)

		-- Force a save so the checkpoint survives even an abrupt server stop.
		local saved = deps.DataService:save(player)
		if not saved then
			deps.Log("[DevHarness] save request was rejected")
		end
	end)
end

return DevHarness

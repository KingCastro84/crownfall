--!strict

-- Canonical shapes for persisted data and cross-realm payloads.
-- The Domain modules keep small structural types of their own so they stay
-- dependency-free; these are the full contracts used by services and UI.

local Types = {}

export type Personality = "Fierce" | "Loyal" | "Greedy" | "Timid"
export type Stage = "Pet" | "Beast"
export type FoodKind = "Plant" | "Meat" | "NestScrap"

export type FoodPreference = {
	favorite: FoodKind?,
	disliked: FoodKind?,
}

export type FoodStack = {
	itemId: string,
	quantity: number,
}

export type Injury = {
	id: string,
	at: number,
	cause: string?,
}

export type ChronicleEvent = {
	id: number,
	type: string,
	at: number,
	details: { [string]: any }?,
}

export type Creature = {
	id: string,
	ownerUserId: number,
	name: string,
	personality: Personality,
	stage: Stage,
	level: number,
	hunger: number,
	bond: number,
	growth: number,
	foodPreference: FoodPreference,
	injuries: { Injury },
	chronicle: { ChronicleEvent },
	nextChronicleId: number,
	createdAt: number,
	updatedAt: number,
}

export type PlayerData = {
	schemaVersion: number,
	ownerUserId: number,
	createdAt: number,
	updatedAt: number,
	firstKingdomClaimed: boolean,
	tutorial: {
		step: number,
		flags: { [string]: boolean },
	},
	foodInventory: { FoodStack },
	larder: { FoodStack },
	creatures: { [string]: Creature },
	activeCreatureId: string?,
}

return Types

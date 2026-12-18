-- Shared diner/runtime types used by server snapshots and client HUD.
export type InventoryMap = { [string]: number }

export type UpgradeLevels = { [string]: number }

export type PlayerSnapshot = {
	cash: number,
	tier: number,
	inventory: InventoryMap,
	stock: InventoryMap,
	upgrades: UpgradeLevels,
	onboardingStep: number,
	plotId: number?,
	carryUsed: number,
	carryCapacity: number,
	stockCapacity: number,
	maxCustomers: number,
	driveThruUnlocked: boolean,
	autoServe: boolean,
	passes: {
		DoubleCash: boolean,
		AutoServe: boolean,
		VIP: boolean,
	},
	offlineEarnings: number,
	firstSale: boolean,
}

export type CookSessionPayload = {
	sessionId: string,
	station: string,
	period: number,
	greenMin: number,
	greenMax: number,
	timeout: number,
	batch: number,
}

return {}

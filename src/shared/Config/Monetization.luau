-- Placeholder monetization IDs. Replace 0 with real IDs after the experience is published.
-- Game passes and developer products are created in the Creator Dashboard.
local Monetization = {
	Passes = {
		DoubleCash = {
			id = 0, -- PLACEHOLDER: 2x Cash game pass
			key = "DoubleCash",
			name = "2x Cash",
			description = "Double cash from every sale.",
			kind = "Pass",
		},
		AutoServe = {
			id = 0, -- PLACEHOLDER: Auto-Serve game pass
			key = "AutoServe",
			name = "Express Cashier",
			description = "Customers tip 30% more and arrive 25% faster, and drive-thru cars are served automatically.",
			kind = "Pass",
		},
		VIP = {
			id = 0, -- PLACEHOLDER: VIP game pass
			key = "VIP",
			name = "VIP",
			description = "VIP sign flair and a small permanent cash boost.",
			kind = "Pass",
		},
	},

	Products = {
		SmallCashPack = {
			id = 0, -- PLACEHOLDER: Small Cash Pack developer product
			key = "SmallCashPack",
			name = "Small Cash Pack",
			description = "Instant cash to restock the diner.",
			kind = "Product",
			cash = 250,
		},
		BigCashPack = {
			id = 0, -- PLACEHOLDER: Big Cash Pack developer product
			key = "BigCashPack",
			name = "Big Cash Pack",
			description = "A bigger cash bundle for upgrades.",
			kind = "Product",
			cash = 1200,
		},
		InstantRestock = {
			id = 0, -- PLACEHOLDER: Instant Restock developer product
			key = "InstantRestock",
			name = "Instant Restock",
			description = "Fill the serving counter with burgers and fries.",
			kind = "Product",
			restock = true,
		},
	},
}

function Monetization.GetPassById(id: number)
	for _, pass in Monetization.Passes do
		if pass.id == id and id ~= 0 then
			return pass
		end
	end
	return nil
end

function Monetization.GetProductById(id: number)
	for _, product in Monetization.Products do
		if product.id == id and id ~= 0 then
			return product
		end
	end
	return nil
end

function Monetization.GetPass(key: string)
	return Monetization.Passes[key]
end

function Monetization.GetProduct(key: string)
	return Monetization.Products[key]
end

return Monetization

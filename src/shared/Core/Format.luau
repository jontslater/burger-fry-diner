-- Shared number formatting for cash and short HUD labels.
local Format = {}

function Format.Cash(amount: number): string
	local n = math.floor((amount or 0) + 0.5)
	local sign = if n < 0 then "-" else ""
	n = math.abs(n)
	if n >= 1_000_000_000 then
		return string.format("%s$%.1fB", sign, n / 1_000_000_000)
	elseif n >= 1_000_000 then
		return string.format("%s$%.1fM", sign, n / 1_000_000)
	elseif n >= 10_000 then
		return string.format("%s$%.1fK", sign, n / 1_000)
	end
	local raw = tostring(n)
	local formatted = raw:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return sign .. "$" .. formatted
end

function Format.Commas(amount: number): string
	local n = math.floor((amount or 0) + 0.5)
	local raw = tostring(math.abs(n))
	local formatted = raw:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	if n < 0 then
		return "-" .. formatted
	end
	return formatted
end

return Format

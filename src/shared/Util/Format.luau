--!strict
-- Formatação de números no padrão brasileiro: R$ 1,2K / 3,4M

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa" }

function Format.short(n: number): string
	if n ~= n then
		return "0"
	end
	local neg = n < 0
	n = math.abs(n)
	local i = 1
	while n >= 1000 and i < #SUFFIXES do
		n /= 1000
		i += 1
	end
	local s: string
	if i == 1 or n >= 100 then
		s = tostring(math.floor(n))
	else
		s = string.gsub(string.format("%.1f", math.floor(n * 10) / 10), "%.", ",")
		s = string.gsub(s, ",0$", "")
	end
	return (if neg then "-" else "") .. s .. SUFFIXES[i]
end

function Format.cash(n: number): string
	return "R$ " .. Format.short(n)
end

function Format.time(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local h = seconds // 3600
	local m = (seconds % 3600) // 60
	local s = seconds % 60
	if h > 0 then
		return string.format("%dh%02dm", h, m)
	elseif m > 0 then
		return string.format("%dm%02ds", m, s)
	end
	return `{s}s`
end

return Format

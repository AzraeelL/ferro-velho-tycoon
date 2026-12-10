--!strict
-- Ferro-Velho Tycoon: ponto de entrada do cliente.
-- O cliente só desenha e pede; quem decide tudo é o servidor.

local State = require(script:WaitForChild("Util"):WaitForChild("State"))
State.start()

local Controllers = script:WaitForChild("Controllers")
local ORDER = { "Hud", "Feedback", "Assembly", "Panels", "Prompts", "Guide" }

local loaded: { any } = {}
local seen: { [string]: boolean } = {}
for _, name in ORDER do
	local child = Controllers:WaitForChild(name)
	if child:IsA("ModuleScript") then
		table.insert(loaded, require(child) :: any)
		seen[name] = true
	end
end
for _, child in Controllers:GetChildren() do
	if child:IsA("ModuleScript") and not seen[child.Name] then
		table.insert(loaded, require(child) :: any)
	end
end

for _, c in loaded do
	if typeof(c.init) == "function" then
		c.init()
	end
end
for _, c in loaded do
	if typeof(c.start) == "function" then
		task.spawn(c.start)
	end
end

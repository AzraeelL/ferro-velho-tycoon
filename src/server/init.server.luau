--!strict
-- Ferro-Velho Tycoon: ponto de entrada do servidor.
-- Bootstrap em duas fases: init() de todos os sistemas, depois start() de todos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))

-- remotes existem antes de qualquer sistema conectar handlers
Net.createAll()

local Systems = script:WaitForChild("Systems")

-- ordem fixa de init pra ficar previsível (dados antes de gameplay)
local ORDER =
	{ "Session", "PlayerData", "Stats", "Plots", "Scrap", "Workshop", "Retention", "Shop" }

local loaded: { { name: string, mod: any } } = {}
local seen: { [string]: boolean } = {}
for _, name in ORDER do
	local child = Systems:FindFirstChild(name)
	if child and child:IsA("ModuleScript") then
		table.insert(loaded, { name = name, mod = require(child) :: any })
		seen[name] = true
	end
end
-- sistemas novos que ainda não estão na lista entram no fim
for _, child in Systems:GetChildren() do
	if child:IsA("ModuleScript") and not seen[child.Name] then
		table.insert(loaded, { name = child.Name, mod = require(child) :: any })
	end
end

for _, entry in loaded do
	if typeof(entry.mod.init) == "function" then
		entry.mod.init()
	end
end

game:GetService("Players").PlayerRemoving:Connect(function(player)
	Net.forget(player)
end)

for _, entry in loaded do
	if typeof(entry.mod.start) == "function" then
		task.spawn(entry.mod.start)
	end
end

print("[Ferro-Velho Tycoon] servidor iniciado")

--!strict
-- Prompts: abre painéis (ClientAction) e esconde prompts de terrenos alheios.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Hud = require(script.Parent:WaitForChild("Hud"))
local Assembly = require(script.Parent:WaitForChild("Assembly"))

local Prompts = {}

local me = Players.LocalPlayer :: Player

local function plotOf(inst: Instance): Model?
	local node: Instance? = inst
	while node do
		if node:IsA("Model") and node:GetAttribute("PlotIndex") ~= nil then
			return node
		end
		node = node.Parent
	end
	return nil
end

local function updatePrompt(prompt: ProximityPrompt)
	local plot = plotOf(prompt)
	if not plot then
		return -- praça e mapa: todo mundo vê
	end
	local owner = plot:GetAttribute("OwnerUserId")
	if prompt:GetAttribute("OthersOnly") then
		prompt.Enabled = owner ~= 0 and owner ~= me.UserId
	else
		prompt.Enabled = owner == me.UserId
	end
end

local function watchPlot(plot: Instance)
	local function all()
		for _, d in plot:GetDescendants() do
			if d:IsA("ProximityPrompt") then
				updatePrompt(d)
			end
		end
	end
	plot:GetAttributeChangedSignal("OwnerUserId"):Connect(all)
	plot.DescendantAdded:Connect(function(d)
		if d:IsA("ProximityPrompt") then
			updatePrompt(d)
		end
	end)
	all()
end

function Prompts.init()
	Hud.openers.Assembly = Assembly.open
end

function Prompts.start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local action = prompt:GetAttribute("ClientAction")
		if typeof(action) ~= "string" then
			return
		end
		local open = Hud.openers[action]
		if open then
			open()
		end
	end)
	local plots = workspace:WaitForChild("Plots")
	for _, plot in plots:GetChildren() do
		watchPlot(plot)
	end
	plots.ChildAdded:Connect(watchPlot)
end

return Prompts

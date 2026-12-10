--!strict
-- Brechó do Zé (roupas), Reciclagem Total (rebirth) e monetização com Robux.
-- Sem item aleatório pago. ProcessReceipt idempotente (recibo salvo no perfil antes de confirmar).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Util"):WaitForChild("Format"))
local Net = require(Shared:WaitForChild("Net"))

local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Session = require(script.Parent:WaitForChild("Session"))
local Stats = require(script.Parent:WaitForChild("Stats"))
local Plots = require(script.Parent:WaitForChild("Plots"))
local Scrap = require(script.Parent:WaitForChild("Scrap"))
local Workshop = require(script.Parent:WaitForChild("Workshop"))

local Shop = {}

-- ===== cosméticos no avatar (feitos no jogo, sem asset de catálogo) =====

local BODY_PARTS = {
	"UpperTorso",
	"LowerTorso",
	"LeftUpperArm",
	"RightUpperArm",
	"LeftLowerArm",
	"RightLowerArm",
	"LeftUpperLeg",
	"RightUpperLeg",
	"LeftLowerLeg",
	"RightLowerLeg",
	"Torso",
	"Left Arm",
	"Right Arm",
	"Left Leg",
	"Right Leg",
}

local function makeHeadAccessory(id: string, color: Color3): Accessory
	local acc = Instance.new("Accessory")
	acc.Name = "FV_Cabeca"
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.CanCollide = false
	handle.Massless = true
	handle.Color = color
	handle.Material = Enum.Material.SmoothPlastic
	local att = Instance.new("Attachment")
	if id == "oculos_solda" then
		handle.Size = Vector3.new(1.3, 1, 0.3)
		att.Name = "FaceFrontAttachment"
		att.Position = Vector3.new(0, 0, 0.2)
		local visor = Instance.new("Part")
		visor.Name = "Visor"
		visor.Size = Vector3.new(1, 0.25, 0.1)
		visor.Color = Color3.fromRGB(61, 220, 92)
		visor.Material = Enum.Material.Neon
		visor.CanCollide = false
		visor.Massless = true
		visor.CFrame = handle.CFrame * CFrame.new(0, 0.15, -0.17)
		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = visor
		w.Parent = visor
		visor.Parent = handle
	elseif id == "bone_aba_reta" then
		handle.Size = Vector3.new(1.3, 0.5, 1.3)
		att.Name = "HatAttachment"
		att.Position = Vector3.new(0, -0.15, 0)
		local aba = Instance.new("Part")
		aba.Name = "Aba"
		aba.Size = Vector3.new(1.3, 0.1, 0.8)
		aba.Color = color
		aba.CanCollide = false
		aba.Massless = true
		aba.CFrame = handle.CFrame * CFrame.new(0, -0.2, -0.95)
		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = aba
		w.Parent = aba
		aba.Parent = handle
	else
		-- capacete de obra
		handle.Shape = Enum.PartType.Ball
		handle.Size = Vector3.new(1.5, 1.5, 1.5)
		att.Name = "HatAttachment"
		att.Position = Vector3.new(0, -0.35, 0)
		if id == "capacete_dourado" then
			handle.Material = Enum.Material.Metal
			local light = Instance.new("PointLight")
			light.Color = color
			light.Brightness = 1.5
			light.Range = 8
			light.Parent = handle
		end
	end
	att.Parent = handle
	handle.Parent = acc
	return acc
end

local function applyCosmetics(player: Player)
	local profile = PlayerData.get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not profile or not character or not humanoid then
		return
	end
	local macacaoId = profile.cosmetics.equipped.macacao
	local macacao = if macacaoId then Economy.cosmetic(macacaoId) else nil
	if macacao then
		for _, c in character:GetChildren() do
			if c:IsA("Shirt") or c:IsA("Pants") or c:IsA("ShirtGraphic") then
				c:Destroy()
			end
		end
		for _, name in BODY_PARTS do
			local part = character:FindFirstChild(name)
			if part and part:IsA("BasePart") then
				part.Color = macacao.color
			end
		end
	end
	local old = character:FindFirstChild("FV_Cabeca")
	if old then
		old:Destroy()
	end
	local headId = profile.cosmetics.equipped.cabeca
	local head = if headId then Economy.cosmetic(headId) else nil
	if head then
		-- tira chapéus do avatar pra não sobrepor
		for _, acc in humanoid:GetAccessories() do
			if acc.AccessoryType == Enum.AccessoryType.Hat then
				acc:Destroy()
			end
		end
		humanoid:AddAccessory(makeHeadAccessory(head.id, head.color))
	end
end

local function onBuyCosmetic(player: Player, id: unknown)
	if not Net.isId(id) then
		return
	end
	local profile = PlayerData.get(player)
	local def = Economy.cosmetic(id :: string)
	if not profile or not def then
		return
	end
	if profile.cosmetics.owned[def.id] then
		return
	end
	if def.rebirth then
		if profile.rebirths >= def.rebirth then
			profile.cosmetics.owned[def.id] = true
			Stats.markDirty(player)
		end
		return
	end
	if not def.price then
		return
	end
	if not Stats.trySpend(player, def.price) then
		Stats.feedback(player, "error", { text = `Falta {Format.cash(def.price - profile.cash)}` })
		return
	end
	profile.cosmetics.owned[def.id] = true
	Stats.feedback(player, "toast", { text = `Comprou {def.name}!`, good = true })
	Stats.markDirty(player)
end

local function onEquip(player: Player, slot: unknown, id: unknown)
	if slot ~= "macacao" and slot ~= "cabeca" then
		return
	end
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	if id == "" then
		profile.cosmetics.equipped[slot :: string] = nil
		if slot == "macacao" then
			player:LoadCharacter() -- volta a roupa original do avatar
		end
	else
		if not Net.isId(id) then
			return
		end
		local def = Economy.cosmetic(id :: string)
		if not def or def.slot ~= slot or not profile.cosmetics.owned[def.id] then
			return
		end
		profile.cosmetics.equipped[slot :: string] = def.id
	end
	applyCosmetics(player)
	Stats.markDirty(player)
end

-- ===== Reciclagem Total =====

local function onRebirth(player: Player)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	if Economy.nextButton(profile.buttons) ~= nil then
		Stats.feedback(
			player,
			"error",
			{ text = "Compre todos os botões do terreno antes de reciclar" }
		)
		return
	end
	local cost = Economy.rebirthCost(profile.rebirths + 1)
	if not Stats.trySpend(player, cost) then
		Stats.feedback(player, "error", { text = `A Reciclagem custa {Format.cash(cost)}` })
		return
	end
	profile.rebirths += 1
	profile.cash = Economy.START_CASH
	profile.buttons = {}
	profile.inventory = {}
	profile.build = { machine = "", slots = {}, nota = 0 }
	profile.vitrine = {}
	profile.coletor = 0
	if profile.rebirths >= 1 then
		profile.cosmetics.owned.macacao_dourado = true
	end
	Scrap.resetSession(player)
	Plots.rebuild(player)
	Workshop.renderMachine(player)
	Workshop.renderShowcase(player)
	Stats.feedback(player, "levelup", {
		rebirth = profile.rebirths,
		text = `RECICLAGEM {profile.rebirths}! Grana x{Economy.rebirthMult(profile.rebirths)}`,
	})
	Stats.markDirty(player)
end

-- ===== Robux =====

local function passKeyById(passId: number): string?
	for key, def in Economy.GamePasses do
		if def.id ~= 0 and def.id == passId then
			return key
		end
	end
	return nil
end

local function loadPasses(player: Player)
	local session = Session.get(player)
	if not session then
		return
	end
	for key, def in Economy.GamePasses do
		if def.id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, def.id)
			end)
			if ok and owns then
				session.passes[key] = true
			end
		end
	end
	Stats.markDirty(player)
end

local productHandlers: { [string]: (Player) -> () } = {
	caminhao_sucata = function(player)
		Scrap.fillPile(player)
	end,
	pacote_grana = function(player)
		local profile = PlayerData.get(player)
		local base =
			math.max(500 * (if profile then profile.level else 1), Stats.passiveRate(player) * 900)
		Stats.addCash(player, base, false)
	end,
}

local function processReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local profile = player and PlayerData.get(player)
	if not player or not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(receipt.PurchaseId)
	if profile.receipts[purchaseId] then
		-- já entregue: só confirma se o save com o recibo deu certo
		return if PlayerData.saveNow(player)
			then Enum.ProductPurchaseDecision.PurchaseGranted
			else Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local key: string? = nil
	for k, def in Economy.DevProducts do
		if def.id ~= 0 and def.id == receipt.ProductId then
			key = k
		end
	end
	local handler = key and productHandlers[key]
	if not handler then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	handler(player)
	profile.receipts[purchaseId] = os.time()
	-- limita o histórico de recibos
	local count = 0
	local oldestKey, oldestT = nil, math.huge
	for k, t in profile.receipts do
		count += 1
		if t < oldestT then
			oldestKey, oldestT = k, t
		end
	end
	if count > 100 and oldestKey then
		profile.receipts[oldestKey] = nil
	end
	if not PlayerData.saveNow(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Stats.feedback(player, "toast", { text = "Compra recebida! Valeu pelo apoio ❤", good = true })
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Shop.init()
	Net.on("BuyCosmetic", 3, 5, onBuyCosmetic)
	Net.on("EquipCosmetic", 0.5, 2, onEquip)
	Net.on("Rebirth", 0.5, 1, onRebirth)

	PlayerData.Loaded:Connect(function(player)
		loadPasses(player)
		player.CharacterAppearanceLoaded:Connect(function()
			applyCosmetics(player)
		end)
		if player.Character then
			applyCosmetics(player)
		end
	end)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		local key = passKeyById(passId)
		local session = Session.get(player)
		if key and session then
			session.passes[key] = true
			Stats.markDirty(player)
		end
	end)
	MarketplaceService.ProcessReceipt = processReceipt
end

return Shop

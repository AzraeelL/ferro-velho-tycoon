--!strict
-- Fx: som + partículas + tremidas de câmera ("game feel"). Só cosmético e só pro jogador local:
-- o servidor já confirmou tudo antes do Feedback chegar aqui.
-- Regras: partículas em rajada (:Emit), tudo se destrói sozinho (Debris), metade no celular,
-- tremida de câmera curta e desligável (Fx.shakeEnabled).

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Items = require(Shared:WaitForChild("Config"):WaitForChild("Items"))
local Sfx = require(Shared:WaitForChild("Util"):WaitForChild("Sfx"))
local Assets = require(Shared:WaitForChild("Util"):WaitForChild("Assets"))

local Util = script.Parent.Parent:WaitForChild("Util")
local UI = require(Util:WaitForChild("UI"))
local State = require(Util:WaitForChild("State"))

local P = UI.P
local me = Players.LocalPlayer :: Player

local Fx = {}
Fx.shakeEnabled = true

-- texturas embutidas no cliente (sempre existem)
local TEX = {
	sparkles = "rbxasset://textures/particles/sparkles_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	sparks = "rbxasset://textures/particles/fire_sparks_main.dds",
	exSmoke = "rbxasset://textures/particles/explosion01_smoke_main.dds",
	exCore = "rbxasset://textures/particles/explosion01_core_main.dds",
	shockwave = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
	glow = "rbxasset://textures/particles/forcefield_glow_main.dds",
	square = "rbxasset://textures/particles/SquareParticle.png",
}

local OURO = Color3.fromRGB(255, 205, 60)
local FUMACA_ESCURA = Color3.fromRGB(45, 45, 52)

------------------------------------------------------------------------------------------
-- utilidades
------------------------------------------------------------------------------------------

local fxFolder: Folder? = nil
local function folder(): Folder
	if fxFolder and fxFolder.Parent then
		return fxFolder
	end
	local f = Instance.new("Folder")
	f.Name = "FxLocal"
	f.Parent = workspace
	fxFolder = f
	return f
end

local function isMobile(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function amount(n: number): number
	if isMobile() then
		return math.max(1, math.floor(n * 0.5))
	end
	return n
end

-- um mesmo efeito no máximo a cada 0.1s
local lastFire: { [string]: number } = {}
local function throttle(key: string, gap: number?): boolean
	local now = os.clock()
	local last = lastFire[key]
	if last and now - last < (gap or 0.1) then
		return false
	end
	lastFire[key] = now
	return true
end

local function rarityColor(id: string?): Color3
	local r = id and Items.rarity(id)
	if r then
		return Color3.fromHex(r.color)
	end
	return P.CinzaAco
end

local function rarityTier(id: string?): number
	if id == nil then
		return 1
	end
	for i, r in Items.Rarities do
		if r.id == id then
			return i
		end
	end
	return 1
end

local function rootPart(): BasePart?
	local char = me.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp
	end
	return nil
end

local function myPlot(): Model?
	local st = State.current
	if not st then
		return nil
	end
	local plots = workspace:FindFirstChild("Plots")
	local plot = plots and plots:FindFirstChild(`Plot_{st.plot}`)
	if plot and plot:IsA("Model") then
		return plot
	end
	return nil
end

local function station(name: string): Instance?
	local plot = myPlot()
	local est = plot and plot:FindFirstChild("Estacoes")
	return est and est:FindFirstChild(name)
end

local function stationPart(stationName: string, partName: string): BasePart?
	local s = station(stationName)
	local p = s and s:FindFirstChild(partName, true)
	if p and p:IsA("BasePart") then
		return p
	end
	return nil
end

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

local function isMine(inst: Instance): boolean
	local plot = plotOf(inst)
	return plot ~= nil and plot:GetAttribute("OwnerUserId") == me.UserId
end

local function worldPos(inst: Instance?): Vector3?
	if not inst then
		return nil
	end
	if inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Model") then
		local cf, size = inst:GetBoundingBox()
		return cf.Position + Vector3.new(0, size.Y * 0.25, 0)
	elseif inst:IsA("Attachment") then
		return inst.WorldPosition
	end
	return nil
end

local function machineModel(): Model?
	local elev = station("ElevadorMontagem")
	local m = elev and elev:FindFirstChild("Maquina")
	if m and m:IsA("Model") then
		return m
	end
	return nil
end

local function machinePos(): Vector3?
	local m = machineModel()
	if m then
		local cf, size = m:GetBoundingBox()
		return cf.Position + Vector3.new(0, size.Y * 0.2, 0)
	end
	local area = stationPart("ElevadorMontagem", "AreaMaquina")
	return area and area.Position + Vector3.new(0, 2, 0)
end

-- parte invisível pra prender partículas/sons/luz
local function anchor(pos: Vector3, life: number): (BasePart, Attachment)
	local p = Instance.new("Part")
	p.Name = "Fx"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(pos)
	local a = Instance.new("Attachment")
	a.Parent = p
	p.Parent = folder()
	Debris:AddItem(p, life)
	return p, a
end

------------------------------------------------------------------------------------------
-- partículas
------------------------------------------------------------------------------------------

type Preset = {
	texture: string,
	color: Color3?,
	colorSeq: ColorSequence?,
	size: NumberSequence,
	transparency: NumberSequence?,
	lifetime: NumberRange,
	speed: NumberRange,
	spread: Vector2?,
	accel: Vector3?,
	drag: number?,
	rotSpeed: NumberRange?,
	rotation: NumberRange?,
	light: number?,
	lightInfluence: number?,
	dir: Enum.NormalId?,
	flat: boolean?,
	zOffset: number?,
}

local function ns(a: number, b: number): NumberSequence
	return NumberSequence.new(a, b)
end

local function fadeOut(start: number?): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, start or 0),
		NumberSequenceKeypoint.new(0.7, start or 0),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local PRESETS: { [string]: Preset } = {
	sparks = {
		texture = TEX.sparks,
		color = P.AmareloCuidado,
		size = ns(0.35, 0),
		lifetime = NumberRange.new(0.25, 0.55),
		speed = NumberRange.new(10, 22),
		spread = Vector2.new(70, 70),
		accel = Vector3.new(0, -45, 0),
		light = 1,
		lightInfluence = 0,
		dir = Enum.NormalId.Top,
	},
	dust = {
		texture = TEX.smoke,
		color = P.TerraBatida,
		size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.2),
			NumberSequenceKeypoint.new(1, 3.5),
		}),
		transparency = fadeOut(0.35),
		lifetime = NumberRange.new(0.6, 1.1),
		speed = NumberRange.new(6, 12),
		spread = Vector2.new(180, 10),
		accel = Vector3.new(0, 2, 0),
		drag = 4,
		rotSpeed = NumberRange.new(-60, 60),
		rotation = NumberRange.new(0, 360),
		dir = Enum.NormalId.Top,
	},
	smokeWhite = {
		texture = TEX.smoke,
		color = P.BrancoGelo,
		size = ns(0.8, 3),
		transparency = fadeOut(0.3),
		lifetime = NumberRange.new(0.8, 1.4),
		speed = NumberRange.new(3, 6),
		spread = Vector2.new(25, 25),
		accel = Vector3.new(0, 3, 0),
		drag = 2,
		rotSpeed = NumberRange.new(-40, 40),
		rotation = NumberRange.new(0, 360),
		dir = Enum.NormalId.Top,
	},
	smokeBlack = {
		texture = TEX.exSmoke,
		colorSeq = ColorSequence.new(P.VermelhoPerigo, FUMACA_ESCURA),
		size = ns(1.5, 5),
		transparency = fadeOut(0.15),
		lifetime = NumberRange.new(1.1, 1.6),
		speed = NumberRange.new(4, 9),
		spread = Vector2.new(40, 40),
		accel = Vector3.new(0, 5, 0),
		drag = 2,
		rotSpeed = NumberRange.new(-50, 50),
		rotation = NumberRange.new(0, 360),
		dir = Enum.NormalId.Top,
	},
	boomCore = {
		texture = TEX.exCore,
		colorSeq = ColorSequence.new(P.AmareloCuidado, P.LaranjaFerrugem),
		size = ns(2, 5),
		transparency = fadeOut(0),
		lifetime = NumberRange.new(0.25, 0.35),
		speed = NumberRange.new(0.5, 1),
		spread = Vector2.new(180, 180),
		light = 1,
		lightInfluence = 0,
		rotation = NumberRange.new(0, 360),
	},
	shockwave = {
		texture = TEX.shockwave,
		color = P.BrancoGelo,
		size = ns(1, 12),
		transparency = NumberSequence.new(0.2, 1),
		lifetime = NumberRange.new(0.45, 0.45),
		speed = NumberRange.new(0.01, 0.01),
		spread = Vector2.new(0, 0),
		light = 1,
		lightInfluence = 0,
		dir = Enum.NormalId.Top,
		flat = true,
	},
	stars = {
		texture = TEX.sparkles,
		color = P.AmareloCuidado,
		size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.2, 1.1),
			NumberSequenceKeypoint.new(1, 0),
		}),
		lifetime = NumberRange.new(0.6, 1),
		speed = NumberRange.new(6, 12),
		spread = Vector2.new(180, 180),
		drag = 3,
		rotSpeed = NumberRange.new(-180, 180),
		rotation = NumberRange.new(0, 360),
		light = 1,
		lightInfluence = 0,
	},
	confetti = {
		texture = TEX.square,
		color = P.AmareloCuidado,
		size = ns(0.35, 0.3),
		transparency = fadeOut(0),
		lifetime = NumberRange.new(1.2, 1.8),
		speed = NumberRange.new(18, 28),
		spread = Vector2.new(35, 35),
		accel = Vector3.new(0, -30, 0),
		drag = 1.5,
		rotSpeed = NumberRange.new(-360, 360),
		rotation = NumberRange.new(0, 360),
		lightInfluence = 0.3,
		dir = Enum.NormalId.Top,
	},
	coins = {
		texture = TEX.square,
		color = OURO,
		size = ns(0.5, 0.4),
		transparency = fadeOut(0),
		lifetime = NumberRange.new(0.7, 1),
		speed = NumberRange.new(14, 20),
		spread = Vector2.new(30, 30),
		accel = Vector3.new(0, -40, 0),
		rotSpeed = NumberRange.new(-400, 400),
		rotation = NumberRange.new(0, 360),
		light = 0.6,
		lightInfluence = 0.2,
		dir = Enum.NormalId.Top,
	},
	glow = {
		texture = TEX.glow,
		color = P.AmareloCuidado,
		size = ns(3, 7),
		transparency = NumberSequence.new(0.3, 1),
		lifetime = NumberRange.new(0.5, 0.5),
		speed = NumberRange.new(0, 0),
		light = 1,
		lightInfluence = 0,
	},
}

local function makeEmitter(preset: Preset, parent: Attachment, color: Color3?): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = preset.texture
	e.Color = if color
		then ColorSequence.new(color)
		elseif preset.colorSeq then preset.colorSeq
		else ColorSequence.new(preset.color or P.BrancoGelo)
	e.Size = preset.size
	e.Transparency = preset.transparency or ns(0, 1)
	e.Lifetime = preset.lifetime
	e.Speed = preset.speed
	local spread = preset.spread or Vector2.new(180, 180)
	e.SpreadAngle = spread
	e.Acceleration = preset.accel or Vector3.zero
	e.Drag = preset.drag or 0
	e.RotSpeed = preset.rotSpeed or NumberRange.new(0)
	e.Rotation = preset.rotation or NumberRange.new(0)
	e.LightEmission = preset.light or 0
	e.LightInfluence = preset.lightInfluence or 1
	e.EmissionDirection = preset.dir or Enum.NormalId.Top
	e.ZOffset = preset.zOffset or 0
	if preset.flat then
		e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	end
	e.Enabled = false
	e.Rate = 0
	e.Parent = parent
	return e
end

-- Rajada única de partículas num ponto do mundo.
function Fx.burst(name: string, pos: Vector3, count: number, color: Color3?)
	local preset = PRESETS[name]
	if not preset then
		return
	end
	local _, att = anchor(pos, preset.lifetime.Max + 0.3)
	local e = makeEmitter(preset, att, color)
	e:Emit(amount(count))
end

-- Confete de duas cores
function Fx.confetti(pos: Vector3, count: number, c1: Color3?, c2: Color3?)
	local half = math.max(1, math.floor(count / 2))
	Fx.burst("confetti", pos, half, c1 or P.AmareloCuidado)
	Fx.burst("confetti", pos, half, c2 or P.AzulMacacao)
end

------------------------------------------------------------------------------------------
-- luzes, colunas e anéis
------------------------------------------------------------------------------------------

function Fx.flashLight(pos: Vector3, color: Color3, brightness: number, range: number, dur: number)
	local p = anchor(pos, dur + 0.1)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Brightness = brightness
	l.Range = range
	l.Shadows = false
	l.Parent = p
	TweenService:Create(l, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Brightness = 0,
	}):Play()
end

-- Coluna de luz (tipo baú lendário) saindo do chão
function Fx.lightColumn(groundPos: Vector3, color: Color3, height: number?, dur: number?)
	local h = height or 40
	local d = dur or 1.6
	local p = Instance.new("Part")
	p.Name = "FxColuna"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Shape = Enum.PartType.Cylinder
	p.Transparency = 0.35
	p.Size = Vector3.new(h, 0.5, 0.5)
	p.CFrame = CFrame.new(groundPos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Parent = folder()
	TweenService:Create(p, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = Vector3.new(h, 3.5, 3.5),
	}):Play()
	TweenService:Create(
		p,
		TweenInfo.new(d, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.25),
		{ Transparency = 1, Size = Vector3.new(h, 0.3, 0.3) }
	):Play()
	Debris:AddItem(p, d + 0.4)
	Fx.flashLight(groundPos + Vector3.new(0, 3, 0), color, 4, 18, d)
end

-- Anel de luz no chão (onda que cresce)
function Fx.groundRing(groundPos: Vector3, color: Color3, count: number?)
	Fx.burst("shockwave", groundPos + Vector3.new(0, 0.3, 0), count or 1, color)
end

------------------------------------------------------------------------------------------
-- câmera (tremida curta e suave; nunca na falha, nunca longa)
------------------------------------------------------------------------------------------

local shakeMag = 0
local shakeDur = 0
local shakeEnd = 0
local shakeBound = false
local SHAKE_NAME = "FerroVelhoFxShake"

function Fx.shake(magnitude: number, duration: number)
	if not Fx.shakeEnabled then
		return
	end
	local now = os.clock()
	local mag = math.min(magnitude, 0.35)
	local dur = math.min(duration, 0.45)
	if now < shakeEnd and shakeMag > mag then
		return -- já tem uma maior rolando
	end
	shakeMag = mag
	shakeDur = dur
	shakeEnd = now + dur
	if shakeBound then
		return
	end
	shakeBound = true
	RunService:BindToRenderStep(SHAKE_NAME, Enum.RenderPriority.Camera.Value + 1, function()
		local t = os.clock()
		local cam = workspace.CurrentCamera
		if t >= shakeEnd or not cam then
			shakeBound = false
			RunService:UnbindFromRenderStep(SHAKE_NAME)
			return
		end
		local k = (shakeEnd - t) / shakeDur
		local m = shakeMag * k * k
		local x = math.noise(t * 25, 0.3) * m
		local y = math.noise(0.7, t * 25) * m
		cam.CFrame *= CFrame.new(x, y, 0) * CFrame.Angles(0, 0, math.rad(x * 2))
	end)
end

------------------------------------------------------------------------------------------
-- moedas voando pro contador de grana (UI)
------------------------------------------------------------------------------------------

local coinLayer: Frame? = nil
local function layer(): Frame
	if coinLayer and coinLayer.Parent then
		return coinLayer
	end
	local f = Instance.new("Frame")
	f.Name = "FxMoedas"
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundTransparency = 1
	f.ZIndex = 50
	f.Parent = UI.screen()
	coinLayer = f
	return f
end

local function cashTarget(): Vector2
	local screen = UI.screen()
	local pill = screen:FindFirstChild("Grana")
	if pill and pill:IsA("GuiObject") then
		return pill.AbsolutePosition + Vector2.new(30, pill.AbsoluteSize.Y / 2)
	end
	return Vector2.new(screen.AbsoluteSize.X / 2, 30)
end

local function screenPoint(pos: Vector3?): Vector2
	local cam = workspace.CurrentCamera
	local screen = UI.screen()
	if pos and cam then
		local v, onScreen = cam:WorldToScreenPoint(pos)
		if onScreen then
			return Vector2.new(v.X, v.Y)
		end
	end
	return screen.AbsoluteSize * Vector2.new(0.5, 0.55)
end

local function coin(parent: Frame): Frame
	local c = Instance.new("Frame")
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Size = UDim2.fromOffset(30, 30)
	c.BackgroundColor3 = P.AmareloCuidado
	c.ZIndex = 51
	UI.corner(c, UDim.new(1, 0))
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(200, 140, 20)
	s.Thickness = 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = c
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = "$"
	t.Font = UI.Fontes.Titulo
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(150, 95, 10)
	t.ZIndex = 52
	t.Parent = c
	c.Parent = parent
	return c
end

-- n moedas saindo de fromWorld (ou do meio da tela) e voando pro contador
function Fx.coinsToHud(fromWorld: Vector3?, n: number)
	local l = layer()
	local origin = l.AbsolutePosition
	local start = screenPoint(fromWorld) - origin
	local target = cashTarget() - origin
	local count = math.clamp(n, 1, if isMobile() then 6 else 10)
	for i = 1, count do
		task.delay((i - 1) * 0.04, function()
			local c = coin(l)
			c.Position = UDim2.fromOffset(start.X, start.Y)
			c.Rotation = math.random(-30, 30)
			local scatter = start + Vector2.new(math.random(-70, 70), math.random(-60, 20))
			TweenService:Create(
				c,
				TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = UDim2.fromOffset(scatter.X, scatter.Y) }
			):Play()
			task.wait(0.2)
			local fly = TweenService:Create(
				c,
				TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{
					Position = UDim2.fromOffset(target.X, target.Y),
					Size = UDim2.fromOffset(20, 20),
					Rotation = c.Rotation + 180,
				}
			)
			fly:Play()
			fly.Completed:Wait()
			if i % 2 == 1 then
				Sfx.play("coin_tick", nil, 0, 1 + i * 0.04)
			end
			c:Destroy()
		end)
	end
end

------------------------------------------------------------------------------------------
-- peça voando da bancada
------------------------------------------------------------------------------------------

-- versão com o modelo 3D da peça (roda, motor...), quando existir
local function flyingModel(from: Vector3, color: Color3, tier: number, partType: string): boolean
	local m = Assets.get("Peca_" .. partType)
	if not m then
		return false
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	local size = 2.2
	Assets.fit(m, CFrame.new(from), Vector3.new(size, size, size))
	local base = m:GetScale()
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = if tier >= 2 then 0.6 + tier * 0.4 else 0.4
	light.Range = 4 + tier * 2
	light.Parent = m.PrimaryPart
	local h = Instance.new("Highlight")
	h.FillTransparency = 1
	h.OutlineColor = color
	h.OutlineTransparency = if tier >= 3 then 0.1 else 0.5
	h.Parent = m
	m.Parent = folder()
	Debris:AddItem(m, 2)

	local root = rootPart()
	local peak = from + Vector3.new(0, 5 + tier * 0.6, 0)
	local alpha = Instance.new("NumberValue")
	local spin = math.random() * 4 + 4
	alpha.Changed:Connect(function(t)
		local dest = if root and root.Parent then root.Position else from + Vector3.new(0, 1, 4)
		local a = from:Lerp(peak, t)
		local b = peak:Lerp(dest, t)
		m:PivotTo(CFrame.new(a:Lerp(b, t)) * CFrame.Angles(t * spin, t * spin * 0.7, 0))
		local k = 1 - math.max(0, t - 0.7) / 0.3 * 0.8
		m:ScaleTo(math.max(0.05, base * k))
	end)
	local tw = TweenService:Create(
		alpha,
		TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
		{ Value = 1 }
	)
	tw:Play()
	tw.Completed:Once(function()
		alpha:Destroy()
		if m.Parent then
			Fx.burst("stars", m:GetPivot().Position, 3 + tier, color)
			m:Destroy()
		end
	end)
	return true
end

local function flyingPart(from: Vector3, color: Color3, tier: number, partType: string?)
	if partType and flyingModel(from, color, tier, partType) then
		return
	end
	local p = Instance.new("Part")
	p.Name = "FxPeca"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = Vector3.new(1.2, 1.2, 1.2)
	p.Material = Enum.Material.Metal
	p.Color = P.CinzaAco
	p.CFrame = CFrame.new(from)
	-- faixa da cor da raridade (o corpo fica cor de metal, a raridade aparece no detalhe)
	local band = Instance.new("Part")
	band.Anchored = true
	band.CanCollide = false
	band.CanQuery = false
	band.CanTouch = false
	band.Size = Vector3.new(1.3, 0.35, 1.3)
	band.Material = Enum.Material.Neon
	band.Color = color
	band.CFrame = p.CFrame
	band.Parent = p
	if tier >= 2 then
		local light = Instance.new("PointLight")
		light.Color = color
		light.Brightness = 0.5 + tier * 0.4
		light.Range = 4 + tier * 2
		light.Parent = p
	end
	if tier >= 4 then
		local h = Instance.new("Highlight")
		h.FillTransparency = 1
		h.OutlineColor = color
		h.OutlineTransparency = 0.2
		h.Parent = p
	end
	p.Parent = folder()
	Debris:AddItem(p, 2)

	local root = rootPart()
	local peak = from + Vector3.new(0, 5 + tier * 0.6, 0)
	local alpha = Instance.new("NumberValue")
	alpha.Value = 0
	local spin = math.random() * 4 + 4
	alpha.Changed:Connect(function(t)
		local dest = if root and root.Parent then root.Position else from + Vector3.new(0, 1, 4)
		-- curva de Bézier quadrática: sobe da bancada e cai na mão do jogador
		local a = from:Lerp(peak, t)
		local b = peak:Lerp(dest, t)
		local cf = CFrame.new(a:Lerp(b, t)) * CFrame.Angles(t * spin, t * spin * 0.7, 0)
		p.CFrame = cf
		band.CFrame = cf
		local s = 1.2 * (1 - math.max(0, t - 0.7) / 0.3 * 0.8)
		p.Size = Vector3.new(s, s, s)
		band.Size = Vector3.new(s * 1.08, s * 0.3, s * 1.08)
	end)
	local tw = TweenService:Create(
		alpha,
		TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
		{ Value = 1 }
	)
	tw:Play()
	tw.Completed:Once(function()
		alpha:Destroy()
		if p.Parent then
			Fx.burst("stars", p.Position, 3 + tier, color)
			p:Destroy()
		end
	end)
end

------------------------------------------------------------------------------------------
-- reações
------------------------------------------------------------------------------------------

local function onPartFound(part: { [string]: any })
	if not throttle("partFound") then
		return
	end
	local rarity = part.rarity :: string?
	local color = rarityColor(rarity)
	local tier = rarityTier(rarity)
	local slot = stationPart("BancadaDesmanche", "Slot")
	local from = (if slot then slot.Position else nil)
		or (rootPart() and (rootPart() :: BasePart).Position)
	if not from then
		return
	end
	local top = from + Vector3.new(0, 2.5, 0)

	Fx.burst("sparks", top, 10 + tier * 2)
	flyingPart(top, color, tier, if typeof(part.type) == "string" then part.type else nil)

	if tier >= 5 then
		-- Lendária / Ouro Velho: coluna de luz, onda, som especial, leve câmera
		Fx.lightColumn(from, color, if tier >= 6 then 55 else 40, 1.8)
		Fx.groundRing(from, color, 2)
		Fx.burst("stars", top, 18, color)
		Fx.burst("sparks", top, 14, OURO)
		Sfx.play("part_legendary")
		Sfx.play("whoosh", nil, 0.05)
		Fx.shake(0.18, 0.35)
	elseif tier >= 3 then
		Fx.burst("stars", top, 6 + tier * 2, color)
		Fx.flashLight(top, color, 2, 10, 0.8)
		Sfx.play("part_rare", nil, 0.05)
		Sfx.play("part_common", nil, 0.08)
	else
		Sfx.play("part_common", nil, 0.1)
	end
end

-- último prompt que o jogador acionou (pra saber de onde sai a grana / o impacto)
local lastAction: string? = nil
local lastActionAt = 0
local lastActionPart: BasePart? = nil

local function recentAction(name: string, window: number): boolean
	return lastAction == name and os.clock() - lastActionAt < window
end

local function onPress()
	local boca = stationPart("Prensa", "Boca")
	local pos = if boca then boca.Position else nil
	Sfx.play("press", nil, 0.05)
	Sfx.play("press_hiss", nil, 0.05)
	Fx.shake(0.25, 0.25)
	if pos then
		Fx.burst("dust", pos + Vector3.new(0, 0.4, 0), 14)
		Fx.burst("sparks", pos + Vector3.new(0, 1, 0), 12)
		Fx.groundRing(pos + Vector3.new(0, 0.2, 0), P.TerraBatida)
	end
	return pos
end

local function onCash(kind: string, data: { [string]: any })
	if not throttle("cash") then
		return
	end
	local amountCash = tonumber(data.amount) or 0
	local from: Vector3? = nil
	if recentAction("Press", 1.5) then
		from = onPress()
	elseif recentAction("Collect", 1.5) then
		local caixa = stationPart("Prensa", "Caixa")
		from = if caixa then caixa.Position + Vector3.new(0, 2, 0) else nil
		if from then
			Fx.burst("coins", from, 12)
			Fx.burst("stars", from, 6, OURO)
		end
		Sfx.play("collect", nil, 0.04)
	elseif kind == "sold" then
		from = machinePos()
		if from then
			Fx.burst("coins", from, 16)
		end
	elseif lastActionPart and os.clock() - lastActionAt < 1.5 then
		from = lastActionPart.Position
	end
	Sfx.play("cash", nil, 0.04)
	local n = if amountCash >= 10000
		then 10
		elseif amountCash >= 1000 then 8
		elseif amountCash >= 100 then 6
		else 4
	Fx.coinsToHud(from, n)
end

local function findStation(id: string): Model?
	local plot = myPlot()
	local est = plot and plot:FindFirstChild("Estacoes")
	if not est then
		return nil
	end
	for _, m in est:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("StationType") == id then
			return m
		end
	end
	return nil
end

local function onBought(data: { [string]: any })
	local id = tostring(data.id or "")
	Sfx.play("buy", nil, 0.05)
	task.spawn(function()
		local model: Model? = nil
		for _ = 1, 10 do
			model = findStation(id)
			if model then
				break
			end
			task.wait(0.1)
		end
		local ground: Vector3? = nil
		local size = Vector3.new(8, 4, 8)
		if model then
			ground = model:GetPivot().Position
			local _, s = model:GetBoundingBox()
			size = s
		else
			local root = rootPart()
			ground = root and root.Position - Vector3.new(0, 3, 0)
		end
		if not ground then
			return
		end
		local g = ground :: Vector3
		Fx.burst("dust", g + Vector3.new(0, 0.5, 0), 18)
		Fx.groundRing(g + Vector3.new(0, 0.2, 0), P.TerraBatida)
		-- espera a estação terminar de subir do chão (0.45s) e solta confete + estrelinhas
		task.wait(0.4)
		local top = g + Vector3.new(0, math.min(size.Y, 12) * 0.6, 0)
		Fx.confetti(top, 20, P.AmareloCuidado, P.VerdeGrana)
		Fx.burst("stars", top, 10)
		-- "martelada dupla"
		Sfx.play("install", nil, 0.03, 0.85)
		task.wait(0.16)
		Sfx.play("install", nil, 0.03, 0.95)
		Fx.shake(0.1, 0.2)
	end)
end

local function onLevelUp()
	Sfx.play("levelup")
	Sfx.play("whoosh", nil, 0.05)
	local root = rootPart()
	if root then
		local feet = root.Position - Vector3.new(0, 3, 0)
		Fx.groundRing(feet, P.AmareloCuidado, 2)
		task.delay(0.25, function()
			Fx.groundRing(feet, P.BrancoGelo, 1)
		end)
		Fx.lightColumn(feet, P.AmareloCuidado, 30, 1.5)
		Fx.confetti(root.Position + Vector3.new(0, 2, 0), 24, P.AmareloCuidado, P.RoxoEspecial)
		Fx.burst("stars", root.Position, 12)
	end
	Fx.shake(0.12, 0.3)
end

local function onDaily()
	Sfx.play("daily")
	local root = rootPart()
	if root then
		Fx.confetti(root.Position + Vector3.new(0, 2, 0), 20, P.VerdeGrana, P.AmareloCuidado)
		Fx.groundRing(root.Position - Vector3.new(0, 3, 0), P.VerdeGrana)
	end
	Fx.coinsToHud(nil, 8)
end

------------------------------------------------------------------------------------------
-- prompts (segurar pra desparafusar etc.)
------------------------------------------------------------------------------------------

type HoldFx = { sound: Sound?, part: BasePart, emitter: ParticleEmitter }
local holding: { [ProximityPrompt]: HoldFx } = {}

local function stopHold(prompt: ProximityPrompt)
	local h = holding[prompt]
	if not h then
		return
	end
	holding[prompt] = nil
	Sfx.stop(h.sound)
	h.emitter.Enabled = false
	Debris:AddItem(h.part, 0.8)
end

local function benchHasScrap(prompt: ProximityPrompt): boolean
	local bench = prompt.Parent and prompt.Parent.Parent
	if bench and bench:FindFirstChild("SucataNaBancada") then
		return true
	end
	return string.find(prompt.ActionText, "Desparafusar", 1, true) ~= nil
end

local function onHoldBegan(prompt: ProximityPrompt)
	if prompt:GetAttribute("Action") ~= "Dismantle" or not isMine(prompt) then
		return
	end
	if not benchHasScrap(prompt) then
		return
	end
	stopHold(prompt)
	local base = worldPos(prompt.Parent) or (rootPart() and (rootPart() :: BasePart).Position)
	if not base then
		return
	end
	local part, att = anchor(base + Vector3.new(0, 2.5, 0), 30)
	local e = makeEmitter(PRESETS.sparks, att)
	e.Rate = if isMobile() then 14 else 28
	e.Enabled = true
	local light = Instance.new("PointLight")
	light.Color = P.AmareloCuidado
	light.Brightness = 1.5
	light.Range = 8
	light.Parent = part
	local s = Sfx.loop("unscrew", part)
	if s then
		s.PlaybackSpeed *= 0.95 + math.random() * 0.1
	end
	holding[prompt] = { sound = s, part = part, emitter = e }
end

local function onTriggered(prompt: ProximityPrompt)
	local action = prompt:GetAttribute("Action")
	if typeof(action) ~= "string" then
		return
	end
	if not isMine(prompt) then
		return
	end
	lastAction = action
	lastActionAt = os.clock()
	local parent = prompt.Parent
	lastActionPart = if parent and parent:IsA("BasePart") then parent else nil
	stopHold(prompt)
	local pos = worldPos(parent)
	if action == "PickScrap" then
		Sfx.play("pickup", nil, 0.1)
		if pos then
			Fx.burst("dust", pos + Vector3.new(0, 1, 0), 6)
		end
	elseif action == "Dismantle" then
		if pos then
			Fx.burst("sparks", pos + Vector3.new(0, 2.5, 0), 12)
		end
		Sfx.play("land", nil, 0.1)
	elseif action == "OpenAssembly" or prompt:GetAttribute("ClientAction") ~= nil then
		Sfx.play("whoosh", nil, 0.08)
	end
end

------------------------------------------------------------------------------------------
-- música ambiente + botão de mutar
------------------------------------------------------------------------------------------

local function buildMusicButton()
	if not Sfx.has("music") then
		return
	end
	Sfx.loop("music", SoundService, "Musica")
	local btn: UI.Button
	btn = UI.button(UI.screen(), "♪", UDim2.fromOffset(48, 48), P.AzulMacacao, function()
		local muted = not Sfx.isMuted("Musica")
		Sfx.setMuted("Musica", muted)
		btn.setText(if muted then "✕" else "♪")
		btn.setColor(if muted then P.CinzaAco else P.AzulMacacao)
	end)
	btn.frame.Name = "BotaoMusica"
	btn.frame.AnchorPoint = Vector2.new(1, 0)
	btn.frame.Position = UDim2.new(1, -12, 0, 8)
end

------------------------------------------------------------------------------------------

function Fx.init()
	folder()
	Sfx.preload()
end

function Fx.start()
	buildMusicButton()

	State.Feedback:Connect(function(kind, data)
		if kind == "partFound" and typeof(data.part) == "table" then
			onPartFound(data.part)
		-- install / testOk / testFail: quem anima e toca som é o MachineShow
		-- (sincronizado com o voo da peça e o show da máquina). Aqui não duplica.
		elseif kind == "sold" or kind == "cash" then
			onCash(kind, data)
		elseif kind == "bought" then
			onBought(data)
		elseif kind == "levelup" then
			onLevelUp()
		elseif kind == "daily" then
			onDaily()
		elseif kind == "error" then
			if throttle("error", 0.25) then
				Sfx.play("error", nil, 0.03)
			end
		elseif kind == "broadcast" then
			Sfx.play("whoosh", nil, 0.05)
		end
	end)

	ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
		onHoldBegan(prompt)
	end)
	ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
		stopHold(prompt)
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		onTriggered(prompt)
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		stopHold(prompt)
	end)

	-- se o personagem morrer/renascer no meio de um efeito, limpa os loops
	me.CharacterAdded:Connect(function()
		for p in holding do
			stopHold(p)
		end
	end)
end

return Fx

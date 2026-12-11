--!strict
-- A máquina GANHA VIDA: show do teste (sucesso/falha), peça voando até o slot,
-- holograma piscando nos slots vazios e máquinas girando na vitrine.
-- Tudo LOCAL e cosmético: anima clones locais ou propriedades locais (LocalTransparencyModifier),
-- nada replica. Quem decide nota/falha é o servidor (Systems/Workshop).
-- Atributos usados: ver src/server/Lib/MachineShapes.luau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Util"):WaitForChild("Format"))
local Sfx = require(Shared:WaitForChild("Util"):WaitForChild("Sfx"))

local Util = script.Parent.Parent:WaitForChild("Util")
local UI = require(Util:WaitForChild("UI"))
local State = require(Util:WaitForChild("State"))
local Assembly = require(script.Parent:WaitForChild("Assembly")) :: any

local P = UI.P
local me = Players.LocalPlayer :: Player

local MachineShow = {}

local SHOW_STEP = "MachineShowStep"
local INSTALL_STEP = "MachineInstallStep"

local STATE_COLORS: { [string]: Color3 } = {
	quebrada = Color3.fromRGB(80, 80, 88),
	enferrujada = P.LaranjaFerrugem,
	usada = P.CinzaAco,
	boa = Color3.fromRGB(210, 220, 232),
	nova = P.BrancoGelo,
}

local TEX_SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local TEX_FIRE = "rbxasset://textures/particles/fire_main.dds"
local TEX_SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local busy = false
local installSeq = 0
local rng = Random.new()

-- ===== util =====

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

-- progresso 0..1 de t dentro de [a, b]
local function seg(t: number, a: number, b: number): number
	return clamp01((t - a) / (b - a))
end

local function smooth(x: number): number
	x = clamp01(x)
	return x * x * (3 - 2 * x)
end

local function easeOutBack(x: number): number
	x = clamp01(x)
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end

local function fxFolder(): Folder
	local f = workspace:FindFirstChild("MachineShowFx")
	if f and f:IsA("Folder") then
		return f
	end
	local nf = Instance.new("Folder")
	nf.Name = "MachineShowFx"
	nf.Parent = workspace
	return nf
end

local function myElevator(): Instance?
	local state = State.current
	if not state then
		return nil
	end
	local plots = workspace:FindFirstChild("Plots")
	local plot = plots and plots:FindFirstChild(`Plot_{state.plot}`)
	local est = plot and plot:FindFirstChild("Estacoes")
	return est and est:FindFirstChild("ElevadorMontagem")
end

local function myMachine(): Model?
	local elev = myElevator()
	local m = elev and elev:FindFirstChild("Maquina")
	if m and m:IsA("Model") then
		return m
	end
	return nil
end

local function findSlot(container: Instance, key: string): BasePart?
	for _, d in container:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("SlotKey") == key then
			return d
		end
	end
	return nil
end

-- Esconde (só pra este cliente) uma parte/modelo e tudo dentro. Devolve quem desfaz.
local function hide(inst: Instance): () -> ()
	local parts: { BasePart } = {}
	local toggles: { Instance } = {}
	local function one(d: Instance)
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
			table.insert(parts, d)
		elseif
			d:IsA("Light")
			or d:IsA("Highlight")
			or d:IsA("BillboardGui")
			or d:IsA("ParticleEmitter")
			or d:IsA("SurfaceGui")
		then
			if (d :: any).Enabled then
				(d :: any).Enabled = false
				table.insert(toggles, d)
			end
		end
	end
	one(inst)
	for _, d in inst:GetDescendants() do
		one(d)
	end
	return function()
		for _, p in parts do
			if p.Parent then
				p.LocalTransparencyModifier = 0
			end
		end
		for _, t in toggles do
			if t.Parent then
				(t :: any).Enabled = true
			end
		end
	end
end

local function kp(t: number, v: number): NumberSequenceKeypoint
	return NumberSequenceKeypoint.new(t, v)
end

local function attachAt(part: BasePart, worldPos: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Parent = part
	a.WorldCFrame = CFrame.new(worldPos)
	return a
end

local function smokeEmitter(
	parent: Instance,
	color: Color3,
	rate: number,
	big: boolean?
): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX_SMOKE
	e.Color = ColorSequence.new(color)
	local s = if big then 1.6 else 1
	e.Size = NumberSequence.new({ kp(0, 0.5 * s), kp(1, 2.4 * s) })
	e.Transparency = NumberSequence.new({ kp(0, 0.25), kp(1, 1) })
	e.Lifetime = NumberRange.new(0.7, 1.3)
	e.Speed = NumberRange.new(2, 4)
	e.SpreadAngle = Vector2.new(25, 25)
	e.Acceleration = Vector3.new(0, 3, 0)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-80, 80)
	e.Rate = rate
	e.Parent = parent
	return e
end

local function fireEmitter(parent: Instance): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX_FIRE
	e.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 90, 20))
	e.LightEmission = 1
	e.Size = NumberSequence.new({ kp(0, 1.3), kp(1, 0.2) })
	e.Transparency = NumberSequence.new({ kp(0, 0), kp(1, 1) })
	e.Lifetime = NumberRange.new(0.25, 0.45)
	e.Speed = NumberRange.new(10, 15)
	e.SpreadAngle = Vector2.new(12, 12)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Rate = 60
	e.Parent = parent
	return e
end

local function sparkEmitter(parent: Instance, color: Color3): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX_SPARK
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ kp(0, 0.5), kp(1, 0) })
	e.Lifetime = NumberRange.new(0.3, 0.6)
	e.Speed = NumberRange.new(8, 14)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, -25, 0)
	e.Rate = 0
	e.Parent = parent
	return e
end

-- ===== rig: um clone local animado parte a parte =====

type Node = {
	part: BasePart,
	parent: number?,
	base: CFrame, -- no espaço da raiz (pose original)
	inv: CFrame,
}

type Rig = {
	model: Instance,
	root0: CFrame,
	rootNow: CFrame,
	nodes: { Node },
	byPart: { [BasePart]: number },
	pose: { [BasePart]: CFrame }, -- no espaço da própria parte (gira em volta dela)
	shift: { [BasePart]: CFrame }, -- no espaço da raiz (move a parte e as filhas)
	parts: { BasePart },
	cfs: { CFrame },
	T: { CFrame },
	center: Vector3,
	size: Vector3,
}

local function makeRig(container: Instance, root0: CFrame): Rig
	local rig: Rig = {
		model = container,
		root0 = root0,
		rootNow = root0,
		nodes = {},
		byPart = {},
		pose = {},
		shift = {},
		parts = {},
		cfs = {},
		T = {},
		center = Vector3.zero,
		size = Vector3.one,
	}
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = -lo
	for _, d in container:GetDescendants() do
		if d:IsA("BasePart") then
			local parentIdx: number? = nil
			local a = d.Parent
			while a and a ~= container do
				if a:IsA("BasePart") then
					parentIdx = rig.byPart[a]
					break
				end
				a = a.Parent
			end
			local base = root0:ToObjectSpace(d.CFrame)
			table.insert(
				rig.nodes,
				{ part = d, parent = parentIdx, base = base, inv = base:Inverse() }
			)
			rig.byPart[d] = #rig.nodes
			table.insert(rig.parts, d)
			table.insert(rig.cfs, d.CFrame)
			if d.Transparency < 1 then
				local half = d.Size / 2
				local p0 = base.Position
				local r = half.Magnitude
				lo = lo:Min(p0 - Vector3.new(r, r, r) * 0.6)
				hi = hi:Max(p0 + Vector3.new(r, r, r) * 0.6)
			end
		end
	end
	if lo.X < hi.X then
		rig.center = (lo + hi) / 2
		rig.size = hi - lo
	end
	return rig
end

local function applyRig(rig: Rig)
	local T = rig.T
	for i, n in rig.nodes do
		local t = if n.parent then T[n.parent] else CFrame.identity
		local sh = rig.shift[n.part]
		if sh then
			t = t * sh
		end
		local po = rig.pose[n.part]
		if po then
			t = t * n.base * po * n.inv
		end
		T[i] = t
		rig.cfs[i] = rig.rootNow * t * n.base
	end
	workspace:BulkMoveTo(rig.parts, rig.cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Roda step(t, dt) a cada frame por `duration` segundos (só durante a animação) e espera acabar.
local function play(name: string, duration: number, step: (number, number) -> ())
	local thread = coroutine.running()
	local t = 0
	local finished = false
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function(dt)
		if finished then
			return
		end
		t += dt
		local ok, err = pcall(step, math.min(t, duration), dt)
		if not ok then
			warn("[MachineShow]", err)
		end
		if t >= duration or not ok then
			finished = true
			RunService:UnbindFromRenderStep(name)
			task.defer(thread)
		end
	end)
	coroutine.yield()
end

-- ===== papéis das partes no clone =====

type Roles = {
	wheels: { BasePart },
	wheelR: { [BasePart]: number },
	spinners: { BasePart },
	vibrate: { BasePart },
	leds: { BasePart },
	lamps: { BasePart },
	eyes: { BasePart },
	screens: { BasePart },
	exhausts: { BasePart },
	flames: { BasePart },
	arms: { BasePart },
	heads: { BasePart },
	topLevel: { BasePart },
	rearZ: number,
	frontZ: number,
}

local function readRoles(rig: Rig): Roles
	local r: Roles = {
		wheels = {},
		wheelR = {},
		spinners = {},
		vibrate = {},
		leds = {},
		lamps = {},
		eyes = {},
		screens = {},
		exhausts = {},
		flames = {},
		arms = {},
		heads = {},
		topLevel = {},
		rearZ = 0,
		frontZ = 0,
	}
	for _, n in rig.nodes do
		local p = n.part
		local holo = p:GetAttribute("Holo") == true
		if not n.parent then
			table.insert(r.topLevel, p)
		end
		r.rearZ = math.max(r.rearZ, n.base.Position.Z + p.Size.Z / 2)
		r.frontZ = math.min(r.frontZ, n.base.Position.Z - p.Size.Z / 2)
		if holo then
			continue
		end
		if p:GetAttribute("Spin") then
			if p:GetAttribute("PartType") == "roda" then
				table.insert(r.wheels, p)
				r.wheelR[p] = math.max(0.3, p.Size.Y / 2)
			else
				table.insert(r.spinners, p)
			end
		end
		if p:GetAttribute("Vibrate") then
			table.insert(r.vibrate, p)
		end
		if p:GetAttribute("Led") then
			table.insert(r.leds, p)
		end
		if p:GetAttribute("Lamp") then
			table.insert(r.lamps, p)
		end
		if p:GetAttribute("Eye") then
			table.insert(r.eyes, p)
		end
		if p:GetAttribute("Screen") then
			table.insert(r.screens, p)
		end
		if p:GetAttribute("Exhaust") then
			table.insert(r.exhausts, p)
		end
		if p:GetAttribute("Flame") then
			table.insert(r.flames, p)
		end
		if p:GetAttribute("Arm") then
			table.insert(r.arms, p)
		end
		if p:GetAttribute("Head") then
			table.insert(r.heads, p)
		end
	end
	return r
end

-- ponta do escapamento: a extremidade mais pra trás/pra cima
local function exhaustTip(p: BasePart, root0: CFrame): Vector3
	local a = p.CFrame * Vector3.new(p.Size.X / 2, 0, 0)
	local b = p.CFrame * Vector3.new(-p.Size.X / 2, 0, 0)
	local la, lb = root0:PointToObjectSpace(a), root0:PointToObjectSpace(b)
	return if la.Z + la.Y >= lb.Z + lb.Y then a else b
end

local function flameTip(p: BasePart, root0: CFrame): Vector3
	local a = p.CFrame * Vector3.new(p.Size.X / 2, 0, 0)
	local b = p.CFrame * Vector3.new(-p.Size.X / 2, 0, 0)
	return if root0:PointToObjectSpace(a).Y < root0:PointToObjectSpace(b).Y then a else b
end

local function spinPose(rig: Rig, p: BasePart, angle: number)
	rig.pose[p] = CFrame.Angles(angle, 0, 0)
end

local function pivotPose(rig: Rig, p: BasePart, rotation: CFrame)
	local pv = p:GetAttribute("Pivot")
	local pivot = if typeof(pv) == "Vector3" then pv else Vector3.zero
	rig.pose[p] = CFrame.new(pivot) * rotation * CFrame.new(-pivot)
end

local function lampsOn(roles: Roles)
	for i, l in roles.lamps do
		l.Material = Enum.Material.Neon
		if i == 1 then
			local light = Instance.new("PointLight")
			light.Range = 10
			light.Brightness = 2
			light.Color = l.Color
			light.Parent = l
		end
	end
end

local function rainbow(roles: Roles, t: number)
	for i, l in roles.leds do
		l.Material = Enum.Material.Neon
		l.Color = Color3.fromHSV((t * 0.9 + i * 0.13) % 1, 0.85, 1)
	end
end

-- ===== câmera =====

local function shotCF(rig: Rig, extraY: number, forwardZ: number): CFrame
	local size = rig.size
	local r = math.max(size.X, size.Z, size.Y * 0.8)
	local dist = r * 0.85 + 8
	local c = rig.center
	local focus = rig.root0
		* Vector3.new(c.X * 0.5, size.Y * 0.35 + extraY * 0.85, forwardZ * 0.5 - 1.5)
	local eye = rig.root0
		* Vector3.new(dist * 0.55, size.Y * 0.55 + 3.5 + extraY * 0.55, -dist + forwardZ * 0.2)
	return CFrame.lookAt(eye, focus)
end

type CamState = { cam: Camera, start: CFrame, kind: Enum.CameraType, subject: Instance? }

local function camBegin(): CamState?
	local cam = workspace.CurrentCamera
	if not cam then
		return nil
	end
	local s: CamState = {
		cam = cam,
		start = cam.CFrame,
		kind = cam.CameraType,
		subject = cam.CameraSubject,
	}
	cam.CameraType = Enum.CameraType.Scriptable
	return s
end

-- alpha: 0 = câmera do jogador, 1 = enquadrando a máquina
local function camSet(s: CamState?, target: CFrame, alpha: number)
	if s then
		s.cam.CFrame = s.start:Lerp(target, smooth(alpha))
	end
end

local function camEnd(s: CamState?)
	if not s then
		return
	end
	s.cam.CameraType = if s.kind == Enum.CameraType.Scriptable
		then Enum.CameraType.Custom
		else s.kind
	local char = me.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	s.cam.CameraSubject = hum or s.subject
end

-- ===== nota grande com estrelas =====

local function notaReveal(data: { [string]: any })
	local nota = tonumber(data.nota) or 0
	local stars = math.clamp(tonumber(data.stars) or Economy.stars(nota), 0, 5)
	local root = Instance.new("Frame")
	root.Name = "NotaShow"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.2)
	root.Size = UDim2.fromOffset(400, 170)
	root.BackgroundColor3 = P.AzulNoite
	root.BackgroundTransparency = 0.15
	root.ZIndex = 30
	UI.corner(root)
	UI.stroke(root, P.AmareloCuidado, 5, true)
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MaxSize = Vector2.new(400, 170)
	sizeLimit.Parent = root
	local big =
		UI.label(root, "NOTA 0", UDim2.new(1, -20, 0.42, 0), UI.Fontes.Botao, P.AmareloCuidado)
	big.Position = UDim2.new(0, 10, 0.04, 0)
	big.ZIndex = 31
	local c = big:FindFirstChildOfClass("UITextSizeConstraint")
	if c then
		c.MaxTextSize = 64
	end
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, -20, 0.3, 0)
	row.Position = UDim2.new(0, 10, 0.46, 0)
	row.Parent = root
	local layout = UI.list(row, 6, true)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	local starLabels: { TextLabel } = {}
	for i = 1, 5 do
		local s = UI.label(row, "☆", UDim2.fromOffset(46, 46), UI.Fontes.Titulo, P.CinzaAco)
		s.LayoutOrder = i
		s.ZIndex = 31
		local sc = Instance.new("UIScale")
		sc.Parent = s
		starLabels[i] = s
	end
	local sub = UI.label(
		root,
		`{data.test or "Teste"} · vale {Format.cash(tonumber(data.price) or 0)}`,
		UDim2.new(1, -20, 0.18, 0)
	)
	sub.Position = UDim2.new(0, 10, 0.79, 0)
	sub.ZIndex = 31
	root.Parent = UI.screen()
	UI.pop(root)
	Sfx.play("start_ok")
	-- conta a nota subindo
	for i = 1, 12 do
		big.Text = `NOTA {math.round(nota * i / 12)}`
		task.wait(0.04)
	end
	big.Text = `NOTA {nota}`
	for i = 1, stars do
		task.wait(0.2)
		local s = starLabels[i]
		s.Text = "★"
		s.TextColor3 = P.AmareloCuidado
		local sc = s:FindFirstChildOfClass("UIScale")
		if sc then
			sc.Scale = 1.8
			TweenService:Create(
				sc,
				TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			):Play()
		end
		Sfx.play("install", nil, 0.02, 1 + 0.08 * i)
	end
	task.delay(2.4, function()
		local sc = root:FindFirstChildOfClass("UIScale")
		if sc then
			TweenService:Create(sc, TweenInfo.new(0.2), { Scale = 0 }):Play()
		end
		task.wait(0.25)
		root:Destroy()
	end)
end

-- ===== animações por tipo =====

type Ctx = {
	rig: Rig,
	roles: Roles,
	cam: CamState?,
	anim: string,
	duration: number,
	lift: number, -- quanto a câmera sobe (foguete)
	forward: number, -- quanto a câmera acompanha pra frente
}

-- cada função recebe (ctx, t, dt) e mexe no rig
local animators: { [string]: (Ctx, number, number) -> () } = {}

-- ângulo acumulado das ventoinhas (fraco: some junto com o clone)
local fanAngle: { [BasePart]: number } = setmetatable({}, { __mode = "k" }) :: any

local function rollWheels(ctx: Ctx, z: number, bob: number)
	for _, w in ctx.roles.wheels do
		spinPose(ctx.rig, w, z / ctx.roles.wheelR[w])
		ctx.rig.shift[w] = CFrame.new(0, -bob, 0)
	end
end

local function spinFans(ctx: Ctx, dt: number, power: number)
	for _, s in ctx.roles.spinners do
		local rate = tonumber(s:GetAttribute("SpinRate")) or 2
		local a = (fanAngle[s] or 0) + rate * 6 * power * dt
		fanAngle[s] = a
		spinPose(ctx.rig, s, a)
	end
end

local function vibrate(ctx: Ctx, amp: number)
	for _, p in ctx.roles.vibrate do
		ctx.rig.shift[p] = CFrame.new(rng:NextNumber(-amp, amp), rng:NextNumber(-amp, amp), 0)
	end
end

-- carros: roncam, andam pra frente quicando, freiam e voltam de ré
local function carAnim(monster: boolean): (Ctx, number, number) -> ()
	return function(ctx, t, dt)
		local dist = if monster then 9 else 8
		local z = -dist * smooth(seg(t, 0.5, 1.5)) + dist * smooth(seg(t, 1.8, 2.7))
		local moving = if t > 0.5 and t < 2.7 then 1 else 0
		local bob = 0.06 * math.sin(t * 40) * (if t < 0.5 then 1 else 0.4)
			+ 0.16 * math.abs(math.sin(t * 9)) * moving
		local pitch = math.rad(3) * math.sin(math.pi * seg(t, 0.5, 0.8))
			- math.rad(4) * math.sin(math.pi * seg(t, 1.5, 1.85))
			+ math.rad(2) * math.sin(math.pi * seg(t, 1.8, 2.05))
		local hop = 0
		if monster then
			local u = seg(t, 0.85, 1.4)
			hop = 2.4 * math.sin(math.pi * u)
			pitch += math.rad(8) * math.sin(math.pi * u)
		end
		ctx.forward = z
		ctx.rig.rootNow = ctx.rig.root0 * CFrame.new(0, bob + hop, z) * CFrame.Angles(pitch, 0, 0)
		rollWheels(ctx, z, bob)
		spinFans(ctx, dt, 1)
		vibrate(ctx, 0.06)
	end
end

animators.car = carAnim(false)
animators.monster = carAnim(true)

-- moto: arranca empinando na roda de trás e volta
animators.moto = function(ctx, t, _dt)
	local z = -9 * smooth(seg(t, 0.5, 1.6)) + 9 * smooth(seg(t, 1.9, 2.8))
	local wheelie = math.rad(26) * math.sin(math.pi * seg(t, 0.55, 1.55)) ^ 0.7
	local land = 0.12 * math.sin(math.pi * seg(t, 1.55, 1.75))
	local rz = ctx.roles.rearZ - 1.4
	ctx.forward = z
	ctx.rig.rootNow = ctx.rig.root0
		* CFrame.new(0, 0.04 * math.sin(t * 40) - land, z)
		* CFrame.new(0, 0, rz)
		* CFrame.Angles(wheelie, 0, 0)
		* CFrame.new(0, 0, -rz)
	rollWheels(ctx, z, 0)
	vibrate(ctx, 0.05)
end

-- PC: liga, ventoinhas giram, LEDs arco-íris, tela acende com benchmark
animators.pc = function(ctx, t, dt)
	local on = t > 0.3
	local power = smooth(seg(t, 0.3, 1.0))
	local jump = 0.25 * math.sin(math.pi * seg(t, 0.3, 0.5))
	ctx.rig.rootNow = ctx.rig.root0 * CFrame.new(0, jump, 0)
	spinFans(ctx, dt, power * 2)
	vibrate(ctx, 0.03 * power)
	if on then
		rainbow(ctx.roles, t)
	end
end

-- robô: acorda, pisca, acena e balança a cabeça
animators.robot = function(ctx, t, dt)
	local hop = 0.6 * math.sin(math.pi * seg(t, 0.4, 0.75))
	local roll = 0
	if #ctx.roles.wheels > 0 then
		roll = -2.5 * math.sin(math.pi * seg(t, 0.9, 2.4))
	end
	ctx.rig.rootNow = ctx.rig.root0
		* CFrame.new(0, hop + 0.05 * math.abs(math.sin(t * 8)), roll)
		* CFrame.Angles(0, math.rad(8) * math.sin(t * 2.2) * seg(t, 0.8, 1.2), 0)
	rollWheels(ctx, roll, 0)
	local raise = easeOutBack(seg(t, 0.6, 1.1))
	for _, arm in ctx.roles.arms do
		local side = if arm:GetAttribute("Arm") == "R" then 1 else -1
		local angle: number
		if side == 1 then
			angle = math.rad(150) * raise + math.rad(25) * math.sin(t * 11) * seg(t, 1.0, 1.2)
		else
			angle = -math.rad(15) * math.sin(t * 4) * raise
		end
		pivotPose(ctx.rig, arm, CFrame.Angles(0, 0, angle))
	end
	for _, h in ctx.roles.heads do
		pivotPose(
			ctx.rig,
			h,
			CFrame.Angles(0, 0, math.rad(10) * math.sin(t * 3.5) * seg(t, 0.5, 0.9))
		)
	end
	local blink = (t > 0.15 and t < 0.3) or (t > 1.3 and t < 1.42) or (t > 2.3 and t < 2.42)
	for _, e in ctx.roles.eyes do
		e.Transparency = if blink then 1 else 0
	end
	rainbow(ctx.roles, t)
	spinFans(ctx, dt, 1)
	vibrate(ctx, 0.03)
end

-- foguete: treme, acende a chama, sobe 15 studs (saindo de baixo da travessa) e desce
animators.rocket = function(ctx, t, dt)
	local shake = 0.15 * seg(t, 0, 1.0) * (if t < 2.9 then 1 else 0)
	local up = seg(t, 1.0, 1.9)
	local down = seg(t, 2.2, 3.0)
	local y = 15 * (up ^ 3) * (1 - smooth(down))
	local zOut = -7 * (1 - (1 - up) ^ 2) * (1 - smooth(down))
	local tilt = math.rad(8) * math.sin(math.pi * up) * (1 - down)
	ctx.lift = y
	ctx.forward = zOut
	ctx.rig.rootNow = ctx.rig.root0
		* CFrame.new(rng:NextNumber(-shake, shake), y + rng:NextNumber(0, shake), zOut)
		* CFrame.Angles(-tilt, 0, 0)
	spinFans(ctx, dt, 1)
	rainbow(ctx.roles, t)
end

local DURATION: { [string]: number } = {
	car = 2.9,
	monster = 2.9,
	moto = 2.9,
	pc = 2.6,
	robot = 2.8,
	rocket = 3.1,
}

-- ===== show =====

local function prepareClone(original: Model): (Model, Rig)
	local clone = original:Clone()
	clone.Name = "MaquinaShow"
	local rotulo = clone:FindFirstChild("Rotulo")
	if rotulo then
		rotulo:Destroy()
	end
	for _, d in clone:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.LocalTransparencyModifier = 0
		elseif d:IsA("BillboardGui") then
			d.Enabled = false
		end
	end
	local raiz = clone:FindFirstChild("Raiz")
	local root0 = if raiz and raiz:IsA("BasePart") then raiz.CFrame else clone:GetPivot()
	clone.Parent = fxFolder()
	return clone, makeRig(clone, root0)
end

local function reopenPanel()
	if not State.anyOpen() then
		Assembly.open()
	end
end

-- limpeza do show em andamento (roda mesmo se o show der erro no meio)
local activeCleanup: (() -> ())? = nil

local function runShow(ok: boolean, data: { [string]: any })
	local original = myMachine()
	if not original then
		-- sem modelo (ex.: terreno não carregou): só mostra o resultado
		if ok then
			task.spawn(notaReveal, data)
		elseif typeof(Assembly.showResult) == "function" then
			Assembly.showResult(false, data)
		end
		return
	end
	Assembly.close()
	local clone, rig = prepareClone(original)
	local roles = readRoles(rig)
	local restoreOriginal = hide(original)
	local restores: { () -> () } = {}
	local elev = original.Parent
	local addConn: RBXScriptConnection? = nil
	if elev then
		-- se o servidor redesenhar a máquina durante o show, esconde a nova também
		addConn = elev.ChildAdded:Connect(function(c)
			if c.Name == "Maquina" then
				table.insert(restores, hide(c))
			end
		end)
	end
	local anim = tostring(original:GetAttribute("Anim") or "car")
	local ctx: Ctx = {
		rig = rig,
		roles = roles,
		cam = camBegin(),
		anim = anim,
		duration = 0,
		lift = 0,
		forward = 0,
	}
	local raizInst = clone:FindFirstChild("Raiz")
	local raiz: BasePart? = if raizInst and raizInst:IsA("BasePart") then raizInst else nil
	local engine = Sfx.loop("engine_loop", raiz)
	Sfx.play("engine_start")
	local cleaned = false
	activeCleanup = function()
		if cleaned then
			return
		end
		cleaned = true
		Sfx.stop(engine)
		if addConn then
			addConn:Disconnect()
		end
		clone:Destroy()
		restoreOriginal()
		for _, r in restores do
			r()
		end
	end

	-- efeitos
	local emitters: { ParticleEmitter } = {}
	for _, ex in roles.exhausts do
		local e = smokeEmitter(
			attachAt(ex, exhaustTip(ex, rig.root0)),
			if ok then P.CinzaAco else Color3.fromRGB(30, 30, 30),
			0
		)
		table.insert(emitters, e)
	end
	if #roles.exhausts == 0 and raiz and (anim == "car" or anim == "monster" or anim == "moto") then
		-- sem escapamento (rolimã): poeira atrás
		local e = smokeEmitter(
			attachAt(raiz, rig.root0 * Vector3.new(0, 0.4, roles.rearZ)),
			P.TerraBatida,
			0
		)
		table.insert(emitters, e)
	end
	local flames: { ParticleEmitter } = {}
	for _, f in roles.flames do
		local att = attachAt(f, flameTip(f, rig.root0))
		local fe = fireEmitter(att)
		fe.Enabled = false
		table.insert(flames, fe)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 150, 60)
		light.Range = 12
		light.Brightness = 0
		light.Parent = att
		local sm = smokeEmitter(att, P.BrancoGelo, 0, true)
		sm.EmissionDirection = Enum.NormalId.Bottom
		sm.Speed = NumberRange.new(4, 8)
		table.insert(emitters, sm)
	end

	if ok then
		local animate = animators[anim] or animators.car
		local duration = DURATION[anim] or 2.9
		local lampsLit = false
		local liftoff = false
		local revealed = false
		for _, s in roles.screens do
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId.Front
			gui.LightInfluence = 0
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 40
			gui.Enabled = false
			local l = Instance.new("TextLabel")
			l.Size = UDim2.fromScale(1, 1)
			l.BackgroundColor3 = Color3.fromRGB(20, 40, 90)
			l.TextColor3 = P.VerdeGrana
			l.Font = UI.Fontes.Titulo
			l.TextScaled = true
			l.Text = "BENCHMARK..."
			l.Parent = gui
			gui.Parent = s
		end
		play(SHOW_STEP, duration + 0.45, function(t, dt)
			local at = math.min(t, duration)
			animate(ctx, at, dt)
			if not lampsLit and t > 0.25 then
				lampsLit = true
				lampsOn(roles)
				for _, s in roles.screens do
					s.Material = Enum.Material.Neon
					s.Color = Color3.fromRGB(60, 140, 255)
					local gui = s:FindFirstChildOfClass("SurfaceGui")
					if gui then
						gui.Enabled = true
					end
				end
			end
			for _, s in roles.screens do
				local gui = s:FindFirstChildOfClass("SurfaceGui")
				local l = gui and gui:FindFirstChildOfClass("TextLabel")
				if l then
					l.Text = if t < 1.6
						then `BENCHMARK {string.rep(".", math.floor(t * 4) % 4)}`
						else `{(tonumber(data.nota) or 0) * 37} FPS!`
				end
			end
			for _, e in emitters do
				e.Rate = if t < duration - 0.3 then 25 else 0
			end
			if anim == "rocket" then
				local fOn = t > 0.25 and t < duration - 0.1
				for _, f in flames do
					f.Enabled = fOn
					local light = (f.Parent :: Instance):FindFirstChildOfClass("PointLight")
					if light then
						light.Brightness = if fOn then 3 else 0
					end
				end
				if not liftoff and t > 1.0 then
					liftoff = true
					Sfx.play("whoosh")
				end
			end
			if not revealed and t > duration - 0.7 then
				revealed = true
				task.spawn(notaReveal, data)
			end
			applyRig(rig)
			-- câmera: entra em 0,45s, segura, sai nos últimos 0,45s
			local alpha = math.min(seg(t, 0, 0.45), 1 - seg(t, duration, duration + 0.45))
			camSet(ctx.cam, shotCF(rig, ctx.lift, ctx.forward), alpha)
		end)
	else
		-- falha: a peça culpada treme, solta fumaça preta, pula fora girando; o resto murcha
		local key = tostring(data.slotKey or "")
		local culprit = findSlot(clone, key)
		local culpritNode: Node? = nil
		local culpritParts: { BasePart } = {}
		local burst: ParticleEmitter? = nil
		local blackSmoke: ParticleEmitter? = nil
		if culprit then
			culpritNode = rig.nodes[rig.byPart[culprit]]
			-- o servidor já tirou a peça: o clone tem o holograma; vira a peça de novo
			culprit.Transparency = 0
			culprit.Material = if data.state == "enferrujada"
				then Enum.Material.CorrodedMetal
				else Enum.Material.Metal
			culprit.Color = STATE_COLORS[tostring(data.state)] or P.CinzaAco
			culprit:SetAttribute("Holo", false)
			table.insert(culpritParts, culprit)
			for _, d in culprit:GetDescendants() do
				if d:IsA("BasePart") then
					table.insert(culpritParts, d)
				end
			end
			local att = Instance.new("Attachment")
			att.Parent = culprit
			blackSmoke = smokeEmitter(att, Color3.fromRGB(25, 25, 28), 0, true)
			burst = sparkEmitter(att, Color3.fromRGB(255, 190, 60))
			-- fumaça saindo do buraco (fica na máquina)
			if raiz then
				local hole =
					smokeEmitter(attachAt(raiz, culprit.Position), Color3.fromRGB(40, 40, 44), 0)
				table.insert(emitters, hole)
			end
		end
		local c0 = if culpritNode then culpritNode.base.Position else Vector3.zero
		local out = Vector3.new(c0.X, 0, c0.Z)
		out = if out.Magnitude > 0.1 then out.Unit else Vector3.xAxis
		local axis = Vector3.new(rng:NextNumber(-1, 1), 1, rng:NextNumber(-1, 1)).Unit
		local roll = if c0.X >= 0 then -1 else 1
		local POP = 0.9
		local duration = 2.5
		local popped = false
		local floorY = if culprit then culprit.Size.Y * 0.35 else 0
		play(SHOW_STEP, duration + 0.45, function(t, dt)
			local shakeAmp = 0.1 * seg(t, 0, POP) * (if t < POP then 1 else 0)
			local sag = smooth(seg(t, POP, POP + 0.35)) * (1 - easeOutBack(seg(t, 1.95, 2.4)))
			ctx.rig.rootNow = rig.root0
				* CFrame.new(
					rng:NextNumber(-shakeAmp, shakeAmp),
					rng:NextNumber(-shakeAmp, shakeAmp) - 0.35 * sag,
					0
				)
				* CFrame.Angles(math.rad(3) * sag, 0, math.rad(4) * roll * sag)
			vibrate(ctx, 0.08 * (if t < POP then 1 else 0))
			spinFans(ctx, dt, if t < POP then 1 else math.max(0, 1 - (t - POP) * 2))
			for _, e in emitters do
				e.Rate = if t < POP then 15 elseif t < 2.1 then 30 else 0
			end
			if culprit and culpritNode then
				if t < POP then
					local a = 0.25 * seg(t, 0.2, POP)
					rig.shift[culprit] = CFrame.new(
						rng:NextNumber(-a, a),
						rng:NextNumber(-a, a),
						rng:NextNumber(-a, a)
					) * CFrame.new(c0) * CFrame.Angles(
						rng:NextNumber(-a, a) * 0.5,
						0,
						rng:NextNumber(-a, a) * 0.5
					) * CFrame.new(-c0)
					if blackSmoke then
						blackSmoke.Rate = 30 * seg(t, 0.2, POP)
					end
				else
					local tau = t - POP
					local d = out * 7 * tau + Vector3.new(0, 11 * tau - 15 * tau * tau, 0)
					local pos = c0 + d
					local spinA = 12 * tau
					if pos.Y < floorY then
						pos = Vector3.new(pos.X, floorY, pos.Z)
						spinA = 12 * math.min(tau, 1)
					end
					rig.shift[culprit] = CFrame.new(pos)
						* CFrame.fromAxisAngle(axis, spinA)
						* CFrame.new(-c0)
					local fade = seg(t, 1.9, 2.4)
					for _, p in culpritParts do
						p.LocalTransparencyModifier = fade
					end
					if blackSmoke then
						blackSmoke.Rate = if t < 2.0 then 25 else 0
					end
				end
			end
			if not popped and t >= POP then
				popped = true
				Sfx.play("explosion")
				Sfx.play("fail")
				if burst then
					burst:Emit(25)
				end
				if blackSmoke then
					blackSmoke:Emit(15)
				end
			end
			applyRig(rig)
			local alpha = math.min(seg(t, 0, 0.45), 1 - seg(t, duration, duration + 0.45))
			camSet(ctx.cam, shotCF(rig, 0, 0), alpha)
		end)
	end

	-- limpeza: devolve tudo ao normal
	camEnd(ctx.cam)
	if activeCleanup then
		activeCleanup()
		activeCleanup = nil
	end
	if not ok and typeof(Assembly.showResult) == "function" then
		Assembly.showResult(false, data)
	end
	reopenPanel()
end

local function startShow(ok: boolean, data: { [string]: any })
	if busy then
		return
	end
	busy = true
	task.spawn(function()
		local success, err = pcall(runShow, ok, data)
		if not success then
			warn("[MachineShow] show falhou:", err)
			if activeCleanup then
				pcall(activeCleanup)
				activeCleanup = nil
			end
			RunService:UnbindFromRenderStep(SHOW_STEP)
			local cam = workspace.CurrentCamera
			if cam and cam.CameraType == Enum.CameraType.Scriptable then
				cam.CameraType = Enum.CameraType.Custom
			end
			if typeof(Assembly.showResult) == "function" then
				Assembly.showResult(ok, data)
			end
			reopenPanel()
		end
		busy = false
	end)
end

-- ===== peça voando até o slot =====

local function flyInstall(data: { [string]: any })
	local key = tostring(data.slotKey or "")
	local machine = myMachine()
	local target = machine and findSlot(machine, key)
	-- o modelo novo normalmente já chegou; se não, espera um pouquinho
	local tries = 0
	while not target and tries < 6 do
		task.wait(0.08)
		tries += 1
		machine = myMachine()
		target = machine and findSlot(machine, key)
	end
	if not target or target:GetAttribute("Holo") then
		return
	end
	local char = me.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local startPos: Vector3
	if hrp and hrp:IsA("BasePart") then
		startPos = hrp.Position + Vector3.new(0, 1.5, 0)
	else
		local cam = workspace.CurrentCamera
		startPos = if cam then cam.CFrame.Position + cam.CFrame.LookVector * 6 else target.Position
	end
	installSeq += 1
	local stepName = `{INSTALL_STEP}_{installSeq}`
	local holder = Instance.new("Model")
	holder.Name = "PecaVoando"
	local copy = target:Clone()
	copy.Parent = holder
	for _, d in holder:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.LocalTransparencyModifier = 0
		end
	end
	local final = target.CFrame
	holder.Parent = fxFolder()
	local rig = makeRig(holder, final)
	local restore = hide(target)
	Sfx.play("whoosh")
	local mid = (startPos + final.Position) / 2 + Vector3.new(0, 6, 0)
	local axis = Vector3.new(rng:NextNumber(-1, 1), 1, rng:NextNumber(-1, 1)).Unit
	local FLY, BOUNCE = 0.45, 0.25
	local landed = false
	play(stepName, FLY + BOUNCE, function(t, _dt)
		if t < FLY then
			local u = t / FLY
			u = 1 - (1 - u) ^ 2
			local a = startPos:Lerp(mid, u)
			local b = mid:Lerp(final.Position, u)
			local pos = a:Lerp(b, u)
			local rotation = CFrame.fromAxisAngle(axis, (1 - u) * math.pi * 3)
			rig.rootNow = CFrame.new(pos) * rotation * final.Rotation
		else
			if not landed then
				landed = true
				Sfx.play("install")
				local att = attachAt(copy, final.Position)
				sparkEmitter(att, P.AmareloCuidado):Emit(14)
			end
			local v = seg(t, FLY, FLY + BOUNCE)
			local hop = 0.45 * math.sin(math.pi * v) * (1 - v * 0.3)
			local squash = math.rad(6) * math.sin(math.pi * v * 2) * (1 - v)
			rig.rootNow = final * CFrame.new(0, hop, 0) * CFrame.Angles(squash, 0, 0)
		end
		applyRig(rig)
	end)
	if not busy then
		restore()
	end
	holder:Destroy()
end

-- ===== holograma piscando + vitrine girando (sem loop por frame: tweens do motor) =====

local function pulseHolo(p: BasePart)
	local tween = TweenService:Create(
		p,
		TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Transparency = 0.88 }
	)
	tween:Play()
	p.Destroying:Once(function()
		tween:Cancel()
	end)
	-- saiu do mundo (streaming / re-render) sem Destroying: para também
	p.AncestryChanged:Connect(function()
		if not p:IsDescendantOf(workspace) then
			tween:Cancel()
		end
	end)
	p:GetAttributeChangedSignal("Holo"):Once(function()
		tween:Cancel()
	end)
end

-- só anima o que é do jogador local (vitrine/holograma dos outros ficam parados: economiza celular)
local function ownedByMe(inst: Instance): boolean
	local node: Instance? = inst
	while node do
		if node:IsA("Model") and node:GetAttribute("PlotIndex") ~= nil then
			return node:GetAttribute("OwnerUserId") == (Players.LocalPlayer :: Player).UserId
		end
		node = node.Parent
	end
	return false
end

local function spinShowcase(root: BasePart)
	local function step()
		if not root:IsDescendantOf(workspace) then
			return
		end
		-- longe do jogador: espera em vez de girar à toa
		local character = (Players.LocalPlayer :: Player).Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if not hrp or not hrp:IsA("BasePart") or (hrp.Position - root.Position).Magnitude > 120 then
			task.delay(1, step)
			return
		end
		local tween = TweenService:Create(
			root,
			TweenInfo.new(4, Enum.EasingStyle.Linear),
			{ CFrame = root.CFrame * CFrame.Angles(0, math.rad(120), 0) }
		)
		tween.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				step()
			end
		end)
		tween:Play()
	end
	step()
end

local function consider(d: Instance)
	if not d:IsA("BasePart") then
		return
	end
	if not ownedByMe(d) then
		return
	end
	if d:GetAttribute("Holo") == true then
		pulseHolo(d)
	elseif d.Name == "Raiz" and d:GetAttribute("Giro") == true then
		spinShowcase(d)
	end
end

function MachineShow.init() end

function MachineShow.start()
	State.Feedback:Connect(function(kind, data)
		if kind == "testOk" then
			startShow(true, data)
		elseif kind == "testFail" then
			startShow(false, data)
		elseif kind == "install" and not busy then
			task.spawn(flyInstall, data)
		end
	end)
	local plots = workspace:WaitForChild("Plots", 60)
	if plots then
		plots.DescendantAdded:Connect(consider)
		for _, d in plots:GetDescendants() do
			consider(d)
		end
	end
end

return MachineShow

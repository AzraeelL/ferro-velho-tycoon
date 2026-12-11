--!strict
-- Helpers pra montar modelos em blocos por código (estilo "Mundo em Blocos").

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cores = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Cores"))

local Blocks = {}

Blocks.P = Cores.Paleta

export type BlockOpts = {
	material: Enum.Material?,
	shape: Enum.PartType?,
	transparency: number?,
	collide: boolean?,
	shadow: boolean?,
	-- decoração: CanTouch/CanQuery false (continua colidindo se collide ~= false)
	deco: boolean?,
}

local function setup(
	p: BasePart,
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	o: BlockOpts
)
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = o.material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if o.transparency then
		p.Transparency = o.transparency
	end
	if o.collide == false then
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
	elseif o.deco then
		p.CanTouch = false
		p.CanQuery = false
	end
	-- sombra só em peças grandes (performance no celular)
	p.CastShadow = if o.shadow ~= nil then o.shadow else (size.X >= 4 or size.Y >= 4 or size.Z >= 4)
	p.Parent = parent
end

function Blocks.part(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	opts: BlockOpts?
): Part
	local o: BlockOpts = opts or {}
	local p = Instance.new("Part")
	if o.shape then
		p.Shape = o.shape
	end
	setup(p, parent, name, size, cf, color, o)
	return p
end

-- Cunha (WedgePart): a face alta (vertical) fica em +Z local e a rampa desce até -Z
-- (a face inclinada olha pra frente/cima). Gire o CFrame pra apontar.
function Blocks.wedge(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	opts: BlockOpts?
): WedgePart
	local o: BlockOpts = opts or {}
	local p = Instance.new("WedgePart")
	setup(p, parent, name, size, cf, color, o)
	return p
end

-- Peça só visual: sem colisão, sem toque, sem query.
function Blocks.deco(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	opts: BlockOpts?
): Part
	local o: BlockOpts = table.clone(opts or {})
	o.collide = false
	return Blocks.part(parent, name, size, cf, color, o)
end

-- Cilindro em pé (eixo = Y local do cf). length = altura.
function Blocks.cyl(
	parent: Instance,
	name: string,
	length: number,
	diameter: number,
	cf: CFrame,
	color: Color3,
	opts: BlockOpts?
): Part
	local o: BlockOpts = table.clone(opts or {})
	o.shape = Enum.PartType.Cylinder
	return Blocks.part(
		parent,
		name,
		Vector3.new(length, diameter, diameter),
		cf * CFrame.Angles(0, 0, math.rad(90)),
		color,
		o
	)
end

-- Cilindro deitado com eixo no X local (rodas que rolam pra frente/trás em Z).
function Blocks.cylX(
	parent: Instance,
	name: string,
	length: number,
	diameter: number,
	cf: CFrame,
	color: Color3,
	opts: BlockOpts?
): Part
	local o: BlockOpts = table.clone(opts or {})
	o.shape = Enum.PartType.Cylinder
	return Blocks.part(parent, name, Vector3.new(length, diameter, diameter), cf, color, o)
end

-- Cilindro deitado com eixo no Z local.
function Blocks.cylZ(
	parent: Instance,
	name: string,
	length: number,
	diameter: number,
	cf: CFrame,
	color: Color3,
	opts: BlockOpts?
): Part
	return Blocks.cylX(
		parent,
		name,
		length,
		diameter,
		cf * CFrame.Angles(0, math.rad(90), 0),
		color,
		opts
	)
end

function Blocks.ball(
	parent: Instance,
	name: string,
	diameter: number,
	cf: CFrame,
	color: Color3,
	opts: BlockOpts?
): Part
	local o: BlockOpts = table.clone(opts or {})
	o.shape = Enum.PartType.Ball
	return Blocks.part(parent, name, Vector3.new(diameter, diameter, diameter), cf, color, o)
end

-- Texto pintado numa face da peça (SurfaceGui). Devolve o TextLabel.
function Blocks.surfaceText(
	part: BasePart,
	face: Enum.NormalId,
	text: string,
	color: Color3,
	pxPerStud: number?,
	font: Enum.Font?
): TextLabel
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Texto" .. face.Name
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = pxPerStud or 40
	sg.LightInfluence = 0.3
	sg.MaxDistance = 220
	local t = Instance.new("TextLabel")
	t.Name = "Texto"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextScaled = true
	t.Font = font or Cores.Fontes.Titulo
	t.TextColor3 = color
	t.Text = text
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Cores.Paleta.AzulNoite
	stroke.Parent = t
	t.Parent = sg
	sg.Parent = part
	return t
end

-- Model sem peça-raiz (pra props: não gasta uma Part invisível).
function Blocks.group(parent: Instance, name: string, pivot: CFrame): Model
	local m = Instance.new("Model")
	m.Name = name
	m.WorldPivot = pivot
	m.Parent = parent
	return m
end

function Blocks.model(parent: Instance, name: string, pivot: CFrame): (Model, Part)
	local m = Instance.new("Model")
	m.Name = name
	local root = Instance.new("Part")
	root.Name = "Raiz"
	root.Anchored = true
	root.Transparency = 1
	root.Size = Vector3.new(1, 1, 1)
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CFrame = pivot
	root.Parent = m
	m.PrimaryPart = root
	m.Parent = parent
	return m, root
end

function Blocks.billboard(
	adornee: BasePart,
	text: string,
	color: Color3,
	offsetY: number,
	maxDistance: number?
): (BillboardGui, TextLabel)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Rotulo"
	bb.Size = UDim2.fromOffset(220, 50)
	bb.StudsOffsetWorldSpace = Vector3.new(0, offsetY, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = maxDistance or 80
	bb.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Cores.Fontes.Titulo
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Cores.Paleta.AzulNoite
	stroke.Parent = label
	label.Parent = bb
	bb.Adornee = adornee
	bb.Parent = adornee
	return bb, label
end

-- ProximityPrompt. clientAction != nil → só o cliente reage (abre UI); servidor ignora.
function Blocks.prompt(
	parent: BasePart,
	action: string,
	objectText: string,
	actionText: string,
	hold: number?,
	clientAction: string?
): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "Prompt_" .. action
	pp.ObjectText = objectText
	pp.ActionText = actionText
	pp.HoldDuration = hold or 0
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp:SetAttribute("Action", action)
	if clientAction then
		pp:SetAttribute("ClientAction", clientAction)
	end
	pp.Parent = parent
	return pp
end

-- Faixas zebradas (amarelo cuidado / azul noite) no chão
function Blocks.stripe(parent: Instance, cf: CFrame, length: number, width: number)
	local n = math.max(2, math.floor(length / 2))
	for i = 0, n - 1 do
		local color = if i % 2 == 0 then Blocks.P.AmareloCuidado else Blocks.P.AzulNoite
		Blocks.part(
			parent,
			"Faixa",
			Vector3.new(length / n, 0.12, width),
			cf * CFrame.new(-length / 2 + (i + 0.5) * length / n, 0.06, 0),
			color,
			{ collide = false }
		)
	end
end

return Blocks

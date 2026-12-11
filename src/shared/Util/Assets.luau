--!strict
-- Modelos 3D importados (Blender / Loja do Roblox) ficam em ReplicatedStorage.Assets.
-- Convenção de nomes:
--   Peca_<id da peça>        ex.: Peca_roda, Peca_motor
--   Sucata_<id da sucata>    ex.: Sucata_bicicleta_enferrujada
--   Maquina_<id da máquina>  chassi/base da máquina (sem as peças)
--   Prop_<nome>              ex.: Prop_pilha_pneus, Prop_barril, Prop_arvore
--   Estacao_<id do botão>    ex.: Estacao_bancada_desmanche
-- Todo código que usa um modelo PRECISA ter um fallback em blocos: assim o jogo
-- roda igual antes de os modelos existirem, e melhora sozinho quando chegarem.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = {}

local function folder(): Instance?
	return ReplicatedStorage:FindFirstChild("Assets")
end

function Assets.has(name: string): boolean
	local f = folder()
	return f ~= nil and f:FindFirstChild(name) ~= nil
end

-- Devolve um CLONE do modelo, já com PrimaryPart, ancorado e sem scripts; ou nil.
function Assets.get(name: string): Model?
	local f = folder()
	local src = f and f:FindFirstChild(name)
	if not src then
		return nil
	end
	local clone = src:Clone()
	local model: Model
	if clone:IsA("Model") then
		model = clone
	elseif clone:IsA("BasePart") then
		model = Instance.new("Model")
		model.Name = name
		clone.Parent = model
		model.PrimaryPart = clone
	else
		clone:Destroy()
		return nil
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BaseScript") then
			d:Destroy() -- modelos da loja às vezes trazem scripts: nunca rodam aqui
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	if not model.PrimaryPart then
		model.PrimaryPart = model:FindFirstChildWhichIsA("BasePart", true)
	end
	return model
end

-- Coloca o modelo encaixado numa caixa (centro + tamanho), mantendo a proporção.
function Assets.fit(model: Model, cf: CFrame, size: Vector3)
	local _, extents = model:GetBoundingBox()
	local scale = math.min(size.X / extents.X, size.Y / extents.Y, size.Z / extents.Z)
	if scale == scale and scale > 0 and scale ~= math.huge then
		model:ScaleTo(model:GetScale() * scale)
	end
	model:PivotTo(cf)
	-- assenta a base no chão da caixa
	local bcf, ext = model:GetBoundingBox()
	local bottom = bcf.Position.Y - ext.Y / 2
	local want = cf.Position.Y - size.Y / 2
	model:PivotTo(model:GetPivot() + Vector3.new(0, want - bottom, 0))
end

return Assets

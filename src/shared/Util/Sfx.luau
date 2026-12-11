--!strict
-- Toca sons da tabela Config/Sounds. Feito pro cliente (som 2D ou preso numa parte).
-- Sfx.play("cash")                  -- som de interface (2D)
-- Sfx.play("unscrew", algumaParte)  -- som 3D saindo daquela parte
-- local s = Sfx.loop("unscrew")      -- som em loop; pare com Sfx.stop(s)
-- Sfx.setMuted("Musica", true)       -- grupos: "Efeitos" e "Musica"

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Sounds =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Sounds"))

local Sfx = {}

local groups: { [string]: SoundGroup } = {}
local baseVolume: { [string]: number } = { Efeitos = 1, Musica = 1 }

local function group(name: string): SoundGroup
	local g = groups[name]
	if g then
		return g
	end
	local existing = SoundService:FindFirstChild("Grupo_" .. name)
	if existing and existing:IsA("SoundGroup") then
		g = existing
	else
		local ng = Instance.new("SoundGroup")
		ng.Name = "Grupo_" .. name
		ng.Volume = baseVolume[name] or 1
		ng.Parent = SoundService
		g = ng
	end
	groups[name] = g :: SoundGroup
	return g :: SoundGroup
end

function Sfx.setMuted(groupName: string, muted: boolean)
	group(groupName).Volume = if muted then 0 else (baseVolume[groupName] or 1)
end

function Sfx.isMuted(groupName: string): boolean
	return group(groupName).Volume <= 0
end

function Sfx.has(name: string): boolean
	local def = Sounds[name]
	return def ~= nil and def.id ~= ""
end

function Sfx.make(name: string, parent: Instance?, groupName: string?): Sound?
	local def = Sounds[name]
	if not def or def.id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.Name = "Sfx_" .. name
	s.SoundId = def.id
	s.Volume = def.volume
	s.PlaybackSpeed = def.pitch or 1
	s.SoundGroup = group(groupName or "Efeitos")
	if parent and parent:IsA("BasePart") or parent and parent:IsA("Attachment") then
		s.RollOffMinDistance = 10
		s.RollOffMaxDistance = 120
	end
	s.Parent = parent or SoundService
	return s
end

-- Toca uma vez e se limpa sozinho. pitchJitter 0.05 = varia ±5% (evita som repetitivo).
function Sfx.play(name: string, parent: Instance?, pitchJitter: number?, pitchMult: number?): Sound?
	local s = Sfx.make(name, parent)
	if not s then
		return nil
	end
	if pitchJitter and pitchJitter > 0 then
		s.PlaybackSpeed *= 1 + (math.random() * 2 - 1) * pitchJitter
	end
	if pitchMult then
		s.PlaybackSpeed *= pitchMult
	end
	local def = Sounds[name]
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
	local maxTime = def and def.maxTime
	if maxTime then
		task.delay(maxTime, function()
			if s.Parent then
				-- fade curtinho pra não estalar
				s.Volume *= 0.4
				task.wait(0.06)
				s:Destroy()
			end
		end)
	end
	task.delay(15, function()
		if s.Parent then
			s:Destroy()
		end
	end)
	return s
end

-- Som em loop (ex.: parafusadeira enquanto segura). Devolve o Sound pra parar depois.
function Sfx.loop(name: string, parent: Instance?, groupName: string?): Sound?
	local s = Sfx.make(name, parent, groupName)
	if not s then
		return nil
	end
	s.Looped = true
	s:Play()
	return s
end

function Sfx.stop(s: Sound?)
	if s and s.Parent then
		s:Stop()
		s:Destroy()
	end
end

-- Pré-carrega os sons (chame uma vez no cliente, em segundo plano)
function Sfx.preload()
	local list: { Instance } = {}
	for name, def in Sounds do
		if def.id ~= "" and name ~= "music" then
			local s = Instance.new("Sound")
			s.SoundId = def.id
			table.insert(list, s)
		end
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
		for _, s in list do
			s:Destroy()
		end
	end)
end

return Sfx

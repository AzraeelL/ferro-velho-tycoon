--!strict
-- Toca sons da tabela Config/Sounds. Funciona no cliente (som 2D ou preso numa parte).
-- Sfx.play("cash")                -- som de interface
-- Sfx.play("unscrew", algumaParte) -- som 3D saindo daquela parte

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Sounds =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Sounds"))

local Sfx = {}

function Sfx.make(name: string, parent: Instance?): Sound?
	local def = Sounds[name]
	if not def or def.id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.Name = "Sfx_" .. name
	s.SoundId = def.id
	s.Volume = def.volume
	s.PlaybackSpeed = def.pitch or 1
	s.Parent = parent or SoundService
	return s
end

function Sfx.play(name: string, parent: Instance?, pitchJitter: number?): Sound?
	local s = Sfx.make(name, parent)
	if not s then
		return nil
	end
	if pitchJitter and pitchJitter > 0 then
		s.PlaybackSpeed *= 1 + (math.random() * 2 - 1) * pitchJitter
	end
	if parent == nil then
		SoundService:PlayLocalSound(s)
		task.delay(5, function()
			s:Destroy()
		end)
	else
		s:Play()
		s.Ended:Once(function()
			s:Destroy()
		end)
		task.delay(15, function()
			if s.Parent then
				s:Destroy()
			end
		end)
	end
	return s
end

return Sfx

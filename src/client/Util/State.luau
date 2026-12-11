--!strict
-- Espelho local do estado que o servidor manda. Só leitura: quem manda é o servidor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Signal = require(Shared:WaitForChild("Util"):WaitForChild("Signal"))
local Types = require(Shared:WaitForChild("Types"))

local State = {}

State.current = nil :: Types.ClientState?
State.Changed = Signal.new() :: Signal.Signal<Types.ClientState>
State.Feedback = Signal.new() :: Signal.Signal<string, { [string]: any }>

local started = false

function State.start()
	if started then
		return
	end
	started = true
	Net.listen("Snapshot", function(state: Types.ClientState)
		State.current = state
		State.Changed:Fire(state)
	end)
	Net.listen("Feedback", function(kind: string, data: { [string]: any })
		State.Feedback:Fire(kind, data)
	end)
end

-- Chama fn agora (se já tem estado) e a cada mudança
function State.observe(fn: (Types.ClientState) -> ())
	if State.current then
		task.spawn(fn, State.current)
	end
	State.Changed:Connect(fn)
end

-- Só um painel aberto por vez
local openName: string? = nil
local closers: { [string]: () -> () } = {}

function State.registerPanel(name: string, close: () -> ())
	closers[name] = close
end

function State.panelOpened(name: string)
	if openName and openName ~= name then
		local c = closers[openName]
		if c then
			c()
		end
	end
	openName = name
end

function State.panelClosed(name: string)
	if openName == name then
		openName = nil
	end
end

function State.anyOpen(): boolean
	return openName ~= nil
end

function State.isOpen(name: string): boolean
	return openName == name
end

return State

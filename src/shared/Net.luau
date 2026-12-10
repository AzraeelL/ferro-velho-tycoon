--!strict
-- Camada de rede. O servidor cria TODOS os remotes numa pasta só, a partir da
-- lista abaixo. Adicionar um remote = adicionar o nome aqui.
--
-- Cliente → servidor: pedidos (o servidor valida tudo, nunca confia).
-- Servidor → cliente: estado e efeitos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type RemoteName =
	-- cliente → servidor (pedidos; o servidor valida tudo)
	"RepairPart"
	| "SelectMachine"
	| "InstallPart"
	| "UninstallPart"
	| "BeginStart"
	| "StartMachine"
	| "SellMachine"
	| "DisplayMachine"
	| "SellPart"
	| "ClaimDaily"
	| "ClaimQuest"
	| "Rebirth"
	| "EquipCosmetic"
	| "BuyCosmetic"
	-- servidor → cliente
	| "Snapshot"
	| "Feedback"

local NAMES: { RemoteName } = {
	"RepairPart",
	"SelectMachine",
	"InstallPart",
	"UninstallPart",
	"BeginStart",
	"StartMachine",
	"SellMachine",
	"DisplayMachine",
	"SellPart",
	"ClaimDaily",
	"ClaimQuest",
	"Rebirth",
	"EquipCosmetic",
	"BuyCosmetic",
	"Snapshot",
	"Feedback",
}

local FOLDER_NAME = "Remotes"

local Net = {}

local remotes: { [string]: RemoteEvent } = {}

-- Servidor: chamar uma vez no init de algum sistema (feito pelo bootstrap).
function Net.createAll()
	assert(RunService:IsServer(), "Net.createAll só no servidor")
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end
	for _, name in NAMES do
		local existing = folder:FindFirstChild(name)
		local remote: RemoteEvent
		if existing and existing:IsA("RemoteEvent") then
			remote = existing
		else
			remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
		remotes[name] = remote
	end
end

local function get(name: RemoteName): RemoteEvent
	local remote = remotes[name]
	if remote then
		return remote
	end
	assert(RunService:IsClient(), `Remote {name} não criado; chame Net.createAll no servidor`)
	local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME)
	local found = folder:WaitForChild(name)
	assert(found:IsA("RemoteEvent"), `Remote {name} com tipo errado`)
	remotes[name] = found
	return found
end

-- ===== Servidor =====

export type Handler = (player: Player, ...unknown) -> ()

type Bucket = { tokens: number, last: number }
local buckets: { [Player]: { [string]: Bucket } } = {}

local function allow(player: Player, key: string, ratePerSec: number, burst: number): boolean
	local now = os.clock()
	local pb = buckets[player]
	if not pb then
		pb = {}
		buckets[player] = pb
	end
	local b = pb[key]
	if not b then
		b = { tokens = burst, last = now }
		pb[key] = b
	end
	b.tokens = math.min(burst, b.tokens + (now - b.last) * ratePerSec)
	b.last = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

function Net.forget(player: Player)
	buckets[player] = nil
end

-- Conecta um handler com limite de taxa. Erros no handler são capturados e
-- não derrubam a conexão.
function Net.on(name: RemoteName, ratePerSec: number, burst: number, handler: Handler)
	get(name).OnServerEvent:Connect(function(player: Player, ...: unknown)
		if not allow(player, name, ratePerSec, burst) then
			return
		end
		local ok, err = pcall(handler, player, ...)
		if not ok then
			warn(`[Net] erro em {name} ({player.UserId}): {err}`)
		end
	end)
end

function Net.fire(name: RemoteName, player: Player, ...: any)
	get(name):FireClient(player, ...)
end

function Net.fireAll(name: RemoteName, ...: any)
	get(name):FireAllClients(...)
end

-- ===== Cliente =====

function Net.request(name: RemoteName, ...: any)
	get(name):FireServer(...)
end

function Net.listen(name: RemoteName, handler: (...any) -> ()): RBXScriptConnection
	return get(name).OnClientEvent:Connect(handler)
end

-- ===== Validadores (servidor) =====

function Net.isInt(x: unknown, min: number, max: number): boolean
	if typeof(x) ~= "number" then
		return false
	end
	local n = x :: number
	return n == n and n == math.floor(n) and n >= min and n <= max
end

function Net.isId(x: unknown): boolean
	if typeof(x) ~= "string" then
		return false
	end
	local s = x :: string
	return #s > 0 and #s <= 48 and string.match(s, "^[%w_]+$") ~= nil
end

return Net

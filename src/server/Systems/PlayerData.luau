--!strict
-- Persistência do perfil do jogador.
-- * Trava de sessão via UpdateAsync (um servidor por jogador por vez → sem dupe)
-- * Retry com backoff exponencial em toda chamada
-- * Autosave escalonado + salvar ao sair + BindToClose
-- * Migração de schema versionada
-- * Se o load falhar, o jogador é expulso (nunca joga com perfil vazio por cima do real)
--
-- Gameplay NUNCA mexe em DataStore: só no perfil em memória via PlayerData.get.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local Signal = require(Shared:WaitForChild("Util"):WaitForChild("Signal"))

type Profile = Types.Profile

local STORE_NAME = "FerroVelho_Perfis_v1"
local AUTOSAVE_INTERVAL = 60
local LOCK_STALE_AFTER = AUTOSAVE_INTERVAL * 3
local LOAD_ATTEMPTS = 5

local PlayerData = {}

PlayerData.Loaded = Signal.new() :: Signal.Signal<Player, Profile>
PlayerData.Releasing = Signal.new() :: Signal.Signal<Player, Profile>

local profiles: { [Player]: Profile } = {}
local saving: { [Player]: boolean } = {}
-- A trava é por SESSÃO (GUID), não por servidor: quem sai e volta pro mesmo
-- servidor espera a sessão antiga terminar de salvar em vez de reaproveitar a trava.
local sessionIds: { [Player]: string } = {}
local lastSave: { [Player]: number } = {}
local store: DataStore? = nil

-- Em Studio sem "Enable Studio Access to API Services", o DataStore falha:
-- caímos num modo sem salvar pra dar pra testar mesmo assim.
local memoryOnly = false

local function deepCopy<T>(t: T): T
	if typeof(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in t :: any do
		out[k] = deepCopy(v)
	end
	return (out :: any) :: T
end

local function withRetry(attempts: number, fn: () -> ()): (boolean, string?)
	local delaySeconds = 1
	local lastErr: string? = nil
	for attempt = 1, attempts do
		local ok, err = pcall(fn)
		if ok then
			return true, nil
		end
		lastErr = tostring(err)
		warn(`[PlayerData] tentativa {attempt}/{attempts} falhou: {err}`)
		if attempt < attempts then
			task.wait(delaySeconds)
			delaySeconds = math.min(delaySeconds * 2, 16)
		end
	end
	return false, lastErr
end

-- Preenche campos que faltam com o padrão (perfis antigos ganham campos novos).
local function reconcile(data: any, template: any)
	for k, v in template do
		if data[k] == nil then
			data[k] = deepCopy(v)
		elseif
			typeof(v) == "table"
			and typeof(data[k]) == "table"
			and next(v) ~= nil
			and #v == 0
		then
			reconcile(data[k], v)
		end
	end
end

local MIGRATIONS: { [number]: (any) -> any } = {
	-- [1] = function(data) ... return data end,
}

local function migrate(data: any): any
	if typeof(data.version) ~= "number" then
		data.version = Types.PROFILE_VERSION
	end
	while data.version < Types.PROFILE_VERSION do
		local step = MIGRATIONS[data.version]
		if step then
			data = step(data)
		end
		data.version += 1
	end
	reconcile(data, Types.defaultProfile())
	return data
end

local function keyFor(player: Player): string
	return `u_{player.UserId}`
end

type Stored = { data: any, lock: { job: string, time: number }? }

local function load(player: Player): Profile?
	local sid = HttpService:GenerateGUID(false)
	if memoryOnly or not store then
		sessionIds[player] = sid
		return Types.defaultProfile()
	end
	local ds = store :: DataStore
	local result: Profile? = nil
	local lockedElsewhere = false

	for _ = 1, LOAD_ATTEMPTS do
		lockedElsewhere = false
		local ok = withRetry(3, function()
			ds:UpdateAsync(keyFor(player), function(old: Stored?)
				local now = os.time()
				local lock = old and old.lock
				if lock and lock.job ~= sid and now - lock.time < LOCK_STALE_AFTER then
					lockedElsewhere = true
					return nil -- aborta: outra sessão ainda é dona
				end
				local data = if old and old.data then migrate(old.data) else Types.defaultProfile()
				result = data
				return { data = data, lock = { job = sid, time = now } }
			end)
		end)
		if not ok then
			return nil
		end
		if not lockedElsewhere then
			sessionIds[player] = sid
			return result
		end
		task.wait(4) -- a outra sessão provavelmente está terminando de salvar
	end
	return nil
end

-- Devolve (salvou, perdeuATrava)
local function save(player: Player, release: boolean): (boolean, boolean)
	local profile = profiles[player]
	local sid = sessionIds[player]
	if not profile or not sid then
		return false, false
	end
	if memoryOnly or not store then
		return true, false
	end
	if saving[player] then
		-- outro save em andamento: espera ele terminar e salva de novo
		local t = os.clock()
		while saving[player] and os.clock() - t < 30 do
			task.wait(0.2)
		end
	end
	saving[player] = true
	local ds = store :: DataStore
	profile.lastOnline = os.time()
	local snapshot = deepCopy(profile)
	local lostLock = false
	local ok = withRetry(4, function()
		ds:UpdateAsync(keyFor(player), function(old: Stored?)
			if old and old.lock and old.lock.job ~= sid then
				-- outra sessão pegou a trava: não sobrescreve
				lostLock = true
				return nil
			end
			return {
				data = snapshot,
				lock = if release then nil else { job = sid, time = os.time() },
			}
		end)
	end)
	saving[player] = nil
	lastSave[player] = os.clock()
	return ok and not lostLock, lostLock
end

local function onPlayerAdded(player: Player)
	local profile = load(player)
	if not player.Parent then
		-- saiu durante o load: libera a trava que acabamos de pegar
		if profile then
			profiles[player] = profile
			save(player, true)
			profiles[player] = nil
		end
		sessionIds[player] = nil
		return
	end
	if not profile then
		player:Kick(
			"Não deu pra carregar seu ferro-velho agora. Entra de novo em alguns segundos!"
		)
		return
	end
	profiles[player] = profile
	lastSave[player] = os.clock()
	PlayerData.Loaded:Fire(player, profile)
end

local function onPlayerRemoving(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	PlayerData.Releasing:Fire(player, profile)
	save(player, true)
	profiles[player] = nil
	sessionIds[player] = nil
	lastSave[player] = nil
	-- solta conexões presas ao objeto Player (CharacterAdded etc.)
	task.delay(10, function()
		if not player.Parent then
			player:Destroy()
		end
	end)
end

function PlayerData.get(player: Player): Profile?
	return profiles[player]
end

function PlayerData.all(): { [Player]: Profile }
	return profiles
end

-- Salva agora sem liberar a trava (usado em compras com Robux)
function PlayerData.saveNow(player: Player): boolean
	local ok = save(player, false)
	return ok
end

function PlayerData.isMemoryOnly(): boolean
	return memoryOnly
end

function PlayerData.init()
	local ok = pcall(function()
		store = DataStoreService:GetDataStore(STORE_NAME)
		if RunService:IsStudio() then
			-- testa acesso; sem API Services liberado isso falha
			(store :: DataStore):GetAsync("__probe")
		end
	end)
	if not ok then
		memoryOnly = true
		warn(
			"[PlayerData] DataStore indisponível: rodando SEM salvar (ative API Services no Studio)"
		)
	end
end

local function autosave(player: Player)
	local _, lostLock = save(player, false)
	if lostLock and player.Parent then
		-- outra sessão assumiu: continuar jogando aqui perderia progresso
		profiles[player] = nil
		player:Kick("Seu ferro-velho foi aberto em outro servidor.")
	end
end

function PlayerData.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerAdded, p)
	end

	-- autosave: cada jogador a cada AUTOSAVE_INTERVAL desde o último save
	-- (o lastSave inicial no load já espalha os saves no tempo)
	task.spawn(function()
		while true do
			task.wait(1)
			local now = os.clock()
			for player in profiles do
				if not saving[player] and now - (lastSave[player] or 0) >= AUTOSAVE_INTERVAL then
					lastSave[player] = now
					task.spawn(autosave, player)
				end
			end
		end
	end)

	game:BindToClose(function()
		if RunService:IsStudio() and memoryOnly then
			return
		end
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				save(player, true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return PlayerData

--!strict
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local S = require(RS.SlothModules).Config
local Sim = require(RS.SlothModules).Simulation
local Stage = require(script.Parent.Stage)
local Fighters = require(script.Parent.Fighters)
local Bot = require(script.Parent.BotService)
local Sloth = require(RS.SlothModules).Sloth
local strike = require(script.Parent.CombatService)
local Greed = require(script.Parent.Modes.GreedMode)
local Types = require(script.Parent.Modes.ModeInterface)
local R = RS.Remotes
local T = S.Tuning
local A, M = T.Arena, T.Match
type Fighter = Fighters.Fighter
local roster: { [Player]: Fighter } = {}
local gates: { [Player]: number } = {}
local padTime: { [Player]: { part: Part, since: number } } = {}
local pair: { Fighter } = {}
local round, deadline, started, nextSync, sequence = 0, 0, 0, 0, 0
local phase, trap, result = "Lobby", "CLOSED", ""
local sloth = false
local mode: Types.Mode? = nil
local brain: typeof(Bot.new())? = nil
local move, roll, attack = Vector3.zero, false, false
local nextThink = 0
local loading = false

local function valid(f: Fighter)
	return f.model.Parent ~= nil
		and f.body.root.Parent ~= nil
		and f.body.hum.Health > 0
		and (not f.player or roster[f.player] == f)
end
local function sendState()
	for i, f in pair do
		if f.player and f.player.Parent then
			local other = pair[3 - i]
			R.RoundState:FireClient(f.player, {
				phase = phase,
				round = round,
				ends = deadline,
				opponent = other.name,
				score = f.score,
				rival = other.score,
				wins = f.wins,
				losses = other.wins,
				isDemonTime = round >= M.firstDemonTimeRound,
				trap = trap,
				result = result,
				sloth = sloth,
			})
		end
	end
end
local function resetSpawns(lock: number, active: boolean)
	for i, f in pair do
		local p = A.center + Vector3.new(0, A.spawnHeight, if i == 1 then A.startOffset else -A.startOffset)
		Fighters.place(f, CFrame.lookAt(p, A.center + Vector3.yAxis * A.spawnHeight), lock, active)
	end
end
local function clearRound()
	if mode then
		mode:End()
		mode = nil
	end
	if brain then
		brain.cleanup()
		brain = nil
	end
	move, roll, attack = Vector3.zero, false, false
	trap = Stage.trap(0)
end
local function finish()
	clearRound()
	for _, f in pair do
		if f.player then
			if valid(f) then
				Fighters.place(f, CFrame.new(M.lobby), 0, false)
				R.RoundState:FireClient(f.player, { phase = "Lobby", round = 0 })
			end
		else
			f.model:Destroy()
		end
	end
	table.clear(pair)
	table.clear(padTime)
	phase = "Lobby"
	round = 0
end
local function beginRound()
	round += 1
	Stage.setHour(round)
	phase, result = "Round", ""
	started = time()
	deadline = workspace:GetServerTimeNow() + M.roundSeconds
	local actors: { Types.Fighter } = {}
	for _, f in pair do
		f.score = 0
		table.insert(actors, f.actor)
		if not f.player then
			brain = Bot.new()
		end
	end
	resetSpawns(0, true)
	local gameMode = Greed.new()
	gameMode:Init({ fighters = actors, isDemonTime = round >= M.firstDemonTimeRound, stage = Stage.arena })
	gameMode:Start()
	mode = gameMode
	sendState()
end
local function endRound()
	local a, b = pair[1], pair[2]
	if a.score ~= b.score then
		local winner = if a.score > b.score then a else b
		winner.wins += 1
		result = winner.name .. " wins the round"
	else
		result = "Round drawn"
	end
	clearRound()
	phase = "Break"
	sloth = false
	if round == M.rounds then
		phase = "Result"
		if a.wins ~= b.wins then
			result = (if a.wins > b.wins then a.name else b.name) .. " wins the match"
		else
			-- Design doc v2: a tie after six rounds is Sloth's decision, and midnight is reserved for it.
			sloth = true
			Stage.setHour(M.rounds + 1)
			result = Sloth.decide(a.name, a, b.name, b)
		end
	end
	deadline = workspace:GetServerTimeNow() + M.intermission
	resetSpawns(M.intermission, false)
	sendState()
end
local function start(a: Fighter, b: Fighter)
	pair = { a, b }
	for _, f in pair do
		f.wins, f.DistanceTravelled, f.WeaponSwings, f.RollsUsed = 0, 0, 0, 0
	end
	table.clear(padTime)
	beginRound()
end
local function onPad(pos: Vector3, pad: Part)
	local d = pos - pad.Position
	return d.Y > 0 and d.Y < A.spawnHeight + 2 and Sim.flat(d).Magnitude <= M.padRadius
end
local function lobby(now: number)
	if loading then
		return
	end
	local first, solo = nil :: Fighter?, nil :: Fighter?
	for p, f in roster do
		if not valid(f) then
			continue
		end
		local pos = f.body.root.Position
		local pad = if onPad(pos, Stage.solo) then Stage.solo elseif onPad(pos, Stage.duel) then Stage.duel else nil
		local held = padTime[p]
		if not pad then
			padTime[p] = nil
		elseif not held or held.part ~= pad then
			padTime[p] = { part = pad, since = now }
		elseif now - held.since >= M.standSeconds then
			if pad == Stage.solo then
				solo = f
			elseif first then
				start(first, f)
				return
			else
				first = f
			end
		end
	end
	if solo then
		local human = solo
		loading = true
		task.spawn(function()
			local ok, rig = pcall(Bot.spawn)
			loading = false
			if not ok then
				warn("Practice bot unavailable", rig)
				return
			end
			if not valid(human) or not onPad(human.body.root.Position, Stage.solo) then
				rig:Destroy()
				return
			end
			start(human, Fighters.new(rig, nil, T.Bot.style, T.Bot.weapon))
		end)
	end
end
local function update(now: number)
	if #pair == 0 then
		lobby(now)
		return
	end
	if not valid(pair[1]) or not valid(pair[2]) then
		finish()
		return
	end
	if now >= deadline then
		if phase == "Round" then
			endRound()
		elseif phase == "Result" then
			finish()
		else
			beginRound()
		end
		return
	end
	local m = mode
	if not m then
		return
	end
	local state = Stage.trap(time() - started)
	local changed = trap ~= state
	trap = state
	m:Tick(time())
	for _, f in pair do
		local score = m:GetScores()[f.actor]
		if score ~= f.score then
			f.score = score
			changed = true
		end
	end
	if changed then
		sendState()
	end
	if brain and time() >= nextThink and not pair[2].pose then
		nextThink = time() + T.Bot.decisionInterval
		local bot = pair[2].body
		move, roll, attack = brain.decide(bot, pair[1].body, m:Nearest(bot.root.Position), trap ~= "CLOSED")
	end
end

local function respawn(f: Fighter)
	local r = f.body.root
	local dir = Sim.unit(r.Position - A.center)
	local pos = A.center - dir * (A.radius - A.edgeInset) + Vector3.yAxis * A.spawnHeight
	Fighters.place(f, CFrame.lookAt(pos, pos + dir), M.ringOutImmobileSeconds, true, M.ringOutInvulnSeconds)
	if mode then
		mode:OnRingOut(f.actor)
	end
end
Run:BindToSimulation(function(dt)
	for p, f in roster do
		if f.body.root.Parent and f.body.hum.Health > 0 then
			if f.body.root.Position.Y < M.ringOutY and not f.pose then
				if f.playing then
					respawn(f)
				else
					Fighters.place(f, CFrame.new(M.lobby), 0, false)
				end
			end
			Fighters.prepare(f)
			Sim.playerStep(p, f.body, dt)
		end
	end
	-- Apply queued bot resets even between rounds. Otherwise the last plane
	-- velocity keeps moving the rig while there is no active mode.
	local m = mode
	for _, f in pair do
		if not f.body.root.Parent or f.body.hum.Health <= 0 then
			return
		end
		if not f.player then
			if f.body.root.Position.Y < M.ringOutY and not f.pose then
				respawn(f)
			end
			Fighters.prepare(f)
			Sim.step(f.body, dt, move, roll, attack)
			roll, attack = false, false
		end
		if m then
			Fighters.track(f)
		end
	end
	if not m then
		return
	end
	for i, f in pair do
		local target = pair[3 - i]
		if strike(f.body, target.body, dt) then
			m:OnHit(f.actor, target.actor)
		end
	end
end, Enum.StepFrequency.Hz60)

Run.PostSimulation:Connect(function()
	local now = workspace:GetServerTimeNow()
	update(now)
	if now < nextSync then
		return
	end
	nextSync = now + M.snapshotSeconds
	sequence += 1
	for p, f in roster do
		if not valid(f) then
			continue
		end
		local r = f.body.root
		local hold = padTime[p]
		R.SyncStats:FireClient(
			p,
			sequence,
			r:GetAttribute("Energy") or T.Stamina.max,
			math.max(0, (r:GetAttribute("LockUntil") or 0) - time()),
			f.style,
			f.weapon,
			if hold then math.min(1, (now - hold.since) / M.standSeconds) else 0,
			#pair > 0,
			math.round(f.DistanceTravelled),
			f.WeaponSwings,
			f.RollsUsed
		)
	end
end)
-- The remaining remotes are outbound only. VoteMode is deliberately unbound.
R.LoadoutSelect.OnServerEvent:Connect(function(p: Player, ...)
	local now = time()
	if now < (gates[p] or 0) then
		return
	end
	gates[p] = now + M.loadoutCooldown
	local f = roster[p]
	if not f or not valid(f) or table.find(pair, f) or select("#", ...) ~= 2 then
		return
	end
	local style, weapon = ...
	if typeof(style) ~= "string" or typeof(weapon) ~= "string" or #style > 24 or #weapon > 24 then
		return
	end
	if not S.Styles[style] or not S.Weapons[weapon] then
		return
	end
	Fighters.equip(f, style, weapon)
end)
local function join(p: Player)
	p.RespawnLocation = Stage.spawn
	RS.Inputs.PlayContext:Clone().Parent = p
	local function character(c: Model)
		padTime[p] = nil
		local root = c:WaitForChild("HumanoidRootPart", 10)
		local hum = c:WaitForChild("Humanoid", 10)
		if not root or not hum or p.Character ~= c or not p.Parent or (roster[p] and roster[p].model == c) then
			return
		end
		local old = roster[p]
		roster[p] = Fighters.new(c, p, if old then old.style else "Caveman", if old then old.weapon else "StopSign")
		R.RoundState:FireClient(p, { phase = "Lobby", round = 0 })
	end
	p.CharacterAdded:Connect(character)
	if p.Character then
		task.spawn(character, p.Character)
	end
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(p)
	roster[p], padTime[p], gates[p] = nil, nil, nil
end)
for _, p in Players:GetPlayers() do
	join(p)
end

--!strict
-- The server-authoritative 1v1 match: random round 1, loser picks rounds 2-6, Demon Time variants in
-- rounds 4-6, a grandfather-clock intro before every round, Sloth on a 6-round draw, forfeit after three
-- straight losses, and AFK termination. Phases: Lobby -> Intro -> Round -> Break -> Pick -> Intro ... -> Result.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Modules = require(RS.SlothModules)
local S, Sim, Rules = Modules.Config, Modules.Simulation, Modules.MatchRules
local Stage = require(script.Parent.Stage)
local Fighters = require(script.Parent.Fighters)
local Bot = require(script.Parent.BotService)
local Picks = require(script.Parent.PickService)
local strike = require(script.Parent.CombatService)
local Types = require(script.Parent.Modes.ModeInterface)
local R = RS.Remotes
local T = S.Tuning
local A, M = T.Arena, T.Match
type Fighter = Fighters.Fighter
type Verdict = { winner: number, distance: number, swings: number, rolls: number }
type Summary = { reason: string, winner: number, verdict: Verdict? }
type BaseId = "Greed" | "Lust" | "Wrath"
type GameDefinition = typeof(S.Modes.games.Greed)
-- Game id -> mode module. Looked up by the id from Config.Modes, never branched on.
local modes: { [string]: { new: () -> Types.Mode } } = {
	Greed = require(script.Parent.Modes.GreedMode) :: any,
	Gluttony = require(script.Parent.Modes.GluttonyMode),
	Lust = require(script.Parent.Modes.LustMode) :: any,
	Envy = require(script.Parent.Modes.EnvyMode),
	Wrath = require(script.Parent.Modes.WrathMode) :: any,
	Pride = require(script.Parent.Modes.PrideMode),
}
local rng = Random.new()
local roster: { [Player]: Fighter } = {}
local gates: { [Player]: number } = {}
local padTime: { [Player]: { part: Part, since: number } } = {}
local pair: { Fighter } = {}
local round, deadline, started, nextSync, sequence, matchStart = 0, 0, 0, 0, 0, 0
local phase, trap, result = "Lobby", "CLOSED", ""
local sloth = false
local stage: Types.StageApi? = nil
local current: GameDefinition? = nil
local lastPick: { [Fighter]: BaseId } = {}
local streak: { [Fighter]: number } = {}
local idle: { [Fighter]: number } = {}
local moved: { [Fighter]: boolean } = {}
local loser: Fighter? = nil
local options: { string } = {}
local summary: Summary? = nil
local rivalTags: { [Fighter]: string } = {}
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
local function index(f: Fighter): number
	return if pair[1] == f then 1 else 2
end
local function effort(f: Fighter)
	return {
		DistanceTravelled = math.round(f.DistanceTravelled),
		WeaponSwings = f.WeaponSwings,
		RollsUsed = f.RollsUsed,
	}
end
local function tags(f: Fighter): string
	local out = {}
	for _, s in Sim.status(f.body.root, time()) do
		table.insert(out, s.text)
	end
	return table.concat(out, "  ")
end
local function sendState()
	for i, f in pair do
		if f.player and f.player.Parent then
			local other = pair[3 - i]
			local s = summary
			local g = current
			R.RoundState:FireClient(f.player, {
				phase = phase,
				round = round,
				ends = deadline,
				opponent = other.name,
				score = f.score,
				rival = other.score,
				wins = f.wins,
				losses = other.wins,
				isDemonTime = Rules.isDemonTime(round),
				trap = trap,
				result = result,
				sloth = sloth,
				game = if g then g.id else nil,
				stage = if g then g.stage else nil,
				picking = phase == "Pick" and loser == f,
				options = if phase == "Pick" and loser == f then options else nil,
				streak = streak[f] or 0,
				canForfeit = (phase == "Break" or phase == "Pick") and Rules.canForfeit(streak[f] or 0),
				rivalTags = tags(other),
				-- Result screen, from this player's side: outcome = "Win", "Loss", "Draw" or "NoResult".
				summary = if s
					then {
						reason = s.reason,
						outcome = if s.winner == 0
							then (if s.reason == "NoResult" then "NoResult" else "Draw")
							elseif s.winner == i then "Win"
							else "Loss",
						you = effort(f),
						them = effort(other),
						verdict = if s.verdict
							then {
								distance = if s.verdict.distance == 0
									then 0
									elseif s.verdict.distance == i then 1
									else 2,
								swings = if s.verdict.swings == 0 then 0 elseif s.verdict.swings == i then 1 else 2,
								rolls = if s.verdict.rolls == 0 then 0 elseif s.verdict.rolls == i then 1 else 2,
							}
							else nil,
						wins = f.wins,
						losses = other.wins,
					}
					else nil,
			})
		end
	end
end
local function placeAll(lock: number, active: boolean)
	local s = stage
	if not s then
		return
	end
	for i, f in pair do
		Fighters.place(f, s.spawn(i), lock, active)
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
	-- Modes clear their own effects; this catches anything a mode left behind.
	for _, f in pair do
		Sim.clearEffects(f.body.root)
	end
	move, roll, attack = Vector3.zero, false, false
	if stage then
		trap = stage.tick(0)
	end
end
local function finish()
	clearRound()
	Picks.close()
	if matchStart > 0 then
		print(string.format("[SlothPVP] match ended after %.1f s (%d rounds)", time() - matchStart, round))
	end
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
	Stage.teardown()
	table.clear(pair)
	table.clear(padTime)
	table.clear(lastPick)
	table.clear(streak)
	table.clear(idle)
	table.clear(moved)
	table.clear(rivalTags)
	phase, round, matchStart = "Lobby", 0, 0
	stage, current, loser, summary, sloth = nil, nil, nil, nil, false
end
-- Ends the match now (forfeit, AFK) or after round six. Sloth plays Midnight before the result.
local function conclude(s: Summary)
	clearRound()
	Picks.close()
	summary = s
	phase = "Result"
	sloth = s.reason == "Sloth"
	local names = { pair[1].name, pair[2].name }
	result = if s.reason == "NoResult"
		then "No result"
		elseif s.winner == 0 then "Match drawn: Sloth could not split it"
		elseif s.reason == "Forfeit" then names[3 - s.winner] .. " forfeits: " .. names[s.winner] .. " wins"
		elseif s.reason == "AFK" then names[3 - s.winner] .. " was AFK: AFK loss"
		elseif s.reason == "Sloth" then names[s.winner] .. " wins the Sloth tiebreaker (less effort)"
		else names[s.winner] .. " wins the match"
	if sloth and stage then
		stage.setHour(M.rounds + 1)
	end
	deadline = workspace:GetServerTimeNow() + M.resultSeconds + (if sloth then M.cutsceneSeconds else 0)
	placeAll(M.resultSeconds + M.cutsceneSeconds, false)
	sendState()
end
-- Load the next round's game (resolved for Demon Time), swap in its stage and play the intro.
local function prepare(base: BaseId)
	round += 1
	local g = S.Modes.games[Rules.resolve(base, round)]
	current = g
	local s = Stage.use(g.stage)
	stage = s
	s.setHour(round)
	trap = s.tick(0)
	phase, result = "Intro", ""
	deadline = workspace:GetServerTimeNow() + M.cutsceneSeconds
	placeAll(M.cutsceneSeconds, true)
	sendState()
end
local function place(actor: Types.Fighter, pose: CFrame, lock: number)
	for _, f in pair do
		if f.actor == actor then
			Fighters.place(f, pose, lock, true)
		end
	end
end
local function beginRound()
	local g, s = current, stage
	if not g or not s then
		return
	end
	phase = "Round"
	started = time()
	deadline = workspace:GetServerTimeNow() + M.roundSeconds
	local actors: { Types.Fighter } = {}
	for _, f in pair do
		f.score = 0
		moved[f] = f.player == nil -- the bot is never AFK
		table.insert(actors, f.actor)
		if not f.player then
			brain = Bot.new()
		end
	end
	local m = modes[g.id].new()
	m:Init({
		fighters = actors,
		isDemonTime = g.demonTime,
		stage = s,
		place = place,
		resetClock = function(seconds: number)
			deadline = workspace:GetServerTimeNow() + seconds
			sendState()
		end,
		remaining = function()
			return deadline - workspace:GetServerTimeNow()
		end,
	})
	m:Start()
	mode = m
	sendState()
end
-- Loser picks; a drawn round or a bot loser gets a server pick. Games may repeat; a player only can't
-- repeat their own most recent pick.
local function openPick()
	local picker = loser
	local legal = Rules.legalPicks(if picker then lastPick[picker] else nil)
	if picker and picker.player then
		options = legal
		Picks.open(picker.player, legal)
		phase = "Pick"
		deadline = workspace:GetServerTimeNow() + T.Pick.seconds
		sendState()
		return
	end
	local base = Rules.randomPick(legal, rng)
	if picker then
		lastPick[picker] = base
	end
	prepare(base)
end
local function endRound()
	local m = mode
	if not m then
		return
	end
	local winner: Fighter? = nil
	local actor = m:Winner()
	for _, f in pair do
		if f.actor == actor then
			winner = f
		end
	end
	loser = nil
	for _, f in pair do
		local outcome = if not winner then "Draw" elseif winner == f then "Win" else "Loss"
		streak[f] = Rules.nextStreak(streak[f] or 0, outcome)
		idle[f] = Rules.nextIdle(idle[f] or 0, moved[f] == true)
		if outcome == "Loss" then
			loser = f
		end
	end
	if winner then
		winner.wins += 1
		result = winner.name .. " wins the round"
	else
		result = "Round drawn"
	end
	clearRound()
	local afk, idler = Rules.afkOutcome(round, idle[pair[1]], idle[pair[2]])
	if afk then
		conclude({
			reason = if afk == "AfkLoss" then "AFK" else "NoResult",
			winner = if idler > 0 then 3 - idler else 0,
		})
		return
	end
	if round == M.rounds then
		local a, b = pair[1], pair[2]
		-- Compare the raw stats; effort() rounds them for the result screen only.
		local final = Rules.matchResult(a.wins, b.wins, a, b)
		conclude({ reason = if final.sloth then "Sloth" else "Rounds", winner = final.winner, verdict = final.verdict })
		return
	end
	phase = "Break"
	deadline = workspace:GetServerTimeNow() + M.intermission
	placeAll(M.intermission + T.Pick.seconds, false)
	sendState()
end
local function start(a: Fighter, b: Fighter)
	pair = { a, b }
	for _, f in pair do
		f.wins, f.DistanceTravelled, f.WeaponSwings, f.RollsUsed = 0, 0, 0, 0
		streak[f], idle[f] = 0, 0
	end
	table.clear(padTime)
	round, sloth, summary, loser, matchStart = 0, false, nil, nil, time()
	prepare(Rules.firstGame(rng))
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
	if phase == "Pick" then
		local choice = Picks.choice()
		if choice or now >= deadline then
			local base = (choice or Rules.randomPick(options, rng)) :: BaseId
			if not choice then
				print("[SlothPVP] pick timed out; server picked " .. base)
			end
			local picker = loser
			if picker then
				lastPick[picker] = base
			end
			Picks.close()
			prepare(base)
		end
		return
	end
	if now >= deadline then
		if phase == "Round" then
			-- Credit the last slice of the round (Satisfied time, survival, a last-step ring-out) before
			-- deciding it. A final-stretch Lust tag in that tick resets the clock and the round goes on.
			local m = mode
			if m then
				m:Tick(time())
			end
			if workspace:GetServerTimeNow() >= deadline then
				endRound()
			end
		elseif phase == "Result" then
			finish()
		elseif phase == "Break" then
			openPick()
		elseif phase == "Intro" then
			beginRound()
		end
		return
	end
	local m, s = mode, stage
	if not m or not s then
		return
	end
	local state = s.tick(time() - started)
	local changed = trap ~= state
	trap = state
	m:Tick(time())
	local scores = m:GetScores()
	for _, f in pair do
		local score = scores[f.actor]
		if score ~= f.score then
			f.score = score
			changed = true
		end
		local t = tags(f)
		if rivalTags[f] ~= t then
			rivalTags[f] = t
			changed = true
		end
	end
	if changed then
		sendState()
	end
	if brain and time() >= nextThink and not pair[2].pose then
		nextThink = time() + T.Bot.decisionInterval
		local bot = pair[2].body
		move, roll, attack = brain.decide(bot, pair[1].body, m:Advise(pair[2].actor), s)
	end
end

local function respawn(f: Fighter)
	local s = stage
	if not s then
		Fighters.place(f, CFrame.new(M.lobby), 0, false)
		return
	end
	Fighters.place(f, s.respawn(f.body.root.Position), M.ringOutImmobileSeconds, true, M.ringOutInvulnSeconds)
	if mode then
		mode:OnRingOut(f.actor)
	end
end
-- Falling below the ring-out height, or standing on a crumbled ROYALE ring, takes the same path.
local function fell(f: Fighter): boolean
	local pos = f.body.root.Position
	local s = stage
	return not f.pose and (pos.Y < M.ringOutY or (phase == "Round" and s ~= nil and f.playing and s.isOut(pos)))
end
-- AFK: any move, roll or jump input this round counts as activity (read from the simulation inputs).
local function active(p: Player, f: Fighter): boolean
	local ctx = p:FindFirstChild("PlayContext")
	local rollAction = ctx and ctx:FindFirstChild("Roll") :: InputAction?
	local contexts = p:FindFirstChild("InputContexts")
	local character = contexts and contexts:FindFirstChild("CharacterContext")
	local jump = character and character:FindFirstChild("JumpAction") :: InputAction?
	local cm = f.model:FindFirstChildOfClass("ControllerManager")
	local dir = if cm then cm.MovingDirection else f.body.hum.MoveDirection
	return Sim.flat(dir).Magnitude > T.AFK.moveThreshold
		or (rollAction ~= nil and rollAction:GetState() == true)
		or (jump ~= nil and jump:GetState() == true)
end
Run:BindToSimulation(function(dt)
	for p, f in roster do
		if f.body.root.Parent and f.body.hum.Health > 0 then
			if fell(f) then
				if f.playing then
					respawn(f)
				else
					Fighters.place(f, CFrame.new(M.lobby), 0, false)
				end
			end
			Fighters.prepare(f)
			Sim.playerStep(p, f.body, dt)
			if phase == "Round" and not moved[f] and table.find(pair, f) and active(p, f) then
				moved[f] = true
			end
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
			if fell(f) then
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
-- A forfeit is legal between rounds (Break or Pick) after three straight lost rounds.
Picks.bind(function(p: Player): boolean
	local f = roster[p]
	if not f or not table.find(pair, f) or (phase ~= "Break" and phase ~= "Pick") then
		return false
	end
	if not Rules.canForfeit(streak[f] or 0) then
		return false
	end
	conclude({ reason = "Forfeit", winner = 3 - index(f) })
	return true
end)
-- VoteMode is deliberately unbound (reserved for a later milestone).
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
	Picks.forget(p)
end)
for _, p in Players:GetPlayers() do
	join(p)
end

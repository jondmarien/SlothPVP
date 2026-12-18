--!strict
-- Only mapped by tests.project.json. Pure match-rule checks; run the test place and inspect Output.
local Modules = require(game.ReplicatedStorage.SlothModules)
local Rules = Modules.MatchRules
local S = Modules.Config
local T = S.Tuning

local function same(actual: { string }, expected: { string }, what: string)
	assert(#actual == #expected, string.format("%s: got {%s}", what, table.concat(actual, ",")))
	for i, v in expected do
		assert(actual[i] == v, string.format("%s: got {%s}", what, table.concat(actual, ",")))
	end
end

-- Config: six games, three stages, base <-> Demon Time pairings.
local games = S.Modes.games
local count = 0
for _ in games do
	count += 1
end
assert(count == 6, "six games")
for base, variant in { Greed = "Gluttony", Lust = "Envy", Wrath = "Pride" } do
	assert(games[base].variant == variant and games[variant].base == base, base .. " pairing")
	assert(games[base].stage == games[variant].stage, base .. " shares its stage")
	assert(not games[base].demonTime and games[variant].demonTime, base .. " Demon Time flag")
end
assert(games.Greed.stage == "Arena" and games.Lust.stage == "Obby" and games.Wrath.stage == "Royale", "stages")

-- Demon Time resolution.
assert(not Rules.isDemonTime(3) and Rules.isDemonTime(T.Match.firstDemonTimeRound), "Demon Time starts at 4")
assert(Rules.resolve("Lust", 3) == "Lust" and Rules.resolve("Lust", 4) == "Envy", "variant in Demon Time")
assert(Rules.resolve("Wrath", 6) == "Pride" and Rules.resolve("Greed", 5) == "Gluttony", "variants")

-- Round 1 is random over the base games only.
local seen: { [string]: boolean } = {}
local rng = Random.new(7)
for _ = 1, 200 do
	local first = Rules.firstGame(rng)
	assert(not games[first].demonTime, "round 1 is never a Demon variant")
	seen[first] = true
end
assert(seen.Greed and seen.Lust and seen.Wrath, "round 1 covers all three base games")

-- Loser picks (Francis, Dec 17): games may repeat; a player can't repeat their own most recent pick.
same(Rules.legalPicks(nil), { "Greed", "Lust", "Wrath" }, "first pick is open")
same(Rules.legalPicks("Greed"), { "Lust", "Wrath" }, "own last pick is off the menu")
-- Per player, not global: A picked Greed, so B (last pick Lust) may pick Greed next round.
same(Rules.legalPicks("Lust"), { "Greed", "Wrath" }, "the other player's pick stays open")
assert(Rules.isLegal("Lust", "Greed"), "a game already played is legal again")
assert(not Rules.isLegal("Wrath", "Wrath"), "repeating your own last pick is rejected")
assert(Rules.resolve("Wrath", 5) == "Pride", "a Wrath pick plays Pride in Demon Time")
assert(not Rules.isLegal(nil, "Gluttony"), "a Demon id is not a pick")
assert(not Rules.isLegal(nil, 5), "non-string rejected")
assert(not Rules.isLegal(nil, "Sloth"), "unknown id rejected")
-- A full match: every pick is legal for its picker, and nobody ever repeats their own last pick.
local last: { [number]: any } = {}
for _ = 2, T.Match.rounds do
	local picker = rng:NextInteger(1, 2)
	local options = Rules.legalPicks(last[picker])
	assert(#options == 2 or (#options == 3 and last[picker] == nil), "two or three options")
	local base = Rules.randomPick(options, rng)
	assert(base ~= last[picker], "own pick repeated")
	last[picker] = base
end

-- Forfeit: locked at 0-2 consecutive losses, unlocked at 3, relocked by a win.
local streak = 0
for i = 1, 2 do
	streak = Rules.nextStreak(streak, "Loss")
	assert(not Rules.canForfeit(streak), "locked after " .. i .. " losses")
end
streak = Rules.nextStreak(streak, "Loss")
assert(Rules.canForfeit(streak), "unlocked after 3 losses")
streak = Rules.nextStreak(streak, "Draw")
assert(Rules.canForfeit(streak), "a draw does not relock")
streak = Rules.nextStreak(streak, "Win")
assert(streak == 0 and not Rules.canForfeit(streak), "a win relocks")

-- AFK: two idle rounds terminate; rounds 1-2 = no result, later = AFK loss, both idle = no result.
assert(Rules.nextIdle(1, true) == 0 and Rules.nextIdle(1, false) == 2, "idle streak")
assert(Rules.afkOutcome(1, 1, 0) == nil, "one idle round keeps playing")
assert(Rules.afkOutcome(2, 2, 0) == "NoResult", "idle rounds 1-2: no result")
local kind, loser = Rules.afkOutcome(3, 0, 2)
assert(kind == "AfkLoss" and loser == 2, "idle later: AFK loss")
assert(Rules.afkOutcome(5, 2, 2) == "NoResult", "both idle: no result")

-- Sloth tiebreaker wiring.
local less = { DistanceTravelled = 10, WeaponSwings = 2, RollsUsed = 1 }
local more = { DistanceTravelled = 90, WeaponSwings = 9, RollsUsed = 4 }
local result = Rules.matchResult(4, 2, more, less)
assert(result.winner == 1 and not result.sloth, "round wins decide first")
result = Rules.matchResult(3, 3, more, less)
assert(result.winner == 2 and result.sloth and result.verdict ~= nil, "a tie goes to Sloth")
assert(Rules.matchResult(3, 3, less, less).winner == 0, "unsplittable Sloth is a draw")
-- Raw distances decide, even when both round to the same stud on the result screen.
local near = { DistanceTravelled = 900.1, WeaponSwings = 2, RollsUsed = 1 }
local far = { DistanceTravelled = 900.4, WeaponSwings = 3, RollsUsed = 1 }
assert(Rules.matchResult(3, 3, near, far).winner == 1, "900.1 beats 900.4 before rounding")

-- Clock and title cards: midnight only for Sloth.
local index, clock = Rules.clock(1, false)
assert(index == 1 and clock == 18, "round 1 is 6 PM")
assert(select(2, Rules.clock(4, false)) == 21 and select(2, Rules.clock(6, false)) == 23, "9 PM and 11 PM")
index, clock = Rules.clock(6, true)
assert(index == 7 and clock == T.Match.endClockTime, "midnight only with sloth")
assert(
	Rules.titleCard(1) == "DUSK" and Rules.titleCard(4) == "DEMON TIME" and Rules.titleCard(7) == "MIDNIGHT",
	"cards"
)
assert(Rules.titleCard(2) == "ROUND 2" and Rules.titleCard(6) == "ROUND 6", "round cards")
assert(#S.Theme.titleCards == 7 and S.Theme.titleCards[4] == Color3.fromHex("E11D2A"), "card colors")
assert(
	S.Theme.titleCards[7] == Color3.fromHex("0B0610") and S.Theme.midnightAura == Color3.fromHex("DC143C"),
	"midnight card"
)

-- Lust timers: a tag in the final 10 s resets the clock to 18 s; 15 s without a tag auto-swaps.
assert(Rules.lustTagClock(10) == 18 and Rules.lustTagClock(3) == 18, "final-stretch reset")
assert(Rules.lustTagClock(10.5) == nil, "no reset earlier")
assert(not Rules.lustAutoSwap(14.9, 0) and Rules.lustAutoSwap(15, 0), "auto-swap at 15 s")
assert(Rules.lustWinner(20, 12, 2) == 1 and Rules.lustWinner(12, 12, 2) == 2, "most Satisfied, then holder")

-- Gluttony fat stages, Wrath score, Pride lead.
local stage, progress = Rules.fatAfterApple(0, 0)
assert(stage == 0 and progress == 1, "one apple")
stage, progress = Rules.fatAfterApple(stage, progress)
assert(stage == 1 and progress == 0, "two apples = one stage")
assert(Rules.fatAfterApple(#T.Gluttony.stages, 1) == #T.Gluttony.stages, "capped at the last stage")
for i, s in T.Gluttony.stages do
	assert(s.speed < 1 and s.hitbox > 1, "stage " .. i .. " slows and grows")
	assert(1 - s.speed < s.hitbox - 1, "speed drop is slighter than hitbox growth")
end
assert(Rules.wrathScore(10.9, 1) == 9, "+1 per second, -1 per ring-out")
assert(Rules.prideCapped(5, 3) and not Rules.prideCapped(4, 3), "Pride lead margin")
assert(T.Pride.noSprintSpeedMultiplier == 0.7, "Pride default cap")

-- Royale crumbles from radius 60 to 24 within the round.
local R = T.Royale
assert(T.Arena.radius - R.endRadius == 0.6 * T.Arena.radius, "outer 60% of the diameter crumbles")
local lastCrumble = R.firstCrumbleSeconds + (R.ringCount - 1) * R.crumbleIntervalSeconds
assert(lastCrumble <= T.Match.roundSeconds and R.firstCrumbleSeconds >= R.telegraphSeconds, "crumble timing")

print("M2 match rule checks passed")

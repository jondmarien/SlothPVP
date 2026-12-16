--!strict
-- Server bootstrap and 6-round match loop (rounds are 1 minute; rounds 4-6 are Demon Time, 9 PM -> 11 PM,
-- ending at 12 AM midnight). Owns match state: pads, round timer, scoring, ring-outs, round transitions.
-- Broadcasts state through Remotes.RoundState; validates Remotes.VoteMode and Remotes.LoadoutSelect.

local MatchManager = {}

function MatchManager.init()
	-- TODO: build the Dusk Plaza lobby (1v1 Duel Pad, 1v1 vs. Bot Pad) and the Arena stage on the server.
	-- TODO: start a match when 2 players stand on the Duel Pad, or spawn the practice bot on the vs-Bot Pad.
	-- TODO: run 6 rounds of Greed with a 60s timer, tween Lighting.ClockTime/Atmosphere each round, set Demon Time flag.
	-- TODO: detect ring-outs, respawn at the polar opposite edge with 2s immobility, and clean up everything between rounds.
end

MatchManager.init()

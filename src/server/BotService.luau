--!strict
-- Solo-playtest AI opponent spawned by the 1v1 vs. Bot Pad. The bot moves, rolls, chases objectives
-- (e.g. Greed apples) and swings, using the same server rules as players. Navigation via PathfindingService.

local BotService = {}

function BotService.init()
	-- TODO: spawn/despawn a bot rig with the chosen Style and Weapon.
	-- TODO: bot brain: pick targets, path with PathfindingService, roll to dodge/escape, swing when in range.
	-- TODO: clean up the bot and all its connections at match end (no leaks between rounds).
end

return BotService

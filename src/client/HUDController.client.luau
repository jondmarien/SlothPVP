--!strict
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Gui = game:GetService("GuiService")
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Modules = require(RS.SlothModules)
local S, Sim, Rules = Modules.Config, Modules.Simulation, Modules.MatchRules
local C, T = S.Theme, S.Tuning
local present = require(script.Parent.Presentation)
local R = RS.Remotes
local me = Players.LocalPlayer
local screen = Instance.new("ScreenGui")
screen.Name = "SlothPVP"
screen.ResetOnSpawn = false
screen.Parent = me:WaitForChild("PlayerGui")

local function layout(
	p: GuiObject,
	name: string,
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3?
)
	p.Name = name
	p.Size = UDim2.fromOffset(w, h)
	p.Position = UDim2.fromOffset(x, y)
	p.BorderSizePixel = 0
	p.BackgroundColor3 = color or C.panel
	p.BackgroundTransparency = if color then 0 else 1
	if color then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, math.min(12, h / 2))
		corner.Parent = p
	end
	p.Parent = parent
end
local function panel(name: string, x: number, y: number, w: number, h: number, color: Color3, parent: Instance?)
	local f = Instance.new("Frame")
	layout(f, name, parent or screen, x, y, w, h, color)
	return f
end
local function label(
	parent: Instance,
	title: string,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number,
	color: Color3
)
	local l = Instance.new("TextLabel")
	layout(l, "Label", parent, x, y, w, h, nil)
	l.Text = title
	l.FontFace = C.fonts.serifBold
	l.TextSize = size
	l.TextColor3 = color
	l.TextTruncate = Enum.TextTruncate.AtEnd
	return l
end
local function icon(parent: Instance, name: string, x: number, y: number, size: number)
	local i = Instance.new("ImageLabel")
	layout(i, name, parent, x, y, size, size, nil)
	return i
end
local function button(
	parent: Instance,
	name: string,
	title: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3
)
	local b = Instance.new("TextButton")
	layout(b, name, parent, x, y, w, h, color)
	b.Text = title
	b.FontFace = C.fonts.serifBold
	b.TextSize = 16
	b.TextColor3 = C.ink
	return b
end
local function panelScale(p: GuiObject)
	local size = screen.AbsoluteSize
	return math.min(1, (size.X - 20) / math.max(420, p.Size.X.Offset), (size.Y - 16) / math.max(440, p.Size.Y.Offset))
end
local function pin(p: GuiObject, x: number, y: number, dx: number, dy: number)
	p.AnchorPoint = Vector2.new(x, y)
	p.Position = UDim2.new(x, dx, y, dy)
	local scale = Instance.new("UIScale")
	local function resize()
		scale.Scale = panelScale(p)
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	scale.Parent = p
end
local header = panel("Scoreboard", 0, 0, 454, 86, C.ink)
pin(header, 0.5, 0, 0, 8)
local heading = label(header, "D U S K    P L A Z A", 10, 6, 434, 24, 15, C.gold)
local left = label(header, "", 10, 32, 150, 36, 19, C.mint)
local right = label(header, "", 294, 32, 150, 36, 19, C.coral)
local timer = label(header, "", 161, 29, 132, 42, 31, C.cream)
local count = label(header, "", 30, 63, 394, 19, 12, C.cream)
local badge = icon(header, "ModeIcon", -24, 13, 60)
local hint = label(header, "Hold a pad to play", 10, 32, 434, 44, 22, C.cream)
local status = panel("Message", 0, 0, 338, 42, C.coral)
pin(status, 0.5, 0, 0, 100)
local message = label(status, "", 4, 0, 330, 42, 18, C.ink)
local bar = panel("Stamina", 0, 0, 318, 62, C.ink)
pin(bar, 0.5, 1, 0, -10)
local name = label(bar, "", 8, 3, 302, 28, 14, C.cream)
local track = panel("Track", 16, 36, 286, 12, C.slate, bar)
local fill = panel("Energy", 0, 0, 286, 12, C.mint, track)
local open = button(screen, "Loadout", "LOADOUT", 0, 0, 162, 46, C.gold)
pin(open, 0.5, 1, 0, -82)
local menu = panel("Kit", 0, 0, 538, 486, C.ink)
menu.AnchorPoint = Vector2.new(0.5, 0.5)
local menuScale = Instance.new("UIScale")
menuScale.Parent = menu
menu.Visible = false
local title = label(menu, "CHOOSE YOUR LOADOUT", 12, 12, 514, 36, 22, C.cream)
local movement = label(menu, "MOVEMENT", 18, 49, 244, 28, 14, C.mint)
local weaponHeading = label(menu, "WEAPON", 276, 49, 244, 28, 14, C.gold)
local selectedStyle, selectedWeapon = "Caveman", "StopSign"
local details = label(menu, "", 12, 398, 514, 78, 14, C.cream)
details.TextWrapped = true
local choices: { [string]: TextButton } = {}
local function refresh()
	for id, b in choices do
		local selected = id == selectedStyle or id == selectedWeapon
		b.TextColor3 = if selected then C.ink else C.cream
		b.BackgroundColor3 = if selected then (if id == selectedStyle then C.mint else C.gold) else C.panel
	end
	local style = S.Styles[selectedStyle]
	details.Text = style.speed
		.. " speed   /   "
		.. style.stamina
		.. " stamina   /   "
		.. style.rollDescription
		.. "\n"
		.. S.Weapons[selectedWeapon].description
end
local groups = {
	{ "Robot", "Hedgehog", "Astronaut", "Wizard", "Zombie", "Caveman" },
	{ "StopSign", "FeatherDuster", "Scissors", "Cymbals", "BoxFan", "Hose" },
}
for col, ids in groups do
	for _, id in ids do
		local b = button(
			menu,
			id,
			if col == 1 then S.Styles[id].displayName else S.Weapons[id].displayName,
			0,
			0,
			244,
			39,
			C.panel
		)
		choices[id] = b
		b.Activated:Connect(function()
			if col == 1 then
				selectedStyle = id
			else
				selectedWeapon = id
			end
			refresh()
		end)
	end
end
local equip = button(menu, "Equip", "EQUIP", 276, 350, 244, 39, C.cream)
local function place(item: GuiObject, x: number, y: number, w: number, h: number)
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(w, h)
end
local function resizeMenu()
	-- Reserve the actual scaled lobby panels, including their edge insets.
	local size = screen.AbsoluteSize
	local top = header.Position.Y.Offset + header.Size.Y.Offset * panelScale(header) + 6
	local bottom = size.Y + bar.Position.Y.Offset - bar.Size.Y.Offset * panelScale(bar) - 6
	local height = math.max(1, bottom - top)
	local compact = height < 400 and size.X > size.Y
	local w, h = if compact then 660 else 538, if compact then 224 else 486
	menu.Size = UDim2.fromOffset(w, h)
	menu.Position = UDim2.new(0.5, 0, 0, (top + bottom) / 2)
	menuScale.Scale = math.min(1, math.max(1, size.X - 20) / w, height / h)
	title.Visible = not compact
	if compact then
		place(movement, 10, 0, 312, 28)
		place(weaponHeading, 338, 0, 312, 28)
		place(details, 10, 162, 490, 60)
		place(equip, 510, 170, 140, 44)
	else
		place(movement, 18, 49, 244, 28)
		place(weaponHeading, 276, 49, 244, 28)
		place(details, 12, 398, 514, 78)
		place(equip, 276, 350, 244, 39)
	end
	for col, ids in groups do
		for i, id in ids do
			if compact then
				local x = 10 + (col - 1) * 328 + (i - 1) % 2 * 159
				place(choices[id], x, 28 + (i - 1) // 2 * 45, 153, 40)
			else
				place(choices[id], 18 + (col - 1) * 258, 80 + (i - 1) * 45, 244, 39)
			end
		end
	end
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeMenu)
resizeMenu()
local function toggle(show: boolean)
	menu.Visible = show
	open.Visible = not show
	if show then
		refresh()
	end
	if Input.PreferredInput == Enum.PreferredInput.Gamepad then
		Gui.SelectedObject = if show then choices[selectedStyle] else open
	end
end
open.Activated:Connect(function()
	toggle(true)
end)
equip.Activated:Connect(function()
	R.LoadoutSelect:FireServer(selectedStyle, selectedWeapon)
	toggle(false)
end)
local swing = button(screen, "Attack", "ATTACK", 0, 0, 98, 56, C.coral)
local dodge = button(screen, "Roll", "ROLL", 0, 0, 85, 56, C.mint)
pin(swing, 1, 1, -14, -166)
pin(dodge, 1, 1, -120, -154)
local context = me:WaitForChild("PlayContext")
local function bind(id: string, b: TextButton)
	local action = context:WaitForChild(id) :: InputAction
	local binding = action:WaitForChild("TouchBinding") :: InputBinding
	binding.UIButton = b
	action.Pressed:Connect(function()
		b.BackgroundTransparency = 0.4
		task.delay(0.12, function()
			b.BackgroundTransparency = 0
		end)
	end)
end
bind("Roll", dodge)
bind("Attack", swing)
type Snapshot = {
	phase: string,
	round: number,
	ends: number?,
	opponent: string?,
	score: number?,
	rival: number?,
	wins: number?,
	losses: number?,
	isDemonTime: boolean?,
	trap: string?,
	result: string?,
	sloth: boolean?,
	game: string?,
	stage: string?,
	picking: boolean?,
	options: { string }?,
	streak: number?,
	canForfeit: boolean?,
	rivalTags: string?,
	summary: {
		reason: string,
		outcome: string,
		you: { DistanceTravelled: number, WeaponSwings: number, RollsUsed: number },
		them: { DistanceTravelled: number, WeaponSwings: number, RollsUsed: number },
		verdict: { distance: number, swings: number, rolls: number }?,
		wins: number,
		losses: number,
	}?,
}
local state: Snapshot = { phase = "Lobby", round = 0 }
-- Panels that size themselves to fit the screen (pick and result screens).
-- They sit below the scoreboard, and on touch they stay clear of the joystick and ability buttons.
local function fit(p: GuiObject)
	p.AnchorPoint = Vector2.new(0.5, 0.5)
	local scale = Instance.new("UIScale")
	local function resize()
		local size = screen.AbsoluteSize
		-- Same bounds as the loadout menu: between the scaled scoreboard and stamina bar.
		local top = header.Position.Y.Offset + header.Size.Y.Offset * panelScale(header) + 6
		local bottom = size.Y + bar.Position.Y.Offset - bar.Size.Y.Offset * panelScale(bar) - 6
		local touch = Input.PreferredInput == Enum.PreferredInput.Touch
		local fitted =
			math.min(1, (size.X - (if touch then 300 else 20)) / p.Size.X.Offset, (bottom - top) / p.Size.Y.Offset)
		-- Touch buttons are 56 px tall; never shrink them below 44 px.
		scale.Scale = if touch then math.max(fitted, 44 / 56) else fitted
		p.Position = UDim2.new(0.5, 0, 0, (top + bottom) / 2)
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	Input:GetPropertyChangedSignal("PreferredInput"):Connect(resize)
	resize()
	scale.Parent = p
end
local function hex(color: Color3): string
	return "#" .. color:ToHex()
end

-- Loser-picks screen: one button per legal game (label + icon), a timer bar, the pick highlighted.
local pickPanel = panel("Pick", 0, 0, 520, 268, C.ink)
fit(pickPanel)
pickPanel.Visible = false
local pickTitle = label(pickPanel, "", 12, 8, 496, 30, 20, C.cream)
local pickTrack = panel("Timer", 16, 44, 488, 8, C.slate, pickPanel)
local pickFill = panel("Fill", 0, 0, 488, 8, C.gold, pickTrack)
local pickButtons: { TextButton } = {}
local pickIds: { string } = {}
local picked: string? = nil
local function refreshPicks()
	for i, b in pickButtons do
		local id = pickIds[i]
		local chosen = id ~= nil and id == picked
		b.BackgroundColor3 = if chosen then C.gold else C.panel
		b.TextColor3 = if chosen then C.ink else C.cream
	end
end
for i = 1, 3 do
	local b = button(pickPanel, "Option" .. i, "", 16, 60 + (i - 1) * 64, 488, 56, C.panel)
	b.TextXAlignment = Enum.TextXAlignment.Left
	b.TextWrapped = true
	b.TextSize = 14
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 56)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = b
	icon(b, "Icon", -52, 5, 46)
	b.Visible = false
	b.Activated:Connect(function()
		local id = pickIds[i]
		if id and not picked and state.picking then
			picked = id
			R.PickGame:FireServer(id)
			refreshPicks()
		end
	end)
	table.insert(pickButtons, b)
end

-- Forfeit: always visible during a match, locked (with a label, not only color) until 3 straight losses.
local forfeit = button(screen, "Forfeit", "", 0, 0, 214, 46, C.slate)
pin(forfeit, 1, 0, -12, 8)
forfeit.Visible = false
forfeit.Activated:Connect(function()
	if state.canForfeit then
		R.Forfeit:FireServer()
	end
end)

-- Post-match result screen: round wins and per-player stats; Sloth spells out the 2-of-3 verdict.
local resultPanel = panel("Result", 0, 0, 480, 316, C.ink)
fit(resultPanel)
resultPanel.Visible = false
local outcomeLabel = label(resultPanel, "", 12, 10, 456, 44, 32, C.gold)
local reasonLabel = label(resultPanel, "", 12, 56, 456, 26, 15, C.cream)
local tallyLabel = label(resultPanel, "", 12, 86, 456, 28, 18, C.cream)
label(resultPanel, "LEAST EFFORT", 12, 122, 170, 26, 13, C.lilac)
icon(resultPanel, "SlothIcon", 6, 112, 40).Image = S.Modes.icons.Sloth
label(resultPanel, "YOU", 190, 122, 130, 26, 13, C.mint)
local themHeading = label(resultPanel, "RIVAL", 330, 122, 138, 26, 13, C.coral)
local statRows: { { name: string, key: string, you: TextLabel, them: TextLabel } } = {}
for i, row in { { "Distance", "DistanceTravelled" }, { "Swings", "WeaponSwings" }, { "Rolls", "RollsUsed" } } do
	local y = 152 + (i - 1) * 34
	label(resultPanel, string.upper(row[1]), 12, y, 170, 30, 15, C.cream)
	table.insert(statRows, {
		name = row[1],
		key = row[2],
		you = label(resultPanel, "", 190, y, 130, 30, 18, C.cream),
		them = label(resultPanel, "", 330, y, 138, 30, 18, C.cream),
	})
end
local verdictLabel = label(resultPanel, "", 12, 260, 456, 44, 15, C.gold)
verdictLabel.TextWrapped = true
local resultAt = 0
local lastCut = 0
-- Own status chips (with debuff seconds) and the opponent's, above the stamina bar.
local chips = label(bar, "", -60, -54, 438, 24, 14, C.cream)
chips.RichText = true
chips.TextStrokeTransparency = 0.35
local seq = 0
local prompts = label(bar, "", 0, -26, 318, 24, 14, C.cream)
prompts.TextStrokeTransparency = 0.35
local function controls()
	local touch = Input.PreferredInput == Enum.PreferredInput.Touch
	local gamepad = Input.PreferredInput == Enum.PreferredInput.Gamepad
	prompts.Visible = not touch and state.phase == "Round"
	prompts.Text = if gamepad then "B   Roll      /      X   Attack" else "Q   Roll      /      Click   Attack"
	swing.Visible = touch and state.phase == "Round"
	dodge.Visible = swing.Visible
	if gamepad and open.Visible then
		Gui.SelectedObject = open
	end
end
Input:GetPropertyChangedSignal("PreferredInput"):Connect(controls)
local function render(s: Snapshot)
	state = s
	local lobby = s.phase == "Lobby"
	hint.Visible = lobby
	if not lobby then
		if menu.Visible then
			toggle(false)
		end
		if Gui.SelectedObject == open then
			Gui.SelectedObject = nil
		end
	end
	open.Visible = lobby and not menu.Visible
	controls()
	present.round(s.round, s.phase, s.trap or "CLOSED", s.sloth, heading, s.stage)
	local def = s.game and S.Modes.games[s.game]
	local hour = T.Match.clockTimes[math.clamp(s.round, 1, T.Match.rounds)] - 12
	heading.Text = if lobby
		then "D U S K    P L A Z A"
		elseif s.phase == "Result" then (if s.sloth
			then "MIDNIGHT    /    SLOTH"
			else string.format("FINAL    /    %d PM", hour))
		else string.format(
			"%s    /    %s    /    %d OF %d    /    %d PM",
			if s.isDemonTime then "DEMON TIME" else string.upper(s.stage or ""),
			if def then def.displayName else "",
			s.round,
			T.Match.rounds,
			hour
		)
	badge.Image = if lobby
		then ""
		elseif s.phase == "Result" then (if s.sloth then S.Modes.icons.SlothMidnight else "")
		elseif def then S.Modes.icons[def.id]
		else ""
	left.Text = if lobby then "" else "YOU   " .. tostring(s.score)
	right.Text = if lobby then "" else tostring(s.rival) .. "   " .. tostring(s.opponent)
	count.Text = if lobby then "" else string.format("ROUND WINS     %d   /   %d", s.wins or 0, s.losses or 0)

	-- Round-start cutscene, and Midnight only before a Sloth result.
	if lobby then
		lastCut = 0
	elseif s.phase == "Intro" and lastCut ~= s.round then
		lastCut = s.round
		present.cutscene(screen, s.round, Rules.titleCard(s.round), badge.Image)
	elseif s.phase == "Result" and s.sloth and lastCut <= T.Match.rounds then
		lastCut = T.Match.rounds + 1
		present.cutscene(screen, lastCut, Rules.titleCard(lastCut), badge.Image)
	end

	-- Pick screen.
	local picking = s.phase == "Pick"
	pickPanel.Visible = picking
	if not picking then
		picked = nil
	end
	local options = if s.picking then s.options or {} else {}
	pickTitle.Text = if s.picking then "YOU LOST: PICK THE NEXT GAME" else "OPPONENT IS PICKING THE NEXT GAME"
	for i, b in pickButtons do
		local base = options[i]
		pickIds[i] = base
		b.Visible = base ~= nil
		if base then
			local g = S.Modes.games[Rules.resolve(base :: any, s.round + 1)]
			b.Text = string.format("%s    /    %s\n%s", g.displayName, string.upper(g.stage), g.description)
			local image = b:FindFirstChild("Icon") :: ImageLabel
			image.Image = S.Modes.icons[g.id]
		end
	end
	refreshPicks()
	if picking and s.picking and Input.PreferredInput == Enum.PreferredInput.Gamepad and not picked then
		Gui.SelectedObject = pickButtons[1]
	end

	-- Forfeit button.
	local inMatch = not lobby and s.phase ~= "Result"
	local streak = s.streak or 0
	forfeit.Visible = inMatch
	forfeit.Active = s.canForfeit == true
	forfeit.AutoButtonColor = forfeit.Active
	forfeit.Selectable = forfeit.Active
	forfeit.BackgroundColor3 = if forfeit.Active then C.coral else C.slate
	forfeit.TextColor3 = if forfeit.Active then C.ink else C.cream
	forfeit.Text = if forfeit.Active
		then "FORFEIT MATCH"
		elseif Rules.canForfeit(streak) then "FORFEIT AFTER ROUND"
		else string.format("LOCKED  •  FORFEIT %d/%d", streak, T.Forfeit.lossStreak)

	-- Result screen (after the Midnight cutscene when Sloth decides).
	local sum = s.summary
	if s.phase == "Result" and sum then
		if resultAt == 0 then
			resultAt = os.clock() + (if s.sloth then T.Match.cutsceneSeconds else 0)
		end
		local outcome = sum.outcome
		outcomeLabel.Text = if outcome == "NoResult"
			then "NO RESULT"
			elseif outcome == "Draw" then "DRAW"
			elseif outcome == "Win" then "YOU WIN"
			elseif sum.reason == "AFK" then "AFK LOSS"
			elseif sum.reason == "Forfeit" then "FORFEITED"
			else "YOU LOSE"
		outcomeLabel.TextColor3 = if outcome == "Win" then C.mint elseif outcome == "Loss" then C.coral else C.gold
		reasonLabel.Text = s.result or ""
		tallyLabel.Text = string.format("ROUND WINS     %d   /   %d", sum.wins, sum.losses)
		themHeading.Text = string.upper(s.opponent or "RIVAL")
		local verdict = sum.verdict
		local mine, theirs = 0, 0
		for _, row in statRows do
			local you, them = (sum.you :: any)[row.key], (sum.them :: any)[row.key]
			row.you.Text = tostring(you)
			row.them.Text = tostring(them)
			local who = if verdict
				then (verdict :: any)[if row.key == "DistanceTravelled"
					then "distance"
					elseif row.key == "WeaponSwings" then "swings"
					else "rolls"]
				else 0
			if who == 1 then
				mine += 1
			elseif who == 2 then
				theirs += 1
			end
			row.you.TextColor3 = if who == 1 then C.mint else C.cream
			row.them.TextColor3 = if who == 2 then C.mint else C.cream
		end
		verdictLabel.Text = if not verdict
			then ""
			elseif outcome == "Draw" then "SLOTH could not split it: neither player took two of three."
			else string.format(
				"SLOTH: %s used less effort in %d of 3 stats.",
				if outcome == "Win" then "you" else s.opponent or "your rival",
				if outcome == "Win" then mine else theirs
			)
	else
		resultAt = 0
		resultPanel.Visible = false
	end
end
render(state)
R.RoundState.OnClientEvent:Connect(render)
R.SyncStats.OnClientEvent:Connect(
	function(
		n: number,
		energy: number,
		_remaining: number,
		style: string,
		weapon: string,
		progress: number,
		busy: boolean
	)
		if n <= seq then
			return
		end
		seq = n
		if not menu.Visible then
			selectedStyle = style
			selectedWeapon = weapon
		end
		name.Text = string.format(
			"%s    /    %s     •     %d%%",
			S.Styles[style].displayName,
			S.Weapons[weapon].displayName,
			math.round(energy)
		)
		fill.Size = UDim2.fromScale(energy / T.Stamina.max, 1)
		fill.BackgroundColor3 = if energy < 20 then C.coral else C.mint
		hint.Text = if busy
			then "Match in progress"
			elseif progress == 1 then "Waiting for opponent"
			elseif progress > 0 then string.format("Joining   %d%%", math.floor(progress * 100))
			else "Pale • Duel      Gold • Practice bot"
	end
)
Run.PreRender:Connect(function()
	local s = state
	local lobby = s.phase == "Lobby"
	local remaining = if lobby then 0 else math.max(0, math.ceil((s.ends or 0) - workspace:GetServerTimeNow()))
	timer.Text = if lobby then "" else string.format("%d:%02d", remaining // 60, remaining % 60)
	local msg = ""
	local color = C.coral
	if not lobby then
		-- Read both deadlines together so a delayed stats packet cannot reverse the cues.
		local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		local now = time()
		local lock = if root then (root:GetAttribute("LockUntil") or 0) - now else 0
		local protected = if root then (root:GetAttribute("InvulnerableUntil") or 0) - now else 0
		if s.phase ~= "Round" then
			msg = s.result or ""
		elseif lock > 0 and protected > 0 then
			msg = string.format("RING OUT    /    Frozen %.1f s", math.ceil(lock * 10) / 10)
		elseif protected > 0 then
			msg = string.format("PROTECTED    /    %.1f s", math.ceil(protected * 10) / 10)
			color = C.mint
		elseif s.trap == "WARNING" and s.stage == "Royale" then
			msg = "EDGE CRUMBLING"
		elseif s.trap == "WARNING" then
			msg = "CENTRE OPENING"
		elseif s.trap == "OPEN" then
			msg = "CENTRE OPEN"
		elseif s.round == T.Match.firstDemonTimeRound and remaining > T.Match.roundSeconds - 3 then
			msg = "DEMON TIME"
		end
	end
	if s.phase == "Intro" then
		msg = ""
	elseif s.phase == "Pick" and not s.picking then
		msg = "Opponent is picking"
	end
	status.BackgroundColor3 = color
	message.Text = msg
	status.Visible = msg ~= "" and not resultPanel.Visible
	-- Pick timer bar.
	if s.phase == "Pick" then
		pickFill.Size =
			UDim2.fromScale(math.clamp(((s.ends or 0) - workspace:GetServerTimeNow()) / T.Pick.seconds, 0, 1), 1)
	end
	resultPanel.Visible = resultAt > 0 and os.clock() >= resultAt
	-- Status chips: roles, auras, debuffs (with seconds left), fat stage, Pride's no-sprint handicap.
	local text = ""
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if s.phase == "Round" and root then
		local now = time()
		local parts = {}
		for _, chip in Sim.status(root, now) do
			local tint = (C.status :: any)[chip.key] or C.cream
			local seconds = if chip.ends > 0 then string.format(" %.1f", chip.ends - now) else ""
			table.insert(parts, string.format('<font color="%s">%s%s</font>', hex(tint), chip.text, seconds))
		end
		if #parts > 0 then
			text = "YOU  " .. table.concat(parts, "   ")
		end
		if s.rivalTags and s.rivalTags ~= "" then
			text ..= (if text ~= "" then "     •     " else "") .. "RIVAL  " .. s.rivalTags
		end
	end
	chips.Text = text
end)

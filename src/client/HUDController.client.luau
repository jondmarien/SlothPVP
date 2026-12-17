--!strict
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Gui = game:GetService("GuiService")
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local S = require(RS.SlothModules).Config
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
	l.Font = Enum.Font.GothamBold
	l.TextSize = size
	l.TextColor3 = color
	l.TextTruncate = Enum.TextTruncate.AtEnd
	return l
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
	b.Font = Enum.Font.GothamBold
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
	{ "Unicycle", "Hedgehog", "Astronaut", "Wizard", "Zombie", "Caveman" },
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
}
local state: Snapshot = { phase = "Lobby", round = 0 }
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
	present.round(s.round, s.phase, s.trap or "CLOSED", s.sloth, heading)
	heading.Text = if lobby
		then "D U S K    P L A Z A"
		elseif s.phase == "Result" then (if s.sloth then "MIDNIGHT    /    SLOTH" else "FINAL    /    11 PM")
		else string.format(
			"%s    /    GREED    /    %d OF %d    /    %d PM",
			if s.isDemonTime then "DEMON TIME" else "ARENA",
			s.round,
			T.Match.rounds,
			T.Match.clockTimes[s.round] - 12
		)
	left.Text = if lobby then "" else "YOU   " .. tostring(s.score)
	right.Text = if lobby then "" else tostring(s.rival) .. "   " .. tostring(s.opponent)
	count.Text = if lobby then "" else string.format("ROUND WINS     %d   /   %d", s.wins or 0, s.losses or 0)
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
			else "Mint • Duel      Gold • Practice bot"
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
		elseif s.trap == "WARNING" then
			msg = "CENTRE OPENING"
		elseif s.trap == "OPEN" then
			msg = "CENTRE OPEN"
		elseif s.round == T.Match.firstDemonTimeRound and remaining > T.Match.roundSeconds - 3 then
			msg = "DEMON TIME"
		end
	end
	status.BackgroundColor3 = color
	message.Text = msg
	status.Visible = msg ~= ""
end)

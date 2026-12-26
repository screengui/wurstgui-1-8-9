Players = game:GetService("Players")

UserInputService = game:GetService("UserInputService")

RunService = game:GetService("RunService")

TweenService = game:GetService("TweenService")

Lighting = game:GetService("Lighting")

HttpService = game:GetService("HttpService")

TextService = game:GetService("TextService")

Stats = game:GetService("Stats")

GuiService = game:GetService("GuiService")

LocalPlayer = Players.LocalPlayer

INSET_Y = 0

pcall(function()
	INSET_Y = GuiService:GetGuiInset().Y
end)

Camera = workspace.CurrentCamera

CONFIG_FILE = "wurstgui_config.json"

VERSION = "7.0"

writefile_f = writefile

readfile_f = readfile

isfile_f = isfile

gethui_f = gethui

protectgui_f = protectgui or (syn and syn.protect_gui)

function guiParent()
	if gethui_f then
		local ok, res = pcall(gethui_f)
		if ok and typeof(res) == "Instance" then
			return res
		end
	end
	local ok, core = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and core then
		local probeOk = pcall(function()
			local probe = Instance.new("Frame")
			probe.Parent = core
			probe:Destroy()
		end)
		if probeOk then
			return core
		end
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

U = 1.6

function px(n)
	return math.floor(n * U + 0.5)
end

Theme = {
	bg = Color3.fromRGB(64, 64, 64),
	ac = Color3.fromRGB(16, 16, 16),
	text = Color3.fromRGB(240, 240, 240),
	enabled = Color3.fromRGB(0, 255, 0),
	opacity = 0.5,
	ttOpacity = 0.75,
	Background = Color3.fromRGB(0, 0, 0),
	Text = Color3.fromRGB(240, 240, 240),
	TextDim = Color3.fromRGB(170, 170, 170),
	Accent = Color3.fromRGB(0, 170, 255),
	Accents = {
		{ "Blue", Color3.fromRGB(0, 170, 255) },
		{ "Green", Color3.fromRGB(85, 255, 85) },
		{ "Gold", Color3.fromRGB(255, 170, 0) },
		{ "Red", Color3.fromRGB(255, 85, 85) },
		{ "Purple", Color3.fromRGB(170, 85, 255) },
		{ "White", Color3.fromRGB(240, 240, 240) },
	},
	Backgrounds = {
		{ "Gray", Color3.fromRGB(64, 64, 64) },
		{ "Black", Color3.fromRGB(16, 16, 16) },
		{ "Blue", Color3.fromRGB(32, 48, 80) },
		{ "Green", Color3.fromRGB(32, 64, 32) },
		{ "Red", Color3.fromRGB(80, 32, 32) },
	},
}

TITLE = px(13)

ROW = px(11)

GAP = px(2)

TEXT_SIZE = 14

FONT = Enum.Font.Code

FONT_BOLD = Enum.Font.Code

function textWidth(text, size)
	local ok, result = pcall(function()
		return TextService:GetTextSize(text, size or TEXT_SIZE, FONT, Vector2.new(4000, 200)).X
	end)
	if ok then
		return result
	end
	return #text * 8
end

function alpha(mult)
	return 1 - math.clamp(Theme.opacity * (mult or 1), 0, 1)
end

function new(class, props, children)
	local inst = Instance.new(class)
	if props then
		for key, value in pairs(props) do
			if key ~= "Parent" then
				inst[key] = value
			end
		end
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = inst
		end
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function corner()
	return nil
end

function stroke(parent, color, transparency)
	return new("UIStroke", {
		Color = color or Theme.ac,
		Thickness = 1,
		Transparency = transparency or 0.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

function padding(parent, left, right, top, bottom)
	return new("UIPadding", {
		PaddingLeft = UDim.new(0, left or 0),
		PaddingRight = UDim.new(0, right or 0),
		PaddingTop = UDim.new(0, top or 0),
		PaddingBottom = UDim.new(0, bottom or 0),
		Parent = parent,
	})
end

function label(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or FONT
	props.TextSize = props.TextSize or TEXT_SIZE
	props.TextColor3 = props.TextColor3 or Theme.text
	return new("TextLabel", props)
end

previousApi = shared and rawget(shared, "Wurst")

if type(previousApi) == "table" and type(previousApi.unload) == "function" then
	pcall(previousApi.unload)
end

alive = true

function killStaleInstances()
	local ownFiles = {}
	for _, name in ipairs(WURST_FILES or {}) do
		ownFiles[name] = true
	end
	if getconnections and debug and debug.info then
		local signals = {
			RunService.RenderStepped,
			RunService.Heartbeat,
			RunService.Stepped,
			UserInputService.InputBegan,
			UserInputService.InputChanged,
			UserInputService.InputEnded,
			UserInputService.JumpRequest,
			LocalPlayer.Idled,
			LocalPlayer.CharacterAdded,
		}
		for _, signal in ipairs(signals) do
			local ok, list = pcall(getconnections, signal)
			if ok then
				for _, connection in ipairs(list) do
					local fn = connection.Function
					local good, source = pcall(debug.info, fn, "s")
					if good and type(source) == "string" and (ownFiles[source] or string.find(source, '^%[string "WurstGUI')) then
						pcall(function()
							connection:Disconnect()
						end)
					end
				end
			end
		end
	end
	local roots = { guiParent() }
	pcall(function()
		table.insert(roots, game:GetService("CoreGui"))
	end)
	pcall(function()
		table.insert(roots, LocalPlayer:FindFirstChildOfClass("PlayerGui"))
	end)
	for _, holder in ipairs({ game:GetService("Lighting"), workspace, workspace.CurrentCamera }) do
		pcall(function()
			for _, item in ipairs(holder:GetChildren()) do
				if string.sub(item.Name, 1, 5) == "Wurst" then
					item:Destroy()
				end
			end
		end)
	end
	for _, root in ipairs(roots) do
		pcall(function()
			for _, item in ipairs(root:GetDescendants()) do
				if item:IsA("ScreenGui") and item.Name == "WurstClickGUI" or item.Name == "WurstDamageNumbers" or item.Name == "WurstLogoutSpots" then
					item:Destroy()
				end
			end
		end)
	end
end

pcall(killStaleInstances)

screen = new("ScreenGui", {
	Name = "WurstClickGUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 99999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

if protectgui_f then
	pcall(protectgui_f, screen)
end

screen.Parent = guiParent()

hudRoot = new("Frame", {
	Name = "Hud",
	BackgroundTransparency = 1,
	Size = UDim2.fromScale(1, 1),
	Parent = screen,
})

guiRoot = new("Frame", {
	Name = "ClickGui",
	BackgroundTransparency = 1,
	Size = UDim2.fromScale(1, 1),
	Visible = false,
	Parent = screen,
})

overlay = new("TextButton", {
	Name = "Overlay",
	BackgroundColor3 = Color3.fromRGB(0, 0, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Modal = true,
	Active = true,
	Text = "",
	Size = UDim2.fromScale(1, 1),
	ZIndex = 0,
	Parent = guiRoot,
})

windowRoot = new("Frame", {
	Name = "Windows",
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(0, INSET_Y),
	Size = UDim2.new(1, 0, 1, -INSET_Y),
	ZIndex = 2,
	Parent = screen,
})

popupRoot = new("Frame", {
	Name = "Popups",
	BackgroundTransparency = 1,
	Size = UDim2.fromScale(1, 1),
	ZIndex = 50,
	Parent = screen,
})

tooltip = label({
	Name = "Tooltip",
	BackgroundColor3 = Theme.bg,
	BackgroundTransparency = 1 - Theme.ttOpacity,
	BorderSizePixel = 0,
	AutomaticSize = Enum.AutomaticSize.XY,
	Size = UDim2.fromOffset(0, 0),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Text = "",
	Visible = false,
	ZIndex = 500,
	Parent = screen,
})

stroke(tooltip)

padding(tooltip, px(2), px(2), px(2), px(2))

Library = {
	windows = {},
	painters = {},
	accentObjects = {},
	capturing = nil,
	open = false,
	dirty = false,
}

function Library:paint(fn)
	table.insert(self.painters, fn)
	fn()
end

function Library:repaint()
	for index = #self.painters, 1, -1 do
		local ok, alive = pcall(self.painters[index])
		if not ok or alive == false then
			table.remove(self.painters, index)
		end
	end
	tooltip.BackgroundColor3 = Theme.bg
	tooltip.BackgroundTransparency = 1 - Theme.ttOpacity
	tooltip.TextColor3 = Theme.text
end

function Library:registerAccent(object, property)
	table.insert(self.accentObjects, { object = object, property = property })
	object[property] = Theme.Accent
end

function Library:setAccent(color)
	Theme.Accent = color
	for index = #self.accentObjects, 1, -1 do
		local entry = self.accentObjects[index]
		if entry.object.Parent then
			pcall(function()
				entry.object[entry.property] = color
			end)
		else
			table.remove(self.accentObjects, index)
		end
	end
end

function Library:changed()
	self.dirty = true
end

function hoverable(object, onChange)
	local state = { hover = false }
	object.MouseEnter:Connect(function()
		state.hover = true
		onChange()
	end)
	object.MouseLeave:Connect(function()
		state.hover = false
		onChange()
	end)
	return state
end

function showTooltip(text)
	if text == nil or text == "" then
		tooltip.Visible = false
		return
	end
	tooltip.Text = text
	tooltip.Visible = true
	local mouse = UserInputService:GetMouseLocation()
	tooltip.Position = UDim2.fromOffset(mouse.X + px(8), mouse.Y + px(8))
end

UserInputService.InputChanged:Connect(function(input)
	if tooltip.Visible and input.UserInputType == Enum.UserInputType.MouseMovement then
		local x = input.Position.X + px(8)
		local y = input.Position.Y + px(8)
		local size = tooltip.AbsoluteSize
		local view = Camera.ViewportSize
		if x + size.X > view.X then
			x = input.Position.X - size.X - px(8)
		end
		if y + size.Y > view.Y then
			y = input.Position.Y - size.Y - px(8)
		end
		tooltip.Position = UDim2.fromOffset(x, y)
	end
end)

toastHolder = new("Frame", {
	Name = "Notifications",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -px(60)),
	Size = UDim2.fromOffset(px(260), px(120)),
	Parent = hudRoot,
}, {
	new("UIListLayout", {
		Padding = UDim.new(0, GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
	}),
})

function Library:notify(text, duration)
	if chatSink and chatSink(text) then
		return
	end
	local card = label({
		BackgroundColor3 = Theme.bg,
		BackgroundTransparency = 1 - Theme.ttOpacity,
		BorderSizePixel = 0,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		Text = "[Wurst] " .. text,
		Parent = toastHolder,
	})
	stroke(card)
	padding(card, px(2), px(2), px(2), px(2))
	task.delay(duration or 2.4, function()
		card:Destroy()
	end)
end

function drawCheck(parent, color)
	local holder = new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = parent,
	})
	local short = new("Frame", {
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.33, 0.62),
		Size = UDim2.new(0.38, 0, 0, math.max(px(1.5), 2)),
		Rotation = 45,
		Parent = holder,
	})
	local long = new("Frame", {
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.6, 0.47),
		Size = UDim2.new(0.68, 0, 0, math.max(px(1.5), 2)),
		Rotation = -50,
		Parent = holder,
	})
	return holder, short, long
end

ICON_GREEN = Color3.fromRGB(0, 217, 0)

ICON_GREEN_HOVER = Color3.fromRGB(0, 255, 0)

ICON_RED = Color3.fromRGB(217, 0, 0)

ICON_RED_HOVER = Color3.fromRGB(255, 0, 0)

function triangle(parent, size)
	return new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Font = Enum.Font.Arial,
		TextSize = size or px(7),
		TextStrokeColor3 = Color3.fromRGB(16, 16, 16),
		TextStrokeTransparency = 0.5,
		Text = "",
		ZIndex = 4,
		Parent = parent,
	})
end

function setTriangle(icon, down, hovering)
	if down then
		icon.Text = "▼"
		icon.TextColor3 = hovering and ICON_GREEN_HOVER or ICON_GREEN
	else
		icon.Text = "▲"
		icon.TextColor3 = hovering and ICON_RED_HOVER or ICON_RED
	end
end

Window = {}

Window.__index = Window

function clampWindow(window)
	local view = Camera.ViewportSize
	local pos = window.frame.Position
	local x = math.clamp(pos.X.Offset, -window.width + 1, view.X - 1)
	local y = math.clamp(pos.Y.Offset, 0, view.Y - INSET_Y - 1)
	window.frame.Position = UDim2.fromOffset(x, y)
end

function makeDraggable(window, handle)
	local dragging = false
	local moved = false
	local dragStart, startPos
	handle.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = window.frame.Position
			window:bringToFront()
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		if
			input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch
		then
			local delta = input.Position - dragStart
			if math.abs(delta.X) + math.abs(delta.Y) > 2 then
				moved = true
			end
			window.frame.Position = UDim2.fromOffset(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if
			dragging
			and (
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			)
		then
			dragging = false
			if moved then
				clampWindow(window)
				Library:changed()
			end
		end
	end)
	return function()
		return moved
	end
end

zCounter = 2

function Window:bringToFront()
	zCounter = zCounter + 1
	self.frame.ZIndex = zCounter
end

function Window:setMinimized(state)
	self.collapsed = state
	self.body.Visible = not state
	self.line.Visible = not state
	if self.minimizeIcon then
		setTriangle(self.minimizeIcon, state, false)
	end
	self.resize()
end

function Window:setPinned(state)
	self.pinned = state
	if self.pinIcon then
		self.pinIcon.BackgroundColor3 = state and ICON_RED or ICON_GREEN
		self.pinIcon.Rotation = state and 0 or 45
	end
	Library:updateVisibility()
end

function Window:destroy()
	for index, window in ipairs(Library.windows) do
		if window == self then
			table.remove(Library.windows, index)
			break
		end
	end
	self.frame:Destroy()
end

function titleButton(window, offset, onClick)
	local button = new("TextButton", {
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -offset, 0, px(2)),
		Size = UDim2.fromOffset(px(9), px(9)),
		ZIndex = 3,
		Parent = window.bar,
	})
	stroke(button)
	local hover = hoverable(button, function() end)
	Library:paint(function()
		if not button.Parent then
			return false
		end
		button.BackgroundColor3 = Theme.bg
		button.BackgroundTransparency = alpha(hover.hover and 1.5 or 1)
	end)
	button.MouseEnter:Connect(function()
		button.BackgroundTransparency = alpha(1.5)
	end)
	button.MouseLeave:Connect(function()
		button.BackgroundTransparency = alpha(1)
	end)
	button.MouseButton1Click:Connect(onClick)
	return button
end

function Library:createWindow(title, opts)
	opts = opts or {}
	local window = setmetatable({
		title = title,
		collapsed = false,
		pinned = false,
		closable = opts.closable or false,
		minimizable = opts.minimizable ~= false,
		pinnable = opts.pinnable ~= false,
		maxHeight = opts.maxHeight or px(200),
		width = opts.width or px(100),
		hidden = false,
	}, Window)

	local frame = new("Frame", {
		Name = title,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = opts.position or UDim2.fromOffset(px(5), px(5)),
		Size = UDim2.fromOffset(window.width, TITLE),
		ZIndex = 2,
		Parent = windowRoot,
	})
	window.frame = frame
	local outline = stroke(frame)

	local bar = new("Frame", {
		Name = "Bar",
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, TITLE),
		Parent = frame,
	})
	window.bar = bar

	local buttons = 0
	if window.closable then
		buttons = buttons + 1
	end
	if window.pinnable then
		buttons = buttons + 1
	end
	if window.minimizable then
		buttons = buttons + 1
	end

	local titleLabel = label({
		Position = UDim2.fromOffset(px(2), 0),
		Size = UDim2.new(1, -px(2) - buttons * px(11), 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = title,
		ZIndex = 2,
		Parent = bar,
	})
	window.titleLabel = titleLabel

	local handle = new("TextButton", {
		BackgroundTransparency = 1,
		Text = "",
		Size = UDim2.new(1, -buttons * px(11), 1, 0),
		ZIndex = 2,
		Parent = bar,
	})

	local line = new("Frame", {
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, TITLE),
		Size = UDim2.new(1, 0, 0, 1),
		ZIndex = 2,
		Parent = frame,
	})
	window.line = line

	local body = new("ScrollingFrame", {
		Name = "Body",
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, TITLE + 1),
		Size = UDim2.new(1, 0, 0, 0),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = px(2),
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		ScrollBarImageTransparency = 0,
		Parent = frame,
	})
	window.body = body
	local list = new("UIListLayout", {
		Padding = UDim.new(0, GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = body,
	})
	window.list = list
	padding(body, GAP, GAP, GAP, GAP)

	local offset = px(2)
	if window.closable then
		local close = titleButton(window, offset, function()
			if opts.onClose then
				opts.onClose()
			else
				window:destroy()
			end
		end)
		label({ Size = UDim2.fromScale(1, 1), Font = Enum.Font.ArialBold, TextSize = px(8), TextColor3 = ICON_RED, TextStrokeColor3 = Color3.fromRGB(16, 16, 16), TextStrokeTransparency = 0.5, Text = "×", ZIndex = 4, Parent = close })
		offset = offset + px(11)
	end
	if window.pinnable then
		local pin = titleButton(window, offset, function()
			window:setPinned(not window.pinned)
			Library:changed()
		end)
		window.pinIcon = new("Frame", {
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromOffset(px(5), px(4)),
			BackgroundColor3 = ICON_GREEN,
			Rotation = 45,
			ZIndex = 4,
			Parent = pin,
		})
		stroke(window.pinIcon, Color3.fromRGB(16, 16, 16), 0.5)
		new("Frame", {
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.62),
			Size = UDim2.fromOffset(1, px(3)),
			BackgroundColor3 = Color3.fromRGB(217, 217, 217),
			ZIndex = 4,
			Parent = pin,
		})
		offset = offset + px(11)
	end
	if window.minimizable then
		local minimize = titleButton(window, offset, function()
			window:setMinimized(not window.collapsed)
			Library:changed()
		end)
		window.minimizeIcon = triangle(minimize)
		setTriangle(window.minimizeIcon, false, false)
	end

	Library:paint(function()
		if not frame.Parent then
			return false
		end
		outline.Color = Theme.ac
		bar.BackgroundColor3 = Theme.ac
		bar.BackgroundTransparency = alpha(1)
		line.BackgroundColor3 = Theme.ac
		line.BackgroundTransparency = 0.5
		body.BackgroundColor3 = Theme.bg
		body.BackgroundTransparency = alpha(1)
		body.ScrollBarImageColor3 = Theme.ac
		titleLabel.TextColor3 = Theme.text
	end)

	local function resize()
		if window.collapsed then
			frame.Size = UDim2.fromOffset(window.width, TITLE)
			return
		end
		local content = list.AbsoluteContentSize.Y + GAP * 2
		local shown = content
		if window.maxHeight and window.maxHeight > 0 then
			shown = math.min(content, window.maxHeight - TITLE - 1)
		end
		body.Size = UDim2.new(1, 0, 0, shown)
		frame.Size = UDim2.fromOffset(window.width, TITLE + 1 + shown)
	end
	window.resize = resize
	list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resize)

	function window:setWidth(width)
		self.width = width
		resize()
	end

	makeDraggable(window, handle)
	frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			window:bringToFront()
		end
	end)
	resize()
	table.insert(self.windows, window)
	window:bringToFront()
	self:updateVisibility()
	return window
end

function Library:updateVisibility()
	for _, window in ipairs(self.windows) do
		window.frame.Visible = not window.hidden and (self.open or window.pinned)
	end
	popupRoot.Visible = self.open
end

function rowBase(parent, height)
	local holder = new("Frame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, height),
		Parent = parent,
	})
	return holder
end

function bgBox(parent, props)
	local class = props.Class or "Frame"
	props.Class = nil
	props.BorderSizePixel = 0
	props.Parent = parent
	local box = new(class, props)
	local outline = stroke(box)
	return box, outline
end

function buildSlider(parent, module, setting)
	local holder = rowBase(parent, px(22))

	label({
		Position = UDim2.fromOffset(0, px(2)),
		Size = UDim2.new(1, 0, 0, px(9)),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = setting.name,
		Parent = holder,
	})

	local valueLabel = label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, px(2)),
		Size = UDim2.new(0.5, 0, 0, px(9)),
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
		Parent = holder,
	})

	local rail, railStroke = bgBox(holder, {
		Position = UDim2.fromOffset(px(2), px(15)),
		Size = UDim2.new(1, -px(4), 0, px(3)),
	})

	local knob = new("Frame", {
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0, px(2), 0, px(12.5)),
		Size = UDim2.fromOffset(px(8), px(8)),
		ZIndex = 3,
		Parent = holder,
	})
	local knobStroke = stroke(knob, Color3.fromRGB(16, 16, 16), 0.5)

	local hit = new("TextButton", {
		BackgroundTransparency = 1,
		Text = "",
		Position = UDim2.fromOffset(0, px(11)),
		Size = UDim2.new(1, 0, 0, px(11)),
		ZIndex = 4,
		Parent = holder,
	})
	local hover = hoverable(hit, function() end)
	local dragging = false

	local function render()
		local value = setting.value
		local frac = (value - setting.min) / math.max(setting.max - setting.min, 0.0001)
		frac = math.clamp(frac, 0, 1)
		knob.Position = UDim2.new(0, px(2) + px(4) + frac * (holder.AbsoluteSize.X - px(4) - px(8)), 0, px(12.5))
		local step = setting.step or 1
		if step < 0.1 then
			valueLabel.Text = string.format("%.2f", value)
		elseif step < 1 then
			valueLabel.Text = string.format("%.1f", value)
		else
			valueLabel.Text = tostring(math.floor(value + 0.5))
		end
	end

	local function paint()
		rail.BackgroundColor3 = Theme.bg
		rail.BackgroundTransparency = alpha((hover.hover or dragging) and 1.5 or 1)
		railStroke.Color = Theme.ac
		local frac = math.clamp((setting.value - setting.min) / math.max(setting.max - setting.min, 0.0001), 0, 1)
		local f = 2 * frac
		knob.BackgroundColor3 = Color3.new(math.clamp(f, 0, 1), math.clamp(2 - f, 0, 1), 0)
		knob.BackgroundTransparency = (hover.hover or dragging) and 0 or 0.25
	end
	hit.MouseEnter:Connect(paint)
	hit.MouseLeave:Connect(paint)
	Library:paint(function()
		if not holder.Parent then
			return false
		end
		paint()
	end)

	local function setFromX(x)
		local left = rail.AbsolutePosition.X + px(4)
		local width = math.max(rail.AbsoluteSize.X - px(8), 1)
		local frac = math.clamp((x - left) / width, 0, 1)
		local raw = setting.min + (setting.max - setting.min) * frac
		local step = setting.step or 1
		local value = math.floor(raw / step + 0.5) * step
		value = math.clamp(value, setting.min, setting.max)
		value = tonumber(string.format("%.4f", value))
		setting.value = value
		render()
		paint()
		module:onSettingChanged(setting)
	end

	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			paint()
			setFromX(input.Position.X)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			setting.value = setting.default
			render()
			module:onSettingChanged(setting)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if
			dragging
			and (
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			)
		then
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if dragging then
				dragging = false
				paint()
			end
		end
	end)
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(render)

	setting.render = render
	render()
	return holder, textWidth(setting.name) + textWidth("00.00") + px(6)
end

function buildToggle(parent, module, setting)
	local holder = new("TextButton", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Size = UDim2.new(1, 0, 0, ROW),
		Parent = parent,
	})

	local box, boxStroke = bgBox(holder, {
		Size = UDim2.fromOffset(ROW, ROW),
	})
	local check = drawCheck(box, ICON_GREEN)

	local nameBack = label({
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(ROW + px(2), 0),
		Size = UDim2.new(0, textWidth(setting.name) + px(2), 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = setting.name,
		Parent = holder,
	})

	local hover = hoverable(holder, function() end)
	local function paint()
		box.BackgroundColor3 = Theme.bg
		box.BackgroundTransparency = alpha(hover.hover and 1.5 or 1)
		boxStroke.Color = Theme.ac
		nameBack.BackgroundColor3 = Theme.bg
		nameBack.BackgroundTransparency = alpha(1)
		nameBack.TextColor3 = Theme.text
	end
	holder.MouseEnter:Connect(paint)
	holder.MouseLeave:Connect(paint)
	Library:paint(function()
		if not holder.Parent then
			return false
		end
		paint()
	end)

	local function render()
		check.Visible = setting.value and true or false
	end

	holder.MouseButton1Click:Connect(function()
		setting.value = not setting.value
		render()
		module:onSettingChanged(setting)
	end)
	holder.MouseButton2Click:Connect(function()
		setting.value = setting.default
		render()
		module:onSettingChanged(setting)
	end)

	setting.render = render
	render()
	return holder, ROW + textWidth(setting.name) + px(4)
end

function closePopup()
	if openPopup then
		openPopup:Destroy()
		openPopup = nil
	end
end

function buildDropdown(parent, module, setting)
	local popupWidth = 0
	for _, option in ipairs(setting.options) do
		popupWidth = math.max(popupWidth, textWidth(option))
	end
	popupWidth = popupWidth + px(4)

	local holder = rowBase(parent, ROW)
	label({
		Size = UDim2.new(1, 0, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = setting.name,
		Parent = holder,
	})

	local valueBox, valueStroke = bgBox(holder, {
		Class = "TextButton",
		AutoButtonColor = false,
		Text = "",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(popupWidth + ROW, ROW),
	})
	local current = label({
		Position = UDim2.fromOffset(px(2), 0),
		Size = UDim2.new(1, -ROW - px(2), 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		Parent = valueBox,
	})
	local divider = new("Frame", {
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -ROW, 0, 0),
		Size = UDim2.new(0, 1, 1, 0),
		Parent = valueBox,
	})
	local arrowHolder = new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(ROW, ROW),
		Parent = valueBox,
	})
	local arrow = triangle(arrowHolder)

	local hover = hoverable(valueBox, function() end)
	local function paint()
		valueBox.BackgroundColor3 = Theme.bg
		valueBox.BackgroundTransparency = alpha(hover.hover and 1.5 or 1)
		valueStroke.Color = Theme.ac
		divider.BackgroundColor3 = Theme.ac
		divider.BackgroundTransparency = 0.5
		current.TextColor3 = Theme.text
		setTriangle(arrow, not (openPopup and openPopup:GetAttribute("owner") == setting.name), hover.hover)
	end
	valueBox.MouseEnter:Connect(paint)
	valueBox.MouseLeave:Connect(paint)
	Library:paint(function()
		if not holder.Parent then
			return false
		end
		paint()
	end)

	local function render()
		current.Text = tostring(setting.value)
	end

	valueBox.MouseButton1Click:Connect(function()
		if openPopup and openPopup:GetAttribute("owner") == setting.name then
			closePopup()
			return
		end
		closePopup()
		local popup = new("Frame", {
			BackgroundColor3 = Theme.bg,
			BackgroundTransparency = 1 - math.clamp(Theme.opacity * 1.5, 0, 1),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(valueBox.AbsolutePosition.X, valueBox.AbsolutePosition.Y + ROW),
			Size = UDim2.fromOffset(valueBox.AbsoluteSize.X, #setting.options * ROW),
			ZIndex = 60,
			Parent = popupRoot,
		})
		popup:SetAttribute("owner", setting.name)
		stroke(popup)
		for index, option in ipairs(setting.options) do
			local button = new("TextButton", {
				BackgroundColor3 = Theme.bg,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Position = UDim2.fromOffset(0, (index - 1) * ROW),
				Size = UDim2.new(1, 0, 0, ROW),
				Font = FONT,
				TextSize = TEXT_SIZE,
				TextColor3 = option == setting.value and Theme.enabled or Theme.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = " " .. option,
				ZIndex = 61,
				Parent = popup,
			})
			button.MouseEnter:Connect(function()
				button.BackgroundTransparency = alpha(1.5)
			end)
			button.MouseLeave:Connect(function()
				button.BackgroundTransparency = 1
			end)
			button.MouseButton1Click:Connect(function()
				setting.value = option
				render()
				module:onSettingChanged(setting)
				closePopup()
			end)
		end
		openPopup = popup
	end)
	valueBox.MouseButton2Click:Connect(function()
		setting.value = setting.default
		render()
		module:onSettingChanged(setting)
	end)

	setting.render = render
	render()
	return holder, textWidth(setting.name) + popupWidth + ROW + px(6)
end

function keyName(keyCode)
	if keyCode == nil or keyCode == Enum.KeyCode.Unknown then
		return "NONE"
	end
	return keyCode.Name
end

function buildKeybind(parent, module, setting)
	local holder, holderStroke = bgBox(parent, {
		Class = "TextButton",
		AutoButtonColor = false,
		Text = "",
		Size = UDim2.new(1, 0, 0, ROW),
	})
	local text = label({
		Size = UDim2.fromScale(1, 1),
		Text = "",
		Parent = holder,
	})
	local hover = hoverable(holder, function() end)
	local function paint()
		holder.BackgroundColor3 = Theme.bg
		holder.BackgroundTransparency = alpha(hover.hover and 1.5 or 1)
		holderStroke.Color = Theme.ac
		text.TextColor3 = Theme.text
	end
	holder.MouseEnter:Connect(paint)
	holder.MouseLeave:Connect(paint)
	Library:paint(function()
		if not holder.Parent then
			return false
		end
		paint()
	end)

	local function render()
		text.Text = setting.name .. ": " .. keyName(setting.value)
	end

	holder.MouseButton1Click:Connect(function()
		text.Text = setting.name .. ": ..."
		Library.capturing = {
			setting = setting,
			module = module,
			done = render,
		}
	end)
	holder.MouseButton2Click:Connect(function()
		setting.value = nil
		module:onSettingChanged(setting)
		render()
	end)

	setting.render = render
	render()
	return holder, textWidth(setting.name .. ": RightControl") + px(4)
end

function buildSettings(container, module)
	local keybindSetting = module.keybindSetting
	if not keybindSetting then
		keybindSetting = { kind = "keybind", name = "Keybind", value = module.keybind }
		module.keybindSetting = keybindSetting
	end
	keybindSetting.value = module.keybind
	local widest = 0
	local _, width = buildKeybind(container, {
		onSettingChanged = function(_, setting)
			module.keybind = setting.value
			Library:changed()
		end,
	}, keybindSetting)
	widest = math.max(widest, width)

	for _, setting in ipairs(module.settings) do
		local w = 0
		if setting.kind == "slider" then
			_, w = buildSlider(container, module, setting)
		elseif setting.kind == "toggle" then
			_, w = buildToggle(container, module, setting)
		elseif setting.kind == "dropdown" then
			_, w = buildDropdown(container, module, setting)
		elseif setting.kind == "keybind" then
			_, w = buildKeybind(container, module, setting)
		end
		widest = math.max(widest, w or 0)
	end
	return widest
end

Module = {}

Module.__index = Module

modules = {}

modulesByName = {}

categories = {}

categoryOrder = {}

function Module.new(def)
	local module = setmetatable({
		name = def.name,
		category = def.category,
		desc = def.desc,
		keybind = def.keybind,
		kind = def.kind or "toggle",
		enabled = false,
		hidden = def.hidden or false,
		settings = {},
		settingsByName = {},
		connections = {},
		onEnable = def.onEnable,
		onDisable = def.onDisable,
		onTick = def.onTick,
		onChanged = def.onChanged,
		onPress = def.onPress,
	}, Module)

	if def.settings then
		for _, setting in ipairs(def.settings) do
			module:addSetting(setting)
		end
	end

	table.insert(modules, module)
	modulesByName[def.name] = module
	if not categories[def.category] then
		categories[def.category] = {}
		table.insert(categoryOrder, def.category)
	end
	table.insert(categories[def.category], module)
	return module
end

function Module:addSetting(def)
	local setting = {
		kind = def.kind,
		name = def.name,
		value = def.default,
		default = def.default,
		min = def.min,
		max = def.max,
		step = def.step,
		options = def.options,
	}
	table.insert(self.settings, setting)
	self.settingsByName[def.name] = setting
	return setting
end

function Module:get(name)
	local setting = self.settingsByName[name]
	return setting and setting.value
end

function Module:onSettingChanged(setting)
	Library:changed()
	if self.onChanged then
		local ok, err = pcall(self.onChanged, self, setting)
		if not ok then
			Library:notify(self.name .. " error: " .. tostring(err), 4)
		end
	end
end

function Module:bind(connection)
	table.insert(self.connections, connection)
	return connection
end

function Module:clean()
	for _, connection in ipairs(self.connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	self.connections = {}
end

function Module:setEnabled(state, silent)
	if self.kind == "button" then
		if self.onPress then
			local ok, err = pcall(self.onPress, self)
			if not ok then
				Library:notify(self.name .. " error: " .. tostring(err), 4)
			end
		end
		return
	end
	if self.enabled == state then
		return
	end
	self.enabled = state
	if state then
		if self.onEnable then
			local ok, err = pcall(self.onEnable, self)
			if not ok then
				self.enabled = false
				Library:notify(self.name .. ": " .. tostring(err), 5)
				if self.render then
					self.render()
				end
				return
			end
		end
	else
		self:clean()
		if self.onDisable then
			local ok, err = pcall(self.onDisable, self)
			if not ok then
				Library:notify(self.name .. " cleanup error: " .. tostring(err), 5)
			end
		end
	end
	if self.render then
		self.render()
	end
	Library:changed()
end

function Module:toggle()
	self:setEnabled(not self.enabled)
end

function openSettingsWindow(module, parentWindow, rowFrame)
	if module.settingsWindow then
		module.settingsWindow:destroy()
		module.settingsWindow = nil
		if module.renderArrow then
			module.renderArrow()
		end
		return
	end
	local window
	window = Library:createWindow(module.name .. " Settings", {
		closable = true,
		minimizable = false,
		pinnable = true,
		maxHeight = px(200),
		onClose = function()
			window:destroy()
			module.settingsWindow = nil
			if module.renderArrow then
				module.renderArrow()
			end
		end,
	})
	module.settingsWindow = window
	if module.desc and module.desc ~= "" then
		label({
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Theme.TextDim,
			TextSize = 12,
			Text = module.desc,
			Parent = window.body,
		})
	end
	local widest = buildSettings(window.body, module)
	local titleWidth = textWidth(window.title) + px(4) + px(22)
	local width = math.max(widest + GAP * 2 + px(3), titleWidth, px(100))
	window:setWidth(width)
	local view = Camera.ViewportSize
	local parentPos = parentWindow.frame.AbsolutePosition
	local x = parentPos.X + parentWindow.width + px(5)
	local y = rowFrame.AbsolutePosition.Y - windowRoot.AbsolutePosition.Y - px(1)
	view = Vector2.new(view.X, view.Y - INSET_Y)
	if x + width > view.X then
		x = parentPos.X - width - px(5)
	end
	window.frame.Position = UDim2.fromOffset(x, y)
	task.defer(function()
		local height = window.frame.AbsoluteSize.Y
		if y + height > view.Y then
			window.frame.Position = UDim2.fromOffset(x, math.max(view.Y - height - px(2), 0))
		end
	end)
	if module.renderArrow then
		module.renderArrow()
	end
end

searchWindow = Library:createWindow("Search", {
	position = UDim2.fromOffset(px(5), px(24)),
	width = px(100),
	pinnable = false,
})

searchBox, searchStroke = bgBox(searchWindow.body, {
	Class = "TextBox",
	Size = UDim2.new(1, 0, 0, ROW),
	Font = FONT,
	TextSize = TEXT_SIZE,
	TextXAlignment = Enum.TextXAlignment.Left,
	PlaceholderText = "search...",
	ClearTextOnFocus = false,
	Text = "",
})

padding(searchBox, px(2), px(2))

Library:paint(function()
	searchBox.BackgroundColor3 = Theme.bg
	searchBox.BackgroundTransparency = alpha(1)
	searchBox.TextColor3 = Theme.text
	searchBox.PlaceholderColor3 = Theme.TextDim
	searchStroke.Color = Theme.ac
end)

function createFeatureRow(window, module)
	local hasSettings = module.kind ~= "button"
	local row = new("TextButton", {
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Size = UDim2.new(1, 0, 0, ROW),
		Parent = window.body,
	})
	local text = label({
		Size = UDim2.new(1, hasSettings and -ROW or 0, 1, 0),
		Text = module.name,
		Parent = row,
	})

	local settingsArea, divider, arrow
	if hasSettings then
		settingsArea = new("TextButton", {
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.fromOffset(ROW, ROW),
			ZIndex = 2,
			Parent = row,
		})
		divider = new("Frame", {
			BorderSizePixel = 0,
			Size = UDim2.new(0, 1, 1, 0),
			ZIndex = 3,
			Parent = settingsArea,
		})
		arrow = triangle(settingsArea)
	end

	local hover = { row = false, settings = false }
	local function render()
		local fill = Theme.bg
		if module.enabled and module.kind ~= "button" then
			fill = Theme.enabled
		end
		row.BackgroundColor3 = fill
		row.BackgroundTransparency = alpha(hover.row and 1.5 or 1)
		text.TextColor3 = Theme.text
		if settingsArea then
			settingsArea.BackgroundColor3 = Theme.bg
			settingsArea.BackgroundTransparency = alpha(hover.settings and 1.5 or 1)
			divider.BackgroundColor3 = Theme.ac
			divider.BackgroundTransparency = 0.5
			setTriangle(arrow, module.settingsWindow == nil, hover.settings)
		end
	end
	module.render = render
	module.renderArrow = render
	Library:paint(function()
		if not row.Parent then
			return false
		end
		render()
	end)

	row.MouseEnter:Connect(function()
		hover.row = true
		render()
		showTooltip(module.desc)
	end)
	row.MouseLeave:Connect(function()
		hover.row = false
		render()
		showTooltip(nil)
	end)
	row.MouseButton1Click:Connect(function()
		module:toggle()
	end)
	row.MouseButton2Click:Connect(function()
		if hasSettings then
			openSettingsWindow(module, window, row)
		end
	end)
	if settingsArea then
		settingsArea.MouseEnter:Connect(function()
			hover.settings = true
			render()
		end)
		settingsArea.MouseLeave:Connect(function()
			hover.settings = false
			render()
		end)
		settingsArea.MouseButton1Click:Connect(function()
			openSettingsWindow(module, window, row)
		end)
	end
	return row
end

function createCategoryWindows()
	local view = Camera.ViewportSize
	local x = px(5) + searchWindow.width + px(5)
	local y = px(24)
	for _, name in ipairs(categoryOrder) do
		local widest = textWidth(name) + px(4) + px(22)
		for _, module in ipairs(categories[name]) do
			if not module.hidden then
				widest = math.max(widest, textWidth(module.name) + px(15) + GAP * 2 + px(3))
			end
		end
		widest = math.max(widest, px(90))
		if x + widest > view.X - px(5) then
			x = px(5)
			y = y + px(18)
		end
		local window = Library:createWindow(name, {
			position = UDim2.fromOffset(x, y),
			width = widest,
		})
		window.category = name
		window.rows = {}
		for _, module in ipairs(categories[name]) do
			if not module.hidden then
				local row = createFeatureRow(window, module)
				table.insert(window.rows, { module = module, row = row })
			end
		end
		x = x + widest + px(5)
	end
end

function applySearch(query)
	query = string.lower(query or "")
	for _, window in ipairs(Library.windows) do
		if window.rows then
			local shown = 0
			for _, entry in ipairs(window.rows) do
				local match = query == ""
					or string.find(string.lower(entry.module.name), query, 1, true) ~= nil
					or (entry.module.desc and string.find(string.lower(entry.module.desc), query, 1, true) ~= nil)
				entry.row.Visible = match
				if match then
					shown = shown + 1
				end
			end
			window.hidden = not (query == "" or shown > 0)
			window.resize()
		end
	end
	Library:updateVisibility()
end

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	applySearch(searchBox.Text)
end)

espFolder = new("Folder", { Name = "EspObjects", Parent = hudRoot })

Bridge = { kind = "vanilla", scale = 1 }

function initBridge()
	local ok = pcall(function()
		local store = game:GetService("ReplicatedStorage"):WaitForChild("MC", 5)
		if not store then
			error("no MC")
		end
		local config = require(store:WaitForChild("Config"))
		local minecraft = require(store.Game.client.Minecraft)
		Bridge.config = config
		Bridge.scale = config.BLOCK_SIZE or 3
		Bridge.getMinecraft = minecraft.getMinecraft
		Bridge.kind = "minecraft"
	end)
	if not ok then
		Bridge.kind = "vanilla"
	end
end

initBridge()

function Bridge.mc()
	if Bridge.kind ~= "minecraft" then
		return nil
	end
	local ok, instance = pcall(Bridge.getMinecraft)
	if ok and type(instance) == "table" then
		return instance
	end
	return nil
end

function Bridge.player()
	local instance = Bridge.mc()
	return instance and instance.thePlayer or nil
end

function Bridge.settings()
	local instance = Bridge.mc()
	return instance and instance.gameSettings or nil
end

function Bridge.world()
	local instance = Bridge.mc()
	return instance and instance.theWorld or nil
end

function Bridge.worldPosition(entity)
	if Bridge.renderPosition and Bridge.kind == "minecraft" then
		return Bridge.renderPosition(entity.posX or 0, entity.posY or 0, entity.posZ or 0)
	end
	return Vector3.new(entity.posX or 0, entity.posY or 0, entity.posZ or 0) * Bridge.scale
end

function Bridge.entities()
	local world = Bridge.world()
	if not world then
		return nil
	end
	return world.loadedEntityList
end

function Bridge.run(fn)
	local instance = Bridge.mc()
	if not instance then
		return pcall(fn)
	end
	local ok = pcall(function()
		instance:addScheduledTask(function()
			local good, err = pcall(fn)
			if not good then
				warn("[wurst] task error: " .. tostring(err))
			end
		end)
	end)
	return ok
end

Bridge.cache = {}

function Bridge.module(path)
	if Bridge.cache[path] then
		return Bridge.cache[path]
	end
	local node = game:GetService("ReplicatedStorage"):FindFirstChild("MC")
	for part in string.gmatch(path, "[^%.]+") do
		node = node and node:FindFirstChild(part)
	end
	if not node then
		return nil
	end
	local ok, result = pcall(require, node)
	if ok then
		Bridge.cache[path] = result
		return result
	end
	return nil
end

function Bridge.newTick(module)
	local player = Bridge.player()
	if not player then
		return false
	end
	local ticks = player.ticksExisted
	if module.lastTick == ticks and module.lastPlayer == player then
		return false
	end
	module.lastTick = ticks
	module.lastPlayer = player
	return true
end

function Bridge.entityModel(entity)
	if not Bridge.entityRecords then
		local parts = Bridge.module("Roblox.EntityParts")
		if not parts or not debug or not debug.getupvalues then
			return nil
		end
		for _, value in pairs(debug.getupvalues(parts.beginEntity)) do
			if type(value) == "table" then
				for key, record in pairs(value) do
					if type(key) == "table" and type(record) == "table" and record.model then
						Bridge.entityRecords = value
					end
					break
				end
			end
			if Bridge.entityRecords then
				break
			end
		end
	end
	local record = Bridge.entityRecords and Bridge.entityRecords[entity]
	return record and record.model
end

function Bridge.isLiving(entity)
	return type(entity) == "table" and typeof(entity.getHealth) == "function"
end

function Bridge.distance(a, b)
	return math.sqrt((a.posX - b.posX) ^ 2 + (a.posY - b.posY) ^ 2 + (a.posZ - b.posZ) ^ 2)
end

Bridge.moveHooks = {}

function Bridge.refreshMoveHook()
	local player = Bridge.player()
	if not player then
		return
	end
	local any = next(Bridge.moveHooks) ~= nil
	local installed = rawget(player, "moveEntity")
	if any and not installed then
		local original = player.moveEntity
		player.moveEntity = function(self, x, y, z)
			local hooks = {}
			for _, hook in pairs(Bridge.moveHooks) do
				table.insert(hooks, hook)
			end
			for _, hook in ipairs(hooks) do
				if hook.pre then
					hook.pre(self)
				end
			end
			local results = { pcall(original, self, x, y, z) }
			for _, hook in ipairs(hooks) do
				if hook.post then
					hook.post(self)
				end
			end
			if not results[1] then
				error(results[2])
			end
			return unpack(results, 2)
		end
	elseif not any and installed then
		player.moveEntity = nil
	end
end

function Bridge.setMoveHook(name, hook)
	Bridge.moveHooks[name] = hook
	Bridge.refreshMoveHook()
end

chatSink = function(text)
	local instance = Bridge.mc()
	if not instance or not instance.ingameGUI then
		return false
	end
	return Bridge.run(function()
		local component = Bridge.module("Game.util.ChatComponentText")
		instance.ingameGUI:getChatGUI():printChatMessage(component.new("\194\167c[\194\1676Wurst\194\167c]\194\167r " .. text))
	end)
end

function humanoid()
	local character = LocalPlayer.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

function rootPart()
	local character = LocalPlayer.Character
	return character and (character.PrimaryPart or character:FindFirstChild("HumanoidRootPart"))
end

function setVelocity(part, velocity)
	local ok = pcall(function()
		part.AssemblyLinearVelocity = velocity
	end)
	if not ok then
		pcall(function()
			part.Velocity = velocity
		end)
	end
end

function isMinecraft()
	return Bridge.kind == "minecraft"
end

function keyDown(code)
	return UserInputService:IsKeyDown(code)
end

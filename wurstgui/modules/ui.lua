Module.new({
	name = "WurstLogo",
	category = "UI",
	desc = "Wurst logo and version in the top left corner.",
	settings = {
		{ kind = "toggle", name = "FPS & Ping", default = false },
	},
})

Module.new({
	name = "HackList",
	category = "UI",
	desc = "Lists every enabled module on screen.",
	settings = {
		{ kind = "dropdown", name = "Position", default = "Left", options = { "Left", "Right" } },
		{ kind = "dropdown", name = "Sort", default = "Name", options = { "Name", "Length" } },
		{ kind = "dropdown", name = "Color", default = "White", options = { "White", "Highlight" } },
		{ kind = "toggle", name = "Animations", default = true },
	},
})

Module.new({
	name = "TabGUI",
	category = "UI",
	desc = "Wurst tab menu. Up/Down select, Right opens, Enter toggles, Left closes.",
	keybind = Enum.KeyCode.RightControl,
	onEnable = function()
		if tabGuiSetVisible then
			tabGuiSetVisible(true)
		end
	end,
	onDisable = function()
		if tabGuiSetVisible then
			tabGuiSetVisible(false)
		end
	end,
})

Module.new({
	name = "Navigator",
	category = "UI",
	kind = "button",
	desc = "Wurst's searchable feature grid. Click a feature to toggle it, use the arrow for its settings.",
	keybind = Enum.KeyCode.RightAlt,
	onPress = function()
		if navigatorToggle then
			navigatorToggle()
		end
	end,
})

Module.new({
	name = "ClickGUI",
	category = "UI",
	desc = "Opens this menu. Change the key to rebind it.",
	keybind = Enum.KeyCode.RightShift,
	hidden = true,
})

Module.new({
	name = "Theme",
	category = "UI",
	desc = "ClickGUI colors and opacity, same knobs as Wurst's ClickGUI settings.",
	settings = {
		{ kind = "slider", name = "Opacity", default = 0.5, min = 0.15, max = 0.85, step = 0.01 },
		{ kind = "slider", name = "Tooltip Opacity", default = 0.75, min = 0.15, max = 1, step = 0.01 },
		{
			kind = "dropdown",
			name = "Background",
			default = "Gray",
			options = { "Gray", "Black", "Blue", "Green", "Red" },
		},
		{
			kind = "dropdown",
			name = "Highlight",
			default = "Blue",
			options = { "Blue", "Green", "Gold", "Red", "Purple", "White" },
		},
		{ kind = "slider", name = "Max Height", default = 200, min = 0, max = 500, step = 10 },
		{ kind = "toggle", name = "Dim Background", default = false },
	},
	onChanged = function(self)
		Theme.opacity = self:get("Opacity")
		Theme.ttOpacity = self:get("Tooltip Opacity")
		for _, entry in ipairs(Theme.Backgrounds) do
			if entry[1] == self:get("Background") then
				Theme.bg = entry[2]
			end
		end
		for _, entry in ipairs(Theme.Accents) do
			if entry[1] == self:get("Highlight") then
				Library:setAccent(entry[2])
			end
		end
		local maxHeight = self:get("Max Height")
		for _, window in ipairs(Library.windows) do
			if window.rows then
				window.maxHeight = maxHeight > 0 and px(maxHeight) or 0
				window.resize()
			end
		end
		overlay.BackgroundTransparency = self:get("Dim Background") and 0.72 or 1
		Library:repaint()
	end,
})

Module.new({
	name = "SaveConfig",
	category = "UI",
	kind = "button",
	desc = "Writes modules, settings and window layout to a file. This also happens automatically.",
	onPress = function()
		saveConfig(false)
	end,
})

Module.new({
	name = "LoadConfig",
	category = "UI",
	kind = "button",
	desc = "Reads modules, settings and window layout back from the file.",
	onPress = function()
		loadConfig(false)
	end,
})

Module.new({
	name = "PanicReset",
	category = "UI",
	kind = "button",
	desc = "Turns every module off at once, HUD included.",
	onPress = function()
		for _, module in ipairs(modules) do
			if module.enabled then
				module:setEnabled(false, true)
			end
		end
		Library:notify("all modules off", 2)
	end,
})

Module.new({
	name = "Unload",
	category = "UI",
	kind = "button",
	desc = "Disables everything and removes the GUI.",
	onPress = function()
		if unloadAll then
			unloadAll()
		end
	end,
})

Module.new({
	name = "RainbowUi",
	category = "UI",
	desc = "Makes the menu's title bars and highlight colour cycle through the rainbow.",
	onEnable = function(self)
		self.savedAc = Theme.ac
		self.savedAccent = Theme.Accent
		self.timer = 0
	end,
	onTick = function(self, delta)
		self.timer = self.timer + delta
		if self.timer < 0.1 then
			return
		end
		self.timer = 0
		local hue = (os.clock() * 0.1) % 1
		Theme.ac = Color3.fromHSV(hue, 0.8, 0.45)
		Library:setAccent(Color3.fromHSV(hue, 0.7, 1))
		Library:repaint()
	end,
	onDisable = function(self)
		Theme.ac = self.savedAc or Color3.fromRGB(16, 16, 16)
		Library:setAccent(self.savedAccent or Theme.Accent)
		Library:repaint()
	end,
})

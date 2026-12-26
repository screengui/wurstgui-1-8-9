Module.new({
	name = "Rejoin",
	category = "Utility",
	kind = "button",
	desc = "Rejoins the current server.",
	onPress = function()
		local teleport = game:GetService("TeleportService")
		Library:notify("rejoining...", 3)
		pcall(function()
			teleport:Teleport(game.PlaceId, LocalPlayer)
		end)
	end,
})

Module.new({
	name = "ServerHop",
	category = "Utility",
	kind = "button",
	desc = "Joins another public server of this game.",
	onPress = function()
		local teleport = game:GetService("TeleportService")
		local send = request or http_request or (syn and syn.request)
		if not send then
			Library:notify("no http request function", 4)
			return
		end
		local url = string.format(
			"https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100",
			game.PlaceId
		)
		local ok, response = pcall(send, { Url = url, Method = "GET" })
		if not ok or not response or not response.Body then
			Library:notify("server list failed", 4)
			return
		end
		local decoded = HttpService:JSONDecode(response.Body)
		for _, server in ipairs(decoded.data or {}) do
			if server.playing < server.maxPlayers and server.id ~= game.JobId then
				Library:notify("hopping...", 3)
				pcall(function()
					teleport:TeleportToPlaceInstance(game.PlaceId, server.id, LocalPlayer)
				end)
				return
			end
		end
		Library:notify("no open server found", 3)
	end,
})

Module.new({
	name = "AddWaypoint",
	category = "Utility",
	kind = "button",
	desc = "Saves your current position as a waypoint for Waypoints.",
	onPress = function()
		local player = Bridge.player()
		if not player then
			return
		end
		local list, all = loadWaypoints()
		local name = "Waypoint " .. (#list + 1)
		table.insert(list, {
			name = name,
			x = math.floor(player.posX),
			y = math.floor(player.posY),
			z = math.floor(player.posZ),
			dim = player.dimension or 0,
		})
		saveWaypoints(list, all)
		local module = modulesByName["Waypoints"]
		if module and module.enabled then
			module.list, module.all = list, all
		end
		Library:notify(string.format("%s set at %d %d %d", name, math.floor(player.posX), math.floor(player.posY), math.floor(player.posZ)), 3)
	end,
})

Module.new({
	name = "ClearWaypoints",
	category = "Utility",
	kind = "button",
	desc = "Deletes every waypoint saved for this game.",
	onPress = function()
		local _, all = loadWaypoints()
		saveWaypoints({}, all)
		local module = modulesByName["Waypoints"]
		if module and module.enabled then
			module.list = {}
		end
		Library:notify("waypoints cleared", 3)
	end,
})

Module.new({
	name = "AntiSpam",
	category = "Utility",
	desc = "Collapses repeated chat messages into one line with a counter.",
	onEnable = function(self)
		local instance = Bridge.mc()
		local chat = instance and instance.ingameGUI and instance.ingameGUI:getChatGUI()
		if not chat then
			error("minecraft only")
		end
		self.chat = chat
		self.lastText = nil
		self.count = 1
		self.lineId = 4200000
		local module = self
		local original = getmetatable(chat).__index.printChatMessage
		local withDeletion = getmetatable(chat).__index.printChatMessageWithOptionalDeletion
		chat.printChatMessage = function(gui, component, ...)
			local ok, text = pcall(function()
				return component:getUnformattedText()
			end)
			if not ok or type(text) ~= "string" or not withDeletion then
				return original(gui, component, ...)
			end
			if text == module.lastText then
				module.count = module.count + 1
				local textClass = Bridge.module("Game.util.ChatComponentText")
				local ok2, formatted = pcall(function()
					return component:getFormattedText()
				end)
				local display = textClass.new((ok2 and formatted or text) .. " \194\1677[x" .. module.count .. "]")
				return withDeletion(gui, display, module.lineId)
			end
			module.lastText = text
			module.count = 1
			module.lineId = module.lineId + 1
			return withDeletion(gui, component, module.lineId)
		end
	end,
	onDisable = function(self)
		if self.chat then
			self.chat.printChatMessage = nil
			self.chat = nil
		end
	end,
})

Module.new({
	name = "TargetHUD",
	category = "Utility",
	desc = "Shows the health, armour and distance of the player or mob you are fighting.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.frame, self.text = hudPanel("TargetHUD", Vector2.new(0.5, 0), UDim2.new(0.5, px(40), 0.5, px(20)))
		local module = self
		Bridge.setAttackHook("TargetHUD", {
			order = 9,
			pre = function(_, _, target)
				module.target = target
				module.lastHit = os.clock()
			end,
		})
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player then
			return
		end
		Bridge.refreshAttackHook()
		local target = self.target
		if not target or target.isDead or os.clock() - (self.lastHit or 0) > 6 or Bridge.distance(player, target) > 16 then
			local near = livingTargets(player, 6, function(kind)
				return kind == "player"
			end)[1]
			target = near and near.entity
		end
		self.frame.Visible = target ~= nil
		if not target then
			return
		end
		local health = entityHealth(target) or 0
		local okMax, maxHealth = pcall(target.getMaxHealth, target)
		maxHealth = okMax and maxHealth or 20
		local okArmor, armor = pcall(target.getTotalArmorValue, target)
		local bars = math.floor(health / maxHealth * 20 + 0.5)
		local hpColor = health > maxHealth * 0.6 and "#55FF55" or (health > maxHealth * 0.3 and "#FFAA00" or "#FF5555")
		self.text.Text = string.format('%s\n<font color="%s">%s</font>%s  %.1f HP\nArmor %s  %.1fm', entityLabel(target), hpColor, string.rep("|", bars), string.rep(".", 20 - bars), health, okArmor and tostring(armor) or "?", Bridge.distance(player, target))
	end,
	onDisable = function(self)
		Bridge.setAttackHook("TargetHUD", nil)
		if self.frame then
			self.frame:Destroy()
			self.frame = nil
		end
	end,
})

Module.new({
	name = "ArmorHUD",
	category = "Utility",
	desc = "Shows your armour pieces and their durability above the hotbar.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.frame, self.text = hudPanel("ArmorHUD", Vector2.new(0.5, 1), UDim2.new(0.5, px(110), 1, -px(30)))
		self.timer = 0
	end,
	onTick = function(self, delta)
		self.timer = self.timer - delta
		if self.timer > 0 then
			return
		end
		self.timer = 0.25
		local player = Bridge.player()
		if not player then
			return
		end
		local lines = {}
		for slot = 3, 0, -1 do
			local ok, stack = pcall(function()
				return player.inventory:armorItemInSlot(slot)
			end)
			if ok and stack then
				local okMax, maxDamage = pcall(stack.getMaxDamage, stack)
				local okDamage, damage = pcall(stack.getItemDamage, stack)
				local left = (okMax and okDamage and maxDamage > 0) and (maxDamage - damage) or nil
				local colour = left and (left / maxDamage > 0.5 and "#55FF55" or (left / maxDamage > 0.2 and "#FFAA00" or "#FF5555")) or "#FFFFFF"
				table.insert(lines, string.format('%s <font color="%s">%s</font>', stack:getDisplayName(), colour, left and tostring(left) or ""))
			end
		end
		local held = player.inventory:getCurrentItem()
		if held then
			local okMax, maxDamage = pcall(held.getMaxDamage, held)
			local okDamage, damage = pcall(held.getItemDamage, held)
			if okMax and okDamage and maxDamage > 0 then
				table.insert(lines, string.format("%s %d", held:getDisplayName(), maxDamage - damage))
			end
		end
		self.frame.Visible = #lines > 0
		self.text.Text = table.concat(lines, "\n")
	end,
	onDisable = function(self)
		if self.frame then
			self.frame:Destroy()
			self.frame = nil
		end
	end,
})

Module.new({
	name = "PotionHUD",
	category = "Utility",
	desc = "Lists your active potion effects with their time left.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.frame, self.text = hudPanel("PotionHUD", Vector2.new(1, 0.5), UDim2.new(1, -px(4), 0.5, 0))
		self.timer = 0
	end,
	onTick = function(self, delta)
		self.timer = self.timer - delta
		if self.timer > 0 then
			return
		end
		self.timer = 0.25
		local player = Bridge.player()
		if not player then
			return
		end
		local lines = {}
		local ok, effects = pcall(player.getActivePotionEffects, player)
		local potionClass = Bridge.module("Game.potion.Potion")
		if ok and type(effects) == "table" then
			for _, effect in pairs(effects) do
				local okId, id = pcall(effect.getPotionID, effect)
				local okDur, duration = pcall(effect.getDuration, effect)
				local okAmp, amp = pcall(effect.getAmplifier, effect)
				local name = "Effect " .. tostring(okId and id or "?")
				if potionClass and okId and potionClass.potionTypes and potionClass.potionTypes[id] then
					pcall(function()
						name = potionClass.potionTypes[id]:getName():gsub("^potion%.", "")
					end)
				end
				local seconds = okDur and math.floor(duration / 20) or 0
				table.insert(lines, string.format("%s %s  %d:%02d", name, (okAmp and amp > 0) and tostring(amp + 1) or "", seconds // 60, seconds % 60))
			end
		end
		self.frame.Visible = #lines > 0
		self.text.Text = table.concat(lines, "\n")
	end,
	onDisable = function(self)
		if self.frame then
			self.frame:Destroy()
			self.frame = nil
		end
	end,
})

Module.new({
	name = "Keystrokes",
	category = "Utility",
	desc = "Shows WASD, space and mouse buttons lighting up as you press them.",
	onEnable = function(self)
		local size = px(14)
		self.root = new("Frame", {
			Name = "Keystrokes",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, px(4), 1, -px(40)),
			Size = UDim2.fromOffset(size * 3 + 4, size * 4 + 6),
			Parent = hudRoot,
		})
		self.keys = {}
		local layout = {
			{ "W", Enum.KeyCode.W, 1, 0, 1 },
			{ "A", Enum.KeyCode.A, 0, 1, 1 },
			{ "S", Enum.KeyCode.S, 1, 1, 1 },
			{ "D", Enum.KeyCode.D, 2, 1, 1 },
			{ "LMB", Enum.UserInputType.MouseButton1, 0, 2, 1.5 },
			{ "RMB", Enum.UserInputType.MouseButton2, 1.5, 2, 1.5 },
			{ "____", Enum.KeyCode.Space, 0, 3, 3 },
		}
		for _, entry in ipairs(layout) do
			local box = label({
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(entry[3] * (size + 2), entry[4] * (size + 2)),
				Size = UDim2.fromOffset(entry[5] * size + (entry[5] - 1) * 2, size),
				TextSize = 11,
				Text = entry[1],
				Parent = self.root,
			})
			stroke(box)
			table.insert(self.keys, { box = box, input = entry[2] })
		end
	end,
	onTick = function(self)
		for _, key in ipairs(self.keys or {}) do
			local down
			if key.input.EnumType == Enum.KeyCode then
				down = UserInputService:IsKeyDown(key.input)
			else
				down = UserInputService:IsMouseButtonPressed(key.input)
			end
			key.box.BackgroundColor3 = down and Theme.enabled or Theme.bg
			key.box.BackgroundTransparency = down and 0.35 or alpha(1)
			key.box.TextColor3 = Theme.text
		end
	end,
	onDisable = function(self)
		if self.root then
			self.root:Destroy()
			self.root = nil
		end
	end,
})

Module.new({
	name = "CPSCounter",
	category = "Utility",
	desc = "Shows how many times per second you click.",
	onEnable = function(self)
		self.frame, self.text = hudPanel("CPS", Vector2.new(0, 1), UDim2.new(0, px(4), 1, -px(110)))
		self.clicks = {}
		local module = self
		self:bind(UserInputService.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 then
				table.insert(module.clicks, { os.clock(), input.UserInputType == Enum.UserInputType.MouseButton1 })
			end
		end))
	end,
	onTick = function(self)
		local now = os.clock()
		local left, right = 0, 0
		for index = #self.clicks, 1, -1 do
			local entry = self.clicks[index]
			if now - entry[1] > 1 then
				table.remove(self.clicks, index)
			elseif entry[2] then
				left = left + 1
			else
				right = right + 1
			end
		end
		self.text.Text = string.format("CPS %d | %d", left, right)
	end,
	onDisable = function(self)
		if self.frame then
			self.frame:Destroy()
			self.frame = nil
		end
	end,
})

Module.new({
	name = "Compass",
	category = "Utility",
	desc = "A compass strip at the top of the screen showing which way you face.",
	onEnable = function(self)
		self.frame, self.text = hudPanel("Compass", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, INSET_Y + px(2)))
	end,
	onTick = function(self)
		local player = Bridge.player()
		local yaw
		if player then
			yaw = (player.rotationYaw % 360 + 360) % 360
		else
			local look = Camera.CFrame.LookVector
			yaw = (math.deg(math.atan2(-look.X, look.Z)) % 360 + 360) % 360
		end
		local marks = { [0] = "S", [45] = "SW", [90] = "W", [135] = "NW", [180] = "N", [225] = "NE", [270] = "E", [315] = "SE" }
		local strip = {}
		for offset = -90, 90, 15 do
			local heading = math.floor((yaw + offset) / 15 + 0.5) * 15 % 360
			local mark = marks[heading]
			if offset == 0 then
				table.insert(strip, '<font color="#55FF55">' .. (mark or "|") .. "</font>")
			else
				table.insert(strip, mark or "·")
			end
		end
		self.text.Text = table.concat(strip, " ") .. string.format("   %d°", math.floor(yaw))
	end,
	onDisable = function(self)
		if self.frame then
			self.frame:Destroy()
			self.frame = nil
		end
	end,
})

Module.new({
	name = "ChatTimestamps",
	category = "Utility",
	desc = "Adds the time in front of every chat message.",
	onEnable = function(self)
		local instance = Bridge.mc()
		local chat = instance and instance.ingameGUI and instance.ingameGUI:getChatGUI()
		local text = Bridge.module("Game.util.ChatComponentText")
		if not chat or not text then
			error("minecraft only")
		end
		self.chat = chat
		local original = getmetatable(chat).__index.printChatMessage
		chat.printChatMessage = function(gui, component, ...)
			local ok, stamped = pcall(function()
				local prefix = text.new("\194\1677[" .. os.date("%H:%M") .. "] \194\167r")
				prefix:appendSibling(component)
				return prefix
			end)
			return original(gui, ok and stamped or component, ...)
		end
	end,
	onDisable = function(self)
		if self.chat then
			self.chat.printChatMessage = nil
			self.chat = nil
		end
	end,
})

function wurstChat(message)
	local instance = Bridge.mc()
	local text = Bridge.module("Game.util.ChatComponentText")
	if instance and text then
		Bridge.run(function()
			instance.ingameGUI:getChatGUI():printChatMessage(text.new("\194\167c[\194\1676Wurst\194\167c] \194\167r" .. message))
		end)
	end
end

Module.new({
	name = "VisualRange",
	category = "Utility",
	desc = "Tells you in chat (only you see it) when a player comes into or leaves your view distance.",
	settings = {
		{ kind = "toggle", name = "Leaving", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.seen = nil
	end,
	onTick = function(self)
		local player = Bridge.player()
		local entities = Bridge.entities()
		if not player or type(entities) ~= "table" or not Bridge.newTick(self) then
			return
		end
		local now = {}
		for _, entity in ipairs(entities) do
			if entity ~= player and isPlayerEntity(entity) then
				now[entity] = entityLabel(entity)
			end
		end
		if self.seen then
			for entity, name in pairs(now) do
				if not self.seen[entity] then
					wurstChat("\194\167a" .. tostring(name) .. " \194\1677entered visual range")
				end
			end
			if self:get("Leaving") then
				for entity, name in pairs(self.seen) do
					if not now[entity] then
						wurstChat("\194\167c" .. tostring(name) .. " \194\1677left visual range")
					end
				end
			end
		end
		self.seen = now
	end,
})

Module.new({
	name = "ArmorAlert",
	category = "Utility",
	desc = "Warns you in chat when a piece of your armour is almost broken.",
	settings = {
		{ kind = "slider", name = "Percent", default = 15, min = 5, max = 50, step = 5 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.warned = {}
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player or not Bridge.newTick(self) or player.ticksExisted % 20 ~= 0 then
			return
		end
		local names = { "Boots", "Leggings", "Chestplate", "Helmet" }
		for slot = 0, 3 do
			local ok, stack = pcall(function()
				return player.inventory:armorItemInSlot(slot)
			end)
			local left
			if ok and stack then
				pcall(function()
					local max = stack:getMaxDamage()
					if max and max > 0 then
						left = (max - stack:getItemDamage()) / max * 100
					end
				end)
			end
			if left and left <= self:get("Percent") then
				if not self.warned[slot] then
					self.warned[slot] = true
					wurstChat("\194\167e" .. names[slot + 1] .. " at " .. math.floor(left + 0.5) .. "% durability!")
				end
			else
				self.warned[slot] = nil
			end
		end
	end,
})

Module.new({
	name = "InfoHUD",
	category = "Utility",
	desc = "Shows FPS, ping, speed, coordinates and facing in a small panel.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.frame, self.text = hudPanel("InfoHUD", Vector2.new(1, 1), UDim2.new(1, -px(4), 1, -px(4)))
		self.frames = 0
		self.fps = 0
		self.clock = os.clock()
		self.speed = 0
	end,
	onTick = function(self)
		self.frames = self.frames + 1
		local now = os.clock()
		if now - self.clock >= 0.5 then
			self.fps = math.floor(self.frames / (now - self.clock) + 0.5)
			self.frames = 0
			self.clock = now
		end
		local player = Bridge.player()
		if not player then
			return
		end
		if Bridge.newTick(self) then
			local dx, dz = player.posX - (self.lastX or player.posX), player.posZ - (self.lastZ or player.posZ)
			self.speed = self.speed + (math.sqrt(dx * dx + dz * dz) * 20 - self.speed) * 0.3
			self.lastX, self.lastZ = player.posX, player.posZ
		end
		local ping = "?"
		pcall(function()
			local info = Bridge.mc():getNetHandler():getPlayerInfo(player:getGameProfile():getId())
			local value = info.getResponseTime and info:getResponseTime() or info.responseTime
			if value then
				ping = tostring(math.floor(value))
			end
		end)
		local facings = { "S", "SW", "W", "NW", "N", "NE", "E", "SE" }
		local facing = facings[math.floor(((player.rotationYaw % 360) + 22.5) / 45) % 8 + 1]
		self.text.Text = string.format("FPS <font color=\"#55FF55\">%d</font>\nPing <font color=\"#55FF55\">%s</font> ms\nSpeed <font color=\"#55FF55\">%.2f</font> b/s\nXYZ %.1f %.1f %.1f\nFacing %s", self.fps, ping, self.speed, player.posX, player.posY, player.posZ, facing)
	end,
	onDisable = function(self)
		if self.frame then
			self.frame:Destroy()
			self.frame = nil
		end
	end,
})

Module.new({
	name = "ToggleNotify",
	category = "Utility",
	desc = "Shows a small notification whenever a module is turned on or off.",
	onEnable = function(self)
		self.snapshot = {}
		for _, module in ipairs(modules) do
			self.snapshot[module] = module.enabled
		end
	end,
	onTick = function(self)
		for _, module in ipairs(modules) do
			local before = self.snapshot[module]
			if before ~= nil and before ~= module.enabled and not module.hidden and module.category ~= "UI" and module ~= self then
				Library:notify(module.name .. (module.enabled and " \u{2713} enabled" or " disabled"), 1.5)
			end
			self.snapshot[module] = module.enabled
		end
	end,
})

Module.new({
	name = "Home",
	category = "Utility",
	kind = "button",
	desc = "Types /home for you, for servers that have it.",
	onPress = function()
		local player = Bridge.player()
		if player then
			Bridge.run(function()
				player:sendChatMessage("/home")
			end)
		end
	end,
})

Module.new({
	name = "Derp",
	category = "Fun",
	desc = "Other players see your head spinning randomly. Your own view stays normal.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		Bridge.setRotationSpoof("Derp", function()
			return math.random() * 360 - 180, math.random() * 180 - 90
		end)
	end,
	onTick = function(self)
		if Bridge.newTick(self) then
			self.lookTicks = ((self.lookTicks or 0) + 1) % 4
			local player = Bridge.player()
			if player and self.lookTicks == 0 then
				Bridge.run(function()
					Bridge.sendLook(player.rotationYaw, player.rotationPitch)
				end)
			end
		end
	end,
	onDisable = function()
		Bridge.setRotationSpoof("Derp", nil)
	end,
})

Module.new({
	name = "HeadRoll",
	category = "Fun",
	desc = "Other players see you nodding your head non-stop.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		Bridge.setRotationSpoof("HeadRoll", function(yaw)
			return yaw, math.sin(os.clock() * 8) * 80
		end)
	end,
	onTick = function(self)
		if Bridge.newTick(self) then
			self.lookTicks = ((self.lookTicks or 0) + 1) % 4
			local player = Bridge.player()
			if player and self.lookTicks == 0 then
				Bridge.run(function()
					Bridge.sendLook(player.rotationYaw, player.rotationPitch)
				end)
			end
		end
	end,
	onDisable = function()
		Bridge.setRotationSpoof("HeadRoll", nil)
	end,
})

Module.new({
	name = "Tired",
	category = "Fun",
	desc = "Other players see your head hanging down like you are falling asleep.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		Bridge.setRotationSpoof("Tired", function(yaw)
			return yaw, 90
		end)
	end,
	onTick = function(self)
		if Bridge.newTick(self) and (Bridge.player().ticksExisted % 10 == 0) then
			local player = Bridge.player()
			Bridge.run(function()
				Bridge.sendLook(player.rotationYaw, player.rotationPitch)
			end)
		end
	end,
	onDisable = function()
		Bridge.setRotationSpoof("Tired", nil)
	end,
})

Module.new({
	name = "MileyCyrus",
	category = "Fun",
	desc = "Makes you twerk by sneaking on and off very fast.",
	settings = {
		{ kind = "slider", name = "Speed", default = 4, min = 1, max = 10, step = 1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.counter = 0
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player or not Bridge.newTick(self) then
			return
		end
		self.counter = self.counter + 1
		if self.counter % math.max(1, 11 - self:get("Speed")) == 0 then
			local sneaking = not rawget(player, "isSneaking")
			if sneaking then
				player.isSneaking = function()
					return true
				end
			else
				player.isSneaking = nil
			end
		end
	end,
	onDisable = function()
		local player = Bridge.player()
		if player then
			player.isSneaking = nil
		end
	end,
})

Module.new({
	name = "SkinDerp",
	category = "Fun",
	desc = "Randomly toggles the layers of your skin on and off for everyone.",
	settings = {
		{ kind = "slider", name = "Delay ms", default = 300, min = 100, max = 2000, step = 100 },
	},
	onEnable = function(self)
		local settings = Bridge.settings()
		local parts = Bridge.module("Game.entity.player.EnumPlayerModelParts")
		if not settings or not parts then
			error("minecraft only")
		end
		self.parts = {}
		self.saved = {}
		local list = parts.values and parts.values() or parts.VALUES or {}
		for _, part in pairs(list) do
			if type(part) == "table" then
				table.insert(self.parts, part)
				local ok, state = pcall(function()
					return settings:getModelParts()[part]
				end)
				self.saved[part] = ok and state
			end
		end
		self.next = 0
	end,
	onTick = function(self)
		local settings = Bridge.settings()
		if not settings or os.clock() < self.next or #self.parts == 0 then
			return
		end
		self.next = os.clock() + self:get("Delay ms") / 1000
		local part = self.parts[math.random(1, #self.parts)]
		Bridge.run(function()
			settings:switchModelPartEnabled(part)
		end)
	end,
	onDisable = function(self)
		local settings = Bridge.settings()
		if not settings then
			return
		end
		Bridge.run(function()
			for _, part in ipairs(self.parts or {}) do
				local want = self.saved[part]
				if want == nil then
					want = true
				end
				pcall(settings.setModelPartEnabled, settings, part, want and true or false)
			end
			pcall(settings.sendSettingsToServer, settings)
		end)
	end,
})

Module.new({
	name = "FancyChat",
	category = "Fun",
	desc = "Writes your chat messages in a fancy wide font.",
	onEnable = function(self)
		local player = Bridge.player()
		if not player then
			error("minecraft only")
		end
		self.player = player
		local original = player.sendChatMessage
		player.sendChatMessage = function(entity, message, ...)
			if type(message) == "string" and string.sub(message, 1, 1) ~= "/" then
				local out = {}
				for index = 1, #message do
					local byte = string.byte(message, index)
					if byte >= 33 and byte <= 126 then
						table.insert(out, utf8.char(byte + 65248))
					elseif byte == 32 then
						table.insert(out, utf8.char(12288))
					else
						table.insert(out, string.char(byte))
					end
				end
				message = table.concat(out)
			end
			return original(entity, message, ...)
		end
	end,
	onDisable = function(self)
		if self.player then
			self.player.sendChatMessage = nil
			self.player = nil
		end
	end,
})

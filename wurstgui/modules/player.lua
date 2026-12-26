Module.new({
	name = "AutoRespawn",
	category = "Player",
	desc = "Respawns you as soon as you die.",
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		if not player or not instance or not Bridge.newTick(self) then
			return
		end
		local health = entityHealth and entityHealth(player) or player:getHealth()
		if player.isDead or (health and health <= 0) then
			if self.pending and os.clock() - self.pending < 1 then
				return
			end
			self.pending = os.clock()
			Bridge.run(function()
				player:respawnPlayer()
				instance:displayGuiScreen(nil)
			end)
		end
	end,
})

Module.new({
	name = "AutoTool",
	category = "Player",
	desc = "Switches to the best hotbar tool for the block you are mining.",
	settings = {
		{ kind = "toggle", name = "Switch Back", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.previous = nil
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		local world = Bridge.world()
		local controller = instance and instance.playerController
		if not player or not world or not controller then
			return
		end
		local inventory = player.inventory
		if not controller.isHittingBlock or not controller.currentBlock then
			if self.previous and self:get("Switch Back") then
				inventory.currentItem = self.previous
			end
			self.previous = nil
			return
		end
		local pos = controller.currentBlock
		local block = world:getBlock(pos.x, pos.y, pos.z)
		local bestSlot, bestSpeed = inventory.currentItem, 1
		local current = inventory:getStackInSlot(inventory.currentItem)
		if current then
			local ok, speed = pcall(current.getStrVsBlock, current, block)
			if ok and speed then
				bestSpeed = speed
			end
		end
		for slot = 0, 8 do
			local stack = inventory:getStackInSlot(slot)
			if stack then
				local ok, speed = pcall(stack.getStrVsBlock, stack, block)
				if ok and speed and speed > bestSpeed then
					bestSlot, bestSpeed = slot, speed
				end
			end
		end
		if bestSlot ~= inventory.currentItem then
			if not self.previous then
				self.previous = inventory.currentItem
			end
			inventory.currentItem = bestSlot
		end
	end,
	onDisable = function(self)
		local player = Bridge.player()
		if player and self.previous and self:get("Switch Back") then
			player.inventory.currentItem = self.previous
		end
		self.previous = nil
	end,
})

Module.new({
	name = "AutoEat",
	category = "Player",
	desc = "Eats food from your hotbar when your hunger drops.",
	settings = {
		{ kind = "slider", name = "Hunger", default = 14, min = 1, max = 19, step = 1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.eating = nil
		self.meals = 0
	end,
	onTick = function(self)
		local player = Bridge.player()
		local world = Bridge.world()
		local instance = Bridge.mc()
		if not player or not world or not instance or not Bridge.newTick(self) then
			return
		end
		if self.eating then
			self.eating.ticks = self.eating.ticks + 1
			if (self.eating.ticks > 4 and not player:isUsingItem()) or self.eating.ticks > 60 then
				holdUse(false)
				player.inventory.currentItem = self.eating.previous
				self.eating = nil
				self.meals = self.meals + 1
			end
			return
		end
		if player.foodStats:getFoodLevel() > self:get("Hunger") or instance.currentScreen ~= nil or player:isUsingItem() then
			return
		end
		local slot = findHotbar(player, function(stack)
			return isInstance(stack, "Game.item.ItemFood")
		end)
		if not slot then
			return
		end
		self.eating = { previous = player.inventory.currentItem, ticks = 0 }
		player.inventory.currentItem = slot
		holdUse(true)
		Bridge.run(function()
			local stack = player.inventory:getStackInSlot(slot)
			instance.playerController:sendUseItem(player, world, stack)
		end)
	end,
	onDisable = function(self)
		holdUse(false)
		local player = Bridge.player()
		if player and self.eating then
			player.inventory.currentItem = self.eating.previous
		end
		self.eating = nil
	end,
})

Module.new({
	name = "AutoFish",
	category = "Player",
	desc = "Reels in when a fish bites and casts again. Hold a fishing rod.",
	settings = {
		{ kind = "slider", name = "Recast ticks", default = 15, min = 5, max = 60, step = 1 },
	},
	onEnable = function(self)
		local instance = Bridge.mc()
		local handler = instance and instance:getNetHandler()
		if not handler then
			error("minecraft only")
		end
		self.handler = handler
		self.caught = 0
		self.recast = 0
		local module = self
		Bridge.setSoundHook("AutoFish", function(packet)
			local player = Bridge.player()
			local bobber = player and player.fishEntity
			if bobber and packet:getSoundName() == "random.splash" then
				local dx = packet:getX() - bobber.posX
				local dz = packet:getZ() - bobber.posZ
				if dx * dx + dz * dz < 2.25 then
					module.bite = true
				end
			end
		end)
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		local world = Bridge.world()
		if not instance or not player or not world or not Bridge.newTick(self) then
			return
		end
		local stack = player.inventory:getCurrentItem()
		if not stack or not isInstance(stack, "Game.item.ItemFishingRod") then
			return
		end
		local function use()
			Bridge.run(function()
				instance.playerController:sendUseItem(player, world, player.inventory:getCurrentItem())
				player:swingItem()
			end)
		end
		if self.bite and player.fishEntity then
			self.bite = false
			self.caught = self.caught + 1
			self.recast = self:get("Recast ticks")
			use()
			return
		end
		if not player.fishEntity and instance.currentScreen == nil then
			if self.recast > 0 then
				self.recast = self.recast - 1
				return
			end
			self.recast = self:get("Recast ticks")
			use()
		end
	end,
	onDisable = function(self)
		Bridge.setSoundHook("AutoFish", nil)
		self.handler = nil
		self.bite = false
	end,
})

Module.new({
	name = "ChestStealer",
	category = "Player",
	desc = "Moves everything out of an open chest into your inventory.",
	settings = {
		{ kind = "slider", name = "Delay ms", default = 100, min = 0, max = 500, step = 10 },
		{ kind = "toggle", name = "Auto Close", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.next = 0
		self.taken = 0
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		if not instance or not player or os.clock() < self.next then
			return
		end
		local guiScreen = instance.currentScreen
		local meta = guiScreen and getmetatable(guiScreen)
		if not meta or rawget(meta, "__name") ~= "GuiChest" then
			return
		end
		local container = player.openContainer
		if not container or container.windowId == 0 then
			return
		end
		local chestSlots = #container.inventorySlots - 36
		for slot = 0, chestSlots - 1 do
			local item = container:getSlot(slot)
			if item and item:getStack() then
				self.next = os.clock() + self:get("Delay ms") / 1000
				Bridge.run(function()
					instance.playerController:windowClick(container.windowId, slot, 0, 1, player)
					self.taken = self.taken + 1
				end)
				return
			end
		end
		if self:get("Auto Close") then
			Bridge.run(function()
				player:closeScreen()
			end)
		end
	end,
})

Module.new({
	name = "AutoArmor",
	category = "Player",
	desc = "Puts on the best armor in your inventory.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.next = 0
		self.equipped = 0
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		if not instance or not player or os.clock() < self.next then
			return
		end
		self.next = os.clock() + 0.4
		if instance.currentScreen ~= nil and rawget(getmetatable(instance.currentScreen) or {}, "__name") ~= "GuiInventory" then
			return
		end
		local inventory = player.inventory
		local container = player.inventoryContainer
		local function armorValue(stack)
			if not stack or not isInstance(stack, "Game.item.ItemArmor") then
				return nil
			end
			local item = stack:getItem()
			return item.armorType, item.damageReduceAmount or 0
		end
		for armorType = 0, 3 do
			local worn = container:getSlot(5 + armorType):getStack()
			local _, wornValue = armorValue(worn)
			wornValue = wornValue or -1
			local bestSlot, bestValue
			for slot = 0, 35 do
				local kind, value = armorValue(inventory:getStackInSlot(slot))
				if kind == armorType and value > wornValue and (not bestValue or value > bestValue) then
					bestSlot, bestValue = slot, value
				end
			end
			if bestSlot then
				local containerSlot = bestSlot < 9 and 36 + bestSlot or bestSlot
				Bridge.run(function()
					if worn then
						instance.playerController:windowClick(0, 5 + armorType, 0, 1, player)
					end
					instance.playerController:windowClick(0, containerSlot, 0, 1, player)
					self.equipped = self.equipped + 1
				end)
				return
			end
		end
	end,
})

Module.new({
	name = "AntiAFK",
	category = "Player",
	desc = "Blocks the 20 minute idle kick.",
	onEnable = function(self)
		local virtual = game:FindService("VirtualUser")
		self:bind(LocalPlayer.Idled:Connect(function()
			if virtual then
				pcall(function()
					virtual:CaptureController()
					virtual:ClickButton2(Vector2.new())
				end)
			end
		end))
	end,
})

Module.new({
	name = "ClickTeleport",
	category = "Player",
	desc = "Hold the trigger key and click to teleport to the cursor.",
	settings = {
		{ kind = "keybind", name = "Trigger", default = Enum.KeyCode.T },
	},
	onEnable = function(self)
		local mouse = LocalPlayer:GetMouse()
		self:bind(mouse.Button1Down:Connect(function()
			local trigger = self:get("Trigger")
			if trigger and trigger ~= Enum.KeyCode.Unknown and not keyDown(trigger) then
				return
			end
			if isMinecraft() then
				local player = Bridge.player()
				local hit = mouse.Hit
				if player and hit then
					local scale = Bridge.scale
					local target = hit.Position / scale
					if typeof(player.setPositionAndUpdate) == "function" then
						pcall(player.setPositionAndUpdate, player, target.X, target.Y + 1, target.Z)
					else
						player.posX = target.X
						player.posY = target.Y + 1
						player.posZ = target.Z
					end
					player.motionX = 0
					player.motionY = 0
					player.motionZ = 0
				end
				return
			end
			local root = rootPart()
			if root and mouse.Target then
				root.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3.5, 0))
			end
		end))
	end,
})

Module.new({
	name = "Coordinates",
	category = "Player",
	desc = "Live position, chunk and server tick readout.",
	onEnable = function(self)
		self.frame = new("Frame", {
			BackgroundColor3 = Theme.Background,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 16, 1, -86),
			Size = UDim2.fromOffset(212, 70),
			Parent = hudRoot,
		})
		corner(5, self.frame)
		stroke(self.frame)
		self.label = new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(10, 6),
			Size = UDim2.new(1, -20, 1, -12),
			Font = FONT,
			TextSize = 12,
			TextColor3 = Theme.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Text = "",
			Parent = self.frame,
		})
	end,
	onTick = function(self)
		local player = Bridge.player()
		if player then
			self.label.Text = string.format(
				"XYZ  %.1f / %.1f / %.1f\nChunk  %d %d\nYaw %.0f  Pitch %.0f\nTPS %s  Ping %s ms",
				player.posX,
				player.posY,
				player.posZ,
				math.floor(player.posX / 16),
				math.floor(player.posZ / 16),
				(player.rotationYaw or 0) % 360,
				player.rotationPitch or 0,
				tostring(LocalPlayer:GetAttribute("MCServerTPS") or "-"),
				tostring(LocalPlayer:GetAttribute("MCServerPing") or "-")
			)
			return
		end
		local root = rootPart()
		if root then
			self.label.Text = string.format(
				"XYZ  %.1f / %.1f / %.1f\nplayers %d",
				root.Position.X,
				root.Position.Y,
				root.Position.Z,
				#Players:GetPlayers()
			)
		end
	end,
	onDisable = function(self)
		if self.frame then
			self.frame:Destroy()
			self.frame = nil
		end
	end,
})

Module.new({
	name = "Freecam",
	category = "Player",
	desc = "Detaches the camera so you can fly it around while your body stays put.",
	settings = {
		{ kind = "slider", name = "Speed", default = 20, min = 2, max = 80, step = 1 },
	},
	onEnable = function(self)
		if isMinecraft() then
			local instance = Bridge.mc()
			local player = Bridge.player()
			local renderer = instance and instance.entityRenderer
			if not renderer or not player then
				error("no minecraft player yet")
			end
			self.pos = Vector3.new(player.posX, player.posY + 1.62, player.posZ)
			self.renderer = renderer
			self.input = overrideInput(player, function(input)
				input.moveForward = 0
				input.moveStrafe = 0
				input.jump = false
				input.sneak = false
			end)
			local original = getmetatable(renderer).__index.setupCameraTransform
			local module = self
			local originModule = Bridge.module("Roblox.Render.RenderOrigin")
			renderer.setupCameraTransform = function(er, partial)
				original(er, partial)
				if not module.enabled or not module.pos then
					return
				end
				local rotation = er.cameraCFrame and er.cameraCFrame.Rotation or CFrame.identity
				local pos = module.pos
				if originModule then
					pcall(originModule.update, pos.X, pos.Z)
				end
				local ox = originModule and originModule.ox or 0
				local oz = originModule and originModule.oz or 0
				local yOffset = er.cameraYOffset or 0
				local scale = Bridge.scale
				local camera = CFrame.new((pos.X - ox) * scale, (pos.Y + yOffset) * scale, (pos.Z - oz) * scale) * rotation
				er.cameraCFrame = camera
				er.cameraBlocks = CFrame.new(pos.X - ox, pos.Y, pos.Z - oz) * rotation
				er.cameraBlockX = pos.X
				er.cameraBlockY = pos.Y
				er.cameraBlockZ = pos.Z
				workspace.CurrentCamera.CFrame = camera
			end
			return
		end
		self.subject = Camera.CameraSubject
		Camera.CameraType = Enum.CameraType.Scriptable
	end,
	onTick = function(self, delta)
		local move = Vector3.new()
		if keyDown(Enum.KeyCode.W) then
			move = move + Vector3.new(0, 0, -1)
		end
		if keyDown(Enum.KeyCode.S) then
			move = move + Vector3.new(0, 0, 1)
		end
		if keyDown(Enum.KeyCode.A) then
			move = move + Vector3.new(-1, 0, 0)
		end
		if keyDown(Enum.KeyCode.D) then
			move = move + Vector3.new(1, 0, 0)
		end
		local vertical = 0
		if keyDown(Enum.KeyCode.Space) then
			vertical = vertical + 1
		end
		if keyDown(Enum.KeyCode.LeftShift) then
			vertical = vertical - 1
		end
		if isMinecraft() then
			if not self.pos or not self.renderer or not self.renderer.cameraCFrame then
				return
			end
			local rotation = self.renderer.cameraCFrame.Rotation
			local world = rotation:VectorToWorldSpace(move) + Vector3.new(0, vertical, 0)
			if world.Magnitude > 0 then
				self.pos = self.pos + world.Unit * self:get("Speed") * delta
			end
			return
		end
		local speed = self:get("Speed") * 3 * delta
		move = move + Vector3.new(0, vertical, 0)
		local mouseDelta = UserInputService:GetMouseDelta()
		local rotation = CFrame.Angles(0, -mouseDelta.X * 0.004, 0) * CFrame.Angles(-mouseDelta.Y * 0.004, 0, 0)
		Camera.CFrame = (Camera.CFrame * rotation) + Camera.CFrame:VectorToWorldSpace(move * speed)
	end,
	onDisable = function(self)
		if self.renderer then
			self.renderer.setupCameraTransform = nil
			self.renderer = nil
			releaseInput(self.input)
			self.input = nil
			self.pos = nil
			return
		end
		Camera.CameraType = Enum.CameraType.Custom
		if self.subject then
			Camera.CameraSubject = self.subject
		end
	end,
})

Module.new({
	name = "Blink",
	category = "Player",
	desc = "Holds back your movement packets, so others see you frozen until you turn it off and teleport.",
	settings = {
		{ kind = "slider", name = "Max Seconds", default = 15, min = 2, max = 30, step = 1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.held = {}
		self.started = os.clock()
		local module = self
		Bridge.setSendHook("Blink", function(packet, name)
			if name == "C03PacketPlayer" or string.find(name, "^C0[456]PacketPlayer") then
				table.insert(module.held, packet)
				return false
			end
		end)
	end,
	onTick = function(self)
		Bridge.refreshSendHook()
		if os.clock() - self.started > self:get("Max Seconds") then
			Library:notify("Blink released after " .. self:get("Max Seconds") .. "s", 3)
			self:setEnabled(false)
		end
	end,
	onDisable = function(self)
		Bridge.setSendHook("Blink", nil)
		local held = self.held or {}
		Bridge.run(function()
			for _, packet in ipairs(held) do
				Bridge.sendRaw(packet)
			end
		end)
		self.released = #held
		self.held = {}
	end,
})

Module.new({
	name = "AutoGapple",
	category = "Player",
	desc = "Eats a golden apple from your hotbar when your health gets low.",
	settings = {
		{ kind = "slider", name = "Health", default = 10, min = 2, max = 19, step = 1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.eating = nil
		self.eaten = 0
	end,
	onTick = function(self)
		local player = Bridge.player()
		local world = Bridge.world()
		local instance = Bridge.mc()
		if not player or not world or not instance or not Bridge.newTick(self) then
			return
		end
		if self.eating then
			self.eating.ticks = self.eating.ticks + 1
			if (self.eating.ticks > 4 and not player:isUsingItem()) or self.eating.ticks > 60 then
				holdUse(false)
				player.inventory.currentItem = self.eating.previous
				self.eating = nil
				self.eaten = self.eaten + 1
			end
			return
		end
		if player:getHealth() > self:get("Health") or instance.currentScreen ~= nil or player:isUsingItem() then
			return
		end
		local slot = findHotbar(player, function(stack)
			return itemId(stack) == 322
		end)
		if not slot then
			return
		end
		self.eating = { previous = player.inventory.currentItem, ticks = 0 }
		player.inventory.currentItem = slot
		holdUse(true)
		Bridge.run(function()
			instance.playerController:sendUseItem(player, world, player.inventory:getStackInSlot(slot))
		end)
	end,
	onDisable = function(self)
		holdUse(false)
		local player = Bridge.player()
		if player and self.eating then
			player.inventory.currentItem = self.eating.previous
		end
		self.eating = nil
	end,
})

Module.new({
	name = "AutoPotion",
	category = "Player",
	desc = "Throws a splash potion of healing at your feet when your health gets low.",
	settings = {
		{ kind = "slider", name = "Health", default = 8, min = 2, max = 19, step = 1 },
		{ kind = "slider", name = "Delay ms", default = 800, min = 200, max = 3000, step = 100 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.next = 0
		self.thrown = 0
	end,
	onTick = function(self)
		local player = Bridge.player()
		local world = Bridge.world()
		local instance = Bridge.mc()
		if not player or not world or not instance or os.clock() < self.next then
			return
		end
		if player:getHealth() > self:get("Health") or instance.currentScreen ~= nil then
			return
		end
		local slot = findHotbar(player, function(stack)
			if itemId(stack) ~= 373 then
				return false
			end
			local ok, meta = pcall(stack.getMetadata, stack)
			if not ok then
				ok, meta = pcall(stack.getItemDamage, stack)
			end
			if not ok or type(meta) ~= "number" then
				return false
			end
			return meta % 32768 >= 16384 and meta % 16 == 5
		end)
		if not slot then
			return
		end
		self.next = os.clock() + self:get("Delay ms") / 1000
		local module = self
		Bridge.run(function()
			local packets = Bridge.module("Game.network.play.client.C03PacketPlayer")
			local inventory = player.inventory
			local previous = inventory.currentItem
			inventory.currentItem = slot
			player.sendQueue:addToSendQueue(packets.C05PacketPlayerLook.new(player.rotationYaw, 90, player.onGround))
			instance.playerController:sendUseItem(player, world, inventory:getStackInSlot(slot))
			player.sendQueue:addToSendQueue(packets.C05PacketPlayerLook.new(player.rotationYaw, player.rotationPitch, player.onGround))
			inventory.currentItem = previous
			module.thrown = module.thrown + 1
		end)
	end,
})

Module.new({
	name = "AntiHunger",
	category = "Player",
	desc = "Slows down your hunger a lot by telling the server you are never touching the ground while you walk, sprint and jump. Pauses while you mine.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		local module = self
		self.hiddenFall = 0
		self.lastY = nil
		Bridge.setSendHook("AntiHunger", function(packet, name)
			if name ~= "C03PacketPlayer" and name ~= "C04PacketPlayerPosition" and name ~= "C05PacketPlayerLook" and name ~= "C06PacketPlayerPosLook" then
				return
			end
			local player = Bridge.player()
			local instance = Bridge.mc()
			if not player or not instance then
				return
			end
			local y = packet.y
			if (name == "C04PacketPlayerPosition" or name == "C06PacketPlayerPosLook") and type(y) == "number" and y > -900 then
				if module.lastY and y < module.lastY and module.sentGround == false then
					module.hiddenFall = module.hiddenFall + (module.lastY - y)
				end
				module.lastY = y
			end
			module:decide(packet, player, instance)
			module.sentGround = packet.onGround == true
			if module.sentGround then
				module.hiddenFall = 0
			end
		end)
	end,
	onTick = function()
		Bridge.refreshSendHook()
	end,
	onDisable = function()
		Bridge.setSendHook("AntiHunger", nil)
	end,
})

function modulesByName.AntiHunger:decide(packet, player, instance)
	if not packet.onGround or (player.fallDistance or 0) > 0.5 then
		return
	end
	local controller = instance.playerController
	if controller and controller.isHittingBlock then
		return
	end
	if player:isInWater() or player:isOnLadder() then
		return
	end
	if self.hiddenFall >= 2 then
		return
	end
	packet.onGround = false
end

AUTODROP_PRESETS = {
	Junk = { [367] = true, [295] = true, [394] = true, [375] = true, [32] = true, [287] = true, [288] = true },
	["Mob Drops"] = { [367] = true, [352] = true, [287] = true, [375] = true, [288] = true, [334] = true },
	Stone = { [4] = true, [1] = true, [3] = true, [13] = true },
}

Module.new({
	name = "AutoDrop",
	category = "Player",
	desc = "Throws away items you don't want, like rotten flesh and seeds.",
	settings = {
		{ kind = "dropdown", name = "Preset", default = "Junk", options = { "Junk", "Mob Drops", "Stone" } },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.next = 0
		self.dropped = 0
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		if not instance or not player or instance.currentScreen ~= nil or os.clock() < self.next then
			return
		end
		self.next = os.clock() + 0.25
		local wanted = AUTODROP_PRESETS[self:get("Preset")] or {}
		local inventory = player.inventory
		for slot = 0, 35 do
			local stack = inventory:getStackInSlot(slot)
			if stack and wanted[itemId(stack)] then
				local containerSlot = slot < 9 and 36 + slot or slot
				Bridge.run(function()
					instance.playerController:windowClick(0, containerSlot, 1, 4, player)
					self.dropped = self.dropped + 1
				end)
				return
			end
		end
	end,
})

Module.new({
	name = "AutoLeave",
	category = "Player",
	desc = "Leaves the server instantly when your health drops below the limit.",
	settings = {
		{ kind = "slider", name = "Health", default = 4, min = 1, max = 19, step = 1 },
	},
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function(self)
		local player = Bridge.player()
		if player and not player.isDead and player:getHealth() > 0 and player:getHealth() <= self:get("Health") then
			self:setEnabled(false, true)
			LocalPlayer:Kick("AutoLeave: health was " .. math.floor(player:getHealth()))
		end
	end,
})

Module.new({
	name = "AutoSoup",
	category = "Player",
	desc = "Eats mushroom stew from your hotbar when your health gets low.",
	settings = {
		{ kind = "slider", name = "Health", default = 13, min = 2, max = 19, step = 1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.next = 0
		self.eaten = 0
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		local world = Bridge.world()
		if not instance or not player or not world or os.clock() < self.next or instance.currentScreen ~= nil then
			return
		end
		if player:getHealth() > self:get("Health") then
			return
		end
		local slot = findHotbar(player, function(stack)
			return itemId(stack) == 282
		end)
		if not slot then
			return
		end
		self.next = os.clock() + 0.35
		Bridge.run(function()
			local inventory = player.inventory
			local previous = inventory.currentItem
			inventory.currentItem = slot
			instance.playerController:sendUseItem(player, world, inventory:getStackInSlot(slot))
			inventory.currentItem = previous
			self.eaten = self.eaten + 1
		end)
	end,
})

Module.new({
	name = "AutoSwitch",
	category = "Player",
	desc = "Cycles through your hotbar slots non-stop.",
	settings = {
		{ kind = "slider", name = "Delay ms", default = 100, min = 50, max = 1000, step = 50 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.next = 0
	end,
	onTick = function(self)
		local player = Bridge.player()
		if player and os.clock() >= self.next then
			self.next = os.clock() + self:get("Delay ms") / 1000
			player.inventory.currentItem = (player.inventory.currentItem + 1) % 9
		end
	end,
})

Module.new({
	name = "Restock",
	category = "Player",
	desc = "Refills the item in your hand from your inventory when the stack runs low.",
	settings = {
		{ kind = "slider", name = "Below", default = 4, min = 1, max = 32, step = 1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.next = 0
		self.restocked = 0
		self.lastId = nil
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		if not instance or not player or instance.currentScreen ~= nil or os.clock() < self.next then
			return
		end
		local inventory = player.inventory
		local hand = inventory.currentItem
		local stack = inventory:getStackInSlot(hand)
		if stack then
			self.lastId = itemId(stack)
			if stack.stackSize >= self:get("Below") then
				return
			end
		end
		if not self.lastId then
			return
		end
		for slot = 9, 35 do
			local candidate = inventory:getStackInSlot(slot)
			if candidate and itemId(candidate) == self.lastId then
				self.next = os.clock() + 0.5
				Bridge.run(function()
					instance.playerController:windowClick(0, slot, hand, 2, player)
					self.restocked = self.restocked + 1
				end)
				return
			end
		end
	end,
})

Module.new({
	name = "NoRotate",
	category = "Player",
	desc = "Keeps your view where it is when the server teleports you or sets your rotation.",
	onEnable = function(self)
		local instance = Bridge.mc()
		local handler = instance and instance:getNetHandler()
		if not handler then
			error("minecraft only")
		end
		self.handler = handler
		local original = getmetatable(handler).__index.handlePlayerPosLook
		handler.handlePlayerPosLook = function(nh, packet, ...)
			local player = nh.gameController and nh.gameController.thePlayer
			local yaw, pitch = player and player.rotationYaw, player and player.rotationPitch
			local result = original(nh, packet, ...)
			if player and yaw then
				player.rotationYaw, player.rotationPitch = yaw, pitch
				player.prevRotationYaw, player.prevRotationPitch = yaw, pitch
			end
			return result
		end
	end,
	onDisable = function(self)
		if self.handler then
			self.handler.handlePlayerPosLook = nil
			self.handler = nil
		end
	end,
})

Module.new({
	name = "Eagle",
	category = "Player",
	desc = "Sneaks for you when you stand on the edge of a block, so you can bridge without falling.",
	onEnable = function(self)
		local player = Bridge.player()
		if not player then
			error("minecraft only")
		end
		self:hook(player)
	end,
	onTick = function(self)
		local player = Bridge.player()
		if player and inputStale(player, self.input) then
			releaseInput(self.input)
			self:hook(player)
		end
	end,
	onDisable = function(self)
		releaseInput(self.input)
		self.input = nil
	end,
})

function modulesByName.Eagle:hook(player)
	self.input = overrideInput(player, function(input)
		local current = Bridge.player()
		local world = Bridge.world()
		if current and world and current.onGround and not input.jump then
			local below = blockIdAt(world, math.floor(current.posX), math.floor(current.posY - 0.5), math.floor(current.posZ))
			if below == 0 then
				input.sneak = true
				input.moveForward = input.moveForward * 0.3
				input.moveStrafe = input.moveStrafe * 0.3
			end
		end
	end)
end

Module.new({
	name = "WTap",
	category = "Combat",
	desc = "Starts sprinting again right after each hit, so every hit gives sprint knockback.",
	onEnable = function(self)
		if not Bridge.mc() then
			error("minecraft only")
		end
		local module = self
		Bridge.setAttackHook("WTap", {
			order = 50,
			pre = function()
				module.resprint = 2
			end,
		})
	end,
	onTick = function(self)
		if not Bridge.newTick(self) or not self.resprint then
			return
		end
		self.resprint = self.resprint - 1
		if self.resprint <= 0 then
			self.resprint = nil
			local player = Bridge.player()
			if player and player.movementInput and player.movementInput.moveForward > 0 and not player.isSneaking(player) then
				Bridge.run(function()
					player:setSprinting(true)
				end)
			end
		end
	end,
	onDisable = function()
		Bridge.setAttackHook("WTap", nil)
	end,
})

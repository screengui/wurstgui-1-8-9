Module.new({
	name = "Flight",
	category = "Movement",
	desc = "Creative flight. In Minecraft mode this flips the flight capability.",
	keybind = Enum.KeyCode.F,
	settings = {
		{ kind = "slider", name = "Speed", default = 0.12, min = 0.02, max = 1, step = 0.01 },
	},
	onEnable = function(self)
		if isMinecraft() then
			local player = Bridge.player()
			if not player then
				error("no minecraft player yet")
			end
			local caps = player.capabilities
			self.saved = {
				allowFlying = caps.allowFlying,
				isFlying = caps.isFlying,
				flySpeed = caps.flySpeed,
			}
			caps.allowFlying = true
			caps.isFlying = true
			caps.flySpeed = self:get("Speed")
			return
		end
		local hum = humanoid()
		if hum then
			self.oldState = hum.PlatformStand
			hum.PlatformStand = true
		end
	end,
	onTick = function(self)
		if isMinecraft() then
			local player = Bridge.player()
			if not player then
				return
			end
			local caps = player.capabilities
			caps.allowFlying = true
			caps.isFlying = true
			caps.flySpeed = self:get("Speed")
			return
		end
		local root = rootPart()
		local hum = humanoid()
		if not root or not hum then
			return
		end
		if not hum.PlatformStand then
			hum.PlatformStand = true
		end
		local forward = Camera.CFrame.LookVector
		local right = Camera.CFrame.RightVector
		local move = Vector3.new()
		if keyDown(Enum.KeyCode.W) then
			move = move + forward
		end
		if keyDown(Enum.KeyCode.S) then
			move = move - forward
		end
		if keyDown(Enum.KeyCode.D) then
			move = move + right
		end
		if keyDown(Enum.KeyCode.A) then
			move = move - right
		end
		if keyDown(Enum.KeyCode.Space) then
			move = move + Vector3.new(0, 1, 0)
		end
		if keyDown(Enum.KeyCode.LeftShift) then
			move = move - Vector3.new(0, 1, 0)
		end
		if move.Magnitude > 0 then
			setVelocity(root, move.Unit * (self:get("Speed") * 400))
		else
			setVelocity(root, Vector3.new())
		end
	end,
	onChanged = function(self)
		if self.enabled and isMinecraft() then
			local player = Bridge.player()
			if player then
				player.capabilities.flySpeed = self:get("Speed")
			end
		end
	end,
	onDisable = function(self)
		if isMinecraft() then
			local player = Bridge.player()
			if player and self.saved then
				local caps = player.capabilities
				caps.isFlying = false
				caps.allowFlying = self.saved.allowFlying
				caps.flySpeed = self.saved.flySpeed
			end
			return
		end
		local hum = humanoid()
		if hum then
			hum.PlatformStand = self.oldState or false
		end
		local root = rootPart()
		if root then
			setVelocity(root, Vector3.new())
		end
	end,
})

Module.new({
	name = "Speed",
	category = "Movement",
	desc = "Walk faster. Multiplier is relative to walking speed, Cap is blocks per tick.",
	settings = {
		{ kind = "slider", name = "Multiplier", default = 2, min = 1.1, max = 6, step = 0.1 },
		{ kind = "slider", name = "Cap", default = 1, min = 0.3, max = 2, step = 0.1 },
		{ kind = "dropdown", name = "Mode", default = "Strafe", options = { "Strafe", "BunnyHop" } },
		{ kind = "toggle", name = "Ground only", default = false },
	},
	onTick = function(self)
		local multiplier = self:get("Multiplier")
		if isMinecraft() then
			local player = Bridge.player()
			if not player or player.capabilities.isFlying then
				return
			end
			local strafe = player.moveStrafing or 0
			local forward = player.moveForward or 0
			if strafe == 0 and forward == 0 then
				return
			end
			if self:get("Ground only") and not player.onGround then
				return
			end
			local yaw = math.rad(player.rotationYaw or 0)
			local dx = strafe * math.cos(yaw) - forward * math.sin(yaw)
			local dz = forward * math.cos(yaw) + strafe * math.sin(yaw)
			local length = math.sqrt(dx * dx + dz * dz)
			if length < 0.0001 then
				return
			end
			local target = math.min(0.2158 * multiplier, self:get("Cap"))
			if self:get("Mode") == "BunnyHop" and player.onGround then
				player:jump()
			end
			local accel = player.onGround and (player.landMovementFactor or 0.1) or (player.jumpMovementFactor or 0.02)
			local base = math.max(target - accel, 0)
			player.motionX = dx / length * base
			player.motionZ = dz / length * base
			return
		end
		local hum = humanoid()
		if hum then
			hum.WalkSpeed = 16 * multiplier
		end
	end,
	onDisable = function()
		if isMinecraft() then
			return
		end
		local hum = humanoid()
		if hum then
			hum.WalkSpeed = 16
		end
	end,
})

Module.new({
	name = "Sprint",
	category = "Movement",
	desc = "Keeps sprint held down at all times.",
	onTick = function()
		if not isMinecraft() then
			local hum = humanoid()
			if hum then
				hum.WalkSpeed = 24
			end
			return
		end
		local player = Bridge.player()
		if not player then
			return
		end
		if typeof(player.setSprinting) == "function" then
			pcall(player.setSprinting, player, true)
		else
			player.sprinting = true
		end
	end,
	onDisable = function()
		if isMinecraft() then
			local player = Bridge.player()
			if player and typeof(player.setSprinting) == "function" then
				pcall(player.setSprinting, player, false)
			end
			return
		end
		local hum = humanoid()
		if hum then
			hum.WalkSpeed = 16
		end
	end,
})

Module.new({
	name = "HighJump",
	category = "Movement",
	desc = "Launches you further upward on every jump.",
	settings = {
		{ kind = "slider", name = "Power", default = 0.8, min = 0.5, max = 2.5, step = 0.05 },
	},
	onTick = function(self)
		if isMinecraft() then
			local player = Bridge.player()
			if not player then
				return
			end
			if player.onGround and keyDown(Enum.KeyCode.Space) and not player.capabilities.isFlying then
				player.motionY = self:get("Power")
				player.onGround = false
			end
			return
		end
		local hum = humanoid()
		if not hum then
			return
		end
		if hum.UseJumpPower then
			hum.JumpPower = 50 * self:get("Power") * 2
		else
			hum.JumpHeight = 7.2 * self:get("Power") * 2
		end
	end,
	onDisable = function()
		if isMinecraft() then
			return
		end
		local hum = humanoid()
		if not hum then
			return
		end
		if hum.UseJumpPower then
			hum.JumpPower = 50
		else
			hum.JumpHeight = 7.2
		end
	end,
})

Module.new({
	name = "InfiniteJump",
	category = "Movement",
	desc = "Jump again midair, as often as you like.",
	onEnable = function(self)
		if isMinecraft() then
			return
		end
		self:bind(UserInputService.JumpRequest:Connect(function()
			local hum = humanoid()
			if hum then
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end))
	end,
	onTick = function(self)
		if not isMinecraft() then
			return
		end
		local player = Bridge.player()
		if not player or player.capabilities.isFlying then
			return
		end
		if keyDown(Enum.KeyCode.Space) and not player.onGround and player.motionY < 0.1 then
			player.motionY = 0.42
		end
	end,
})

Module.new({
	name = "NoClip",
	category = "Movement",
	desc = "Disables collision. The server may still pull you back.",
	keybind = Enum.KeyCode.N,
	onEnable = function(self)
		if isMinecraft() then
			if not Bridge.player() then
				error("no minecraft player yet")
			end
			Bridge.setMoveHook("NoClip", {
				pre = function(player)
					player.noClip = true
				end,
				post = function(player)
					player.noClip = false
				end,
			})
			return
		end
		self.restore = {}
		self:bind(RunService.Stepped:Connect(function()
			local character = LocalPlayer.Character
			if not character then
				return
			end
			for _, part in ipairs(character:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					if self.restore[part] == nil then
						self.restore[part] = true
					end
					part.CanCollide = false
				end
			end
		end))
	end,
	onTick = function()
		if isMinecraft() then
			Bridge.refreshMoveHook()
		end
	end,
	onDisable = function(self)
		if isMinecraft() then
			Bridge.setMoveHook("NoClip", nil)
			local player = Bridge.player()
			if player then
				player.noClip = false
			end
			return
		end
		for part in pairs(self.restore or {}) do
			if part.Parent then
				part.CanCollide = true
			end
		end
		self.restore = {}
	end,
})

Module.new({
	name = "Spider",
	category = "Movement",
	desc = "Climb straight up any wall you push against.",
	onTick = function(self)
		if isMinecraft() then
			local player = Bridge.player()
			if not player then
				return
			end
			if player.isCollidedHorizontally and (player.moveForward ~= 0 or player.moveStrafing ~= 0) then
				player.motionY = 0.2
			end
			return
		end
		local root = rootPart()
		if not root then
			return
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { LocalPlayer.Character }
		for _, direction in ipairs({
			root.CFrame.LookVector,
			-root.CFrame.LookVector,
			root.CFrame.RightVector,
			-root.CFrame.RightVector,
		}) do
			if workspace:Raycast(root.Position, direction * 3, params) then
				setVelocity(root, Vector3.new(0, 24, 0))
				return
			end
		end
	end,
})

Module.new({
	name = "Step",
	category = "Movement",
	desc = "Walk up tall blocks without jumping.",
	settings = {
		{ kind = "slider", name = "Height", default = 1.2, min = 0.6, max = 3, step = 0.1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		local player = Bridge.player()
		if not player then
			error("no minecraft player yet")
		end
		self.savedStep = player.stepHeight
	end,
	onTick = function(self)
		local player = Bridge.player()
		if player then
			player.stepHeight = self:get("Height")
		end
	end,
	onDisable = function(self)
		local player = Bridge.player()
		if player then
			player.stepHeight = self.savedStep or 0.6
		end
	end,
})

Module.new({
	name = "Jesus",
	category = "Movement",
	desc = "Walk on water and lava. Hold sneak to sink.",
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function()
		local player = Bridge.player()
		local world = Bridge.world()
		if not player or not world or keyDown(Enum.KeyCode.LeftShift) or player.capabilities.isFlying then
			return
		end
		local bx = math.floor(player.posX)
		local bz = math.floor(player.posZ)
		local function liquid(y)
			local id = Bridge.module("Game.block.Block").getIdFromBlock(world:getBlock(bx, y, bz))
			return id >= 8 and id <= 11
		end
		if player.inWater or player:isInLava() then
			if player.motionY < 0.11 then
				player.motionY = 0.11
			end
			return
		end
		local below = math.floor(player.posY - 0.02)
		if liquid(below) and not liquid(below + 1) and player.posY - below <= 1.12 and player.motionY <= 0 then
			player.motionY = 0
			player.fallDistance = 0
			player.onGround = true
			if player.posY < below + 1 then
				player:setPosition(player.posX, below + 1, player.posZ)
			end
		end
	end,
})

Module.new({
	name = "Timer",
	category = "Movement",
	desc = "Speeds up or slows down the whole client tick rate.",
	settings = {
		{ kind = "slider", name = "Speed", default = 1.5, min = 0.1, max = 3, step = 0.05 },
	},
	onEnable = function(self)
		local instance = Bridge.mc()
		if not instance or not instance.timer then
			error("minecraft only")
		end
		self.saved = instance.timer.timerSpeed
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		if instance and instance.timer then
			instance.timer.timerSpeed = self:get("Speed")
		end
	end,
	onDisable = function(self)
		local instance = Bridge.mc()
		if instance and instance.timer then
			instance.timer.timerSpeed = 1
		end
	end,
})

Module.new({
	name = "SafeWalk",
	category = "Movement",
	desc = "Stops you from walking off edges, like sneaking without slowing down.",
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
		local always = function()
			return true
		end
		Bridge.setMoveHook("SafeWalk", {
			pre = function(player)
				if player.onGround and (player.motionY or 0) <= 0 and not player.capabilities.isFlying then
					player.isSneaking = always
				end
			end,
			post = function(player)
				if rawget(player, "isSneaking") == always then
					player.isSneaking = nil
				end
			end,
		})
	end,
	onTick = function()
		Bridge.refreshMoveHook()
	end,
	onDisable = function()
		Bridge.setMoveHook("SafeWalk", nil)
		local player = Bridge.player()
		if player and rawget(player, "isSneaking") then
			player.isSneaking = nil
		end
	end,
})

Module.new({
	name = "AntiVoid",
	category = "Movement",
	desc = "Pulls you back to the last safe block when you fall with nothing but void below.",
	settings = {
		{ kind = "slider", name = "Fall Distance", default = 4, min = 2, max = 8, step = 0.5 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.safe = nil
		self.rescues = 0
	end,
	onTick = function(self)
		local player = Bridge.player()
		local world = Bridge.world()
		if not player or not world or player.capabilities.isFlying then
			return
		end
		local bx = math.floor(player.posX)
		local bz = math.floor(player.posZ)
		if player.onGround then
			if not world:isAirBlock(bx, math.floor(player.posY - 0.5), bz) then
				self.safe = { player.posX, player.posY, player.posZ }
			end
			return
		end
		if not self.safe or (player.motionY or 0) >= 0 or (player.fallDistance or 0) < self:get("Fall Distance") then
			return
		end
		for y = math.floor(player.posY), 0, -1 do
			if not world:isAirBlock(bx, y, bz) then
				return
			end
		end
		local safe = self.safe
		self.safe = nil
		self.rescues = self.rescues + 1
		Bridge.run(function()
			player:setPosition(safe[1], safe[2], safe[3])
			player.motionX = 0
			player.motionY = 0
			player.motionZ = 0
			player.fallDistance = 0
		end)
		Library:notify("AntiVoid caught you", 2)
	end,
})

Module.new({
	name = "NoFall",
	category = "Movement",
	desc = "Stops fall damage. Spoof marks every movement packet as on the ground while you fall (also covers flying down in survival). Packet sends Wurst's extra on-ground packet each tick.",
	settings = {
		{ kind = "dropdown", name = "Mode", default = "Spoof", options = { "Spoof", "Packet" } },
		{ kind = "slider", name = "Min Fall", default = 1.5, min = 0, max = 3, step = 0.1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		local module = self
		Bridge.setSendHook("NoFall", function(packet, name)
			if module:get("Mode") ~= "Spoof" then
				return
			end
			if name ~= "C03PacketPlayer" and name ~= "C04PacketPlayerPosition" and name ~= "C05PacketPlayerLook" and name ~= "C06PacketPlayerPosLook" then
				return
			end
			local player = Bridge.player()
			if not player or module:paused(player) then
				module.lastY = nil
				return
			end
			local y = packet.y
			local descending = false
			if (name == "C04PacketPlayerPosition" or name == "C06PacketPlayerPosLook") and type(y) == "number" and y > -900 then
				descending = module.lastY ~= nil and y < module.lastY - 0.01
				module.lastY = y
			end
			local flying = player.capabilities and player.capabilities.isFlying
			if (player.fallDistance or 0) > module:get("Min Fall") or (flying and descending) then
				packet.onGround = true
			end
		end)
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player or not Bridge.newTick(self) then
			return
		end
		Bridge.refreshSendHook()
		if self:get("Mode") == "Packet" and not self:paused(player) and (player.fallDistance or 0) > self:get("Min Fall") then
			Bridge.run(function()
				local packets = Bridge.module("Game.network.play.client.C03PacketPlayer")
				player.sendQueue:addToSendQueue(packets.new(true))
			end)
		end
	end,
	onDisable = function(self)
		Bridge.setSendHook("NoFall", nil)
		self.lastY = nil
	end,
})

function modulesByName.NoFall:paused(player)
	local caps = player.capabilities
	if caps and caps.disableDamage then
		return true
	end
	if player:isInWater() then
		return true
	end
	return false
end

Module.new({
	name = "Glide",
	category = "Movement",
	desc = "Fall slowly, like a feather.",
	settings = {
		{ kind = "slider", name = "Fall Speed", default = 0.125, min = 0.01, max = 0.25, step = 0.005 },
	},
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player or player.onGround or player.inWater or player.capabilities.isFlying then
			return
		end
		if player.motionY < -self:get("Fall Speed") then
			player.motionY = -self:get("Fall Speed")
			player.fallDistance = 0
		end
	end,
})

Module.new({
	name = "AutoWalk",
	category = "Movement",
	desc = "Holds the forward key for you.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.input = overrideInput(Bridge.player(), function(input)
			input.moveForward = 1
		end)
	end,
	onTick = function(self)
		local player = Bridge.player()
		if player and inputStale(player, self.input) then
			releaseInput(self.input)
			self.input = overrideInput(player, function(input)
				input.moveForward = 1
			end)
		end
	end,
	onDisable = function(self)
		releaseInput(self.input)
		self.input = nil
	end,
})

Module.new({
	name = "Parkour",
	category = "Movement",
	desc = "Jumps automatically at the edge of a block.",
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function()
		local player = Bridge.player()
		local world = Bridge.world()
		if not player or not world or not player.onGround or player:isSneaking() then
			return
		end
		if (player.moveForward or 0) == 0 and (player.moveStrafing or 0) == 0 then
			return
		end
		local ahead = math.max(math.sqrt(player.motionX ^ 2 + player.motionZ ^ 2), 0.05) * 3
		local speed = math.sqrt(player.motionX ^ 2 + player.motionZ ^ 2)
		if speed < 0.01 then
			return
		end
		local nx = player.posX + player.motionX / speed * ahead
		local nz = player.posZ + player.motionZ / speed * ahead
		if world:isAirBlock(math.floor(nx), math.floor(player.posY - 0.5), math.floor(nz)) then
			player:jump()
		end
	end,
})

Module.new({
	name = "BunnyHop",
	category = "Movement",
	desc = "Jumps automatically whenever you move on the ground.",
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function()
		local player = Bridge.player()
		if not player or not player.onGround or player.inWater or player:isSneaking() then
			return
		end
		if (player.moveForward or 0) ~= 0 or (player.moveStrafing or 0) ~= 0 then
			player:jump()
		end
	end,
})

Module.new({
	name = "FastLadder",
	category = "Movement",
	desc = "Climb ladders and vines much faster.",
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function()
		local player = Bridge.player()
		if player and player:isOnLadder() and player.isCollidedHorizontally and ((player.moveForward or 0) ~= 0 or (player.moveStrafing or 0) ~= 0) then
			player.motionY = 0.2872
		end
	end,
})

Module.new({
	name = "NoWeb",
	category = "Movement",
	desc = "Cobwebs no longer slow you down.",
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
		Bridge.setMoveHook("NoWeb", {
			pre = function(player)
				player.isInWeb = false
			end,
		})
	end,
	onTick = function()
		Bridge.refreshMoveHook()
	end,
	onDisable = function()
		Bridge.setMoveHook("NoWeb", nil)
	end,
})

Module.new({
	name = "NoSlowdown",
	category = "Movement",
	desc = "Eating, drinking and blocking no longer slow you down.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self:onTick()
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player or rawget(player, "onLivingUpdate") then
			return
		end
		local original = player.onLivingUpdate
		local never = function()
			return false
		end
		player.onLivingUpdate = function(entity, ...)
			entity.isUsingItem = never
			local results = { pcall(original, entity, ...) }
			entity.isUsingItem = nil
			if not results[1] then
				error(results[2])
			end
			return unpack(results, 2)
		end
		self.player = player
	end,
	onDisable = function(self)
		if self.player then
			self.player.onLivingUpdate = nil
			self.player.isUsingItem = nil
			self.player = nil
		end
	end,
})

Module.new({
	name = "AntiWaterPush",
	category = "Movement",
	desc = "Flowing water no longer pushes you around.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self:onTick()
	end,
	onTick = function(self)
		local player = Bridge.player()
		if player and not rawget(player, "isPushedByWater") then
			player.isPushedByWater = function()
				return false
			end
			self.player = player
		end
	end,
	onDisable = function(self)
		if self.player then
			self.player.isPushedByWater = nil
			self.player = nil
		end
	end,
})

Module.new({
	name = "InvWalk",
	category = "Movement",
	desc = "Lets you keep walking with WASD while your inventory or a chest is open.",
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		if not instance or not player then
			return
		end
		local guiScreen = instance.currentScreen
		local meta = guiScreen and getmetatable(guiScreen)
		local name = meta and rawget(meta, "__name") or ""
		local container = string.find(name, "^GuiContainer") or name == "GuiInventory" or name == "GuiChest" or name == "GuiCrafting" or name == "GuiFurnace"
		if container then
			if inputStale(player, self.input) then
				self.input = overrideInput(player, function(input)
					local forward, strafe = 0, 0
					if keyDown(Enum.KeyCode.W) then
						forward = forward + 1
					end
					if keyDown(Enum.KeyCode.S) then
						forward = forward - 1
					end
					if keyDown(Enum.KeyCode.A) then
						strafe = strafe + 1
					end
					if keyDown(Enum.KeyCode.D) then
						strafe = strafe - 1
					end
					input.moveForward = forward
					input.moveStrafe = strafe
					input.jump = keyDown(Enum.KeyCode.Space)
				end)
			end
		elseif self.input then
			releaseInput(self.input)
			self.input = nil
		end
	end,
	onDisable = function(self)
		releaseInput(self.input)
		self.input = nil
	end,
})

Module.new({
	name = "LongJump",
	category = "Movement",
	desc = "Every jump carries you much further forward.",
	settings = {
		{ kind = "slider", name = "Boost", default = 2.2, min = 1.2, max = 4, step = 0.1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.jumps = 0
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player or player.capabilities.isFlying then
			return
		end
		if player.onGround then
			self.boosted = false
			return
		end
		if not self.boosted and player.motionY > 0.3 then
			self.boosted = true
			local speed = math.sqrt(player.motionX ^ 2 + player.motionZ ^ 2)
			if speed > 0.05 then
				local boost = self:get("Boost")
				player.motionX = player.motionX * boost
				player.motionZ = player.motionZ * boost
				self.jumps = self.jumps + 1
			end
		end
	end,
})

Module.new({
	name = "Dolphin",
	category = "Movement",
	desc = "Swims up to the surface automatically, like a dolphin.",
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function()
		local player = Bridge.player()
		if player and (player.inWater or player:isInLava()) and not keyDown(Enum.KeyCode.LeftShift) then
			player.motionY = player.motionY + 0.04
		end
	end,
})

Module.new({
	name = "Sneak",
	category = "Movement",
	desc = "Makes the server see you sneaking all the time, without slowing you down.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self:onTick()
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player then
			return
		end
		if self.player ~= player or not rawget(player, "isSneaking") then
			self.player = player
			self.always = self.always or function()
				return true
			end
			if not rawget(player, "isSneaking") then
				player.isSneaking = self.always
			end
		end
	end,
	onDisable = function(self)
		if self.player and rawget(self.player, "isSneaking") == self.always then
			self.player.isSneaking = nil
		end
		self.player = nil
	end,
})

Module.new({
	name = "JetPack",
	category = "Movement",
	desc = "Hold space in the air to keep flying upward like a jetpack.",
	settings = {
		{ kind = "slider", name = "Power", default = 0.32, min = 0.1, max = 0.8, step = 0.02 },
	},
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function(self)
		local player = Bridge.player()
		if player and not player.onGround and keyDown(Enum.KeyCode.Space) and not player.capabilities.isFlying then
			player.motionY = math.max(player.motionY, self:get("Power"))
			player.fallDistance = 0
		end
	end,
})

Module.new({
	name = "AntiCactus",
	category = "Movement",
	desc = "Treats cactus as a full block so you never touch it and never take cactus damage.",
	onEnable = function(self)
		local blockModule = Bridge.module("Game.block.Block")
		local box = Bridge.module("Game.util.AxisAlignedBB")
		local cactus = blockModule and blockModule.getBlockById and blockModule.getBlockById(81)
		if not cactus or not box then
			error("minecraft only")
		end
		self.cactus = cactus
		cactus.getCollisionBoundingBox = function(_, _, x, y, z)
			return box.new(x, y, z, x + 1, y + 1, z + 1)
		end
	end,
	onDisable = function(self)
		if self.cactus then
			self.cactus.getCollisionBoundingBox = nil
			self.cactus = nil
		end
	end,
})

Module.new({
	name = "AntiEntityPush",
	category = "Movement",
	desc = "Other players and mobs can no longer push you around.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self:onTick()
	end,
	onTick = function(self)
		local player = Bridge.player()
		if player and not rawget(player, "applyEntityCollision") then
			player.applyEntityCollision = function() end
			player.addVelocity = function() end
			self.player = player
		end
	end,
	onDisable = function(self)
		if self.player then
			self.player.applyEntityCollision = nil
			self.player.addVelocity = nil
			self.player = nil
		end
	end,
})

Module.new({
	name = "BoatFly",
	category = "Movement",
	desc = "Fly with a boat: space to rise, sprint key to sink.",
	settings = {
		{ kind = "slider", name = "Speed", default = 1, min = 0.2, max = 3, step = 0.1 },
	},
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function(self)
		local player = Bridge.player()
		local boat = player and player.ridingEntity
		if not boat then
			return
		end
		local vertical = 0.04
		if keyDown(Enum.KeyCode.Space) then
			vertical = 0.3
		elseif keyDown(Enum.KeyCode.LeftControl) then
			vertical = -0.3
		end
		boat.motionY = vertical
		local forward = player.moveForward or 0
		if forward ~= 0 then
			local yaw = math.rad(player.rotationYaw)
			local speed = self:get("Speed") * forward
			boat.motionX = -math.sin(yaw) * speed
			boat.motionZ = math.cos(yaw) * speed
		end
	end,
})

Module.new({
	name = "Fish",
	category = "Movement",
	desc = "Stops you sinking in water, so you float in place like a fish.",
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function()
		local player = Bridge.player()
		if player and player.inWater and not keyDown(Enum.KeyCode.Space) and not keyDown(Enum.KeyCode.LeftShift) and player.motionY < 0 then
			player.motionY = 0
		end
	end,
})

Module.new({
	name = "AutoJump",
	category = "Movement",
	desc = "Jumps for you whenever you walk on the ground.",
	onEnable = function(self)
		local player = Bridge.player()
		if not player then
			error("minecraft only")
		end
		self.input = overrideInput(player, function(input)
			local current = Bridge.player()
			if current and current.onGround and not input.sneak and (input.moveForward ~= 0 or input.moveStrafe ~= 0) then
				input.jump = true
			end
		end)
	end,
	onTick = function(self)
		local player = Bridge.player()
		if player and inputStale(player, self.input) then
			releaseInput(self.input)
			self.input = overrideInput(player, function(input)
				local current = Bridge.player()
				if current and current.onGround and not input.sneak and (input.moveForward ~= 0 or input.moveStrafe ~= 0) then
					input.jump = true
				end
			end)
		end
	end,
	onDisable = function(self)
		releaseInput(self.input)
		self.input = nil
	end,
})

Module.new({
	name = "NoJumpDelay",
	category = "Movement",
	desc = "Removes the short wait between jumps when you hold the jump key.",
	onTick = function()
		local player = Bridge.player()
		if player and (player.jumpTicks or 0) > 0 then
			player.jumpTicks = 0
		end
	end,
})

Module.new({
	name = "AirJump",
	category = "Movement",
	desc = "Lets you jump again in mid-air every time you press jump.",
	onEnable = function(self)
		local player = Bridge.player()
		if not player then
			error("minecraft only")
		end
		self.wasJump = true
	end,
	onTick = function(self)
		local player = Bridge.player()
		local input = player and player.movementInput
		if not input or not Bridge.newTick(self) then
			return
		end
		local jump = input.jump == true
		if jump and not self.wasJump and not player.onGround and not player:isInWater() then
			Bridge.run(function()
				player.motionY = 0.42
				player.fallDistance = 0
			end)
		end
		self.wasJump = jump
	end,
})

Module.new({
	name = "ReverseStep",
	category = "Movement",
	desc = "Pulls you straight down when you walk off a ledge of one or two blocks, instead of floating.",
	settings = {
		{ kind = "slider", name = "Height", default = 2, min = 1, max = 4, step = 0.5 },
	},
	onTick = function(self)
		local player = Bridge.player()
		local world = Bridge.world()
		if not player or not world or not Bridge.newTick(self) then
			return
		end
		local input = player.movementInput
		if input and input.jump then
			self.jumped = true
		end
		if player.onGround then
			self.jumped = false
		elseif self.wasGround and not self.jumped and (player.motionY or 0) <= 0 and not player:isInWater() then
			local x, z = math.floor(player.posX), math.floor(player.posZ)
			for dy = 1, math.ceil(self:get("Height")) do
				local id = blockIdAt(world, x, math.floor(player.posY - dy), z)
				if id ~= 0 and not isLiquidAt(world, x, math.floor(player.posY - dy), z) then
					Bridge.run(function()
						player.motionY = -1
					end)
					break
				end
			end
		end
		self.wasGround = player.onGround
	end,
})

Module.new({
	name = "IceSpeed",
	category = "Movement",
	desc = "Makes ice and packed ice much less slippery, so you can run on them at normal speed.",
	onEnable = function(self)
		local blocks = Bridge.module("Game.block.Block")
		if not blocks then
			error("minecraft only")
		end
		self.saved = {}
		for _, id in ipairs({ 79, 174 }) do
			local ok, block = pcall(blocks.getBlockById, id)
			if ok and block then
				self.saved[block] = block.slipperiness
				block.slipperiness = 0.6
			end
		end
	end,
	onDisable = function(self)
		for block, value in pairs(self.saved or {}) do
			block.slipperiness = value
		end
		self.saved = {}
	end,
})

Module.new({
	name = "AutoMLG",
	category = "Movement",
	desc = "Places a water bucket under you right before you land from a big fall, then picks the water back up.",
	settings = {
		{ kind = "slider", name = "Min Fall", default = 5, min = 3, max = 20, step = 1 },
	},
	onEnable = function(self)
		if not Bridge.mc() then
			error("minecraft only")
		end
		self.state = nil
	end,
	onTick = function(self)
		if not Bridge.newTick(self) then
			return
		end
		local instance = Bridge.mc()
		local player = Bridge.player()
		local world = Bridge.world()
		if not instance or not player or not world then
			return
		end
		if self.state == "pickup" then
			self.timer = self.timer - 1
			if self.timer <= 0 then
				local slot = findHotbar(player, function(stack)
					return itemId(stack) == 325
				end)
				local saved = self.saved
				self.state = nil
				Bridge.run(function()
					if slot then
						player.inventory.currentItem = slot
						player.rotationPitch = 90
						Bridge.sendLook(player.rotationYaw, 90)
						instance.playerController:sendUseItem(player, world, player.inventory:getStackInSlot(slot))
					end
					if saved then
						player.inventory.currentItem = saved.slot
						player.rotationPitch = saved.pitch
					end
				end)
			end
			return
		end
		if (player.fallDistance or 0) < self:get("Min Fall") or (player.motionY or 0) > -0.4 or player:isInWater() then
			return
		end
		local x, z = math.floor(player.posX), math.floor(player.posZ)
		local ground
		for dy = 0, 4 do
			local y = math.floor(player.posY) - dy
			if not world:isAirBlock(x, y, z) then
				ground = y
				break
			end
		end
		if not ground or player.posY - (ground + 1) > 2.6 then
			return
		end
		local slot = findHotbar(player, function(stack)
			return itemId(stack) == 326
		end)
		if not slot then
			return
		end
		self.saved = { slot = player.inventory.currentItem, pitch = player.rotationPitch }
		self.state = "pickup"
		self.timer = 6
		Bridge.run(function()
			player.inventory.currentItem = slot
			player.rotationPitch = 90
			Bridge.sendLook(player.rotationYaw, 90)
			instance.playerController:sendUseItem(player, world, player.inventory:getStackInSlot(slot))
		end)
	end,
})

Module.new({
	name = "AutoSwim",
	category = "Movement",
	desc = "Swims for you: holds jump while you move in water so you stay at the surface and don't sink.",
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

function modulesByName.AutoSwim:hook(player)
	self.input = overrideInput(player, function(input)
		local current = Bridge.player()
		if current and current:isInWater() and not input.sneak and (input.moveForward ~= 0 or input.moveStrafe ~= 0) then
			input.jump = true
		end
	end)
end

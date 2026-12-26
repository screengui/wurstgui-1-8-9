Module.new({
	name = "Killaura",
	category = "Combat",
	desc = "Attacks entities around you. The server only accepts hits within 6 blocks of a visible target.",
	settings = {
		{ kind = "slider", name = "Range", default = 4.2, min = 2, max = 6, step = 0.1 },
		{ kind = "slider", name = "Delay ms", default = 500, min = 50, max = 1500, step = 50 },
		{ kind = "toggle", name = "Players", default = false },
		{ kind = "toggle", name = "Hostile", default = true },
		{ kind = "toggle", name = "Passive", default = false },
		{ kind = "toggle", name = "Through Walls", default = false },
		{ kind = "toggle", name = "Swing", default = true },
		{ kind = "slider", name = "Targets", default = 1, min = 1, max = 5, step = 1 },
		{ kind = "dropdown", name = "Rotation", default = "Silent", options = { "Off", "Silent", "Visible" } },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.nextAttack = 0
		self.hits = 0
	end,
	onTick = function(self)
		local now = os.clock()
		if now < self.nextAttack then
			return
		end
		local player = Bridge.player()
		local controller = Bridge.mc() and Bridge.mc().playerController
		if not player or not controller or player.isDead then
			return
		end
		local wantPlayers = self:get("Players")
		local wantHostile = self:get("Hostile")
		local wantPassive = self:get("Passive")
		local throughWalls = self:get("Through Walls")
		local targets = livingTargets(player, self:get("Range"), function(kind)
			if kind == "player" then
				return wantPlayers
			elseif kind == "hostile" then
				return wantHostile
			end
			return wantPassive
		end)
		local chosen = {}
		local limit = self:get("Targets")
		for _, entry in ipairs(targets) do
			local seen = true
			if not throughWalls then
				local ok, result = pcall(player.canEntityBeSeen, player, entry.entity)
				seen = ok and result
			end
			if seen or entry.distance <= 3 then
				table.insert(chosen, entry.entity)
				if #chosen >= limit then
					break
				end
			end
		end
		if #chosen == 0 then
			self.target = nil
			return
		end
		self.target = chosen[1]
		self.nextAttack = now + self:get("Delay ms") / 1000
		local swing = self:get("Swing")
		local rotation = self:get("Rotation")
		Bridge.run(function()
			for _, target in ipairs(chosen) do
				if rotation ~= "Off" then
					local dx = target.posX - player.posX
					local dz = target.posZ - player.posZ
					local dy = target.posY + (target.height or 1.8) * 0.6 - (player.posY + 1.62)
					local yaw = math.deg(math.atan2(dz, dx)) - 90
					local pitch = -math.deg(math.atan2(dy, math.sqrt(dx * dx + dz * dz)))
					if rotation == "Visible" then
						player.rotationYaw = yaw
						player.rotationPitch = pitch
					else
						local packets = Bridge.module("Game.network.play.client.C03PacketPlayer")
						if packets then
							player.sendQueue:addToSendQueue(packets.C05PacketPlayerLook.new(yaw, pitch, player.onGround))
						end
					end
				end
				controller:attackEntity(player, target)
				self.hits = self.hits + 1
				self.lastTarget = target
			end
			if swing then
				player:swingItem()
			end
		end)
	end,
})

Module.new({
	name = "Criticals",
	category = "Combat",
	desc = "Turns every melee hit into a critical hit with a tiny fake hop.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.crits = 0
		local module = self
		Bridge.setAttackHook("Criticals", {
			order = 2,
			pre = function(pc, player)
				if not player.onGround or player.inWater or player:isInLava() or player:isOnLadder() then
					return
				end
				local packets = Bridge.module("Game.network.play.client.C03PacketPlayer")
				local queue = player.sendQueue or pc.netClientHandler
				if packets and queue then
					local x, y, z = player.posX, player.posY, player.posZ
					queue:addToSendQueue(packets.C04PacketPlayerPosition.new(x, y + 0.0625, z, false))
					queue:addToSendQueue(packets.C04PacketPlayerPosition.new(x, y, z, false))
					queue:addToSendQueue(packets.C04PacketPlayerPosition.new(x, y + 0.000011, z, false))
					queue:addToSendQueue(packets.C04PacketPlayerPosition.new(x, y, z, false))
					module.crits = module.crits + 1
				end
			end,
		})
	end,
	onTick = function()
		Bridge.refreshAttackHook()
	end,
	onDisable = function()
		Bridge.setAttackHook("Criticals", nil)
	end,
})

Module.new({
	name = "Reach",
	category = "Combat",
	desc = "Hit entities from 6 blocks and reach blocks further. 6 is the server limit.",
	settings = {
		{ kind = "slider", name = "Block Range", default = 6, min = 4.5, max = 6, step = 0.1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self:onTick()
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local controller = instance and instance.playerController
		if not controller then
			return
		end
		if self.controller ~= controller then
			self.controller = controller
			local module = self
			controller.getBlockReachDistance = function()
				return module:get("Block Range")
			end
			controller.extendedReach = function()
				return true
			end
		end
	end,
	onDisable = function(self)
		if self.controller then
			self.controller.getBlockReachDistance = nil
			self.controller.extendedReach = nil
			self.controller = nil
		end
	end,
})

Module.new({
	name = "AntiKnockback",
	category = "Combat",
	desc = "Reduces knockback from hits and explosions.",
	settings = {
		{ kind = "slider", name = "Horizontal", default = 0, min = 0, max = 1, step = 0.05 },
		{ kind = "slider", name = "Vertical", default = 0, min = 0, max = 1, step = 0.05 },
	},
	onEnable = function(self)
		local instance = Bridge.mc()
		local handler = instance and instance:getNetHandler()
		if not handler then
			error("minecraft only")
		end
		self.handler = handler
		self.blocked = 0
		local module = self
		local velocityOriginal = getmetatable(handler).__index.handleEntityVelocity
		local explosionOriginal = getmetatable(handler).__index.handleExplosion
		handler.handleEntityVelocity = function(nh, packet)
			local player = Bridge.player()
			if player and packet:getEntityID() == player.entityId then
				module.blocked = module.blocked + 1
				local h = module:get("Horizontal")
				local v = module:get("Vertical")
				player:setVelocity(packet:getMotionX() / 8000 * h, packet:getMotionY() / 8000 * v, packet:getMotionZ() / 8000 * h)
				return
			end
			return velocityOriginal(nh, packet)
		end
		handler.handleExplosion = function(nh, packet)
			local player = Bridge.player()
			local before = player and { player.motionX, player.motionY, player.motionZ }
			local result = explosionOriginal(nh, packet)
			if player and before then
				local h = module:get("Horizontal")
				local v = module:get("Vertical")
				player.motionX = before[1] + (player.motionX - before[1]) * h
				player.motionY = before[2] + (player.motionY - before[2]) * v
				player.motionZ = before[3] + (player.motionZ - before[3]) * h
				module.blocked = module.blocked + 1
			end
			return result
		end
	end,
	onDisable = function(self)
		if self.handler then
			self.handler.handleEntityVelocity = nil
			self.handler.handleExplosion = nil
			self.handler = nil
		end
	end,
})

Module.new({
	name = "TriggerBot",
	category = "Combat",
	desc = "Attacks whatever entity your crosshair is on.",
	settings = {
		{ kind = "slider", name = "Delay ms", default = 500, min = 50, max = 1500, step = 50 },
		{ kind = "toggle", name = "Players", default = false },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.nextAttack = 0
	end,
	onTick = function(self)
		if os.clock() < self.nextAttack or Library.open then
			return
		end
		local instance = Bridge.mc()
		local hit = instance and instance.objectMouseOver
		local target = hit and hit.entityHit
		local player = Bridge.player()
		if not target or not player or not Bridge.isLiving(target) then
			return
		end
		if isPlayerEntity(target) and not self:get("Players") then
			return
		end
		self.nextAttack = os.clock() + self:get("Delay ms") / 1000
		Bridge.run(function()
			instance.playerController:attackEntity(player, target)
			player:swingItem()
		end)
	end,
})

Module.new({
	name = "FightBot",
	category = "Combat",
	desc = "Bot that walks to the nearest target and fights it.",
	settings = {
		{ kind = "slider", name = "Range", default = 24, min = 6, max = 64, step = 2 },
		{ kind = "slider", name = "Delay ms", default = 500, min = 100, max = 1500, step = 50 },
		{ kind = "toggle", name = "Players", default = false },
		{ kind = "toggle", name = "Hostile", default = true },
		{ kind = "toggle", name = "Passive", default = false },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		Pilot.start(self)
		self.nextAttack = 0
		self.hits = 0
	end,
	onTick = function(self)
		local player = Bridge.player()
		local instance = Bridge.mc()
		if not player or not instance or player.isDead then
			return
		end
		Pilot.ensure(self)
		local wantPlayers, wantHostile, wantPassive = self:get("Players"), self:get("Hostile"), self:get("Passive")
		local targets = livingTargets(player, self:get("Range"), function(kind)
			if kind == "player" then
				return wantPlayers
			elseif kind == "hostile" then
				return wantHostile
			end
			return wantPassive
		end)
		local entry = targets[1]
		self.target = entry and entry.entity
		if not entry then
			Pilot.idle(self)
			return
		end
		local target = entry.entity
		Pilot.go(self, player, target.posX, target.posY, target.posZ, 2.2)
		Pilot.face(player, target.posX, target.posY + (target.height or 1.8) * 0.6, target.posZ)
		if entry.distance <= 3.8 and os.clock() >= self.nextAttack then
			self.nextAttack = os.clock() + self:get("Delay ms") / 1000
			Bridge.run(function()
				instance.playerController:attackEntity(player, target)
				player:swingItem()
				self.hits = self.hits + 1
			end)
		end
	end,
	onDisable = function(self)
		Pilot.stop(self)
		self.target = nil
	end,
})

Module.new({
	name = "AutoSword",
	category = "Combat",
	desc = "Switches to your strongest weapon right before every hit.",
	settings = {
		{ kind = "toggle", name = "Switch Back", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.switches = 0
		local module = self
		Bridge.setAttackHook("AutoSword", {
			order = 1,
			pre = function(pc, player)
				local inventory = player.inventory
				local bestSlot, bestDamage = inventory.currentItem, -1
				for slot = 0, 8 do
					local stack = inventory:getStackInSlot(slot)
					local damage = 0
					if stack then
						local item = stack:getItem()
						damage = item.attackDamage or item.damageVsEntity or 0
					end
					if damage > bestDamage then
						bestSlot, bestDamage = slot, damage
					end
				end
				if bestSlot ~= inventory.currentItem and bestDamage > 0 then
					module.previous = module.previous or inventory.currentItem
					inventory.currentItem = bestSlot
					pc:syncCurrentPlayItem()
					module.switches = module.switches + 1
					module.lastAttack = os.clock()
				end
			end,
		})
	end,
	onTick = function(self)
		Bridge.refreshAttackHook()
		local player = Bridge.player()
		if player and self.previous and self:get("Switch Back") and os.clock() - (self.lastAttack or 0) > 1.5 then
			player.inventory.currentItem = self.previous
			self.previous = nil
		end
	end,
	onDisable = function(self)
		Bridge.setAttackHook("AutoSword", nil)
		local player = Bridge.player()
		if player and self.previous and self:get("Switch Back") then
			player.inventory.currentItem = self.previous
		end
		self.previous = nil
	end,
})

function bowCharge(player)
	local ok, duration = pcall(player.getItemInUseDuration, player)
	if not ok or not duration then
		return 0
	end
	local f = duration / 20
	f = (f * f + f * 2) / 3
	return math.min(f, 1)
end

function holdingBow(player)
	local stack = player.inventory:getCurrentItem()
	return stack and isInstance(stack, "Game.item.ItemBow")
end

Module.new({
	name = "BowAimbot",
	category = "Combat",
	desc = "Aims your bow at the nearest target while you draw it, with drop compensation.",
	settings = {
		{ kind = "slider", name = "Range", default = 48, min = 8, max = 96, step = 4 },
		{ kind = "toggle", name = "Players", default = false },
		{ kind = "toggle", name = "Mobs", default = true },
	},
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player or not player:isUsingItem() or not holdingBow(player) then
			self.target = nil
			return
		end
		local wantPlayers, wantMobs = self:get("Players"), self:get("Mobs")
		local targets = livingTargets(player, self:get("Range"), function(kind)
			if kind == "player" then
				return wantPlayers
			end
			return wantMobs
		end)
		local entry
		for _, candidate in ipairs(targets) do
			local ok, seen = pcall(player.canEntityBeSeen, player, candidate.entity)
			if ok and seen then
				entry = candidate
				break
			end
		end
		if not entry then
			self.target = nil
			return
		end
		local target = entry.entity
		self.target = target
		local velocity = math.max(bowCharge(player), 0.1) * 3
		local dx = target.posX + (target.posX - (target.prevPosX or target.posX)) * 4 - player.posX
		local dz = target.posZ + (target.posZ - (target.prevPosZ or target.posZ)) * 4 - player.posZ
		local dy = target.posY + (target.height or 1.8) / 2 - (player.posY + 1.62)
		local flat = math.sqrt(dx * dx + dz * dz)
		local g = 0.006
		local v2 = velocity * velocity
		local root = v2 * v2 - g * (g * flat * flat + 2 * dy * v2)
		player.rotationYaw = math.deg(math.atan2(dz, dx)) - 90
		if root >= 0 then
			player.rotationPitch = -math.deg(math.atan((v2 - math.sqrt(root)) / (g * flat)))
		else
			player.rotationPitch = -math.deg(math.atan2(dy, flat))
		end
	end,
})

Module.new({
	name = "HitBox",
	category = "Combat",
	desc = "Makes entities easier to aim at by growing their hitboxes for your crosshair.",
	settings = {
		{ kind = "slider", name = "Expand", default = 0.4, min = 0.1, max = 1.5, step = 0.05 },
		{ kind = "toggle", name = "Players", default = true },
		{ kind = "toggle", name = "Mobs", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.patched = setmetatable({}, { __mode = "k" })
	end,
	onTick = function(self)
		local player = Bridge.player()
		local entities = Bridge.entities()
		if not player or type(entities) ~= "table" then
			return
		end
		local module = self
		for _, entity in ipairs(entities) do
			if entity ~= player and Bridge.isLiving(entity) and not self.patched[entity] then
				local isPlayer = isPlayerEntity(entity)
				self.patched[entity] = true
				entity.getCollisionBorderSize = function()
					if not module.enabled then
						return 0.1
					end
					if isPlayer and not module:get("Players") or not isPlayer and not module:get("Mobs") then
						return 0.1
					end
					return 0.1 + module:get("Expand")
				end
			end
		end
	end,
	onDisable = function(self)
		for entity in pairs(self.patched or {}) do
			entity.getCollisionBorderSize = nil
		end
		self.patched = {}
	end,
})

function angleTo(player, target)
	local dx = target.posX - player.posX
	local dz = target.posZ - player.posZ
	local dy = target.posY + (target.height or 1.8) * 0.6 - (player.posY + 1.62)
	local yaw = math.deg(math.atan2(dz, dx)) - 90
	local pitch = -math.deg(math.atan2(dy, math.sqrt(dx * dx + dz * dz)))
	return yaw, pitch
end

function wrapAngle(a)
	a = a % 360
	if a > 180 then
		a = a - 360
	end
	return a
end

function turnToward(player, yaw, pitch, step)
	local dyaw = wrapAngle(yaw - player.rotationYaw)
	local dpitch = pitch - player.rotationPitch
	player.rotationYaw = player.rotationYaw + math.clamp(dyaw, -step, step)
	player.rotationPitch = math.clamp(player.rotationPitch + math.clamp(dpitch, -step, step), -90, 90)
	return math.abs(dyaw) + math.abs(dpitch)
end

function combatFilter(module)
	local wantPlayers = module:get("Players")
	local wantMobs = module:get("Mobs")
	return function(kind)
		if kind == "player" then
			return wantPlayers
		end
		return wantMobs and kind == "hostile" or (wantMobs and module.settingsByName["Passive"] and module:get("Passive"))
	end
end

Module.new({
	name = "AimAssist",
	category = "Combat",
	desc = "Gently turns your aim toward the nearest target inside your field of view.",
	settings = {
		{ kind = "slider", name = "Range", default = 4.5, min = 1, max = 8, step = 0.5 },
		{ kind = "slider", name = "Speed", default = 4, min = 1, max = 20, step = 1 },
		{ kind = "slider", name = "FOV", default = 120, min = 20, max = 360, step = 10 },
		{ kind = "toggle", name = "Players", default = true },
		{ kind = "toggle", name = "Mobs", default = true },
	},
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player or Library.open then
			return
		end
		local fov = self:get("FOV") / 2
		for _, entry in ipairs(livingTargets(player, self:get("Range"), combatFilter(self))) do
			local yaw, pitch = angleTo(player, entry.entity)
			if math.abs(wrapAngle(yaw - player.rotationYaw)) <= fov then
				turnToward(player, yaw, pitch, self:get("Speed"))
				self.target = entry.entity
				return
			end
		end
		self.target = nil
	end,
})

Module.new({
	name = "KillauraLegit",
	category = "Combat",
	desc = "Slower, smoother Killaura that turns your head like a real player before each hit.",
	settings = {
		{ kind = "slider", name = "Range", default = 4.25, min = 2, max = 4.5, step = 0.05 },
		{ kind = "slider", name = "CPS", default = 7, min = 1, max = 15, step = 1 },
		{ kind = "slider", name = "Turn Speed", default = 12, min = 2, max = 45, step = 1 },
		{ kind = "toggle", name = "Players", default = false },
		{ kind = "toggle", name = "Mobs", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.next = 0
		self.hits = 0
	end,
	onTick = function(self)
		local player = Bridge.player()
		local instance = Bridge.mc()
		if not player or not instance or Library.open then
			return
		end
		local targets = livingTargets(player, self:get("Range"), combatFilter(self))
		local entry = targets[1]
		if not entry then
			return
		end
		local ok, seen = pcall(player.canEntityBeSeen, player, entry.entity)
		if not ok or not seen then
			return
		end
		local yaw, pitch = angleTo(player, entry.entity)
		local aimError = turnToward(player, yaw, pitch, self:get("Turn Speed"))
		if aimError < 20 and os.clock() >= self.next then
			self.next = os.clock() + 1 / self:get("CPS")
			local target = entry.entity
			Bridge.run(function()
				player:swingItem()
				instance.playerController:attackEntity(player, target)
				self.hits = self.hits + 1
			end)
		end
	end,
})

Module.new({
	name = "ClickAura",
	category = "Combat",
	desc = "Every left click hits the nearest target in range, even if you miss.",
	settings = {
		{ kind = "slider", name = "Range", default = 4.5, min = 2, max = 6, step = 0.5 },
		{ kind = "toggle", name = "Players", default = false },
		{ kind = "toggle", name = "Mobs", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.hits = 0
		self.down = false
	end,
	onTick = function(self)
		local player = Bridge.player()
		local instance = Bridge.mc()
		if not player or not instance or Library.open or instance.currentScreen ~= nil then
			return
		end
		local down = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
		if down and not self.down then
			local entry = livingTargets(player, self:get("Range"), combatFilter(self))[1]
			if entry then
				local target = entry.entity
				local yaw, pitch = angleTo(player, target)
				Bridge.run(function()
					Bridge.sendLook(yaw, pitch)
					instance.playerController:attackEntity(player, target)
					self.hits = self.hits + 1
				end)
			end
		end
		self.down = down
	end,
})

Module.new({
	name = "Protect",
	category = "Combat",
	desc = "Bot that follows the nearest player and fights any hostile mob that gets near them.",
	settings = {
		{ kind = "slider", name = "Distance", default = 3, min = 1, max = 8, step = 0.5 },
		{ kind = "slider", name = "Guard Range", default = 8, min = 3, max = 16, step = 1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		Pilot.start(self)
		self.next = 0
		self.hits = 0
	end,
	onTick = function(self)
		local player = Bridge.player()
		local instance = Bridge.mc()
		if not player or not instance then
			return
		end
		Pilot.ensure(self)
		local friends = livingTargets(player, 64, function(kind)
			return kind == "player"
		end)
		local friend = friends[1] and friends[1].entity
		self.friend = friend
		if not friend then
			Pilot.idle(self)
			return
		end
		local threats = livingTargets(friend, self:get("Guard Range"), function(kind)
			return kind == "hostile"
		end)
		local threat = threats[1] and threats[1].entity
		if threat and threat ~= player then
			local distance = Bridge.distance(player, threat)
			Pilot.go(self, player, threat.posX, threat.posY, threat.posZ, 2.5)
			if distance < 3.8 and os.clock() >= self.next then
				self.next = os.clock() + 0.5
				local yaw, pitch = angleTo(player, threat)
				player.rotationYaw, player.rotationPitch = yaw, pitch
				Bridge.run(function()
					player:swingItem()
					instance.playerController:attackEntity(player, threat)
					self.hits = self.hits + 1
				end)
			end
			return
		end
		Pilot.go(self, player, friend.posX, friend.posY, friend.posZ, self:get("Distance"))
	end,
	onDisable = function(self)
		Pilot.stop(self)
	end,
})

Module.new({
	name = "Throw",
	category = "Combat",
	desc = "Throws several snowballs, eggs, pearls or potions with one right click.",
	settings = {
		{ kind = "slider", name = "Amount", default = 4, min = 2, max = 16, step = 1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.down = false
		self.thrown = 0
	end,
	onTick = function(self)
		local player = Bridge.player()
		local instance = Bridge.mc()
		if not player or not instance or Library.open or instance.currentScreen ~= nil then
			return
		end
		local down = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		if down and not self.down then
			local stack = player.inventory:getCurrentItem()
			local id = stack and itemId(stack)
			if id == 332 or id == 344 or id == 368 or id == 373 or id == 384 then
				local extra = self:get("Amount") - 1
				Bridge.run(function()
					for _ = 1, extra do
						local current = player.inventory:getCurrentItem()
						if not current then
							break
						end
						instance.playerController:sendUseItem(player, instance.theWorld, current)
						self.thrown = self.thrown + 1
					end
				end)
			end
		end
		self.down = down
	end,
})

Module.new({
	name = "Teams",
	category = "Combat",
	desc = "Combat modules leave your teammates alone (same scoreboard team or same name colour).",
	settings = {
		{ kind = "toggle", name = "Name Colour", default = true },
	},
})

Module.new({
	name = "AutoClicker",
	category = "Combat",
	desc = "Keeps left clicking at a set speed while you hold the mouse button.",
	settings = {
		{ kind = "slider", name = "CPS", default = 10, min = 1, max = 20, step = 1 },
		{ kind = "toggle", name = "Jitter", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.next = 0
		self.clicks = 0
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		if not instance or Library.open or instance.currentScreen ~= nil then
			return
		end
		if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or os.clock() < self.next then
			return
		end
		local delay = 1 / self:get("CPS")
		if self:get("Jitter") then
			delay = delay * (0.8 + math.random() * 0.4)
		end
		self.next = os.clock() + delay
		Bridge.run(function()
			instance.leftClickCounter = 0
			instance:clickMouse()
			self.clicks = self.clicks + 1
		end)
	end,
})

Module.new({
	name = "AntiBot",
	category = "Combat",
	desc = "Stops combat modules from targeting fake players that are not on the tab list.",
	settings = {
		{ kind = "toggle", name = "Invisible", default = true },
	},
})

Module.new({
	name = "KeepSprint",
	category = "Combat",
	desc = "Keeps your sprint and speed when you hit something, instead of slowing down.",
	onEnable = function(self)
		if not Bridge.mc() then
			error("minecraft only")
		end
		local saved = {}
		Bridge.setAttackHook("KeepSprint", {
			order = 90,
			pre = function(_, player)
				saved.sprinting = player:isSprinting()
				saved.mx, saved.mz = player.motionX, player.motionZ
			end,
			post = function(_, player)
				if saved.sprinting then
					player.motionX, player.motionZ = saved.mx, saved.mz
					player:setSprinting(true)
				end
			end,
		})
	end,
	onDisable = function()
		Bridge.setAttackHook("KeepSprint", nil)
	end,
})

Module.new({
	name = "MidClickFriends",
	category = "Combat",
	desc = "Middle-click a player to add or remove them as a friend. Combat modules leave friends alone.",
	settings = {
		{ kind = "toggle", name = "Attack Friends", default = false },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		loadFriends()
		local count = 0
		for _ in pairs(FRIENDS) do
			count = count + 1
		end
		self.connection = UserInputService.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton3 then
				return
			end
			local instance = Bridge.mc()
			if not instance or instance.currentScreen ~= nil then
				return
			end
			local over = instance.objectMouseOver
			local entity = over and over.entityHit
			if not entity or not isPlayerEntity(entity) then
				return
			end
			local name = playerName(entity)
			if not name then
				return
			end
			if FRIENDS[string.lower(name)] then
				FRIENDS[string.lower(name)] = nil
				wurstChat("\194\167c" .. name .. " \194\1677removed from friends")
			else
				FRIENDS[string.lower(name)] = name
				wurstChat("\194\167a" .. name .. " \194\1677added to friends")
			end
			saveFriends()
		end)
		self.count = count
	end,
	onDisable = function(self)
		if self.connection then
			self.connection:Disconnect()
			self.connection = nil
		end
	end,
})

Module.new({
	name = "AutoBlock",
	category = "Combat",
	desc = "Blocks with your sword while Killaura has a target, like the 1.8 block-hit.",
	onEnable = function()
		if not Bridge.mc() then
			error("minecraft only")
		end
	end,
	onTick = function(self)
		local aura = modulesByName["Killaura"]
		local player = Bridge.player()
		local stack = player and player:getHeldItem()
		local multi = modulesByName["MultiAura"]
		local target = (aura and aura.enabled and aura.target) or (multi and multi.enabled and multi.target)
		local want = target ~= nil and stack ~= nil and isInstance(stack, "Game.item.ItemSword")
		if want ~= self.blocking then
			self.blocking = want
			holdUse(want)
		end
	end,
	onDisable = function(self)
		if self.blocking then
			holdUse(false)
		end
		self.blocking = nil
	end,
})

Module.new({
	name = "MultiAura",
	category = "Combat",
	desc = "Like Killaura but hits every target in range at once (up to Targets).",
	settings = {
		{ kind = "slider", name = "Range", default = 4.2, min = 2, max = 6, step = 0.1 },
		{ kind = "slider", name = "Delay ms", default = 500, min = 50, max = 1500, step = 50 },
		{ kind = "toggle", name = "Players", default = false },
		{ kind = "toggle", name = "Hostile", default = true },
		{ kind = "toggle", name = "Passive", default = false },
		{ kind = "toggle", name = "Through Walls", default = false },
		{ kind = "toggle", name = "Swing", default = true },
		{ kind = "slider", name = "Targets", default = 5, min = 1, max = 10, step = 1 },
		{ kind = "dropdown", name = "Rotation", default = "Off", options = { "Off", "Silent", "Visible" } },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.nextAttack = 0
		self.hits = 0
	end,
	onTick = function(self)
		local now = os.clock()
		if now < self.nextAttack then
			return
		end
		local player = Bridge.player()
		local controller = Bridge.mc() and Bridge.mc().playerController
		if not player or not controller or player.isDead then
			return
		end
		local wantPlayers = self:get("Players")
		local wantHostile = self:get("Hostile")
		local wantPassive = self:get("Passive")
		local throughWalls = self:get("Through Walls")
		local targets = livingTargets(player, self:get("Range"), function(kind)
			if kind == "player" then
				return wantPlayers
			elseif kind == "hostile" then
				return wantHostile
			end
			return wantPassive
		end)
		local chosen = {}
		local limit = self:get("Targets")
		for _, entry in ipairs(targets) do
			local seen = true
			if not throughWalls then
				local ok, result = pcall(player.canEntityBeSeen, player, entry.entity)
				seen = ok and result
			end
			if seen or entry.distance <= 3 then
				table.insert(chosen, entry.entity)
				if #chosen >= limit then
					break
				end
			end
		end
		if #chosen == 0 then
			self.target = nil
			return
		end
		self.target = chosen[1]
		self.nextAttack = now + self:get("Delay ms") / 1000
		local swing = self:get("Swing")
		local rotation = self:get("Rotation")
		Bridge.run(function()
			for _, target in ipairs(chosen) do
				if rotation ~= "Off" then
					local dx = target.posX - player.posX
					local dz = target.posZ - player.posZ
					local dy = target.posY + (target.height or 1.8) * 0.6 - (player.posY + 1.62)
					local yaw = math.deg(math.atan2(dz, dx)) - 90
					local pitch = -math.deg(math.atan2(dy, math.sqrt(dx * dx + dz * dz)))
					if rotation == "Visible" then
						player.rotationYaw = yaw
						player.rotationPitch = pitch
					else
						local packets = Bridge.module("Game.network.play.client.C03PacketPlayer")
						if packets then
							player.sendQueue:addToSendQueue(packets.C05PacketPlayerLook.new(yaw, pitch, player.onGround))
						end
					end
				end
				controller:attackEntity(player, target)
				self.hits = self.hits + 1
				self.lastTarget = target
			end
			if swing then
				player:swingItem()
			end
		end)
	end,
})

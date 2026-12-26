Module.new({
	name = "Nuker",
	category = "World",
	desc = "Breaks blocks around you at normal digging speed. Smash breaks only instant blocks, many per tick.",
	settings = {
		{ kind = "slider", name = "Range", default = 4.5, min = 1, max = 6, step = 0.5 },
		{ kind = "dropdown", name = "Mode", default = "Normal", options = { "Normal", "Flat", "Smash", "Legit" } },
		{ kind = "slider", name = "Smash per tick", default = 4, min = 1, max = 16, step = 1 },
	},
	onEnable = function(self)
		local instance = Bridge.mc()
		if not instance or not instance.playerController then
			error("minecraft only")
		end
		self.controller = instance.playerController
		self.controller.resetBlockRemoving = function() end
		self.broken = 0
		self.target = nil
	end,
	onTick = function(self)
		if not Bridge.newTick(self) then
			return
		end
		local instance = Bridge.mc()
		local player = Bridge.player()
		local world = Bridge.world()
		local facing = Bridge.module("Game.util.EnumFacing")
		if not instance or not player or not world or not facing then
			return
		end
		if instance.playerController ~= self.controller then
			self:onDisable()
			self:onEnable()
		end
		local range = self:get("Range")
		local mode = self:get("Mode")
		local eyeX, eyeY, eyeZ = player.posX, player.posY + 1.62, player.posZ
		local cx, cy, cz = math.floor(eyeX), math.floor(eyeY), math.floor(eyeZ)
		local reach = math.ceil(range)
		local candidates = {}
		for x = cx - reach, cx + reach do
			for y = math.max(cy - reach, 0), math.min(cy + reach, 255) do
				for z = cz - reach, cz + reach do
					local dist = (x + 0.5 - eyeX) ^ 2 + (y + 0.5 - eyeY) ^ 2 + (z + 0.5 - eyeZ) ^ 2
					if dist <= range * range and (mode ~= "Flat" or y >= math.floor(player.posY)) then
						if not world:isAirBlock(x, y, z) then
							local block = world:getBlock(x, y, z)
							local ok, hardness = pcall(block.getPlayerRelativeBlockHardness, block, player, world, x, y, z)
							local liquid = false
							pcall(function()
								liquid = block:getMaterial():isLiquid()
							end)
							local creative = false
							pcall(function()
								creative = instance.playerController:isInCreativeMode()
							end)
							if creative and blockIdAt(world, x, y, z) ~= 7 then
								ok, hardness = true, 1
							end
							if ok and hardness and hardness > 0 and not liquid then
								if mode ~= "Smash" or hardness >= 1 then
									table.insert(candidates, { x, y, z, dist })
								end
							end
						end
					end
				end
			end
		end
		table.sort(candidates, function(a, b)
			return a[4] < b[4]
		end)
		local controller = self.controller
		local module = self
		if mode == "Smash" then
			local count = math.min(#candidates, self:get("Smash per tick"))
			if count == 0 then
				return
			end
			Bridge.run(function()
				for index = 1, count do
					local entry = candidates[index]
					controller:clickBlock(entry[1], entry[2], entry[3], facing.UP)
					module.broken = module.broken + 1
				end
				player:swingItem()
			end)
			return
		end
		local target = self.target
		if target and (world:isAirBlock(target[1], target[2], target[3])) then
			self.broken = self.broken + 1
			target = nil
		end
		if target then
			local dist = (target[1] + 0.5 - eyeX) ^ 2 + (target[2] + 0.5 - eyeY) ^ 2 + (target[3] + 0.5 - eyeZ) ^ 2
			if dist > range * range then
				target = nil
			end
		end
		if not target then
			target = candidates[1]
		end
		self.target = target
		if not target then
			return
		end
		if mode == "Legit" then
			Pilot.face(player, target[1] + 0.5, target[2] + 0.5, target[3] + 0.5)
		end
		Bridge.run(function()
			if controller:onPlayerDamageBlock(target[1], target[2], target[3], facing.UP) then
				player:swingItem()
			end
		end)
	end,
	onDisable = function(self)
		local controller = self.controller
		if controller then
			controller.resetBlockRemoving = nil
			Bridge.run(function()
				controller:resetBlockRemoving()
			end)
		end
		self.controller = nil
		self.target = nil
	end,
})

Module.new({
	name = "Scaffold",
	category = "World",
	desc = "Places blocks from your hotbar under your feet as you walk.",
	settings = {
		{ kind = "toggle", name = "Switch Back", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		local player = Bridge.player()
		if not player then
			error("no minecraft player yet")
		end
		if not findBlockSlot(player) then
			error("no blocks in your hotbar")
		end
		self.placed = 0
		self.pending = false
	end,
	onTick = function(self)
		if not Bridge.newTick(self) or self.pending then
			return
		end
		local instance = Bridge.mc()
		local player = Bridge.player()
		local world = Bridge.world()
		local facing = Bridge.module("Game.util.EnumFacing")
		local vec3 = Bridge.module("Game.util.Vec3")
		if not instance or not player or not world or not facing or not vec3 then
			return
		end
		local tx = math.floor(player.posX)
		local ty = math.floor(player.posY - 0.5)
		local tz = math.floor(player.posZ)
		if not world:isAirBlock(tx, ty, tz) then
			return
		end
		local slot = findBlockSlot(player)
		if not slot then
			return
		end
		local neighbour
		for _, offset in ipairs(SCAFFOLD_NEIGHBOURS) do
			local nx, ny, nz = tx + offset[1], ty + offset[2], tz + offset[3]
			if not world:isAirBlock(nx, ny, nz) then
				neighbour = { nx, ny, nz, facing[offset[4]], offset }
				break
			end
		end
		if not neighbour then
			return
		end
		self.pending = true
		local module = self
		local switchBack = self:get("Switch Back")
		Bridge.run(function()
			local inventory = player.inventory
			local previous = inventory.currentItem
			inventory.currentItem = slot
			local stack = inventory:getStackInSlot(slot)
			local o = neighbour[5]
			local hit = vec3.new(
				neighbour[1] + 0.5 - o[1] * 0.5,
				neighbour[2] + 0.5 - o[2] * 0.5,
				neighbour[3] + 0.5 - o[3] * 0.5
			)
			local placed = instance.playerController:onPlayerRightClick(player, world, stack, neighbour[1], neighbour[2], neighbour[3], neighbour[4], hit)
			if placed then
				player:swingItem()
				module.placed = module.placed + 1
			end
			if switchBack then
				inventory.currentItem = previous
			end
			module.pending = false
		end)
	end,
})

Module.new({
	name = "FastPlace",
	category = "World",
	desc = "Removes the delay between placing blocks.",
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function()
		local instance = Bridge.mc()
		if instance then
			instance.rightClickDelayTimer = 0
		end
	end,
})

Module.new({
	name = "FastBreak",
	category = "World",
	desc = "Removes the short pause after breaking each block.",
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function()
		local instance = Bridge.mc()
		if instance and instance.playerController then
			instance.playerController.blockHitDelay = 0
		end
	end,
})

Module.new({
	name = "AutoFarm",
	category = "World",
	desc = "Harvests fully grown wheat, carrots, potatoes and nether wart around you and replants them.",
	settings = {
		{ kind = "slider", name = "Range", default = 4.5, min = 1, max = 6, step = 0.5 },
		{ kind = "toggle", name = "Replant", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.harvested = 0
		self.planted = 0
	end,
	onTick = function(self)
		if not Bridge.newTick(self) then
			return
		end
		local instance = Bridge.mc()
		local player = Bridge.player()
		local world = Bridge.world()
		local facing = Bridge.module("Game.util.EnumFacing")
		local vec3 = Bridge.module("Game.util.Vec3")
		if not instance or not player or not world or not facing or not vec3 then
			return
		end
		local range = self:get("Range")
		local ex, ey, ez = player.posX, player.posY + 1.62, player.posZ
		local reach = math.ceil(range)
		local harvest, plant
		local bestHarvest, bestPlant = math.huge, math.huge
		for x = math.floor(ex) - reach, math.floor(ex) + reach do
			for y = math.floor(ey) - reach, math.floor(ey) + reach do
				for z = math.floor(ez) - reach, math.floor(ez) + reach do
					local dist = (x + 0.5 - ex) ^ 2 + (y + 0.5 - ey) ^ 2 + (z + 0.5 - ez) ^ 2
					if dist <= range * range then
						local id = blockIdAt(world, x, y, z)
						local ripe = CROPS[id]
						if ripe and blockMetaAt(world, x, y, z) >= ripe and dist < bestHarvest then
							harvest, bestHarvest = { x, y, z }, dist
						elseif (id == 60 or id == 88) and world:isAirBlock(x, y + 1, z) and dist < bestPlant then
							plant, bestPlant = { x, y, z, id }, dist
						end
					end
				end
			end
		end
		local module = self
		if harvest then
			Bridge.run(function()
				instance.playerController:clickBlock(harvest[1], harvest[2], harvest[3], facing.UP)
				player:swingItem()
				module.harvested = module.harvested + 1
			end)
			return
		end
		if plant and self:get("Replant") then
			local inventory = player.inventory
			local slot
			for index = 0, 8 do
				local stack = inventory:getStackInSlot(index)
				local soil = stack and SEEDS[itemId(stack)]
				if soil == plant[4] then
					slot = index
					break
				end
			end
			if not slot then
				return
			end
			Bridge.run(function()
				local previous = inventory.currentItem
				inventory.currentItem = slot
				local stack = inventory:getStackInSlot(slot)
				local hit = vec3.new(plant[1] + 0.5, plant[2] + 1, plant[3] + 0.5)
				if instance.playerController:onPlayerRightClick(player, world, stack, plant[1], plant[2], plant[3], facing.UP, hit) then
					player:swingItem()
					module.planted = module.planted + 1
				end
				inventory.currentItem = previous
			end)
		end
	end,
})

Module.new({
	name = "Follow",
	category = "World",
	desc = "Bot that walks after the nearest player or mob, jumping over obstacles.",
	settings = {
		{ kind = "dropdown", name = "Target", default = "Player", options = { "Player", "Mob" } },
		{ kind = "slider", name = "Distance", default = 2.5, min = 1, max = 10, step = 0.5 },
		{ kind = "slider", name = "Range", default = 32, min = 8, max = 96, step = 4 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.walk = 0
		local module = self
		self.input = overrideInput(Bridge.player(), function(input)
			input.moveForward = module.walk
			input.moveStrafe = 0
			if module.jump then
				input.jump = true
			end
		end)
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player then
			return
		end
		if inputStale(player, self.input) then
			self:onDisable()
			self:onEnable()
			return
		end
		local wantPlayer = self:get("Target") == "Player"
		local targets = livingTargets(player, self:get("Range"), function(kind)
			if wantPlayer then
				return kind == "player"
			end
			return kind ~= "player"
		end)
		local target = targets[1] and targets[1].entity
		self.target = target
		if not target then
			self.walk = 0
			self.jump = false
			return
		end
		local dx = target.posX - player.posX
		local dz = target.posZ - player.posZ
		local flat = math.sqrt(dx * dx + dz * dz)
		player.rotationYaw = math.deg(math.atan2(dz, dx)) - 90
		self.walk = flat > self:get("Distance") and 1 or 0
		self.jump = self.walk == 1 and (player.isCollidedHorizontally or player.inWater or target.posY > player.posY + 0.6)
	end,
	onDisable = function(self)
		releaseInput(self.input)
		self.input = nil
		self.target = nil
	end,
})

Module.new({
	name = "TreeBot",
	category = "World",
	desc = "Bot that walks to trees, chops the whole trunk, picks up the logs and saplings, and moves on. Paths around obstacles, swims through water and cuts through leaves.",
	settings = {
		{ kind = "slider", name = "Range", default = 24, min = 6, max = 48, step = 2 },
		{ kind = "toggle", name = "Pick Up", default = true },
		{ kind = "toggle", name = "Cut Leaves", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		Pilot.start(self)
		blockReset(self, true)
		self.chopped = 0
		self.tree = nil
		self.skip = {}
		self.pickup = nil
	end,
	onTick = function(self)
		if not Bridge.newTick(self) then
			return
		end
		local player = Bridge.player()
		local world = Bridge.world()
		if not player or not world then
			return
		end
		Pilot.ensure(self)
		local module = self
		local opts = {
			breakable = function(id)
				return module:get("Cut Leaves") and LEAF_IDS[id] == true
			end,
			breakCost = 3,
		}
		if self.tree and not LOG_IDS[blockIdAt(world, self.tree[1], self.tree[2], self.tree[3])] then
			self.chopped = self.chopped + 1
			self.trunk = { self.tree[1], self.tree[3], self.tree[2] }
			self.tree = nil
			self.dropWait = 12
		end
		if self.dropWait and self.dropWait > 0 then
			self.dropWait = self.dropWait - 1
		end
		if self:get("Pick Up") and inventoryHasSpace(player) and not self.tree then
			local items = nearbyItems(player, 10)
			local item = items[1] and items[1].entity
			if item and (not self.dropWait or self.dropWait <= 0 or items[1].distance < 3) then
				if self.pickupTarget ~= item then
					self.pickupTarget = item
					self.pickupSince = os.clock()
				end
				if os.clock() - self.pickupSince < 8 then
					Pilot.go(self, player, item.posX, item.posY, item.posZ, 0.4, opts)
					return
				end
			end
		end
		if not self.tree then
			self.tree = self:findLog(player, world)
			if not self.tree then
				Pilot.idle(self)
				return
			end
			self.treeSince = os.clock()
		end
		local tree = self.tree
		local eyeY = player.posY + 1.62
		local dist = math.sqrt((tree[1] + 0.5 - player.posX) ^ 2 + (tree[2] + 0.5 - eyeY) ^ 2 + (tree[3] + 0.5 - player.posZ) ^ 2)
		if dist > 4.3 then
			if os.clock() - self.treeSince > 20 then
				self.skip[tree[1] .. "," .. tree[2] .. "," .. tree[3]] = true
				self.tree = nil
				return
			end
			local result = Pilot.navigate(self, player, tree[1] + 0.5, tree[2] + 0.5, tree[3] + 0.5, 4.0, opts)
			if result == "failed" then
				self.skip[tree[1] .. "," .. tree[2] .. "," .. tree[3]] = true
				self.tree = nil
			end
			return
		end
		Pilot.idle(self)
		Pilot.face(player, tree[1] + 0.5, tree[2] + 0.5, tree[3] + 0.5)
		digTick(self, tree[1], tree[2], tree[3])
		self.treeSince = os.clock()
	end,
	onDisable = function(self)
		Pilot.stop(self)
		blockReset(self, false)
		self.tree = nil
		self.nav = nil
	end,
})

function modulesByName.TreeBot:findLog(player, world)
	local px0, py0, pz0 = math.floor(player.posX), math.floor(player.posY), math.floor(player.posZ)
	if self.trunk then
		local tx, tz, ty = self.trunk[1], self.trunk[2], self.trunk[3]
		for y = ty - 1, ty + 12 do
			for dx = -1, 1 do
				for dz = -1, 1 do
					if LOG_IDS[blockIdAt(world, tx + dx, y, tz + dz)] and not self.skip[(tx + dx) .. "," .. y .. "," .. (tz + dz)] then
						return { tx + dx, y, tz + dz }
					end
				end
			end
		end
		self.trunk = nil
	end
	local range = self:get("Range")
	local best, bestDist
	for x = px0 - range, px0 + range do
		for z = pz0 - range, pz0 + range do
			for y = py0 - 3, py0 + 8 do
				if LOG_IDS[blockIdAt(world, x, y, z)] and not self.skip[x .. "," .. y .. "," .. z] then
					local d = (x - px0) ^ 2 + (z - pz0) ^ 2 + ((y - py0) * 2) ^ 2
					if not bestDist or d < bestDist then
						best, bestDist = { x, y, z }, d
					end
				end
			end
		end
	end
	return best
end

Module.new({
	name = "Tunneller",
	category = "World",
	desc = "Bot that digs a 1x2 tunnel in the direction you face. Stops at lava.",
	settings = {
		{ kind = "slider", name = "Length", default = 32, min = 4, max = 256, step = 4 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		local player = Bridge.player()
		local yaw = (player.rotationYaw % 360 + 360) % 360
		local dirs = { { 0, 1 }, { -1, 0 }, { 0, -1 }, { 1, 0 } }
		self.dir = dirs[math.floor((yaw + 45) / 90) % 4 + 1]
		self.start = { math.floor(player.posX), math.floor(player.posY), math.floor(player.posZ) }
		self.dug = 0
		Pilot.start(self)
		blockReset(self, true)
	end,
	onTick = function(self)
		if not Bridge.newTick(self) then
			return
		end
		local player = Bridge.player()
		local world = Bridge.world()
		if not player or not world then
			return
		end
		Pilot.ensure(self)
		local bx, by, bz = math.floor(player.posX), self.start[2], math.floor(player.posZ)
		local travelled = math.abs(bx - self.start[1]) + math.abs(bz - self.start[3])
		if travelled >= self:get("Length") then
			Library:notify("Tunneller finished", 3)
			self:setEnabled(false)
			return
		end
		local fx, fz = bx + self.dir[1], bz + self.dir[2]
		for dy = -1, 2 do
			for ox = -1, 1 do
				for oz = -1, 1 do
					local id = blockIdAt(world, fx + ox, by + dy, fz + oz)
					if id == 10 or id == 11 then
						Library:notify("Tunneller stopped: lava ahead", 4)
						self:setEnabled(false)
						return
					end
				end
			end
		end
		Pilot.face(player, fx + 0.5, nil, fz + 0.5)
		for dy = 0, 1 do
			if not world:isAirBlock(fx, by + dy, fz) and not isLiquidAt(world, fx, by + dy, fz) then
				self.pilot.forward = 0
				digTick(self, fx, by + dy, fz)
				return
			end
		end
		self.dug = self.dug + 1
		self.pilot.forward = 1
		self.pilot.jump = false
	end,
	onDisable = function(self)
		Pilot.stop(self)
		blockReset(self, false)
	end,
})

Module.new({
	name = "SpeedMine",
	category = "World",
	desc = "Finishes digging at 70% progress, the earliest the server still accepts.",
	settings = {
		{ kind = "slider", name = "Finish At", default = 0.7, min = 0.7, max = 1, step = 0.05 },
	},
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local controller = instance and instance.playerController
		if controller and controller.isHittingBlock and (controller.curBlockDamageMP or 0) >= self:get("Finish At") then
			controller.curBlockDamageMP = 1
		end
	end,
})

Module.new({
	name = "Excavator",
	category = "World",
	desc = "Bot that digs out a box in front of you, walking to blocks it cannot reach. Stops near lava.",
	settings = {
		{ kind = "slider", name = "Width", default = 5, min = 1, max = 16, step = 1 },
		{ kind = "slider", name = "Height", default = 3, min = 1, max = 8, step = 1 },
		{ kind = "slider", name = "Depth", default = 5, min = 1, max = 16, step = 1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		local player = Bridge.player()
		if not player then
			error("no minecraft player yet")
		end
		local forward, right = facingAxes(player)
		local ox = math.floor(player.posX) + forward[1]
		local oy = math.floor(player.posY)
		local oz = math.floor(player.posZ) + forward[2]
		local half = math.floor(self:get("Width") / 2)
		self.blocks = {}
		for d = 0, self:get("Depth") - 1 do
			for w = -half, self:get("Width") - 1 - half do
				for h = self:get("Height") - 1, 0, -1 do
					table.insert(self.blocks, {
						ox + forward[1] * d + right[1] * w,
						oy + h,
						oz + forward[2] * d + right[2] * w,
					})
				end
			end
		end
		self.dug = 0
		self.total = #self.blocks
		Pilot.start(self)
		blockReset(self, true)
	end,
	onTick = function(self)
		if not Bridge.newTick(self) then
			return
		end
		local player = Bridge.player()
		local world = Bridge.world()
		if not player or not world then
			return
		end
		Pilot.ensure(self)
		local eyeX, eyeY, eyeZ = player.posX, player.posY + 1.62, player.posZ
		local best, bestDist, nearest, nearestDist
		local remaining = 0
		for _, pos in ipairs(self.blocks) do
			local x, y, z = pos[1], pos[2], pos[3]
			if not world:isAirBlock(x, y, z) and not isLiquidAt(world, x, y, z) and blockIdAt(world, x, y, z) ~= 7 then
				remaining = remaining + 1
				for _, o in ipairs(SCAFFOLD_NEIGHBOURS_ALL) do
					local id = blockIdAt(world, x + o[1], y + o[2], z + o[3])
					if id == 10 or id == 11 then
						Library:notify("Excavator stopped: lava next to the area", 4)
						self:setEnabled(false)
						return
					end
				end
				local dist = (x + 0.5 - eyeX) ^ 2 + (y + 0.5 - eyeY) ^ 2 + (z + 0.5 - eyeZ) ^ 2
				if dist <= 4.3 * 4.3 and (not bestDist or y > best[2] or (y == best[2] and dist < bestDist)) then
					best, bestDist = pos, dist
				end
				if not nearestDist or dist < nearestDist then
					nearest, nearestDist = pos, dist
				end
			end
		end
		self.remaining = remaining
		self.dug = self.total - remaining
		if remaining == 0 then
			Library:notify("Excavator finished", 3)
			self:setEnabled(false)
			return
		end
		if best then
			Pilot.idle(self)
			Pilot.face(player, best[1] + 0.5, best[2] + 0.5, best[3] + 0.5)
			digTick(self, best[1], best[2], best[3])
		else
			Pilot.go(self, player, nearest[1] + 0.5, nearest[2], nearest[3] + 0.5, 1.5)
		end
	end,
	onDisable = function(self)
		Pilot.stop(self)
		blockReset(self, false)
		self.blocks = {}
	end,
})

AUTOBUILD_TEMPLATES = {
	Wall = function(add)
		for w = -2, 2 do
			for h = 0, 2 do
				add(2, w, h)
			end
		end
	end,
	Platform = function(add)
		for d = 1, 5 do
			for w = -2, 2 do
				add(d, w, -1)
			end
		end
	end,
	Pillar = function(add)
		for h = 0, 4 do
			add(2, 0, h)
		end
	end,
	Bridge = function(add)
		for d = 1, 8 do
			add(d, 0, -1)
		end
	end,
	Bunker = function(add)
		for d = -1, 1 do
			for w = -1, 1 do
				for h = -1, 2 do
					if h == -1 or h == 2 or d ~= 0 or w ~= 0 then
						if not (d == 0 and w == 0 and (h == 0 or h == 1)) and (h == -1 or h == 2 or math.abs(d) == 1 or math.abs(w) == 1) then
							add(d, w, h)
						end
					end
				end
			end
		end
	end,
}

AUTOBUILD_DIR = "wurstgui_builds"

function autoBuildFiles()
	local names = {}
	local ok, files = pcall(listfiles, AUTOBUILD_DIR)
	if ok and type(files) == "table" then
		for _, path in ipairs(files) do
			local name = string.match(path, "([^/\\]+)%.json$")
			if name then
				table.insert(names, name)
			end
		end
	end
	table.sort(names)
	return names
end

function autoBuildLoadFile(name)
	local text = readfile(AUTOBUILD_DIR .. "/" .. name .. ".json")
	local data = game:GetService("HttpService"):JSONDecode(text)
	local blocks = {}
	local blockModule = Bridge.module("Game.block.Block")
	for _, entry in ipairs(data.blocks or {}) do
		local pos, id
		if type(entry) == "table" and entry.pos then
			pos = entry.pos
			if type(entry.block) == "string" and entry.block ~= "" and blockModule then
				local ok, block = pcall(blockModule.getBlockFromName, entry.block)
				if ok and block then
					id = blockModule.getIdFromBlock(block)
				end
			elseif type(entry.id) == "number" then
				id = entry.id
			end
		else
			pos = entry
			id = entry[4]
		end
		table.insert(blocks, { left = pos[1], up = pos[2], front = pos[3], id = id })
	end
	if #blocks == 0 then
		error("template " .. name .. " has no blocks")
	end
	return blocks
end

AUTOBUILD_TEMPLATE_OPTIONS = { "Wall", "Platform", "Pillar", "Bridge", "Bunker" }
for _, name in ipairs(autoBuildFiles()) do
	table.insert(AUTOBUILD_TEMPLATE_OPTIONS, "file: " .. name)
end

Module.new({
	name = "AutoBuild",
	category = "World",
	desc = "Builds a template where you look (or in front of you). Loads Wurst .json templates from wurstgui_builds, picks the right blocks, and walks or flies to far parts of big builds.",
	settings = {
		{ kind = "dropdown", name = "Template", default = "Wall", options = AUTOBUILD_TEMPLATE_OPTIONS },
		{ kind = "dropdown", name = "Anchor", default = "Look", options = { "Look", "Front" } },
		{ kind = "dropdown", name = "Travel", default = "Auto", options = { "Auto", "Walk", "Fly", "Off" } },
		{ kind = "slider", name = "Per Tick", default = 1, min = 1, max = 16, step = 1 },
		{ kind = "toggle", name = "Match Blocks", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		local player = Bridge.player()
		local world = Bridge.world()
		local instance = Bridge.mc()
		if not player or not world then
			error("no minecraft player yet")
		end
		if not findBlockSlot(player) then
			error("no blocks in your hotbar")
		end
		local forward, right = facingAxes(player)
		local ox, oy, oz = math.floor(player.posX) + forward[1], math.floor(player.posY), math.floor(player.posZ) + forward[2]
		if self:get("Anchor") == "Look" then
			local over = instance.objectMouseOver
			local okHit, hit = pcall(function()
				local kind = over and over.typeOfHit
				local kindName = type(kind) == "table" and (kind.name or kind.Name) or tostring(kind)
				if over and not over.entityHit and kindName ~= "MISS" and over.sideHit then
					local pos = over:getBlockPos()
					local side = over.sideHit
					local dx, dy, dz = 0, 0, 0
					if side then
						dx, dy, dz = side:getFrontOffsetX(), side:getFrontOffsetY(), side:getFrontOffsetZ()
					end
					return { pos:getX() + dx, pos:getY() + dy, pos:getZ() + dz }
				end
			end)
			if okHit and hit then
				ox, oy, oz = hit[1], hit[2], hit[3]
			end
		end
		self.plan = {}
		local template = self:get("Template")
		local function add(front, rightOffset, up, id)
			table.insert(self.plan, {
				ox + forward[1] * front + right[1] * rightOffset,
				oy + up,
				oz + forward[2] * front + right[2] * rightOffset,
				id = id,
			})
		end
		local fileName = string.match(template, "^file: (.+)$")
		if fileName then
			for _, block in ipairs(autoBuildLoadFile(fileName)) do
				add(block.front, -block.left, block.up, block.id)
			end
		else
			local entries = {}
			AUTOBUILD_TEMPLATES[template](function(d, w, h)
				table.insert(entries, { d, w, h })
			end)
			local minD, minH = math.huge, math.huge
			for _, entry in ipairs(entries) do
				minD = math.min(minD, entry[1])
				minH = math.min(minH, entry[3])
			end
			local look = self:get("Anchor") == "Look"
			for _, entry in ipairs(entries) do
				if look then
					add(entry[1] - minD, entry[2], entry[3] - minH)
				else
					add(entry[1] - 1, entry[2], entry[3])
				end
			end
		end
		self.skipped = {}
		self.placed = 0
		self.stall = 0
		self.finish = nil
		self.pending = false
		self.travelTarget = nil
		self.flying = false
		Library:notify(string.format("AutoBuild: %d blocks", #self.plan), 3)
	end,
	onTick = function(self)
		if self.finish then
			local message = self.finish
			self.finish = nil
			Library:notify(message, 3)
			self:setEnabled(false)
			return
		end
		if not Bridge.newTick(self) or self.pending then
			return
		end
		local instance = Bridge.mc()
		local player = Bridge.player()
		local world = Bridge.world()
		if not instance or not player or not world then
			return
		end
		local eyeX, eyeY, eyeZ = player.posX, player.posY + 1.62, player.posZ
		local reach, remaining, nearest, nearestDistance = {}, 0, nil, nil
		for index, pos in ipairs(self.plan) do
			if not self.skipped[index] and world:isAirBlock(pos[1], pos[2], pos[3]) then
				remaining = remaining + 1
				local distance = math.sqrt((pos[1] + 0.5 - eyeX) ^ 2 + (pos[2] + 0.5 - eyeY) ^ 2 + (pos[3] + 0.5 - eyeZ) ^ 2)
				if distance <= 4.25 then
					table.insert(reach, { pos = pos, index = index, distance = distance })
				end
				local score = distance + pos[2] * 2
				if not nearestDistance or score < nearestDistance then
					nearest, nearestDistance = pos, score
				end
			end
		end
		if remaining == 0 then
			self.finish = "AutoBuild finished (" .. self.placed .. " placed)"
			return
		end
		if not findBlockSlot(player) then
			self.finish = "AutoBuild ran out of blocks"
			return
		end
		table.sort(reach, function(a, b)
			if a.pos[2] ~= b.pos[2] then
				return a.pos[2] < b.pos[2]
			end
			return a.distance < b.distance
		end)
		if #reach == 0 then
			self:travel(player, nearest)
			return
		end
		self:stopTravel(player)
		self.pending = true
		local module = self
		local count = self:get("Per Tick")
		local match = self:get("Match Blocks")
		local jobs = {}
		for _, entry in ipairs(reach) do
			local slot
			if match and entry.pos.id then
				slot = findHotbar(player, function(stack)
					return itemId(stack) == entry.pos.id
				end)
			end
			table.insert(jobs, { entry.pos, slot, entry.index })
		end
		Bridge.run(function()
			local done = 0
			for _, job in ipairs(jobs) do
				if done >= count then
					break
				end
				local pos = job[1]
				if placeBlockAt(instance, player, world, pos[1], pos[2], pos[3], job[2]) then
					done = done + 1
					module.placed = module.placed + 1
				end
			end
			if done == 0 then
				module.stall = module.stall + 1
				if module.stall > 30 then
					module.stall = 0
					for _, job in ipairs(jobs) do
						module.skipped[job[3]] = true
					end
				end
			else
				module.stall = 0
			end
			module.pending = false
		end)
	end,
	onDisable = function(self)
		self:stopTravel(Bridge.player())
		self.plan = {}
		self.pending = false
	end,
})

function modulesByName.AutoBuild:canFly(player)
	local mode = self:get("Travel")
	if mode == "Fly" then
		return true
	end
	return mode == "Auto" and player.capabilities and player.capabilities.allowFlying == true
end

function modulesByName.AutoBuild:travel(player, target)
	local mode = self:get("Travel")
	if mode == "Off" or not target then
		self.stall = self.stall + 1
		if self.stall > 60 then
			self.finish = "AutoBuild: the rest is out of reach"
		end
		return
	end
	local tx, ty, tz = target[1] + 0.5, target[2] + 1, target[3] + 0.5
	if self.travelTarget ~= target then
		self.travelTarget = target
		self.travelStart = os.clock()
		self.travelBest = math.huge
	end
	local distance = math.sqrt((tx - player.posX) ^ 2 + (tz - player.posZ) ^ 2)
	if distance < self.travelBest - 0.3 then
		self.travelBest = distance
		self.travelStart = os.clock()
	elseif os.clock() - self.travelStart > 4 then
		for index, pos in ipairs(self.plan) do
			if pos == target then
				self.skipped[index] = true
			end
		end
		self.travelTarget = nil
		return
	end
	if self:canFly(player) then
		Pilot.stop(self)
		local caps = player.capabilities
		caps.isFlying = true
		self.flying = true
		local dx, dy, dz = tx - player.posX, ty + 0.5 - player.posY, tz - player.posZ
		local length = math.sqrt(dx * dx + dy * dy + dz * dz)
		local speed = math.min(0.6, length * 0.4)
		Bridge.run(function()
			if length > 0.01 then
				player.motionX = dx / length * speed
				player.motionY = dy / length * speed
				player.motionZ = dz / length * speed
			end
		end)
		Pilot.face(player, tx, nil, tz)
	else
		if not self.pilot then
			Pilot.start(self)
		end
		Pilot.ensure(self)
		Pilot.go(self, player, tx, ty, tz, 2.5)
	end
end

function modulesByName.AutoBuild:stopTravel(player)
	if self.pilot then
		Pilot.stop(self)
	end
	self.travelTarget = nil
	if self.flying and player then
		self.flying = false
		Bridge.run(function()
			player.motionX, player.motionY, player.motionZ = 0, 0, 0
		end)
	end
end

ORE_BOT_IDS = { [14] = true, [15] = true, [16] = true, [21] = true, [56] = true, [73] = true, [74] = true, [129] = true }

Module.new({
	name = "OreBot",
	category = "World",
	desc = "Bot that tunnels to the nearest ores it can see through XRay and mines them. Stops near lava and water.",
	settings = {
		{ kind = "slider", name = "Range", default = 16, min = 4, max = 32, step = 1 },
		{ kind = "toggle", name = "Coal", default = false },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		Pilot.start(self)
		blockReset(self, true)
		self.mined = 0
		self.target = nil
	end,
	onTick = function(self)
		if not Bridge.newTick(self) then
			return
		end
		local player = Bridge.player()
		local world = Bridge.world()
		if not player or not world then
			return
		end
		Pilot.ensure(self)
		local px0, py0, pz0 = math.floor(player.posX), math.floor(player.posY), math.floor(player.posZ)
		local function wanted(id)
			return ORE_BOT_IDS[id] and (id ~= 16 or self:get("Coal"))
		end
		if self.target and not wanted(blockIdAt(world, self.target[1], self.target[2], self.target[3])) then
			self.mined = self.mined + 1
			self.target = nil
		end
		if not self.target then
			local range = self:get("Range")
			local best, bestDist
			for x = px0 - range, px0 + range do
				for z = pz0 - range, pz0 + range do
					for y = math.max(py0 - range, 1), py0 + 1 do
						if wanted(blockIdAt(world, x, y, z)) then
							local d = (x - px0) ^ 2 + (y - py0) ^ 2 + (z - pz0) ^ 2
							if not bestDist or d < bestDist then
								best, bestDist = { x, y, z }, d
							end
						end
					end
				end
			end
			self.target = best
			if not best then
				Pilot.idle(self)
				return
			end
		end
		local target = self.target
		local eyeY = player.posY + 1.62
		local reach = (target[1] + 0.5 - player.posX) ^ 2 + (target[2] + 0.5 - eyeY) ^ 2 + (target[3] + 0.5 - player.posZ) ^ 2
		if reach <= 4.2 * 4.2 then
			Pilot.idle(self)
			Pilot.face(player, target[1] + 0.5, target[2] + 0.5, target[3] + 0.5)
			digTick(self, target[1], target[2], target[3])
			return
		end
		local dx = target[1] - px0
		local dz = target[3] - pz0
		local sx, sz = 0, 0
		if math.abs(dx) >= math.abs(dz) and dx ~= 0 then
			sx = dx > 0 and 1 or -1
		elseif dz ~= 0 then
			sz = dz > 0 and 1 or -1
		end
		local nx, nz = px0 + sx, pz0 + sz
		local down = target[2] < py0
		local cells = {}
		if sx == 0 and sz == 0 then
			table.insert(cells, { px0, py0 - 1, pz0 })
		else
			table.insert(cells, { nx, py0 + 1, nz })
			table.insert(cells, { nx, py0, nz })
			if down then
				table.insert(cells, { nx, py0 - 1, nz })
			end
		end
		for _, cell in ipairs(cells) do
			for _, o in ipairs(SCAFFOLD_NEIGHBOURS_ALL) do
				local id = blockIdAt(world, cell[1] + o[1], cell[2] + o[2], cell[3] + o[3])
				if id >= 8 and id <= 11 then
					Library:notify("OreBot stopped: liquid next to the path", 4)
					self:setEnabled(false)
					return
				end
			end
		end
		for _, cell in ipairs(cells) do
			local id = blockIdAt(world, cell[1], cell[2], cell[3])
			if id ~= 0 and id ~= 7 then
				self.pilot.forward = 0
				Pilot.face(player, cell[1] + 0.5, cell[2] + 0.5, cell[3] + 0.5)
				digTick(self, cell[1], cell[2], cell[3])
				return
			elseif id == 7 then
				self.target = nil
				return
			end
		end
		Pilot.face(player, nx + 0.5, nil, nz + 0.5)
		self.pilot.forward = (sx ~= 0 or sz ~= 0) and 1 or 0
		self.pilot.jump = false
	end,
	onDisable = function(self)
		Pilot.stop(self)
		blockReset(self, false)
		self.target = nil
	end,
})

Module.new({
	name = "AutoMine",
	category = "World",
	desc = "Holds left click for you, so you keep mining whatever you look at.",
	onEnable = function(self)
		local instance = Bridge.mc()
		if not instance then
			error("minecraft only")
		end
		self.binding = instance.gameSettings.keyBindAttack
		self.binding.isKeyDown = function()
			return not Library.open and instance.currentScreen == nil
		end
	end,
	onDisable = function(self)
		if self.binding then
			self.binding.isKeyDown = nil
			self.binding = nil
		end
	end,
})

Module.new({
	name = "AirPlace",
	category = "World",
	desc = "Right click places blocks in mid-air where you look, no support block needed.",
	settings = {
		{ kind = "slider", name = "Distance", default = 4, min = 2, max = 6, step = 0.5 },
	},
	onEnable = function(self)
		local instance = Bridge.mc()
		if not instance then
			error("minecraft only")
		end
		self.placed = 0
		self.binding = instance.gameSettings.keyBindUseItem
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		local world = Bridge.world()
		if not instance or not player or not world or instance.currentScreen ~= nil or Library.open then
			return
		end
		local down = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		if not down then
			self.held = false
			return
		end
		local hit = instance.objectMouseOver
		local missed = not hit or hit.entityHit == nil and (hit.typeOfHit == nil or tostring(hit.typeOfHit):find("MISS"))
		if not missed or self.held then
			return
		end
		self.held = true
		local stack = player.inventory:getCurrentItem()
		if not stack or not isInstance(stack, "Game.item.ItemBlock") then
			return
		end
		local yaw, pitch = math.rad(player.rotationYaw), math.rad(player.rotationPitch)
		local distance = self:get("Distance")
		local x = math.floor(player.posX - math.sin(yaw) * math.cos(pitch) * distance)
		local y = math.floor(player.posY + 1.62 - math.sin(pitch) * distance)
		local z = math.floor(player.posZ + math.cos(yaw) * math.cos(pitch) * distance)
		if not world:isAirBlock(x, y, z) then
			return
		end
		local facing = Bridge.module("Game.util.EnumFacing")
		local vec3 = Bridge.module("Game.util.Vec3")
		local module = self
		Bridge.run(function()
			local placed = instance.playerController:onPlayerRightClick(player, world, stack, x, y, z, facing.UP, vec3.new(x + 0.5, y + 0.5, z + 0.5))
			if placed then
				player:swingItem()
				module.placed = module.placed + 1
			end
		end)
	end,
})

function useOnBlockNear(module, itemMatch, blockMatch, range)
	local instance = Bridge.mc()
	local player = Bridge.player()
	local world = Bridge.world()
	local facing = Bridge.module("Game.util.EnumFacing")
	local vec3 = Bridge.module("Game.util.Vec3")
	if not instance or not player or not world or not facing or not vec3 or instance.currentScreen ~= nil then
		return false
	end
	local slot = findHotbar(player, itemMatch)
	if not slot then
		return false
	end
	local ex, ey, ez = player.posX, player.posY + 1.62, player.posZ
	local reach = math.ceil(range)
	local best, bestDist
	for x = math.floor(ex) - reach, math.floor(ex) + reach do
		for y = math.floor(ey) - reach, math.floor(ey) + reach do
			for z = math.floor(ez) - reach, math.floor(ez) + reach do
				local d = (x + 0.5 - ex) ^ 2 + (y + 0.5 - ey) ^ 2 + (z + 0.5 - ez) ^ 2
				if d <= range * range and (not bestDist or d < bestDist) and blockMatch(world, x, y, z) then
					best, bestDist = { x, y, z }, d
				end
			end
		end
	end
	if not best then
		return false
	end
	Bridge.run(function()
		local inventory = player.inventory
		local previous = inventory.currentItem
		inventory.currentItem = slot
		local hit = vec3.new(best[1] + 0.5, best[2] + 1, best[3] + 0.5)
		if instance.playerController:onPlayerRightClick(player, world, inventory:getStackInSlot(slot), best[1], best[2], best[3], facing.UP, hit) then
			player:swingItem()
			module.used = (module.used or 0) + 1
		end
		inventory.currentItem = previous
	end)
	return true
end

Module.new({
	name = "BonemealAura",
	category = "World",
	desc = "Uses bone meal on crops and saplings around you until they are fully grown.",
	settings = {
		{ kind = "slider", name = "Range", default = 4.5, min = 1, max = 6, step = 0.5 },
		{ kind = "slider", name = "Delay ms", default = 200, min = 50, max = 1000, step = 50 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.next = 0
	end,
	onTick = function(self)
		if os.clock() < self.next then
			return
		end
		self.next = os.clock() + self:get("Delay ms") / 1000
		useOnBlockNear(self, function(stack)
			local ok, meta = pcall(stack.getItemDamage, stack)
			return itemId(stack) == 351 and ok and meta == 15
		end, function(world, x, y, z)
			local id = blockIdAt(world, x, y, z)
			if id == 6 then
				return true
			end
			local ripe = CROPS[id]
			return ripe ~= nil and id ~= 115 and blockMetaAt(world, x, y, z) < ripe
		end, self:get("Range"))
	end,
})

Module.new({
	name = "Tillaura",
	category = "World",
	desc = "Turns dirt and grass around you into farmland with the hoe in your hotbar.",
	settings = {
		{ kind = "slider", name = "Range", default = 4.5, min = 1, max = 6, step = 0.5 },
		{ kind = "slider", name = "Delay ms", default = 150, min = 50, max = 1000, step = 50 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.next = 0
	end,
	onTick = function(self)
		if os.clock() < self.next then
			return
		end
		self.next = os.clock() + self:get("Delay ms") / 1000
		useOnBlockNear(self, function(stack)
			local id = itemId(stack)
			return id and id >= 290 and id <= 294
		end, function(world, x, y, z)
			local id = blockIdAt(world, x, y, z)
			return (id == 2 or id == 3) and world:isAirBlock(x, y + 1, z)
		end, self:get("Range"))
	end,
})

Module.new({
	name = "FeedAura",
	category = "World",
	desc = "Feeds the animals around you with the food in your hand so they breed.",
	settings = {
		{ kind = "slider", name = "Range", default = 4, min = 1, max = 6, step = 0.5 },
		{ kind = "slider", name = "Delay ms", default = 250, min = 50, max = 1000, step = 50 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.next = 0
		self.fed = setmetatable({}, { __mode = "k" })
		self.count = 0
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		if not instance or not player or os.clock() < self.next or not player.inventory:getCurrentItem() then
			return
		end
		for _, entry in ipairs(livingTargets(player, self:get("Range"), function(kind)
			return kind == "passive"
		end)) do
			local entity = entry.entity
			local last = self.fed[entity]
			if not last or os.clock() - last > 30 then
				self.fed[entity] = os.clock()
				self.next = os.clock() + self:get("Delay ms") / 1000
				Bridge.run(function()
					instance.playerController:interactWithEntitySendPacket(player, entity)
					self.count = self.count + 1
				end)
				return
			end
		end
	end,
})

Module.new({
	name = "BuildRandom",
	category = "World",
	desc = "Places blocks from your hotbar at random spots around you.",
	settings = {
		{ kind = "slider", name = "Delay ms", default = 150, min = 50, max = 1000, step = 50 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.next = 0
		self.placed = 0
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		local world = Bridge.world()
		if not instance or not player or not world or os.clock() < self.next or not findBlockSlot(player) then
			return
		end
		self.next = os.clock() + self:get("Delay ms") / 1000
		for _ = 1, 12 do
			local x = math.floor(player.posX) + math.random(-4, 4)
			local y = math.floor(player.posY) + math.random(-1, 3)
			local z = math.floor(player.posZ) + math.random(-4, 4)
			if world:isAirBlock(x, y, z) and not (x == math.floor(player.posX) and z == math.floor(player.posZ)) then
				Bridge.run(function()
					if placeBlockAt(instance, player, world, x, y, z) then
						self.placed = self.placed + 1
					end
				end)
				return
			end
		end
	end,
})

Module.new({
	name = "ItemGenerator",
	category = "World",
	desc = "Creative mode only: fills empty inventory slots with random items.",
	settings = {
		{ kind = "slider", name = "Per Second", default = 4, min = 1, max = 20, step = 1 },
	},
	onEnable = function(self)
		local instance = Bridge.mc()
		local creative = false
		pcall(function()
			creative = instance.playerController:isInCreativeMode()
		end)
		if not creative then
			error("creative mode only")
		end
		self.next = 0
		self.made = 0
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		if not instance or not player or os.clock() < self.next then
			return
		end
		self.next = os.clock() + 1 / self:get("Per Second")
		local inventory = player.inventory
		local empty
		for slot = 9, 35 do
			if not inventory:getStackInSlot(slot) then
				empty = slot
				break
			end
		end
		if not empty then
			return
		end
		Bridge.run(function()
			local item = Bridge.module("Game.item.Item")
			local stackClass = Bridge.module("Game.item.ItemStack")
			for _ = 1, 20 do
				local candidate = item.getItemById(math.random(1, 450))
				if candidate then
					local stack = stackClass.new(candidate, math.random(1, 64))
					instance.playerController:sendSlotPacket(stack, empty)
					inventory:setInventorySlotContents(empty, stack)
					self.made = self.made + 1
					return
				end
			end
		end)
	end,
})

Module.new({
	name = "VeinMiner",
	category = "World",
	desc = "When you mine an ore or log, mines the whole connected vein for you.",
	settings = {
		{ kind = "slider", name = "Max Blocks", default = 32, min = 4, max = 128, step = 4 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.queue = {}
		self.watch = nil
		self.mined = 0
		blockReset(self, true)
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		local world = Bridge.world()
		if not instance or not player or not world or not Bridge.newTick(self) then
			return
		end
		local controller = instance.playerController
		if controller.isHittingBlock and controller.currentBlock and #self.queue == 0 then
			local pos = controller.currentBlock
			local id = blockIdAt(world, pos.x, pos.y, pos.z)
			if ORE_BOT_IDS[id] or LOG_IDS[id] then
				self.watch = { pos.x, pos.y, pos.z, id }
			end
		end
		local watch = self.watch
		if watch and #self.queue == 0 and world:isAirBlock(watch[1], watch[2], watch[3]) then
			local seen = { [watch[1] .. "," .. watch[2] .. "," .. watch[3]] = true }
			local open = { { watch[1], watch[2], watch[3] } }
			local found = {}
			while #open > 0 and #found < self:get("Max Blocks") do
				local cur = table.remove(open, 1)
				for _, o in ipairs(SCAFFOLD_NEIGHBOURS_ALL) do
					local nx, ny, nz = cur[1] + o[1], cur[2] + o[2], cur[3] + o[3]
					local key = nx .. "," .. ny .. "," .. nz
					if not seen[key] then
						seen[key] = true
						local nid = blockIdAt(world, nx, ny, nz)
						if nid == watch[4] or (watch[4] == 73 and nid == 74) or (watch[4] == 74 and nid == 73) then
							table.insert(found, { nx, ny, nz })
							table.insert(open, { nx, ny, nz })
						end
					end
				end
			end
			self.queue = found
			self.watch = nil
		end
		while #self.queue > 0 do
			local target = self.queue[1]
			if world:isAirBlock(target[1], target[2], target[3]) then
				table.remove(self.queue, 1)
				self.mined = self.mined + 1
			else
				local reach = (target[1] + 0.5 - player.posX) ^ 2 + (target[2] + 0.5 - player.posY - 1.62) ^ 2 + (target[3] + 0.5 - player.posZ) ^ 2
				if reach > 4.5 * 4.5 then
					table.remove(self.queue, 1)
				else
					digTick(self, target[1], target[2], target[3])
					return
				end
			end
		end
	end,
	onDisable = function(self)
		blockReset(self, false)
		self.queue = {}
	end,
})

Module.new({
	name = "InstantBunker",
	category = "World",
	kind = "button",
	desc = "Builds a small protective bunker around you with blocks from your hotbar.",
	onPress = function()
		local build = modulesByName["AutoBuild"]
		if not build then
			return
		end
		build.settingsByName["Template"].value = "Bunker"
		build.settingsByName["Per Tick"].value = 4
		build:setEnabled(true)
	end,
})

Module.new({
	name = "Liquids",
	category = "World",
	desc = "Lets your crosshair target water and lava, so you can place blocks on them.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self:onTick()
	end,
	onTick = function(self)
		local player = Bridge.player()
		if player and not rawget(player, "rayTrace") then
			player.rayTrace = function(entity, distance, partial)
				local eyes = entity:getPositionEyes(partial)
				local look = entity:getLook(partial)
				local finish = eyes:addVector(look.xCoord * distance, look.yCoord * distance, look.zCoord * distance)
				return entity.worldObj:rayTraceBlocks(eyes, finish, true, false, true)
			end
			self.player = player
		end
	end,
	onDisable = function(self)
		if self.player then
			self.player.rayTrace = nil
			self.player = nil
		end
	end,
})

Module.new({
	name = "AutoSign",
	category = "World",
	desc = "Writes the text of the first sign you place on every sign after it.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.text = nil
		self.open = nil
		self.signed = 0
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		if not instance then
			return
		end
		local guiScreen = instance.currentScreen
		local meta = guiScreen and getmetatable(guiScreen)
		local name = meta and meta.__name
		if name == "GuiEditSign" then
			local sign = guiScreen.tileSign
			if not sign or not sign.signText then
				return
			end
			if self.text and self.open ~= guiScreen then
				self.open = guiScreen
				local textClass = Bridge.module("Game.util.ChatComponentText")
				local lines = self.text
				Bridge.run(function()
					local base = sign.signText[0] ~= nil and 0 or 1
					for index = 1, 4 do
						sign.signText[base + index - 1] = textClass.new(lines[index] or "")
					end
					instance:displayGuiScreen(nil)
					self.signed = self.signed + 1
				end)
				return
			end
			self.open = guiScreen
			self.pending = sign
		elseif self.pending and not self.text then
			local lines = {}
			local any = false
			local base = self.pending.signText[0] ~= nil and 0 or 1
			for index = 1, 4 do
				local component = self.pending.signText[base + index - 1]
				local ok, value = pcall(function()
					return component and component:getUnformattedText() or ""
				end)
				lines[index] = ok and value or ""
				if lines[index] ~= "" then
					any = true
				end
			end
			if any then
				self.text = lines
				Library:notify("AutoSign will write: " .. table.concat(lines, " | "), 4)
			end
			self.pending = nil
			self.open = nil
		else
			self.open = nil
		end
	end,
})

Module.new({
	name = "BedNuker",
	category = "World",
	desc = "Breaks beds (and cakes, if you want) near you at normal digging speed, even through walls.",
	settings = {
		{ kind = "slider", name = "Range", default = 4.5, min = 1, max = 6, step = 0.5 },
		{ kind = "toggle", name = "Cakes", default = false },
	},
	onEnable = function(self)
		local instance = Bridge.mc()
		if not instance or not instance.playerController then
			error("minecraft only")
		end
		blockReset(self, true)
	end,
	onTick = function(self)
		if not Bridge.newTick(self) then
			return
		end
		local player = Bridge.player()
		local world = Bridge.world()
		if not player or not world then
			return
		end
		local wanted = { [26] = true, [92] = self:get("Cakes") or nil }
		if self.target and wanted[blockIdAt(world, self.target[1], self.target[2], self.target[3])] then
			local t = self.target
			local dx, dy, dz = t[1] + 0.5 - player.posX, t[2] + 0.5 - (player.posY + 1.62), t[3] + 0.5 - player.posZ
			if math.sqrt(dx * dx + dy * dy + dz * dz) <= self:get("Range") then
				digTick(self, t[1], t[2], t[3])
				return
			end
		end
		self.target = nil
		local range = self:get("Range")
		local r = math.ceil(range)
		local best, bestDistance
		local px, py, pz = math.floor(player.posX), math.floor(player.posY + 1.62), math.floor(player.posZ)
		for x = px - r, px + r do
			for y = py - r, py + r do
				for z = pz - r, pz + r do
					if wanted[blockIdAt(world, x, y, z)] then
						local dx, dy, dz = x + 0.5 - player.posX, y + 0.5 - (player.posY + 1.62), z + 0.5 - player.posZ
						local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
						if distance <= range and (not bestDistance or distance < bestDistance) then
							best, bestDistance = { x, y, z }, distance
						end
					end
				end
			end
		end
		self.target = best
		if best then
			digTick(self, best[1], best[2], best[3])
		end
	end,
	onDisable = function(self)
		blockReset(self, false)
		self.target = nil
	end,
})

Module.new({
	name = "ChestAura",
	category = "World",
	desc = "Opens every chest near you one at a time. Use it with ChestStealer to empty them automatically.",
	settings = {
		{ kind = "slider", name = "Range", default = 4.5, min = 2, max = 6, step = 0.5 },
	},
	onEnable = function(self)
		if not Bridge.mc() then
			error("minecraft only")
		end
		self.opened = {}
		self.wait = 0
	end,
	onTick = function(self)
		if not Bridge.newTick(self) then
			return
		end
		local instance = Bridge.mc()
		local player = Bridge.player()
		local world = Bridge.world()
		if not instance or not player or not world or instance.currentScreen ~= nil then
			self.wait = 10
			return
		end
		if self.wait > 0 then
			self.wait = self.wait - 1
			return
		end
		local range = self:get("Range")
		local r = math.ceil(range)
		local px, py, pz = math.floor(player.posX), math.floor(player.posY + 1.62), math.floor(player.posZ)
		local best, bestDistance
		for x = px - r, px + r do
			for y = py - r, py + r do
				for z = pz - r, pz + r do
					local key = x .. "," .. y .. "," .. z
					if not self.opened[key] then
						local id = blockIdAt(world, x, y, z)
						if id == 54 or id == 146 then
							local distance = math.sqrt((x + 0.5 - player.posX) ^ 2 + (y + 0.5 - player.posY - 1.62) ^ 2 + (z + 0.5 - player.posZ) ^ 2)
							if distance <= range and (not bestDistance or distance < bestDistance) then
								best, bestDistance = { x, y, z, key }, distance
							end
						end
					end
				end
			end
		end
		if not best then
			return
		end
		self.opened[best[4]] = true
		self.wait = 10
		local facing = Bridge.module("Game.util.EnumFacing")
		local vec3 = Bridge.module("Game.util.Vec3")
		Bridge.run(function()
			local hit = vec3.new(best[1] + 0.5, best[2] + 1, best[3] + 0.5)
			instance.playerController:onPlayerRightClick(player, world, player.inventory:getCurrentItem(), best[1], best[2], best[3], facing.UP, hit)
			player:swingItem()
		end)
	end,
})

Module.new({
	name = "InstaBuild",
	category = "World",
	desc = "Builds the selected AutoBuild template almost instantly (16 blocks per tick). Best in creative; servers may kick you for it.",
	kind = "button",
	onPress = function()
		local build = modulesByName["AutoBuild"]
		if not build then
			return
		end
		build.settingsByName["Per Tick"].value = 16
		if build.enabled then
			build:setEnabled(false)
		end
		build:setEnabled(true)
	end,
})

Module.new({
	name = "TemplateTool",
	category = "World",
	desc = "Saves a part of the world as an AutoBuild template. Middle-click the first corner, then the opposite corner; the file goes into wurstgui_builds.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.first = nil
		Library:notify("TemplateTool: middle-click the first corner", 4)
		local module = self
		self.connection = UserInputService.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton3 then
				return
			end
			local instance = Bridge.mc()
			if not instance or instance.currentScreen ~= nil then
				return
			end
			local over = instance.objectMouseOver
			local ok, pos = pcall(function()
				local blockPos = over:getBlockPos()
				return { blockPos:getX(), blockPos:getY(), blockPos:getZ() }
			end)
			if not ok or not pos or over.entityHit then
				return
			end
			if not module.first then
				module.first = pos
				Library:notify(string.format("TemplateTool: first corner %d %d %d, now middle-click the second", pos[1], pos[2], pos[3]), 4)
				return
			end
			module:save(module.first, pos)
			module.first = nil
		end)
	end,
	onDisable = function(self)
		if self.connection then
			self.connection:Disconnect()
			self.connection = nil
		end
	end,
})

function modulesByName.TemplateTool:save(a, b)
	local world = Bridge.world()
	local player = Bridge.player()
	if not world or not player then
		return
	end
	local x0, x1 = math.min(a[1], b[1]), math.max(a[1], b[1])
	local y0, y1 = math.min(a[2], b[2]), math.max(a[2], b[2])
	local z0, z1 = math.min(a[3], b[3]), math.max(a[3], b[3])
	local volume = (x1 - x0 + 1) * (y1 - y0 + 1) * (z1 - z0 + 1)
	if volume > 64000 then
		Library:notify("TemplateTool: area too big (" .. volume .. " blocks, max 64000)", 4)
		return
	end
	local forward, right = facingAxes(player)
	local blocks = {}
	for y = y0, y1 do
		for z = z0, z1 do
			for x = x0, x1 do
				local id = blockIdAt(world, x, y, z)
				if id ~= 0 and id ~= 8 and id ~= 9 then
					local rx, rz = x - a[1], z - a[3]
					local front = rx * forward[1] + rz * forward[2]
					local side = rx * right[1] + rz * right[2]
					table.insert(blocks, { pos = { -side, y - y0, front }, id = id })
				end
			end
		end
	end
	if #blocks == 0 then
		Library:notify("TemplateTool: no blocks in that area", 4)
		return
	end
	local name = "Template_" .. os.date("%Y%m%d_%H%M%S")
	pcall(function()
		if makefolder and not isfolder(AUTOBUILD_DIR) then
			makefolder(AUTOBUILD_DIR)
		end
	end)
	writefile(AUTOBUILD_DIR .. "/" .. name .. ".json", game:GetService("HttpService"):JSONEncode({ version = 2, blocks = blocks }))
	table.insert(AUTOBUILD_TEMPLATE_OPTIONS, "file: " .. name)
	Library:notify(string.format("TemplateTool: saved %s (%d blocks)", name, #blocks), 5)
end

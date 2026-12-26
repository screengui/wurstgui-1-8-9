XRAY_ORES = {
	{ "Diamond", { 56 }, Color3.fromRGB(80, 230, 255) },
	{ "Emerald", { 129 }, Color3.fromRGB(60, 230, 100) },
	{ "Gold", { 14 }, Color3.fromRGB(255, 215, 60) },
	{ "Iron", { 15 }, Color3.fromRGB(225, 180, 150) },
	{ "Redstone", { 73, 74 }, Color3.fromRGB(255, 50, 50) },
	{ "Lapis", { 21 }, Color3.fromRGB(40, 80, 230) },
	{ "Coal", { 16 }, Color3.fromRGB(60, 60, 60) },
	{ "Spawner", { 52 }, Color3.fromRGB(200, 80, 255) },
}

function setTerrainFade(state, amount, saved)
	local world = workspace:FindFirstChild("MCWorld")
	local chunks = world and world:FindFirstChild("Chunks")
	if not chunks then
		return
	end
	local function apply(item)
		if item:IsA("BasePart") then
			item.LocalTransparencyModifier = state and amount or 0
		elseif item:IsA("Texture") or item:IsA("Decal") then
			if state then
				if saved[item] == nil then
					saved[item] = item.Transparency
				end
				item.Transparency = math.max(item.Transparency, amount)
			elseif saved[item] ~= nil then
				item.Transparency = saved[item]
			end
		end
	end
	for _, item in ipairs(chunks:GetDescendants()) do
		apply(item)
	end
	return chunks, apply
end

function entityLabel(entity)
	if typeof(entity.getName) == "function" then
		local ok, name = pcall(entity.getName, entity)
		if ok and type(name) == "string" then
			return name
		end
	end
	local meta = getmetatable(entity)
	if type(meta) == "table" and type(meta.__name) == "string" then
		return meta.__name
	end
	return "Entity"
end

function isPlayerEntity(entity)
	local world = Bridge.world()
	if not world or type(world.playerEntities) ~= "table" then
		return false
	end
	for _, candidate in ipairs(world.playerEntities) do
		if candidate == entity then
			return true
		end
	end
	return false
end

HOSTILE_CLASSES = {
	EntityMob = true,
	EntitySlime = true,
	EntityGhast = true,
	EntityDragon = true,
	EntityWither = true,
	EntityGuardian = true,
}

function entityClass(entity)
	local meta = getmetatable(entity)
	local names = {}
	local depth = 0
	while type(meta) == "table" and depth < 16 do
		local name = rawget(meta, "__name")
		if type(name) == "string" then
			names[name] = true
		end
		meta = rawget(meta, "super")
		depth = depth + 1
	end
	return names
end

function entityKind(entity)
	if isPlayerEntity(entity) then
		return "player"
	end
	local names = entityClass(entity)
	for name in pairs(HOSTILE_CLASSES) do
		if names[name] then
			return "hostile"
		end
	end
	return "passive"
end

function entityHealth(entity)
	local ok, value = pcall(entity.getHealth, entity)
	if ok and type(value) == "number" then
		return value
	end
	return nil
end

FRIENDS_FILE = "wurstgui_friends.json"

function loadFriends()
	FRIENDS = {}
	local ok, data = pcall(function()
		return game:GetService("HttpService"):JSONDecode(readfile(FRIENDS_FILE))
	end)
	if ok and type(data) == "table" then
		for _, name in ipairs(data) do
			FRIENDS[string.lower(name)] = name
		end
	end
	return FRIENDS
end

function saveFriends()
	local list = {}
	for _, name in pairs(FRIENDS or {}) do
		table.insert(list, name)
	end
	table.sort(list)
	pcall(function()
		writefile(FRIENDS_FILE, game:GetService("HttpService"):JSONEncode(list))
	end)
end

function playerName(entity)
	local ok, name = pcall(function()
		return entity:getGameProfile():getName()
	end)
	if ok and type(name) == "string" then
		return name
	end
	return nil
end

function isFriend(entity)
	if not FRIENDS then
		loadFriends()
	end
	local name = playerName(entity)
	return name ~= nil and FRIENDS[string.lower(name)] ~= nil
end

function isBotEntity(entity)
	local instance = Bridge.mc()
	local handler = instance and instance:getNetHandler()
	if not handler then
		return false
	end
	local ok, info = pcall(function()
		return handler:getPlayerInfo(entity:getGameProfile():getId())
	end)
	if ok and info == nil then
		return true
	end
	local module = modulesByName["AntiBot"]
	if module and module:get("Invisible") then
		local invisible = pcall(entity.isInvisible, entity) and entity:isInvisible()
		if invisible and (entity.ticksExisted or 100) < 40 then
			return true
		end
	end
	return false
end

function livingTargets(player, range, filter)
	local list = {}
	local entities = Bridge.entities()
	if type(entities) ~= "table" then
		return list
	end
	for _, entity in ipairs(entities) do
		if entity ~= player and Bridge.isLiving(entity) and not entity.isDead then
			local health = entityHealth(entity)
			if health and health > 0 then
				local distance = Bridge.distance(player, entity)
				if distance <= range then
					local kind = entityKind(entity)
					local teammate = false
					if kind == "player" and modulesByName["Teams"] and modulesByName["Teams"].enabled then
						local ok, same = pcall(player.isOnSameTeam, player, entity)
						teammate = ok and same
						if not teammate and modulesByName["Teams"]:get("Name Colour") then
							teammate = sameNameColour(player, entity)
						end
					end
					if not teammate and kind == "player" and isFriend(entity) and not (modulesByName["MidClickFriends"] and modulesByName["MidClickFriends"]:get("Attack Friends")) then
						teammate = true
					end
					if not teammate and kind == "player" and modulesByName["AntiBot"] and modulesByName["AntiBot"].enabled then
						teammate = isBotEntity(entity)
					end
					if not teammate and filter(kind, entity) then
						table.insert(list, { entity = entity, distance = distance, kind = kind })
					end
				end
			end
		end
	end
	table.sort(list, function(a, b)
		return a.distance < b.distance
	end)
	return list
end

function project(position)
	local point, visible = Camera:WorldToViewportPoint(position)
	return Vector2.new(point.X, point.Y), visible, point.Z
end

function findBlockSlot(player)
	local itemBlock = Bridge.module("Game.item.ItemBlock")
	local class = Bridge.module("Util.Class")
	local inventory = player.inventory
	if not itemBlock or not class or not inventory then
		return nil
	end
	local current = inventory:getStackInSlot(inventory.currentItem)
	if current and class.instanceof(current:getItem(), itemBlock) then
		return inventory.currentItem
	end
	for slot = 0, 8 do
		local stack = inventory:getStackInSlot(slot)
		if stack and stack.stackSize > 0 and class.instanceof(stack:getItem(), itemBlock) then
			return slot
		end
	end
	return nil
end

SCAFFOLD_NEIGHBOURS = {
	{ 0, -1, 0, "UP" },
	{ -1, 0, 0, "EAST" },
	{ 1, 0, 0, "WEST" },
	{ 0, 0, -1, "SOUTH" },
	{ 0, 0, 1, "NORTH" },
}

function overlayPool(self, factory)
	self.pool = self.pool or {}
	self.used = 0
	return function()
		self.used = self.used + 1
		local entry = self.pool[self.used]
		if not entry then
			entry = factory()
			self.pool[self.used] = entry
		end
		return entry
	end
end

function hideUnused(self, hide)
	for index = self.used + 1, #(self.pool or {}) do
		hide(self.pool[index])
	end
end

function destroyPool(self, destroy)
	for _, entry in ipairs(self.pool or {}) do
		pcall(destroy, entry)
	end
	self.pool = {}
end

function distanceColor(distance)
	local t = math.clamp(distance / 60, 0, 1)
	return Color3.fromRGB(255 * (1 - t), 255 * t, 0)
end

function kindWanted(module, kind)
	if kind == "player" then
		return module:get("Players")
	end
	return module:get("Mobs")
end

function blockIdAt(world, x, y, z)
	local blockModule = Bridge.module("Game.block.Block")
	local block = world:getBlock(x, y, z)
	if not blockModule or not block then
		return 0
	end
	return blockModule.getIdFromBlock(block)
end

function blockMetaAt(world, x, y, z)
	local ok, state = pcall(world.getBlockState, world, x, y, z)
	if ok and type(state) == "number" then
		return state % 16
	end
	return 0
end

function isLiquidAt(world, x, y, z)
	local id = blockIdAt(world, x, y, z)
	return id >= 8 and id <= 11
end

INPUT_HOOKS = setmetatable({}, { __mode = "k" })

function overrideInput(player, fn)
	local input = player and player.movementInput
	if not input then
		return nil
	end
	local list = INPUT_HOOKS[input]
	if not list then
		list = {}
		INPUT_HOOKS[input] = list
	end
	local handle = { input = input, fn = fn }
	table.insert(list, handle)
	input.updatePlayerMoveState = function(self)
		local original = getmetatable(self).__index.updatePlayerMoveState
		if original then
			original(self)
		end
		for _, entry in ipairs(INPUT_HOOKS[self] or {}) do
			local ok, err = pcall(entry.fn, self)
			if not ok then
				warn("[wurst] input hook: " .. tostring(err))
			end
		end
	end
	return handle
end

function releaseInput(handle)
	if not handle then
		return
	end
	local input = handle.input or handle
	local list = INPUT_HOOKS[input]
	if list and handle.fn then
		for index = #list, 1, -1 do
			if list[index] == handle then
				table.remove(list, index)
			end
		end
	end
	if not handle.fn or not list or #list == 0 then
		INPUT_HOOKS[input] = nil
		input.updatePlayerMoveState = nil
	end
end

function inputStale(player, handle)
	return not handle or not player or handle.input ~= player.movementInput
end

function itemId(stack)
	local itemModule = Bridge.module("Game.item.Item")
	if not stack or not itemModule then
		return nil
	end
	local ok, id = pcall(itemModule.getIdFromItem, stack:getItem())
	if ok then
		return id
	end
	return nil
end

CROPS = {
	[59] = 7,
	[141] = 7,
	[142] = 7,
	[115] = 3,
}

SEEDS = {
	[295] = 60,
	[391] = 60,
	[392] = 60,
	[372] = 88,
}

function boxPool(self, folder)
	self.boxes = self.boxes or {}
	local used = 0
	return function(cframe, size, color)
		used = used + 1
		local box = self.boxes[used]
		if not box then
			box = new("BoxHandleAdornment", {
				Adornee = workspace.Terrain,
				AlwaysOnTop = true,
				ZIndex = 1,
				Transparency = 0.55,
				Parent = folder,
			})
			self.boxes[used] = box
		end
		box.CFrame = cframe
		box.Size = size
		box.Color3 = color
		box.Visible = true
	end, function()
		for index = used + 1, #self.boxes do
			self.boxes[index].Visible = false
		end
		return used
	end
end

Pilot = {}

function Pilot.start(module)
	module.pilot = { forward = 0, jump = false }
	local player = Bridge.player()
	module.pilotInput = overrideInput(player, function(input)
		input.moveForward = module.pilot.forward
		input.moveStrafe = 0
		if module.pilot.jump then
			input.jump = true
		end
	end)
end

function Pilot.ensure(module)
	local player = Bridge.player()
	if player and inputStale(player, module.pilotInput) then
		releaseInput(module.pilotInput)
		Pilot.start(module)
	end
end

function Pilot.stop(module)
	releaseInput(module.pilotInput)
	module.pilotInput = nil
	module.pilot = nil
end

function Pilot.idle(module)
	if module.pilot then
		module.pilot.forward = 0
		module.pilot.jump = false
	end
end

function Pilot.face(player, x, y, z)
	local dx = x - player.posX
	local dz = z - player.posZ
	player.rotationYaw = math.deg(math.atan2(dz, dx)) - 90
	if y then
		local dy = y - (player.posY + 1.62)
		player.rotationPitch = -math.deg(math.atan2(dy, math.sqrt(dx * dx + dz * dz)))
	end
end

PATH_SOLID_CACHE = {}
PATH_DANGER = { [10] = true, [11] = true, [51] = true, [81] = true, [30] = true, [119] = true, [90] = true }
PATH_TALL = { [85] = true, [113] = true, [139] = true, [107] = true, [183] = true, [184] = true, [185] = true, [186] = true, [187] = true, [188] = true, [189] = true, [190] = true, [191] = true, [192] = true }

function pathBlockInfo(id)
	local cached = PATH_SOLID_CACHE[id]
	if cached then
		return cached
	end
	local solid, liquid = id ~= 0, false
	pcall(function()
		local material = Bridge.module("Game.block.Block").getBlockById(id):getMaterial()
		solid = material:blocksMovement()
		liquid = material:isLiquid()
	end)
	cached = { solid = solid, liquid = liquid }
	PATH_SOLID_CACHE[id] = cached
	return cached
end

function pathId(world, x, y, z)
	local ok, state = pcall(world.getBlockState, world, x, y, z)
	if ok and type(state) == "number" then
		return math.floor(state / 16)
	end
	return blockIdAt(world, x, y, z)
end

function pathPassable(world, x, y, z, opts)
	local id = pathId(world, x, y, z)
	if PATH_DANGER[id] or PATH_TALL[id] then
		return false, 0
	end
	local info = pathBlockInfo(id)
	if not info.solid then
		return true, info.liquid and 1.5 or 0
	end
	if opts and opts.breakable and opts.breakable(id) then
		return true, opts.breakCost or 4
	end
	return false, 0
end

function pathStandable(world, x, y, z, opts)
	local feet, feetCost = pathPassable(world, x, y, z, opts)
	if not feet then
		return false, 0
	end
	local head, headCost = pathPassable(world, x, y + 1, z, opts)
	if not head then
		return false, 0
	end
	local below = pathId(world, x, y - 1, z)
	if PATH_DANGER[below] or PATH_TALL[below] then
		return false, 0
	end
	local belowInfo = pathBlockInfo(below)
	local feetId = pathId(world, x, y, z)
	local swimming = pathBlockInfo(feetId).liquid
	if not belowInfo.solid and not belowInfo.liquid and not swimming then
		return false, 0
	end
	return true, feetCost + headCost + (swimming and 1.5 or 0)
end

function pathFind(world, start, goal, reach, opts)
	opts = opts or {}
	local limit = opts.limit or 1500
	local function key(x, y, z)
		return x .. "," .. y .. "," .. z
	end
	local function heuristic(x, y, z)
		return math.sqrt((x - goal[1]) ^ 2 + (y - goal[2]) ^ 2 + (z - goal[3]) ^ 2)
	end
	local function done(x, y, z)
		local dx, dy, dz = x + 0.5 - (goal[1] + 0.5), y + 1.62 - (goal[2] + 0.5), z + 0.5 - (goal[3] + 0.5)
		return math.sqrt(dx * dx + dy * dy + dz * dz) <= reach
	end
	local heap = {}
	local function push(node)
		table.insert(heap, node)
		local i = #heap
		while i > 1 do
			local parent = math.floor(i / 2)
			if heap[parent].f <= heap[i].f then
				break
			end
			heap[parent], heap[i] = heap[i], heap[parent]
			i = parent
		end
	end
	local function pop()
		local top = heap[1]
		local last = table.remove(heap)
		if #heap > 0 then
			heap[1] = last
			local i = 1
			while true do
				local l, r, smallest = i * 2, i * 2 + 1, i
				if l <= #heap and heap[l].f < heap[smallest].f then
					smallest = l
				end
				if r <= #heap and heap[r].f < heap[smallest].f then
					smallest = r
				end
				if smallest == i then
					break
				end
				heap[i], heap[smallest] = heap[smallest], heap[i]
				i = smallest
			end
		end
		return top
	end
	local startY = start[2]
	if not pathStandable(world, start[1], startY, start[3], opts) then
		for drop = 1, 24 do
			if pathStandable(world, start[1], startY - drop, start[3], opts) then
				startY = startY - drop
				break
			end
		end
	end
	local first = { x = start[1], y = startY, z = start[3], g = 0 }
	first.f = heuristic(first.x, first.y, first.z)
	push(first)
	local best = { [key(first.x, first.y, first.z)] = 0 }
	local closest, closestH = first, first.f
	local expanded = 0
	local dirs = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
	while #heap > 0 and expanded < limit do
		local node = pop()
		expanded = expanded + 1
		if done(node.x, node.y, node.z) then
			closest = node
			closestH = 0
			break
		end
		local h = heuristic(node.x, node.y, node.z)
		if h < closestH then
			closest, closestH = node, h
		end
		for _, dir in ipairs(dirs) do
			local nx, nz = node.x + dir[1], node.z + dir[2]
			local diagonal = dir[1] ~= 0 and dir[2] ~= 0
			local diagonalOk = true
			if diagonal then
				diagonalOk = pathPassable(world, node.x + dir[1], node.y, node.z) and pathPassable(world, node.x + dir[1], node.y + 1, node.z)
					and pathPassable(world, node.x, node.y, node.z + dir[2]) and pathPassable(world, node.x, node.y + 1, node.z + dir[2])
			end
			if diagonalOk then
				local step = diagonal and 1.414 or 1
				local candidates = {}
				local ok, extra = pathStandable(world, nx, node.y, nz, opts)
				if ok then
					table.insert(candidates, { node.y, step + extra })
				else
					local up, upExtra = pathStandable(world, nx, node.y + 1, nz, opts)
					if not diagonal and up and pathPassable(world, node.x, node.y + 2, node.z, opts) then
						table.insert(candidates, { node.y + 1, step + 1 + upExtra })
					end
					if pathPassable(world, nx, node.y, nz, opts) and pathPassable(world, nx, node.y + 1, nz, opts) then
						for drop = 1, 3 do
							local down, downExtra = pathStandable(world, nx, node.y - drop, nz, opts)
							if down then
								table.insert(candidates, { node.y - drop, step + drop * 0.5 + downExtra })
								break
							end
							if not pathPassable(world, nx, node.y - drop, nz, opts) then
								break
							end
						end
					end
				end
				for _, candidate in ipairs(candidates) do
					local ny = candidate[1]
					local g = node.g + candidate[2]
					local k = key(nx, ny, nz)
					if not best[k] or g < best[k] then
						best[k] = g
						push({ x = nx, y = ny, z = nz, g = g, f = g + heuristic(nx, ny, nz) * 1.1, parent = node })
					end
				end
			end
		end
	end
	local path = {}
	local node = closest
	while node do
		table.insert(path, 1, { node.x, node.y, node.z })
		node = node.parent
	end
	return path, closestH == 0
end

function Pilot.navigate(module, player, x, y, z, reach, opts)
	local world = Bridge.world()
	if not world or not module.pilot then
		return "failed"
	end
	local goal = { math.floor(x), math.floor(y), math.floor(z) }
	local nav = module.nav
	local eyeDistance = math.sqrt((x - player.posX) ^ 2 + (y - player.posY - 1.62) ^ 2 + (z - player.posZ) ^ 2)
	if eyeDistance <= reach then
		module.pilot.forward = 0
		module.pilot.jump = player:isInWater()
		module.nav = nil
		return "arrived"
	end
	local feet = { math.floor(player.posX), math.floor(player.posY + 0.01), math.floor(player.posZ) }
	local moved = nav and (math.abs(nav.goal[1] - goal[1]) + math.abs(nav.goal[2] - goal[2]) + math.abs(nav.goal[3] - goal[3])) > 2
	if not nav or moved or nav.replan then
		local path, complete = pathFind(world, feet, goal, reach, opts)
		nav = {
			goal = goal,
			path = path,
			complete = complete,
			index = math.min(2, #path),
			best = math.huge,
			since = os.clock(),
			replans = (nav and not moved) and (nav.replans + 1) or 0,
			built = os.clock(),
		}
		module.nav = nav
		if #path <= 1 and not complete then
			if nav.replans > 3 then
				module.nav = nil
				return "failed"
			end
			nav.replan = true
			module.pilot.forward = 0
			return "moving"
		end
	end
	local node = nav.path[nav.index]
	if not node then
		nav.replan = true
		return "moving"
	end
	local tx, tz = node[1] + 0.5, node[3] + 0.5
	local flat = math.sqrt((tx - player.posX) ^ 2 + (tz - player.posZ) ^ 2)
	if flat < 0.35 and math.abs(player.posY - node[2]) < 1.2 then
		nav.index = nav.index + 1
		nav.best = math.huge
		nav.since = os.clock()
		if nav.index > #nav.path then
			nav.replan = true
		end
		return "moving"
	end
	if flat < nav.best - 0.05 then
		nav.best = flat
		nav.since = os.clock()
	end
	local inWater = player:isInWater()
	Pilot.face(player, tx, nil, tz)
	module.pilot.forward = 1
	module.pilot.jump = inWater or node[2] > player.posY + 0.4 or (player.isCollidedHorizontally and flat > 0.4)
	local stuckFor = os.clock() - nav.since
	if stuckFor > 1.2 and opts and opts.breakable then
		for _, dy in ipairs({ 0, 1 }) do
			local id = pathId(world, node[1], node[2] + dy, node[3])
			if id ~= 0 and opts.breakable(id) then
				module.pilot.forward = 0
				Pilot.face(player, node[1] + 0.5, node[2] + dy + 0.5, node[3] + 0.5)
				digTick(module, node[1], node[2] + dy, node[3])
				nav.since = os.clock() - 1.2
				return "moving"
			end
		end
	end
	if stuckFor > 2.5 or os.clock() - nav.built > 8 then
		nav.replan = true
	end
	if math.abs(player.posY - node[2]) > 3 then
		nav.replan = true
	end
	return "moving"
end

function Pilot.go(module, player, x, y, z, stopDistance, opts)
	local dx = x - player.posX
	local dz = z - player.posZ
	local flat = math.sqrt(dx * dx + dz * dz)
	if flat <= stopDistance then
		module.pilot.forward = 0
		module.pilot.jump = player:isInWater()
		module.nav = nil
		return true
	end
	if flat > 2 or math.abs(y - player.posY) > 1.5 then
		local result = Pilot.navigate(module, player, x, y, z, math.max(stopDistance, 1), opts)
		if result ~= "failed" then
			return result == "arrived"
		end
	end
	Pilot.face(player, x, nil, z)
	module.pilot.forward = 1
	module.pilot.jump = player.isCollidedHorizontally or player:isInWater() or (y > player.posY + 0.6 and flat < 2)
	return false
end

function nearbyItems(player, radius, filter)
	local list = {}
	local entities = Bridge.entities()
	if type(entities) ~= "table" then
		return list
	end
	for _, entity in ipairs(entities) do
		if not entity.isDead and entityClass(entity).EntityItem then
			local distance = Bridge.distance(player, entity)
			if distance <= radius and (not filter or filter(entity)) then
				table.insert(list, { entity = entity, distance = distance })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.distance < b.distance
	end)
	return list
end

function inventoryHasSpace(player)
	local ok, result = pcall(function()
		local inventory = player.inventory
		for slot = 0, 35 do
			if inventory:getStackInSlot(slot) == nil then
				return true
			end
		end
		return false
	end)
	return not ok or result
end

function blockReset(module, enable)
	local instance = Bridge.mc()
	local controller = instance and instance.playerController
	if not controller then
		return
	end
	if enable then
		module.digController = controller
		controller.resetBlockRemoving = function() end
	elseif module.digController then
		local dig = module.digController
		dig.resetBlockRemoving = nil
		Bridge.run(function()
			dig:resetBlockRemoving()
		end)
		module.digController = nil
	end
end

function digTick(module, x, y, z)
	local instance = Bridge.mc()
	local player = Bridge.player()
	local facing = Bridge.module("Game.util.EnumFacing")
	if not instance or not player or not facing then
		return
	end
	Bridge.run(function()
		if instance.playerController:onPlayerDamageBlock(x, y, z, facing.UP) then
			player:swingItem()
		end
	end)
end

LOG_IDS = { [17] = true, [162] = true }

function findHotbar(player, predicate)
	local inventory = player.inventory
	for slot = 0, 8 do
		local stack = inventory:getStackInSlot(slot)
		if stack and stack.stackSize > 0 and predicate(stack) then
			return slot, stack
		end
	end
	return nil
end

function isInstance(stack, path)
	local class = Bridge.module("Util.Class")
	local target = Bridge.module(path)
	if not class or not target or not stack then
		return false
	end
	local ok, result = pcall(class.instanceof, stack:getItem(), target)
	return ok and result
end

function holdUse(state)
	local instance = Bridge.mc()
	local binding = instance and instance.gameSettings.keyBindUseItem
	if not binding then
		return
	end
	if state then
		binding.isKeyDown = function()
			return true
		end
	else
		binding.isKeyDown = nil
	end
end

Bridge.attackHooks = {}

function Bridge.refreshAttackHook()
	local instance = Bridge.mc()
	local controller = instance and instance.playerController
	if not controller then
		return
	end
	local any = next(Bridge.attackHooks) ~= nil
	local installed = rawget(controller, "attackEntity")
	if any and not installed then
		local original = getmetatable(controller).__index.attackEntity
		controller.attackEntity = function(pc, player, target)
			local hooks = {}
			for _, hook in pairs(Bridge.attackHooks) do
				table.insert(hooks, hook)
			end
			table.sort(hooks, function(a, b)
				return (a.order or 0) < (b.order or 0)
			end)
			for _, hook in ipairs(hooks) do
				if hook.pre then
					pcall(hook.pre, pc, player, target)
				end
			end
			local result = original(pc, player, target)
			for _, hook in ipairs(hooks) do
				if hook.post then
					pcall(hook.post, pc, player, target)
				end
			end
			return result
		end
	elseif not any and installed then
		controller.attackEntity = nil
	end
end

function Bridge.setAttackHook(name, hook)
	Bridge.attackHooks[name] = hook
	Bridge.refreshAttackHook()
end

WAYPOINT_FILE = "wurstgui_waypoints.json"

function loadWaypoints()
	local key = tostring(game.PlaceId)
	if not readfile_f or not isfile_f or not isfile_f(WAYPOINT_FILE) then
		return {}, {}
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(readfile_f(WAYPOINT_FILE))
	end)
	if not ok or type(data) ~= "table" then
		return {}, {}
	end
	data[key] = data[key] or {}
	return data[key], data
end

function saveWaypoints(list, all)
	if not writefile_f then
		return
	end
	all = all or {}
	all[tostring(game.PlaceId)] = list
	pcall(function()
		writefile_f(WAYPOINT_FILE, HttpService:JSONEncode(all))
	end)
end

function placeBlockAt(instance, player, world, x, y, z, wantedSlot)
	local facing = Bridge.module("Game.util.EnumFacing")
	local vec3 = Bridge.module("Game.util.Vec3")
	if not facing or not vec3 or not world:isAirBlock(x, y, z) then
		return false
	end
	for _, offset in ipairs(SCAFFOLD_NEIGHBOURS_ALL) do
		local nx, ny, nz = x + offset[1], y + offset[2], z + offset[3]
		if not world:isAirBlock(nx, ny, nz) and not isLiquidAt(world, nx, ny, nz) then
			local slot = wantedSlot or findBlockSlot(player)
			if not slot then
				return false
			end
			local inventory = player.inventory
			local previous = inventory.currentItem
			inventory.currentItem = slot
			local stack = inventory:getStackInSlot(slot)
			local hit = vec3.new(nx + 0.5 - offset[1] * 0.5, ny + 0.5 - offset[2] * 0.5, nz + 0.5 - offset[3] * 0.5)
			local placed = instance.playerController:onPlayerRightClick(player, world, stack, nx, ny, nz, facing[offset[4]], hit)
			if placed then
				player:swingItem()
			end
			inventory.currentItem = previous
			return placed
		end
	end
	return false
end

SCAFFOLD_NEIGHBOURS_ALL = {
	{ 0, -1, 0, "UP" },
	{ -1, 0, 0, "EAST" },
	{ 1, 0, 0, "WEST" },
	{ 0, 0, -1, "SOUTH" },
	{ 0, 0, 1, "NORTH" },
	{ 0, 1, 0, "DOWN" },
}

function facingAxes(player)
	local yaw = ((player.rotationYaw or 0) % 360 + 360) % 360
	local dirs = { { 0, 1 }, { -1, 0 }, { 0, -1 }, { 1, 0 } }
	local index = math.floor((yaw + 45) / 90) % 4 + 1
	local forward = dirs[index]
	local right = { -forward[2], forward[1] }
	return forward, right
end

function makeBlockEsp(def)
	return Module.new({
		name = def.name,
		category = "Render",
		desc = def.desc,
		settings = {
			{ kind = "slider", name = "Range", default = def.range or 32, min = 8, max = 64, step = 4 },
		},
		onEnable = function(self)
			if not isMinecraft() then
				error("minecraft only")
			end
			self.folder = new("Folder", { Name = def.name, Parent = espFolder })
			self.timer = 0
		end,
		onTick = function(self, delta)
			self.timer = self.timer - delta
			if self.timer > 0 then
				return
			end
			self.timer = 1.5
			local world = Bridge.world()
			local player = Bridge.player()
			if not world or not player then
				return
			end
			local range = self:get("Range")
			local px0, py0, pz0 = math.floor(player.posX), math.floor(player.posY), math.floor(player.posZ)
			local draw, finish = boxPool(self, self.folder)
			local scale = Bridge.scale
			local count = 0
			for x = px0 - range, px0 + range do
				for z = pz0 - range, pz0 + range do
					for y = math.max(py0 - range, 0), math.min(py0 + range, 255) do
						if def.ids[blockIdAt(world, x, y, z)] and count < 600 then
							count = count + 1
							draw(CFrame.new((x + 0.5) * scale, (y + 0.5) * scale, (z + 0.5) * scale), Vector3.new(scale, scale, scale), def.color)
						end
					end
				end
			end
			finish()
			self.count = count
		end,
		onDisable = function(self)
			if self.folder then
				self.folder:Destroy()
				self.folder = nil
			end
			self.boxes = {}
		end,
	})
end

Bridge.sendHooks = {}

function Bridge.refreshSendHook()
	local instance = Bridge.mc()
	local handler = instance and instance:getNetHandler()
	if not handler then
		return
	end
	local any = next(Bridge.sendHooks) ~= nil
	local installed = rawget(handler, "addToSendQueue")
	if any and (not installed or Bridge.sendHandler ~= handler) then
		local original = getmetatable(handler).__index.addToSendQueue
		Bridge.sendOriginal = original
		handler.addToSendQueue = function(nh, packet, ...)
			local meta = getmetatable(packet)
			local name = meta and meta.__name
			if type(name) ~= "string" then
				name = ""
			end
			for _, hook in pairs(Bridge.sendHooks) do
				local ok, result = pcall(hook, packet, name)
				if ok and result == false then
					return
				end
			end
			return original(nh, packet, ...)
		end
		Bridge.sendHandler = handler
	elseif not any and installed and Bridge.sendHandler == handler then
		handler.addToSendQueue = nil
		Bridge.sendHandler = nil
	end
end

function Bridge.setSendHook(name, hook)
	Bridge.sendHooks[name] = hook
	Bridge.refreshSendHook()
end

Bridge.soundHooks = {}

function Bridge.refreshSoundHook()
	local instance = Bridge.mc()
	local handler = instance and instance:getNetHandler()
	if not handler then
		return
	end
	local any = next(Bridge.soundHooks) ~= nil
	if any and (not rawget(handler, "handleSoundEffect") or Bridge.soundHandler ~= handler) then
		local original = getmetatable(handler).__index.handleSoundEffect
		handler.handleSoundEffect = function(nh, packet, ...)
			for _, hook in pairs(Bridge.soundHooks) do
				pcall(hook, packet)
			end
			return original(nh, packet, ...)
		end
		Bridge.soundHandler = handler
	elseif not any and Bridge.soundHandler == handler then
		handler.handleSoundEffect = nil
		Bridge.soundHandler = nil
	end
end

function Bridge.setSoundHook(name, hook)
	Bridge.soundHooks[name] = hook
	Bridge.refreshSoundHook()
end

function Bridge.sendRaw(packet)
	local instance = Bridge.mc()
	local handler = instance and instance:getNetHandler()
	local original = Bridge.sendOriginal or (handler and getmetatable(handler).__index.addToSendQueue)
	if handler and original then
		original(handler, packet)
	end
end

Bridge.rotationSpoofs = {}

function Bridge.setRotationSpoof(name, fn)
	Bridge.rotationSpoofs[name] = fn
	if next(Bridge.rotationSpoofs) then
		Bridge.setSendHook("RotationSpoof", function(packet, packetName)
			if packetName == "C05PacketPlayerLook" or packetName == "C06PacketPlayerPosLook" then
				for _, spoof in pairs(Bridge.rotationSpoofs) do
					local yaw, pitch = spoof(packet.yaw, packet.pitch)
					packet.yaw, packet.pitch = yaw or packet.yaw, pitch or packet.pitch
				end
			end
		end)
	else
		Bridge.setSendHook("RotationSpoof", nil)
	end
end

function Bridge.renderOffset()
	local origin = Bridge.module("Roblox.Render.RenderOrigin")
	local instance = Bridge.mc()
	local renderer = instance and instance.entityRenderer
	return origin and origin.ox or 0, renderer and renderer.cameraYOffset or 0, origin and origin.oz or 0
end

function Bridge.renderPosition(x, y, z)
	local ox, oy, oz = Bridge.renderOffset()
	return Vector3.new((x - ox) * Bridge.scale, (y + oy) * Bridge.scale, (z - oz) * Bridge.scale)
end

function Bridge.sendLook(yaw, pitch)
	local player = Bridge.player()
	local packets = Bridge.module("Game.network.play.client.C03PacketPlayer")
	if player and packets then
		local packet = packets.C05PacketPlayerLook.new(yaw, pitch, player.onGround)
		player.sendQueue:addToSendQueue(packet)
	end
end


function nameColourOf(entity)
	local ok, name = pcall(function()
		return entity:getDisplayName():getFormattedText()
	end)
	if ok and type(name) == "string" then
		local code = string.match(name, "\194\167([0-9a-f])")
		return code
	end
	return nil
end

function sameNameColour(player, entity)
	local a, b = nameColourOf(player), nameColourOf(entity)
	return a ~= nil and a == b
end

function hudPanel(name, anchor, position)
	local frame = new("Frame", {
		Name = name,
		BorderSizePixel = 0,
		AnchorPoint = anchor,
		Position = position,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		Parent = hudRoot,
	})
	stroke(frame)
	padding(frame, px(3), px(3), px(2), px(2))
	local text = label({
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "",
		Parent = frame,
	})
	Library:paint(function()
		if not frame.Parent then
			return false
		end
		frame.BackgroundColor3 = Theme.bg
		frame.BackgroundTransparency = alpha(1)
		text.TextColor3 = Theme.text
	end)
	return frame, text
end

function resetEngineHooks()
	local instance = Bridge.mc()
	if not instance then
		return
	end
	local function clear(object, keys)
		if type(object) ~= "table" then
			return
		end
		for _, key in ipairs(keys) do
			if rawget(object, key) ~= nil and type(rawget(object, key)) == "function" then
				rawset(object, key, nil)
			end
		end
	end
	local player = instance.thePlayer
	if player then
		clear(player, { "moveEntity", "onUpdate", "jump", "sendChatMessage", "rayTrace", "onLivingUpdate", "isSneaking", "isPushedByWater", "isPotionActive", "applyEntityCollision", "addVelocity" })
		clear(player.movementInput, { "updatePlayerMoveState" })
	end
	clear(instance.playerController, { "attackEntity", "resetBlockRemoving", "getBlockReachDistance", "onPlayerDamageBlock", "extendedReach" })
	pcall(function()
		clear(instance:getNetHandler(), { "addToSendQueue", "handlePlayerPosLook", "handleSoundEffect", "handleExplosion", "handleEntityVelocity", "handleEffect" })
	end)
	pcall(function()
		clear(instance.ingameGUI, { "renderScoreboard", "renderPortal" })
		clear(instance.ingameGUI:getChatGUI(), { "printChatMessage" })
	end)
	clear(instance.theWorld, { "getCelestialAngle", "getRainStrength", "rayTraceBlocks" })
	pcall(function()
		for _, entity in ipairs(instance.theWorld.loadedEntityList) do
			clear(entity, { "getCollisionBorderSize" })
		end
	end)
	clear(instance.entityRenderer, { "updateFogColor", "setupCameraTransform", "getFOVModifier", "hurtCameraEffect", "setupFog", "orientCamera" })
	pcall(function()
		local blocks = Bridge.module("Game.block.Block")
		clear(blocks.getBlockById(81), { "getCollisionBoundingBox" })
		for _, id in ipairs({ 79, 174 }) do
			local block = blocks.getBlockById(id)
			if block and block.slipperiness ~= 0.98 then
				block.slipperiness = 0.98
			end
		end
	end)
	pcall(function()
		clear(instance.renderGlobal.skyRenderer, { "drawSkyPlane", "drawLowerPlane", "drawSunriseFan" })
	end)
	pcall(function()
		local settings = instance.gameSettings
		for _, name in ipairs({ "keyBindUseItem", "keyBindAttack", "keyBindJump", "keyBindSneak", "keyBindForward", "keyBindBack", "keyBindLeft", "keyBindRight", "keyBindSprint" }) do
			clear(settings[name], { "isKeyDown", "isPressed" })
		end
	end)
end

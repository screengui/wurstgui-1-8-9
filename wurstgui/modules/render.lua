Module.new({
	name = "Fullbright",
	category = "Render",
	desc = "Removes darkness. Uses the gamma setting in Minecraft mode.",
	settings = {
		{ kind = "slider", name = "Gamma", default = 10, min = 1, max = 100, step = 1 },
	},
	onEnable = function(self)
		local settings = Bridge.settings()
		if settings then
			self.savedGamma = settings.gammaSetting
			return
		end
		self.saved = {
			Brightness = Lighting.Brightness,
			ClockTime = Lighting.ClockTime,
			Ambient = Lighting.Ambient,
			OutdoorAmbient = Lighting.OutdoorAmbient,
			GlobalShadows = Lighting.GlobalShadows,
		}
	end,
	onTick = function(self)
		local settings = Bridge.settings()
		if settings then
			settings.gammaSetting = self:get("Gamma")
			return
		end
		Lighting.Brightness = 3
		Lighting.ClockTime = 14
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.fromRGB(178, 178, 178)
		Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
	end,
	onDisable = function(self)
		local settings = Bridge.settings()
		if settings then
			settings.gammaSetting = self.savedGamma or 0.5
			return
		end
		for key, value in pairs(self.saved or {}) do
			pcall(function()
				Lighting[key] = value
			end)
		end
	end,
})

Module.new({
	name = "NoFog",
	category = "Render",
	desc = "Clears distance fog and atmosphere haze.",
	onEnable = function(self)
		self.savedStart = Lighting.FogStart
		self.savedEnd = Lighting.FogEnd
		self.atmos = {}
		for _, item in ipairs(Lighting:GetChildren()) do
			if item:IsA("Atmosphere") then
				self.atmos[item] = item.Density
				item.Density = 0
			end
		end
	end,
	onTick = function()
		Lighting.FogStart = 0
		Lighting.FogEnd = 1e6
	end,
	onDisable = function(self)
		Lighting.FogStart = self.savedStart or 0
		Lighting.FogEnd = self.savedEnd or 100000
		for item, density in pairs(self.atmos or {}) do
			if item.Parent then
				item.Density = density
			end
		end
	end,
})

Module.new({
	name = "ZoomFOV",
	category = "Render",
	desc = "Locks the field of view.",
	settings = {
		{ kind = "slider", name = "FOV", default = 90, min = 30, max = 120, step = 1 },
	},
	onEnable = function(self)
		local settings = Bridge.settings()
		if settings then
			self.savedFov = settings.fovSetting
		end
	end,
	onTick = function(self)
		local settings = Bridge.settings()
		if settings then
			settings.fovSetting = self:get("FOV")
			return
		end
		Camera.FieldOfView = self:get("FOV")
	end,
	onDisable = function(self)
		local settings = Bridge.settings()
		if settings then
			settings.fovSetting = self.savedFov or 70
			return
		end
		Camera.FieldOfView = 70
	end,
})

Module.new({
	name = "XRay",
	category = "Render",
	desc = "Highlights ores through walls. Fade Terrain also makes the world see-through.",
	settings = {
		{ kind = "slider", name = "Range", default = 24, min = 8, max = 48, step = 1 },
		{ kind = "slider", name = "Max Boxes", default = 250, min = 25, max = 600, step = 25 },
		{ kind = "toggle", name = "Diamond", default = true },
		{ kind = "toggle", name = "Emerald", default = true },
		{ kind = "toggle", name = "Gold", default = true },
		{ kind = "toggle", name = "Iron", default = true },
		{ kind = "toggle", name = "Redstone", default = true },
		{ kind = "toggle", name = "Lapis", default = true },
		{ kind = "toggle", name = "Coal", default = false },
		{ kind = "toggle", name = "Spawner", default = true },
		{ kind = "toggle", name = "Fade Terrain", default = false },
		{ kind = "slider", name = "Transparency", default = 0.75, min = 0.1, max = 1, step = 0.05 },
	},
	onEnable = function(self)
		self.saved = {}
		self.boxes = {}
		self.timer = 0
		if not isMinecraft() then
			local character = LocalPlayer.Character
			for _, part in ipairs(workspace:GetDescendants()) do
				if part:IsA("BasePart") and not (character and part:IsDescendantOf(character)) then
					self.saved[part] = part.LocalTransparencyModifier
					part.LocalTransparencyModifier = self:get("Transparency")
				end
			end
			return
		end
		if not Bridge.world() then
			error("no minecraft world yet")
		end
		self.folder = new("Folder", { Name = "XRay", Parent = espFolder })
		self:onChanged()
	end,
	onChanged = function(self)
		if not self.enabled then
			return
		end
		if not isMinecraft() then
			for part in pairs(self.saved or {}) do
				if part.Parent then
					part.LocalTransparencyModifier = self:get("Transparency")
				end
			end
			return
		end
		self:clean()
		if self:get("Fade Terrain") then
			local chunks, apply = setTerrainFade(true, self:get("Transparency"), self.saved)
			if chunks then
				self:bind(chunks.DescendantAdded:Connect(apply))
			end
			self.faded = true
		elseif self.faded then
			setTerrainFade(false, 0, self.saved)
			self.saved = {}
			self.faded = false
		end
		self.timer = 0
	end,
	onTick = function(self, delta)
		if not isMinecraft() then
			return
		end
		self.timer = self.timer - delta
		if self.timer > 0 then
			return
		end
		self.timer = 1
		local world = Bridge.world()
		local player = Bridge.player()
		local blockModule = Bridge.module("Game.block.Block")
		if not world or not player or not blockModule then
			return
		end
		local wanted = {}
		for _, ore in ipairs(XRAY_ORES) do
			if self:get(ore[1]) then
				for _, id in ipairs(ore[2]) do
					wanted[id] = ore[3]
				end
			end
		end
		local range = self:get("Range")
		local px0 = math.floor(player.posX)
		local py0 = math.floor(player.posY)
		local pz0 = math.floor(player.posZ)
		local found = {}
		for x = px0 - range, px0 + range do
			for z = pz0 - range, pz0 + range do
				for y = math.max(py0 - range, 0), math.min(py0 + range, 255) do
					local block = world:getBlock(x, y, z)
					local color = block and wanted[blockModule.getIdFromBlock(block)]
					if color then
						local dist = (x - px0) ^ 2 + (y - py0) ^ 2 + (z - pz0) ^ 2
						table.insert(found, { x, y, z, color, dist })
					end
				end
			end
		end
		table.sort(found, function(a, b)
			return a[5] < b[5]
		end)
		local scale = Bridge.scale
		local limit = math.min(#found, self:get("Max Boxes"))
		for index = 1, limit do
			local entry = found[index]
			local box = self.boxes[index]
			if not box then
				box = new("BoxHandleAdornment", {
					Adornee = workspace.Terrain,
					AlwaysOnTop = true,
					ZIndex = 1,
					Transparency = 0.45,
					Size = Vector3.new(scale, scale, scale) * 0.98,
					Parent = self.folder,
				})
				self.boxes[index] = box
			end
			box.CFrame = CFrame.new((entry[1] + 0.5) * scale, (entry[2] + 0.5) * scale, (entry[3] + 0.5) * scale)
			box.Color3 = entry[4]
			box.Visible = true
		end
		for index = limit + 1, #self.boxes do
			self.boxes[index].Visible = false
		end
		self.count = #found
	end,
	onDisable = function(self)
		if not isMinecraft() then
			for part, value in pairs(self.saved or {}) do
				if part.Parent then
					part.LocalTransparencyModifier = value or 0
				end
			end
			self.saved = {}
			return
		end
		if self.faded then
			setTerrainFade(false, 0, self.saved)
			self.faded = false
		end
		self.saved = {}
		if self.folder then
			self.folder:Destroy()
			self.folder = nil
		end
		self.boxes = {}
	end,
})

Module.new({
	name = "EntityESP",
	category = "Render",
	desc = "2D boxes and distance labels for players and mobs.",
	settings = {
		{ kind = "toggle", name = "Players", default = true },
		{ kind = "toggle", name = "Mobs", default = true },
		{ kind = "toggle", name = "Names", default = true },
		{ kind = "slider", name = "Range", default = 120, min = 16, max = 512, step = 8 },
	},
	onEnable = function(self)
		self.pool = {}
		self.legacy = {}
	end,
	onTick = function(self)
		local range = self:get("Range")
		local viewport = Camera.ViewportSize
		local origin = Vector2.new(viewport.X / 2, viewport.Y)
		local used = 0

		local function slot()
			used = used + 1
			local entry = self.pool[used]
			if not entry then
				entry = {}
				entry.box = new("Frame", {
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Parent = espFolder,
				})
				entry.stroke = new("UIStroke", {
					Thickness = 1,
					Color = Theme.Accent,
					Parent = entry.box,
				})
				entry.label = new("TextLabel", {
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 0, -2),
					Size = UDim2.fromOffset(140, 14),
					Font = FONT_BOLD,
					TextSize = 12,
					TextStrokeTransparency = 0.4,
					TextColor3 = Theme.Accent,
					Text = "",
					Parent = entry.box,
				})
				entry.tracer = new("Frame", {
					BorderSizePixel = 0,
					AnchorPoint = Vector2.new(0, 0.5),
					Size = UDim2.fromOffset(0, 1),
					Parent = espFolder,
				})
				self.pool[used] = entry
			end
			entry.box.Visible = true
			return entry
		end

		if isMinecraft() then
			local player = Bridge.player()
			local entities = Bridge.entities()
			if not player or type(entities) ~= "table" then
				return
			end
			local scale = Bridge.scale
			for _, entity in ipairs(entities) do
				if entity ~= player and type(entity) == "table" and entity.posX then
					local distance = math.sqrt(
						(entity.posX - player.posX) ^ 2
							+ (entity.posY - player.posY) ^ 2
							+ (entity.posZ - player.posZ) ^ 2
					)
					local isPlayer = isPlayerEntity(entity)
					local wanted = isPlayer and self:get("Players") or (not isPlayer and self:get("Mobs"))
					if wanted and distance <= range then
						local base = Bridge.worldPosition(entity)
						local height = (entity.height or 1.8) * scale
						local bottom, onBottom = Camera:WorldToViewportPoint(base)
						local top, onTop = Camera:WorldToViewportPoint(base + Vector3.new(0, height, 0))
						if onBottom or onTop then
							local entry = slot()
							local boxHeight = math.max(math.abs(bottom.Y - top.Y), 6)
							local boxWidth = math.max(boxHeight * 0.55, 5)
							local color = isPlayer and Theme.Accent or Color3.fromRGB(248, 113, 113)
							entry.box.Position = UDim2.fromOffset(top.X - boxWidth / 2, math.min(top.Y, bottom.Y))
							entry.box.Size = UDim2.fromOffset(boxWidth, boxHeight)
							entry.stroke.Color = color
							entry.label.Visible = self:get("Names")
							entry.label.TextColor3 = color
							entry.label.Text = string.format("%s  %dm", entityLabel(entity), math.floor(distance))
							if self:get("Tracers") then
								local target = Vector2.new(bottom.X, bottom.Y)
								local delta = target - origin
								entry.tracer.Visible = true
								entry.tracer.BackgroundColor3 = color
								entry.tracer.Position = UDim2.fromOffset(origin.X, origin.Y)
								entry.tracer.Size = UDim2.fromOffset(delta.Magnitude, 1)
								entry.tracer.Rotation = math.deg(math.atan2(delta.Y, delta.X))
							else
								entry.tracer.Visible = false
							end
						end
					end
				end
			end
		else
			local root = rootPart()
			for _, other in ipairs(Players:GetPlayers()) do
				local character = other.Character
				local part = character and character:FindFirstChild("HumanoidRootPart")
				if other ~= LocalPlayer and part and self:get("Players") then
					local distance = root and (part.Position - root.Position).Magnitude or 0
					if distance <= range * Bridge.scale * 3 then
						local bottom, onBottom = Camera:WorldToViewportPoint(part.Position - Vector3.new(0, 3, 0))
						local top, onTop = Camera:WorldToViewportPoint(part.Position + Vector3.new(0, 3, 0))
						if onBottom or onTop then
							local entry = slot()
							local boxHeight = math.max(math.abs(bottom.Y - top.Y), 6)
							local boxWidth = math.max(boxHeight * 0.55, 5)
							entry.box.Position = UDim2.fromOffset(top.X - boxWidth / 2, math.min(top.Y, bottom.Y))
							entry.box.Size = UDim2.fromOffset(boxWidth, boxHeight)
							entry.stroke.Color = Theme.Accent
							entry.label.Visible = self:get("Names")
							entry.label.TextColor3 = Theme.Accent
							entry.label.Text = string.format("%s  %dm", other.Name, math.floor(distance))
							if self:get("Tracers") then
								local target = Vector2.new(bottom.X, bottom.Y)
								local delta = target - origin
								entry.tracer.Visible = true
								entry.tracer.BackgroundColor3 = Theme.Accent
								entry.tracer.Position = UDim2.fromOffset(origin.X, origin.Y)
								entry.tracer.Size = UDim2.fromOffset(delta.Magnitude, 1)
								entry.tracer.Rotation = math.deg(math.atan2(delta.Y, delta.X))
							else
								entry.tracer.Visible = false
							end
						end
					end
				end
			end
		end

		for index = used + 1, #self.pool do
			self.pool[index].box.Visible = false
			self.pool[index].tracer.Visible = false
		end
	end,
	onDisable = function(self)
		for _, entry in ipairs(self.pool or {}) do
			pcall(function()
				entry.box:Destroy()
				entry.tracer:Destroy()
			end)
		end
		self.pool = {}
	end,
})

Module.new({
	name = "Tracers",
	category = "Render",
	desc = "Draws lines from the crosshair to players and mobs.",
	settings = {
		{ kind = "toggle", name = "Players", default = true },
		{ kind = "toggle", name = "Mobs", default = true },
		{ kind = "toggle", name = "Distance Color", default = true },
		{ kind = "slider", name = "Range", default = 128, min = 16, max = 512, step = 8 },
	},
	onTick = function(self)
		local slot = overlayPool(self, function()
			return new("Frame", {
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0, 0.5),
				Size = UDim2.fromOffset(0, 1),
				Parent = espFolder,
			})
		end)
		local view = Camera.ViewportSize
		local origin = Vector2.new(view.X / 2, view.Y / 2)
		local function draw(position, distance, kind)
			local point, visible, depth = project(position)
			if not visible and depth > 0 then
				return
			end
			if depth < 0 then
				point = origin - (point - origin) * 1000
			end
			local line = slot()
			local delta = point - origin
			line.Visible = true
			line.Position = UDim2.fromOffset(origin.X, origin.Y)
			line.Size = UDim2.fromOffset(delta.Magnitude, 1)
			line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
			if kind == "player" then
				line.BackgroundColor3 = Theme.Accent
			elseif self:get("Distance Color") then
				line.BackgroundColor3 = distanceColor(distance)
			else
				line.BackgroundColor3 = Color3.fromRGB(255, 85, 85)
			end
		end
		if isMinecraft() then
			local player = Bridge.player()
			if player then
				for _, entry in ipairs(livingTargets(player, self:get("Range"), function(kind)
					return kindWanted(self, kind)
				end)) do
					local entity = entry.entity
					draw(Bridge.worldPosition(entity) + Vector3.new(0, (entity.height or 1.8) * Bridge.scale / 2, 0), entry.distance, entry.kind)
				end
			end
		elseif self:get("Players") then
			local root = rootPart()
			for _, other in ipairs(Players:GetPlayers()) do
				local part = other ~= LocalPlayer and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
				if part then
					draw(part.Position, root and (part.Position - root.Position).Magnitude / 3 or 0, "player")
				end
			end
		end
		hideUnused(self, function(line)
			line.Visible = false
		end)
	end,
	onDisable = function(self)
		destroyPool(self, function(line)
			line:Destroy()
		end)
	end,
})

Module.new({
	name = "Nametags",
	category = "Render",
	desc = "Large name tags with health over players and mobs, visible through walls.",
	settings = {
		{ kind = "toggle", name = "Players", default = true },
		{ kind = "toggle", name = "Mobs", default = false },
		{ kind = "toggle", name = "Health", default = true },
		{ kind = "toggle", name = "Held Item", default = true },
		{ kind = "toggle", name = "Armor", default = true },
		{ kind = "slider", name = "Scale", default = 1, min = 0.5, max = 3, step = 0.1 },
		{ kind = "slider", name = "Range", default = 96, min = 8, max = 256, step = 8 },
	},
	onTick = function(self)
		local scale = self:get("Scale")
		local slot = overlayPool(self, function()
			local tag = new("TextLabel", {
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BackgroundTransparency = 0.6,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 1),
				AutomaticSize = Enum.AutomaticSize.XY,
				Size = UDim2.fromOffset(0, 0),
				Font = FONT,
				RichText = true,
				TextColor3 = Color3.fromRGB(255, 255, 255),
				Text = "",
				Parent = espFolder,
			})
			padding(tag, 3, 3, 1, 1)
			return tag
		end)
		local function draw(position, name, health, distance, kind)
			local point, visible = project(position)
			if not visible then
				return
			end
			local tag = slot()
			tag.Visible = true
			tag.Position = UDim2.fromOffset(point.X, point.Y)
			tag.TextSize = math.floor(math.clamp(26 - distance * 0.15, 12, 26) * scale)
			local color = kind == "player" and "#FFFFFF" or (kind == "hostile" and "#FF5555" or "#AAAAAA")
			local text = string.format('<font color="%s">%s</font>', color, name)
			if health and self:get("Health") then
				local hp = math.floor(health + 0.5)
				local hpColor = hp > 12 and "#55FF55" or (hp > 6 and "#FFAA00" or "#FF5555")
				text = text .. string.format(' <font color="%s">%d</font>', hpColor, hp)
			end
			tag.Text = text
			tag.ZIndex = math.max(1, 1000 - math.floor(distance))
		end
		if isMinecraft() then
			local player = Bridge.player()
			if player then
				for _, entry in ipairs(livingTargets(player, self:get("Range"), function(kind)
					return kindWanted(self, kind)
				end)) do
					local entity = entry.entity
					local top = Bridge.worldPosition(entity) + Vector3.new(0, ((entity.height or 1.8) + 0.5) * Bridge.scale, 0)
					local name = entityLabel(entity)
					if entry.kind == "player" then
						if self:get("Armor") then
							local ok, armor = pcall(entity.getTotalArmorValue, entity)
							if ok and type(armor) == "number" and armor > 0 then
								name = name .. string.format(' <font color="#AAAAFF">[%d]</font>', armor)
							end
						end
						if self:get("Held Item") then
							local ok, held = pcall(function()
								local stack = entity:getHeldItem()
								return stack and stack:getDisplayName()
							end)
							if ok and type(held) == "string" then
								name = name .. string.format(' <font color="#FFFF55">%s</font>', held)
							end
						end
					end
					draw(top, name, entityHealth(entity), entry.distance, entry.kind)
				end
			end
		elseif self:get("Players") then
			local root = rootPart()
			for _, other in ipairs(Players:GetPlayers()) do
				local character = other ~= LocalPlayer and other.Character
				local head = character and character:FindFirstChild("Head")
				local hum = character and character:FindFirstChildOfClass("Humanoid")
				if head then
					local distance = root and (head.Position - root.Position).Magnitude / 3 or 0
					draw(head.Position + Vector3.new(0, 2, 0), other.DisplayName, hum and hum.Health, distance, "player")
				end
			end
		end
		hideUnused(self, function(tag)
			tag.Visible = false
		end)
	end,
	onDisable = function(self)
		destroyPool(self, function(tag)
			tag:Destroy()
		end)
	end,
})

Module.new({
	name = "Chams",
	category = "Render",
	desc = "Colors player and mob models and shows them through walls. Roblox caps this at 31 models.",
	settings = {
		{ kind = "toggle", name = "Players", default = true },
		{ kind = "toggle", name = "Mobs", default = true },
		{ kind = "slider", name = "Fill", default = 0.55, min = 0, max = 1, step = 0.05 },
		{ kind = "slider", name = "Range", default = 64, min = 8, max = 256, step = 8 },
	},
	onEnable = function(self)
		self.folder = new("Folder", { Name = "Chams", Parent = espFolder })
	end,
	onTick = function(self)
		local fill = self:get("Fill")
		local slot = overlayPool(self, function()
			return new("Highlight", {
				DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
				OutlineTransparency = 0,
				Parent = self.folder,
			})
		end)
		local function draw(model, kind)
			if self.used >= 31 or not model or not model.Parent then
				return
			end
			local highlight = slot()
			highlight.Adornee = model
			highlight.Enabled = true
			highlight.FillTransparency = fill
			if kind == "player" then
				highlight.FillColor = Theme.Accent
				highlight.OutlineColor = Theme.Accent
			elseif kind == "hostile" then
				highlight.FillColor = Color3.fromRGB(255, 60, 60)
				highlight.OutlineColor = Color3.fromRGB(255, 120, 120)
			else
				highlight.FillColor = Color3.fromRGB(80, 255, 120)
				highlight.OutlineColor = Color3.fromRGB(150, 255, 170)
			end
		end
		if isMinecraft() then
			local player = Bridge.player()
			if player then
				for _, entry in ipairs(livingTargets(player, self:get("Range"), function(kind)
					return kindWanted(self, kind)
				end)) do
					draw(Bridge.entityModel(entry.entity), entry.kind)
				end
			end
		elseif self:get("Players") then
			for _, other in ipairs(Players:GetPlayers()) do
				if other ~= LocalPlayer then
					draw(other.Character, "player")
				end
			end
		end
		hideUnused(self, function(highlight)
			highlight.Enabled = false
			highlight.Adornee = nil
		end)
	end,
	onDisable = function(self)
		if self.folder then
			self.folder:Destroy()
			self.folder = nil
		end
		self.pool = {}
	end,
})

Module.new({
	name = "ChestESP",
	category = "Render",
	desc = "Highlights chests, trapped chests and ender chests through walls.",
	settings = {
		{ kind = "slider", name = "Range", default = 96, min = 16, max = 256, step = 8 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "ChestESP", Parent = espFolder })
		self.timer = 0
	end,
	onTick = function(self, delta)
		self.timer = self.timer - delta
		if self.timer > 0 then
			return
		end
		self.timer = 0.5
		local world = Bridge.world()
		local player = Bridge.player()
		if not world or not player then
			return
		end
		local draw, finish = boxPool(self, self.folder)
		local scale = Bridge.scale
		local range = self:get("Range")
		for _, tile in ipairs(world.loadedTileEntityList or {}) do
			local meta = getmetatable(tile)
			local name = meta and rawget(meta, "__name")
			local pos = tile.pos
			if pos and (name == "TileEntityChest" or name == "TileEntityEnderChest") then
				local dist = math.sqrt((pos.x - player.posX) ^ 2 + (pos.y - player.posY) ^ 2 + (pos.z - player.posZ) ^ 2)
				if dist <= range then
					local color = name == "TileEntityEnderChest" and Color3.fromRGB(170, 0, 255) or Color3.fromRGB(255, 170, 0)
					draw(CFrame.new((pos.x + 0.5) * scale, (pos.y + 0.4375) * scale, (pos.z + 0.5) * scale), Vector3.new(0.875, 0.875, 0.875) * scale, color)
				end
			end
		end
		self.count = finish()
	end,
	onDisable = function(self)
		if self.folder then
			self.folder:Destroy()
			self.folder = nil
		end
		self.boxes = {}
	end,
})

Module.new({
	name = "ItemESP",
	category = "Render",
	desc = "Highlights dropped items through walls.",
	settings = {
		{ kind = "slider", name = "Range", default = 64, min = 8, max = 256, step = 8 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "ItemESP", Parent = espFolder })
	end,
	onTick = function(self)
		local player = Bridge.player()
		local entities = Bridge.entities()
		if not player or type(entities) ~= "table" then
			return
		end
		local draw, finish = boxPool(self, self.folder)
		local scale = Bridge.scale
		local range = self:get("Range")
		for _, entity in ipairs(entities) do
			local meta = getmetatable(entity)
			if meta and rawget(meta, "__name") == "EntityItem" and Bridge.distance(player, entity) <= range then
				local base = Bridge.worldPosition(entity)
				draw(CFrame.new(base + Vector3.new(0, 0.125 * scale, 0)), Vector3.new(0.25, 0.25, 0.25) * scale, Color3.fromRGB(255, 255, 85))
			end
		end
		self.count = finish()
	end,
	onDisable = function(self)
		if self.folder then
			self.folder:Destroy()
			self.folder = nil
		end
		self.boxes = {}
	end,
})

Module.new({
	name = "NoHurtcam",
	category = "Render",
	desc = "Stops the screen from shaking when you take damage.",
	onEnable = function(self)
		local instance = Bridge.mc()
		if not instance or not instance.entityRenderer then
			error("minecraft only")
		end
		self.renderer = instance.entityRenderer
		self.renderer.hurtCameraEffect = function() end
	end,
	onDisable = function(self)
		if self.renderer then
			self.renderer.hurtCameraEffect = nil
			self.renderer = nil
		end
	end,
})

Module.new({
	name = "Radar",
	category = "Render",
	desc = "Small window showing nearby players and mobs around you.",
	settings = {
		{ kind = "slider", name = "Radius", default = 64, min = 16, max = 128, step = 8 },
		{ kind = "toggle", name = "Rotate", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		local view = Camera.ViewportSize
		self.window = Library:createWindow("Radar", {
			position = UDim2.fromOffset(view.X - px(105), px(24)),
			width = px(100),
			minimizable = true,
			pinnable = true,
			maxHeight = 0,
		})
		self.window:setPinned(true)
		self.canvas = new("Frame", {
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Size = UDim2.new(1, 0, 0, px(96)),
			Parent = self.window.body,
		})
		new("Frame", {
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(px(3), px(3)),
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			ZIndex = 5,
			Parent = self.canvas,
		})
		self.dots = {}
	end,
	onTick = function(self)
		local player = Bridge.player()
		local entities = Bridge.entities()
		if not player or type(entities) ~= "table" or not self.canvas then
			return
		end
		local radius = self:get("Radius")
		local size = self.canvas.AbsoluteSize
		local half = math.min(size.X, size.Y) / 2
		local yaw = math.rad(player.rotationYaw or 0)
		local rotate = self:get("Rotate")
		local used = 0
		for _, entity in ipairs(entities) do
			if entity ~= player and Bridge.isLiving(entity) then
				local dx = entity.posX - player.posX
				local dz = entity.posZ - player.posZ
				if dx * dx + dz * dz <= radius * radius then
					local rx, ry = dx, dz
					if rotate then
						rx = dx * math.cos(yaw) + dz * math.sin(yaw)
						ry = -dx * math.sin(yaw) + dz * math.cos(yaw)
						rx, ry = -rx, -ry
					end
					used = used + 1
					local dot = self.dots[used]
					if not dot then
						dot = new("Frame", {
							BorderSizePixel = 0,
							AnchorPoint = Vector2.new(0.5, 0.5),
							Size = UDim2.fromOffset(px(2), px(2)),
							ZIndex = 4,
							Parent = self.canvas,
						})
						self.dots[used] = dot
					end
					local kind = entityKind(entity)
					dot.BackgroundColor3 = kind == "player" and Color3.fromRGB(255, 0, 0)
						or (kind == "hostile" and Color3.fromRGB(255, 128, 0) or Color3.fromRGB(0, 255, 0))
					dot.Position = UDim2.fromOffset(half + rx / radius * half, half + ry / radius * half)
					dot.Visible = true
				end
			end
		end
		for index = used + 1, #self.dots do
			self.dots[index].Visible = false
		end
		self.count = used
	end,
	onDisable = function(self)
		if self.window then
			self.window:destroy()
			self.window = nil
		end
		self.canvas = nil
		self.dots = {}
	end,
})

Module.new({
	name = "Search",
	category = "Render",
	desc = "Highlights every block with the chosen ID through walls.",
	settings = {
		{ kind = "slider", name = "Block ID", default = 54, min = 1, max = 197, step = 1 },
		{ kind = "slider", name = "Range", default = 32, min = 8, max = 64, step = 4 },
		{ kind = "slider", name = "Max Boxes", default = 300, min = 25, max = 1000, step = 25 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "Search", Parent = espFolder })
		self.timer = 0
	end,
	onChanged = function(self)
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
		local wanted = self:get("Block ID")
		local range = self:get("Range")
		local px0, py0, pz0 = math.floor(player.posX), math.floor(player.posY), math.floor(player.posZ)
		local found = {}
		for x = px0 - range, px0 + range do
			for z = pz0 - range, pz0 + range do
				for y = math.max(py0 - range, 0), math.min(py0 + range, 255) do
					if blockIdAt(world, x, y, z) == wanted then
						table.insert(found, { x, y, z, (x - px0) ^ 2 + (y - py0) ^ 2 + (z - pz0) ^ 2 })
					end
				end
			end
		end
		table.sort(found, function(a, b)
			return a[4] < b[4]
		end)
		local draw, finish = boxPool(self, self.folder)
		local scale = Bridge.scale
		for index = 1, math.min(#found, self:get("Max Boxes")) do
			local entry = found[index]
			draw(CFrame.new((entry[1] + 0.5) * scale, (entry[2] + 0.5) * scale, (entry[3] + 0.5) * scale), Vector3.new(scale, scale, scale) * 0.98, Theme.Accent)
		end
		finish()
		self.count = #found
	end,
	onDisable = function(self)
		if self.folder then
			self.folder:Destroy()
			self.folder = nil
		end
		self.boxes = {}
	end,
})

Module.new({
	name = "Breadcrumbs",
	category = "Render",
	desc = "Leaves a visible trail where you have walked.",
	settings = {
		{ kind = "slider", name = "Length", default = 300, min = 50, max = 1000, step = 50 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "Breadcrumbs", Parent = espFolder })
		self.points = {}
		self.parts = {}
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player then
			return
		end
		local ox, oy, oz = Bridge.renderOffset()
		local offsetKey = ox .. "," .. oy .. "," .. oz
		if self.offsetKey ~= offsetKey then
			self.offsetKey = offsetKey
			for index, box in ipairs(self.parts) do
				local point = self.points[index]
				box.CFrame = CFrame.new(Bridge.renderPosition(point.X, point.Y, point.Z))
			end
		end
		local last = self.points[#self.points]
		local here = Vector3.new(player.posX, player.posY + 0.1, player.posZ)
		if last and (here - last).Magnitude < 0.5 then
			return
		end
		table.insert(self.points, here)
		local box = new("BoxHandleAdornment", {
			Adornee = workspace.Terrain,
			AlwaysOnTop = false,
			ZIndex = 1,
			Transparency = 0.2,
			Color3 = Color3.fromRGB(255, 220, 0),
			Size = Vector3.new(0.15, 0.15, 0.15) * Bridge.scale,
			CFrame = CFrame.new(Bridge.renderPosition(here.X, here.Y, here.Z)),
			Parent = self.folder,
		})
		table.insert(self.parts, box)
		while #self.points > self:get("Length") do
			table.remove(self.points, 1)
			table.remove(self.parts, 1):Destroy()
		end
	end,
	onDisable = function(self)
		if self.folder then
			self.folder:Destroy()
			self.folder = nil
		end
		self.points = {}
		self.parts = {}
	end,
})

Module.new({
	name = "AntiBlind",
	category = "Render",
	desc = "Removes blindness and nausea effects from your screen.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self:onTick()
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player or rawget(player, "isPotionActive") then
			return
		end
		local original = player.isPotionActive
		player.isPotionActive = function(entity, potion)
			local id = type(potion) == "table" and potion.id or potion
			if id == 15 or id == 9 then
				return false
			end
			return original(entity, potion)
		end
		self.player = player
	end,
	onDisable = function(self)
		if self.player then
			self.player.isPotionActive = nil
			self.player = nil
		end
	end,
})

Module.new({
	name = "Zoom",
	category = "Render",
	desc = "Hold the zoom key to zoom in like a spyglass.",
	settings = {
		{ kind = "slider", name = "Level", default = 3, min = 1.5, max = 10, step = 0.5 },
		{ kind = "keybind", name = "Zoom Key", default = Enum.KeyCode.V },
	},
	onTick = function(self)
		local settings = Bridge.settings()
		local key = self:get("Zoom Key")
		local held = key and keyDown(key)
		if settings then
			if held and not self.saved then
				self.saved = settings.fovSetting
			end
			if held then
				settings.fovSetting = self.saved / self:get("Level")
			elseif self.saved then
				settings.fovSetting = self.saved
				self.saved = nil
			end
			return
		end
		if held and not self.saved then
			self.saved = Camera.FieldOfView
		end
		if held then
			Camera.FieldOfView = self.saved / self:get("Level")
		elseif self.saved then
			Camera.FieldOfView = self.saved
			self.saved = nil
		end
	end,
	onDisable = function(self)
		local settings = Bridge.settings()
		if self.saved then
			if settings then
				settings.fovSetting = self.saved
			else
				Camera.FieldOfView = self.saved
			end
		end
		self.saved = nil
	end,
})

Module.new({
	name = "Crosshair",
	category = "Render",
	desc = "Static crosshair in the middle of the screen.",
	settings = {
		{ kind = "slider", name = "Size", default = 10, min = 4, max = 30, step = 1 },
		{ kind = "slider", name = "Gap", default = 4, min = 0, max = 20, step = 1 },
	},
	onEnable = function(self)
		self.parts = {}
		for index = 1, 4 do
			self.parts[index] = new("Frame", {
				BackgroundColor3 = Theme.Accent,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Parent = hudRoot,
			})
		end
	end,
	onTick = function(self)
		local size = self:get("Size")
		local gap = self:get("Gap")
		local center = Camera.ViewportSize / 2
		local layout = {
			{ UDim2.fromOffset(1, size), UDim2.fromOffset(center.X, center.Y - gap - size / 2) },
			{ UDim2.fromOffset(1, size), UDim2.fromOffset(center.X, center.Y + gap + size / 2) },
			{ UDim2.fromOffset(size, 1), UDim2.fromOffset(center.X - gap - size / 2, center.Y) },
			{ UDim2.fromOffset(size, 1), UDim2.fromOffset(center.X + gap + size / 2, center.Y) },
		}
		for index, part in ipairs(self.parts) do
			part.Size = layout[index][1]
			part.Position = layout[index][2]
			part.BackgroundColor3 = Theme.Accent
		end
	end,
	onDisable = function(self)
		for _, part in ipairs(self.parts or {}) do
			part:Destroy()
		end
		self.parts = {}
	end,
})

Module.new({
	name = "Waypoints",
	category = "Render",
	desc = "Shows saved waypoints with distance through walls. Adds a death waypoint automatically.",
	settings = {
		{ kind = "toggle", name = "Death Waypoints", default = true },
		{ kind = "toggle", name = "Beams", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "Waypoints", Parent = espFolder })
		self.list, self.all = loadWaypoints()
		self.labels = {}
		self.beams = {}
		self.wasDead = false
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player then
			return
		end
		local dead = player.isDead or (player:getHealth() or 1) <= 0
		if dead and not self.wasDead and self:get("Death Waypoints") then
			table.insert(self.list, {
				name = "Death " .. os.date("%H:%M"),
				x = math.floor(player.posX),
				y = math.floor(player.posY),
				z = math.floor(player.posZ),
				dim = player.dimension or 0,
			})
			saveWaypoints(self.list, self.all)
		end
		self.wasDead = dead
		local scale = Bridge.scale
		local used = 0
		for _, point in ipairs(self.list) do
			if (point.dim or 0) == (player.dimension or 0) then
				used = used + 1
				local tag = self.labels[used]
				if not tag then
					tag = label({
						BackgroundColor3 = Color3.fromRGB(0, 0, 0),
						BackgroundTransparency = 0.5,
						BorderSizePixel = 0,
						AnchorPoint = Vector2.new(0.5, 1),
						AutomaticSize = Enum.AutomaticSize.XY,
						Size = UDim2.fromOffset(0, 0),
						Text = "",
						Parent = espFolder,
					})
					padding(tag, 3, 3, 1, 1)
					self.labels[used] = tag
				end
				local beam = self.beams[used]
				if not beam then
					beam = new("BoxHandleAdornment", {
						Adornee = workspace.Terrain,
						AlwaysOnTop = false,
						Transparency = 0.5,
						Color3 = point.name:find("^Death") and Color3.fromRGB(255, 60, 60) or Theme.Accent,
						Parent = self.folder,
					})
					self.beams[used] = beam
				end
				local base = Vector3.new(point.x + 0.5, point.y, point.z + 0.5) * scale
				beam.Size = Vector3.new(0.15, 256, 0.15) * scale
				beam.CFrame = CFrame.new(base + Vector3.new(0, 128 * scale - point.y * scale, 0))
				beam.Visible = self:get("Beams")
				local dist = math.sqrt((point.x + 0.5 - player.posX) ^ 2 + (point.y - player.posY) ^ 2 + (point.z + 0.5 - player.posZ) ^ 2)
				local screenPoint, visible = Camera:WorldToViewportPoint(base + Vector3.new(0, 2 * scale, 0))
				tag.Visible = visible
				tag.Position = UDim2.fromOffset(screenPoint.X, screenPoint.Y)
				tag.Text = string.format("%s (%dm)", point.name, math.floor(dist))
			end
		end
		for index = used + 1, #self.labels do
			self.labels[index].Visible = false
		end
		for index = used + 1, #self.beams do
			self.beams[index].Visible = false
		end
		self.count = used
	end,
	onDisable = function(self)
		for _, tag in ipairs(self.labels or {}) do
			tag:Destroy()
		end
		if self.folder then
			self.folder:Destroy()
			self.folder = nil
		end
		self.labels = {}
		self.beams = {}
	end,
})

BASEFINDER_IDS = {
	[5] = true, [20] = true, [22] = true, [23] = true, [25] = true, [26] = true, [27] = true, [28] = true,
	[29] = true, [33] = true, [35] = true, [41] = true, [42] = true, [43] = true, [44] = true, [45] = true,
	[47] = true, [50] = true, [53] = true, [54] = true, [55] = true, [57] = true, [58] = true, [61] = true,
	[62] = true, [63] = true, [64] = true, [65] = true, [66] = true, [67] = true, [68] = true, [69] = true,
	[70] = true, [71] = true, [72] = true, [75] = true, [76] = true, [77] = true, [84] = true, [85] = true,
	[89] = true, [92] = true, [93] = true, [94] = true, [95] = true, [96] = true, [101] = true, [102] = true,
	[107] = true, [108] = true, [109] = true, [113] = true, [114] = true, [116] = true, [117] = true,
	[118] = true, [120] = true, [123] = true, [124] = true, [125] = true, [126] = true, [128] = true,
	[130] = true, [133] = true, [134] = true, [135] = true, [136] = true, [138] = true, [139] = true,
	[143] = true, [145] = true, [146] = true, [147] = true, [148] = true, [149] = true, [150] = true,
	[151] = true, [152] = true, [154] = true, [155] = true, [156] = true, [157] = true, [158] = true,
	[159] = true, [160] = true, [163] = true, [164] = true, [165] = true, [167] = true, [169] = true,
	[171] = true, [173] = true, [178] = true, [183] = true, [184] = true, [185] = true, [186] = true,
	[187] = true, [188] = true, [189] = true, [190] = true, [191] = true, [192] = true, [193] = true,
	[194] = true, [195] = true, [196] = true, [197] = true,
}

Module.new({
	name = "BaseFinder",
	category = "Render",
	desc = "Finds player-made blocks like planks, glass, wool, torches and chests around you.",
	settings = {
		{ kind = "slider", name = "Range", default = 48, min = 16, max = 96, step = 8 },
		{ kind = "slider", name = "Max Boxes", default = 400, min = 50, max = 1500, step = 50 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "BaseFinder", Parent = espFolder })
		self.found = {}
		self.scanX = nil
	end,
	onTick = function(self)
		local player = Bridge.player()
		local world = Bridge.world()
		if not player or not world then
			return
		end
		local range = self:get("Range")
		local px0, py0, pz0 = math.floor(player.posX), math.floor(player.posY), math.floor(player.posZ)
		if not self.scanX then
			self.scanX = px0 - range
			self.origin = { px0, py0, pz0 }
			self.pending = {}
		end
		local origin = self.origin
		for _ = 1, 4 do
			local x = self.scanX
			if x > origin[1] + range then
				self.found = self.pending
				self.scanX = nil
				break
			end
			for z = origin[3] - range, origin[3] + range do
				for y = math.max(origin[2] - 32, 1), math.min(origin[2] + 32, 255) do
					if BASEFINDER_IDS[blockIdAt(world, x, y, z)] then
						table.insert(self.pending, { x, y, z })
					end
				end
			end
			self.scanX = x + 1
		end
		local draw, finish = boxPool(self, self.folder)
		local scale = Bridge.scale
		for index = 1, math.min(#self.found, self:get("Max Boxes")) do
			local pos = self.found[index]
			draw(CFrame.new((pos[1] + 0.5) * scale, (pos[2] + 0.5) * scale, (pos[3] + 0.5) * scale), Vector3.new(scale, scale, scale), Color3.fromRGB(255, 0, 0))
		end
		finish()
		self.count = #self.found
	end,
	onDisable = function(self)
		if self.folder then
			self.folder:Destroy()
			self.folder = nil
		end
		self.boxes = {}
		self.found = {}
	end,
})

Module.new({
	name = "MobSpawnESP",
	category = "Render",
	desc = "Marks blocks where mobs can spawn. Red: any time. Yellow: only at night.",
	settings = {
		{ kind = "slider", name = "Range", default = 16, min = 4, max = 32, step = 2 },
		{ kind = "slider", name = "Max Boxes", default = 600, min = 50, max = 2000, step = 50 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "MobSpawnESP", Parent = espFolder })
		self.timer = 0
	end,
	onTick = function(self, delta)
		self.timer = self.timer - delta
		if self.timer > 0 then
			return
		end
		self.timer = 1
		local player = Bridge.player()
		local world = Bridge.world()
		local sky = Bridge.module("Game.world.EnumSkyBlock")
		if not player or not world or not sky then
			return
		end
		local range = self:get("Range")
		local px0, py0, pz0 = math.floor(player.posX), math.floor(player.posY), math.floor(player.posZ)
		local draw, finish = boxPool(self, self.folder)
		local scale = Bridge.scale
		local count = 0
		local limit = self:get("Max Boxes")
		for x = px0 - range, px0 + range do
			for z = pz0 - range, pz0 + range do
				for y = math.max(py0 - 8, 1), math.min(py0 + 8, 254) do
					if count < limit and world:isAirBlock(x, y, z) and world:isAirBlock(x, y + 1, z) and world:doesBlockHaveSolidTopSurface(x, y - 1, z) then
						local blockLight = world:getLightFor(sky.BLOCK, x, y, z)
						if blockLight < 8 then
							local skyLight = world:getLightFor(sky.SKY, x, y, z)
							count = count + 1
							local color = skyLight < 8 and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(255, 255, 0)
							draw(CFrame.new((x + 0.5) * scale, (y + 0.02) * scale, (z + 0.5) * scale), Vector3.new(scale * 0.9, 0.04 * scale, scale * 0.9), color)
						end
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

TRAJECTORY_ITEMS = {
	["Game.item.ItemBow"] = { gravity = 0.05, bow = true },
	["Game.item.ItemSnowball"] = { gravity = 0.03, speed = 1.5 },
	["Game.item.ItemEgg"] = { gravity = 0.03, speed = 1.5 },
	["Game.item.ItemEnderPearl"] = { gravity = 0.03, speed = 1.5 },
}

Module.new({
	name = "Trajectories",
	category = "Render",
	desc = "Predicts where your arrow, snowball, egg or ender pearl will land.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "Trajectories", Parent = espFolder })
	end,
	onTick = function(self)
		local player = Bridge.player()
		local world = Bridge.world()
		local draw, finish = boxPool(self, self.folder)
		if not player or not world then
			finish()
			return
		end
		local stack = player.inventory:getCurrentItem()
		local spec
		for path, info in pairs(TRAJECTORY_ITEMS) do
			if stack and isInstance(stack, path) then
				spec = info
			end
		end
		if not spec then
			finish()
			return
		end
		local speed = spec.speed or 1.5
		if spec.bow then
			speed = math.max(bowCharge(player), player:isUsingItem() and 0.1 or 1) * 3
		end
		local yaw = math.rad(player.rotationYaw)
		local pitch = math.rad(player.rotationPitch)
		local x = player.posX - math.cos(yaw) * 0.16
		local y = player.posY + 1.62 - 0.1
		local z = player.posZ - math.sin(yaw) * 0.16
		local mx = -math.sin(yaw) * math.cos(pitch)
		local my = -math.sin(pitch)
		local mz = math.cos(yaw) * math.cos(pitch)
		local length = math.sqrt(mx * mx + my * my + mz * mz)
		mx, my, mz = mx / length * speed, my / length * speed, mz / length * speed
		local scale = Bridge.scale
		local hit
		for step = 1, 300 do
			x, y, z = x + mx, y + my, z + mz
			mx, my, mz = mx * 0.99, my * 0.99 - spec.gravity, mz * 0.99
			if y < 0 then
				break
			end
			if not world:isAirBlock(math.floor(x), math.floor(y), math.floor(z)) then
				hit = { math.floor(x), math.floor(y), math.floor(z) }
				break
			end
			if step % 2 == 0 then
				draw(CFrame.new(x * scale, y * scale, z * scale), Vector3.new(0.1, 0.1, 0.1) * scale, Color3.fromRGB(0, 255, 0))
			end
		end
		if hit then
			draw(CFrame.new((hit[1] + 0.5) * scale, (hit[2] + 0.5) * scale, (hit[3] + 0.5) * scale), Vector3.new(scale, scale, scale) * 1.02, Color3.fromRGB(255, 0, 0))
		end
		self.landing = hit
		finish()
	end,
	onDisable = function(self)
		if self.folder then
			self.folder:Destroy()
			self.folder = nil
		end
		self.boxes = {}
	end,
})

Module.new({
	name = "CaveFinder",
	category = "Render",
	desc = "Highlights hidden caves underground that the sky never reaches.",
	settings = {
		{ kind = "slider", name = "Range", default = 32, min = 8, max = 64, step = 4 },
		{ kind = "slider", name = "Max Boxes", default = 800, min = 100, max = 3000, step = 100 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "CaveFinder", Parent = espFolder })
		self.found = {}
		self.scanX = nil
	end,
	onTick = function(self)
		local player = Bridge.player()
		local world = Bridge.world()
		local sky = Bridge.module("Game.world.EnumSkyBlock")
		if not player or not world or not sky then
			return
		end
		local range = self:get("Range")
		if not self.scanX then
			self.origin = { math.floor(player.posX), math.floor(player.posY), math.floor(player.posZ) }
			self.scanX = self.origin[1] - range
			self.pending = {}
		end
		local origin = self.origin
		for _ = 1, 3 do
			local x = self.scanX
			if x > origin[1] + range then
				self.found = self.pending
				self.scanX = nil
				break
			end
			for z = origin[3] - range, origin[3] + range do
				for y = 5, math.min(origin[2] + 8, 120) do
					if world:isAirBlock(x, y, z) and world:getLightFor(sky.SKY, x, y, z) == 0 and not world:isAirBlock(x, y - 1, z) then
						table.insert(self.pending, { x, y, z })
					end
				end
			end
			self.scanX = x + 1
		end
		local draw, finish = boxPool(self, self.folder)
		local scale = Bridge.scale
		for index = 1, math.min(#self.found, self:get("Max Boxes")) do
			local pos = self.found[index]
			draw(CFrame.new((pos[1] + 0.5) * scale, (pos[2] + 0.03) * scale, (pos[3] + 0.5) * scale), Vector3.new(scale * 0.95, 0.05 * scale, scale * 0.95), Color3.fromRGB(255, 128, 0))
		end
		finish()
		self.count = #self.found
	end,
	onDisable = function(self)
		if self.folder then
			self.folder:Destroy()
			self.folder = nil
		end
		self.boxes = {}
		self.found = {}
	end,
})

Module.new({
	name = "TrueSight",
	category = "Render",
	desc = "Shows invisible players and mobs.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.patched = setmetatable({}, { __mode = "k" })
	end,
	onTick = function(self)
		local entities = Bridge.entities()
		if type(entities) ~= "table" then
			return
		end
		local never = function()
			return false
		end
		for _, entity in ipairs(entities) do
			if type(entity) == "table" and not self.patched[entity] then
				entity.isInvisible = never
				entity.isInvisibleToPlayer = never
				self.patched[entity] = true
			end
		end
	end,
	onDisable = function(self)
		for entity in pairs(self.patched or {}) do
			entity.isInvisible = nil
			entity.isInvisibleToPlayer = nil
		end
		self.patched = {}
	end,
})

Module.new({
	name = "NoWeather",
	category = "Render",
	desc = "Hides rain, snow and thunder on your screen. Other players still see the weather.",
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function()
		local world = Bridge.world()
		if world then
			world.rainingStrength = 0
			world.prevRainingStrength = 0
			world.thunderingStrength = 0
			world.prevThunderingStrength = 0
		end
	end,
})

Module.new({
	name = "NoBackground",
	category = "Render",
	desc = "Removes the dark tint behind menus, so you can see the world while in inventories.",
	onEnable = function(self)
		local instance = Bridge.mc()
		if not instance then
			error("minecraft only")
		end
		local module = self
		instance:addScheduledTask(function()
			local GuiScreen = require(game:GetService("ReplicatedStorage").MC.Game.client.gui.GuiScreen)
			local originals = rawget(GuiScreen, "__wurstBackground")
			if not originals then
				originals = { drawWorldBackground = rawget(GuiScreen, "drawWorldBackground") }
				rawset(GuiScreen, "__wurstBackground", originals)
			end
			module.GuiScreen = GuiScreen
			module.originals = originals
			GuiScreen.drawWorldBackground = function(screen, tint)
				if module.enabled and screen.mc and screen.mc.theWorld ~= nil then
					return
				end
				return originals.drawWorldBackground(screen, tint)
			end
		end)
	end,
	onDisable = function(self)
		local instance = Bridge.mc()
		local class, originals = self.GuiScreen, self.originals
		if instance and class and originals then
			instance:addScheduledTask(function()
				class.drawWorldBackground = originals.drawWorldBackground
			end)
		end
	end,
})

Module.new({
	name = "NameProtect",
	category = "Render",
	desc = "Replaces your name with \"Me\" everywhere text is drawn, for screenshots and streams.",
	onEnable = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		local font = instance and instance.fontRendererObj
		if not font or not player then
			error("minecraft only")
		end
		self.font = font
		self.name = player:getName()
		local module = self
		local function protect(text)
			if type(text) == "string" and module.name and module.name ~= "" then
				local escaped = string.gsub(module.name, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
				return (string.gsub(text, escaped, "Me"))
			end
			return text
		end
		self.wrapped = {}
		for _, method in ipairs({ "drawString", "drawStringWithShadow", "getStringWidth", "renderString", "listFormattedStringToWidth", "trimStringToWidth" }) do
			local original = font[method]
			if type(original) == "function" then
				font[method] = function(renderer, text, ...)
					return original(renderer, protect(text), ...)
				end
				table.insert(self.wrapped, method)
			end
		end
	end,
	onDisable = function(self)
		if self.font then
			for _, method in ipairs(self.wrapped or {}) do
				self.font[method] = nil
			end
		end
		self.font = nil
		self.wrapped = {}
	end,
})

Module.new({
	name = "RemoteView",
	category = "Render",
	desc = "See through the eyes of the nearest player or mob while your own body stays still.",
	settings = {
		{ kind = "dropdown", name = "Target", default = "Player", options = { "Player", "Mob" } },
		{ kind = "slider", name = "Range", default = 64, min = 8, max = 160, step = 8 },
	},
	onEnable = function(self)
		local instance = Bridge.mc()
		local player = Bridge.player()
		if not instance or not player then
			error("minecraft only")
		end
		local wantPlayer = self:get("Target") == "Player"
		local targets = livingTargets(player, self:get("Range"), function(kind)
			if wantPlayer then
				return kind == "player"
			end
			return kind ~= "player"
		end)
		if not targets[1] then
			error("nobody in range")
		end
		self.target = targets[1].entity
		self.input = overrideInput(player, function(input)
			input.moveForward = 0
			input.moveStrafe = 0
			input.jump = false
		end)
		local renderer = instance.entityRenderer
		self.renderer = renderer
		local original = getmetatable(renderer).__index.setupCameraTransform
		local module = self
		local originModule = Bridge.module("Roblox.Render.RenderOrigin")
		renderer.setupCameraTransform = function(er, partial)
			original(er, partial)
			local target = module.target
			if not module.enabled or not target or target.isDead then
				return
			end
			local x = target.prevPosX and (target.prevPosX + (target.posX - target.prevPosX) * partial) or target.posX
			local y = target.posY + (target.height or 1.8) * 0.9
			local z = target.prevPosZ and (target.prevPosZ + (target.posZ - target.prevPosZ) * partial) or target.posZ
			local yaw = math.rad(target.rotationYawHead or target.rotationYaw or 0)
			local pitch = math.rad(target.rotationPitch or 0)
			if originModule then
				pcall(originModule.update, x, z)
			end
			local ox = originModule and originModule.ox or 0
			local oz = originModule and originModule.oz or 0
			local scale = Bridge.scale
			local rotation = CFrame.Angles(0, math.pi - yaw, 0) * CFrame.Angles(-pitch, 0, 0)
			local camera = CFrame.new((x - ox) * scale, (y + (er.cameraYOffset or 0)) * scale, (z - oz) * scale) * rotation
			er.cameraCFrame = camera
			er.cameraBlocks = CFrame.new(x - ox, y, z - oz) * rotation
			er.cameraBlockX, er.cameraBlockY, er.cameraBlockZ = x, y, z
			workspace.CurrentCamera.CFrame = camera
		end
	end,
	onDisable = function(self)
		if self.renderer then
			self.renderer.setupCameraTransform = nil
			self.renderer = nil
		end
		releaseInput(self.input)
		self.input = nil
		self.target = nil
	end,
})

function entityBoxEsp(def)
	return Module.new({
		name = def.name,
		category = "Render",
		desc = def.desc,
		settings = {
			{ kind = "slider", name = "Range", default = 128, min = 16, max = 512, step = 16 },
		},
		onEnable = function(self)
			if not isMinecraft() then
				error("minecraft only")
			end
			self.folder = new("Folder", { Name = def.name, Parent = espFolder })
		end,
		onTick = function(self)
			local player = Bridge.player()
			if not player then
				return
			end
			local draw, finish = boxPool(self, self.folder)
			local scale = Bridge.scale
			local origin = Bridge.module("Roblox.Render.RenderOrigin")
			local ox, oz = origin and origin.ox or 0, origin and origin.oz or 0
			for _, entry in ipairs(livingTargets(player, self:get("Range"), def.filter)) do
				local entity = entry.entity
				local w = (entity.width or 0.6)
				local h = (entity.height or 1.8)
				local x = entity.prevPosX and (entity.prevPosX + (entity.posX - entity.prevPosX) * 0.5) or entity.posX
				local z = entity.prevPosZ and (entity.prevPosZ + (entity.posZ - entity.prevPosZ) * 0.5) or entity.posZ
				draw(CFrame.new((x - ox) * scale, (entity.posY + h / 2) * scale, (z - oz) * scale), Vector3.new(w, h, w) * scale, def.color(entry))
			end
			self.count = finish()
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

entityBoxEsp({
	name = "PlayerESP",
	desc = "3D boxes around every player, coloured green near you to red far away.",
	filter = function(kind)
		return kind == "player"
	end,
	color = function(entry)
		local t = math.clamp(entry.distance / 64, 0, 1)
		return Color3.new(t, 1 - t, 0)
	end,
})

entityBoxEsp({
	name = "MobESP",
	desc = "3D boxes around mobs: red for hostile, green for passive.",
	filter = function(kind)
		return kind ~= "player"
	end,
	color = function(entry)
		return entry.kind == "hostile" and Color3.fromRGB(255, 60, 60) or Color3.fromRGB(60, 255, 90)
	end,
})

makeBlockEsp({ name = "PortalESP", desc = "Highlights nether and end portals through walls.", ids = { [90] = true, [119] = true, [120] = true }, color = Color3.fromRGB(170, 60, 255), range = 48 })
makeBlockEsp({ name = "BarrierESP", desc = "Shows invisible barrier blocks.", ids = { [166] = true }, color = Color3.fromRGB(255, 40, 40), range = 24 })

Module.new({
	name = "CameraDistance",
	category = "Render",
	desc = "Changes how far the third-person camera sits from you.",
	settings = {
		{ kind = "slider", name = "Distance", default = 8, min = 1, max = 30, step = 0.5 },
	},
	onEnable = function(self)
		local instance = Bridge.mc()
		if not instance or not instance.entityRenderer then
			error("minecraft only")
		end
		self.renderer = instance.entityRenderer
		self.saved = self.renderer.thirdPersonDistance
	end,
	onTick = function(self)
		if self.renderer then
			self.renderer.thirdPersonDistance = self:get("Distance")
			self.renderer.thirdPersonDistanceTemp = self:get("Distance")
		end
	end,
	onDisable = function(self)
		if self.renderer then
			self.renderer.thirdPersonDistance = self.saved or 4
			self.renderer.thirdPersonDistanceTemp = self.saved or 4
		end
	end,
})

Module.new({
	name = "Lsd",
	category = "Render",
	desc = "Trippy shifting colours and a wobbling field of view.",
	onEnable = function(self)
		local settings = Bridge.settings()
		self.savedFov = settings and settings.fovSetting
		self.cc = new("ColorCorrectionEffect", { Name = "WurstLsd", Saturation = 1, Parent = Lighting })
	end,
	onTick = function(self)
		local t = os.clock()
		self.cc.TintColor = Color3.fromHSV((t * 0.15) % 1, 0.45, 1)
		self.cc.Contrast = math.sin(t * 1.3) * 0.25
		local settings = Bridge.settings()
		if settings and self.savedFov then
			settings.fovSetting = self.savedFov + math.sin(t * 2) * 12
		end
	end,
	onDisable = function(self)
		if self.cc then
			self.cc:Destroy()
			self.cc = nil
		end
		local settings = Bridge.settings()
		if settings and self.savedFov then
			settings.fovSetting = self.savedFov
		end
	end,
})

function overlayRemover(def)
	return Module.new({
		name = def.name,
		category = "Render",
		desc = def.desc,
		onEnable = function(self)
			local instance = Bridge.mc()
			local target = instance and instance[def.field]
			if not target then
				error("minecraft only")
			end
			self.target = target
			for _, method in ipairs(def.methods) do
				target[method] = function() end
			end
		end,
		onDisable = function(self)
			if self.target then
				for _, method in ipairs(def.methods) do
					self.target[method] = nil
				end
				self.target = nil
			end
		end,
	})
end

overlayRemover({ name = "NoFireOverlay", desc = "Removes the fire covering your screen while you burn.", field = "itemRenderer", methods = { "renderFireInFirstPerson" } })
overlayRemover({ name = "NoOverlay", desc = "Removes the water and lava overlay when you are inside them.", field = "itemRenderer", methods = { "renderWaterOverlayTexture" } })
overlayRemover({ name = "NoPumpkin", desc = "Removes the pumpkin overlay when you wear a pumpkin.", field = "ingameGUI", methods = { "renderPumpkinOverlay" } })
overlayRemover({ name = "NoVignette", desc = "Removes the dark vignette around the screen edges.", field = "ingameGUI", methods = { "renderVignette" } })

Module.new({
	name = "AntiWobble",
	category = "Render",
	desc = "Stops the nether portal screen wobble. Use AntiBlind for nausea.",
	onEnable = function(self)
		local instance = Bridge.mc()
		if not instance then
			error("minecraft only")
		end
		self.gui = instance.ingameGUI
		self.gui.renderPortal = function() end
	end,
	onTick = function(self)
		local player = Bridge.player()
		if player then
			player.timeInPortal = 0
			player.prevTimeInPortal = 0
		end
	end,
	onDisable = function(self)
		if self.gui then
			self.gui.renderPortal = nil
			self.gui = nil
		end
		if self.player then
			self.player.isPotionActive = nil
			self.player = nil
		end
	end,
})

Module.new({
	name = "CameraNoClip",
	category = "Render",
	desc = "The third-person camera passes through blocks instead of zooming in.",
	onEnable = function(self)
		local instance = Bridge.mc()
		local renderer = instance and instance.entityRenderer
		if not renderer then
			error("minecraft only")
		end
		self.renderer = renderer
		local original = getmetatable(renderer).__index.orientCamera
		renderer.orientCamera = function(er, ...)
			local world = er.mc and er.mc.theWorld
			if world then
				world.rayTraceBlocks = function()
					return nil
				end
			end
			local results = { pcall(original, er, ...) }
			if world then
				world.rayTraceBlocks = nil
			end
			if not results[1] then
				error(results[2])
			end
			return unpack(results, 2)
		end
	end,
	onDisable = function(self)
		if self.renderer then
			self.renderer.orientCamera = nil
			self.renderer = nil
		end
	end,
})

Module.new({
	name = "TimeChanger",
	category = "Render",
	desc = "Changes the time of day on your screen only. The server keeps its own time.",
	settings = {
		{ kind = "slider", name = "Time", default = 6000, min = 0, max = 24000, step = 250 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function(self)
		local world = Bridge.world()
		if not world then
			return
		end
		if self.world ~= world then
			if self.world then
				self.world.getCelestialAngle = nil
			end
			self.world = world
			local module = self
			world.getCelestialAngle = function(w, partial)
				return w.provider:calculateCelestialAngle(module:get("Time"), partial)
			end
		end
	end,
	onDisable = function(self)
		if self.world then
			self.world.getCelestialAngle = nil
			self.world = nil
		end
	end,
})

Module.new({
	name = "Weather",
	category = "Render",
	desc = "Shows rain or a thunderstorm on your screen only. Turn on NoWeather instead for clear skies.",
	settings = {
		{ kind = "dropdown", name = "Mode", default = "Rain", options = { "Rain", "Thunder" } },
	},
	onEnable = function()
		if not isMinecraft() then
			error("minecraft only")
		end
	end,
	onTick = function(self)
		local world = Bridge.world()
		if world then
			local thunder = self:get("Mode") == "Thunder" and 1 or 0
			world.rainingStrength = 1
			world.prevRainingStrength = 1
			world.thunderingStrength = thunder
			world.prevThunderingStrength = thunder
		end
	end,
})

Module.new({
	name = "NoBob",
	category = "Render",
	desc = "Stops your view from bobbing while you walk.",
	onEnable = function(self)
		local settings = Bridge.settings()
		if not settings then
			error("minecraft only")
		end
		self.saved = settings.viewBobbing
		settings.viewBobbing = false
	end,
	onTick = function()
		local settings = Bridge.settings()
		if settings and settings.viewBobbing then
			settings.viewBobbing = false
		end
	end,
	onDisable = function(self)
		local settings = Bridge.settings()
		if settings and self.saved ~= nil then
			settings.viewBobbing = self.saved
		end
	end,
})

Module.new({
	name = "JumpCircle",
	category = "Render",
	desc = "Draws a ring that spreads out on the ground where you jump.",
	settings = {
		{ kind = "slider", name = "Size", default = 1.5, min = 0.5, max = 4, step = 0.25 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "JumpCircle", Parent = espFolder })
		self.rings = {}
		self.wasGround = true
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player then
			return
		end
		if Bridge.newTick(self) then
			if self.wasGround and not player.onGround and (player.motionY or 0) > 0 then
				local ring = new("CylinderHandleAdornment", {
					Adornee = workspace.Terrain,
					AlwaysOnTop = false,
					Color3 = Color3.fromHSV((os.clock() * 0.2) % 1, 0.6, 1),
					Transparency = 0.2,
					Height = 0.02 * Bridge.scale,
					Radius = 0.1,
					InnerRadius = 0.05,
					CFrame = CFrame.new(Bridge.renderPosition(player.posX, player.posY + 0.02, player.posZ)) * CFrame.Angles(math.pi / 2, 0, 0),
					Parent = self.folder,
				})
				table.insert(self.rings, { adornment = ring, born = os.clock() })
			end
			self.wasGround = player.onGround
		end
		local size = self:get("Size") * Bridge.scale
		for index = #self.rings, 1, -1 do
			local ring = self.rings[index]
			local age = (os.clock() - ring.born) / 0.7
			if age >= 1 then
				ring.adornment:Destroy()
				table.remove(self.rings, index)
			else
				local eased = 1 - (1 - age) ^ 3
				ring.adornment.Radius = math.max(size * eased, 0.1)
				ring.adornment.InnerRadius = math.max(size * eased - 0.12 * Bridge.scale, 0.05)
				ring.adornment.Transparency = 0.2 + 0.8 * age
			end
		end
	end,
	onDisable = function(self)
		if self.folder then
			self.folder:Destroy()
		end
		self.rings = {}
	end,
})

Module.new({
	name = "DamageNumbers",
	category = "Render",
	desc = "Shows floating numbers when mobs or players near you take damage or heal.",
	settings = {
		{ kind = "slider", name = "Range", default = 24, min = 8, max = 64, step = 4 },
		{ kind = "toggle", name = "Healing", default = false },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "WurstDamageNumbers", Parent = guiParent() })
		self.health = setmetatable({}, { __mode = "k" })
		self.popups = {}
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player then
			return
		end
		if Bridge.newTick(self) then
			local seen = {}
			for _, entry in ipairs(livingTargets(player, self:get("Range"), function()
				return true
			end)) do
				local entity = entry.entity
				seen[entity] = true
				local health = entityHealth(entity)
				local before = self.health[entity]
				if before and health and math.abs(health - before) >= 0.5 and (health < before or self:get("Healing")) then
					local amount = before - health
					local anchor = new("Attachment", {
						WorldPosition = Bridge.renderPosition(entity.posX + (math.random() - 0.5) * 0.6, entity.posY + (entity.height or 1.8) + 0.2, entity.posZ + (math.random() - 0.5) * 0.6),
						Parent = workspace.Terrain,
					})
					local gui = new("BillboardGui", {
						Adornee = anchor,
						AlwaysOnTop = true,
						LightInfluence = 0,
						Size = UDim2.fromOffset(80, 24),
						Parent = self.folder,
					})
					local text = new("TextLabel", {
						BackgroundTransparency = 1,
						Size = UDim2.fromScale(1, 1),
						Font = FONT,
						TextSize = 18,
						TextStrokeTransparency = 0.3,
						TextColor3 = amount > 0 and Color3.fromRGB(255, 85, 85) or Color3.fromRGB(85, 255, 85),
						Text = (amount > 0 and "-" or "+") .. string.format("%.1f", math.abs(amount) / 2) .. "\226\157\164",
						Parent = gui,
					})
					table.insert(self.popups, { anchor = anchor, gui = gui, text = text, born = os.clock(), base = anchor.WorldPosition })
				end
				self.health[entity] = health
			end
		end
		for index = #self.popups, 1, -1 do
			local popup = self.popups[index]
			local age = (os.clock() - popup.born) / 1.2
			if age >= 1 then
				popup.gui:Destroy()
				popup.anchor:Destroy()
				table.remove(self.popups, index)
			else
				popup.anchor.WorldPosition = popup.base + Vector3.new(0, age * 0.8 * Bridge.scale, 0)
				popup.text.TextTransparency = age * age
				popup.text.TextStrokeTransparency = 0.3 + 0.7 * age * age
			end
		end
	end,
	onDisable = function(self)
		for _, popup in ipairs(self.popups or {}) do
			popup.gui:Destroy()
			popup.anchor:Destroy()
		end
		self.popups = {}
		if self.folder then
			self.folder:Destroy()
		end
	end,
})

Module.new({
	name = "Trails",
	category = "Render",
	desc = "Leaves a short rainbow trail behind you that fades away.",
	settings = {
		{ kind = "slider", name = "Seconds", default = 2, min = 0.5, max = 6, step = 0.5 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "Trails", Parent = espFolder })
		self.dots = {}
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player then
			return
		end
		local here = Vector3.new(player.posX, player.posY + 0.05, player.posZ)
		if not self.last or (here - self.last).Magnitude > 0.2 then
			self.last = here
			local dot = new("BoxHandleAdornment", {
				Adornee = workspace.Terrain,
				AlwaysOnTop = false,
				ZIndex = 1,
				Color3 = Color3.fromHSV((os.clock() * 0.25) % 1, 0.7, 1),
				Transparency = 0.15,
				Size = Vector3.new(0.12, 0.04, 0.12) * Bridge.scale,
				CFrame = CFrame.new(Bridge.renderPosition(here.X, here.Y, here.Z)),
				Parent = self.folder,
			})
			table.insert(self.dots, { box = dot, born = os.clock() })
		end
		local life = self:get("Seconds")
		for index = #self.dots, 1, -1 do
			local dot = self.dots[index]
			local age = (os.clock() - dot.born) / life
			if age >= 1 then
				dot.box:Destroy()
				table.remove(self.dots, index)
			else
				dot.box.Transparency = 0.15 + 0.85 * age
			end
		end
	end,
	onDisable = function(self)
		if self.folder then
			self.folder:Destroy()
		end
		self.dots = {}
		self.last = nil
	end,
})

Module.new({
	name = "LogoutSpots",
	category = "Render",
	desc = "Marks where nearby players vanished (logged out), with their name and the time.",
	settings = {
		{ kind = "slider", name = "Keep minutes", default = 5, min = 1, max = 30, step = 1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "WurstLogoutSpots", Parent = guiParent() })
		self.boxFolder = new("Folder", { Name = "LogoutBoxes", Parent = espFolder })
		self.seen = {}
		self.spots = {}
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
				now[entity] = { x = entity.posX, y = entity.posY, z = entity.posZ, name = entityLabel(entity) }
			end
		end
		for entity, last in pairs(self.seen) do
			if not now[entity] then
				local dx, dz = last.x - player.posX, last.z - player.posZ
				if math.sqrt(dx * dx + dz * dz) < 40 then
					local box = new("BoxHandleAdornment", {
						Adornee = workspace.Terrain,
						AlwaysOnTop = true,
						ZIndex = 1,
						Color3 = Color3.fromRGB(255, 80, 80),
						Transparency = 0.6,
						Size = Vector3.new(0.6, 1.8, 0.6) * Bridge.scale,
						CFrame = CFrame.new(Bridge.renderPosition(last.x, last.y + 0.9, last.z)),
						Parent = self.boxFolder,
					})
					local anchor = new("Attachment", {
						WorldPosition = Bridge.renderPosition(last.x, last.y + 2.2, last.z),
						Parent = workspace.Terrain,
					})
					local gui = new("BillboardGui", {
						Adornee = anchor,
						AlwaysOnTop = true,
						LightInfluence = 0,
						Size = UDim2.fromOffset(200, 18),
						Parent = self.folder,
					})
					new("TextLabel", {
						BackgroundTransparency = 1,
						Size = UDim2.fromScale(1, 1),
						Font = FONT,
						TextSize = 14,
						TextColor3 = Color3.fromRGB(255, 120, 120),
						TextStrokeTransparency = 0.4,
						Text = string.format("%s (%s)", tostring(last.name), os.date("%H:%M")),
						Parent = gui,
					})
					table.insert(self.spots, { box = box, anchor = anchor, gui = gui, born = os.clock() })
				end
			end
		end
		self.seen = now
		local keep = self:get("Keep minutes") * 60
		for index = #self.spots, 1, -1 do
			local spot = self.spots[index]
			if os.clock() - spot.born > keep then
				spot.box:Destroy()
				spot.anchor:Destroy()
				spot.gui:Destroy()
				table.remove(self.spots, index)
			end
		end
	end,
	onDisable = function(self)
		for _, spot in ipairs(self.spots or {}) do
			spot.anchor:Destroy()
		end
		self.spots = {}
		if self.folder then
			self.folder:Destroy()
		end
		if self.boxFolder then
			self.boxFolder:Destroy()
		end
	end,
})

Module.new({
	name = "NoScoreboard",
	category = "Render",
	desc = "Hides the scoreboard on the side of the screen.",
	onEnable = function(self)
		local instance = Bridge.mc()
		local gui = instance and instance.ingameGUI
		if not gui then
			error("minecraft only")
		end
		self.gui = gui
		gui.renderScoreboard = function() end
	end,
	onDisable = function(self)
		if self.gui then
			self.gui.renderScoreboard = nil
			self.gui = nil
		end
	end,
})

makeBlockEsp({ name = "SpawnerESP", desc = "Highlights mob spawners through walls.", ids = { [52] = true }, color = Color3.fromRGB(255, 140, 0), range = 64 })

Module.new({
	name = "BreakProgress",
	category = "Render",
	desc = "Shows how far along the block you are mining is, as a percentage under your crosshair.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.label = label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.5, px(10)),
			Size = UDim2.fromOffset(px(60), px(10)),
			TextStrokeTransparency = 0.4,
			Text = "",
			Parent = hudRoot,
		})
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local controller = instance and instance.playerController
		if not controller or not self.label then
			return
		end
		local damage = controller.curBlockDamageMP or 0
		if controller.isHittingBlock and damage > 0 then
			local percent = math.clamp(damage, 0, 1)
			self.label.Text = string.format("%d%%", math.floor(percent * 100))
			self.label.TextColor3 = Color3.fromRGB(255, 85, 85):Lerp(Color3.fromRGB(85, 255, 85), percent)
		else
			self.label.Text = ""
		end
	end,
	onDisable = function(self)
		if self.label then
			self.label:Destroy()
			self.label = nil
		end
	end,
})

Module.new({
	name = "HitMarker",
	category = "Render",
	desc = "Flashes a small X on your crosshair and plays a click when you hit something.",
	settings = {
		{ kind = "toggle", name = "Sound", default = true },
	},
	onEnable = function(self)
		if not Bridge.mc() then
			error("minecraft only")
		end
		local size = px(14)
		self.root = new("Frame", {
			Name = "HitMarker",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
			Parent = hudRoot,
		})
		self.lines = {}
		for _, angle in ipairs({ 45, -45 }) do
			local line = new("Frame", {
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(size, math.max(px(1), 2)),
				Rotation = angle,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 1,
				Parent = self.root,
			})
			table.insert(self.lines, line)
		end
		self.sound = new("Sound", {
			SoundId = "rbxasset://sounds/electronicpingshort.wav",
			Volume = 0.4,
			PlaybackSpeed = 1.6,
			Parent = self.root,
		})
		local module = self
		Bridge.setAttackHook("HitMarker", {
			order = 100,
			post = function()
				module.hitAt = os.clock()
			end,
		})
	end,
	onTick = function(self)
		if self.hitAt and self.hitAt ~= self.playedAt then
			self.playedAt = self.hitAt
			if self:get("Sound") then
				pcall(function()
					self.sound:Play()
				end)
			end
		end
		local age = os.clock() - (self.hitAt or 0)
		local transparency = age < 0.3 and age / 0.3 or 1
		for _, line in ipairs(self.lines or {}) do
			line.BackgroundTransparency = transparency
		end
	end,
	onDisable = function(self)
		Bridge.setAttackHook("HitMarker", nil)
		if self.root then
			self.root:Destroy()
			self.root = nil
		end
	end,
})

makeBlockEsp({ name = "StorageESP", desc = "Highlights furnaces, dispensers, droppers, hoppers, brewing stands and ender chests through walls.", ids = { [61] = true, [62] = true, [23] = true, [158] = true, [154] = true, [117] = true, [130] = true }, color = Color3.fromRGB(255, 200, 60), range = 48 })

Module.new({
	name = "PlayerFinder",
	category = "Render",
	desc = "Marks where loud sounds happen far away (mining, fighting, doors, explosions), which often gives away players outside your view distance.",
	settings = {
		{ kind = "slider", name = "Min Distance", default = 48, min = 16, max = 160, step = 8 },
		{ kind = "slider", name = "Seconds", default = 20, min = 5, max = 120, step = 5 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "PlayerFinder", Parent = espFolder })
		self.marks = {}
		self.queue = {}
		local module = self
		Bridge.setSoundHook("PlayerFinder", function(packet)
			table.insert(module.queue, { packet:getX(), packet:getY(), packet:getZ(), packet:getSoundName() })
		end)
		local handler = Bridge.mc():getNetHandler()
		if handler then
			self.handler = handler
			self.previousEffect = rawget(handler, "handleEffect")
			local original = self.previousEffect or getmetatable(handler).__index.handleEffect
			self.effectHook = function(nh, packet, ...)
				pcall(function()
					local pos = packet:getSoundPos()
					table.insert(module.queue, { pos:getX() + 0.5, pos:getY() + 0.5, pos:getZ() + 0.5, "effect" })
				end)
				return original(nh, packet, ...)
			end
			handler.handleEffect = self.effectHook
		end
	end,
	onTick = function(self)
		local player = Bridge.player()
		if not player then
			return
		end
		Bridge.refreshSoundHook()
		local minDistance = self:get("Min Distance")
		while #self.queue > 0 do
			local sound = table.remove(self.queue, 1)
			local dx, dz = sound[1] - player.posX, sound[3] - player.posZ
			if math.sqrt(dx * dx + dz * dz) >= minDistance and #self.marks < 64 then
				local box = new("BoxHandleAdornment", {
					Adornee = workspace.Terrain,
					AlwaysOnTop = true,
					ZIndex = 2,
					Color3 = Color3.fromRGB(255, 70, 70),
					Transparency = 0.35,
					Size = Vector3.new(1, 1, 1) * Bridge.scale,
					CFrame = CFrame.new(Bridge.renderPosition(sound[1], sound[2], sound[3])),
					Parent = self.folder,
				})
				table.insert(self.marks, { box = box, born = os.clock(), pos = sound })
			end
		end
		local life = self:get("Seconds")
		for index = #self.marks, 1, -1 do
			local mark = self.marks[index]
			local age = (os.clock() - mark.born) / life
			if age >= 1 then
				mark.box:Destroy()
				table.remove(self.marks, index)
			else
				mark.box.Transparency = 0.35 + 0.6 * age
				mark.box.CFrame = CFrame.new(Bridge.renderPosition(mark.pos[1], mark.pos[2], mark.pos[3]))
			end
		end
	end,
	onDisable = function(self)
		Bridge.setSoundHook("PlayerFinder", nil)
		if self.handler and rawget(self.handler, "handleEffect") == self.effectHook then
			self.handler.handleEffect = self.previousEffect
		end
		self.handler = nil
		if self.folder then
			self.folder:Destroy()
		end
		self.marks = {}
		self.queue = {}
	end,
})

Module.new({
	name = "Overlay",
	category = "Render",
	desc = "Draws a box on the block you are breaking that grows as the block breaks.",
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.box = new("BoxHandleAdornment", {
			Adornee = workspace.Terrain,
			AlwaysOnTop = false,
			ZIndex = 1,
			Transparency = 1,
			Size = Vector3.new(1, 1, 1),
			Parent = espFolder,
		})
	end,
	onTick = function(self)
		local instance = Bridge.mc()
		local controller = instance and instance.playerController
		if not controller or not self.box then
			return
		end
		local damage = controller.curBlockDamageMP or 0
		local block = controller.currentBlock
		if controller.isHittingBlock and damage > 0 and block then
			local ok, x, y, z = pcall(function()
				return block:getX(), block:getY(), block:getZ()
			end)
			if ok then
				local progress = math.clamp(damage, 0, 1)
				self.box.Size = Vector3.new(progress, progress, progress) * Bridge.scale * 1.002
				self.box.CFrame = CFrame.new(Bridge.renderPosition(x + 0.5, y + 0.5, z + 0.5))
				self.box.Color3 = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(60, 255, 60), progress)
				self.box.Transparency = 0.45
				return
			end
		end
		self.box.Transparency = 1
	end,
	onDisable = function(self)
		if self.box then
			self.box:Destroy()
			self.box = nil
		end
	end,
})

local function hex(value)
	return Color3.fromRGB(tonumber(string.sub(value, 1, 2), 16), tonumber(string.sub(value, 3, 4), 16), tonumber(string.sub(value, 5, 6), 16))
end

SHADER_PACKS = {
	["Vibrant Visuals"] = {
		desc = "Mojang's Vibrant Visuals look: lifted soft shadows, warm haloed sun, clear teal water.",
		day = { sun = 1.0, sunColor = hex("FFEAD2"), fill = Color3.new(0.74, 0.77, 0.86), exposure = 0.05, saturation = 0.12, contrast = 0.08, brightness = 0.02, tint = hex("FFF8F0"), fog = { 1.0, 1.0, 1.05 } },
		sunset = { sunColor = hex("FFB48C"), fill = Color3.new(0.72, 0.68, 0.72), exposure = 0.1, tint = hex("FFE6D6"), saturation = 0.14, fog = { 1.25, 0.85, 0.7 } },
		night = { moon = 0.22, moonColor = hex("9DB4D8"), fill = Color3.new(0.78, 0.86, 1.0), exposure = 0.3, tint = hex("D8E0FF"), saturation = -0.15, contrast = 0.06, brightness = -0.01, fog = { 0.55, 0.62, 0.8 } },
		bloom = { 0.6, 32, 1.2 },
		rays = { 0.08, 0.18, 0.6 },
		vignette = 0.15,
		shadowSoftness = 0.35,
		water = { color = hex("3F7F96"), clarity = 0.5, reflect = 0.25 },
		shadow = { resolution = 8, darkness = 0.38, color = hex("1E2A4A") },
		sky = { day = { 1.03, 0.95, 0.82 }, sunset = { 1.1, 0.9, 0.85 }, night = { 0.9, 0.95, 1.2 }, fan = { 1.0, 0.85, 0.75 } },
		leaves = 0.2,
		motion = { leaves = 0.15, plants = 0.25, speed = 0.8, water = 0.15 },
	},
	BSL = {
		desc = "BSL-style: crisp shadows, saturated greens, golden sunsets and teal nights.",
		day = { sun = 1.1, sunColor = hex("FFF4E0"), fill = Color3.new(0.62, 0.68, 0.8), exposure = 0, saturation = 0.2, contrast = 0.15, brightness = 0.01, tint = hex("FFFAF2"), fog = { 0.95, 1.0, 1.08 } },
		sunset = { sunColor = hex("FF9A40"), fill = Color3.new(0.66, 0.56, 0.5), exposure = 0.05, tint = hex("FFD9A8"), saturation = 0.22, fog = { 1.35, 0.95, 0.6 } },
		night = { moon = 0.25, moonColor = hex("7FD0E6"), fill = Color3.new(0.62, 0.88, 1.0), exposure = 0.15, tint = hex("A8D0E8"), saturation = -0.1, contrast = 0.12, brightness = -0.02, fog = { 0.4, 0.62, 0.75 } },
		bloom = { 0.9, 24, 1.0 },
		rays = { 0.12, 0.25, 0.4 },
		vignette = 0.25,
		shadowSoftness = 0.15,
		water = { color = hex("2F5F8A"), clarity = 0.35, reflect = 0.45 },
		shadow = { resolution = 16, darkness = 0.5, color = hex("141C2C") },
		sky = { day = { 0.8, 0.78, 0.72 }, sunset = { 1.2, 1.05, 0.7 }, night = { 0.6, 1.1, 1.2 }, fan = { 1.1, 1.0, 0.6 } },
		leaves = 0.5,
		motion = { leaves = 0.5, plants = 0.6, speed = 1.5, water = 0.45 },
	},
	Complementary = {
		desc = "Complementary-style: pastel haze, warm yellow sun, bright blue shade, violet nights.",
		day = { sun = 0.8, sunColor = hex("FFD893"), fill = Color3.new(0.8, 0.84, 0.97), exposure = 0.08, saturation = -0.05, contrast = 0.05, brightness = 0.03, tint = hex("FFF6F4"), fog = { 1.0, 1.0, 1.06 } },
		sunset = { sunColor = hex("FF6A26"), fill = Color3.new(0.84, 0.76, 0.78), exposure = 0.15, tint = hex("FFDCCB"), saturation = 0.05, fog = { 1.3, 1.0, 0.85 } },
		night = { moon = 0.2, moonColor = hex("BFB3FF"), fill = Color3.new(0.86, 0.84, 1.0), exposure = 0.45, tint = hex("C8C4E6"), saturation = -0.2, contrast = 0.05, brightness = 0, fog = { 0.6, 0.62, 0.8 } },
		bloom = { 0.5, 40, 1.1 },
		rays = { 0.15, 0.35, 0.8 },
		vignette = 0.12,
		shadowSoftness = 0.45,
		water = { color = hex("3A5F7A"), clarity = 0.3, reflect = 0.6 },
		shadow = { resolution = 16, darkness = 0.32, color = hex("2A2850") },
		sky = { day = { 1.15, 1.0, 0.8 }, sunset = { 1.1, 0.95, 1.05 }, night = { 1.1, 1.0, 1.3 }, fan = { 1.0, 0.85, 1.0 } },
		leaves = 0.65,
		motion = { leaves = 0.6, plants = 0.85, speed = 1.0, water = 0.25 },
	},
}

SHADER_PACK_ORDER = { "Vibrant Visuals", "BSL", "Complementary" }

SHADER_DEFERRED = {}

function shaderDefer(fn)
	table.insert(SHADER_DEFERRED, fn)
end

function shaderRunDeferred()
	while #SHADER_DEFERRED > 0 do
		local fn = table.remove(SHADER_DEFERRED, 1)
		local ok, err = pcall(fn)
		if not ok then
			Library:notify("Shaders menu: " .. tostring(err), 4)
		end
	end
end

SHADER_ATMOS = {
	["Vibrant Visuals"] = {
		zenith = { hex("7B99CC"), hex("B0A09E"), hex("1A2233") },
		horizon = { hex("D4CBCE"), hex("CA8A76"), hex("2A3448") },
		fan = hex("E89A78"), fanGain = 1.0,
		haze = hex("D9AB95"), hazeAmount = 0.5, hazeSunsetOnly = false,
		fogStart = 0.55,
	},
	BSL = {
		zenith = { hex("5A77A0"), hex("B2815C"), hex("13222C") },
		horizon = { hex("7A9ABD"), hex("FCEE98"), hex("213C4D") },
		fan = hex("FFC860"), fanGain = 1.3,
		haze = hex("FCEE98"), hazeAmount = 0.6, hazeSunsetOnly = true,
		fogStart = 0.8,
	},
	Complementary = {
		zenith = { hex("90A4C5"), hex("B39BB5"), hex("313545") },
		horizon = { hex("D8D6E3"), hex("FDEFC7"), hex("3A3E52") },
		fan = hex("F5B58A"), fanGain = 1.15,
		haze = hex("E6BE9B"), hazeAmount = 0.4, hazeSunsetOnly = false,
		fogStart = 0.4,
	},
}

function shaderAtmosPick(set, day, sunset)
	return set[3]:Lerp(set[1], day):Lerp(set[2], sunset)
end

function shaderLum(r, g, b)
	return r * 0.2126 + g * 0.7152 + b * 0.0722
end

function shaderToward(r, g, b, target, w, expected)
	local k = math.clamp(shaderLum(r, g, b) / math.max(expected, 0.02), 0, 1)
	return r + (target.R * k - r) * w, g + (target.G * k - g) * w, b + (target.B * k - b) * w
end

SHADER_LIGHTING_PROPS = {
	"Technology",
	"Brightness",
	"Ambient",
	"OutdoorAmbient",
	"EnvironmentDiffuseScale",
	"EnvironmentSpecularScale",
	"ClockTime",
	"GlobalShadows",
	"ExposureCompensation",
	"ColorShift_Top",
	"ColorShift_Bottom",
	"GeographicLatitude",
	"ShadowSoftness",
}

shaderLightingUsers = {}

function shaderLightingAcquire(name)
	if next(shaderLightingUsers) == nil then
		shaderLightingBaseline = {}
		for _, prop in ipairs(SHADER_LIGHTING_PROPS) do
			shaderLightingBaseline[prop] = Lighting[prop]
		end
		shaderLightingBaseline.ShadowSoftness = Lighting.ShadowSoftness
	end
	shaderLightingUsers[name] = true
end

function shaderLightingRelease(name)
	shaderLightingUsers[name] = nil
	if next(shaderLightingUsers) == nil and shaderLightingBaseline then
		for prop, value in pairs(shaderLightingBaseline) do
			pcall(function()
				Lighting[prop] = value
			end)
		end
		shaderLightingBaseline = nil
	end
end

function makeVignetteImage()
	local size = 96
	local image = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(size, size) })
	local data = buffer.create(size * size * 4)
	for y = 0, size - 1 do
		for x = 0, size - 1 do
			local dx = (x + 0.5) / size * 2 - 1
			local dy = (y + 0.5) / size * 2 - 1
			local d = math.sqrt(dx * dx + dy * dy) / math.sqrt(2)
			local a = math.clamp((d - 0.45) / 0.55, 0, 1) ^ 1.6
			local index = (y * size + x) * 4
			buffer.writeu8(data, index, 0)
			buffer.writeu8(data, index + 1, 0)
			buffer.writeu8(data, index + 2, 0)
			buffer.writeu8(data, index + 3, math.floor(a * 255))
		end
	end
	image:WritePixelsBuffer(Vector2.zero, image.Size, data)
	return image
end

function makeGlowImage()
	local size = 128
	local image = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(size, size) })
	local data = buffer.create(size * size * 4)
	for y = 0, size - 1 do
		for x = 0, size - 1 do
			local dx = (x + 0.5) / size * 2 - 1
			local dy = (y + 0.5) / size * 2 - 1
			local d = math.sqrt(dx * dx + dy * dy)
			local square = math.max(math.abs(dx), math.abs(dy))
			local core = square < 0.07 and 1 or math.clamp(1 - (square - 0.07) / 0.025, 0, 1)
			local halo = math.clamp(1 - d, 0, 1) ^ 3.2
			local a = math.clamp(core + halo * 0.35, 0, 1)
			local index = (y * size + x) * 4
			buffer.writeu8(data, index, 255)
			buffer.writeu8(data, index + 1, math.floor(235 + 20 * core))
			buffer.writeu8(data, index + 2, math.floor(200 + 55 * core))
			buffer.writeu8(data, index + 3, math.floor(a * 255))
		end
	end
	image:WritePixelsBuffer(Vector2.zero, image.Size, data)
	return image
end

local function lerpNumber(a, b, t)
	return a + (b - a) * t
end

function shaderBlend(pack, day, sunset, rain)
	local d, n, s = pack.day, pack.night, pack.sunset
	local out = {}
	out.sun = d.sun * day * (1 - rain * 0.7)
	out.moon = n.moon * (1 - day) * (1 - rain)
	out.fill = n.fill:Lerp(d.fill, day)
	if s.fill then
		out.fill = out.fill:Lerp(s.fill, sunset)
	end
	out.fill = out.fill:Lerp(Color3.new(0.95, 0.95, 0.96), rain * 0.4)
	out.exposure = lerpNumber(lerpNumber(n.exposure or 0, d.exposure, day), s.exposure or d.exposure, sunset)
	out.saturation = lerpNumber(n.saturation, d.saturation, day)
	out.saturation = lerpNumber(out.saturation, s.saturation, sunset) - rain * 0.08
	out.contrast = lerpNumber(n.contrast, d.contrast, day)
	out.brightness = lerpNumber(n.brightness, d.brightness, day)
	out.tint = n.tint:Lerp(d.tint, day):Lerp(s.tint, sunset):Lerp(Color3.fromRGB(242, 244, 248), rain * 0.3)
	out.sunColor = d.sunColor:Lerp(s.sunColor, sunset)
	if day < 0.5 then
		out.sunColor = n.moonColor:Lerp(out.sunColor, day * 2)
	end
	out.rays = lerpNumber(pack.rays[1], pack.rays[2], sunset)
	local fog = {}
	for i = 1, 3 do
		fog[i] = lerpNumber(lerpNumber(n.fog[i], d.fog[i], day), s.fog[i], sunset)
		fog[i] = lerpNumber(fog[i], 1, rain * 0.7)
	end
	out.fog = fog
	return out
end

Module.new({
	name = "Shaders",
	category = "Shaders",
	desc = "Shader packs: Vibrant Visuals, BSL and Complementary styles with day, sunset, night and rain looks.",
	settings = {
		{ kind = "dropdown", name = "Pack", default = "Vibrant Visuals", options = SHADER_PACK_ORDER },
		{ kind = "slider", name = "Strength", default = 1, min = 0.2, max = 1.5, step = 0.05 },
		{ kind = "toggle", name = "Sun Lighting", default = true },
		{ kind = "toggle", name = "Shadows", default = true },
		{ kind = "toggle", name = "Water", default = true },
		{ kind = "toggle", name = "Waving Foliage", default = true },
		{ kind = "toggle", name = "Sun Glow", default = true },
		{ kind = "toggle", name = "Bloom", default = true },
		{ kind = "toggle", name = "God Rays", default = true },
		{ kind = "toggle", name = "Vignette", default = true },
		{ kind = "toggle", name = "Dark Nights", default = false },
		{ kind = "toggle", name = "Future Lighting", default = false },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		shaderLightingAcquire("Shaders")
		self.cc = new("ColorCorrectionEffect", { Name = "WurstShaderCC", Parent = Lighting })
		self.bloom = new("BloomEffect", { Name = "WurstShaderBloom", Parent = Lighting })
		self.rays = new("SunRaysEffect", { Name = "WurstShaderRays", Parent = Lighting })
		self.vignette = new("ImageLabel", {
			Name = "WurstVignette",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ScaleType = Enum.ScaleType.Stretch,
			ImageTransparency = 1,
			ZIndex = 0,
			Parent = hudRoot,
		})
		pcall(function()
			self.vignette.ImageContent = Content.fromObject(makeVignetteImage())
		end)
		self.sunAnchor = new("Part", {
			Name = "WurstSun",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Transparency = 1,
			Size = Vector3.new(1, 1, 1),
			Parent = workspace,
		})
		self.sunGui = new("BillboardGui", {
			Name = "Glow",
			LightInfluence = 0,
			AlwaysOnTop = false,
			Size = UDim2.fromScale(230, 230),
			Parent = self.sunAnchor,
		})
		self.sunImage = new("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Parent = self.sunGui,
		})
		pcall(function()
			self.sunImage.ImageContent = Content.fromObject(makeGlowImage())
		end)
		pcall(function()
			Lighting.Technology = self:get("Future Lighting") and Enum.Technology.Future or Enum.Technology.ShadowMap
		end)
		Lighting.GeographicLatitude = -23.5
		Lighting.EnvironmentDiffuseScale = 0.15
		Lighting.EnvironmentSpecularScale = 0.4
		local renderer = Bridge.mc().entityRenderer
		self.renderer = renderer
		local original = getmetatable(renderer).__index.updateFogColor
		local module = self
		renderer.updateFogColor = function(er, partial)
			original(er, partial)
			local viewOk, viewBlock = pcall(function()
				return er:getBlockAtEntityViewpoint(er.mc:getRenderViewEntity(), partial)
			end)
			local blockModule = Bridge.module("Game.block.Block")
			local viewId = viewOk and viewBlock and blockModule and blockModule.getIdFromBlock(viewBlock) or 0
			module.viewInWater = viewId == 8 or viewId == 9
			local look = module.enabled and module.look
			if look and (module.underwater or module.viewInWater) and WATER_PACKS[module:get("Pack")] then
				local water = WATER_PACKS[module:get("Pack")].underwater
				local light = 0.12 + 0.88 * (module.day or 1)
				er.fogColorRed = water.R * light
				er.fogColorGreen = water.G * light
				er.fogColorBlue = water.B * light
				return
			end
			if look and module.horizonTarget and not module.viewInWater then
				local w = module.atmosWeight or 0
				local r, g, b = shaderToward(er.fogColorRed, er.fogColorGreen, er.fogColorBlue, module.horizonTarget, w, module.expectedSky or 0.6)
				local atmos = module.atmos
				local haze = module.hazeAmount or 0
				if atmos and haze > 0 then
					local yawOk, yaw = pcall(function()
						return er.mc:getRenderViewEntity().rotationYaw
					end)
					if yawOk and type(yaw) == "number" then
						local lookX = -math.sin(math.rad(yaw))
						local facing = (lookX * (module.sunSide or 1)) * 0.5 + 0.5
						local amount = haze * facing * facing
						r = r + (atmos.haze.R * (module.expectedK or 1) - r) * amount
						g = g + (atmos.haze.G * (module.expectedK or 1) - g) * amount
						b = b + (atmos.haze.B * (module.expectedK or 1) - b) * amount
					end
				end
				er.fogColorRed = math.clamp(r, 0, 1)
				er.fogColorGreen = math.clamp(g, 0, 1)
				er.fogColorBlue = math.clamp(b, 0, 1)
			end
		end
		local skyRenderer = Bridge.mc().renderGlobal and Bridge.mc().renderGlobal.skyRenderer
		if skyRenderer then
			self.skyRenderer = skyRenderer
			local skyClass = getmetatable(skyRenderer).__index
			local function absolute(r, g, b, target)
				if not module.enabled or not target or not module:get("Sun Lighting") then
					return r, g, b
				end
				return shaderToward(r, g, b, target, module.atmosWeight or 0, module.expectedSky or 0.6)
			end
			skyRenderer.drawSkyPlane = function(sr, r, g, b, ...)
				local nr, ng, nb = absolute(r, g, b, module.zenithTarget)
				module.lastSky = Color3.new(math.clamp(nr, 0, 1), math.clamp(ng, 0, 1), math.clamp(nb, 0, 1))
				return skyClass.drawSkyPlane(sr, nr, ng, nb, ...)
			end
			skyRenderer.drawLowerPlane = function(sr, r, g, b, ...)
				local nr, ng, nb = absolute(r, g, b, module.horizonTarget)
				return skyClass.drawLowerPlane(sr, nr, ng, nb, ...)
			end
			skyRenderer.drawSunriseFan = function(sr, r, g, b, a, ...)
				local atmos = module.atmos
				local nr, ng, nb = r, g, b
				if atmos and module.enabled and module:get("Sun Lighting") then
					local w = module.atmosWeight or 0
					nr, ng, nb = r + (atmos.fan.R - r) * w, g + (atmos.fan.G - g) * w, b + (atmos.fan.B - b) * w
					a = math.min((a or 0) * (1 + (atmos.fanGain - 1) * w), 1)
				end
				module.lastFan = { nr, ng, nb, a or 0, os.clock() }
				return skyClass.drawSunriseFan(sr, nr, ng, nb, a, ...)
			end
		end
		self.managed = {}
		self:syncManaged()
	end,
	onChanged = function(self)
		if self.enabled then
			self:syncManaged()
		end
	end,
	onTick = function(self)
		local world = Bridge.world()
		if not world then
			return
		end
		local pack = SHADER_PACKS[self:get("Pack")] or SHADER_PACKS["Vibrant Visuals"]
		self.pack = pack
		local ok, angle = pcall(world.getCelestialAngle, world, 0)
		if not ok or type(angle) ~= "number" then
			return
		end
		local sunY = math.cos(angle * math.pi * 2)
		local day = math.clamp(sunY * 3 + 0.3, 0, 1)
		local sunset = math.clamp(1 - math.abs(sunY) * 3.5, 0, 1)
		local rainOk, rain = pcall(world.getRainStrength, world, 0)
		rain = rainOk and type(rain) == "number" and rain or 0
		local look = shaderBlend(pack, day, sunset, rain)
		self.look, self.day, self.sunset, self.rain = look, day, sunset, rain
		local skyTint = {}
		for i = 1, 3 do
			local value = lerpNumber(pack.sky.night[i], pack.sky.day[i], day)
			value = lerpNumber(value, pack.sky.sunset[i], sunset)
			skyTint[i] = lerpNumber(value, 1, rain * 0.7)
		end
		self.skyTint = skyTint
		local atmos = SHADER_ATMOS[self:get("Pack")] or SHADER_ATMOS["Vibrant Visuals"]
		self.atmos = atmos
		self.zenithTarget = shaderAtmosPick(atmos.zenith, day, sunset)
		self.horizonTarget = shaderAtmosPick(atmos.horizon, day, sunset)
		self.atmosWeight = 0.75 * math.min(self:get("Strength"), 1) * (1 - 0.7 * rain)
		self.expectedSky = 0.03 + 0.62 * day
		self.expectedK = math.clamp(0.25 + day, 0, 1)
		self.sunSide = -math.sin(angle * math.pi * 2) >= 0 and 1 or -1
		self.hazeAmount = atmos.hazeAmount * (atmos.hazeSunsetOnly and sunset or (0.3 + 0.7 * sunset)) * self.atmosWeight * (1 - rain)
		local s = self:get("Strength")
		local strength = math.min(s, 1)
		if self:get("Sun Lighting") then
			local technology = self:get("Future Lighting") and Enum.Technology.Future or Enum.Technology.ShadowMap
			if self.technology ~= technology then
				self.technology = technology
				pcall(function()
					Lighting.Technology = technology
				end)
			end
			Lighting.ClockTime = (angle * 24 + 12) % 24
			Lighting.Brightness = (look.sun + look.moon) * s
			local fill = look.fill
			if self:get("Dark Nights") then
				local dim = 1 - 0.35 * (1 - day)
				fill = Color3.new(fill.R * dim, fill.G * dim, fill.B * dim)
			end
			fill = Color3.new(1, 1, 1):Lerp(fill, strength)
			Lighting.Ambient = fill
			Lighting.OutdoorAmbient = fill
			Lighting.ColorShift_Top = look.sunColor
			local exposure = look.exposure
			if self:get("Dark Nights") then
				exposure = exposure * (1 - 0.5 * (1 - day))
			end
			Lighting.ExposureCompensation = exposure * s
			Lighting.ShadowSoftness = pack.shadowSoftness
		end
		local player = Bridge.player()
		local underwater = false
		if player then
			local eyeId = blockIdAt(world, math.floor(player.posX), math.floor(player.posY + 1.62), math.floor(player.posZ))
			underwater = eyeId == 8 or eyeId == 9
		end
		underwater = underwater or self.viewInWater == true
		self.underwater = underwater
		self.cc.Brightness = look.brightness * s
		self.cc.Contrast = look.contrast * s
		self.cc.Saturation = look.saturation * s
		self.cc.TintColor = Color3.new(1, 1, 1):Lerp(look.tint, strength)
		if underwater then
			local waterPack = WATER_PACKS[self:get("Pack")]
			local water = waterPack and waterPack.underwater or pack.water.color
			self.cc.TintColor = self.cc.TintColor:Lerp(Color3.new(0.6 + water.R * 0.4, 0.8 + water.G * 0.2, 0.9 + water.B * 0.1), 0.35)
			self.cc.Saturation = look.saturation * s + 0.1
		end
		if not self.blur or not self.blur.Parent then
			self.blur = new("BlurEffect", { Name = "WurstShaderBlur", Size = 0, Parent = Lighting })
		end
		self.blur.Size = underwater and 2 or 0
		self.bloom.Enabled = self:get("Bloom")
		self.bloom.Intensity = pack.bloom[1] * s
		self.bloom.Size = pack.bloom[2]
		self.bloom.Threshold = pack.bloom[3]
		self.rays.Enabled = self:get("God Rays") and day > 0.05
		self.rays.Intensity = look.rays * s * (1 - rain)
		self.rays.Spread = pack.rays[3]
		self.vignette.Visible = self:get("Vignette")
		self.vignette.ImageTransparency = 1 - math.clamp(pack.vignette * s * (1.4 - day * 0.4), 0, 1)
		local camera = workspace.CurrentCamera
		local sunDir = Vector3.new(-math.sin(angle * math.pi * 2), sunY, 0)
		local showSun = self:get("Sun Glow") and sunY > -0.05 and rain < 0.5
		self.sunGui.Enabled = showSun
		if showSun then
			self.sunAnchor.CFrame = CFrame.new(camera.CFrame.Position + sunDir.Unit * 900)
			self.sunImage.ImageColor3 = Color3.new(1, 1, 1):Lerp(look.sunColor, 0.5 + sunset * 0.5)
			self.sunImage.ImageTransparency = math.clamp(0.3 + rain + (1 - day) * 0.4, 0, 1)
		end
	end,
	onDisable = function(self)
		for _, key in ipairs({ "cc", "bloom", "rays", "vignette", "sunAnchor", "blur" }) do
			if self[key] then
				self[key]:Destroy()
				self[key] = nil
			end
		end
		if self.renderer then
			self.renderer.updateFogColor = nil
			self.renderer = nil
		end
		if self.skyRenderer then
			self.skyRenderer.drawSkyPlane = nil
			self.skyRenderer.drawLowerPlane = nil
			self.skyRenderer.drawSunriseFan = nil
			self.skyRenderer = nil
		end
		for name in pairs(self.managed or {}) do
			local module = modulesByName[name]
			if module and module.enabled then
				module:setEnabled(false, true)
			end
		end
		self.managed = {}
		shaderLightingRelease("Shaders")
		self.look = nil
	end,
})

shadersModule = modulesByName["Shaders"]

function shadersModule:apply()
	self:syncManaged()
end

function shadersModule:syncManaged()
	local pack = SHADER_PACKS[self:get("Pack")] or SHADER_PACKS["Vibrant Visuals"]
	local wanted = {
		PixelShadows = self:get("Shadows"),
		ShaderWater = self:get("Water"),
		WavingLeaves = self:get("Waving Foliage"),
	}
	local water = modulesByName["RealisticWater"]
	if water then
		water.settingsByName["Reflectance"].value = pack.water.reflect
		water.settingsByName["Clarity"].value = pack.water.clarity
		water.packColor = pack.water.color
	end
	local pixel = modulesByName["PixelShadows"]
	if pixel then
		local changed = pixel.settingsByName["Resolution"].value ~= pack.shadow.resolution
		pixel.settingsByName["Resolution"].value = pack.shadow.resolution
		pixel.settingsByName["Darkness"].value = pack.shadow.darkness
		pixel.color = pack.shadow.color
		if changed and pixel.enabled then
			pixel:clearAll()
		end
	end
	local leaves = modulesByName["WavingLeaves"]
	if leaves then
		leaves.settingsByName["Strength"].value = pack.motion.leaves
		leaves.settingsByName["Plant Strength"].value = pack.motion.plants
		leaves.settingsByName["Speed"].value = pack.motion.speed
	end
	if water then
		water.settingsByName["Wave Speed"].value = pack.motion.water
	end
	local legacy = modulesByName["RealisticWater"]
	if wanted.ShaderWater and legacy and legacy.enabled then
		legacy:setEnabled(false, true)
	end
	for name, want in pairs(wanted) do
		local module = modulesByName[name]
		if module then
			if want and not module.enabled then
				module:setEnabled(true, true)
				self.managed[name] = true
			elseif not want and self.managed[name] and module.enabled then
				module:setEnabled(false, true)
				self.managed[name] = nil
			elseif module.enabled and module.onChanged then
				module:onSettingChanged(module.settings[1])
			end
		end
	end
end

function shaderSectionsNear(player, radius)
	local world = workspace:FindFirstChild("MCWorld")
	local chunks = world and world:FindFirstChild("Chunks")
	local list = {}
	if not chunks then
		return list
	end
	local pcx = math.floor(player.posX / 16)
	local pcz = math.floor(player.posZ / 16)
	local psy = math.floor(player.posY / 16)
	for _, model in ipairs(chunks:GetChildren()) do
		local cx, sy, cz = string.match(model.Name, "^S(%-?%d+)_(%-?%d+)_(%-?%d+)$")
		if cx then
			cx, sy, cz = tonumber(cx), tonumber(sy), tonumber(cz)
			if math.abs(cx - pcx) <= radius and math.abs(cz - pcz) <= radius and math.abs(sy - psy) <= 1 then
				table.insert(list, model)
			end
		end
	end
	return list
end

function shaderFaceBlocks(part)
	local origin = Bridge.module("Roblox.Render.RenderOrigin")
	local world = Bridge.world()
	if not origin or not world then
		return nil
	end
	local ox, oz = origin.ox or 0, origin.oz or 0
	local cf = part.CFrame
	local size = part.Size
	local normal
	if size.Y <= size.X and size.Y <= size.Z then
		normal = cf.UpVector
	elseif size.X <= size.Z then
		normal = cf.RightVector
	else
		normal = cf.LookVector
	end
	local p = cf.Position / Bridge.scale
	local ids = {}
	for _, sign in ipairs({ -1, 1 }) do
		local q = p + normal * 0.3 * sign
		local id = blockIdAt(world, math.floor(q.X + ox), math.floor(q.Y), math.floor(q.Z + oz))
		ids[#ids + 1] = id
	end
	return ids
end

LEAF_IDS = { [18] = true, [161] = true }
PLANT_IDS = { [6] = true, [31] = true, [32] = true, [37] = true, [38] = true, [39] = true, [40] = true, [59] = true, [83] = true, [104] = true, [105] = true, [115] = true, [141] = true, [142] = true, [175] = true }

Module.new({
	name = "WavingLeaves",
	category = "Shaders",
	desc = "Trees and plants move in the wind. Texture mode is seamless, Sway mode moves the leaves themselves.",
	settings = {
		{ kind = "dropdown", name = "Leaf Mode", default = "Sway", options = { "Sway", "Texture", "Off" } },
		{ kind = "toggle", name = "Plants", default = true },
		{ kind = "slider", name = "Radius", default = 1, min = 0, max = 2, step = 1 },
		{ kind = "slider", name = "Strength", default = 0.5, min = 0.1, max = 1.5, step = 0.05 },
		{ kind = "slider", name = "Plant Strength", default = 0.6, min = 0, max = 1.5, step = 0.05 },
		{ kind = "slider", name = "Speed", default = 1.4, min = 0.2, max = 4, step = 0.1 },
		{ kind = "slider", name = "Max Parts", default = 300, min = 100, max = 3000, step = 100 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.frame = 0
		self.textureBase = setmetatable({}, { __mode = "k" })
		self.partBase = setmetatable({}, { __mode = "k" })
		self.written = setmetatable({}, { __mode = "k" })
		self.leafTextures = {}
		self.leafParts = {}
		self.plants = {}
		self.timer = 0
	end,
	onChanged = function(self)
		if self.enabled then
			self:resetAll()
			self.timer = 0
		end
	end,
	onTick = function(self, delta)
		local player = Bridge.player()
		if not player then
			return
		end
		local mode = self:get("Leaf Mode")
		self.timer = self.timer - delta
		if self.timer <= 0 then
			self.timer = 3
			local textures, parts, plants = {}, {}, {}
			for _, model in ipairs(shaderSectionsNear(player, self:get("Radius"))) do
				for _, part in ipairs(model:GetDescendants()) do
					if part:IsA("BasePart") and part.Transparency >= 0.99 then
						local ids = shaderFaceBlocks(part)
						if ids then
							if LEAF_IDS[ids[1]] or LEAF_IDS[ids[2]] then
								if mode == "Texture" then
									local texture = part:FindFirstChildOfClass("Texture")
									if texture then
										table.insert(textures, texture)
									end
								elseif mode == "Sway" then
									table.insert(parts, part)
								end
							elseif self:get("Plants") and PLANT_IDS[ids[1]] and ids[1] == ids[2] and part:FindFirstChildOfClass("Decal") then
								table.insert(plants, part)
							end
						end
					end
				end
			end
			local px, py, pz = player.posX * Bridge.scale, player.posY * Bridge.scale, player.posZ * Bridge.scale
			local origin = Bridge.module("Roblox.Render.RenderOrigin")
			if origin then
				px = px - (origin.ox or 0) * Bridge.scale
				pz = pz - (origin.oz or 0) * Bridge.scale
			end
			local here = Vector3.new(px, py, pz)
			local limit = self:get("Max Parts")
			local function nearest(list)
				local scored = {}
				for _, part in ipairs(list) do
					local holder = part:IsA("BasePart") and part or part.Parent
					if holder and holder:IsA("BasePart") then
						table.insert(scored, { part, (holder.Position - here).Magnitude })
					end
				end
				table.sort(scored, function(a, b)
					return a[2] < b[2]
				end)
				local out = {}
				for index = 1, math.min(#scored, limit) do
					out[index] = scored[index][1]
				end
				return out
			end
			self.leafTextures, self.leafParts, self.plants = nearest(textures), nearest(parts), nearest(plants)
		end
		self.frame = self.frame + 1
		self.animTimer = (self.animTimer or 0) - delta
		if self.animTimer > 0 then
			return
		end
		self.animTimer = 1 / 20
		local t = os.clock() * self:get("Speed")
		local amp = self:get("Strength")
		for _, texture in ipairs(self.leafTextures) do
			if texture.Parent and texture.Parent:IsA("BasePart") then
				local base = self.textureBase[texture]
				if not base then
					base = { texture.OffsetStudsU, texture.OffsetStudsV }
					self.textureBase[texture] = base
				end
				local p = texture.Parent.Position
				local phase = (p.X + p.Z) * 0.07
				texture.OffsetStudsU = base[1] + math.sin(t + phase) * amp * 0.5
				texture.OffsetStudsV = base[2] + math.cos(t * 0.8 + phase) * amp * 0.25
			end
		end
		local movers, targets = {}, {}
		local function base(part)
			local last = self.written[part]
			if not self.partBase[part] or (last and part.CFrame ~= last) then
				self.partBase[part] = part.CFrame
			end
			return self.partBase[part]
		end
		for _, part in ipairs(self.leafParts) do
			if part.Parent then
				local cf = base(part)
				local p = cf.Position
				local phase = (p.X * 0.11 + p.Z * 0.07)
				local dx = math.sin(t + phase) * 0.12 * amp
				local dz = math.cos(t * 0.9 + phase * 1.3) * 0.08 * amp
				local target = cf + Vector3.new(dx, math.sin(t * 1.3 + phase) * 0.03 * amp, dz)
				table.insert(movers, part)
				table.insert(targets, target)
			end
		end
		for _, part in ipairs(self.plants) do
			if part.Parent then
				local cf = base(part)
				local half = part.Size.Y / 2
				local p = cf.Position
				local phase = (p.X * 0.13 + p.Z * 0.09)
				local plantAmp = self:get("Plant Strength")
				local gust = 0.75 + 0.25 * math.sin(t * 0.37 + phase * 0.5)
				local angle = math.sin(t * 1.2 + phase) * 0.14 * plantAmp * gust
				local pivot = cf * CFrame.new(0, -half, 0)
				local target = pivot * CFrame.Angles(angle, 0, angle * 0.6) * CFrame.new(0, half, 0)
				table.insert(movers, part)
				table.insert(targets, target)
			end
		end
		if #movers > 0 then
			pcall(function()
				workspace:BulkMoveTo(movers, targets, Enum.BulkMoveMode.FireCFrameChanged)
			end)
			for index, part in ipairs(movers) do
				self.written[part] = targets[index]
			end
		end
		self.count = #self.leafTextures + #self.leafParts + #self.plants
	end,
	onDisable = function(self)
		self:resetAll()
	end,
})

wavingModule = modulesByName["WavingLeaves"]

function wavingModule:resetAll()
	for texture, base in pairs(self.textureBase or {}) do
		if texture.Parent then
			texture.OffsetStudsU = base[1]
			texture.OffsetStudsV = base[2]
		end
	end
	local movers, targets = {}, {}
	for part, cf in pairs(self.partBase or {}) do
		if part.Parent and self.written[part] and part.CFrame == self.written[part] then
			table.insert(movers, part)
			table.insert(targets, cf)
		end
	end
	if #movers > 0 then
		pcall(function()
			workspace:BulkMoveTo(movers, targets, Enum.BulkMoveMode.FireCFrameChanged)
		end)
	end
	self.textureBase = setmetatable({}, { __mode = "k" })
	self.partBase = setmetatable({}, { __mode = "k" })
	self.written = setmetatable({}, { __mode = "k" })
	self.leafTextures, self.leafParts, self.plants = {}, {}, {}
end

Module.new({
	name = "ClearWater",
	category = "Shaders",
	desc = "Makes water near you clearer and tinted, like shader water.",
	settings = {
		{ kind = "slider", name = "Clarity", default = 0.45, min = 0, max = 0.85, step = 0.05 },
		{ kind = "slider", name = "Radius", default = 2, min = 0, max = 3, step = 1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.saved = setmetatable({}, { __mode = "k" })
		self.timer = 0
	end,
	onChanged = function(self)
		self.timer = 0
	end,
	onTick = function(self, delta)
		local player = Bridge.player()
		if not player then
			return
		end
		self.timer = self.timer - delta
		if self.timer > 0 then
			return
		end
		self.timer = 1
		local clarity = self:get("Clarity")
		local count = 0
		for _, model in ipairs(shaderSectionsNear(player, self:get("Radius"))) do
			for _, part in ipairs(model:GetDescendants()) do
				if part:IsA("BasePart") and part.Transparency >= 0.99 then
					local textures = {}
					for _, child in ipairs(part:GetChildren()) do
						if child:IsA("Texture") then
							table.insert(textures, child)
						end
					end
					if #textures > 0 then
						local ids = shaderFaceBlocks(part)
						local water = ids and ((ids[1] == 8 or ids[1] == 9) and (ids[2] == 0 or ids[2] == 8 or ids[2] == 9))
						if water then
							for _, texture in ipairs(textures) do
								if self.saved[texture] == nil then
									self.saved[texture] = texture.Transparency
								end
								texture.Transparency = clarity
								count = count + 1
							end
						end
					end
				end
			end
		end
		self.count = count
	end,
	onDisable = function(self)
		for texture, value in pairs(self.saved or {}) do
			if texture.Parent then
				texture.Transparency = value
			end
		end
		self.saved = {}
	end,
})

DYNAMIC_LIGHT_ITEMS = {
	[50] = { 14, Color3.fromRGB(255, 200, 120) },
	[76] = { 7, Color3.fromRGB(255, 80, 60) },
	[89] = { 15, Color3.fromRGB(255, 230, 170) },
	[91] = { 15, Color3.fromRGB(255, 200, 120) },
	[169] = { 15, Color3.fromRGB(200, 240, 255) },
	[327] = { 15, Color3.fromRGB(255, 140, 50) },
	[138] = { 15, Color3.fromRGB(200, 255, 255) },
}

Module.new({
	name = "DynamicLights",
	category = "Shaders",
	desc = "Held torches, glowstone and lava light up the area around you, like OptiFine dynamic lights.",
	settings = {
		{ kind = "slider", name = "Brightness", default = 2, min = 0.5, max = 5, step = 0.1 },
		{ kind = "toggle", name = "Other Players", default = true },
		{ kind = "toggle", name = "Dropped Items", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "WurstDynamicLights", Parent = workspace })
		self.lights = {}
	end,
	onTick = function(self)
		local player = Bridge.player()
		local entities = Bridge.entities()
		if not player or type(entities) ~= "table" then
			return
		end
		local used = 0
		local scale = Bridge.scale
		local origin = Bridge.module("Roblox.Render.RenderOrigin")
		local ox, oz = origin and origin.ox or 0, origin and origin.oz or 0
		local function place(entity, info, height)
			used = used + 1
			local entry = self.lights[used]
			if not entry then
				local anchor = new("Part", {
					Name = "Light",
					Anchored = true,
					CanCollide = false,
					CanQuery = false,
					CanTouch = false,
					CastShadow = false,
					Transparency = 1,
					Size = Vector3.new(0.2, 0.2, 0.2),
					Parent = self.folder,
				})
				local light = new("PointLight", { Shadows = false, Parent = anchor })
				entry = { anchor = anchor, light = light }
				self.lights[used] = entry
			end
			local x = entity.prevPosX and (entity.prevPosX + (entity.posX - entity.prevPosX) * 0.5) or entity.posX
			local z = entity.prevPosZ and (entity.prevPosZ + (entity.posZ - entity.prevPosZ) * 0.5) or entity.posZ
			entry.anchor.CFrame = CFrame.new((x - ox) * scale, (entity.posY + height) * scale, (z - oz) * scale)
			entry.light.Range = info[1] * scale * 0.9
			entry.light.Color = info[2]
			entry.light.Brightness = self:get("Brightness")
			entry.light.Enabled = true
		end
		local function heldInfo(entity)
			local ok, stack = pcall(function()
				return entity:getHeldItem()
			end)
			if ok and stack then
				return DYNAMIC_LIGHT_ITEMS[itemId(stack)]
			end
			return nil
		end
		local own = heldInfo(player)
		if own then
			place(player, own, 1.2)
		end
		for _, entity in ipairs(entities) do
			if entity ~= player and used < 12 and Bridge.distance(player, entity) < 48 then
				local meta = getmetatable(entity)
				local name = meta and rawget(meta, "__name")
				if name == "EntityItem" and self:get("Dropped Items") then
					local ok, stack = pcall(function()
						return entity:getEntityItem()
					end)
					local info = ok and stack and DYNAMIC_LIGHT_ITEMS[itemId(stack)]
					if info then
						place(entity, info, 0.3)
					end
				elseif name == "EntityOtherPlayerMP" and self:get("Other Players") then
					local info = heldInfo(entity)
					if info then
						place(entity, info, 1.2)
					end
				end
			end
		end
		for index = used + 1, #self.lights do
			self.lights[index].light.Enabled = false
		end
		self.count = used
	end,
	onDisable = function(self)
		if self.folder then
			self.folder:Destroy()
			self.folder = nil
		end
		self.lights = {}
	end,
})

Module.new({
	name = "RealisticWater",
	category = "Shaders",
	desc = "Shader-style water: deep tinted colour, see-through shallows, a soft reflective surface and slow waves.",
	settings = {
		{ kind = "slider", name = "Clarity", default = 0.4, min = 0, max = 0.85, step = 0.05 },
		{ kind = "slider", name = "Reflectance", default = 0.3, min = 0, max = 1, step = 0.05 },
		{ kind = "slider", name = "Wave Speed", default = 0.35, min = 0, max = 2, step = 0.05 },
		{ kind = "slider", name = "Radius", default = 2, min = 0, max = 3, step = 1 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.parts = setmetatable({}, { __mode = "k" })
		self.textures = setmetatable({}, { __mode = "k" })
		self.timer = 0
	end,
	onChanged = function(self)
		self.timer = 0
	end,
	onTick = function(self, delta)
		local player = Bridge.player()
		if not player then
			return
		end
		local color = self.packColor or Color3.fromRGB(30, 95, 150)
		self.timer = self.timer - delta
		if self.timer <= 0 then
			self.timer = 1
			for part, saved in pairs(self.parts) do
				if not part:IsDescendantOf(workspace) then
					self:restorePart(part, saved)
				end
			end
			local count = 0
			for _, model in ipairs(shaderSectionsNear(player, self:get("Radius"))) do
				for _, part in ipairs(model:GetDescendants()) do
					if part:IsA("BasePart") and not part:IsA("WedgePart") and (part.Transparency >= 0.99 or self.parts[part]) then
						local texture = part:FindFirstChildOfClass("Texture")
						if texture then
							local ids = shaderFaceBlocks(part)
							local isWater = ids and ((ids[1] == 8 or ids[1] == 9) and (ids[2] == 0 or ids[2] == 8 or ids[2] == 9))
							if isWater then
								if not self.parts[part] then
									self.parts[part] = {
										Material = part.Material,
										Reflectance = part.Reflectance,
										Transparency = part.Transparency,
										Color = part.Color,
									}
								end
								local top = texture.Face == Enum.NormalId.Top and part.Size.Y < 0.1
								local info = self.parts[part]
								if info.depth == nil then
									local origin = Bridge.module("Roblox.Render.RenderOrigin")
									local pos = part.Position / Bridge.scale
									local wx = math.floor(pos.X + (origin and origin.ox or 0))
									local wz = math.floor(pos.Z + (origin and origin.oz or 0))
									local wy = math.floor(pos.Y - 0.3)
									local depth = 0
									local world = Bridge.world()
									for dy = 0, 12 do
										local id = blockIdAt(world, wx, wy - dy, wz)
										if id == 8 or id == 9 then
											depth = depth + 1
										else
											break
										end
									end
									info.depth = depth
									info.top = top
								end
								if top and self:get("Reflectance") > 0 then
									part.Material = Enum.Material.SmoothPlastic
									part.Reflectance = self:get("Reflectance") * 0.5
								end
								for _, child in ipairs(part:GetChildren()) do
									if child:IsA("Texture") then
										local saved = self.textures[child]
										if not saved or child.Color3 ~= saved.written then
											saved = { color = child.Color3, transparency = saved and saved.transparency or child.Transparency, u = child.OffsetStudsU, v = child.OffsetStudsV }
											self.textures[child] = saved
										end
									end
								end
								count = count + 1
							elseif self.parts[part] then
								self:restorePart(part, self.parts[part])
							end
						end
					end
				end
			end
			self.count = count
		end
		local t = os.clock() * self:get("Wave Speed")
		local clarity = self:get("Clarity")
		local camera = workspace.CurrentCamera
		local camPos = camera.CFrame.Position
		local skyColor = Lighting.FogColor
		local reflect = self:get("Reflectance")
		for part, info in pairs(self.parts) do
			if info.top and part.Parent and reflect > 0 then
				local view = (part.Position - camPos)
				local distance = view.Magnitude
				if distance > 0 and distance < 160 then
					local cosine = math.abs(view.Y / distance)
					local fresnel = math.clamp((1 - cosine) ^ 3 * 1.3 + 0.05, 0, 1) * reflect
					local deep = math.clamp((info.depth or 1) / 6, 0, 1)
					local waterColor = Color3.new(color.R * (1 - deep * 0.55), color.G * (1 - deep * 0.55), color.B * (1 - deep * 0.4))
					part.Color = waterColor:Lerp(skyColor, fresnel)
					part.Transparency = math.clamp(1 - (fresnel * 0.85 + deep * 0.25), 0.05, 1)
				end
			end
		end
		for texture, saved in pairs(self.textures) do
			local info = texture.Parent and self.parts[texture.Parent]
			if info then
				local base = saved.color
				local light = math.max(base.R, base.G, base.B)
				local deep = math.clamp((info.depth or 1) / 6, 0, 1)
				local strength = 2.2 - deep * 0.8
				local tinted = Color3.new(
					math.clamp(color.R * light * strength, 0, 1),
					math.clamp(color.G * light * strength, 0, 1),
					math.clamp(color.B * light * strength, 0, 1)
				)
				local written = base:Lerp(tinted, 0.7)
				texture.Color3 = written
				saved.written = written
				local shallowBoost = (1 - deep) * 0.3
				texture.Transparency = math.clamp(math.max(saved.transparency, clarity + shallowBoost - deep * 0.2), 0, 0.9)
				texture.OffsetStudsU = saved.u + t * 0.8
				texture.OffsetStudsV = saved.v + math.sin(t * 0.6) * 0.5
			end
		end
	end,
	onDisable = function(self)
		for part, saved in pairs(self.parts or {}) do
			self:restorePart(part, saved)
		end
		self.parts = {}
		self.textures = {}
	end,
})

waterModule = modulesByName["RealisticWater"]

function waterModule:restorePart(part, saved)
	pcall(function()
		part.Material = saved.Material
		part.Reflectance = saved.Reflectance
		part.Transparency = saved.Transparency
		part.Color = saved.Color
		for _, child in ipairs(part:GetChildren()) do
			local textureSaved = self.textures[child]
			if textureSaved then
				if child.Color3 == textureSaved.written then
					child.Color3 = textureSaved.color
				end
				child.Transparency = textureSaved.transparency
				child.OffsetStudsU = textureSaved.u
				child.OffsetStudsV = textureSaved.v
				self.textures[child] = nil
			end
		end
	end)
	self.parts[part] = nil
end

function shaderSunDrive(brightness, ambientTarget, strength)
	local world = Bridge.world()
	if not world then
		return 0
	end
	local ok, angle = pcall(world.getCelestialAngle, world, 0)
	if not ok or type(angle) ~= "number" then
		return 0
	end
	Lighting.ClockTime = (angle * 24 + 12) % 24
	local day = math.clamp(math.cos(angle * math.pi * 2) * 3 + 0.3, 0, 1)
	local ambient = 1 + (ambientTarget - 1) * day * math.min(strength, 1)
	Lighting.Brightness = brightness * strength * day
	Lighting.Ambient = Color3.new(ambient, ambient, ambient)
	Lighting.OutdoorAmbient = Color3.new(ambient, ambient, ambient)
	return day
end

function shaderProxyPool(self, folderName)
	if not self.proxyFolder or not self.proxyFolder.Parent then
		self.proxyFolder = new("Folder", { Name = folderName, Parent = workspace })
	end
	self.proxies = self.proxies or {}
	local used = 0
	local origin = Bridge.module("Roblox.Render.RenderOrigin")
	local ox, oz = origin and origin.ox or 0, origin and origin.oz or 0
	local scale = Bridge.scale
	local renderer = Bridge.mc() and Bridge.mc().entityRenderer
	local yOffset = renderer and renderer.cameraYOffset or 0
	return function(x, y, z, sx, sy, sz)
		used = used + 1
		local part = self.proxies[used]
		if not part then
			part = new("Part", {
				Name = "ShadowProxy",
				Anchored = true,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				CastShadow = true,
				Transparency = 0.98,
				Material = Enum.Material.SmoothPlastic,
				Parent = self.proxyFolder,
			})
			self.proxies[used] = part
		end
		part.Size = Vector3.new(sx, sy, sz) * scale
		part.CFrame = CFrame.new((x - ox) * scale, (y + yOffset) * scale, (z - oz) * scale)
		if part.Parent ~= self.proxyFolder then
			part.Parent = self.proxyFolder
		end
	end, function()
		for index = used + 1, #self.proxies do
			self.proxies[index].Parent = nil
		end
		return used
	end
end

Module.new({
	name = "Shadows",
	category = "Shaders",
	desc = "Sun shadows from blocks near you, plus shadow casters so trees, players and mobs get shadows too.",
	settings = {
		{ kind = "slider", name = "Radius", default = 1, min = 0, max = 2, step = 1 },
		{ kind = "slider", name = "Softness", default = 0.2, min = 0, max = 1, step = 0.05 },
		{ kind = "toggle", name = "Tree Shadows", default = true },
		{ kind = "toggle", name = "Entity Shadows", default = true },
		{ kind = "slider", name = "Tree Range", default = 20, min = 8, max = 40, step = 2 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		shaderLightingAcquire("Shadows")
		self.casting = setmetatable({}, { __mode = "k" })
		self.timer = 0
		self.treeTimer = 0
		self.trees = {}
		pcall(function()
			Lighting.Technology = Enum.Technology.Future
		end)
	end,
	onTick = function(self, delta)
		local player = Bridge.player()
		local world = Bridge.world()
		if not player or not world then
			return
		end
		Lighting.GlobalShadows = true
		if not (shadersModule and shadersModule.enabled and shadersModule:get("Sun Lighting")) then
			Lighting.ShadowSoftness = self:get("Softness")
			self.day = shaderSunDrive(1.3, 0.75, 1)
		end
		self.treeTimer = self.treeTimer - delta
		if self.treeTimer <= 0 and self:get("Tree Shadows") then
			self.treeTimer = 2
			local range = self:get("Tree Range")
			local px0, py0, pz0 = math.floor(player.posX), math.floor(player.posY), math.floor(player.posZ)
			local runs = {}
			for x = px0 - range, px0 + range do
				for z = pz0 - range, pz0 + range do
					local start
					for y = math.max(py0 - 8, 1), math.min(py0 + 28, 255) do
						local leaf = LEAF_IDS[blockIdAt(world, x, y, z)]
						if leaf and not start then
							start = y
						elseif not leaf and start then
							table.insert(runs, { x, start, z, y - start })
							start = nil
						end
					end
					if start then
						table.insert(runs, { x, start, z, math.min(py0 + 28, 255) + 1 - start })
					end
				end
			end
			self.trees = runs
		elseif not self:get("Tree Shadows") then
			self.trees = {}
		end
		local place, finish = shaderProxyPool(self, "WurstShadowProxies")
		local cap = 1800
		for _, run in ipairs(self.trees) do
			if cap <= 0 then
				break
			end
			place(run[1] + 0.5, run[2] + run[4] / 2, run[3] + 0.5, 0.96, run[4] * 0.98, 0.96)
			cap = cap - 1
		end
		if self:get("Entity Shadows") then
			for _, entity in ipairs(Bridge.entities() or {}) do
				if Bridge.isLiving(entity) and not entity.isDead and Bridge.distance(player, entity) < 40 then
					local width = (entity.width or 0.6) * 0.8
					local height = (entity.height or 1.8) * 0.95
					local x = entity.prevPosX and (entity.prevPosX + (entity.posX - entity.prevPosX) * 0.5) or entity.posX
					local z = entity.prevPosZ and (entity.prevPosZ + (entity.posZ - entity.prevPosZ) * 0.5) or entity.posZ
					place(x, entity.posY + height / 2 + 0.02, z, width, height, width)
				end
			end
		end
		self.proxyCount = finish()
		self.timer = self.timer - delta
		if self.timer > 0 then
			return
		end
		self.timer = 1
		local count = 0
		for _, model in ipairs(shaderSectionsNear(player, self:get("Radius"))) do
			for _, part in ipairs(model:GetDescendants()) do
				if part:IsA("BasePart") and part.Transparency < 0.5 then
					if not part.CastShadow then
						part.CastShadow = true
						self.casting[part] = true
					end
					count = count + 1
				end
			end
		end
		self.count = count
	end,
	onDisable = function(self)
		for part in pairs(self.casting or {}) do
			pcall(function()
				part.CastShadow = false
			end)
		end
		self.casting = {}
		if self.proxyFolder then
			self.proxyFolder:Destroy()
			self.proxyFolder = nil
		end
		for _, part in ipairs(self.proxies or {}) do
			pcall(function()
				part:Destroy()
			end)
		end
		self.proxies = {}
		self.trees = {}
		shaderLightingRelease("Shadows")
	end,
})

SHADER_MAIN_OPTIONS = {
	{ label = "Antialiasing", values = { "OFF", "FXAA 2x", "FXAA 4x" }, key = "aa" },
	{ label = "Normal Map", setting = "Waving Foliage" },
	{ label = "Specular Map", setting = "Water" },
	{ label = "Render Quality", setting = "Strength", values = { 0.5, 0.7, 1, 1.5 }, suffix = "x" },
	{ label = "Shadow Quality", values = { "0.5x", "1x", "2x" }, key = "shadowQuality" },
	{ label = "Hand Depth", values = { "0.5x", "1x", "2x" }, key = "hand" },
	{ label = "Old Lighting", setting = "Sun Lighting", invert = true, onText = "ON", offText = "Default" },
}

SHADER_PACK_OPTIONS = {
	{ label = "Sun Lighting", setting = "Sun Lighting" },
	{ label = "Shadows", setting = "Shadows" },
	{ label = "Water", setting = "Water" },
	{ label = "Waving Foliage", setting = "Waving Foliage" },
	{ label = "Sun Glow", setting = "Sun Glow" },
	{ label = "Bloom", setting = "Bloom" },
	{ label = "God Rays", setting = "God Rays" },
	{ label = "Vignette", setting = "Vignette" },
	{ label = "Dark Nights", setting = "Dark Nights" },
	{ label = "Strength", setting = "Strength", values = { 0.5, 0.75, 1, 1.25 }, suffix = "%" },
}

SHADER_MENU_STATE = { aa = 1, shadowQuality = 2, hand = 2 }

Module.new({
	name = "ShaderMenu",
	category = "Shaders",
	hidden = true,
	desc = "Adds a Shaders... button to the game's Video Settings, like OptiFine.",
	onTick = function()
		shaderRunDeferred()
	end,
	onEnable = function(self)
		local instance = Bridge.mc()
		if not instance then
			error("minecraft only")
		end
		local module = self
		self.installed = false
		instance:addScheduledTask(function()
			local MC = game:GetService("ReplicatedStorage").MC
			local Class = require(MC.Util.Class)
			local GuiScreen = require(MC.Game.client.gui.GuiScreen)
			local GuiButton = require(MC.Game.client.gui.GuiButton)
			local GuiVideoSettings = require(MC.Game.client.gui.GuiVideoSettings)
			local originals = rawget(GuiVideoSettings, "__wurstOriginals")
			if not originals then
				originals = {
					initGui = rawget(GuiVideoSettings, "initGui"),
					actionPerformed = rawget(GuiVideoSettings, "actionPerformed"),
				}
				rawset(GuiVideoSettings, "__wurstOriginals", originals)
			end
			module.GuiVideoSettings = GuiVideoSettings
			module.originals = originals
			local GuiShaders = Class.extend(GuiScreen, "GuiShaders")
			module.GuiShaders = GuiShaders
			local PACK_BASE, OPT_BASE, DONE_ID, BUTTON_ID = 9100, 9200, 200, 9001

			local function shaders()
				return modulesByName["Shaders"]
			end

			local function selectedPack()
				local sm = shaders()
				if not sm or not sm.enabled then
					return "OFF"
				end
				return sm:get("Pack")
			end

			local function optionValueText(option)
				local sm = shaders()
				if option.key then
					return option.values[SHADER_MENU_STATE[option.key]]
				end
				local value = sm and sm:get(option.setting)
				if option.values then
					if option.suffix == "%" then
						return math.floor((value or 1) * 100 + 0.5) .. "%"
					end
					return tostring(value or 1) .. (option.suffix or "")
				end
				if option.invert then
					value = not value
				end
				if value then
					return option.onText or "ON"
				end
				return option.offText or "OFF"
			end

			local function optionText(option)
				return option.label .. ": " .. optionValueText(option)
			end

			local function cycleOption(option)
				local sm = shaders()
				if option.key then
					SHADER_MENU_STATE[option.key] = SHADER_MENU_STATE[option.key] % #option.values + 1
					if option.key == "shadowQuality" and modulesByName["Shadows"] then
						local radius = ({ 0, 1, 2 })[SHADER_MENU_STATE.shadowQuality]
						modulesByName["Shadows"].settingsByName["Radius"].value = radius
					end
					return
				end
				if not sm then
					return
				end
				local setting = sm.settingsByName[option.setting]
				if option.values then
					local index = 1
					for i, v in ipairs(option.values) do
						if math.abs(v - setting.value) < 0.01 then
							index = i
						end
					end
					setting.value = option.values[index % #option.values + 1]
				else
					setting.value = not setting.value
				end
				if setting.render then
					pcall(setting.render)
				end
				sm:onSettingChanged(setting)
			end

			local GuiShaderOptions = Class.extend(GuiScreen, "GuiShaderOptions")

			function GuiShaderOptions.new(parent)
				local screen = setmetatable({}, GuiShaderOptions)
				GuiScreen.init(screen)
				screen.parentScreen = parent
				return screen
			end

			function GuiShaderOptions:initGui()
				table.clear(self.buttonList)
				local columns = 2
				local columnWidth = math.min(self.width // columns, 200)
				local left = (self.width - columnWidth * columns) // 2
				for i, option in ipairs(SHADER_PACK_OPTIONS) do
					local column = (i - 1) % columns
					local row = (i - 1) // columns
					local button = GuiButton.new(OPT_BASE + 50 + i, left + column * columnWidth + 5, 30 + row * 20, columnWidth - 10, 20, optionText(option))
					button.shaderOption = option
					table.insert(self.buttonList, button)
				end
				table.insert(self.buttonList, GuiButton.new(9301, self.width // 2 - 140, self.height // 6 + 179, 120, 20, "Reset"))
				table.insert(self.buttonList, GuiButton.new(DONE_ID, self.width // 2 + 20, self.height // 6 + 179, 120, 20, "Done"))
			end

			function GuiShaderOptions:actionPerformed(button)
				if not button.enabled then
					return
				end
				local sm = shaders()
				local screen = self
				local function relabel()
					for _, b in ipairs(screen.buttonList) do
						if b.shaderOption then
							b.displayString = optionText(b.shaderOption)
						end
					end
				end
				if button.shaderOption then
					local option = button.shaderOption
					shaderDefer(function()
						cycleOption(option)
						relabel()
					end)
				elseif button.id == 9301 and sm then
					shaderDefer(function()
						for _, option in ipairs(SHADER_PACK_OPTIONS) do
							local setting = sm.settingsByName[option.setting]
							setting.value = setting.default
							if setting.render then
								pcall(setting.render)
							end
						end
						sm:onSettingChanged(sm.settingsByName["Strength"])
						relabel()
					end)
				elseif button.id == DONE_ID then
					self.mc:displayGuiScreen(self.parentScreen)
					return
				end
			end

			function GuiShaderOptions:keyTyped(char, key)
				if key == 1 then
					self.mc:displayGuiScreen(self.parentScreen)
				end
			end

			function GuiShaderOptions:drawScreen(mouseX, mouseY, partialTicks)
				self:drawDefaultBackground()
				local pack = selectedPack()
				self:drawCenteredString(self.fontRendererObj, "Shader Options", self.width // 2, 15, 16777215)
				self:drawCenteredString(self.fontRendererObj, pack, self.width // 2, self.height // 6 + 165, 10526880)
				GuiScreen.drawScreen(self, mouseX, mouseY, partialTicks)
			end

			function GuiShaders.new(parent)
				local screen = setmetatable({}, GuiShaders)
				GuiScreen.init(screen)
				screen.parentScreen = parent
				return screen
			end

			function GuiShaders:initGui()
				table.clear(self.buttonList)
				local listWidth = self.width - 140
				local packs = { "OFF", "(internal)" }
				for _, name in ipairs(SHADER_PACK_ORDER) do
					table.insert(packs, name)
				end
				for i, name in ipairs(packs) do
					local button = GuiButton.new(PACK_BASE + i, 10, 30 + (i - 1) * 20, listWidth - 20, 20, name)
					button.packName = name
					table.insert(self.buttonList, button)
				end
				for i, option in ipairs(SHADER_MAIN_OPTIONS) do
					local button = GuiButton.new(OPT_BASE + i, self.width - 130, 30 + (i - 1) * 20, 120, 20, optionText(option))
					button.shaderOption = option
					table.insert(self.buttonList, button)
				end
				local bottomWidth = math.min(150, listWidth // 2 - 10)
				table.insert(self.buttonList, GuiButton.new(9302, listWidth // 4 - bottomWidth // 2, self.height - 25, bottomWidth, 20, "Shaders Folder"))
				table.insert(self.buttonList, GuiButton.new(DONE_ID, listWidth * 3 // 4 - bottomWidth // 2, self.height - 25, bottomWidth, 20, "Done"))
				local optionsButton = GuiButton.new(9303, self.width - 130, self.height - 25, 120, 20, "Shader Options...")
				optionsButton.isOptions = true
				table.insert(self.buttonList, optionsButton)
				self:refresh()
			end

			function GuiShaders:refresh()
				local current = selectedPack()
				for _, button in ipairs(self.buttonList) do
					if button.packName then
						local active = button.packName == current or (button.packName == "(internal)" and false)
						button.displayString = active and ("\194\167a" .. button.packName) or button.packName
					elseif button.shaderOption then
						button.displayString = optionText(button.shaderOption)
					elseif button.isOptions then
						button.enabled = current ~= "OFF"
					end
				end
			end

			function GuiShaders:actionPerformed(button)
				if not button.enabled then
					return
				end
				local sm = shaders()
				local screen = self
				if button.packName and sm then
					local packName = button.packName
					shaderDefer(function()
						if packName == "OFF" or packName == "(internal)" then
							sm:setEnabled(false)
						else
							sm.settingsByName["Pack"].value = packName
							if sm.settingsByName["Pack"].render then
								pcall(sm.settingsByName["Pack"].render)
							end
							if sm.enabled then
								sm:onSettingChanged(sm.settingsByName["Pack"])
							else
								sm:setEnabled(true)
							end
						end
						screen:refresh()
					end)
				elseif button.shaderOption then
					local option = button.shaderOption
					shaderDefer(function()
						cycleOption(option)
						screen:refresh()
					end)
				elseif button.id == 9303 then
					self.mc:displayGuiScreen(GuiShaderOptions.new(self))
					return
				elseif button.id == 9302 then
					shaderDefer(function()
						Library:notify("shader packs live in WurstGUI: wurstgui/modules/shaders.lua", 4)
					end)
				elseif button.id == DONE_ID then
					self.mc:displayGuiScreen(self.parentScreen)
					return
				end
				self:refresh()
			end

			function GuiShaders:keyTyped(char, key)
				if key == 1 then
					self.mc:displayGuiScreen(self.parentScreen)
				end
			end

			function GuiShaders:drawScreen(mouseX, mouseY, partialTicks)
				self:drawDefaultBackground()
				self:drawCenteredString(self.fontRendererObj, "Shaders", self.width // 2, 15, 16777215)
				local sm = shaders()
				local pack = sm and sm.enabled and SHADER_PACKS[sm:get("Pack")]
				local info = pack and pack.desc or "Roblox Future lighting, WurstGUI shader engine"
				self:drawString(self.fontRendererObj, info, 10, self.height - 40, 8421504)
				GuiScreen.drawScreen(self, mouseX, mouseY, partialTicks)
			end

			GuiVideoSettings.initGui = function(screen, ...)
				originals.initGui(screen, ...)
				for _, button in ipairs(screen.buttonList) do
					if button.id == DONE_ID then
						button.xPosition = screen.width // 2 + 5
						button.width = 150
					end
				end
				table.insert(screen.buttonList, GuiButton.new(BUTTON_ID, screen.width // 2 - 155, screen.height - 27, 150, 20, "Shaders..."))
			end

			GuiVideoSettings.actionPerformed = function(screen, button, ...)
				if button.enabled and button.id == BUTTON_ID then
					pcall(function()
						screen.mc.gameSettings:saveOptions()
						GuiVideoSettings.applyVideoSettings(screen.guiGameSettings)
					end)
					screen.mc:displayGuiScreen(GuiShaders.new(screen))
					return
				end
				return originals.actionPerformed(screen, button, ...)
			end
			module.installed = true
		end)
	end,
	onDisable = function(self)
		local instance = Bridge.mc()
		local settingsClass = self.GuiVideoSettings
		local originals = self.originals
		local shadersClass = self.GuiShaders
		if instance and settingsClass and originals then
			instance:addScheduledTask(function()
				settingsClass.initGui = originals.initGui
				settingsClass.actionPerformed = originals.actionPerformed
				local current = instance.currentScreen
				if current and getmetatable(current) == shadersClass then
					instance:displayGuiScreen(nil)
				end
			end)
		end
		self.installed = false
	end,
})

PIXEL_SHADOW_SKIP = { [0] = true, [8] = true, [9] = true, [10] = true, [11] = true, [31] = true, [32] = true, [37] = true, [38] = true, [6] = true, [50] = true, [51] = true, [55] = true, [59] = true, [63] = true, [65] = true, [66] = true, [68] = true, [69] = true, [70] = true, [72] = true, [75] = true, [76] = true, [77] = true, [83] = true, [106] = true, [141] = true, [142] = true, [143] = true, [147] = true, [148] = true, [171] = true, [175] = true, [20] = true, [102] = true }

Module.new({
	name = "PixelShadows",
	category = "Shaders",
	desc = "Custom block-traced shadows snapped to the texture grid, like Vibrant Visuals. Trees, builds, players and mobs all cast them.",
	settings = {
		{ kind = "slider", name = "Resolution", default = 8, min = 2, max = 16, step = 2 },
		{ kind = "slider", name = "Radius", default = 16, min = 6, max = 28, step = 2 },
		{ kind = "slider", name = "Darkness", default = 0.45, min = 0.1, max = 0.8, step = 0.05 },
		{ kind = "slider", name = "Faces Per Frame", default = 30, min = 5, max = 200, step = 5 },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "WurstPixelShadows", Parent = workspace })
		self.tiles = {}
		self.faces = {}
		self.queue = {}
		self.pool = {}
		self.free = {}
		self.cursor = 1
		self.scanTimer = 0
		self.color = Color3.fromRGB(20, 26, 48)
	end,
	onChanged = function(self)
		if self.enabled then
			self:clearAll()
			self.scanTimer = 0
		end
	end,
	onTick = function(self, delta)
		local player = Bridge.player()
		local world = Bridge.world()
		if not player or not world then
			return
		end
		local okAngle, angle = pcall(world.getCelestialAngle, world, 0)
		if not okAngle then
			return
		end
		local sx, sy = -math.sin(angle * math.pi * 2), math.cos(angle * math.pi * 2)
		local useMoon = sy < 0.08
		if useMoon then
			sx, sy = -sx, -sy
		end
		local rainOk, rain = pcall(world.getRainStrength, world, 0)
		rain = rainOk and type(rain) == "number" and rain or 0
		local visibility = math.clamp((sy - 0.08) * 6, 0, 1) * (1 - rain)
		if useMoon then
			visibility = visibility * 0.35
		end
		self.sun = { sx, sy }
		local origin = Bridge.module("Roblox.Render.RenderOrigin")
		local ox, oz = origin and origin.ox or 0, origin and origin.oz or 0
		if self.ox ~= ox or self.oz ~= oz then
			self.ox, self.oz = ox, oz
			for _, tile in pairs(self.tiles) do
				self:placeTile(tile)
			end
		end
		self.scanTimer = self.scanTimer - delta
		if self.scanTimer <= 0 then
			self.scanTimer = 2
			local radius = self:get("Radius")
			local px0, py0, pz0 = math.floor(player.posX), math.floor(player.posY), math.floor(player.posZ)
			local seen = {}
			local queue = {}
			for x = px0 - radius, px0 + radius do
				for z = pz0 - radius, pz0 + radius do
					for y = math.min(py0 + 12, 254), math.max(py0 - 12, 1), -1 do
						local id = blockIdAt(world, x, y, z)
						if not PIXEL_SHADOW_SKIP[id] and world:isAirBlock(x, y + 1, z) then
							local key = x .. "," .. y .. "," .. z
							seen[key] = true
							if not self.faces[key] then
								self.faces[key] = { x = x, y = y, z = z, parts = {} }
							end
							table.insert(queue, key)
						end
					end
				end
			end
			for key, face in pairs(self.faces) do
				if not seen[key] then
					self:releaseFace(face)
					self.faces[key] = nil
				end
			end
			table.sort(queue, function(a, b)
				local fa, fb = self.faces[a], self.faces[b]
				return (fa.x - px0) ^ 2 + (fa.z - pz0) ^ 2 < (fb.x - px0) ^ 2 + (fb.z - pz0) ^ 2
			end)
			self.queue = queue
			self.cursor = 1
			self.occluders = self:collectEntities(player)
			self.solidCache = {}
		end
		self.visibility = visibility
		local budget = self:get("Faces Per Frame")
		local queue = self.queue
		self.solidCache = self.solidCache or {}
		local cache = self.solidCache
		local function solid(x, y, z)
			local key = x * 1048576 + y * 4096 + z
			local value = cache[key]
			if value == nil then
				local id = blockIdAt(world, x, y, z)
				if PIXEL_SHADOW_SKIP[id] then
					value = false
				elseif id == 18 or id == 161 then
					value = 2
				else
					value = true
				end
				cache[key] = value
			end
			return value
		end
		local resolution = self:get("Resolution")
		local occluders = self.occluders or {}
		for _ = 1, budget do
			if #queue == 0 then
				break
			end
			if self.cursor > #queue then
				self.cursor = 1
				self.occluders = self:collectEntities(player)
				occluders = self.occluders
			end
			local face = self.faces[queue[self.cursor]]
			self.cursor = self.cursor + 1
			if face then
				self:traceFace(face, resolution, sx, sy, solid, occluders)
			end
		end
		self:flushTiles()
		local alpha = 1 - self:get("Darkness") * visibility
		if self.lastAlpha ~= alpha or self.lastColor ~= self.color then
			self.lastAlpha = alpha
			self.lastColor = self.color
			for _, tile in pairs(self.tiles) do
				tile.label.ImageTransparency = alpha
				tile.label.ImageColor3 = self.color
			end
		end
		local tiles = 0
		for _ in pairs(self.tiles) do
			tiles = tiles + 1
		end
		self.count = tiles
	end,
	onDisable = function(self)
		self:clearAll()
		if self.folder then
			self.folder:Destroy()
			self.folder = nil
		end
		self.faces = {}
		self.pool = {}
		self.free = {}
		self.queue = {}
	end,
})

pixelShadowModule = modulesByName["PixelShadows"]

function pixelShadowModule:collectEntities(player)
	local boxes = {}
	for _, entity in ipairs(Bridge.entities() or {}) do
		if Bridge.isLiving(entity) and not entity.isDead and Bridge.distance(player, entity) < self:get("Radius") + 6 then
			local w = (entity.width or 0.6) / 2
			local h = entity.height or 1.8
			local x, y, z = entity.posX, entity.posY, entity.posZ
			if h > 1.2 and w < 0.5 then
				table.insert(boxes, { x - 0.12, y, z - 0.25, x + 0.12, y + h * 0.42, z + 0.25 })
				table.insert(boxes, { x - 0.15, y + h * 0.42, z - 0.3, x + 0.15, y + h * 0.75, z + 0.3 })
				table.insert(boxes, { x - 0.25, y + h * 0.75, z - 0.25, x + 0.25, y + h, z + 0.25 })
			else
				table.insert(boxes, { x - w, y, z - w, x + w, y + h, z + w })
			end
		end
	end
	return boxes
end

local function rayHitsBox(px, py, pz, dx, dy, box)
	local tmin, tmax = 0, 40
	if math.abs(dx) < 1e-6 then
		if px < box[1] or px > box[4] then
			return false
		end
	else
		local t1 = (box[1] - px) / dx
		local t2 = (box[4] - px) / dx
		if t1 > t2 then
			t1, t2 = t2, t1
		end
		tmin, tmax = math.max(tmin, t1), math.min(tmax, t2)
	end
	local t1 = (box[2] - py) / dy
	local t2 = (box[5] - py) / dy
	if t1 > t2 then
		t1, t2 = t2, t1
	end
	tmin, tmax = math.max(tmin, t1), math.min(tmax, t2)
	if pz < box[3] or pz > box[6] then
		return false
	end
	return tmin <= tmax and tmax > 0
end

local function traceShadow(px, py, pz, dx, dy, solid)
	local x, y, z = math.floor(px), math.floor(py), math.floor(pz)
	local stepX = dx > 0 and 1 or -1
	local tDeltaX = math.abs(dx) > 1e-6 and math.abs(1 / dx) or math.huge
	local tDeltaY = 1 / dy
	local tMaxX = math.abs(dx) > 1e-6 and ((dx > 0 and (x + 1 - px) or (px - x)) * tDeltaX) or math.huge
	local tMaxY = (y + 1 - py) * tDeltaY
	for _ = 1, 48 do
		if tMaxX < tMaxY then
			x = x + stepX
			if tMaxX > 32 then
				return false
			end
			tMaxX = tMaxX + tDeltaX
		else
			y = y + 1
			if tMaxY > 32 or y > 255 then
				return false
			end
			tMaxY = tMaxY + tDeltaY
		end
		local kind = solid(x, y, z)
		if kind == 2 then
			local hash = bit32.bxor(x * 73856093, y * 19349663, z * 83492791, math.floor(px * 16) * 2654435761 % 4294967296, math.floor(pz * 16) * 40503)
			if hash % 10 >= 3 then
				return true
			end
		elseif kind then
			return true
		end
	end
	return false
end

function pixelShadowModule:traceFace(face, resolution, dx, dy, solid, occluders)
	local grid = {}
	local any, all = false, true
	local step = 1 / resolution
	local baseY = face.y + 1.001
	local near = {}
	for _, box in ipairs(occluders) do
		if box[4] > face.x - 3 and box[1] < face.x + 4 and box[6] > face.z - 1 and box[3] < face.z + 2 then
			table.insert(near, box)
		end
	end
	occluders = near
	local probes = { { 0.02, 0.02 }, { 0.98, 0.02 }, { 0.02, 0.98 }, { 0.98, 0.98 }, { 0.5, 0.5 }, { 0.5, 0.02 }, { 0.02, 0.5 }, { 0.98, 0.5 }, { 0.5, 0.98 } }
	local hits = 0
	for _, probe in ipairs(probes) do
		if traceShadow(face.x + probe[1], baseY, face.z + probe[2], dx, dy, solid) then
			hits = hits + 1
		end
	end
	if #occluders == 0 and (hits == 0 or hits == #probes) then
		local signature = hits == 0 and "none" or "all"
		if face.signature == signature and not face.dirty then
			return
		end
		if hits == 0 then
			face.signature = signature
			face.dirty = false
			self:releaseFace(face)
			return
		end
	end
	local uniform = #occluders == 0 and hits == #probes
	for i = 0, uniform and -1 or resolution - 1 do
		local row = {}
		for j = 0, resolution - 1 do
			local px = face.x + (i + 0.5) * step
			local pz = face.z + (j + 0.5) * step
			local hit = traceShadow(px, baseY, pz, dx, dy, solid)
			if not hit then
				for _, box in ipairs(occluders) do
					if rayHitsBox(px, baseY, pz, dx, dy, box) then
						hit = true
						break
					end
				end
			end
			row[j] = hit
			if hit then
				any = true
			else
				all = false
			end
		end
		grid[i] = row
	end
	if uniform then
		any, all = true, true
	end
	local signature = any and (all and "all" or nil) or "none"
	if signature == nil then
		local bits = {}
		for i = 0, resolution - 1 do
			for j = 0, resolution - 1 do
				bits[#bits + 1] = grid[i][j] and "1" or "0"
			end
		end
		signature = table.concat(bits)
	end
	if face.signature == signature and not face.dirty then
		return
	end
	face.signature = signature
	face.dirty = false
	self:releaseFace(face)
	if not any then
		return
	end
	self:writeFaceToTile(face, grid, all, resolution)
end

function pixelShadowModule:tileFor(face, resolution, create)
	local tx, tz = math.floor(face.x / 8), math.floor(face.z / 8)
	local key = tx .. "," .. face.y .. "," .. tz
	local tile = self.tiles[key]
	if tile or not create then
		return tile
	end
	local size = 8 * resolution
	local ok, image = pcall(function()
		return game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(size, size) })
	end)
	if not ok or not image then
		return nil
	end
	local data = buffer.create(size * size * 4)
	buffer.fill(data, 0, 255)
	for index = 3, size * size * 4 - 1, 4 do
		buffer.writeu8(data, index, 0)
	end
	local part = new("Part", {
		Name = "ShadowTile",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Transparency = 1,
		Size = Vector3.new(8 * Bridge.scale, 0.05, 8 * Bridge.scale),
		Parent = self.folder,
	})
	local gui = new("SurfaceGui", {
		Face = Enum.NormalId.Top,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = Vector2.new(size, size),
		LightInfluence = 0,
		AlwaysOnTop = false,
		Parent = part,
	})
	local label = new("ImageLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ResampleMode = Enum.ResamplerMode.Pixelated,
		ImageColor3 = self.color,
		ImageTransparency = self.lastAlpha or 0.6,
		Parent = gui,
	})
	pcall(function()
		label.ImageContent = Content.fromObject(image)
	end)
	tile = { key = key, tx = tx, tz = tz, y = face.y, size = size, resolution = resolution, image = image, data = data, part = part, label = label, shadowed = 0, dirty = true }
	self.tiles[key] = tile
	self:placeTile(tile)
	return tile
end

function pixelShadowModule:placeTile(tile)
	local scale = Bridge.scale
	local renderer = Bridge.mc() and Bridge.mc().entityRenderer
	local yOffset = renderer and renderer.cameraYOffset or 0
	local cx = tile.tx * 8 + 4
	local cz = tile.tz * 8 + 4
	local flip = self.tileFlip or 0
	tile.part.CFrame = CFrame.new((cx - (self.ox or 0)) * scale, (tile.y + 1 + yOffset) * scale + 0.035, (cz - (self.oz or 0)) * scale) * CFrame.Angles(0, flip, 0)
end

function pixelShadowModule:writeFaceToTile(face, grid, all, resolution)
	local any = all or false
	if not all then
		for i = 0, resolution - 1 do
			for j = 0, resolution - 1 do
				if grid[i] and grid[i][j] then
					any = true
					break
				end
			end
			if any then
				break
			end
		end
	end
	local tile = self:tileFor(face, resolution, any)
	if not tile then
		return
	end
	if tile.resolution ~= resolution then
		return
	end
	local lx = face.x - tile.tx * 8
	local lz = face.z - tile.tz * 8
	local size = tile.size
	local data = tile.data
	local was = face.tileShadowed or 0
	local count = 0
	for i = 0, resolution - 1 do
		for j = 0, resolution - 1 do
			local shadow = all or (grid[i] and grid[i][j]) or false
			local px = size - 1 - (lz * resolution + j)
			local py = lx * resolution + i
			buffer.writeu8(data, (py * size + px) * 4 + 3, shadow and 255 or 0)
			if shadow then
				count = count + 1
			end
		end
	end
	face.tileShadowed = count
	tile.shadowed = tile.shadowed - was + count
	tile.dirty = true
end

function pixelShadowModule:releaseFace(face)
	for _, part in ipairs(face.parts or {}) do
		part.Parent = nil
		table.insert(self.free, part)
	end
	face.parts = {}
	if (face.tileShadowed or 0) > 0 then
		local tile = self:tileFor(face, self:get("Resolution"), false)
		if tile then
			local resolution = tile.resolution
			local lx = face.x - tile.tx * 8
			local lz = face.z - tile.tz * 8
			for i = 0, resolution - 1 do
				for j = 0, resolution - 1 do
					buffer.writeu8(tile.data, ((lx * resolution + i) * tile.size + (tile.size - 1 - (lz * resolution + j))) * 4 + 3, 0)
				end
			end
			tile.shadowed = tile.shadowed - face.tileShadowed
			tile.dirty = true
		end
		face.tileShadowed = 0
	end
end

function pixelShadowModule:flushTiles()
	for key, tile in pairs(self.tiles) do
		if tile.dirty then
			tile.dirty = false
			if tile.shadowed <= 0 then
				tile.part:Destroy()
				pcall(function()
					tile.image:Destroy()
				end)
				self.tiles[key] = nil
			else
				pcall(function()
					tile.image:WritePixelsBuffer(Vector2.zero, Vector2.new(tile.size, tile.size), tile.data)
				end)
			end
		end
	end
end

function pixelShadowModule:clearAll()
	for _, tile in pairs(self.tiles or {}) do
		pcall(function()
			tile.part:Destroy()
			tile.image:Destroy()
		end)
	end
	self.tiles = {}
	self.faces = {}
	self.queue = {}
end

WATER_PACKS = {
	["Vibrant Visuals"] = { shallow = hex("4F8F9C"), deep = hex("173A4C"), absorb = 0.3, aShallow = 0.22, aDeep = 0.82, f0 = 0.02, fpow = 5, fmax = 0.65, shadowBody = 0.7, jitter = 0.06, pixelated = true, ripple = "mosaic", rippleRate = 4, rippleLight = 0.1, rippleDark = 0.08, bob = 0, underwater = hex("2E7F8C"), glitter = { shine = 220, gain = 4, hard = true, color = hex("FFE8C8"), moon = hex("9DB4D8"), rate = 5 } },
	BSL = { shallow = hex("5E7484"), deep = hex("16324F"), absorb = 0.35, aShallow = 0.22, aDeep = 0.9, f0 = 0.04, fpow = 4, fmax = 0.92, shadowBody = 0.55, jitter = 0.035, pixelated = false, ripple = "waves", rippleRate = 12, rippleLight = 0.12, rippleDark = 0.1, bob = 0, underwater = hex("1F5A66"), glitter = { shine = 60, gain = 2.5, hard = false, color = hex("FFFFFD"), moon = hex("99DAEA"), rate = 15 } },
	Complementary = { shallow = hex("8A9AB0"), deep = hex("1E2F40"), absorb = 0.5, aShallow = 0.3, aDeep = 0.95, f0 = 0.1, fpow = 2.5, fmax = 0.97, shadowBody = 0.75, jitter = 0.008, pixelated = false, ripple = "gentle", rippleRate = 8, rippleLight = 0.06, rippleDark = 0.04, bob = 0.06, underwater = hex("2B6F8F"), glitter = { shine = 25, gain = 0.9, hard = false, color = hex("FDEFC7"), moon = hex("BFB3FF"), rate = 10 } },
}

WATER_PALETTE = {
	[1] = hex("7D7D7D"), [2] = hex("6DA04A"), [3] = hex("866043"), [4] = hex("7A7A7A"), [5] = hex("9C7F4E"), [7] = hex("555555"),
	[12] = hex("DBD3A0"), [13] = hex("857F7E"), [17] = hex("6B5434"), [18] = hex("3F7A2A"), [24] = hex("D8CB9B"), [31] = hex("5C8F3A"),
	[45] = hex("966455"), [48] = hex("677967"), [78] = hex("F0FBFB"), [80] = hex("F0FBFB"), [82] = hex("A1A7B2"), [87] = hex("6F3634"),
	[98] = hex("7A7A7A"), [159] = hex("9E6B5A"), [161] = hex("4D8A35"), [162] = hex("6B5434"), [172] = hex("965D43"), [179] = hex("B5612D"),
}

function shaderWaterGreyImage()
	if WATER_GREY_CONTENT ~= nil then
		return WATER_GREY_CONTENT or nil
	end
	WATER_GREY_CONTENT = false
	pcall(function()
		local size = 16
		local image = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(size, size) })
		local data = buffer.create(size * size * 4)
		local random = Random.new(1189)
		for y = 0, size - 1 do
			for x = 0, size - 1 do
				local wave = math.sin((x + y * 0.5) / size * math.pi * 4) * 0.5 + math.sin((x * 0.7 - y) / size * math.pi * 2) * 0.5
				local value = 0.84 + wave * 0.06 + random:NextNumber(-0.03, 0.03)
				value = math.floor(math.clamp(value, 0, 1) * 16 + 0.5) / 16
				local index = (y * size + x) * 4
				buffer.writeu8(data, index, math.floor(value * 255))
				buffer.writeu8(data, index + 1, math.floor(value * 255))
				buffer.writeu8(data, index + 2, math.floor(value * 255))
				buffer.writeu8(data, index + 3, 255)
			end
		end
		image:WritePixelsBuffer(Vector2.zero, Vector2.new(size, size), data)
		WATER_GREY_IMAGE = image
		WATER_GREY_CONTENT = Content.fromObject(image)
	end)
	return WATER_GREY_CONTENT or nil
end

function waterLerp(a, b, t)
	return a + (b - a) * t
end

Module.new({
	name = "ShaderWater",
	category = "Shaders",
	desc = "Shader water: our own surface with depth colour, Fresnel sky and terrain reflections, ripples per pack, dark at night.",
	settings = {
		{ kind = "slider", name = "Radius", default = 24, min = 8, max = 32, step = 8 },
		{ kind = "slider", name = "Budget ms", default = 1.5, min = 0.5, max = 4, step = 0.25 },
		{ kind = "toggle", name = "Terrain Reflections", default = true },
	},
	onEnable = function(self)
		if not isMinecraft() then
			error("minecraft only")
		end
		self.folder = new("Folder", { Name = "WurstShaderWater", Parent = workspace })
		self.tiles = {}
		self.columns = {}
		self.hidden = setmetatable({}, { __mode = "k" })
		self.scanTimer = 0
		self.queue = {}
		self.cursor = 1
		self.frame = 0
		self.solid = {}
		self:buildRipples()
	end,
	onChanged = function(self)
		if self.enabled then
			self:buildRipples()
			for _, tile in pairs(self.tiles) do
				tile.dirty = true
			end
		end
	end,
	onTick = function(self, delta)
		local player = Bridge.player()
		local world = Bridge.world()
		if not player or not world then
			return
		end
		local packName = shadersModule and shadersModule:get("Pack") or "Vibrant Visuals"
		local pack = WATER_PACKS[packName] or WATER_PACKS["Vibrant Visuals"]
		if self.packName ~= packName then
			self.packName = packName
			self:buildRipples()
			for _, tile in pairs(self.tiles) do
				tile.label.ResampleMode = pack.pixelated and Enum.ResamplerMode.Pixelated or Enum.ResamplerMode.Default
				tile.dirty = true
			end
		end
		self.pack = pack
		self.scanTimer = self.scanTimer - delta
		if self.scanTimer <= 0 then
			self.scanTimer = 1
			self:scan(player, world)
		end
		self:restyleQueued(world, 0.0015)
		self:animateRipples(delta)
		self:animateFlow(pack, shadersModule and shadersModule.day or 1)
		local origin = Bridge.module("Roblox.Render.RenderOrigin")
		local ox, oz = origin and origin.ox or 0, origin and origin.oz or 0
		local renderer = Bridge.mc().entityRenderer
		local yOffset = renderer and renderer.cameraYOffset or 0
		local cam = workspace.CurrentCamera.CFrame.Position
		local eye = Vector3.new(cam.X / Bridge.scale + ox, cam.Y / Bridge.scale - yOffset, cam.Z / Bridge.scale + oz)
		if self.ox ~= ox or self.oz ~= oz then
			self.ox, self.oz = ox, oz
			for _, tile in pairs(self.tiles) do
				self:placeTile(tile)
			end
		end
		local moved = not self.lastEye or (eye - self.lastEye).Magnitude > 0.25
		local look = shadersModule and shadersModule.look
		local day = shadersModule and shadersModule.day or 1
		local lightKey = math.floor(day * 30)
		if moved or self.lightKey ~= lightKey then
			self.lastEye = eye
			self.lightKey = lightKey
			for _, tile in pairs(self.tiles) do
				tile.dirty = true
			end
		end
		local underwater = shadersModule and shadersModule.underwater
		local budget = self:get("Budget ms") / 1000
		local started = os.clock()
		local ordered = {}
		for _, tile in pairs(self.tiles) do
			tile.gui.Enabled = not underwater
			if tile.dirty then
				local c = Vector3.new(tile.tx * 8 + 4, tile.y, tile.tz * 8 + 4)
				table.insert(ordered, { tile, (c - eye).Magnitude })
			end
		end
		table.sort(ordered, function(a, b)
			return a[2] < b[2]
		end)
		for _, entry in ipairs(ordered) do
			if os.clock() - started > budget then
				break
			end
			self:compose(entry[1], eye, day, look, world)
		end
		self.glitterTimer = (self.glitterTimer or 0) - delta
		if self.glitterTimer <= 0 then
			self.glitterTimer = 1 / pack.glitter.rate
			self:updateGlitter(eye, world, pack)
		end
		if pack.bob > 0 and self.frame % 2 == 0 then
			local offset = math.sin(os.clock() * math.pi * 2 * 0.22) * pack.bob
			for _, tile in pairs(self.tiles) do
				tile.bob = offset
				self:placeTile(tile)
			end
		end
		self.frame = self.frame + 1
		local count = 0
		for _ in pairs(self.tiles) do
			count = count + 1
		end
		self.count = count
	end,
	onDisable = function(self)
		for texture, saved in pairs(self.hidden or {}) do
			if texture.Parent then
				texture.Transparency = saved
			end
		end
		self.hidden = {}
		for texture, saved in pairs(self.flow or {}) do
			if texture.Parent then
				if texture.Color3 == saved.written then
					texture.Color3 = saved.color
				end
				texture.Transparency = saved.transparency
				if saved.content then
					pcall(function()
						texture.TextureContent = saved.content
					end)
				end
				texture.OffsetStudsU = saved.u
				texture.OffsetStudsV = saved.v
			end
		end
		self.flow = {}
		for _, tile in pairs(self.tiles or {}) do
			pcall(function()
				tile.image:Destroy()
			end)
		end
		self.tiles = {}
		if self.glitter then
			pcall(function()
				self.glitter.image:Destroy()
			end)
			self.glitter = nil
		end
		if self.folder then
			self.folder:Destroy()
			self.folder = nil
		end
		for _, image in ipairs(self.rippleImages or {}) do
			pcall(function()
				image:Destroy()
			end)
		end
		self.rippleImages = {}
	end,
})

shaderWaterModule = modulesByName["ShaderWater"]

function shaderWaterModule:updateGlitter(eye, world, pack)
	local length, width, n = 16, 16, 5
	if not self.glitter then
		local ok, image = pcall(function()
			return game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(width * n, length * n) })
		end)
		if not ok then
			return
		end
		local part = new("Part", {
			Name = "Glitter",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Transparency = 1,
			Size = Vector3.new(length * Bridge.scale, 0.05, width * Bridge.scale),
			Parent = self.folder,
		})
		local gui = new("SurfaceGui", {
			Face = Enum.NormalId.Top,
			SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
			CanvasSize = Vector2.new(width * n * 4, length * n * 4),
			LightInfluence = 0,
			AlwaysOnTop = false,
			Parent = part,
		})
		local label = new("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ResampleMode = Enum.ResamplerMode.Pixelated,
			Parent = gui,
		})
		pcall(function()
			label.ImageContent = Content.fromObject(image)
		end)
		pcall(function()
			gui.Brightness = 2.5
		end)
		self.glitter = { image = image, part = part, gui = gui, label = label, data = buffer.create(width * n * length * n * 4) }
	end
	local glitter = self.glitter
	local okAngle, angle = pcall(world.getCelestialAngle, world, 0)
	if not okAngle then
		return
	end
	local sx, sy = -math.sin(angle * math.pi * 2), math.cos(angle * math.pi * 2)
	local color = pack.glitter.color
	local gain = pack.glitter.gain
	if sy < 0.05 then
		sx, sy = -sx, -sy
		color = pack.glitter.moon
		gain = gain * 0.3
	end
	local rainOk, rain = pcall(world.getRainStrength, world, 0)
	rain = rainOk and type(rain) == "number" and rain or 0
	local plane
	local best
	for key, column in pairs(self.columns) do
		local cx, cz = string.match(key, "^(%-?%d+),(%-?%d+)$")
		local d = (tonumber(cx) - eye.X) ^ 2 + (tonumber(cz) - eye.Z) ^ 2
		if not best or d < best then
			best, plane = d, column.y
		end
	end
	if not plane or sy < 0.05 or rain > 0.6 or eye.Y < plane + 0.9 then
		glitter.gui.Enabled = false
		return
	end
	local surface = plane + 0.875
	local h = eye.Y - surface
	local mirror = math.clamp(h * math.abs(sx) / sy, 2, 40)
	local dirX = sx >= 0 and 1 or -1
	local centerX = math.floor(eye.X + dirX * (mirror + length / 2 - 4))
	local centerZ = math.floor(eye.Z)
	local x0 = centerX - length / 2
	local z0 = centerZ - width / 2
	local data = glitter.data
	local t = os.clock()
	local shine = pack.glitter.shine
	local any = false
	local pxCount, pyCount = width * n, length * n
	for py = 0, pyCount - 1 do
		local wx = x0 + (py + 0.5) / n
		for px = 0, pxCount - 1 do
			local wz = z0 + width - (px + 0.5) / n
			local column = self.columns[math.floor(wx) .. "," .. math.floor(wz)]
			local index = (py * pxCount + px) * 4
			local alpha = 0
			if column and column.y == plane and column.sky > 10 then
				local nx, nz
				if pack.ripple == "mosaic" then
					local cell = math.floor(wx * 8) * 7919 + math.floor(wz * 8) * 104729 + math.floor(t * 4) * 31
					nx = ((cell * 16807) % 2147483647) / 2147483647 * 0.3 - 0.15
					nz = ((cell * 48271) % 2147483647) / 2147483647 * 0.3 - 0.15
				elseif pack.ripple == "waves" then
					nx = math.sin((wx / 1 + wz / 2) * math.pi * 2 - t * 3.2) * 0.12 + math.sin((wx / 2 - wz / 1.33) * math.pi * 2 - t * 2.1) * 0.08
					nz = math.cos((wx / 1.5 + wz) * math.pi * 2 - t * 2.6) * 0.1
				else
					nx = math.sin((wx / 8 + wz / 4) * math.pi * 2 - t * 0.9) * 0.04
					nz = math.cos((wx / 4 - wz / 8) * math.pi * 2 - t * 0.6) * 0.04
				end
				local vx, vy, vz = wx - eye.X, surface - eye.Y, wz - eye.Z
				local len = math.sqrt(vx * vx + vy * vy + vz * vz)
				vx, vy, vz = vx / len, vy / len, vz / len
				local nl = math.sqrt(nx * nx + 1 + nz * nz)
				local mx, my, mz = nx / nl, 1 / nl, nz / nl
				local dot = vx * mx + vy * my + vz * mz
				local rx, ry, rz = vx - 2 * dot * mx, vy - 2 * dot * my, vz - 2 * dot * mz
				local spec = math.max(rx * sx + ry * sy, 0) ^ shine * gain
				if pack.glitter.hard then
					spec = spec > 0.35 and 1 or 0
				end
				alpha = math.clamp(spec, 0, 1) * (1 - rain)
			end
			if alpha > 0.02 then
				any = true
			end
			buffer.writeu8(data, index, math.floor(color.R * 255))
			buffer.writeu8(data, index + 1, math.floor(color.G * 255))
			buffer.writeu8(data, index + 2, math.floor(color.B * 255))
			buffer.writeu8(data, index + 3, math.floor(alpha * 255))
		end
	end
	glitter.gui.Enabled = any
	if not any then
		return
	end
	pcall(function()
		glitter.image:WritePixelsBuffer(Vector2.zero, Vector2.new(pxCount, pyCount), data)
	end)
	local scale = Bridge.scale
	local renderer = Bridge.mc() and Bridge.mc().entityRenderer
	local yOffset = renderer and renderer.cameraYOffset or 0
	glitter.part.CFrame = CFrame.new((centerX - (self.ox or 0)) * scale, (surface + yOffset) * scale + 0.05, (centerZ - (self.oz or 0)) * scale)
	glitter.label.ResampleMode = pack.glitter.hard and Enum.ResamplerMode.Pixelated or Enum.ResamplerMode.Default
end

function shaderWaterModule:restyleFlow(texture, world, bx, by, bz, side)
	local under = side == "under"
	if under then
		side = false
	end
	local saved = self.flow[texture]
	if not saved or (saved.written and texture.Color3 ~= saved.written) then
		local meta = 0
		for _, dx in ipairs({ 0, 1, -1 }) do
			for _, dz in ipairs({ 0, 1, -1 }) do
				local id = blockIdAt(world, bx + dx, by, bz + dz)
				if id == 8 or id == 9 then
					meta = math.max(meta, blockMetaAt(world, bx + dx, by, bz + dz))
				end
			end
		end
		saved = {
			color = saved and saved.color or texture.Color3,
			transparency = saved and saved.transparency or texture.Transparency,
			u = saved and saved.u or texture.OffsetStudsU,
			content = saved and saved.content or texture.TextureContent,
			v = saved and saved.v or texture.OffsetStudsV,
			falling = side and meta >= 8,
			side = side,
			under = under,
			still = not side and not under and meta == 0,
		}
		self.flow[texture] = saved
		local grey = shaderWaterGreyImage()
		if grey then
			pcall(function()
				texture.TextureContent = grey
			end)
		end
	end
end

function shaderWaterModule:animateFlow(pack, day)
	local now = os.clock()
	if self.flowClock and now - self.flowClock < 0.05 then
		return
	end
	self.flowClock = now
	local t = now
	local shallow = pack.shallow
	local fog = Lighting.FogColor
	local styleKey = tostring(pack) .. math.floor((day or 1) * 40) .. math.floor(fog.R * 20) .. math.floor(fog.G * 20) .. math.floor(fog.B * 20)
	for texture, saved in pairs(self.flow or {}) do
		if texture.Parent then
			if saved.styleKey ~= styleKey or texture.Color3 ~= saved.written then
				saved.styleKey = styleKey
				local base = saved.color
				local light = math.max(base.R, base.G, base.B)
				local gain = saved.side and 1.05 or 1.3
				local written = Color3.new(shallow.R * light * gain, shallow.G * light * gain, shallow.B * light * gain)
				if saved.still then
					local deep = pack.deep
					local dayLight = 0.08 + 0.92 * (day or 1)
					written = Color3.new(deep.R * dayLight, deep.G * dayLight, deep.B * dayLight):Lerp(fog, 0.45)
				end
				if saved.falling then
					written = written:Lerp(Color3.new(light, light, light), 0.3)
				end
				if saved.under then
					local water = pack.underwater or shallow
					local dayLight = 0.15 + 0.85 * (day or 1)
					written = Color3.new(math.min(water.R * 1.6, 1) * dayLight, math.min(water.G * 1.6, 1) * dayLight, math.min(water.B * 1.6, 1) * dayLight)
				end
				texture.Color3 = written
				saved.written = written
				texture.Transparency = math.max(saved.transparency, saved.under and 0.35 or saved.falling and 0.3 or 0.55)
			end
			if saved.under then
				texture.OffsetStudsU = saved.u + (t * 0.3) % 3
			elseif saved.falling then
				texture.OffsetStudsV = saved.v + (t * 2.4) % 3
			elseif not saved.side and not saved.still then
				texture.OffsetStudsU = saved.u + (t * 0.5) % 3
			end
		end
	end
end

function shaderWaterModule:buildRipples()
	local pack = self.pack or WATER_PACKS[shadersModule and shadersModule:get("Pack") or "Vibrant Visuals"] or WATER_PACKS["Vibrant Visuals"]
	local size = 64
	self.rippleSize = size
	if not self.rippleImages or #self.rippleImages == 0 then
		self.rippleImages = {}
		for index = 1, 2 do
			local ok, image = pcall(function()
				return game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(size, size) })
			end)
			if ok then
				self.rippleImages[index] = image
			end
		end
	end
	self.rippleBuffers = { buffer.create(size * size * 4), buffer.create(size * size * 4) }
	self.rippleClock = 0
	self.ripplePhase = 0
	self.mosaic = {}
	for index = 0, size * size - 1 do
		self.mosaic[index] = math.random()
	end
	self:writeRipples(pack, 0)
end

function shaderWaterModule:writeRipples(pack, t)
	local size = self.rippleSize
	local light, dark = self.rippleBuffers[1], self.rippleBuffers[2]
	for py = 0, size - 1 do
		for px = 0, size - 1 do
			local slope
			if pack.ripple == "mosaic" then
				local cell = py * size + px
				slope = (self.mosaic[cell % (size * size)] or 0.5) * 2 - 1
			elseif pack.ripple == "waves" then
				local x, z = py / size * 4, px / size * 4
				slope = math.cos((x / 1 + z / 2) * math.pi * 2 - t * 3.2) * 0.6 + math.cos((x / 2 - z / 1.33) * math.pi * 2 - t * 2.1) * 0.4
			else
				local x, z = py / size * 8, px / size * 8
				slope = math.cos((x / 8 + z / 4) * math.pi * 2 - t * 0.9) * 0.5 + math.cos((x / 4 - z / 8) * math.pi * 2 - t * 0.6) * 0.5
			end
			local index = (py * size + px) * 4
			local up = math.clamp((slope - 0.35) / 0.5, 0, 1)
			local down = math.clamp((-slope - 0.35) / 0.5, 0, 1)
			buffer.writeu8(light, index, 255)
			buffer.writeu8(light, index + 1, 255)
			buffer.writeu8(light, index + 2, 255)
			buffer.writeu8(light, index + 3, math.floor(up * 255))
			buffer.writeu8(dark, index, 255)
			buffer.writeu8(dark, index + 1, 255)
			buffer.writeu8(dark, index + 2, 255)
			buffer.writeu8(dark, index + 3, math.floor(down * 255))
		end
	end
	for index = 1, 2 do
		local image = self.rippleImages[index]
		if image then
			pcall(function()
				image:WritePixelsBuffer(Vector2.zero, Vector2.new(size, size), self.rippleBuffers[index])
			end)
		end
	end
end

function shaderWaterModule:animateRipples(delta)
	local pack = self.pack
	if not pack then
		return
	end
	self.rippleClock = (self.rippleClock or 0) + delta
	local period = 1 / pack.rippleRate
	if self.rippleClock < period then
		return
	end
	self.rippleClock = 0
	self.ripplePhase = (self.ripplePhase or 0) + period
	if pack.ripple == "mosaic" then
		local size = self.rippleSize
		for _ = 1, math.floor(size * size * 0.06) do
			local cell = math.random(0, size * size - 1)
			self.mosaic[cell] = math.random()
		end
	end
	self:writeRipples(pack, self.ripplePhase)
	local look = shadersModule and shadersModule.look
	local day = shadersModule and shadersModule.day or 1
	local sunColor = look and look.sunColor or Color3.new(1, 1, 1)
	local horizon = Lighting.FogColor
	local world = Bridge.world()
	local rainOk, rain = pcall(function()
		return world:getRainStrength(0)
	end)
	rain = rainOk and type(rain) == "number" and rain or 0
	local eye = self.lastEye
	for _, tile in pairs(self.tiles) do
		local grazing = 0.5
		if eye then
			local dx, dy, dz = tile.tx * 8 + 4 - eye.X, tile.y + 0.875 - eye.Y, tile.tz * 8 + 4 - eye.Z
			local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
			grazing = 1 - math.clamp(-dy / math.max(dist, 0.001), 0, 1)
		end
		local fade = grazing * grazing * (1 - rain * 0.6)
		tile.rippleLight.ImageColor3 = horizon:Lerp(sunColor, 0.5 * day)
		tile.rippleLight.ImageTransparency = 1 - pack.rippleLight * fade * (0.3 + 0.7 * day)
		local dayLight = 0.08 + 0.92 * day
		tile.rippleDark.ImageColor3 = Color3.new(pack.deep.R * dayLight, pack.deep.G * dayLight, pack.deep.B * dayLight)
		tile.rippleDark.ImageTransparency = 1 - pack.rippleDark * fade
	end
end

function shaderWaterModule:scan(player, world)
	local radius = self:get("Radius")
	local px0, py0, pz0 = math.floor(player.posX), math.floor(player.posY), math.floor(player.posZ)
	local sky = Bridge.module("Game.world.EnumSkyBlock")
	local columns = {}
	local tilesWanted = {}
	for x = px0 - radius, px0 + radius do
		for z = pz0 - radius, pz0 + radius do
			for y = math.min(py0 + 8, 254), math.max(py0 - 24, 1), -1 do
				local id = blockIdAt(world, x, y, z)
				if id == 8 or id == 9 then
					local above = blockIdAt(world, x, y + 1, z)
					if above == 0 or PIXEL_SHADOW_SKIP[above] and above ~= 8 and above ~= 9 then
						local depth = 1
						for dy = 1, 8 do
							local below = blockIdAt(world, x, y - dy, z)
							if below == 8 or below == 9 then
								depth = depth + 1
							else
								break
							end
						end
						local skyLight, blockLight = 15, 0
						if sky then
							pcall(function()
								skyLight = world:getLightFor(sky.SKY, x, y + 1, z)
								blockLight = world:getLightFor(sky.BLOCK, x, y + 1, z)
							end)
						end
						local key = x .. "," .. z
						columns[key] = { y = y, depth = depth, sky = skyLight, block = blockLight }
						tilesWanted[math.floor(x / 8) .. "," .. y .. "," .. math.floor(z / 8)] = true
					end
					break
				elseif id ~= 0 and not PIXEL_SHADOW_SKIP[id] then
					break
				end
			end
		end
	end
	self.columns = columns
	for key, tile in pairs(self.tiles) do
		if not tilesWanted[key] then
			pcall(function()
				tile.image:Destroy()
			end)
			tile.part:Destroy()
			self.tiles[key] = nil
		end
	end
	for key in pairs(tilesWanted) do
		if not self.tiles[key] then
			local tx, y, tz = string.match(key, "^(%-?%d+),(%-?%d+),(%-?%d+)$")
			self:makeTile(key, tonumber(tx), tonumber(y), tonumber(tz))
		else
			self.tiles[key].dirty = true
		end
	end
	if not self.textureQueue or self.textureIndex > #self.textureQueue then
		self.textureQueue = shaderSectionsNear(player, math.ceil(radius / 16) + 1)
		self.textureIndex = 1
	end
	self.solid = {}
end

function shaderWaterModule:restyleQueued(world, budget)
	local queue = self.textureQueue
	if not queue then
		return
	end
	self.flow = self.flow or setmetatable({}, { __mode = "k" })
	local origin = Bridge.module("Roblox.Render.RenderOrigin")
	local ox, oz = origin and origin.ox or 0, origin and origin.oz or 0
	local function isWater(id)
		return id == 8 or id == 9
	end
	local started = os.clock()
	while self.textureIndex <= #queue and os.clock() - started < budget do
		local model = queue[self.textureIndex]
		self.textureIndex = self.textureIndex + 1
		if model.Parent then
			for _, part in ipairs(model:GetDescendants()) do
				if part:IsA("Texture") and part.Parent and part.Parent:IsA("BasePart") then
					local holder = part.Parent
					if holder:IsA("WedgePart") then
						local c = holder.Position / Bridge.scale
						local bx, by, bz = math.floor(c.X + ox), math.floor(c.Y), math.floor(c.Z + oz)
						if isWater(blockIdAt(world, bx, by, bz)) then
							self:restyleFlow(part, world, bx, by, bz, false)
						end
					else
						local ids = shaderFaceBlocks(holder)
						if ids then
							local waterSide = isWater(ids[1]) ~= isWater(ids[2])
							if waterSide then
								if part.Face == Enum.NormalId.Top and self.columns[math.floor((holder.Position.X / Bridge.scale) + ox) .. "," .. math.floor((holder.Position.Z / Bridge.scale) + oz)] then
									if self.hidden[part] == nil then
										self.hidden[part] = part.Transparency
									end
									part.Transparency = 1
								elseif part.Face == Enum.NormalId.Bottom then
									if holder.Size.Y < 0.1 and isWater(ids[1]) then
										local c = holder.Position / Bridge.scale
										self:restyleFlow(part, world, math.floor(c.X + ox), math.floor(c.Y), math.floor(c.Z + oz), "under")
									end
								else
									local c = holder.Position / Bridge.scale
									local bx, by, bz = math.floor(c.X + ox), math.floor(c.Y), math.floor(c.Z + oz)
									local side = part.Face ~= Enum.NormalId.Top
									self:restyleFlow(part, world, bx, by, bz, side)
								end
							end
						end
					end
				end
			end
		end
	end
end

function shaderWaterModule:makeTile(key, tx, y, tz)
	local n = 2
	local size = 8 * n
	local ok, image = pcall(function()
		return game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(size, size) })
	end)
	if not ok then
		return
	end
	local part = new("Part", {
		Name = "WaterTile",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Transparency = 1,
		Size = Vector3.new(8 * Bridge.scale, 0.05, 8 * Bridge.scale),
		Parent = self.folder,
	})
	local gui = new("SurfaceGui", {
		Face = Enum.NormalId.Top,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = Vector2.new(size * 8, size * 8),
		LightInfluence = 0,
		AlwaysOnTop = false,
		Parent = part,
	})
	local pack = self.pack or WATER_PACKS["Vibrant Visuals"]
	local label = new("ImageLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ResampleMode = pack.pixelated and Enum.ResamplerMode.Pixelated or Enum.ResamplerMode.Default,
		ZIndex = 1,
		Parent = gui,
	})
	pcall(function()
		label.ImageContent = Content.fromObject(image)
	end)
	local function rippleLayer(index, z)
		local layer = new("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromScale(0.5, 0.5),
			ResampleMode = pack.pixelated and Enum.ResamplerMode.Pixelated or Enum.ResamplerMode.Default,
			ImageTransparency = 1,
			ZIndex = z,
			Parent = gui,
		})
		local image2 = self.rippleImages and self.rippleImages[index]
		if image2 then
			pcall(function()
				layer.ImageContent = Content.fromObject(image2)
			end)
		end
		return layer
	end
	local tile = {
		key = key,
		tx = tx,
		tz = tz,
		y = y,
		n = n,
		size = size,
		image = image,
		data = buffer.create(size * size * 4),
		part = part,
		gui = gui,
		label = label,
		rippleLight = rippleLayer(1, 3),
		rippleDark = rippleLayer(2, 2),
		dirty = true,
		bob = 0,
	}
	self.tiles[key] = tile
	self:placeTile(tile)
end

function shaderWaterModule:placeTile(tile)
	local scale = Bridge.scale
	local renderer = Bridge.mc() and Bridge.mc().entityRenderer
	local yOffset = renderer and renderer.cameraYOffset or 0
	local cx = tile.tx * 8 + 4
	local cz = tile.tz * 8 + 4
	tile.part.CFrame = CFrame.new((cx - (self.ox or 0)) * scale, (tile.y + 0.875 + yOffset) * scale + 0.02 + (tile.bob or 0), (cz - (self.oz or 0)) * scale)
end

function shaderWaterModule:reflectColor(world, px, py, pz, rx, ry, rz, horizon, zenith, sunDir, sunColor, fan, day)
	local g = math.clamp(ry, 0, 1) ^ 0.45
	local sr = waterLerp(horizon.R, zenith.R, g)
	local sg = waterLerp(horizon.G, zenith.G, g)
	local sb = waterLerp(horizon.B, zenith.B, g)
	if fan and fan[4] > 0 then
		local az = math.max(0, rx * (sunDir.X > 0 and 1 or -1)) ^ 4 * (1 - g) * fan[4]
		sr, sg, sb = waterLerp(sr, fan[1], az), waterLerp(sg, fan[2], az), waterLerp(sb, fan[3], az)
	end
	local sunDot = rx * sunDir.X + ry * sunDir.Y + rz * sunDir.Z
	if sunDot > 0.985 then
		local k = math.clamp((sunDot - 0.985) / 0.014, 0, 1) * 0.8
		sr, sg, sb = sr + sunColor.R * k, sg + sunColor.G * k, sb + sunColor.B * k
	end
	if not self:get("Terrain Reflections") then
		return sr, sg, sb
	end
	local x, y, z = px, py + 0.02, pz
	local cache = self.solid
	for step = 1, 40 do
		x, y, z = x + rx * 0.5, y + ry * 0.5, z + rz * 0.5
		if y > 255 or y < 0 then
			break
		end
		local bx, by, bz = math.floor(x), math.floor(y), math.floor(z)
		local key = bx * 1048576 + by * 4096 + bz
		local id = cache[key]
		if id == nil then
			id = blockIdAt(world, bx, by, bz)
			cache[key] = id
		end
		if id ~= 0 and id ~= 8 and id ~= 9 and not PIXEL_SHADOW_SKIP[id] then
			local c = WATER_PALETTE[id] or Color3.fromRGB(128, 128, 128)
			local fx, fy, fz = x - bx, y - by, z - bz
			local shade = 0.8
			if fy > 0.85 then
				shade = 1
			elseif fx < 0.15 or fx > 0.85 then
				shade = 0.6
			end
			local light = (0.15 + 0.85 * day) * shade
			local fog = math.clamp(step * 0.5 / 48, 0, 1) ^ 1.5
			return waterLerp(c.R * light, horizon.R, fog), waterLerp(c.G * light, horizon.G, fog), waterLerp(c.B * light, horizon.B, fog)
		end
	end
	return sr, sg, sb
end

function shaderWaterModule:compose(tile, eye, day, look, world)
	tile.dirty = false
	local pack = self.pack
	local n, size, data = tile.n, tile.size, tile.data
	local horizon = Lighting.FogColor
	local zenith = shadersModule and shadersModule.lastSky or horizon
	local sunColor = look and look.sunColor or Color3.new(1, 1, 1)
	local okAngle, angle = pcall(world.getCelestialAngle, world, 0)
	angle = okAngle and angle or 0
	local sunDir = Vector3.new(-math.sin(angle * math.pi * 2), math.cos(angle * math.pi * 2), 0)
	if sunDir.Y < 0 then
		sunDir = -sunDir
		sunColor = Color3.new(sunColor.R * 0.3, sunColor.G * 0.3, sunColor.B * 0.35)
	end
	local fan = shadersModule and shadersModule.lastFan
	if fan and os.clock() - fan[5] > 0.5 then
		fan = nil
	end
	local dayLight = 0.08 + 0.92 * day
	local surfaceY = tile.y + 0.875
	for py = 0, size - 1 do
		for px = 0, size - 1 do
			local wx = tile.tx * 8 + (py + 0.5) / n
			local wz = tile.tz * 8 + 8 - (px + 0.5) / n
			local column = self.columns[math.floor(wx) .. "," .. math.floor(wz)]
			local index = (py * size + px) * 4
			if column and column.y == tile.y then
				local vx, vy, vz = wx - eye.X, surfaceY - eye.Y, wz - eye.Z
				local dist = math.sqrt(vx * vx + vy * vy + vz * vz)
				local cosT = math.clamp(-vy / math.max(dist, 0.001), 0, 1)
				local fresnel = math.min(pack.f0 + (1 - pack.f0) * (1 - cosT) ^ pack.fpow, pack.fmax)
				local path = column.depth / math.max(math.sqrt(math.max(1 - (1 - cosT * cosT) / 1.77, 0)), 0.35)
				local aBody = pack.aShallow + (pack.aDeep - pack.aShallow) * (1 - math.exp(-pack.absorb * path))
				local light = math.max(column.sky / 15 * dayLight, column.block / 15 * 0.9)
				local t = 1 - math.exp(-pack.absorb * column.depth)
				local br = waterLerp(pack.shallow.R, pack.deep.R, t) * light
				local bg = waterLerp(pack.shallow.G, pack.deep.G, t) * light
				local bb = waterLerp(pack.shallow.B, pack.deep.B, t) * light
				local rx, ry, rz = vx / dist, -vy / dist, vz / dist
				local j = pack.jitter
				if j > 0 then
					rx = rx + (math.random() - 0.5) * j
					rz = rz + (math.random() - 0.5) * j
				end
				local cr, cg, cb = self:reflectColor(world, wx, surfaceY, wz, rx, ry, rz, horizon, zenith, sunDir, sunColor, fan, day)
				local alpha = fresnel + (1 - fresnel) * aBody
				local r = (fresnel * cr + (1 - fresnel) * aBody * br) / alpha
				local g = (fresnel * cg + (1 - fresnel) * aBody * bg) / alpha
				local b = (fresnel * cb + (1 - fresnel) * aBody * bb) / alpha
				buffer.writeu8(data, index, math.clamp(math.floor(r * 255), 0, 255))
				buffer.writeu8(data, index + 1, math.clamp(math.floor(g * 255), 0, 255))
				buffer.writeu8(data, index + 2, math.clamp(math.floor(b * 255), 0, 255))
				buffer.writeu8(data, index + 3, math.clamp(math.floor(alpha * 255), 0, 255))
			else
				buffer.writeu8(data, index + 3, 0)
			end
		end
	end
	pcall(function()
		tile.image:WritePixelsBuffer(Vector2.zero, Vector2.new(size, size), data)
	end)
end

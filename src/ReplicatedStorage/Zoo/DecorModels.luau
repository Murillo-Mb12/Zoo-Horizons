-- Modelos de decoração (servidor, prévia do cliente e árvores do mapa).
-- Árvores: tronco afunilado com raízes em Y = 0 e copa em camadas (skill zoo-art-direction).
-- Alturas acima do chão: caminhos 0.05, água 0.16 (skill zoo-grid-rules).

local PartKit = require(script.Parent:WaitForChild("PartKit"))

local DecorModels = {}
local RGB = Color3.fromRGB
local V = Vector3.new
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)

local PATH_TOP = 0.05
local WATER_TOP = 0.16

DecorModels.FLOWER_COLORS = { RGB(235, 70, 70), RGB(255, 200, 50), RGB(245, 130, 190), RGB(250, 250, 250), RGB(150, 110, 230), RGB(255, 140, 50) }
local LEAF = { RGB(64, 146, 56), RGB(78, 160, 62), RGB(56, 132, 52), RGB(92, 172, 70) }
local BARK = RGB(118, 80, 48)
local BARK_DARK = RGB(96, 64, 40)

local function part(m, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Material = Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Studs
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = m
	return p
end
local function smooth(m, props)
	local p = part(m, props)
	if props.Material == nil then p.Material = Enum.Material.SmoothPlastic end
	p.TopSurface = Enum.SurfaceType.Smooth
	return p
end
local function ball(m, cf, size, color, extra)
	local p = smooth(m, { Shape = Enum.PartType.Ball, Size = V(size, size, size), CFrame = cf, Color = color })
	if extra then for k, v in pairs(extra) do p[k] = v end end
	return p
end
local function pick(rng, list)
	return list[rng:NextInteger(1, #list)]
end

-- Árvores voxel-studs (cf = chão, s = escala) --------------------------------
-- Tronco fino em degraus + copa de 6 a 8 blocos menores sobrepostos, com studs em cima.
local GREENS = PartKit.GREENS
local PINES = { RGB(44, 116, 66), RGB(50, 128, 72), RGB(38, 104, 60) }

-- galho: bloco fino inclinado saindo do tronco; retorna a CFrame da ponta (sem rotação)
local function branch(m, cf, y, angle, tilt, len, w)
	local bcf = cf * CFrame.new(0, y, 0) * CFrame.Angles(0, angle, 0) * CFrame.Angles(tilt, 0, 0)
	PartKit.Voxel(m, "Branch", V(w, len, w), bcf * CFrame.new(0, len / 2, 0), BARK)
	return CFrame.new((bcf * CFrame.new(0, len, 0)).Position) * cf.Rotation
end

function DecorModels.Oak(m, cf, s, seed, fruit)
	s = s or 1
	local rng = Random.new(seed or 7)
	local top = PartKit.StepTrunk(m, cf, 5.6 * s, 1 * s, 0.6 * s, 3, BARK, BARK_DARK, rng)
	for _ = 1, 2 do
		branch(m, cf, 4.2 * s, rng:NextNumber(0, math.pi * 2), math.rad(50), 2 * s, 0.4 * s)
	end
	local leaves = PartKit.BlockCanopy(m, top * CFrame.new(0, 1.5 * s, 0), V(2.4, 1.8, 2.4) * s, rng:NextInteger(6, 8), GREENS, rng, 2.2 * s, 3.2 * s, 1, cf.Y + 1)
	if fruit then
		for i, leaf in ipairs(leaves) do
			if i % 2 == 1 and i < #leaves then
				local under = leaf.CFrame * CFrame.new(leaf.Size.X * 0.25, -leaf.Size.Y / 2 - 0.25 * s, 0)
				PartKit.Voxel(m, "Fruit", V(0.5, 0.5, 0.5) * s, under, RGB(220, 50, 45))
			end
		end
	end
end

-- Árvore alta com 3 galhos abertos (2 blocos de folha na ponta de cada) e 2 no topo = 8 blocos
function DecorModels.BigTree(m, cf, s, seed)
	s = s or 1
	local rng = Random.new(seed or 9)
	local trunkH = 8 * s
	local top = PartKit.StepTrunk(m, cf, trunkH, 1.5 * s, 0.8 * s, 4, BARK, BARK_DARK, rng)
	local a0 = rng:NextNumber(0, math.pi * 2)
	for i = 1, 3 do
		local tip = branch(m, cf, trunkH * rng:NextNumber(0.55, 0.8), a0 + i / 3 * math.pi * 2 + rng:NextNumber(-0.3, 0.3), math.rad(rng:NextNumber(50, 64)), rng:NextNumber(5, 6.5) * s, 0.55 * s)
		PartKit.BlockCanopy(m, tip * CFrame.new(0, 0.9 * s, 0), V(1.4, 0.8, 1.4) * s, 2, GREENS, rng, 2.6 * s, 3.4 * s)
	end
	PartKit.BlockCanopy(m, top * CFrame.new(0, 1.6 * s, 0), V(1.2, 1.2, 1.2) * s, 2, GREENS, rng, 3.2 * s, 3.8 * s)
end

-- Árvore enorme (só no mapa): tronco grosso em 5 degraus, 3 galhos longos em alturas diferentes
-- com 2 blocos grandes de folha na ponta e copa de 2 blocos no topo (8 blocos de folha)
function DecorModels.HugeTree(m, cf, s, seed)
	s = s or 1
	local rng = Random.new(seed or 21)
	local trunkH = 13 * s
	local top = PartKit.StepTrunk(m, cf, trunkH, 2.6 * s, 1.3 * s, 5, BARK, BARK_DARK, rng)
	local a0 = rng:NextNumber(0, math.pi * 2)
	for i = 1, 3 do
		local y = trunkH * (0.45 + i * 0.13)
		local tip = branch(m, cf, y, a0 + i / 3 * math.pi * 2 + rng:NextNumber(-0.25, 0.25), math.rad(rng:NextNumber(52, 64)), rng:NextNumber(7, 9) * s, 0.8 * s)
		PartKit.BlockCanopy(m, tip * CFrame.new(0, 1.2 * s, 0), V(1.8, 1, 1.8) * s, 2, GREENS, rng, 4.2 * s, 5.4 * s)
	end
	PartKit.BlockCanopy(m, top * CFrame.new(0, 2 * s, 0), V(1.6, 1.4, 1.6) * s, 2, GREENS, rng, 5 * s, 6.2 * s)
end

-- Árvore do mapa em escala real (skill §5): altura total = height (20-28).
-- Copa contínua: 3 camadas empilhadas que se sobrepõem, cada uma com um bloco central grosso
-- (que encosta no de baixo) e blocos menores grudados nele para a silhueta irregular.
function DecorModels.MapTree(m, cf, height, seed, fruit, width)
	local rng = Random.new(seed or 1)
	local trunkH = height * rng:NextNumber(0.44, 0.5)
	local baseW = 2.4 + height * 0.03
	local canopyBottom = trunkH - 1.2
	local canopyH = height - canopyBottom
	-- tronco sobe até o meio da primeira camada (nunca fica copa solta sobre o vazio)
	PartKit.StepTrunk(m, cf, trunkH + canopyH * 0.18, baseW, baseW * 0.55, 4, BARK, BARK_DARK, rng)
	local nb = rng:NextInteger(2, 3)
	local a0 = rng:NextNumber(0, math.pi * 2)
	for i = 1, nb do
		branch(m, cf, trunkH * rng:NextNumber(0.7, 0.9), a0 + i / nb * math.pi * 2, math.rad(rng:NextNumber(40, 55)), rng:NextNumber(2.5, 3.5), 0.75)
	end
	width = width or math.clamp(height * 0.62, 12, 18)
	local tierH = canopyH / 3
	local leaves = {}
	local y = canopyBottom
	for i, f in ipairs({ 1, 0.74, 0.48 }) do
		local h = tierH * 1.2 -- 20% de sobreposição com a camada de cima
		local w = width * f
		local center = cf * CFrame.new(rng:NextNumber(-0.4, 0.4), y + h / 2, rng:NextNumber(-0.4, 0.4)) * CFrame.Angles(0, rng:NextNumber(0, math.pi / 2), 0)
		local core = PartKit.Voxel(m, "Leaves", V(w * 0.78, h, w * 0.78), center, PartKit.Vary(GREENS[rng:NextInteger(1, #GREENS)], rng, 10))
		table.insert(leaves, core)
		-- blocos menores grudados no núcleo (metade dentro, metade fora)
		local n = i == 3 and 2 or 4
		for k = 1, n do
			local ang = (k / n) * math.pi * 2 + rng:NextNumber(-0.4, 0.4)
			local sw = w * rng:NextNumber(0.34, 0.44)
			local sh = h * rng:NextNumber(0.6, 0.85)
			local off = w * 0.39 -- borda do núcleo: o bloco fica metade para dentro
			local p = PartKit.Voxel(m, "Leaves", V(sw, sh, sw), center * CFrame.new(math.cos(ang) * off, rng:NextNumber(-0.15, 0.15) * h, math.sin(ang) * off) * CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0), PartKit.Vary(GREENS[rng:NextInteger(1, #GREENS)], rng, 10))
			table.insert(leaves, p)
		end
		y += tierH
	end
	if fruit then
		for i = 2, #leaves, 2 do
			local leaf = leaves[i]
			PartKit.Voxel(m, "Fruit", V(0.7, 0.7, 0.7), leaf.CFrame * CFrame.new(0, -leaf.Size.Y / 2 - 0.3, leaf.Size.Z * 0.3), RGB(220, 50, 45))
		end
	end
end

function DecorModels.SmallTree(m, cf, s, seed)
	s = s or 1
	local rng = Random.new(seed or 13)
	local top = PartKit.StepTrunk(m, cf, 2.6 * s, 0.6 * s, 0.4 * s, 2, BARK, BARK_DARK, rng)
	PartKit.BlockCanopy(m, top * CFrame.new(0, 1 * s, 0), V(1.1, 1, 1.1) * s, 6, GREENS, rng, 1.3 * s, 1.9 * s, 1, cf.Y + 0.6)
end

-- Pinheiro: 7 camadas quadradas que diminuem até a ponta
function DecorModels.Pine(m, cf, s, seed)
	s = s or 1
	local rng = Random.new(seed or 3)
	PartKit.StepTrunk(m, cf, 2.8 * s, 0.9 * s, 0.6 * s, 2, BARK, BARK_DARK, rng)
	local y = 2.2 * s
	for i, sz in ipairs({ 4.8, 4.2, 3.6, 3, 2.4, 1.7, 1 }) do
		local h = 1.1 * s
		PartKit.Voxel(m, "Leaves", V(sz * s, h, sz * s), cf * CFrame.new(0, y + h / 2, 0) * CFrame.Angles(0, (i % 2) * math.pi / 4 + rng:NextNumber(-0.1, 0.1), 0), PartKit.Vary(PINES[rng:NextInteger(1, #PINES)], rng, 10))
		y += h * 0.85
	end
end

-- Acácia: tronco em degraus, dois galhos abertos e copa achatada de 7 blocos
function DecorModels.Acacia(m, cf, s, seed)
	s = s or 1
	local rng = Random.new(seed or 5)
	local trunk = RGB(140, 96, 58)
	PartKit.StepTrunk(m, cf, 4 * s, 0.8 * s, 0.6 * s, 2, trunk, RGB(118, 80, 48), rng)
	for _, side in ipairs({ -1, 1 }) do
		local bcf = cf * CFrame.new(0, 3.8 * s, 0) * CFrame.Angles(0, 0, side * math.rad(-38))
		PartKit.Voxel(m, "Branch", V(0.45 * s, 3 * s, 0.45 * s), bcf * CFrame.new(0, 1.5 * s, 0), trunk)
	end
	PartKit.BlockCanopy(m, cf * CFrame.new(0, 6.9 * s, 0), V(3.6, 0.6, 3) * s, 7, { RGB(118, 164, 58), RGB(136, 180, 68), RGB(104, 150, 52) }, rng, 2.6 * s, 3.6 * s, 0.45)
end

function DecorModels.Bush(m, cf, s, seed, berries)
	s = s or 1
	local rng = Random.new(seed or 11)
	local leaves = PartKit.BlockCanopy(m, cf * CFrame.new(0, 0.75 * s, 0), V(0.9, 0.5, 0.9) * s, 5, GREENS, rng, 1.2 * s, 1.8 * s, 1, cf.Y)
	if berries then
		for i = 1, 3 do
			local leaf = leaves[i]
			PartKit.Voxel(m, "Berry", V(0.3, 0.3, 0.3) * s, leaf.CFrame * CFrame.new(leaf.Size.X / 2, 0, 0), RGB(220, 40, 60))
		end
	end
end

-- Flor com 4 pétalas
function DecorModels.Flower(m, cf, color, s)
	s = s or 1
	part(m, { Name = "Stem", Size = V(0.22, 1.1, 0.22) * s, CFrame = cf * CFrame.new(0, 0.55 * s, 0), Color = RGB(70, 150, 60), TopSurface = Enum.SurfaceType.Smooth })
	part(m, { Name = "Leaf", Size = V(0.5, 0.12, 0.25) * s, CFrame = cf * CFrame.new(0.25 * s, 0.45 * s, 0) * CFrame.Angles(0, 0, math.rad(25)), Color = RGB(80, 165, 64), TopSurface = Enum.SurfaceType.Smooth })
	local head = cf * CFrame.new(0, 1.2 * s, 0) * CFrame.Angles(0, math.rad(20), 0)
	for k = 0, 3 do
		part(m, { Name = "Petal", Size = V(0.42, 0.2, 0.42) * s, CFrame = head * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(0, 0, 0.34 * s), Color = color, TopSurface = Enum.SurfaceType.Smooth })
	end
	local center = color == RGB(255, 200, 50) and RGB(150, 90, 40) or RGB(255, 215, 70)
	part(m, { Name = "Center", Size = V(0.34, 0.3, 0.34) * s, CFrame = head * CFrame.new(0, 0.06 * s, 0), Color = center, TopSurface = Enum.SurfaceType.Smooth })
end

-- Flor simples (3 peças) para espalhar no mapa
function DecorModels.SimpleFlower(m, cf, color)
	part(m, { Name = "Stem", Size = V(0.22, 1, 0.22), CFrame = cf * CFrame.new(0, 0.5, 0), Color = RGB(70, 150, 60), TopSurface = Enum.SurfaceType.Smooth })
	part(m, { Name = "Petals", Size = V(0.75, 0.3, 0.75), CFrame = cf * CFrame.new(0, 1.1, 0) * CFrame.Angles(0, math.pi / 4, 0), Color = color, TopSurface = Enum.SurfaceType.Smooth })
	part(m, { Name = "Center", Size = V(0.32, 0.2, 0.32), CFrame = cf * CFrame.new(0, 1.3, 0), Color = RGB(255, 215, 70), TopSurface = Enum.SurfaceType.Smooth })
end

-- Itens da loja ------------------------------------------------------------
local B = {}

B.PathSand = function(m, cf)
	part(m, { Size = V(4, PATH_TOP, 4), CFrame = cf * CFrame.new(0, PATH_TOP / 2, 0), Color = RGB(240, 214, 158), CanCollide = true })
end

B.PathStone = function(m, cf)
	for _, o in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		part(m, { Size = V(1.95, PATH_TOP, 1.95), CFrame = cf * CFrame.new(o[1], PATH_TOP / 2, o[2]), Color = (o[1] * o[2] > 0) and RGB(184, 186, 198) or RGB(154, 158, 172), CanCollide = true })
	end
end

B.Acacia = function(m, cf) DecorModels.Acacia(m, cf, 1.15, 5) end
B.Oak = function(m, cf) DecorModels.Oak(m, cf, 0.95, 7) end
B.Pine = function(m, cf) DecorModels.Pine(m, cf, 1.1, 3) end
B.Bush = function(m, cf) DecorModels.Bush(m, cf, 1, 11, true) end

B.TallGrass = function(m, cf)
	for i, o in ipairs({ V(-0.9, 0, -0.6), V(0.8, 0, -0.2), V(0, 0, 0.9) }) do
		for k = -1, 1 do
			local h = 1.6 - math.abs(k) * 0.4
			part(m, { Size = V(0.3, h, 0.3), CFrame = cf * CFrame.new(o) * CFrame.new(k * 0.3, h / 2, 0) * CFrame.Angles(0, i, math.rad(k * 12)), Color = i == 2 and RGB(176, 180, 64) or RGB(200, 192, 74), TopSurface = Enum.SurfaceType.Smooth })
		end
	end
end

B.Log = function(m, cf)
	local lcf = cf * CFrame.new(0, 0.55, 0) * CFrame.Angles(0, math.rad(25), 0)
	part(m, { Size = V(3.4, 1.1, 1.1), CFrame = lcf, Color = RGB(130, 86, 50) })
	for _, sx in ipairs({ -1, 1 }) do
		part(m, { Size = V(0.1, 0.8, 0.8), CFrame = lcf * CFrame.new(sx * 1.72, 0, 0), Color = RGB(214, 172, 112), TopSurface = Enum.SurfaceType.Smooth })
	end
	part(m, { Size = V(0.8, 0.3, 0.6), CFrame = lcf * CFrame.new(0.6, 0.65, 0), Color = RGB(80, 160, 64) })
end

B.IceBlock = function(m, cf)
	local ice = RGB(180, 225, 250)
	part(m, { Size = V(2.8, 1.8, 2.4), CFrame = cf * CFrame.new(0, 0.9, 0) * CFrame.Angles(0, 0.3, 0), Color = ice, Material = Enum.Material.Ice, Transparency = 0.1 })
	part(m, { Size = V(1.8, 1.3, 1.6), CFrame = cf * CFrame.new(0.2, 2.45, 0) * CFrame.Angles(0, -0.2, 0), Color = ice, Material = Enum.Material.Ice, Transparency = 0.1 })
end

B.SnowPile = function(m, cf)
	part(m, { Size = V(3.2, 0.8, 2.8), CFrame = cf * CFrame.new(0, 0.4, 0) * CFrame.Angles(0, 0.2, 0), Color = RGB(250, 252, 255) })
	part(m, { Size = V(2.2, 0.7, 2), CFrame = cf * CFrame.new(0.2, 1.15, 0.1) * CFrame.Angles(0, -0.3, 0), Color = RGB(240, 246, 255) })
	part(m, { Size = V(1.2, 0.6, 1.1), CFrame = cf * CFrame.new(-0.1, 1.8, 0) * CFrame.Angles(0, 0.5, 0), Color = RGB(250, 252, 255) })
end

B.Rock = function(m, cf)
	part(m, { Size = V(2.6, 1.7, 2.2), CFrame = cf * CFrame.new(0, 0.85, 0) * CFrame.Angles(0, 0.35, 0), Color = RGB(158, 152, 144) })
	part(m, { Size = V(1.4, 1.1, 1.4), CFrame = cf * CFrame.new(1.3, 0.55, 0.8) * CFrame.Angles(0, -0.4, 0), Color = RGB(136, 130, 124) })
	part(m, { Size = V(1.2, 0.35, 1), CFrame = cf * CFrame.new(-0.3, 1.87, -0.2) * CFrame.Angles(0, 0.6, 0), Color = RGB(108, 150, 70) })
end

-- Lago: fundo escuro, água com topo em 0.16 (sem Z-fighting com a grama) e borda de pedras variadas
B.Pond = function(m, cf)
	local rng = Random.new(41)
	PartKit.Cylinder(m, 0.04, 6.6, cf * CFrame.new(0, 0.03, 0), RGB(52, 96, 120), nil, "PondBed")
	local water = PartKit.Cylinder(m, 0.1, 6.6, cf * CFrame.new(0, WATER_TOP - 0.05, 0), RGB(80, 170, 235), nil, "Water")
	water.Transparency = 0.25
	water.Reflectance = 0.12
	for _, o in ipairs({ { 1.4, 1, 0.3 }, { -1.5, -0.8, 1.1 }, { 0.4, -1.8, 0.7 } }) do
		PartKit.Part(m, "Part", { Name = "LilyPad", Size = V(1.1, 0.04, 1.1), CFrame = cf * CFrame.new(o[1], WATER_TOP + 0.02, o[2]) * CFrame.Angles(0, o[3], 0), Color = RGB(90, 180, 70) })
	end
	PartKit.Voxel(m, "LilyFlower", V(0.4, 0.26, 0.4), cf * CFrame.new(1.4, WATER_TOP + 0.17, 1) * CFrame.Angles(0, 0.6, 0), RGB(255, 150, 200))
	PartKit.StoneBorder(m, cf, 3.55, 14, rng)
end

B.Ball = function(m, cf)
	local c = cf * CFrame.new(0, 0.835, 0) -- as faixas (1.66) encostam no chão sem afundar
	ball(m, c, 1.6, RGB(235, 70, 70))
	smooth(m, { Shape = Enum.PartType.Cylinder, Size = V(0.45, 1.65, 1.65), CFrame = c, Color = RGB(255, 255, 255) })
	smooth(m, { Shape = Enum.PartType.Cylinder, Size = V(0.45, 1.66, 1.66), CFrame = c * CFrame.Angles(0, math.pi / 2, 0), Color = RGB(70, 150, 230) })
end

B.Flowers = function(m, cf)
	local wood = RGB(150, 100, 60)
	part(m, { Size = V(3.4, 0.5, 3.4), CFrame = cf * CFrame.new(0, 0.25, 0), Color = RGB(104, 70, 46) })
	for _, sg in ipairs({ -1, 1 }) do
		part(m, { Size = V(3.8, 0.7, 0.3), CFrame = cf * CFrame.new(0, 0.35, sg * 1.75), Color = wood })
		part(m, { Size = V(0.3, 0.7, 3.2), CFrame = cf * CFrame.new(sg * 1.75, 0.35, 0), Color = wood })
	end
	local colors = DecorModels.FLOWER_COLORS
	for i, o in ipairs({ V(-0.9, 0, -0.9), V(0.9, 0, -0.9), V(0, 0, 0), V(-0.9, 0, 0.9), V(0.9, 0, 0.9) }) do
		DecorModels.Flower(m, cf * CFrame.new(o) * CFrame.new(0, 0.5, 0), colors[i], 1)
	end
end

B.Bench = function(m, cf)
	local wood = RGB(160, 104, 58)
	part(m, { Size = V(3.6, 0.35, 1.4), CFrame = cf * CFrame.new(0, 1.3, 0), Color = wood, CanCollide = true })
	part(m, { Size = V(3.6, 1.2, 0.3), CFrame = cf * CFrame.new(0, 2.1, 0.6), Color = wood })
	for _, x in ipairs({ -1.4, 1.4 }) do
		part(m, { Size = V(0.35, 1.2, 1.2), CFrame = cf * CFrame.new(x, 0.6, 0), Color = RGB(60, 60, 70) })
	end
end

-- Poste de 13 studs (skill zoo-art-direction §5: 2x+ a altura do avatar)
function DecorModels.Lamp(m, cf)
	local dark, trim = RGB(40, 56, 52), RGB(70, 92, 86)
	part(m, { Name = "LampBase", Size = V(1.8, 0.6, 1.8), CFrame = cf * CFrame.new(0, 0.3, 0), Color = dark })
	part(m, { Size = V(1.3, 0.6, 1.3), CFrame = cf * CFrame.new(0, 0.9, 0), Color = trim })
	part(m, { Size = V(0.6, 9.6, 0.6), CFrame = cf * CFrame.new(0, 1.2 + 4.8, 0), Color = dark })
	part(m, { Size = V(0.9, 0.35, 0.9), CFrame = cf * CFrame.new(0, 5.4, 0), Color = trim })
	part(m, { Size = V(1.5, 0.3, 1.5), CFrame = cf * CFrame.new(0, 10.95, 0), Color = dark })
	local glass = part(m, { Name = "LampGlass", Size = V(1.2, 1.4, 1.2), CFrame = cf * CFrame.new(0, 11.8, 0), Color = RGB(255, 226, 150), Material = Enum.Material.Neon, Transparency = 0.15 })
	for _, o in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
		part(m, { Size = V(0.2, 1.3, 0.2), CFrame = cf * CFrame.new(o[1] * 0.72, 11.8, o[2] * 0.72), Color = dark, TopSurface = Enum.SurfaceType.Smooth })
	end
	part(m, { Size = V(1.8, 0.35, 1.8), CFrame = cf * CFrame.new(0, 12.68, 0), Color = dark })
	part(m, { Size = V(0.8, 0.32, 0.8), CFrame = cf * CFrame.new(0, 13.0, 0), Color = dark })
	local light = Instance.new("PointLight")
	light.Range = 20; light.Brightness = 0.9; light.Color = RGB(255, 214, 150)
	light.Parent = glass
end
B.Lamp = DecorModels.Lamp

B.Balloons = function(m, cf)
	part(m, { Size = V(2.6, 1.4, 1.6), CFrame = cf * CFrame.new(0, 1.1, 0), Color = RGB(230, 70, 70) })
	part(m, { Size = V(2.7, 0.3, 1.7), CFrame = cf * CFrame.new(0, 1.9, 0), Color = RGB(255, 255, 255) })
	for _, x in ipairs({ -1, 1 }) do
		smooth(m, { Shape = Enum.PartType.Cylinder, Size = V(0.3, 0.8, 0.8), CFrame = cf * CFrame.new(x, 0.4, 0.85), Color = RGB(50, 50, 60) })
	end
	local colors = { RGB(255, 90, 90), RGB(255, 210, 60), RGB(90, 170, 255), RGB(140, 220, 90) }
	for i, o in ipairs({ V(-0.8, 0, -0.2), V(0.2, 0, 0.3), V(0.9, 0, -0.3), V(-0.1, 0, -0.5) }) do
		local h = 4.5 + (i % 2) * 0.8
		smooth(m, { Size = V(0.06, h - 2, 0.06), CFrame = cf * CFrame.new(o) * CFrame.new(0, 2 + (h - 2) / 2, 0), Color = RGB(240, 240, 240) })
		ball(m, cf * CFrame.new(o) * CFrame.new(0, h + 0.6, 0), 1.3, colors[i])
	end
end

B.Fountain = function(m, cf)
	local stone = RGB(200, 196, 190)
	smooth(m, { Shape = Enum.PartType.Cylinder, Size = V(0.9, 7.6, 7.6), CFrame = cf * CFrame.new(0, 0.45, 0) * UPRIGHT, Color = stone, CanCollide = true })
	smooth(m, { Shape = Enum.PartType.Cylinder, Size = V(0.92, 6.6, 6.6), CFrame = cf * CFrame.new(0, 0.5, 0) * UPRIGHT, Color = RGB(80, 170, 235), Transparency = 0.1, Reflectance = 0.15 })
	part(m, { Size = V(1, 2.4, 1), CFrame = cf * CFrame.new(0, 1.8, 0), Color = stone })
	smooth(m, { Shape = Enum.PartType.Cylinder, Size = V(0.5, 3, 3), CFrame = cf * CFrame.new(0, 3.1, 0) * UPRIGHT, Color = stone })
	local spout = part(m, { Size = V(0.8, 0.8, 0.8), CFrame = cf * CFrame.new(0, 3.75, 0) * CFrame.Angles(0, math.pi / 4, 0), Color = RGB(150, 210, 245), Transparency = 0.2, TopSurface = Enum.SurfaceType.Smooth })
	local water = Instance.new("ParticleEmitter")
	water.Color = ColorSequence.new(RGB(170, 225, 255))
	water.Size = NumberSequence.new(0.35, 0.1)
	water.Transparency = NumberSequence.new(0.2, 1)
	water.Lifetime = NumberRange.new(0.8, 1.1)
	water.Rate = 30
	water.Speed = NumberRange.new(6, 8)
	water.SpreadAngle = Vector2.new(18, 18)
	water.Acceleration = V(0, -18, 0)
	water.EmissionDirection = Enum.NormalId.Top
	water.Parent = spout
end

-- Construções e mobiliário da loja Zoo Decor & Builds -----------------------------------
-- Tudo em blocos; peças estruturais levam o atributo Solid (o servidor liga a colisão).
-- Cada modelo cabe no seu quadrado (tamanho x 4 studs) com folga de 0.2 de cada lado.
local FLOWER_COLORS = DecorModels.FLOWER_COLORS
local SMOOTH = Enum.SurfaceType.Smooth
local CREAM, WOOD, WOOD_D = RGB(250, 244, 228), RGB(150, 100, 58), RGB(96, 62, 36)
local STONE, STONE_D, STONE_L = RGB(182, 170, 146), RGB(150, 138, 118), RGB(214, 204, 182)
local function solid(m, props)
	local p = part(m, props)
	p:SetAttribute("Solid", true)
	return p
end
local function flat(m, props)
	props.TopSurface = SMOOTH
	return part(m, props)
end
local function signBoard(m, cf, w, h, text, board, ink)
	-- placa embutida: 4 réguas de moldura e painel recuado (texto em SurfaceGui virado para -Z de cf)
	for _, b in ipairs({ { 0, h / 2 + 0.15, w + 0.6, 0.3 }, { 0, -h / 2 - 0.15, w + 0.6, 0.3 }, { -w / 2 - 0.15, 0, 0.3, h }, { w / 2 + 0.15, 0, 0.3, h } }) do
		part(m, { Name = "SignFrame", Size = V(b[3], b[4], 0.4), CFrame = cf * CFrame.new(b[1], b[2], -0.2), Color = WOOD_D })
	end
	local p = flat(m, { Name = "SignBoard", Size = V(w, h, 0.15), CFrame = cf * CFrame.new(0, 0, -0.075), Color = board })
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 50
	sg.LightInfluence = 0.5
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Font = Enum.Font.FredokaOne
	t.TextScaled = true; t.Text = text; t.TextColor3 = ink or RGB(255, 255, 255); t.Parent = sg
	local pad = Instance.new("UIPadding", t)
	pad.PaddingLeft = UDim.new(0.06, 0); pad.PaddingRight = UDim.new(0.06, 0); pad.PaddingTop = UDim.new(0.1, 0); pad.PaddingBottom = UDim.new(0.1, 0)
	sg.Parent = p
end
local function steppedRoof(m, cf, y, sizes, h, colors)
	for i, sz in ipairs(sizes) do
		solid(m, { Name = "Roof", Size = V(sz[1], h, sz[2]), CFrame = cf * CFrame.new(0, y + h / 2, 0), Color = colors[(i - 1) % #colors + 1] })
		y += h
	end
	return y
end

-- Loja de Souvenirs (4x4): porta de 9, vitrines com moldura, placa embutida, presente no telhado
B.GiftShop = function(m, cf)
	local PINK, PINK_D = RGB(236, 96, 140), RGB(150, 40, 80)
	solid(m, { Name = "Base", Size = V(15, 0.6, 15), CFrame = cf * CFrame.new(0, 0.3, 0), Color = STONE_D })
	local F = 0.6
	local body = cf * CFrame.new(0, 0, 0.6)
	for _, sx in ipairs({ -1, 1 }) do
		solid(m, { Name = "Wall", Size = V(4, 11, 0.8), CFrame = body * CFrame.new(sx * 4.5, F + 5.5, -5), Color = CREAM })
		solid(m, { Name = "Wall", Size = V(0.8, 11, 10.2), CFrame = body * CFrame.new(sx * 6.1, F + 5.5, 0.5), Color = CREAM })
		-- vitrine
		flat(m, { Name = "Glass", Size = V(2.4, 3, 0.1), CFrame = body * CFrame.new(sx * 4.5, F + 4.5, -5.45), Color = RGB(150, 205, 240), Transparency = 0.15 })
		for _, b in ipairs({ { 0, 1.65, 3.2, 0.3 }, { 0, -1.65, 3.2, 0.3 }, { -1.35, 0, 0.3, 3 }, { 1.35, 0, 0.3, 3 } }) do
			part(m, { Name = "WindowFrame", Size = V(b[3], b[4], 0.4), CFrame = body * CFrame.new(sx * 4.5 + b[1], F + 4.5 + b[2], -5.6), Color = PINK_D })
		end
		part(m, { Name = "Planter", Size = V(2.8, 0.8, 1.1), CFrame = body * CFrame.new(sx * 4.5, F + 0.4, -6.35), Color = WOOD })
		for k = -1, 1 do
			flat(m, { Name = "Flower", Size = V(0.6, 0.5, 0.6), CFrame = body * CFrame.new(sx * 4.5 + k * 0.85, F + 1.05, -6.35), Color = FLOWER_COLORS[(k + 2) % #FLOWER_COLORS + 1] })
		end
	end
	solid(m, { Name = "Wall", Size = V(13, 11, 0.8), CFrame = body * CFrame.new(0, F + 5.5, 5.6), Color = CREAM })
	solid(m, { Name = "Lintel", Size = V(5, 2, 0.8), CFrame = body * CFrame.new(0, F + 10, -5), Color = CREAM })
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -5, 6 }) do
			solid(m, { Name = "Pillar", Size = V(1.4, 11.4, 1.4), CFrame = body * CFrame.new(sx * 6.5, F + 5.7, sz), Color = PINK })
		end
	end
	-- interior: balcão e prateleira com caixinhas coloridas
	part(m, { Name = "Counter", Size = V(6, 2.6, 1.6), CFrame = body * CFrame.new(0, F + 1.3, 2.6), Color = WOOD })
	part(m, { Name = "Shelf", Size = V(8, 0.4, 1), CFrame = body * CFrame.new(0, F + 4, 4.7), Color = WOOD_D })
	for k = -3, 3 do
		part(m, { Name = "Box", Size = V(0.9, 0.9, 0.7), CFrame = body * CFrame.new(k * 1.1, F + 4.65, 4.7), Color = FLOWER_COLORS[(k + 3) % #FLOWER_COLORS + 1] })
	end
	signBoard(m, body * CFrame.new(0, F + 10.05, -5.4), 4.4, 1.3, "GIFTS", RGB(255, 220, 90), PINK_D)
	local top = steppedRoof(m, body, F + 11, { { 15, 13 }, { 12, 10 }, { 9, 7 } }, 0.8, { PINK, PINK_D })
	part(m, { Name = "GiftBox", Size = V(2.4, 2.2, 2.4), CFrame = body * CFrame.new(0, top + 1.1, 0), Color = RGB(80, 170, 240) })
	flat(m, { Name = "Ribbon", Size = V(2.5, 2.3, 0.5), CFrame = body * CFrame.new(0, top + 1.1, 0), Color = RGB(255, 220, 90) })
	part(m, { Name = "Bow", Size = V(1.4, 0.6, 0.6), CFrame = body * CFrame.new(0, top + 2.5, 0), Color = RGB(255, 220, 90) })
end

-- Barraca de Lanches (3x3): balcão aberto, toldo listrado, placa e sorvete gigante no teto
B.SnackStand = function(m, cf)
	local RED = RGB(226, 70, 60)
	solid(m, { Name = "Base", Size = V(11, 0.5, 11), CFrame = cf * CFrame.new(0, 0.25, 0), Color = STONE })
	local F = 0.5
	for _, sx in ipairs({ -1, 1 }) do
		solid(m, { Name = "Wall", Size = V(0.6, 8, 7), CFrame = cf * CFrame.new(sx * 4.3, F + 4, 0.6), Color = CREAM })
	end
	solid(m, { Name = "Wall", Size = V(9.2, 8, 0.6), CFrame = cf * CFrame.new(0, F + 4, 3.8), Color = CREAM })
	solid(m, { Name = "Counter", Size = V(8, 3.2, 1.2), CFrame = cf * CFrame.new(0, F + 1.6, -2.4), Color = RED })
	part(m, { Name = "CounterTop", Size = V(8.6, 0.3, 1.8), CFrame = cf * CFrame.new(0, F + 3.35, -2.5), Color = WOOD_D })
	for k = -1, 1 do
		part(m, { Name = "Snack", Size = V(0.8, 0.8, 0.8), CFrame = cf * CFrame.new(k * 2, F + 3.9, -2.5), Color = ({ RGB(255, 200, 60), RGB(240, 120, 60), RGB(250, 250, 250) })[k + 2] })
	end
	for i = 0, 5 do
		flat(m, { Name = "Awning", Size = V(1.6, 0.4, 2.8), CFrame = cf * CFrame.new(-4 + i * 1.6, F + 7.4, -3.7), Color = i % 2 == 0 and RED or RGB(250, 250, 250) })
	end
	local top = steppedRoof(m, cf * CFrame.new(0, 0, 0.6), F + 8, { { 10.2, 8.6 }, { 7.6, 6 } }, 0.6, { RED, RGB(250, 250, 250) })
	signBoard(m, cf * CFrame.new(0, top + 1, -1.2), 5.6, 1.4, "SNACKS", RGB(255, 220, 90), RGB(150, 40, 30))
	part(m, { Name = "SignPost", Size = V(0.4, 0.3, 0.4), CFrame = cf * CFrame.new(-2, top + 0.15, -1.0), Color = WOOD_D })
	part(m, { Name = "SignPost", Size = V(0.4, 0.3, 0.4), CFrame = cf * CFrame.new(2, top + 0.15, -1.0), Color = WOOD_D })
	-- sorvete de blocos (casquinha em degraus + 2 bolas)
	local y = top
	for i, w in ipairs({ 0.8, 1.3, 1.8 }) do
		part(m, { Name = "Cone", Size = V(w, 0.9, w), CFrame = cf * CFrame.new(2.4, y + 0.45, 1.6), Color = RGB(222, 160, 80) })
		y += 0.9
	end
	part(m, { Name = "Scoop", Size = V(2.2, 1.4, 2.2), CFrame = cf * CFrame.new(2.4, y + 0.7, 1.6), Color = RGB(250, 160, 200) })
	part(m, { Name = "Scoop", Size = V(1.6, 1.1, 1.6), CFrame = cf * CFrame.new(2.4, y + 1.95, 1.6), Color = RGB(250, 240, 220) })
end

-- Torre de Observação (3x3): 4 pernas, travessas, escada, plataforma com guarda-corpo e telhado
B.Watchtower = function(m, cf)
	solid(m, { Name = "Base", Size = V(11, 0.4, 11), CFrame = cf * CFrame.new(0, 0.2, 0), Color = STONE_D })
	local P = 14
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			solid(m, { Name = "Leg", Size = V(1, P, 1), CFrame = cf * CFrame.new(sx * 4, 0.4 + P / 2, sz * 4), Color = WOOD })
		end
	end
	for _, y in ipairs({ 4.5, 9.5 }) do
		for _, sz in ipairs({ -1, 1 }) do
			part(m, { Name = "Brace", Size = V(7, 0.6, 0.6), CFrame = cf * CFrame.new(0, y, sz * 4), Color = WOOD_D })
			part(m, { Name = "Brace", Size = V(0.6, 0.6, 7), CFrame = cf * CFrame.new(sz * 4, y + 0.6, 0), Color = WOOD_D })
		end
	end
	-- escada na frente (-Z)
	for _, sx in ipairs({ -1, 1 }) do
		part(m, { Name = "LadderRail", Size = V(0.3, P, 0.3), CFrame = cf * CFrame.new(sx * 0.9, 0.4 + P / 2, -4.9), Color = WOOD_D })
	end
	for y = 1.2, P, 1.2 do
		flat(m, { Name = "Rung", Size = V(1.5, 0.2, 0.2), CFrame = cf * CFrame.new(0, y, -4.9), Color = WOOD })
	end
	local py = 0.4 + P
	solid(m, { Name = "Platform", Size = V(11, 0.6, 11), CFrame = cf * CFrame.new(0, py + 0.3, 0), Color = WOOD })
	for _, sx in ipairs({ -1, 1 }) do
		part(m, { Name = "Rail", Size = V(10.6, 0.3, 0.3), CFrame = cf * CFrame.new(0, py + 1.7, sx * 5.1), Color = WOOD_D })
		part(m, { Name = "Rail", Size = V(0.3, 0.3, 10.6), CFrame = cf * CFrame.new(sx * 5.1, py + 1.7, 0), Color = WOOD_D })
		for _, sz in ipairs({ -1, 1 }) do
			solid(m, { Name = "RoofPost", Size = V(0.7, 4.2, 0.7), CFrame = cf * CFrame.new(sx * 5, py + 0.6 + 2.1, sz * 5), Color = WOOD })
		end
	end
	local top = steppedRoof(m, cf, py + 4.8, { { 11.6, 11.6 }, { 9, 9 }, { 6.4, 6.4 }, { 3.8, 3.8 } }, 0.7, { RGB(70, 150, 70), RGB(50, 120, 56) })
	part(m, { Name = "FlagPole", Size = V(0.25, 2.4, 0.25), CFrame = cf * CFrame.new(0, top + 1.2, 0), Color = RGB(60, 60, 70), Material = Enum.Material.SmoothPlastic, TopSurface = SMOOTH })
	flat(m, { Name = "Flag", Size = V(1.6, 0.9, 0.1), CFrame = cf * CFrame.new(0.85, top + 1.9, 0), Color = RGB(255, 200, 50) })
end

-- Coreto do parque (4x4): 8 colunas, vão livre de 10, telhado em degraus vermelho e branco
B.ParkGazebo = function(m, cf)
	solid(m, { Name = "Base", Size = V(15, 0.6, 15), CFrame = cf * CFrame.new(0, 0.3, 0), Color = STONE_D })
	solid(m, { Name = "Floor", Size = V(13.6, 0.5, 13.6), CFrame = cf * CFrame.new(0, 0.85, 0), Color = RGB(176, 120, 72) })
	local F = 1.1
	for _, cx in ipairs({ -1, 0, 1 }) do
		for _, cz in ipairs({ -1, 0, 1 }) do
			if not (cx == 0 and cz == 0) then
				solid(m, { Name = "Column", Size = V(1, 10, 1), CFrame = cf * CFrame.new(cx * 6, F + 5, cz * 6), Color = RGB(250, 248, 240) })
			end
		end
	end
	for _, sz in ipairs({ -1, 1 }) do
		part(m, { Name = "Beam", Size = V(13.2, 0.7, 0.7), CFrame = cf * CFrame.new(0, F + 10.35, sz * 6), Color = WOOD })
		part(m, { Name = "Beam", Size = V(0.7, 0.7, 11.8), CFrame = cf * CFrame.new(sz * 6, F + 10.35, 0), Color = WOOD })
	end
	local top = steppedRoof(m, cf, F + 10.7, { { 15.6, 15.6 }, { 12.8, 12.8 }, { 10, 10 }, { 7.2, 7.2 }, { 4.4, 4.4 } }, 0.7, { RGB(214, 64, 56), RGB(250, 248, 240) })
	part(m, { Name = "Finial", Size = V(1.2, 1.2, 1.2), CFrame = cf * CFrame.new(0, top + 0.6, 0) * CFrame.Angles(0, math.rad(45), 0), Color = RGB(255, 200, 60), Material = Enum.Material.Neon, TopSurface = SMOOTH })
end

-- Portais de bioma (3x3): dois pilares e uma viga, com o enfeite e a placa de cada bioma
local function archway(m, cf, biome)
	local style = {
		Savanna = { beam = RGB(214, 160, 70), pillar = RGB(196, 136, 78), text = "SAVANNA", board = RGB(255, 210, 90), ink = RGB(120, 70, 20) },
		Forest = { beam = RGB(120, 80, 48), pillar = RGB(96, 62, 36), text = "FOREST", board = RGB(90, 170, 80), ink = RGB(250, 250, 240) },
		Polar = { beam = RGB(170, 215, 245), pillar = RGB(120, 175, 225), text = "POLAR", board = RGB(240, 248, 255), ink = RGB(40, 90, 150) },
	}
	local st = style[biome]
	for _, sx in ipairs({ -1, 1 }) do
		solid(m, { Name = "PillarBase", Size = V(3.2, 1, 3.2), CFrame = cf * CFrame.new(sx * 4.3, 0.5, 0), Color = STONE_D })
		solid(m, { Name = "Pillar", Size = V(2.4, 13, 2.4), CFrame = cf * CFrame.new(sx * 4.3, 1 + 6.5, 0), Color = st.pillar })
	end
	solid(m, { Name = "Beam", Size = V(11.4, 2, 3), CFrame = cf * CFrame.new(0, 15, 0), Color = st.beam })
	signBoard(m, cf * CFrame.new(0, 15, -1.5), 6, 1.3, st.text, st.board, st.ink)
	if biome == "Savanna" then
		for i, w in ipairs({ 9, 6 }) do
			part(m, { Name = "Leaves", Size = V(w, 0.8, 3.4 - i * 0.6), CFrame = cf * CFrame.new(0, 16 + (i - 0.5) * 0.8, 0), Color = i == 1 and RGB(118, 164, 58) or RGB(136, 180, 68) })
		end
	elseif biome == "Forest" then
		for i, o in ipairs({ { -3.5, 1.4 }, { 0, 2 }, { 3.5, 1.4 } }) do
			part(m, { Name = "Leaves", Size = V(3.4, o[2], 3.2), CFrame = cf * CFrame.new(o[1], 16 + o[2] / 2, 0) * CFrame.Angles(0, i * 0.3, 0), Color = ({ RGB(62, 142, 54), RGB(78, 160, 62), RGB(54, 128, 50) })[i] })
		end
		for _, sx in ipairs({ -1, 1 }) do
			flat(m, { Name = "Vine", Size = V(0.4, 4, 0.2), CFrame = cf * CFrame.new(sx * 4.3, 11, -1.3), Color = RGB(70, 150, 58) })
		end
	else
		part(m, { Name = "Snow", Size = V(11.8, 0.7, 3.4), CFrame = cf * CFrame.new(0, 16.35, 0), Color = RGB(250, 252, 255) })
		for k = -1, 1 do
			flat(m, { Name = "Icicle", Size = V(0.5, 1.2 - math.abs(k) * 0.2, 0.5), CFrame = cf * CFrame.new(k * 2, 14 - (0.6 - math.abs(k) * 0.1), -1.2), Color = RGB(200, 235, 255), Transparency = 0.1 })
		end
	end
end
B.ArchSavanna = function(m, cf) archway(m, cf, "Savanna") end
B.ArchForest = function(m, cf) archway(m, cf, "Forest") end
B.ArchPolar = function(m, cf) archway(m, cf, "Polar") end

-- Banco do parque (2x2): 7 de largura, assento a 1.8
B.ParkBench = function(m, cf)
	solid(m, { Name = "Seat", Size = V(7, 0.4, 1.8), CFrame = cf * CFrame.new(0, 1.6, -0.3), Color = RGB(150, 100, 60) })
	part(m, { Name = "Back", Size = V(7, 1.4, 0.3), CFrame = cf * CFrame.new(0, 2.65, 0.5), Color = RGB(150, 100, 60) })
	part(m, { Name = "BackRail", Size = V(7.2, 0.3, 0.45), CFrame = cf * CFrame.new(0, 3.5, 0.5), Color = RGB(120, 78, 44) })
	for _, x in ipairs({ -3, 0, 3 }) do
		flat(m, { Name = "Leg", Size = V(0.4, 1.4, 1.5), CFrame = cf * CFrame.new(x, 0.7, -0.3), Color = RGB(60, 60, 70) })
	end
	for _, x in ipairs({ -3.65, 3.65 }) do
		part(m, { Name = "Armrest", Size = V(0.3, 0.7, 1.8), CFrame = cf * CFrame.new(x, 2.15, -0.3), Color = RGB(60, 60, 70) })
	end
end

-- Lixeira com patinha (1x1)
B.TrashBin = function(m, cf)
	local GREEN, GREEN_D = RGB(70, 160, 80), RGB(40, 100, 50)
	solid(m, { Name = "Bin", Size = V(1.8, 2.6, 1.8), CFrame = cf * CFrame.new(0, 1.3, 0), Color = GREEN })
	part(m, { Name = "Lid", Size = V(2.1, 0.3, 2.1), CFrame = cf * CFrame.new(0, 2.75, 0), Color = GREEN_D })
	part(m, { Name = "Handle", Size = V(0.8, 0.3, 0.3), CFrame = cf * CFrame.new(0, 3.05, 0), Color = GREEN_D })
	flat(m, { Name = "Paw", Size = V(0.6, 0.5, 0.05), CFrame = cf * CFrame.new(0, 1.2, -0.925), Color = RGB(250, 250, 240) })
	for _, o in ipairs({ { -0.38, 0.55 }, { -0.13, 0.7 }, { 0.13, 0.7 }, { 0.38, 0.55 } }) do
		flat(m, { Name = "Paw", Size = V(0.18, 0.18, 0.05), CFrame = cf * CFrame.new(o[1], 1.2 + o[2] - 0.1, -0.925), Color = RGB(250, 250, 240) })
	end
end

-- Fonte grande (3x3): bacia, coluna, bacia do meio e de cima; água 0.16 acima de cada fundo
B.GrandFountain = function(m, cf)
	local WATER = RGB(80, 170, 235)
	solid(m, { Name = "Base", Size = V(11.6, 0.4, 11.6), CFrame = cf * CFrame.new(0, 0.2, 0), Color = STONE_D })
	local b0 = 0.4
	for _, sg in ipairs({ -1, 1 }) do
		solid(m, { Name = "BasinWall", Size = V(11, 1.2, 0.8), CFrame = cf * CFrame.new(0, b0 + 0.6, sg * 5.1), Color = STONE_L })
		solid(m, { Name = "BasinWall", Size = V(0.8, 1.2, 9.4), CFrame = cf * CFrame.new(sg * 5.1, b0 + 0.6, 0), Color = STONE_L })
	end
	flat(m, { Name = "BasinBed", Size = V(9.4, 0.3, 9.4), CFrame = cf * CFrame.new(0, b0 + 0.15, 0), Color = RGB(52, 96, 120) })
	local bed = b0 + 0.3
	flat(m, { Name = "Water", Size = V(9.4, 0.1, 9.4), CFrame = cf * CFrame.new(0, bed + 0.16 - 0.05, 0), Color = WATER, Transparency = 0.25, Reflectance = 0.1, Material = Enum.Material.SmoothPlastic })
	part(m, { Name = "Pillar", Size = V(1.8, 3, 1.8), CFrame = cf * CFrame.new(0, bed + 1.5, 0), Color = STONE })
	local mid = bed + 3
	part(m, { Name = "MidBowl", Size = V(5, 0.5, 5), CFrame = cf * CFrame.new(0, mid + 0.25, 0), Color = STONE_L })
	for _, sg in ipairs({ -1, 1 }) do
		part(m, { Name = "MidRim", Size = V(5, 0.5, 0.4), CFrame = cf * CFrame.new(0, mid + 0.75, sg * 2.3), Color = STONE_L })
		part(m, { Name = "MidRim", Size = V(0.4, 0.5, 4.2), CFrame = cf * CFrame.new(sg * 2.3, mid + 0.75, 0), Color = STONE_L })
	end
	flat(m, { Name = "MidWater", Size = V(4.2, 0.1, 4.2), CFrame = cf * CFrame.new(0, mid + 0.5 + 0.16 - 0.05, 0), Color = WATER, Transparency = 0.25, Material = Enum.Material.SmoothPlastic })
	part(m, { Name = "UpperPillar", Size = V(1, 2, 1), CFrame = cf * CFrame.new(0, mid + 0.5 + 1, 0), Color = STONE })
	local up = mid + 2.5
	part(m, { Name = "UpperBowl", Size = V(2.6, 0.4, 2.6), CFrame = cf * CFrame.new(0, up + 0.2, 0), Color = STONE_L })
	local spout = flat(m, { Name = "Spout", Size = V(0.6, 0.6, 0.6), CFrame = cf * CFrame.new(0, up + 0.7, 0), Color = RGB(150, 215, 250), Material = Enum.Material.Neon, Transparency = 0.3 })
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(RGB(180, 228, 255)); e.Size = NumberSequence.new(0.4, 0.1); e.Transparency = NumberSequence.new(0.2, 1)
	e.Lifetime = NumberRange.new(0.8, 1.1); e.Rate = 30; e.Speed = NumberRange.new(6, 8); e.SpreadAngle = Vector2.new(18, 18)
	e.Acceleration = V(0, -18, 0); e.EmissionDirection = Enum.NormalId.Top; e.Parent = spout
end

-- Estátuas (2x2): pedestal em degraus e um animal voxel dourado ou de pedra
local function statue(m, cf, species, golden)
	solid(m, { Name = "Pedestal", Size = V(6.4, 1, 6.4), CFrame = cf * CFrame.new(0, 0.5, 0), Color = STONE_D })
	solid(m, { Name = "Pedestal", Size = V(5.4, 1.4, 5.4), CFrame = cf * CFrame.new(0, 1.7, 0), Color = STONE })
	part(m, { Name = "Pedestal", Size = V(5.8, 0.4, 5.8), CFrame = cf * CFrame.new(0, 2.6, 0), Color = STONE_L })
	local Builders = require(script.Parent:WaitForChild("Builders"))
	local a = Builders.Animal(species, "Common", golden and "Golden" or "Normal")
	for _, d in ipairs(a:GetDescendants()) do
		if d:IsA("WeldConstraint") or d:IsA("Weld") or d:IsA("Highlight") or d:IsA("ParticleEmitter") or d:IsA("Light") then d:Destroy() end
	end
	local _, size = a:GetBoundingBox()
	a:ScaleTo(math.min(5.6 / math.max(size.X, size.Z), 6.5 / size.Y))
	for _, p in ipairs(a:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true; p.CanCollide = false; p.CanQuery = false
			if not golden and p.Transparency < 1 then
				local c = p.Color
				local lum = 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
				p.Color = RGB(110, 108, 104):Lerp(RGB(214, 210, 202), math.clamp(lum * 1.1, 0, 1))
				p.Reflectance = 0
			end
		end
	end
	a.Name = "StatueAnimal"
	a:PivotTo(cf * CFrame.new(0, 2.8, 0))
	a.Parent = m
end
B.GoldenStatue = function(m, cf) statue(m, cf, "Lion", true) end
B.StoneStatue = function(m, cf) statue(m, cf, "PolarBear", false) end

function DecorModels.Build(itemId, cf)
	local m = Instance.new("Model")
	m.Name = itemId
	local builder = B[itemId]
	if builder then builder(m, cf) end
	m.WorldPivot = cf
	return m
end

return DecorModels

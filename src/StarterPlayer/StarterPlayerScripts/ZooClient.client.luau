-- Interface do zoológico (estilo blocos/studs) e ferramentas de construção.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local StarterGui = game:GetService("StarterGui")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local Zoo = ReplicatedStorage:WaitForChild("Zoo")
local Config = require(Zoo:WaitForChild("Config"))
local DecorModels = require(Zoo:WaitForChild("DecorModels"))
local Builders = require(Zoo:WaitForChild("Builders"))
local SoundManager = require(Zoo:WaitForChild("SoundManager"))
SoundManager.Init()
local audioUI = {} -- preenchido no fim do script (menu Ajustes)
local Localization = require(Zoo:WaitForChild("Localization"))
local tr = Localization.Get
local gfx = { low = false } -- modo gráfico leve (CLAUDE.md, regra 8)
local Remotes = Zoo:WaitForChild("Remotes")
local Request = Remotes:WaitForChild("Request")
local StateEvent = Remotes:WaitForChild("State")
local Notify = Remotes:WaitForChild("Notify")
local camera = workspace.CurrentCamera

pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
player.CameraMaxZoomDistance = 160

local RGB = Color3.fromRGB
local C = {
	white = RGB(255, 255, 255),
	ink = RGB(36, 26, 20),
	cream = RGB(255, 247, 228),
	creamDark = RGB(244, 230, 200),
	creamEdge = RGB(214, 190, 150),
	muted = RGB(120, 100, 80),
	green = RGB(96, 196, 70), greenDark = RGB(40, 110, 36),
	blue = RGB(64, 150, 240), blueDark = RGB(22, 70, 150),
	red = RGB(232, 72, 60), redDark = RGB(130, 28, 24),
	yellow = RGB(255, 198, 48), yellowDark = RGB(160, 100, 16),
	brown = RGB(156, 102, 60), brownDark = RGB(78, 48, 26),
	grass = RGB(84, 184, 64),
	orange = RGB(250, 150, 50), orangeDark = RGB(150, 70, 20),
	gray = RGB(160, 160, 168), grayDark = RGB(80, 80, 90),
	money = RGB(126, 236, 90),
	slot = RGB(34, 34, 42),
}
local FONT = Enum.Font.FredokaOne
local BODY = Enum.Font.GothamBold
local ITALIC = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)

local state = nil

-- Helpers -------------------------------------------------------------------
local function new(class, props)
	local inst = Instance.new(class)
	local parent = props and props.Parent
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then inst[k] = v end
	end
	if parent then inst.Parent = parent end
	return inst
end
local function corner(p, r)
	return new("UICorner", { CornerRadius = UDim.new(0, r or 12), Parent = p })
end
local function stroke(p, color, thick, border)
	return new("UIStroke", {
		Color = color, Thickness = thick or 2, LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = border and Enum.ApplyStrokeMode.Border or Enum.ApplyStrokeMode.Contextual, Parent = p,
	})
end
local function padding(p, all)
	return new("UIPadding", { PaddingTop = UDim.new(0, all), PaddingBottom = UDim.new(0, all), PaddingLeft = UDim.new(0, all), PaddingRight = UDim.new(0, all), Parent = p })
end
local function list(p, horizontal, gap, center)
	return new("UIListLayout", {
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap or 6), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = center and Enum.HorizontalAlignment.Center or Enum.HorizontalAlignment.Left,
		VerticalAlignment = horizontal and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top,
		Parent = p,
	})
end
local function clear(p)
	for _, c in ipairs(p:GetChildren()) do
		if not (c:IsA("UIListLayout") or c:IsA("UIGridLayout") or c:IsA("UIPadding")) then c:Destroy() end
	end
end
local orderCounter = 0
local function nextOrder()
	orderCounter += 1
	return orderCounter
end

-- Texto branco com contorno escuro (estilo dos botões)
local function outlined(parent, text, size, color, props)
	local t = new("TextLabel", {
		BackgroundTransparency = 1, Font = FONT, Text = text, TextSize = size, TextColor3 = color or C.white,
		Size = UDim2.new(1, 0, 0, size + 6), ZIndex = 2, Parent = parent,
	})
	stroke(t, C.ink, math.max(1.5, size / 12))
	if Localization.Has(text) then t:SetAttribute("L10nKey", text); t.Text = tr(text) end
	if props then for k, v in pairs(props) do t[k] = v end end
	return t
end

-- Texto escuro para dentro dos painéis
local function bodyTextRaw(parent, text, size, color, props)
	local t = new("TextLabel", {
		BackgroundTransparency = 1, Font = BODY, Text = text, TextSize = size or 15, TextColor3 = color or C.ink,
		TextWrapped = true, RichText = true, TextXAlignment = Enum.TextXAlignment.Left,
		AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = nextOrder(), Parent = parent,
	})
	if props then for k, v in pairs(props) do t[k] = v end end
	return t
end

-- texto de painel traduzido (chaves conhecidas são marcadas para trocar ao mudar o idioma)
local function bodyText(parent, text, size, color, props)
	local known = Localization.Has(text)
	local t = bodyTextRaw(parent, known and tr(text) or text, size, color, props)
	if known then t:SetAttribute("L10nKey", text) end
	return t
end

-- Padrão de studs (bolinhas) por cima de um fundo colorido
local function studs(frame, gap)
	gap = gap or 16
	local holder = new("Frame", {
		Name = "Studs", BackgroundTransparency = 1, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4),
		ClipsDescendants = true, ZIndex = 1, Parent = frame,
	})
	local lastSize = Vector2.zero
	local function fill()
		local size = holder.AbsoluteSize
		if size.X < 8 or (size - lastSize).Magnitude < 1 then return end
		lastSize = size
		holder:ClearAllChildren()
		local row = 0
		for y = gap / 2, size.Y, gap do
			for x = gap / 2, size.X, gap do
				local dot = new("Frame", {
					Size = UDim2.fromOffset(9, 9), Position = UDim2.fromOffset(x - 4.5, y - 4.5),
					BackgroundColor3 = C.white, BackgroundTransparency = 0.78, BorderSizePixel = 0, Parent = holder,
				})
				corner(dot, 5)
				new("UIStroke", { Color = C.ink, Transparency = 0.82, Thickness = 1, Parent = dot })
			end
			row += 1
		end
	end
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(fill)
	task.defer(fill)
	return holder
end

local function press(button)
	local scale = new("UIScale", { Parent = button })
	button.Activated:Connect(function() SoundManager.Play("Click", 0.05, 0.04) end)
	button.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.92 }):Play()
	end)
	local function up()
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	button.MouseButton1Up:Connect(up)
	button.MouseLeave:Connect(up)
end

-- Botão grande estilo bloco: fundo colorido, borda grossa, studs e texto com contorno
local function chunky(parent, o)
	local b = new("TextButton", {
		Name = o.name or "Button", Text = "", AutoButtonColor = false, BackgroundColor3 = o.color,
		Size = o.size, Position = o.position or UDim2.new(), AnchorPoint = o.anchor or Vector2.zero,
		LayoutOrder = o.order or nextOrder(), Parent = parent,
	})
	corner(b, o.radius or 12)
	stroke(b, o.border or C.ink, o.borderSize or 3, true)
	if o.studs ~= false then studs(b, o.gap) end
	local label = outlined(b, o.text or "", o.textSize or 22, C.white, { Size = UDim2.fromScale(1, 1), Name = "Label" })
	press(b)
	if o.onClick then b.Activated:Connect(o.onClick) end
	return b, label
end

local function setButtonColor(b, color, border)
	b.BackgroundColor3 = color
	local s = b:FindFirstChildOfClass("UIStroke")
	if s and border then s.Color = border end
end

local function fmt(n)
	n = math.floor(n or 0)
	if n >= 1e6 then return string.format("%.2fM", n / 1e6) end
	if n >= 1e5 then return string.format("%.1fK", n / 1e3) end
	local s = tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if s:sub(1, 1) == "," then s = s:sub(2) end
	return s
end

local function starsText(stars)
	local s = ""
	for i = 1, 5 do
		s ..= i <= stars and "⭐" or '<font transparency="0.7">⭐</font>'
	end
	return s
end

-- Prévia 3D de um modelo dentro da interface
local function preview(parent, model, size, position)
	local vf = new("ViewportFrame", {
		Size = size, Position = position or UDim2.new(), BackgroundTransparency = 1,
		-- skill zoo-art-direction: luz direcional (-1, -2, -1) e ambiente moderado para dar volume aos bichos claros
		Ambient = RGB(128, 132, 142), LightColor = RGB(255, 250, 240), LightDirection = Vector3.new(-1, -2, -1), ZIndex = 2,
	})
	local cam = new("Camera", { FieldOfView = 30, Parent = vf })
	vf.CurrentCamera = cam
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Light") then d:Destroy() end
	end
	model.Parent = vf
	local cf, sz = model:GetBoundingBox()
	local center = cf.Position
	local dist = sz.Magnitude / (2 * math.tan(math.rad(cam.FieldOfView / 2))) * 1.05
	-- câmera de três quartos: 25° para o lado a partir da frente (-Z), um pouco acima
	local yaw = math.rad(25)
	cam.CFrame = CFrame.lookAt(center + Vector3.new(math.sin(yaw), 0.42, -math.cos(yaw)).Unit * dist, center)
	vf.Parent = parent
	return vf
end

-- Fundo dos cartões de animais: cor do bioma escurecida, para bichos claros (urso polar) contrastarem
local function cardColor(biome)
	return biome.ui:Lerp(Color3.new(0, 0, 0), 0.25)
end

-- Raridade e mutação: selos coloridos, multiplicador e renda --------------------
local RAINBOW_SEQ = ColorSequence.new({
	ColorSequenceKeypoint.new(0, RGB(255, 80, 80)), ColorSequenceKeypoint.new(0.25, RGB(255, 200, 50)),
	ColorSequenceKeypoint.new(0.5, RGB(80, 210, 110)), ColorSequenceKeypoint.new(0.75, RGB(70, 150, 255)),
	ColorSequenceKeypoint.new(1, RGB(210, 80, 255)),
})
local function fmtRate(x)
	if x >= 100 then return fmt(x) end
	if x >= 10 then return string.format("%.0f", x) end
	return string.format("%.1f", x)
end
local function fmtMult(m)
	return m % 1 == 0 and tostring(m) or string.format("%.2f", m):gsub("0+$", "")
end
local function pill(parent, text, color, order, rainbow)
	local p = new("TextLabel", {
		BackgroundColor3 = color, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18), Font = FONT, TextSize = 12,
		TextColor3 = C.white, Text = text, LayoutOrder = order or 0, ZIndex = 3, Parent = parent,
	})
	corner(p, 9)
	new("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7), Parent = p })
	stroke(p, C.ink, 1.2)
	if rainbow then
		p.BackgroundColor3 = C.white
		new("UIGradient", { Color = RAINBOW_SEQ, Parent = p })
	end
	return p
end
-- linha de selos: raridade, mutação (se houver) e multiplicador de renda
local WEATHER_ICON = { Soaked = "💧", Electrified = "⚡", Starlight = "🌟", Cosmic = "🌌" }
local function variantBadges(parent, rarity, mutation, showMult, weather)
	local holder = new("Frame", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 18), LayoutOrder = nextOrder(), ZIndex = 3, Parent = parent })
	list(holder, true, 4)
	local R = Config.Rarities[rarity] or Config.Rarities.Common
	local M = Config.Mutations[mutation] or Config.Mutations.Normal
	pill(holder, tr(R.name), R.color, 1)
	if M.name ~= "Normal" then pill(holder, tr(M.name), M.color, 2, M.name == "Rainbow") end
	for i, w in ipairs(weather or {}) do
		local def = Config.WeatherMutations[w]
		if def then pill(holder, WEATHER_ICON[w] or w, def.color, 2 + i) end
	end
	if showMult then
		local mult = Config.IncomeMultiplier(R.name, M.name, weather)
		if mult > 1 then pill(holder, "x" .. fmtMult(mult) .. " 💰", RGB(56, 150, 60), 20) end
	end
	return holder
end
local function variantName(species, rarity, mutation)
	return Localization.VariantName(Config.Species[species].name, mutation)
end
-- inventário agrupado por espécie + raridade + mutação
local function inventoryGroups()
	local groups, ordered = {}, {}
	for _, a in ipairs(state and state.inventory or {}) do
		local rarity, mutation = a.rarity or "Common", a.mutation or "Normal"
		local key = a.species .. "|" .. rarity .. "|" .. mutation .. "|" .. table.concat(a.weather or {}, ",")
		local g = groups[key]
		if not g then
			g = { species = a.species, rarity = rarity, mutation = mutation, weather = a.weather, ids = {} }
			groups[key] = g
			table.insert(ordered, g)
		end
		table.insert(g.ids, a.id)
	end
	local function rank(list, v) return table.find(list, v) or 0 end
	table.sort(ordered, function(x, y)
		local rx, ry = rank(Config.RarityOrder, x.rarity), rank(Config.RarityOrder, y.rarity)
		if rx ~= ry then return rx > ry end
		local mx, my = rank(Config.MutationOrder, x.mutation), rank(Config.MutationOrder, y.mutation)
		if mx ~= my then return mx > my end
		return rank(Config.SpeciesOrder, x.species) < rank(Config.SpeciesOrder, y.species)
	end)
	return ordered
end

-- Tela ----------------------------------------------------------------------
local gui = new("ScreenGui", { Name = "ZooUI", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui") })

-- Avisos grandes em itálico (centro superior)
local announce = outlined(gui, "", 30, C.white, {
	Name = "Announce", FontFace = ITALIC, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 74),
	Size = UDim2.fromOffset(700, 40), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextTransparency = 1, ZIndex = 20,
})
local announceStroke = announce:FindFirstChildOfClass("UIStroke")
announceStroke.Thickness = 3
announceStroke.Transparency = 1
local announceScale = new("UIScale", { Parent = announce })
local announceToken = 0
local TOAST_COLORS = { success = RGB(130, 240, 90), error = RGB(255, 96, 84), info = RGB(255, 220, 80) }
local function toast(text, kind)
	if not text or text == "" then return end
	announceToken += 1
	local token = announceToken
	announce.Text = Localization.Message(text)
	announce.TextColor3 = TOAST_COLORS[kind] or TOAST_COLORS.info
	announce.TextTransparency = 0
	announceStroke.Transparency = 0
	announceScale.Scale = 0.6
	TweenService:Create(announceScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(2.6, function()
		if token ~= announceToken then return end
		TweenService:Create(announce, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		TweenService:Create(announceStroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
	end)
end

local function request(action, args, quiet)
	local ok, res = pcall(function()
		return Request:InvokeServer(action, args or {})
	end)
	if not ok or type(res) ~= "table" then
		toast("Connection problem, try again", "error")
		return nil
	end
	if res.msg and not (quiet == "all") and not (quiet and res.ok) then
		toast(res.msg, res.ok and "success" or "error")
	end
	return res
end

-- Topo esquerdo: tempo até os próximos animais
local timerBox = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 8), Size = UDim2.fromOffset(300, 56), Parent = gui })
list(timerBox, false, 0)
outlined(timerBox, "New Animals In:", 20, C.white, { TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 1 })
local timerLabel = outlined(timerBox, "5:00", 26, RGB(120, 210, 255), { TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 2 })

-- Abas grandes no topo
local tabs = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(520, 60), Parent = gui })
list(tabs, true, 12, true)
local openPanel, closePanels, panels -- definidos abaixo
local rescueTab = chunky(tabs, { name = "RescueTab", text = "RESCUE", color = C.blue, border = C.blueDark, size = UDim2.fromOffset(156, 54), textSize = 26, order = 1 })
local zooTab = chunky(tabs, { name = "ZooTab", text = "MY ZOO", color = C.brown, border = C.grass, borderSize = 4, size = UDim2.fromOffset(156, 54), textSize = 26, order = 2 })
local animalsTab = chunky(tabs, { name = "AnimalsTab", text = "ANIMALS", color = C.red, border = C.redDark, size = UDim2.fromOffset(156, 54), textSize = 26, order = 3 })

local function badge(parent, text, color)
	local b = new("TextLabel", {
		Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = color or C.red, Font = FONT, TextSize = 18, TextColor3 = C.white, Text = text, ZIndex = 5, Visible = false, Parent = parent,
	})
	corner(b, 14)
	stroke(b, C.white, 2, true)
	return b
end
local rescueBadge = badge(rescueTab, "!")
local animalsBadge = badge(animalsTab, "0", C.green)

-- Botões da esquerda
local side = new("Frame", { Name = "SideBar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, -20), Size = UDim2.fromOffset(86, 382), Parent = gui })
list(side, false, 12)
local function sideButton(name, icon, text, color, border)
	local b = chunky(side, { name = name, text = "", color = color, border = border, size = UDim2.fromOffset(84, 84), radius = 14 })
	outlined(b, icon, 34, C.white, { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 8) })
	outlined(b, text, 18, C.white, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -28) })
	return b
end
local statsButton = sideButton("StatsButton", "⭐", "Stats", RGB(150, 100, 230), RGB(70, 40, 130))
local settingsButton = sideButton("SettingsButton", "⚙️", "Settings", RGB(40, 170, 190), RGB(14, 84, 100))
local questsButton = sideButton("QuestsButton", "📜", "Quests", C.orange, C.orangeDark)
local visitButton = sideButton("VisitButton", "🧭", "Visit", RGB(80, 170, 90), RGB(30, 90, 40))

-- Dinheiro e avaliação (inferior esquerdo)
local moneyBox = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -12), Size = UDim2.fromOffset(380, 84), Parent = gui })
local ratingLabel = outlined(moneyBox, "", 20, C.white, { RichText = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 26) })
local moneyLabel = outlined(moneyBox, "💰 0", 44, C.money, { TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 52) })
moneyLabel:FindFirstChildOfClass("UIStroke").Thickness = 3.5

local function coinPop(amount)
	local pop = outlined(gui, "+" .. amount .. " 💰", 26, C.money, {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 210 + math.random(-20, 20), 1, -60), Size = UDim2.fromOffset(120, 30), ZIndex = 10,
	})
	TweenService:Create(pop, TweenInfo.new(1.2, Enum.EasingStyle.Quad), { Position = pop.Position - UDim2.fromOffset(0, 60), TextTransparency = 1 }):Play()
	TweenService:Create(pop:FindFirstChildOfClass("UIStroke"), TweenInfo.new(1.2), { Transparency = 1 }):Play()
	task.delay(1.3, function() pop:Destroy() end)
end

-- Comentários dos visitantes (acima do dinheiro)
local feed = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -104), Size = UDim2.fromOffset(330, 200), Parent = gui })
local feedLayout = list(feed, false, 6)
feedLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
local function addComment(text, coins, happy)
	local item = new("Frame", { BackgroundColor3 = C.cream, BackgroundTransparency = 0.1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = nextOrder(), Parent = feed })
	corner(item, 10)
	stroke(item, happy and C.green or C.orange, 2, true)
	new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = item })
	local extra = (coins and coins > 0) and string.format('  <font color="#2f8f1f">+%d💰</font>', coins) or ""
	bodyText(item, "💬 " .. text .. extra, 14)
	local children = {}
	for _, c in ipairs(feed:GetChildren()) do if c:IsA("Frame") then table.insert(children, c) end end
	table.sort(children, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
	while #children > 4 do table.remove(children, 1):Destroy() end
	task.delay(8, function() if item.Parent then item:Destroy() end end)
end

-- Painéis --------------------------------------------------------------------
panels = {}
local function makePanel(name, title, color, border, width, height, rightSide)
	local frame = new("Frame", {
		Name = name, BackgroundColor3 = C.cream, Size = UDim2.fromOffset(width, height), Visible = false, ZIndex = 5,
		AnchorPoint = rightSide and Vector2.new(1, 0.5) or Vector2.new(0.5, 0.5),
		Position = rightSide and UDim2.new(1, -16, 0.5, 10) or UDim2.new(0.5, 0, 0.5, 10), Parent = gui,
	})
	corner(frame, 16)
	stroke(frame, C.ink, 3, true)
	local scale = new("UIScale", { Parent = frame })
	local header = new("Frame", { Name = "Header", BackgroundColor3 = color, Size = UDim2.new(1, 0, 0, 54), Parent = frame })
	corner(header, 14)
	local headerStroke = stroke(header, border, 3, true)
	studs(header)
	local titleLabel = outlined(header, title, 26, C.white, { Size = UDim2.new(1, -70, 1, 0), Position = UDim2.fromOffset(14, 0), TextXAlignment = Enum.TextXAlignment.Left })
	local panel = { name = name, frame = frame }
	chunky(header, {
		name = "Close", text = "X", color = C.red, border = C.redDark, size = UDim2.fromOffset(40, 40), studs = false,
		anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -8, 0.5, 0), textSize = 22, radius = 10,
		onClick = function() panel.close() end,
	})
	local body = new("ScrollingFrame", {
		Name = "Body", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 1, -64),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 8, ScrollBarImageColor3 = C.creamEdge,
		ScrollingDirection = Enum.ScrollingDirection.Y, Parent = frame,
	})
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 16), Parent = body })
	list(body, false, 8)
	panel.body = body
	panel.isOpen = false
	function panel.setTitle(text) titleLabel.Text = text end
	function panel.setColor(c, b)
		header.BackgroundColor3 = c
		headerStroke.Color = b or c
	end
	function panel.open()
		panel.isOpen = true
		frame.Visible = true
		scale.Scale = 0.85
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		if panel.onOpen then panel.onOpen() end
	end
	function panel.close()
		if not panel.isOpen then return end
		panel.isOpen = false
		frame.Visible = false
		if panel.onClose then panel.onClose() end
	end
	panels[name] = panel
	return panel
end

closePanels = function(except)
	for name, p in pairs(panels) do
		if name ~= except then p.close() end
	end
end
openPanel = function(name)
	local p = panels[name]
	if p.isOpen then p.close() return end
	closePanels(name)
	p.open()
end

local function smallButton(parent, text, color, border, width, onClick)
	local b, label = chunky(parent, {
		text = text, color = color, border = border, size = UDim2.fromOffset(width or 110, 34), studs = false,
		textSize = 17, radius = 9, borderSize = 2, onClick = onClick,
	})
	return b, label
end

local function row(parent, height)
	local r = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height or 36), LayoutOrder = nextOrder(), Parent = parent })
	return r
end

local function bar(parent, ratio, labelLeft, labelRight)
	local r = row(parent, 22)
	bodyText(r, labelLeft, 13, C.ink, { AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(0, 80, 1, 0), TextYAlignment = Enum.TextYAlignment.Center })
	local track = new("Frame", { BackgroundColor3 = C.creamDark, Position = UDim2.new(0, 84, 0.5, -6), Size = UDim2.new(1, -140, 0, 12), Parent = r })
	corner(track, 6)
	stroke(track, C.creamEdge, 1, true)
	local color = ratio >= 0.8 and C.green or ratio >= 0.5 and C.yellow or C.red
	local fill = new("Frame", { BackgroundColor3 = color, Size = UDim2.new(math.clamp(ratio, 0, 1), 0, 1, 0), Parent = track })
	corner(fill, 6)
	local right = bodyText(r, labelRight, 13, C.muted, { AutomaticSize = Enum.AutomaticSize.None, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 50, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Center })
	return fill, right
end

local function section(parent, title)
	local f = new("Frame", { BackgroundColor3 = C.creamDark, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = nextOrder(), Parent = parent })
	corner(f, 12)
	stroke(f, C.creamEdge, 2, true)
	padding(f, 10)
	list(f, false, 6)
	if title then
		bodyText(f, title, 18, C.ink, { Font = FONT })
	end
	return f
end

-- Central de Resgate ---------------------------------------------------------
local rescuePanel = makePanel("Rescue", "🐾 Animal Rescue", C.blue, C.blueDark, 580, 540)
local rescueInfo = bodyText(rescuePanel.body, "", 15, C.muted)
local rescueCards = new("Frame", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = nextOrder(), Parent = rescuePanel.body })
new("UIGridLayout", { CellSize = UDim2.fromOffset(266, 204), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = rescueCards })
local rescueNext = bodyText(rescuePanel.body, "", 14, C.muted)
local rescueRefs = {}
local currentRotation = -1
local seenRotation = -1

local function updateRescueStock()
	for slot, ref in pairs(rescueRefs) do
		local bought = 0
		if state and state.rescue and state.rescue.index == currentRotation then
			bought = state.rescue.bought["s" .. slot] or 0
		end
		local left = ref.offer.stock - bought
		if left > 0 then
			ref.stock.Text = string.format(tr("<b>%d</b> waiting for a home"), left)
			local canPay = state and state.coins >= ref.price
			setButtonColor(ref.button, canPay and C.green or C.gray, canPay and C.greenDark or C.grayDark)
			ref.label.Text = "💰 " .. fmt(ref.price)
		else
			ref.stock.Text = tr("All adopted!")
			setButtonColor(ref.button, C.gray, C.grayDark)
			ref.label.Text = tr("Sold out")
		end
	end
end

local function buildRescueCards()
	clear(rescueCards)
	rescueRefs = {}
	local index = currentRotation
	for slot, offer in ipairs(Config.GetOffers(index)) do
		local sp = Config.Species[offer.species]
		local biome = Config.Biomes[sp.biome]
		local card = new("Frame", { BackgroundColor3 = C.creamDark, LayoutOrder = slot, Parent = rescueCards })
		corner(card, 14)
		stroke(card, C.creamEdge, 2, true)
		local R = Config.Rarities[offer.rarity]
		if R.event then
			-- borda da cor da raridade nos animais de evento
			card:FindFirstChildOfClass("UIStroke").Color = R.color
			card:FindFirstChildOfClass("UIStroke").Thickness = 3
		end
		local pic = new("Frame", { BackgroundColor3 = cardColor(biome), Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(104, 188), Parent = card })
		corner(pic, 10)
		preview(pic, Builders.Animal(offer.species, offer.rarity, offer.mutation), UDim2.fromScale(1, 1))
		local info = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(120, 6), Size = UDim2.new(1, -128, 1, -12), Parent = card })
		list(info, false, 2)
		bodyText(info, variantName(offer.species, offer.rarity, offer.mutation), 18, C.ink, { Font = FONT })
		variantBadges(info, offer.rarity, offer.mutation, true)
		bodyText(info, biome.icon .. " " .. tr(biome.name) .. " · " .. tr(sp.diet), 12, C.muted)
		bodyText(info, Localization.Message(Config.GroupText(sp)) .. " · " .. string.format(tr("%s cells each"), sp.space), 12, C.muted)
		bodyText(info, string.format(tr("💰 <b>+%s/s</b> when happy"), fmtRate(Config.AnimalIncome(offer.species, offer.rarity, offer.mutation))), 12, RGB(40, 130, 30))
		local stock = bodyText(info, "", 12, C.ink)
		local button, label = chunky(info, {
			text = "", color = C.green, border = C.greenDark, size = UDim2.new(1, 0, 0, 36), studs = false, textSize = 19, radius = 9, borderSize = 2,
			onClick = function()
				local res = request("Adopt", { slot = slot, index = index }, true)
				if res and res.ok then
					toast(string.format(tr("You adopted a %s! Put it in a habitat."), tr(offer.rarity) .. " " .. variantName(offer.species, offer.rarity, offer.mutation)), "success")
					SoundManager.Play("Adopt")
					-- som especial extra para Epic, Legendary e Mythic
					if (table.find(Config.RarityOrder, offer.rarity) or 1) >= 3 then SoundManager.Play("RareAdopt") end
				end
			end,
		})
		button.Position = UDim2.new(0, 0, 1, -36)
		rescueRefs[slot] = { offer = offer, sp = sp, stock = stock, button = button, label = label, price = Config.OfferPrice(offer.species, offer.rarity, offer.mutation) }
	end
	local names = {}
	for _, o in ipairs(Config.GetOffers(index + 1)) do
		local tag = o.rarity ~= "Common" and (" (" .. tr(o.rarity) .. ")") or ""
		table.insert(names, variantName(o.species, o.rarity, o.mutation) .. tag)
	end
	rescueNext.Text = string.format(tr("🔮 Coming next: %s"), table.concat(names, ", "))
	updateRescueStock()
end
rescuePanel.onOpen = function()
	seenRotation = currentRotation
	rescueBadge.Visible = false
end

-- Inventário ------------------------------------------------------------------
local animalsPanel = makePanel("Animals", "📦 My Animals", C.red, C.redDark, 560, 440)
local function buildAnimalsPanel()
	local body = animalsPanel.body
	clear(body)
	local any = false
	local grid = new("Frame", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = nextOrder(), Parent = body })
	new("UIGridLayout", { CellSize = UDim2.fromOffset(124, 184), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	for i, g in ipairs(inventoryGroups()) do
		any = true
		local sp = Config.Species[g.species]
		local biome = Config.Biomes[sp.biome]
		local R = Config.Rarities[g.rarity]
		local card = new("Frame", { BackgroundColor3 = cardColor(biome), LayoutOrder = i, Parent = grid })
		corner(card, 12)
		stroke(card, g.rarity ~= "Common" and R.color or C.ink, g.rarity ~= "Common" and 3 or 2, true)
		preview(card, Builders.Animal(g.species, g.rarity, g.mutation), UDim2.new(1, 0, 0, 96))
		local badges = variantBadges(card, g.rarity, g.mutation, true, g.weather)
		badges.Position = UDim2.new(0, 5, 0, 98)
		outlined(card, variantName(g.species, g.rarity, g.mutation), 15, C.white, { Position = UDim2.new(0, 0, 1, -62), Size = UDim2.new(1, 0, 0, 20), TextScaled = false })
		outlined(card, "💰 +" .. fmtRate(Config.AnimalIncome(g.species, g.rarity, g.mutation, g.weather)) .. "/s", 14, C.money, { Position = UDim2.new(0, 0, 1, -42), Size = UDim2.new(1, 0, 0, 18) })
		outlined(card, biome.icon .. " " .. tr(biome.name), 13, C.white, { Position = UDim2.new(0, 0, 1, -22), Size = UDim2.new(1, 0, 0, 18) })
		local count = outlined(card, "x" .. #g.ids, 22, C.yellow, { Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(50, 26), TextXAlignment = Enum.TextXAlignment.Left })
		count.ZIndex = 3
	end
	if any then
		bodyText(body, "👉 To place an animal, click one of your habitats and press <b>Add</b>.", 14, C.muted)
	else
		grid:Destroy()
		bodyText(body, "You have no animals waiting. Adopt some at the Animal Rescue!", 16, C.ink)
		smallButton(body, "Go to Rescue", C.blue, C.blueDark, 160, function()
			animalsPanel.close()
			request("GoRescue")
			openPanel("Rescue")
		end)
	end
end
animalsPanel.onOpen = buildAnimalsPanel

-- Estatísticas ---------------------------------------------------------------
local statsPanel = makePanel("Stats", "⭐ My Zoo", C.yellow, C.yellowDark, 460, 420)
local function buildStatsPanel()
	local body = statsPanel.body
	clear(body)
	if not state then return end
	local habitats, decor = 0, 0
	for _ in pairs(state.enclosures) do habitats += 1 end
	for _ in pairs(state.decor) do decor += 1 end
	bodyText(body, string.format(tr("Zoo rating  %s"), starsText(state.stars or 0)), 22, C.ink, { Font = FONT })
	local s1 = section(body)
	bodyText(s1, string.format(tr("😊 Average happiness: <b>%d%%</b>"), state.average or 0), 15)
	bodyText(s1, string.format(tr("🐾 Animals: <b>%d</b>   🏞️ Habitats: <b>%d</b>   🌳 Decorations: <b>%d</b>"), state.count or 0, habitats, decor), 15)
	bodyText(s1, string.format(tr("💰 Animal income: <b>+%s/s</b>. Each animal earns by species, rarity and mutation, times how happy it is."), fmtRate(state.incomePerSec or 0)), 14)
	local s2 = section(body, "💰 Income")
	local bonus = math.min((state.appeal or 0) * Config.APPEAL_INCOME_BONUS, Config.MAX_APPEAL_INCOME_BONUS)
	bodyText(s2, "Your animals earn coins on their own, every second. Happier, rarer and mutated animals earn more.", 14)
	bodyText(s2, string.format(tr("✨ Zoo appeal: <b>%d</b> → <b>+%d%%</b> income. Decorations <b>outside</b> habitats (benches, flowers, fountains...) add %d%% each appeal point, up to +%d%%."), state.appeal or 0, math.floor(bonus * 100 + 0.5), math.floor(Config.APPEAL_INCOME_BONUS * 100 + 0.5), math.floor(Config.MAX_APPEAL_INCOME_BONUS * 100 + 0.5)), 14)
	if not state.canSave then
		bodyText(body, "⚠️ Saving is off on this server (the game needs to be published).", 13, C.red)
	end
end
statsPanel.onOpen = buildStatsPanel

-- Guia -------------------------------------------------------------------------
local GUIDE_LINES = {
	"🏞️ <b>Build habitats:</b> press <b>1</b> (or the Habitat slot), pick a type and drag on your land. Any size from 3x3 to 12x12.",
	"🐾 <b>Adopt animals</b> at the Animal Rescue. New animals arrive every 5 minutes, and you can always see who is coming next.",
	"💎 <b>Rarity and mutations:</b> rescued animals can be Common, Rare, Epic, Legendary or Mythic, and Giant, Golden, Frost or Rainbow. They earn more 💰 per second, but only when they are happy. A beam of light over the Rescue means a Legendary or Mythic animal is waiting!",
	"➕ <b>Click a habitat</b> to add animals, feed them and see exactly why they are happy or not.",
	"🌳 <b>Decorate:</b> rocks, trees, ponds and toys <b>inside</b> a habitat of the right type keep the animals entertained. Benches, flowers and fountains <b>outside</b> boost the income of all your animals.",
	"🛤️ <b>Paths</b> (key 2) let you design walkways. Key <b>4</b> removes decorations (half the price back).",
	"🌦️ <b>Weather mutations:</b> rain, storms, starlight and meteors can mark your animals with extra mutations. They stack, up to x6 income in total.",
	"⏸️ <b>No rush:</b> while you are offline, nobody gets hungry, and your zoo keeps earning at half speed (up to 6 hours).",
}

-- Painel do recinto ----------------------------------------------------------
local encPanel = makePanel("Habitat", "Habitat", C.green, C.greenDark, 370, 540, true)
local selectedEnc = nil
local encSignature = nil
local foodRefs = nil
local demolishArmed = 0
local selectionBox = new("SelectionBox", { Color3 = RGB(255, 210, 60), LineThickness = 0.15, SurfaceTransparency = 1, Parent = gui })

local function myPlot()
	local plots = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Plots")
	return state and state.plot and plots and plots:FindFirstChild(state.plot)
end

local function updateFood(enc)
	if not foodRefs then return end
	local ratio = enc.food / 100
	foodRefs.fill.Size = UDim2.new(ratio, 0, 1, 0)
	foodRefs.fill.BackgroundColor3 = ratio >= 0.6 and C.green or ratio >= 0.35 and C.yellow or C.red
	foodRefs.right.Text = enc.food .. "%"
	foodRefs.feedLabel.Text = string.format(tr("Feed 💰%d"), #enc.animals * Config.FEED_COST_PER_ANIMAL)
end

local function buildEncPanel()
	local enc = state and selectedEnc and state.enclosures[selectedEnc]
	if not enc then encPanel.close() return end
	local biome = Config.Biomes[enc.biome]
	encPanel.setTitle(string.format("%s %s  %dx%d", biome.icon, tr(biome.name), enc.w, enc.d))
	encPanel.setColor(biome.ui, C.ink)
	local body = encPanel.body
	local keep = body.CanvasPosition
	clear(body)
	local r = enc.eval or { species = {}, count = 0, average = 0, area = enc.w * enc.d, needed = 0, funItems = 0 }

	if r.count > 0 then
		bodyText(body, string.format(tr("%s %d%% happy"), Config.Face(r.average), r.average), 24, C.ink, { Font = FONT })
	else
		bodyText(body, "No animals here yet", 22, C.ink, { Font = FONT })
	end

	-- Cuidados
	local care = section(body)
	local fill, right = bar(care, enc.food / 100, "🍖 Food", enc.food .. "%")
	local actions = row(care, 36)
	list(actions, true, 8)
	local _, feedLabel = smallButton(actions, "Feed", C.orange, C.orangeDark, 120, function()
		request("Feed", { encId = enc.id })
	end)
	if enc.keeper then
		bodyText(actions, "🧑‍🌾 Keeper hired", 14, C.greenDark, { AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(0, 170, 1, 0), TextYAlignment = Enum.TextYAlignment.Center })
	else
		smallButton(actions, string.format(tr("Keeper 💰%d"), Config.KEEPER_COST), C.blue, C.blueDark, 160, function()
			request("HireKeeper", { encId = enc.id })
		end)
	end
	foodRefs = { fill = fill, right = right, feedLabel = feedLabel }
	updateFood(enc)
	bar(care, r.needed > 0 and math.min(1, r.area / r.needed) or 1, "📐 Space", string.format("%d/%d", r.needed, r.area))
	bar(care, (r.funItems or 0) * Config.ENRICHMENT_PER_ITEM / Config.HappinessMax.Fun, "🎾 Fun", string.format(tr("%d items"), r.funItems or 0))

	-- Espécies
	for _, id in ipairs(Config.SpeciesOrder) do
		local sr = r.species[id]
		if sr then
			local sp = Config.Species[id]
			local sec = section(body, string.format("%s x%d  %s %d%%", tr(sp.plural), sr.count, Config.Face(sr.total), sr.total))
			for _, key in ipairs(Config.HappinessOrder) do
				local max = Config.HappinessMax[key]
				local v = sr.parts[key] or 0
				if max then
					bar(sec, v / max, tr(key), v .. "/" .. max)
				elseif v < 0 then
					bodyText(sec, string.format(tr("Neighbors: <b>%d</b>"), v), 13, C.red)
				end
			end
			for _, iss in ipairs(sr.issues) do
				bodyText(sec, "• " .. iss.text, 13, RGB(196, 80, 40))
			end
			bodyText(sec, "💡 " .. sp.fact, 12, C.muted, { Font = Enum.Font.GothamMedium })
		end
	end

	-- Animais no recinto
	if #enc.animals > 0 then
		local sec = section(body, "In this habitat")
		for _, a in ipairs(enc.animals) do
			local rw = row(sec, 44)
			local sr = r.species[a.species]
			local earn = Config.AnimalIncome(a.species, a.rarity, a.mutation, a.weather) * (sr and sr.total / 100 or 0)
			bodyText(rw, string.format("%s  <font color=\"#2f8f1f\">+%s/s</font>", variantName(a.species, a.rarity, a.mutation), fmtRate(earn)), 14, C.ink, { AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, -110, 0, 20) })
			local badges = variantBadges(rw, a.rarity, a.mutation, true, a.weather)
			badges.Position = UDim2.fromOffset(0, 22)
			local b = smallButton(rw, "Take out", C.gray, C.grayDark, 100, function()
				request("TakeAnimal", { encId = enc.id, animalId = a.id }, true)
			end)
			b.AnchorPoint = Vector2.new(1, 0)
			b.Position = UDim2.new(1, 0, 0, 0)
		end
	end

	-- Adicionar do inventário
	local addSec = section(body, "Add animals")
	local anyInv = false
	for _, g in ipairs(inventoryGroups()) do
		anyInv = true
		local sp = Config.Species[g.species]
		local match = sp.biome == enc.biome
		local rw = row(addSec, 44)
		bodyText(rw, string.format("%s %s x%d", match and "✅" or "⚠️", variantName(g.species, g.rarity, g.mutation), #g.ids), 14, C.ink, { AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, -100, 0, 20) })
		local badges = variantBadges(rw, g.rarity, g.mutation, true, g.weather)
		badges.Position = UDim2.fromOffset(0, 22)
		local b = smallButton(rw, "Add", C.green, C.greenDark, 90, function()
			request("PutAnimal", { encId = enc.id, animalId = g.ids[1] }, true)
		end)
		b.AnchorPoint = Vector2.new(1, 0)
		b.Position = UDim2.new(1, 0, 0, 4)
	end
	if not anyInv then
		bodyText(addSec, "No animals in your inventory. Adopt some at the Animal Rescue!", 13, C.muted)
	end

	local demolish = smallButton(body, "Demolish habitat", C.red, C.redDark, 200, nil)
	demolish.Activated:Connect(function()
		if os.clock() - demolishArmed < 3 then
			demolishArmed = 0
			request("Demolish", { encId = enc.id })
		else
			demolishArmed = os.clock()
			demolish.Label.Text = tr("Click again to confirm")
			task.delay(3, function()
				if demolish.Parent then demolish.Label.Text = tr("Demolish habitat") end
			end)
		end
	end)

	task.defer(function()
		body.CanvasPosition = keep
	end)
end

local function encSig(enc)
	local eval = enc.eval and table.clone(enc.eval) or {}
	return HttpService:JSONEncode({ enc.animals, enc.keeper, eval, state.inventory, math.floor(enc.food / 34) })
end

local function selectEnclosure(id)
	selectedEnc = id
	encSignature = nil
	local plot = myPlot()
	local model = plot and plot.Enclosures:FindFirstChild(id)
	selectionBox.Adornee = model and model:FindFirstChild("Floor") or nil
	closePanels("Habitat")
	if not encPanel.isOpen then encPanel.open() end
	buildEncPanel()
	encSignature = encSig(state.enclosures[id])
end
encPanel.onClose = function()
	selectedEnc = nil
	selectionBox.Adornee = nil
	foodRefs = nil
end

-- Construção ------------------------------------------------------------------
local TOOLS = {
	{ id = "habitat", key = Enum.KeyCode.One, icon = "🏞️", name = "Habitat" },
	{ id = "paths", key = Enum.KeyCode.Two, icon = "🛤️", name = "Paths" },
	{ id = "decor", key = Enum.KeyCode.Three, icon = "🌳", name = "Decor" },
	{ id = "remove", key = Enum.KeyCode.Four, icon = "🗑️", name = "Remove" },
}
local tool = nil
local buildBiome = "Savanna"
local pathItem = "PathSand"
local decorItem = "Rock"
local decorCategory = "Habitat"
local decorRot = 0
local anchor = nil
local dragging = false
local painting = false
local lastTouchRay = nil

local buildFolder = new("Folder", { Name = "ZooBuildPreview" })
local gridFolder = nil
local ghostRect = new("Part", {
	Name = "GhostRect", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
	Material = Enum.Material.Neon, Transparency = 0.55, Size = Vector3.new(4, 0.3, 4), Parent = buildFolder,
})
local ghostBB = new("BillboardGui", { Size = UDim2.new(10, 0, 1.6, 0), StudsOffsetWorldSpace = Vector3.new(0, 4, 0), AlwaysOnTop = false, MaxDistance = 60, Parent = ghostRect })
local ghostLabel = outlined(ghostBB, "", 22, C.white, { Size = UDim2.fromScale(1, 1), TextScaled = true })
local ghostModel, ghostKey = nil, nil
local highlight = new("Highlight", { FillColor = C.red, OutlineColor = C.white, FillTransparency = 0.5, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Parent = buildFolder })
highlight.Adornee = nil

local function ensureGrid()
	local plot = myPlot()
	if not plot then return end
	if gridFolder and gridFolder:GetAttribute("Plot") == plot.Name then return end
	if gridFolder then gridFolder:Destroy() end
	gridFolder = new("Folder", { Name = "Grid" })
	gridFolder:SetAttribute("Plot", plot.Name)
	local base = plot.Base
	local half = Config.GRID * Config.CELL / 2
	local y = base.Size.Y / 2 + 0.03
	for i = 0, Config.GRID do
		local t = -half + i * Config.CELL
		for _, along in ipairs({ true, false }) do
			new("Part", {
				Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
				Material = Enum.Material.SmoothPlastic, Color = C.white, Transparency = 0.65,
				Size = along and Vector3.new(0.12, 0.04, half * 2) or Vector3.new(half * 2, 0.04, 0.12),
				CFrame = base.CFrame * (along and CFrame.new(t, y, 0) or CFrame.new(0, y, t)),
				Parent = gridFolder,
			})
		end
	end
	gridFolder.Parent = buildFolder
end

local function screenRay(input)
	if input and input.UserInputType == Enum.UserInputType.Touch then
		return camera:ScreenPointToRay(input.Position.X, input.Position.Y)
	end
	local m = UserInputService:GetMouseLocation()
	return camera:ViewportPointToRay(m.X, m.Y)
end

local function cellFromRay(ray)
	local plot = myPlot()
	if not plot or not ray then return nil end
	local base = plot.Base
	local planeY = base.Position.Y + base.Size.Y / 2
	if math.abs(ray.Direction.Y) < 1e-4 then return nil end
	local t = (planeY - ray.Origin.Y) / ray.Direction.Y
	if t < 0 then return nil end
	local lp = base.CFrame:PointToObjectSpace(ray.Origin + ray.Direction * t)
	local half = Config.GRID * Config.CELL / 2
	local cx = math.floor((lp.X + half) / Config.CELL)
	local cz = math.floor((lp.Z + half) / Config.CELL)
	if cx < 0 or cz < 0 or cx >= Config.GRID or cz >= Config.GRID then return nil end
	return cx, cz
end

local function rectFrom(ax, az, cx, cz)
	local m = Config.ENCLOSURE_MAX - 1
	local dx = math.clamp(cx - ax, -m, m)
	local dz = math.clamp(cz - az, -m, m)
	return math.min(ax, ax + dx), math.min(az, az + dz), math.abs(dx) + 1, math.abs(dz) + 1
end

local function plotCF(x, z, w, d, lift)
	local base = myPlot().Base
	local lx, lz = Config.RectToLocal(x, z, w, d)
	return base.CFrame * CFrame.new(lx, base.Size.Y / 2 + (lift or 0), lz)
end

local function decorAt(cx, cz)
	if not state then return nil end
	for id, dec in pairs(state.decor) do
		local s = Config.Decor[dec.item].size
		if cx >= dec.x and cx < dec.x + s and cz >= dec.z and cz < dec.z + s then return id end
	end
	return nil
end

local function enclosureAt(cx, cz)
	if not state then return nil end
	for id, e in pairs(state.enclosures) do
		if cx >= e.x and cx < e.x + e.w and cz >= e.z and cz < e.z + e.d then return id end
	end
	return nil
end

local function hoveredDecor(ray)
	local plot = myPlot()
	if not plot then return nil end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { plot.Decor }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
	if hit then
		local inst = hit.Instance
		while inst and inst.Parent ~= plot.Decor do inst = inst.Parent end
		if inst then return inst.Name end
	end
	local cx, cz = cellFromRay(ray)
	if cx then return decorAt(cx, cz) end
	return nil
end

local function hoveredEnclosure(ray)
	local plot = myPlot()
	if not plot then return nil end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { plot.Enclosures }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
	if hit then
		local inst = hit.Instance
		while inst and not inst:GetAttribute("EnclosureId") do inst = inst.Parent end
		if inst then return inst:GetAttribute("EnclosureId") end
	end
	local cx, cz = cellFromRay(ray)
	if cx then return enclosureAt(cx, cz) end
	return nil
end

local function clearGhostModel()
	if ghostModel then ghostModel:Destroy() end
	ghostModel, ghostKey = nil, nil
end

local function decorGhost(item)
	local key = item .. "_" .. decorRot
	if ghostKey == key then return ghostModel end
	clearGhostModel()
	ghostModel = DecorModels.Build(item, CFrame.new())
	for _, d in ipairs(ghostModel:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanQuery = false
			d.CanCollide = false
			d.CastShadow = false
			d.Transparency = math.max(d.Transparency, 0.35)
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") then
			d:Destroy()
		end
	end
	ghostKey = key
	ghostModel.Parent = buildFolder
	return ghostModel
end

-- Atualiza prévia (fantasma) a cada frame
local function updateGhost()
	if not tool or not state then return end
	local ray = UserInputService.TouchEnabled and not UserInputService.MouseEnabled and lastTouchRay or screenRay()
	local cx, cz = cellFromRay(ray)
	highlight.Adornee = nil
	if tool == "remove" then
		ghostRect.Transparency = 1
		ghostLabel.Text = ""
		local id = ray and hoveredDecor(ray)
		local plot = myPlot()
		highlight.Adornee = id and plot and plot.Decor:FindFirstChild(id) or nil
		return
	end
	if not cx then
		ghostRect.Transparency = 1
		ghostLabel.Text = ""
		if ghostModel then ghostModel:PivotTo(CFrame.new(0, -500, 0)) end
		return
	end
	local valid, reason, x, z, w, d
	if tool == "habitat" then
		clearGhostModel()
		if anchor then
			x, z, w, d = rectFrom(anchor.x, anchor.z, cx, cz)
			valid, reason = Config.CheckEnclosureSpot(state, x, z, w, d)
			local cost = Config.EnclosureCost(w, d)
			if valid and state.coins < cost then valid, reason = false, "Not enough coins" end
			ghostLabel.Text = valid and string.format("%dx%d  💰%d", w, d, cost) or reason
			ghostLabel.TextColor3 = valid and C.white or RGB(255, 120, 110)
		else
			x, z, w, d = cx, cz, 1, 1
			valid = true
			ghostLabel.Text = tr("Drag to draw")
			ghostLabel.TextColor3 = C.white
		end
		ghostRect.Color = valid and Config.Biomes[buildBiome].ui or C.red
	else
		local item = tool == "paths" and pathItem or decorItem
		local def = Config.Decor[item]
		x, z, w, d = cx, cz, def.size, def.size
		local inside
		valid, reason, inside = Config.CheckDecorSpot(state, item, x, z)
		if valid and state.coins < def.cost then valid, reason = false, "Not enough coins" end
		local model = decorGhost(item)
		model:PivotTo(plotCF(x, z, w, d, inside and Config.FLOOR_TOP or 0) * CFrame.Angles(0, decorRot * math.pi / 2, 0))
		ghostRect.Color = valid and C.green or C.red
		if not valid then
			ghostLabel.Text = reason
			ghostLabel.TextColor3 = RGB(255, 120, 110)
		elseif tool == "decor" and def.habitat and inside then
			local enc = state.enclosures[inside]
			local fun = def.habitat == "any" or def.habitat == enc.biome
			ghostLabel.Text = tr(fun and "🎾 Fun for the animals!" or "Wrong habitat type: no fun")
			ghostLabel.TextColor3 = fun and RGB(150, 255, 120) or RGB(255, 220, 90)
		elseif tool == "decor" and not inside and def.appeal then
			ghostLabel.Text = string.format(tr("✨ +%d appeal"), def.appeal)
			ghostLabel.TextColor3 = RGB(255, 230, 120)
		else
			ghostLabel.Text = ""
		end
	end
	ghostRect.Transparency = 0.55
	ghostRect.Size = Vector3.new(w * Config.CELL - 0.3, 0.3, d * Config.CELL - 0.3)
	ghostRect.CFrame = plotCF(x, z, w, d, 0.2)
end

-- Fila de pedidos para pintar caminhos sem travar
local paintQueue, pending = {}, {}
task.spawn(function()
	while true do
		if #paintQueue > 0 then
			local job = table.remove(paintQueue, 1)
			local res = request("PlaceDecor", job, "all")
			if res and res.ok and res.id and state then
				state.decor[res.id] = { id = res.id, item = job.item, x = job.x, z = job.z, rot = job.rot }
			end
			pending[job.x .. "," .. job.z] = nil
		else
			task.wait()
		end
	end
end)

local function paintAt(cx, cz)
	if not cx or pending[cx .. "," .. cz] then return end
	local def = Config.Decor[pathItem]
	if not Config.CheckDecorSpot(state, pathItem, cx, cz) or state.coins < def.cost then return end
	pending[cx .. "," .. cz] = true
	table.insert(paintQueue, { item = pathItem, x = cx, z = cz, rot = 0 })
end

local function placeHabitat(ax, az, cx, cz)
	local x, z, w, d = rectFrom(ax, az, cx, cz)
	local ok, reason = Config.CheckEnclosureSpot(state, x, z, w, d)
	if not ok then toast(reason, "error") return end
	local res = request("PlaceEnclosure", { x = x, z = z, w = w, d = d, biome = buildBiome })
	if res and res.ok and res.id and state then
		state.enclosures[res.id] = { id = res.id, x = x, z = z, w = w, d = d, biome = buildBiome, animals = {}, food = 100 }
	end
end

local function placeDecor(cx, cz)
	local ok, reason = Config.CheckDecorSpot(state, decorItem, cx, cz)
	if not ok then toast(reason, "error") return end
	local res = request("PlaceDecor", { item = decorItem, x = cx, z = cz, rot = decorRot }, true)
	if res and res.ok and res.id and state then
		state.decor[res.id] = { id = res.id, item = decorItem, x = cx, z = cz, rot = decorRot }
	end
end

local function removeDecor(ray)
	local id = hoveredDecor(ray)
	if not id then return end
	local res = request("RemoveDecor", { decorId = id }, true)
	if res and res.ok and state then
		state.decor[id] = nil
	end
end

-- Hotbar e painel da ferramenta --------------------------------------------
local hotbar = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(4 * 78 + 3 * 8, 78), Parent = gui })
list(hotbar, true, 8, true)
local slots = {}
local selectTool -- definido abaixo
for i, t in ipairs(TOOLS) do
	local b = new("TextButton", { Name = "Slot" .. i, Text = "", AutoButtonColor = false, BackgroundColor3 = C.slot, BackgroundTransparency = 0.25, Size = UDim2.fromOffset(78, 78), LayoutOrder = i, Parent = hotbar })
	corner(b, 12)
	local s = stroke(b, C.white, 2, true)
	press(b)
	outlined(b, t.icon, 32, C.white, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 8) })
	outlined(b, t.name, 15, C.white, { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -22) })
	outlined(b, tostring(i), 15, C.white, { Size = UDim2.fromOffset(16, 18), Position = UDim2.fromOffset(6, 3), TextXAlignment = Enum.TextXAlignment.Left })
	b.Activated:Connect(function() selectTool(t.id) end)
	slots[t.id] = { button = b, stroke = s }
end

local toolPanel = new("Frame", {
	Name = "ToolPanel", BackgroundColor3 = C.cream, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -100),
	Size = UDim2.fromOffset(640, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, Parent = gui,
})
corner(toolPanel, 14)
stroke(toolPanel, C.ink, 3, true)
padding(toolPanel, 10)
list(toolPanel, false, 8)

local function optionButton(parent, text, color, border, selected, onClick, width)
	local b = chunky(parent, { text = text, color = color, border = selected and C.yellow or border, borderSize = selected and 4 or 2, size = UDim2.fromOffset(width or 150, 44), textSize = 19, radius = 10, onClick = onClick })
	return b
end

local buildToolPanel

local function itemCard(parent, item, selected, onClick)
	local def = Config.Decor[item]
	local b = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = selected and RGB(255, 236, 170) or C.creamDark, Size = UDim2.fromOffset(92, 112), LayoutOrder = nextOrder(), Parent = parent })
	corner(b, 10)
	stroke(b, selected and C.yellowDark or C.creamEdge, selected and 3 or 2, true)
	press(b)
	preview(b, DecorModels.Build(item, CFrame.new()), UDim2.new(1, 0, 0, 62), UDim2.fromOffset(0, 2))
	bodyText(b, def.name, 11, C.ink, { AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromOffset(4, 64), Size = UDim2.new(1, -8, 0, 26), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center })
	bodyText(b, "💰" .. def.cost, 12, RGB(40, 130, 30), { AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.new(0, 0, 1, -20), Size = UDim2.new(1, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Center })
	if def.habitat then
		local icon = def.habitat == "any" and "✨" or Config.Biomes[def.habitat].icon
		bodyText(b, icon, 14, C.ink, { AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.new(1, -24, 0, 2), Size = UDim2.fromOffset(22, 20), ZIndex = 3 })
	end
	b.Activated:Connect(onClick)
	return b
end

buildToolPanel = function()
	clear(toolPanel)
	toolPanel.Visible = tool ~= nil
	if not tool then return end
	if tool == "habitat" then
		bodyText(toolPanel, "<b>Habitat:</b> choose a type, then click and drag on your land (3x3 to 12x12). Each animal needs room, so bigger is happier!", 14)
		local r = row(toolPanel, 50)
		list(r, true, 10, true)
		for _, id in ipairs(Config.BiomeOrder) do
			local b = Config.Biomes[id]
			optionButton(r, b.icon .. " " .. b.name, b.ui, C.ink, buildBiome == id, function()
				buildBiome = id
				buildToolPanel()
			end, 180)
		end
		bodyText(toolPanel, string.format(tr("Cost: 💰%d + 💰%d per cell  ·  Right click or Q to cancel"), Config.ENCLOSURE_BASE_COST, Config.ENCLOSURE_CELL_COST), 12, C.muted, { TextXAlignment = Enum.TextXAlignment.Center })
	elseif tool == "paths" then
		bodyText(toolPanel, "<b>Paths:</b> click and drag to paint walkways for your visitors.", 14)
		local r = row(toolPanel, 116)
		list(r, true, 8, true)
		for _, id in ipairs(Config.DecorOrder) do
			if Config.Decor[id].category == "Paths" then
				itemCard(r, id, pathItem == id, function()
					pathItem = id
					buildToolPanel()
				end)
			end
		end
	elseif tool == "decor" then
		local tabsRow = row(toolPanel, 40)
		list(tabsRow, true, 8, true)
		local CAT = { Habitat = { "🐾 For animals", C.green, C.greenDark }, Nature = { "🌸 Nature", C.orange, C.orangeDark }, Props = { "🪑 Props", C.blue, C.blueDark }, Buildings = { "🏛️ Buildings", RGB(40, 170, 150), RGB(20, 100, 90) } }
		for _, cat in ipairs({ "Habitat", "Nature", "Props", "Buildings" }) do
			local info = CAT[cat]
			local b = chunky(tabsRow, { text = info[1], color = info[2], border = decorCategory == cat and C.yellow or info[3], borderSize = decorCategory == cat and 4 or 2, size = UDim2.fromOffset(146, 36), textSize = 15, radius = 9, studs = false, onClick = function()
				decorCategory = cat
				buildToolPanel()
			end })
			if decorCategory ~= cat then b.BackgroundTransparency = 0.25 end
		end
		local scroller = new("ScrollingFrame", {
			BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 130), CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 6,
			ScrollBarImageColor3 = C.creamEdge, LayoutOrder = nextOrder(), Parent = toolPanel,
		})
		list(scroller, true, 8)
		for _, id in ipairs(Config.DecorOrder) do
			if Config.Decor[id].category == decorCategory then
				itemCard(scroller, id, decorItem == id, function()
					decorItem = id
					buildToolPanel()
				end)
			end
		end
		local def = Config.Decor[decorItem]
		local hint
		if def.habitat then
			hint = def.habitat == "any" and tr("Fun for any animal when placed inside a habitat.") or string.format(tr("Fun for %s animals when placed inside a %s habitat."), tr(Config.Biomes[def.habitat].name), tr(Config.Biomes[def.habitat].name))
		else
			hint = tr("Place it outside habitats to make your zoo more attractive.")
		end
		bodyText(toolPanel, string.format(tr("<b>%s</b>: %s  ·  R to rotate"), tr(def.name), hint), 13, C.muted, { TextXAlignment = Enum.TextXAlignment.Center })
	elseif tool == "remove" then
		bodyText(toolPanel, "<b>Remove:</b> click a decoration or path to remove it. You get half the price back. (To remove a habitat, click it without a tool.)", 14)
	end
end

selectTool = function(id)
	if tool == id then id = nil end
	tool = id
	anchor, dragging, painting = nil, false, false
	clearGhostModel()
	highlight.Adornee = nil
	for tid, s in pairs(slots) do
		local on = tid == tool
		s.stroke.Color = on and C.yellow or C.white
		s.stroke.Thickness = on and 4 or 2
		s.button.BackgroundTransparency = on and 0.05 or 0.25
	end
	if tool then
		closePanels()
		ensureGrid()
		buildFolder.Parent = workspace
		ghostRect.Transparency = 1
	else
		buildFolder.Parent = nil
	end
	buildToolPanel()
end

-- Entrada ------------------------------------------------------------------
local function pointerDown(ray)
	if not state then return end
	if tool == "habitat" then
		local cx, cz = cellFromRay(ray)
		if not cx then return end
		if not anchor then
			anchor = { x = cx, z = cz }
			dragging = true
		else
			dragging = false
		end
	elseif tool == "paths" then
		painting = true
		paintAt(cellFromRay(ray))
	elseif tool == "decor" then
		local cx, cz = cellFromRay(ray)
		if cx then placeDecor(cx, cz) end
	elseif tool == "remove" then
		removeDecor(ray)
	else
		local id = hoveredEnclosure(ray)
		if id and state.enclosures[id] then
			selectEnclosure(id)
		end
	end
end

local function pointerUp(ray)
	painting = false
	if tool == "habitat" and anchor then
		local cx, cz = cellFromRay(ray)
		if not cx then
			if not dragging then anchor = nil end
			dragging = false
			return
		end
		if dragging and cx == anchor.x and cz == anchor.z then
			dragging = false -- clique simples: espera o segundo clique
			return
		end
		local a = anchor
		anchor, dragging = nil, false
		placeHabitat(a.x, a.z, cx, cz)
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if processed then return end
		pointerDown(screenRay(input))
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		if anchor then anchor, dragging = nil, false end
	elseif input.UserInputType == Enum.UserInputType.Keyboard and not processed then
		for _, t in ipairs(TOOLS) do
			if input.KeyCode == t.key then selectTool(t.id) return end
		end
		if input.KeyCode == Enum.KeyCode.Q then
			if anchor then anchor = nil elseif tool then selectTool(tool) end
		elseif input.KeyCode == Enum.KeyCode.R and tool == "decor" then
			decorRot = (decorRot + 1) % 4
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		pointerUp(screenRay(input))
	end
end)

-- Toque: um toque por ação (recinto: toque no primeiro canto e depois no segundo)
UserInputService.TouchTapInWorld:Connect(function(position, processed)
	if processed then return end
	local ray = camera:ScreenPointToRay(position.X, position.Y)
	lastTouchRay = ray
	if tool == "habitat" then
		local cx, cz = cellFromRay(ray)
		if not cx then return end
		if not anchor then
			anchor = { x = cx, z = cz }
		else
			local a = anchor
			anchor = nil
			placeHabitat(a.x, a.z, cx, cz)
		end
	else
		pointerDown(ray)
		painting = false
	end
end)

local lastPaintCell = nil
RunService.RenderStepped:Connect(function()
	if tool then
		updateGhost()
		if painting and tool == "paths" then
			local cx, cz = cellFromRay(screenRay())
			if cx and (cx .. "," .. cz) ~= lastPaintCell then
				lastPaintCell = cx .. "," .. cz
				paintAt(cx, cz)
			end
		else
			lastPaintCell = nil
		end
	end
end)

-- Botões principais ---------------------------------------------------------
rescueTab.Activated:Connect(function()
	if tool then selectTool(tool) end
	request("GoRescue", nil, true)
	closePanels("Rescue")
	if not rescuePanel.isOpen then rescuePanel.open() end
end)
zooTab.Activated:Connect(function()
	closePanels()
	request("GoHome", nil, true)
end)
animalsTab.Activated:Connect(function() openPanel("Animals") end)
statsButton.Activated:Connect(function() openPanel("Stats") end)
settingsButton.Activated:Connect(function() openPanel("Settings") end)
questsButton.Activated:Connect(function() openPanel("Quests") end)
visitButton.Activated:Connect(function() openPanel("Visit") end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "DecorShopPrompt" then
		closePanels("DecorShop")
		if panels.DecorShop and not panels.DecorShop.isOpen then panels.DecorShop.open() end
		return
	end
	if prompt.Name == "RescuePrompt" then
		closePanels("Rescue")
		if not rescuePanel.isOpen then rescuePanel.open() end
	end
end)

-- Estado e avisos do servidor --------------------------------------------------
local function updateHUD()
	moneyLabel.Text = "💰 " .. fmt(state.coins)
	if (state.count or 0) > 0 then
		ratingLabel.Text = starsText(state.stars or 0) .. string.format(tr("  %d%% happy  ·  +%s💰/s"), state.average or 0, fmtRate(state.incomePerSec or 0))
	else
		ratingLabel.Text = tr("Build a habitat and adopt animals!")
	end
	local inv = #(state.inventory or {})
	animalsBadge.Text = tostring(inv)
	animalsBadge.Visible = inv > 0
end

StateEvent.OnClientEvent:Connect(function(s)
	state = s
	if audioUI.apply and s.settings then audioUI.apply(s.settings) end
	updateHUD()
	updateRescueStock()
	if animalsPanel.isOpen then buildAnimalsPanel() end
	if statsPanel.isOpen then buildStatsPanel() end
	if encPanel.isOpen and selectedEnc then
		local enc = state.enclosures[selectedEnc]
		if not enc then
			encPanel.close()
		else
			local sig = encSig(enc)
			if sig ~= encSignature then
				encSignature = sig
				buildEncPanel()
			else
				updateFood(enc)
			end
			local plot = myPlot()
			local model = plot and plot.Enclosures:FindFirstChild(selectedEnc)
			selectionBox.Adornee = model and model:FindFirstChild("Floor") or nil
		end
	end
end)

-- "+$X" flutuando sobre cada animal quando ele rende
local function incomePopup(model, amount)
	local root = model.PrimaryPart
	if not root then return end
	local height = model:GetExtentsSize().Y
	local bb = new("BillboardGui", {
		Name = "IncomePopup", Size = UDim2.new(3.2, 0, 1, 0), StudsOffset = Vector3.new(0, height + 1, 0),
		AlwaysOnTop = false, MaxDistance = 60, LightInfluence = 0, Parent = root,
	})
	local text = amount >= 10 and string.format("+$%d", math.floor(amount + 0.5)) or string.format("+$%.1f", amount)
	local label = outlined(bb, text, 24, C.money, { Size = UDim2.fromScale(1, 1), TextScaled = true })
	local st = label:FindFirstChildOfClass("UIStroke")
	TweenService:Create(bb, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, height + 3.2, 0) }):Play()
	task.delay(0.6, function()
		TweenService:Create(label, TweenInfo.new(0.8), { TextTransparency = 1 }):Play()
		if st then TweenService:Create(st, TweenInfo.new(0.8), { Transparency = 1 }):Play() end
	end)
	task.delay(1.5, function() bb:Destroy() end)
end

local celebrateAnimals -- definida no controlador de animação, no fim do script
local expansionCelebrate -- definida na seção de expansão de lotes
local buildZooDexView -- definida na seção de Quests/ZooDex
Notify.OnClientEvent:Connect(function(n)
	if n.kind == "liked" then
		SoundManager.Play("RareAdopt")
		toast(string.format(tr("%s liked your zoo! ❤️"), n.name or "?"), "success")
		return
	end
	if n.kind == "lucky" then
		SoundManager.Play("RareAdopt")
		toast(string.format(tr("🍀 Lucky! You got a %s %s!"), tr(n.rarity), variantName(n.species, n.rarity, n.mutation)), "success")
		return
	end
	if n.kind == "expansion" then
		if expansionCelebrate then expansionCelebrate(n.wing) end
		return
	end
	if n.kind == "weatherMutation" then
		if celebrateAnimals then celebrateAnimals(n.ids or {}) end
		local def = Config.WeatherMutations[n.mutation]
		toast(string.format(tr("%s %d animal(s) became %s! (x%s 💰)"), WEATHER_ICON[n.mutation] or "✨", #(n.ids or {}), tr(n.mutation), def and fmtMult(def.income) or "1"), "success")
		return
	end
	if n.kind == "celebrate" then
		if celebrateAnimals then celebrateAnimals(n.ids or {}) end
		return
	end
	if n.kind == "income" then
		SoundManager.Play("Coin", 1, 0.05)
		local plot = myPlot()
		if not plot then return end
		for _, enc in ipairs(plot.Enclosures:GetChildren()) do
			local animals = enc:FindFirstChild("Animals")
			if animals then
				for _, am in ipairs(animals:GetChildren()) do
					local amount = n.amounts[am.Name]
					if amount then incomePopup(am, amount) end
				end
			end
		end
		return
	end
	if n.kind == "comment" then
		addComment(n.text, n.coins, n.happy)
		if n.coins and n.coins > 0 then coinPop(n.coins) end
	else
		toast(n.text, n.kind)
	end
end)

-- Alerta de loja rara (Legendary/Mythic) ------------------------------------------
local rareAlert = new("Frame", {
	Name = "RareAlert", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 72), Size = UDim2.fromOffset(620, 64),
	BackgroundColor3 = C.ink, BackgroundTransparency = 0.15, Visible = false, ZIndex = 30, Parent = gui,
})
corner(rareAlert, 16)
local rareStroke = stroke(rareAlert, C.white, 4, true)
local rareGradient = new("UIGradient", { Color = RAINBOW_SEQ, Parent = rareStroke })
local rareScale = new("UIScale", { Parent = rareAlert })
local rareTitle = outlined(rareAlert, "", 26, C.white, { FontFace = ITALIC, Size = UDim2.new(1, -20, 0, 32), Position = UDim2.fromOffset(10, 4), ZIndex = 31 })
local rareSub = outlined(rareAlert, "", 16, C.white, { Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 38), ZIndex = 31 })
local rareToken = 0
local function showRareAlert(offer)
	rareToken += 1
	local token = rareToken
	local R = Config.Rarities[offer.rarity]
	rareTitle.Text = string.format(tr("✨ %s %s at the Animal Rescue! ✨"), tr(R.name):upper(), variantName(offer.species, offer.rarity, offer.mutation):upper())
	rareTitle.TextColor3 = R.color
	rareSub.Text = string.format(tr("Only 1 available · earns x%s 💰 · follow the beam of light!"), fmtMult(Config.IncomeMultiplier(offer.rarity, offer.mutation)))
	rareAlert.Visible = true
	rareScale.Scale = 0.5
	TweenService:Create(rareScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.spawn(function()
		local t0 = os.clock()
		while token == rareToken and os.clock() - t0 < 8 do
			rareGradient.Rotation = (os.clock() * 120) % 360
			rareScale.Scale = 1 + math.sin(os.clock() * 5) * 0.03
			task.wait()
		end
		if token == rareToken then rareAlert.Visible = false end
	end)
end

-- Mutação Rainbow: as cores das peças giram pelo arco-íris (só no cliente) ---------
local CollectionService = game:GetService("CollectionService")
local rainbowParts = setmetatable({}, { __mode = "k" })
local rainbowAccum = 0
RunService.Heartbeat:Connect(function(dt)
	rainbowAccum += dt
	if rainbowAccum < 1 / 15 or gfx.low then return end
	rainbowAccum = 0
	local t = os.clock() * 0.2
	for _, model in ipairs(CollectionService:GetTagged("RainbowAnimal")) do
		local parts = rainbowParts[model]
		if not parts then
			parts = {}
			for _, p in ipairs(model:GetDescendants()) do
				if p:IsA("BasePart") and p:GetAttribute("Lum") then table.insert(parts, p) end
			end
			rainbowParts[model] = parts
		end
		for _, p in ipairs(parts) do
			p.Color = Color3.fromHSV((p:GetAttribute("HueOff") + t) % 1, 0.62, 0.55 + p:GetAttribute("Lum") * 0.45)
		end
	end
end)

-- Relógio da Central de Resgate
local accum = 0
RunService.Heartbeat:Connect(function(dt)
	accum += dt
	if accum < 0.2 then return end
	accum = 0
	local now = workspace:GetServerTimeNow()
	local index = Config.GetRotationIndex(now)
	local remaining = Config.ROTATION_SECONDS - (Config.RotationTime(now) % Config.ROTATION_SECONDS)
	local text = string.format("%d:%02d", math.floor(remaining / 60), math.floor(remaining % 60))
	timerLabel.Text = text
	rescueInfo.Text = string.format(tr("Animals waiting for a new home. New arrivals in <b>%s</b>."), text)
	if index ~= currentRotation then
		local first = currentRotation == -1
		currentRotation = index
		buildRescueCards()
		local event = Config.RotationEvent(index)
		if event then showRareAlert(event) end
		if rescuePanel.isOpen then
			seenRotation = index
		elseif not first then
			rescueBadge.Visible = true
			if not event then toast("New animals arrived at the Animal Rescue!", "info") end
		else
			rescueBadge.Visible = true
		end
	end
end)

-- Modo Administrador --------------------------------------------------------------
-- O painel só é criado quando o SERVIDOR marca o jogador com IsAdmin. Mesmo assim, cada
-- comando é validado de novo no servidor (o cliente nunca decide permissão).
local AdminRemote = Remotes:WaitForChild("Admin")
local adminButton, adminPanel = nil, nil

local function buildAdminUI()
	if adminButton then return end
	adminPanel = makePanel("Admin", "🛠️ Admin", RGB(58, 60, 72), RGB(20, 20, 26), 340, 600, true)
	local status = { infiniteCash = false, maxHappy = false }
	local infiniteButton, infiniteLabel, happyButton, happyLabel

	local function applyStatus(st)
		if not st then return end
		status = st
		infiniteLabel.Text = "Infinite cash: " .. (st.infiniteCash and "ON" or "OFF")
		setButtonColor(infiniteButton, st.infiniteCash and C.green or C.gray, st.infiniteCash and C.greenDark or C.grayDark)
		happyLabel.Text = "Happiness 100%: " .. (st.maxHappy and "ON" or "OFF")
		setButtonColor(happyButton, st.maxHappy and C.green or C.gray, st.maxHappy and C.greenDark or C.grayDark)
	end

	local function adminCall(action, args, quiet)
		local ok, res = pcall(function() return AdminRemote:InvokeServer(action, args or {}) end)
		if not ok or type(res) ~= "table" then
			toast("Admin: connection problem", "error")
			return nil
		end
		if res.msg and not quiet then toast(res.msg, res.ok and "success" or "error") end
		applyStatus(res.status)
		return res
	end

	local body = adminPanel.body
	local function wide(text, color, border, onClick)
		local b, label = chunky(body, { text = text, color = color, border = border, size = UDim2.new(1, 0, 0, 36), studs = false, textSize = 17, radius = 9, borderSize = 2, onClick = onClick })
		return b, label
	end

	bodyText(body, "<b>Money</b>", 14, C.muted)
	wide("+100,000 💰", C.green, C.greenDark, function() adminCall("AddCash") end)
	infiniteButton, infiniteLabel = wide("Infinite cash: OFF", C.gray, C.grayDark, function() adminCall("ToggleInfiniteCash") end)

	bodyText(body, "<b>Rescue shop</b>", 14, C.muted)
	wide("🔄 Refresh shop now", C.blue, C.blueDark, function() adminCall("RefreshShop") end)

	bodyText(body, "<b>Weather (whole server)</b>", 14, C.muted)
	local WEATHER_BUTTONS = {
		{ "Clear", "☀️ Clear", C.yellow, C.yellowDark }, { "Rain", "🌧️ Rain", C.blue, C.blueDark },
		{ "Thunderstorm", "⛈️ Storm", RGB(90, 96, 130), RGB(40, 44, 70) }, { "Starlight", "🌟 Starlight", RGB(70, 80, 160), RGB(30, 34, 90) },
		{ "Meteor", "🌠 Meteor", RGB(150, 80, 210), RGB(70, 30, 110) },
	}
	local weatherRow
	for i, w in ipairs(WEATHER_BUTTONS) do
		if i % 3 == 1 then
			weatherRow = row(body, 34)
			list(weatherRow, true, 6)
		 end
		local b = smallButton(weatherRow, w[2], w[3], w[4], 98, function() adminCall("ForceWeather", { weather = w[1] }, true) end)
		b.Name = "Weather_" .. w[1]
	end

	bodyText(body, "<b>Give animal</b>", 14, C.muted)
	local function selector(labelText, options)
		local idx = 1
		local r = row(body, 34)
		bodyText(r, labelText, 13, C.muted, { AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(0, 68, 1, 0), TextYAlignment = Enum.TextYAlignment.Center })
		local prev = smallButton(r, "<", C.gray, C.grayDark, 34)
		prev.Position = UDim2.fromOffset(70, 0)
		local value = bodyText(r, "", 14, C.ink, { AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromOffset(108, 0), Size = UDim2.new(1, -146, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center })
		local nextB = smallButton(r, ">", C.gray, C.grayDark, 34)
		nextB.AnchorPoint = Vector2.new(1, 0)
		nextB.Position = UDim2.new(1, 0, 0, 0)
		local function refresh() value.Text = "<b>" .. options[idx] .. "</b>" end
		prev.Activated:Connect(function() idx = (idx - 2) % #options + 1; refresh() end)
		nextB.Activated:Connect(function() idx = idx % #options + 1; refresh() end)
		refresh()
		return function() return options[idx] end
	end
	local getSpecies = selector("Animal", Config.SpeciesOrder)
	local getRarity = selector("Rarity", Config.RarityOrder)
	local getMutation = selector("Mutation", Config.MutationOrder)
	wide("➕ Add to inventory", C.orange, C.orangeDark, function()
		adminCall("GiveAnimal", { species = getSpecies(), rarity = getRarity(), mutation = getMutation() })
	end)

	bodyText(body, "<b>Plots (expansions)</b>", 14, C.muted)
	local plotsRow = row(body, 34)
	list(plotsRow, true, 6)
	local ub = smallButton(plotsRow, "🔓 Unlock all", C.green, C.greenDark, 148, function() adminCall("UnlockAllWings") end)
	ub.Name = "UnlockAllWings"
	local rb = smallButton(plotsRow, "🔒 Reset plots", C.red, C.redDark, 148, function() adminCall("ResetWings") end)
	rb.Name = "ResetWings"

	bodyText(body, "<b>Habitats</b>", 14, C.muted)
	happyButton, happyLabel = wide("Happiness 100%: OFF", C.gray, C.grayDark, function() adminCall("ToggleMaxHappiness") end)
	local clearArmed = 0
	local clearButton, clearLabel = wide("🧹 Clear my plot", C.red, C.redDark, nil)
	clearButton.Activated:Connect(function()
		if os.clock() - clearArmed < 3 then
			clearArmed = 0
			clearLabel.Text = "🧹 Clear my plot"
			adminCall("ClearPlot", { confirm = true })
		else
			clearArmed = os.clock()
			clearLabel.Text = "Click again to confirm"
			task.delay(3, function()
				if os.clock() - clearArmed >= 3 then clearLabel.Text = "🧹 Clear my plot" end
			end)
		end
	end)
	bodyText(body, "Admin changes to happiness and infinite cash last only for this session.", 12, C.muted)

	adminPanel.onOpen = function() adminCall("Status", nil, true) end

	adminButton = chunky(gui, {
		name = "AdminButton", text = "ADMIN", color = RGB(50, 52, 62), border = C.ink, size = UDim2.fromOffset(76, 30),
		anchor = Vector2.new(1, 1), position = UDim2.new(1, -12, 1, -12), textSize = 15, studs = false, radius = 8, borderSize = 2,
		onClick = function() openPanel("Admin") end,
	})
end

local function destroyAdminUI()
	if adminPanel then
		adminPanel.close()
		adminPanel.frame:Destroy()
		panels.Admin = nil
		adminPanel = nil
	end
	if adminButton then
		adminButton:Destroy()
		adminButton = nil
	end
end

local function syncAdmin()
	if player:GetAttribute("IsAdmin") == true then buildAdminUI() else destroyAdminUI() end
end
player:GetAttributeChangedSignal("IsAdmin"):Connect(syncAdmin)
syncAdmin()

-- Balões de ar quente: sobem e descem devagar e giram de leve (só no cliente, sem rede)
local balloonAccum = 0
RunService.Heartbeat:Connect(function(dt)
	balloonAccum += dt
	if balloonAccum < 1 / 20 or gfx.low then return end
	balloonAccum = 0
	local t = os.clock()
	for _, m in ipairs(game:GetService("CollectionService"):GetTagged("HotAirBalloon")) do
		local baseY, phase = m:GetAttribute("BaseY"), m:GetAttribute("Phase") or 0
		if baseY then
			local p = m:GetPivot().Position
			m:PivotTo(CFrame.new(p.X, baseY + math.sin(t * 0.35 + phase) * 4, p.Z) * CFrame.Angles(0, t * 0.05 + phase, 0))
		end
	end
end)

-- Animação procedural dos animais (skill zoo-art-direction) ------------------------
-- O servidor publica só o trajeto (WalkFrom/WalkTo/WalkStart/WalkTime/FromYaw/ToYaw);
-- cada cliente calcula a posição no Heartbeat e anima pulos, balanço, respiração e olhar
-- pelas articulações (Welds "*Joint" com atributo Kind: hip, neck, head, tail, wing, leg).
-- Nada disso volta para o servidor.
local ANIM = {
	TURN_TIME = 0.4,          -- giro antes de andar (igual ao servidor)
	STRIDE = 1.3,             -- studs por pulo
	HOP_MIN = 0.25, HOP_MAX = 0.4,
	PITCH = math.rad(7),      -- inclinação para frente no impulso
	ROLL = math.rad(6),       -- balanço lateral ao aterrissar
	HEAD_YAW = math.rad(20),  -- olhar para os lados
	CULL = 160,               -- longe da câmera: só posição, sem detalhes
}
local animStates = setmetatable({}, { __mode = "k" })
local animalList = {}

local function refreshAnimalList()
	local list = {}
	local plots = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Plots")
	if plots then
		for _, plot in ipairs(plots:GetChildren()) do
			local encs = plot:FindFirstChild("Enclosures")
			if encs then
				for _, enc in ipairs(encs:GetChildren()) do
					local animals = enc:FindFirstChild("Animals")
					if animals then
						for _, m in ipairs(animals:GetChildren()) do table.insert(list, m) end
					end
				end
			end
		end
	end
	-- vitrine de modelos no mapa: só animações paradas (olhar, cauda, asas, respiração)
	local showcase = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("ModelShowcase")
	if showcase then
		for _, m in ipairs(showcase:GetChildren()) do
			if m:IsA("Model") and m:FindFirstChild("Hip") then table.insert(list, m) end
		end
	end
	animalList = list
end
task.spawn(function()
	while true do
		refreshAnimalList()
		task.wait(0.5)
	end
end)

local function smoothstep(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function lerpAngle(a, b, t)
	local d = (b - a + math.pi) % (2 * math.pi) - math.pi
	return a + d * t
end

local function initAnim(m)
	local root, hip = m.PrimaryPart, m:FindFirstChild("Hip")
	local hipJoint = hip and hip:FindFirstChild("HipJoint")
	if not (root and hipJoint) then return false end
	-- todas as juntas articuladas (modelos antigos só têm NeckJoint, sem atributo)
	local joints = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Weld") and d ~= hipJoint then
			local kind = d:GetAttribute("Kind") or (d.Name == "NeckJoint" and "neck") or nil
			if kind and kind ~= "hip" then
				table.insert(joints, {
					w = d, c0 = d.C0, kind = kind, side = d:GetAttribute("Side") or 1,
					front = d:GetAttribute("Front") == true, off = math.random() * 6,
				})
			end
		end
	end
	-- modelo ainda chegando do servidor: tenta de novo depois
	local want = m:GetAttribute("JointCount")
	if want and #joints + 1 < want then return false end
	local body = m:FindFirstChild("Body")
	local burst = Instance.new("ParticleEmitter")
	burst.Name = "CelebrateBurst"
	burst.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	burst.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, RGB(255, 220, 80)), ColorSequenceKeypoint.new(1, RGB(255, 120, 190)) })
	burst.LightEmission = 1
	burst.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	burst.Lifetime = NumberRange.new(0.6, 1)
	burst.Speed = NumberRange.new(4, 7)
	burst.SpreadAngle = Vector2.new(70, 70)
	burst.EmissionDirection = Enum.NormalId.Top
	burst.Acceleration = Vector3.new(0, -6, 0)
	burst.Enabled = false
	burst.Parent = hip
	return {
		root = root, rootCF = root.CFrame, hipJoint = hipJoint, hipC0 = hipJoint.C0,
		joints = joints, sculpted = m:GetAttribute("Sculpted") == true, body = body, bodySize = body and body.Size,
		scale = m:GetScale(), phase = 0, headYaw = 0, headTarget = 0,
		nextLook = os.clock() + math.random() * 3, breathOffset = math.random() * 6, burst = burst,
	}
end

local animRetry = setmetatable({}, { __mode = "k" })
local function stateFor(m)
	local st = animStates[m]
	if st == nil then
		local now = os.clock()
		if (animRetry[m] or 0) > now then return nil end
		st = initAnim(m)
		if st then
			animStates[m] = st
		else
			animRetry[m] = now + 0.5 -- modelo incompleto: tenta de novo em meio segundo
		end
	end
	return st
end

-- Comemoração: pulo duplo + estrelas e corações
local function floatIcon(root, icon, height)
	local bb = new("BillboardGui", { Size = UDim2.new(1.4, 0, 1.4, 0), StudsOffset = Vector3.new(math.random(-10, 10) / 10, height, 0), AlwaysOnTop = false, MaxDistance = 60, LightInfluence = 0, Parent = root })
	local label = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = icon, TextScaled = true, Font = FONT, Parent = bb })
	TweenService:Create(bb, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = bb.StudsOffset + Vector3.new(0, 2.5, 0) }):Play()
	task.delay(0.5, function() TweenService:Create(label, TweenInfo.new(0.7), { TextTransparency = 1 }):Play() end)
	task.delay(1.3, function() bb:Destroy() end)
end

local function celebrate(m)
	local st = stateFor(m)
	if not st then return false end
	st.celebrate = os.clock()
	if not gfx.low then st.burst:Emit(16) end
	local height = m:GetExtentsSize().Y
	for i, icon in ipairs({ "💖", "⭐", "💖" }) do
		task.delay((i - 1) * 0.15, function()
			if st.root.Parent then floatIcon(st.root, icon, height + 0.5) end
		end)
	end
	return true
end

-- o servidor manda o id antes de o modelo chegar ao cliente às vezes: tenta por até 1.5 s
celebrateAnimals = function(ids)
	SoundManager.Play("Place", 0.1, 0.08)
	local wanted = {}
	for _, id in ipairs(ids) do wanted[id] = true end
	task.spawn(function()
		local t0 = os.clock()
		while next(wanted) and os.clock() - t0 < 1.5 do
			refreshAnimalList()
			for _, m in ipairs(animalList) do
				if wanted[m.Name] and celebrate(m) then wanted[m.Name] = nil end
			end
			if next(wanted) then task.wait(0.1) end
		end
	end)
end

RunService.Heartbeat:Connect(function(dt)
	local now = workspace:GetServerTimeNow()
	local t = os.clock()
	local camPos = camera.CFrame.Position
	for _, m in ipairs(animalList) do
		local st = m.Parent and stateFor(m)
		if st then
			-- 1) posição no trajeto: giro, depois caminhada com aceleração e freada suaves
			local from, to = m:GetAttribute("WalkFrom"), m:GetAttribute("WalkTo")
			local moving, speed = false, 0
			if from and to then
				local start, walkTime = m:GetAttribute("WalkStart") or 0, m:GetAttribute("WalkTime") or 0
				local fromYaw, toYaw = m:GetAttribute("FromYaw") or 0, m:GetAttribute("ToYaw") or 0
				local e = now - start
				local pos, yaw
				if walkTime > 0 and e < ANIM.TURN_TIME then
					pos, yaw = from, lerpAngle(fromYaw, toYaw, smoothstep(e / ANIM.TURN_TIME))
				elseif walkTime > 0 and e < ANIM.TURN_TIME + walkTime then
					local a = (e - ANIM.TURN_TIME) / walkTime
					pos = from:Lerp(to, (1 - math.cos(math.pi * a)) / 2)
					yaw = toYaw
					moving = true
					speed = (to - from).Magnitude / walkTime * (math.pi / 2) * math.sin(math.pi * a)
				else
					pos, yaw = to, toYaw
				end
				st.rootCF = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
				st.root.CFrame = st.rootCF
			end

			if not gfx.low and (st.root.Position - camPos).Magnitude < ANIM.CULL then
				local s = st.scale
				local hopY, pitch, roll = 0, 0, 0
				if moving and speed > 0.15 then
					-- 2) pulos rítmicos: um pulo a cada passada, altura cresce com a velocidade
					st.phase += speed * dt / (ANIM.STRIDE * s)
					local frac = st.phase % 1
					local h = math.clamp(ANIM.HOP_MIN + speed * 0.04, ANIM.HOP_MIN, ANIM.HOP_MAX) * s
					hopY = h * math.sin(frac * math.pi)
					pitch = -ANIM.PITCH * math.sin(frac * math.pi * 2)
					local side = math.floor(st.phase) % 2 == 0 and 1 or -1
					roll = ANIM.ROLL * side * (1 - math.sin(frac * math.pi))
					st.headTarget = 0
				else
					-- 3) parado: olha para os lados de vez em quando
					st.phase = 0
					if t >= st.nextLook then
						st.headTarget = math.random() < 0.25 and 0 or (math.random() * 2 - 1) * ANIM.HEAD_YAW
						st.nextLook = t + 2 + math.random() * 3
					end
				end
				-- 4) comemoração: pulo duplo (o segundo um pouco menor)
				if st.celebrate then
					local c = (t - st.celebrate) / 0.9
					if c >= 1 then
						st.celebrate = nil
					else
						local f = (c % 0.5) / 0.5
						hopY += 0.9 * s * math.sin(f * math.pi) * (c < 0.5 and 1 or 0.7)
						pitch = -math.rad(10) * math.sin(f * math.pi * 2)
						roll = 0
					end
				end
				local walking = moving and speed > 0.15
				local breathe = 0 -- 0 a 1, só parado
				if not walking and not st.celebrate then
					breathe = 0.5 * (1 - math.cos((t + st.breathOffset) * 2 * math.pi / 2.6))
				end
				if st.sculpted then hopY += 0.03 * s * breathe end
				st.hipJoint.C0 = st.hipC0 * CFrame.new(0, hopY, 0) * CFrame.Angles(pitch, 0, roll)
				st.headYaw += (st.headTarget - st.headYaw) * math.min(1, dt * 3)
				-- 5) juntas: pescoço e cabeça suaves, cauda balançando, asas batendo, pernas no passo
				local stride = st.phase * 2 * math.pi
				for _, j in ipairs(st.joints) do
					local k, a = j.kind, nil
					if k == "neck" then
						local nod = walking and math.rad(4) * math.sin(stride) or math.rad(2.5) * math.sin(t * 0.9 + j.off)
						a = CFrame.Angles(nod, st.headYaw, 0)
					elseif k == "head" then
						local nod = walking and -math.rad(3) * math.sin(stride) or math.rad(4) * math.sin(t * 1.3 + j.off)
						a = CFrame.Angles(nod, st.headYaw * 0.5, math.rad(3) * math.sin(t * 0.7 + j.off))
					elseif k == "tail" then
						local amp, freq = walking and math.rad(20) or math.rad(11), walking and 6 or 2.2
						a = CFrame.Angles(math.rad(3) * math.sin(t * 1.1 + j.off), amp * math.sin(t * freq + j.off), 0)
					elseif k == "wing" then
						-- só sobe a partir da pose de repouso (descer entraria no corpo)
						local f
						if st.celebrate then
							f = math.rad(38) * math.abs(math.sin((t - st.celebrate) * 9))
						elseif walking then
							f = math.rad(20) * (0.5 + 0.5 * math.sin(stride))
						else
							f = math.rad(5) * breathe
						end
						a = CFrame.Angles(0, 0, j.side * f)
					elseif k == "leg" then
						local swing = 0
						if walking then
							-- pares diagonais juntos (frente-direita com trás-esquerda)
							local diag = ((j.front and 1 or -1) * j.side) > 0 and 0 or math.pi
							swing = math.rad(24) * math.sin(stride + diag)
						end
						a = CFrame.Angles(swing, 0, 0)
					end
					if a then j.w.C0 = j.c0 * a end
				end
				-- 6) respiração dos modelos antigos (escala vertical do corpo)
				if st.body and not st.sculpted then
					st.body.Size = st.bodySize * Vector3.new(1, 1 + 0.04 * breathe, 1)
				end
			end
		end
	end
end)

-- reaplica a posição calculada logo antes de desenhar (a Root do servidor já está no destino)
RunService.RenderStepped:Connect(function()
	for _, m in ipairs(animalList) do
		local st = animStates[m]
		if st and st.rootCF and st.root.Parent then st.root.CFrame = st.rootCF end
	end
end)

-- Construção: entrada saltitante + poeira/grama na base + som ---------------------------
local Debris = game:GetService("Debris")
local function dustAt(cf, size, amount)
	if gfx.low then return end
	local p = Instance.new("Part")
	p.Name = "BuildDust"
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(math.max(size.X, 1), 0.2, math.max(size.Z, 1))
	p.CFrame = cf
	p.Parent = workspace
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(RGB(150, 196, 104), RGB(196, 166, 116))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.2) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Speed = NumberRange.new(2, 5)
	e.SpreadAngle = Vector2.new(80, 80)
	e.EmissionDirection = Enum.NormalId.Top
	e.Acceleration = Vector3.new(0, -2, 0)
	e.Enabled = false
	e.Parent = p
	e:Emit(amount)
	Debris:AddItem(p, 1.5)
end

local function footprint(m)
	local cf, size = m:GetBoundingBox()
	local bottom = CFrame.new(cf.Position.X, cf.Position.Y - size.Y / 2 + 0.1, cf.Position.Z)
	return bottom, size
end

-- decoração: cresce de 30% até o tamanho normal com efeito de mola
local function popIn(m)
	local orig = m:GetScale()
	local v = Instance.new("NumberValue")
	v.Value = 0.3
	m:ScaleTo(orig * 0.3)
	local conn = v.Changed:Connect(function(x)
		if m.Parent then m:ScaleTo(orig * math.max(x, 0.05)) end
	end)
	local tw = TweenService:Create(v, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = 1 })
	tw.Completed:Once(function()
		conn:Disconnect()
		if m.Parent then m:ScaleTo(orig) end
		v:Destroy()
	end)
	tw:Play()
end

-- recinto: sobe do chão quicando (sem mudar escala, para não mexer nos animais)
local function riseIn(m)
	local pivot = m:GetPivot()
	local v = Instance.new("NumberValue")
	m:PivotTo(pivot * CFrame.new(0, -3, 0))
	local conn = v.Changed:Connect(function(x)
		if m.Parent then m:PivotTo(pivot * CFrame.new(0, -3 * (1 - x), 0)) end
	end)
	local tw = TweenService:Create(v, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = 1 })
	tw.Completed:Once(function()
		conn:Disconnect()
		if m.Parent then m:PivotTo(pivot) end
		v:Destroy()
	end)
	tw:Play()
end

local buildWatchReady = false
local lastFootprint = setmetatable({}, { __mode = "k" })
local function watchFolder(folder, isEnclosure)
	for _, m in ipairs(folder:GetChildren()) do
		if m:IsA("Model") then lastFootprint[m] = { footprint(m) } end
	end
	folder.ChildAdded:Connect(function(m)
		task.wait() -- deixa as peças do modelo chegarem
		if not m:IsA("Model") or not m.Parent then return end
		local bottom, size = footprint(m)
		lastFootprint[m] = { bottom, size }
		if not buildWatchReady then return end
		SoundManager.Play("Place", 0.07, 0.12)
		dustAt(bottom, size, isEnclosure and 30 or 10)
		if isEnclosure then riseIn(m) else popIn(m) end
	end)
	folder.ChildRemoved:Connect(function(m)
		local fp = lastFootprint[m]
		if not buildWatchReady or not fp then return end
		SoundManager.Play("Remove", 0.07, 0.1)
		dustAt(fp[1], fp[2], isEnclosure and 24 or 8)
	end)
end
task.spawn(function()
	while not myPlot() do task.wait(0.5) end
	local plot = myPlot()
	watchFolder(plot.Enclosures, true)
	watchFolder(plot.Decor, false)
	task.wait(3) -- o que já existia ao entrar não anima
	buildWatchReady = true
end)

-- Ajustes: menu único (guia, áudio, idioma, gráficos leves) ---------------------------
;(function() -- escopo próprio (limite de 200 locais por função)
	local Lighting = game:GetService("Lighting")
	local settingsPanel = makePanel("Settings", "⚙️ Settings", RGB(40, 170, 190), RGB(14, 84, 100), 470, 560)
	local current = { sfx = true, music = true, sfxVolume = 1, musicVolume = 1, language = "en", lowGraphics = false }
	local view = "main"
	local conns = {}
	local buildSettings

	local function save(fields)
		request("SetSettings", fields, "all")
	end

	-- Modo gráfico leve: sombras, bloom, raios de sol, profundidade, partículas e contornos
	local saved = nil
	local HEAVY = { ParticleEmitter = true, Highlight = true, Trail = true, Beam = true }
	local function applyTo(d)
		if not HEAVY[d.ClassName] then return end
		if gfx.low then
			if d.Enabled then d:SetAttribute("LowGfxOff", true); d.Enabled = false end
		elseif d:GetAttribute("LowGfxOff") then
			d:SetAttribute("LowGfxOff", nil)
			d.Enabled = true
		end
	end
	local function applyGraphics(low)
		gfx.low = low
		if not saved then
			saved = { shadows = Lighting.GlobalShadows, fx = {} }
			for _, e in ipairs(Lighting:GetChildren()) do
				if e:IsA("BloomEffect") or e:IsA("SunRaysEffect") or e:IsA("DepthOfFieldEffect") then saved.fx[e] = e.Enabled end
			end
		end
		Lighting.GlobalShadows = (not low) and saved.shadows
		for e, was in pairs(saved.fx) do e.Enabled = (not low) and was end
		for _, d in ipairs(workspace:GetDescendants()) do applyTo(d) end
		if low then
			-- animais voltam à pose neutra (só a caminhada continua)
			for _, st in pairs(animStates) do
				if st then
					st.hipJoint.C0 = st.hipC0
					for _, j in ipairs(st.joints) do j.w.C0 = j.c0 end
					if st.body then st.body.Size = st.bodySize end
				end
			end
		end
	end
	workspace.DescendantAdded:Connect(function(d)
		if gfx.low and HEAVY[d.ClassName] then task.defer(applyTo, d) end
	end)

	-- Idioma: troca os rótulos marcados e reconstrói os painéis abertos
	local function relabel()
		for _, d in ipairs(gui:GetDescendants()) do
			local key = d:GetAttribute("L10nKey")
			if key and (d:IsA("TextLabel") or d:IsA("TextButton")) then d.Text = tr(key) end
		end
	end
	Localization.Changed:Connect(function()
		relabel()
		if currentRotation >= 0 then buildRescueCards() end
		if animalsPanel.isOpen then buildAnimalsPanel() end
		if statsPanel.isOpen then buildStatsPanel() end
		if encPanel.isOpen and selectedEnc then encSignature = nil; buildEncPanel() end
		buildToolPanel()
		if state then updateHUD() end
		if settingsPanel.isOpen then buildSettings() end
	end)

	-- Barra deslizante 0-100% (mouse e toque)
	local function slider(parent, name, value, onChange, onRelease)
		local track = new("TextButton", {
			Name = name, Text = "", AutoButtonColor = false, BackgroundColor3 = C.creamDark,
			Position = UDim2.new(0, 120, 0.5, -7), Size = UDim2.new(1, -184, 0, 14), Parent = parent,
		})
		corner(track, 7)
		stroke(track, C.creamEdge, 2, true)
		local fill = new("Frame", { Name = "Fill", BackgroundColor3 = C.blue, Size = UDim2.new(value, 0, 1, 0), Parent = track })
		corner(fill, 7)
		local knob = new("TextButton", {
			Name = "Knob", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(value, 0, 0.5, 0),
			Size = UDim2.fromOffset(26, 26), BackgroundColor3 = C.white, ZIndex = 3, Parent = track,
		})
		corner(knob, 13)
		stroke(knob, C.ink, 2, true)
		local pct = bodyText(parent, "", 15, C.ink, {
			Name = "Percent", AutomaticSize = Enum.AutomaticSize.None, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.new(0, 56, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Center,
		})
		local function set(v)
			v = math.clamp(v, 0, 1)
			fill.Size = UDim2.new(v, 0, 1, 0)
			knob.Position = UDim2.new(v, 0, 0.5, 0)
			pct.Text = "<b>" .. math.floor(v * 100 + 0.5) .. "%</b>"
			return v
		end
		set(value)
		local dragging = false
		local function fromX(x)
			return (x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X)
		end
		local function isPress(input)
			return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		end
		local function begin(input)
			if isPress(input) then
				dragging = true
				onChange(set(fromX(input.Position.X)))
			end
		end
		track.InputBegan:Connect(begin)
		knob.InputBegan:Connect(begin)
		table.insert(conns, UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				onChange(set(fromX(input.Position.X)))
			end
		end))
		table.insert(conns, UserInputService.InputEnded:Connect(function(input)
			if dragging and isPress(input) then
				dragging = false
				onRelease()
			end
		end))
	end

	local function toggle(parent, name, on, width, onClick)
		local b = smallButton(parent, on and "ON" or "OFF", on and C.green or C.gray, on and C.greenDark or C.grayDark, width or 104, onClick)
		b.Name = name
		return b
	end

	local function audioSection(body, title, onKey, volKey, setMute, setVolume)
		local sec = section(body, title)
		local r = row(sec, 36)
		toggle(r, onKey .. "Toggle", current[onKey], 104, function()
			current[onKey] = not current[onKey]
			setMute(current[onKey])
			save({ [onKey] = current[onKey] })
			buildSettings()
		end)
		slider(r, volKey .. "Slider", current[volKey], function(v)
			current[volKey] = v
			setVolume(v)
		end, function()
			save({ [volKey] = current[volKey] })
		end)
	end

	buildSettings = function()
		for _, c in ipairs(conns) do c:Disconnect() end
		conns = {}
		local body = settingsPanel.body
		clear(body)
		if view == "dex" then
			settingsPanel.setTitle(tr("📚 ZooDex"))
			local back = smallButton(body, "← Back", C.gray, C.grayDark, 130, function()
				view = "main"
				buildSettings()
			end)
			back.Name = "BackButton"
			if buildZooDexView then buildZooDexView(body) end
			return
		end
		if view == "guide" then
			settingsPanel.setTitle(tr("📖 How to Play"))
			local back = smallButton(body, "← Back", C.gray, C.grayDark, 130, function()
				view = "main"
				buildSettings()
			end)
			back.Name = "BackButton"
			for _, line in ipairs(GUIDE_LINES) do bodyText(body, line, 15) end
			return
		end
		settingsPanel.setTitle(tr("⚙️ Settings"))
		chunky(body, {
			name = "GuideButton", text = "📖 Game Guide", color = C.brown, border = C.yellow, borderSize = 3,
			size = UDim2.new(1, 0, 0, 52), textSize = 24, onClick = function()
				view = "guide"
				buildSettings()
			end,
		})
		chunky(body, {
			name = "ZooDexButton", text = "📚 ZooDex", color = RGB(120, 80, 190), border = C.yellow, borderSize = 3,
			size = UDim2.new(1, 0, 0, 52), textSize = 24, onClick = function()
				view = "dex"
				buildSettings()
			end,
		})
		audioSection(body, "🎵 Music", "music", "musicVolume", SoundManager.SetMusic, SoundManager.SetMusicVolume)
		audioSection(body, "🔊 Sound Effects", "sfx", "sfxVolume", SoundManager.SetSfx, SoundManager.SetSfxVolume)
		local lang = section(body, "🌐 Language")
		local lr = row(lang, 36)
		list(lr, true, 8)
		for _, code in ipairs(Localization.LANGUAGES) do
			local on = Localization.GetLanguage() == code
			local b = smallButton(lr, Localization.NAMES[code], on and C.blue or C.gray, on and C.yellow or C.grayDark, 128, function()
				if Localization.GetLanguage() == code then return end
				current.language = code
				save({ language = code })
				Localization.SetLanguage(code) -- reconstrói este painel também
			end)
			b.Name = "Lang_" .. code
			if on then b:FindFirstChildOfClass("UIStroke").Thickness = 3 end
		end
		local gsec = section(body, "📱 Low Graphics")
		local gr = row(gsec, 36)
		toggle(gr, "LowGraphicsToggle", current.lowGraphics, 104, function()
			current.lowGraphics = not current.lowGraphics
			applyGraphics(current.lowGraphics)
			save({ lowGraphics = current.lowGraphics })
			buildSettings()
		end)
		bodyText(gsec, "Turns off shadows, bloom, decorative particles and extra animations for weaker phones and PCs.", 13, C.muted)
	end
	settingsPanel.onOpen = function()
		view = "main"
		buildSettings()
	end
	settingsPanel.onClose = function()
		for _, c in ipairs(conns) do c:Disconnect() end
		conns = {}
	end

	-- Preferências salvas: aplicadas uma vez, quando o primeiro estado chega
	audioUI.apply = function(st)
		if audioUI.applied then return end
		audioUI.applied = true
		for k, v in pairs(st) do current[k] = v end
		SoundManager.SetSfxVolume(current.sfxVolume or 1)
		SoundManager.SetMusicVolume(current.musicVolume or 1)
		SoundManager.SetSfx(current.sfx ~= false)
		SoundManager.SetMusic(current.music ~= false)
		Localization.SetLanguage(current.language or Localization.DEFAULT)
		if current.lowGraphics then applyGraphics(true) end
	end
	if state and state.settings then audioUI.apply(state.settings) end
end)()

-- Clima: efeitos, luz e avisos (o servidor decide o clima pelo atributo Weather) --------
;(function() -- escopo próprio (limite de 200 locais por função)
	local Lighting = game:GetService("Lighting")
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	local base = {
		light = { ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient },
		atm = atm and { Density = atm.Density, Color = atm.Color, Haze = atm.Haze } or nil,
		cc = cc and { TintColor = cc.TintColor, Saturation = cc.Saturation } or nil,
	}
	local PROFILES = {
		Rain = { light = { ClockTime = 14.2, Brightness = 1.3, Ambient = RGB(90, 96, 110), OutdoorAmbient = RGB(112, 120, 134) }, atm = { Density = 0.42, Color = RGB(170, 182, 198), Haze = 2 }, cc = { TintColor = RGB(226, 236, 250), Saturation = 0.02 } },
		Thunderstorm = { light = { ClockTime = 14.2, Brightness = 0.85, Ambient = RGB(70, 74, 92), OutdoorAmbient = RGB(84, 90, 108) }, atm = { Density = 0.5, Color = RGB(122, 130, 148), Haze = 2.5 }, cc = { TintColor = RGB(206, 216, 240), Saturation = -0.05 } },
		Starlight = { light = { ClockTime = 0.5, Brightness = 1.6, Ambient = RGB(82, 92, 132), OutdoorAmbient = RGB(112, 122, 172) }, atm = { Density = 0.25, Color = RGB(110, 120, 180), Haze = 0.6 }, cc = { TintColor = RGB(222, 228, 255), Saturation = 0.1 } },
		Meteor = { light = { ClockTime = 23.5, Brightness = 1.5, Ambient = RGB(100, 72, 132), OutdoorAmbient = RGB(130, 100, 170) }, atm = { Density = 0.28, Color = RGB(140, 100, 190), Haze = 0.8 }, cc = { TintColor = RGB(240, 222, 255), Saturation = 0.15 } },
	}
	local function tweenTo(p)
		local info = TweenInfo.new(4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		TweenService:Create(Lighting, info, p.light):Play()
		if atm and p.atm then TweenService:Create(atm, info, p.atm):Play() end
		if cc and p.cc then TweenService:Create(cc, info, p.cc):Play() end
	end

	-- partículas que acompanham a câmera (chuva/estrelas); nada disso existe no modo leve
	local fxPart = new("Part", { Name = "WeatherFX", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(90, 1, 90) })
	local rain = new("ParticleEmitter", {
		Name = "Rain", Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(RGB(215, 232, 255)),
		-- gota vertical: Squash positivo estica a partícula no eixo "para cima", e FacingCameraWorldUp
		-- mantém esse eixo alinhado ao mundo (testado no Studio: com valor negativo as gotas ficam deitadas)
		LightEmission = 0.6, Transparency = NumberSequence.new(0.05), Size = NumberSequence.new(0.55), Squash = NumberSequence.new(2.6),
		Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Lifetime = NumberRange.new(0.8, 1), Speed = NumberRange.new(75, 85),
		EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(4, 4), Rate = 0, Enabled = false, Parent = fxPart,
	})
	local stars = new("ParticleEmitter", {
		Name = "Stars", Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(RGB(255, 246, 200)),
		LightEmission = 1, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.1), NumberSequenceKeypoint.new(1, 1) }),
		Size = NumberSequence.new(0.8), Lifetime = NumberRange.new(2, 3.5), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180),
		Rate = 0, Enabled = false, Parent = fxPart,
	})
	RunService.RenderStepped:Connect(function()
		if fxPart.Parent then fxPart.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 45, 0)) end
	end)

	local current = "Clear"
	local token = 0

	local function meteorLoop(myToken)
		while token == myToken and current == "Meteor" do
			if not gfx.low then
				local cam = camera.CFrame.Position
				local from = cam + Vector3.new(math.random(-260, 60), math.random(140, 200), math.random(-260, 260))
				local to = from + Vector3.new(220, -150, math.random(-40, 40))
				local m = new("Part", {
					Name = "Meteor", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
					Material = Enum.Material.Neon, Color = math.random() < 0.5 and RGB(255, 200, 120) or RGB(200, 150, 255),
					Size = Vector3.new(2.2, 2.2, 14), CFrame = CFrame.lookAt(from, to), Parent = workspace,
				})
				local tw = TweenService:Create(m, TweenInfo.new(1.6, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(to, to + (to - from)), Transparency = 1 })
				tw:Play()
				game:GetService("Debris"):AddItem(m, 1.8)
			end
			task.wait(math.random(4, 10) / 10)
		end
	end

	local function lightningLoop(myToken)
		while token == myToken and current == "Thunderstorm" do
			task.wait(math.random(5, 11))
			if token ~= myToken then return end
			if cc and not gfx.low then
				cc.Brightness = 0.5
				TweenService:Create(cc, TweenInfo.new(0.35), { Brightness = 0 }):Play()
				task.wait(0.12)
				cc.Brightness = 0.35
				TweenService:Create(cc, TweenInfo.new(0.5), { Brightness = 0 }):Play()
			end
		end
	end

	local function applyFX()
		local show = not gfx.low and current ~= "Clear"
		fxPart.Parent = show and workspace or nil
		rain.Rate = current == "Thunderstorm" and 1400 or 900
		rain.Enabled = show and (current == "Rain" or current == "Thunderstorm")
		stars.Rate = 18
		stars.Enabled = show and (current == "Starlight" or current == "Meteor")
	end

	local function onWeather(first)
		local id = workspace:GetAttribute("Weather") or "Clear"
		if id == current and not first then return end
		current = id
		token += 1
		tweenTo(PROFILES[id] or base)
		applyFX()
		local W = Config.Weathers[id]
		if W and W.mutation and not first then
			local def = Config.WeatherMutations[W.mutation]
			toast(string.format(tr("%s %s! Animals in habitats may become %s (x%s 💰)."), W.icon, tr(W.name), tr(W.mutation), fmtMult(def.income)), "info")
		elseif id == "Clear" and not first then
			toast(tr("☀️ The weather cleared up."), "info")
		end
		if id == "Meteor" then task.spawn(meteorLoop, token) end
		if id == "Thunderstorm" then task.spawn(lightningLoop, token) end
	end
	workspace:GetAttributeChangedSignal("Weather"):Connect(function() onWeather(false) end)
	onWeather(true)

	-- liga/desliga os efeitos quando o modo gráfico leve muda
	local lastLow = gfx.low
	-- indicador abaixo do cronômetro: ícone, nome do clima e tempo restante
	local indicator = outlined(gui, "", 18, RGB(200, 230, 255), {
		Name = "WeatherIndicator", TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(16, 66), Size = UDim2.fromOffset(320, 24),
	})
	task.spawn(function()
		while true do
			if gfx.low ~= lastLow then
				lastLow = gfx.low
				applyFX()
			end
			local W = Config.Weathers[current]
			if W and current ~= "Clear" then
				local left = math.max(0, (workspace:GetAttribute("WeatherEnds") or 0) - workspace:GetServerTimeNow())
				indicator.Text = string.format("%s %s · %d:%02d", W.icon, tr(W.name), math.floor(left / 60), math.floor(left % 60))
				indicator.Visible = true
			else
				indicator.Visible = false
			end
			task.wait(0.5)
		end
	end)
end)()

-- Loja Zoo Decor & Builds: catálogo (abre pelo prompt do balcão) ----------------------
;(function() -- escopo próprio (limite de 200 locais por função)
	local shopPanel = makePanel("DecorShop", "🛍️ Zoo Decor & Builds", RGB(40, 170, 150), RGB(20, 100, 90), 640, 540)
	local shopTab = "Buildings"
	local TABS = { { "Buildings", "🏛️ Buildings", RGB(40, 170, 150), RGB(20, 100, 90) }, { "Props", "🪑 Props", C.blue, C.blueDark }, { "Nature", "🌸 Nature", C.orange, C.orangeDark } }
	local buildShop
	local function startBuilding(id)
		closePanels()
		request("GoHome", nil, true)
		decorCategory = Config.Decor[id].category
		decorItem = id
		decorRot = 0
		if tool == "decor" then buildToolPanel() else selectTool("decor") end
		toast(string.format(tr("Click your land to place: %s (R to rotate)"), tr(Config.Decor[id].name)), "info")
	end
	buildShop = function()
		local body = shopPanel.body
		clear(body)
		bodyText(body, "Buy and place buildings, props and nature on your land. You pay when you place it.", 14, C.muted)
		local tabsRow = row(body, 40)
		list(tabsRow, true, 8, true)
		for _, t in ipairs(TABS) do
			local on = shopTab == t[1]
			local b = chunky(tabsRow, { name = "Tab_" .. t[1], text = t[2], color = t[3], border = on and C.yellow or t[4], borderSize = on and 4 or 2, size = UDim2.fromOffset(180, 36), textSize = 16, radius = 9, studs = false, onClick = function()
				shopTab = t[1]
				buildShop()
			end })
			if not on then b.BackgroundTransparency = 0.25 end
		end
		local grid = new("Frame", { Name = "Items", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = nextOrder(), Parent = body })
		new("UIGridLayout", { CellSize = UDim2.fromOffset(142, 196), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
		for i, id in ipairs(Config.DecorOrder) do
			local def = Config.Decor[id]
			if def.category == shopTab then
				local card = new("Frame", { Name = id, BackgroundColor3 = C.creamDark, LayoutOrder = i, Parent = grid })
				corner(card, 12)
				stroke(card, C.creamEdge, 2, true)
				local pic = new("Frame", { BackgroundColor3 = RGB(200, 232, 214), Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 84), Parent = card })
				corner(pic, 9)
				preview(pic, DecorModels.Build(id, CFrame.new()), UDim2.fromScale(1, 1))
				local info = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 94), Size = UDim2.new(1, -16, 0, 60), Parent = card })
				list(info, false, 1)
				bodyText(info, def.name, 14, C.ink, { Font = FONT })
				local extra = def.appeal and string.format("  ·  ✨ +%d", def.appeal) or ""
				bodyText(info, string.format("%dx%d%s", def.size, def.size, extra), 12, C.muted)
				local canPay = state and state.coins >= def.cost
				local b = chunky(card, {
					name = "BuildButton", text = "💰 " .. fmt(def.cost), color = canPay and C.green or C.gray, border = canPay and C.greenDark or C.grayDark,
					size = UDim2.new(1, -12, 0, 34), position = UDim2.new(0, 6, 1, -40), studs = false, textSize = 17, radius = 9, borderSize = 2,
					onClick = function() startBuilding(id) end,
				})
			end
		end
	end
	shopPanel.onOpen = buildShop
	Localization.Changed:Connect(function() if shopPanel.isOpen then buildShop() end end)

	-- texto do prompt no idioma do jogador
	local function promptText()
		for _, d in ipairs(workspace.Map:GetDescendants()) do
			if d:IsA("ProximityPrompt") and d.Name == "DecorShopPrompt" then
				d.ActionText = tr("Open catalog")
				d.ObjectText = "Zoo Decor & Builds"
			end
		end
	end
	Localization.Changed:Connect(promptText)
	task.defer(promptText)
end)()

-- Expansão de lotes: placas e prompts traduzidos, comemoração ao desbloquear -------------------
;(function() -- escopo próprio (limite de 200 locais por função)
	local function wingName(id)
		return tr(Config.Wings[id] and Config.Wings[id].name or id)
	end
	local function refreshGates()
		local plots = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Plots")
		if not plots then return end
		local mine = myPlot()
		for _, plot in ipairs(plots:GetChildren()) do
			local folder = plot:FindFirstChild("Expansions")
			if folder then
				for _, gate in ipairs(folder:GetChildren()) do
					local id = gate:GetAttribute("Wing")
					local locked = gate:GetAttribute("Locked") ~= false
					local price = gate:GetAttribute("Price") or Config.WING_PRICES[1]
					local signText = locked and string.format("🔒 %s  ·  💰%s", wingName(id), fmt(price)) or string.format("✅ %s", wingName(id))
					for _, b in ipairs(gate:GetChildren()) do
						if b.Name == "SignBoard" and b:FindFirstChild("WingSign") then b.WingSign.Text.Text = signText end
					end
					local pp = gate:FindFirstChild("PromptPart")
					if pp then
						local bb = pp:FindFirstChild("WingBillboard")
						if bb then
							bb.Enabled = locked
							bb.Text.Text = string.format("🔒 %s\n💰 %s", wingName(id), fmt(price))
						end
						local prompt = pp:FindFirstChild("ExpansionPrompt")
						if prompt then
							-- só o dono do terreno vê o prompt de compra
							prompt.Enabled = locked and plot == mine
							prompt.ActionText = string.format(tr("Unlock (💰%s)"), fmt(price))
							prompt.ObjectText = wingName(id)
						end
					end
				end
			end
		end
	end
	task.spawn(function()
		while true do
			refreshGates()
			task.wait(0.5)
		end
	end)
	Localization.Changed:Connect(refreshGates)

	expansionCelebrate = function(id)
		SoundManager.Play("RareAdopt")
		toast(string.format(tr("🎉 %s unlocked! You can build there now."), wingName(id)), "success")
		refreshGates()
		if gfx.low then return end
		local plot = myPlot()
		local gate = plot and plot:FindFirstChild("Expansions") and plot.Expansions:FindFirstChild("Gate_" .. id)
		local arch = gate and gate:FindFirstChild("Arch")
		if arch then
			local e = Instance.new("ParticleEmitter")
			e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, RGB(255, 220, 80)), ColorSequenceKeypoint.new(0.5, RGB(120, 220, 120)), ColorSequenceKeypoint.new(1, RGB(120, 180, 255)) })
			e.LightEmission = 1; e.Size = NumberSequence.new(0.8, 0); e.Lifetime = NumberRange.new(1, 1.6)
			e.Speed = NumberRange.new(10, 16); e.SpreadAngle = Vector2.new(60, 60); e.Acceleration = Vector3.new(0, -14, 0)
			e.EmissionDirection = Enum.NormalId.Top; e.Enabled = false; e.Parent = arch
			e:Emit(60)
			game:GetService("Debris"):AddItem(e, 3)
		end
	end
end)()

-- Quests, ganhos offline e ZooDex ---------------------------------------------------------------
;(function() -- escopo próprio (limite de 200 locais por função)
	local stateClock = os.clock()
	local function serverNow() return state and state.serverTime and (state.serverTime + (os.clock() - stateClock)) or os.time() end
	local function fmtTime(sec)
		sec = math.max(0, math.floor(sec))
		if sec >= 3600 then return string.format("%dh %02dm", sec // 3600, (sec % 3600) // 60) end
		return string.format("%d:%02d", sec // 60, sec % 60)
	end

	-- Quests --------------------------------------------------------------------------
	local questsPanel = makePanel("Quests", "📜 Quests", C.orange, C.orangeDark, 470, 500)
	local questBadge = badge(questsButton, "!", C.green)
	local luckLabel
	local function questText(q)
		local def = Config.QuestTypes[q.type]
		local goal = q.type == "earn" and fmt(q.goal) or q.goal
		return string.format(tr(def.text), goal)
	end
	local function buildQuests()
		local body = questsPanel.body
		clear(body)
		if not state or not state.quests then return end
		bodyText(body, "Complete quests for coins or a luck boost. A new quest appears as soon as you claim one.", 14, C.muted)
		luckLabel = bodyText(body, "", 15, RGB(40, 130, 30), { Name = "LuckLabel" })
		for i, q in ipairs(state.quests) do
			local sec = section(body)
			sec.Name = "Quest" .. i
			bodyText(sec, "<b>" .. questText(q) .. "</b>", 16, C.ink)
			bar(sec, q.progress / q.goal, "", string.format("%s/%s", q.type == "earn" and fmt(q.progress) or q.progress, q.type == "earn" and fmt(q.goal) or q.goal))
			local reward = q.reward.kind == "luck" and string.format(tr("🎁 🍀 Luck boost (%d min): better rarity and mutations when adopting"), q.reward.minutes) or string.format(tr("🎁 💰 %s coins"), fmt(q.reward.amount))
			bodyText(sec, reward, 13, C.muted)
			local done = q.progress >= q.goal
			local b = smallButton(sec, done and "Claim" or "In progress", done and C.green or C.gray, done and C.greenDark or C.grayDark, 150, function()
				if done then
					local res = request("ClaimQuest", { index = i })
					if res and res.ok then SoundManager.Play("RareAdopt") end
				end
			end)
			b.Name = "ClaimButton"
		end
	end
	questsPanel.onOpen = buildQuests

	-- Ganhos offline --------------------------------------------------------------------
	local offlinePanel = makePanel("Offline", "🌙 Welcome back!", RGB(70, 80, 160), RGB(30, 34, 90), 420, 300)
	local offlineShown = false
	local function showOffline()
		local body = offlinePanel.body
		clear(body)
		bodyText(body, string.format(tr("While you were away for %s, your zoo kept earning:"), fmtTime(state.pendingOfflineSeconds or 0)), 15, C.ink)
		bodyText(body, "<b>💰 " .. fmt(state.pendingOffline) .. "</b>", 34, RGB(40, 130, 30), { Font = FONT, TextXAlignment = Enum.TextXAlignment.Center })
		bodyText(body, "Offline earnings count up to 6 hours at half speed.", 12, C.muted, { TextXAlignment = Enum.TextXAlignment.Center })
		local b = chunky(body, { name = "CollectButton", text = "Collect", color = C.green, border = C.greenDark, size = UDim2.new(1, 0, 0, 54), textSize = 28, onClick = function()
			local res = request("CollectOffline", nil, "all")
			if res and res.ok then
				SoundManager.Play("Coin")
				coinPop(fmt(state and state.pendingOffline or 0))
				toast(string.format(tr("+%s coins collected!"), fmt((state and state.pendingOffline) or 0)), "success")
			end
			offlinePanel.close()
		end })
		offlinePanel.open()
	end

	StateEvent.OnClientEvent:Connect(function(st)
		stateClock = os.clock()
		if not offlineShown and (st.pendingOffline or 0) > 0 then
			offlineShown = true
			task.delay(1, showOffline)
		end
		local any = false
		for _, q in ipairs(st.quests or {}) do if q.progress >= q.goal then any = true end end
		questBadge.Visible = any
		if questsPanel.isOpen then buildQuests() end
	end)
	task.spawn(function()
		while true do
			if luckLabel and luckLabel.Parent and state then
				local left = (state.luckUntil or 0) - serverNow()
				luckLabel.Text = left > 0 and string.format(tr("🍀 Luck boost active: %s"), fmtTime(left)) or ""
			end
			task.wait(0.5)
		end
	end)
	Localization.Changed:Connect(function() if questsPanel.isOpen then buildQuests() end end)

	-- ZooDex (dentro de Settings) -----------------------------------------------------------
	local MUT_ICON = { Giant = "⬆️", Golden = "🟡", Frost = "❄️", Rainbow = "🌈", Soaked = "💧", Electrified = "⚡", Starlight = "🌟", Cosmic = "🌌" }
	local MUTS = { "Giant", "Golden", "Frost", "Rainbow", "Soaked", "Electrified", "Starlight", "Cosmic" }
	buildZooDexView = function(body)
		local dex = state and state.dex or {}
		local seenCount, total = 0, #Config.SpeciesOrder
		for _, id in ipairs(Config.SpeciesOrder) do if dex[id] then seenCount += 1 end end
		bodyText(body, string.format(tr("Discovered: <b>%d/%d</b> animals · complete a biome for a permanent +10%% income"), seenCount, total), 14, C.muted)
		for _, biomeId in ipairs(Config.BiomeOrder) do
			local biome = Config.Biomes[biomeId]
			local have, count = 0, 0
			for _, id in ipairs(Config.SpeciesOrder) do
				if Config.Species[id].biome == biomeId then count += 1; if dex[id] then have += 1 end end
			end
			local complete = Config.DexBiomeComplete(dex, biomeId)
			local sec = section(body, string.format("%s %s  %d/%d  %s", biome.icon, tr(biome.name), have, count, complete and "✅ +10% 💰" or ""))
			sec.Name = "Dex_" .. biomeId
			local grid = new("Frame", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = nextOrder(), Parent = sec })
			new("UIGridLayout", { CellSize = UDim2.fromOffset(98, 132), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
			for i, id in ipairs(Config.SpeciesOrder) do
				if Config.Species[id].biome == biomeId then
					local seen = dex[id]
					local card = new("Frame", { Name = id, BackgroundColor3 = seen and cardColor(biome) or RGB(70, 70, 78), LayoutOrder = i, Parent = grid })
					corner(card, 10)
					local model = Builders.Animal(id)
					if not seen then
						-- silhueta: tudo preto e sem brilho
						for _, p in ipairs(model:GetDescendants()) do
							if p:IsA("BasePart") then p.Color = RGB(18, 18, 22); p.Material = Enum.Material.SmoothPlastic; p.Reflectance = 0 end
						end
					end
					local vf = preview(card, model, UDim2.new(1, 0, 0, 84))
					if not seen then vf.Ambient = RGB(0, 0, 0); vf.LightColor = RGB(0, 0, 0) end
					outlined(card, seen and tr(Config.Species[id].name) or "???", 13, C.white, { Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 0, 18), TextScaled = true })
					local icons = ""
					if seen then for _, m in ipairs(MUTS) do if seen[m] then icons ..= MUT_ICON[m] end end end
					outlined(card, icons, 12, C.white, { Position = UDim2.fromOffset(2, 104), Size = UDim2.new(1, -4, 0, 24), TextWrapped = true, TextScaled = true })
				end
			end
		end
	end
end)()

-- Rankings (totens da praça) e Visitar Zoológicos ------------------------------------------
;(function() -- escopo próprio (limite de 200 locais por função)
	local HttpService = game:GetService("HttpService")

	-- Totens: o servidor publica Entries/Scope como atributos; o painel é desenhado aqui, no idioma do jogador
	local BOARD = {
		Cash = { title = "🏆 Richest Zoos", color = RGB(255, 214, 90), value = function(v) return "💰 " .. fmt(v) end },
		Mutations = { title = "🧬 Most Mutations", color = RGB(214, 176, 255), value = function(v) return "🧬 " .. tostring(v) end },
	}
	local MEDAL = { RGB(255, 214, 70), RGB(220, 224, 232), RGB(230, 150, 90) }
	local surfaces = {}
	local function drawBoard(totem)
		local def = BOARD[totem.Name]
		local screen = totem:FindFirstChild("Screen")
		if not (def and screen) then return end
		local sg = surfaces[totem]
		if not sg then
			sg = Instance.new("SurfaceGui")
			sg.Name = "Leaderboard_" .. totem.Name
			sg.Adornee = screen
			sg.Face = Enum.NormalId.Front
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = 40
			sg.LightInfluence = 0
			sg.MaxDistance = 90
			sg.ResetOnSpawn = false
			sg.Parent = player:WaitForChild("PlayerGui")
			surfaces[totem] = sg
		end
		sg:ClearAllChildren()
		local entries = {}
		pcall(function() entries = HttpService:JSONDecode(totem:GetAttribute("Entries") or "[]") end)
		local frame = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = sg })
		new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), Parent = frame })
		outlined(frame, def.title, 34, def.color, { Size = UDim2.new(1, 0, 0, 46), TextScaled = true })
		outlined(frame, totem:GetAttribute("Scope") == "Global" and "Global Top 10" or "Server Top 10", 20, C.white, { Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 26) })
		if #entries == 0 then
			outlined(frame, "No zoos yet", 22, C.white, { Position = UDim2.fromOffset(0, 130), Size = UDim2.new(1, 0, 0, 30) })
		end
		for i, e in ipairs(entries) do
			local y = 82 + (i - 1) * 36
			outlined(frame, "#" .. i, 22, MEDAL[i] or C.white, { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(46, 32), TextXAlignment = Enum.TextXAlignment.Left })
			outlined(frame, tostring(e.name), 22, C.white, { Position = UDim2.fromOffset(46, y), Size = UDim2.new(1, -176, 0, 32), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
			outlined(frame, def.value(tonumber(e.value) or 0), 22, def.color, { Position = UDim2.new(1, -130, 0, y), Size = UDim2.fromOffset(130, 32), TextXAlignment = Enum.TextXAlignment.Right })
		end
	end
	task.spawn(function()
		local folder = workspace:WaitForChild("Map"):WaitForChild("Leaderboards", 30)
		if not folder then return end
		local function hook(totem)
			drawBoard(totem)
			totem:GetAttributeChangedSignal("Entries"):Connect(function() drawBoard(totem) end)
			totem:GetAttributeChangedSignal("Scope"):Connect(function() drawBoard(totem) end)
		end
		for _, t in ipairs(folder:GetChildren()) do hook(t) end
		folder.ChildAdded:Connect(hook)
		Localization.Changed:Connect(function()
			for t in pairs(surfaces) do drawBoard(t) end
		end)
	end)

	-- Visitar zoológicos: lista quem está no servidor, com Visitar e Curtir (1 curtida por dia por zoo)
	local BLUE, BLUE_D = RGB(60, 140, 230), RGB(20, 70, 140)
	local visitPanel = makePanel("Visit", "🧭 Visit Zoos", RGB(80, 170, 90), RGB(30, 90, 40), 440, 480)
	local buildVisit
	buildVisit = function()
		local body = visitPanel.body
		clear(body)
		bodyText(body, "Visit other zoos in this server and leave a like! ❤️", 14, C.muted)
		local others = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player then table.insert(others, p) end
		end
		table.sort(others, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
		if #others == 0 then
			bodyText(body, "Nobody else is here yet. Invite your friends!", 16, C.ink)
		end
		for _, p in ipairs(others) do
			local sec = section(body)
			sec.Name = "Zoo_" .. p.UserId
			bodyText(sec, string.format(tr("<b>%s's Zoo</b>  ❤️ %d"), p.DisplayName, p:GetAttribute("ZooLikes") or 0), 16, C.ink)
			local r = row(sec, 36)
			list(r, true, 8)
			local visit = smallButton(r, "Visit", BLUE, BLUE_D, 130, function()
				local res = request("Visit", { userId = p.UserId })
				if res and res.ok then visitPanel.close() end
			end)
			visit.Name = "VisitZoo"
			local liked = state and state.likesGiven and state.likesGiven[tostring(p.UserId)] == state.today
			local like = smallButton(r, liked and "Liked ✓" or "❤️ Like", liked and C.gray or C.red, liked and C.grayDark or C.redDark, 150, function()
				if liked then return end
				local res = request("Like", { userId = p.UserId })
				if res and res.ok then SoundManager.Play("Coin") end
			end)
			like.Name = "LikeZoo"
		end
	end
	visitPanel.onOpen = buildVisit
	local function refreshIfOpen() if visitPanel.isOpen then buildVisit() end end
	local function watch(p)
		p:GetAttributeChangedSignal("ZooLikes"):Connect(refreshIfOpen)
		refreshIfOpen()
	end
	for _, p in ipairs(Players:GetPlayers()) do watch(p) end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function() task.defer(refreshIfOpen) end)
	StateEvent.OnClientEvent:Connect(function() task.defer(refreshIfOpen) end)
	Localization.Changed:Connect(refreshIfOpen)
end)()

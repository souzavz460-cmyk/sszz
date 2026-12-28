-- Sousa Mods UI v2 · Luau puro · foco mobile
-- Layout: barra lateral + cabeçalho + controles (conforme a referência)
-- Preservados: track, unload, makeDraggable, validarKey, abrirPainel
-- [FIX] Bloco "VALIDAÇÃO + ABRIR PAINEL" restaurado no fim do script.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local OLD_NAME = "SousaModsUI"
local oldGui = playerGui:FindFirstChild(OLD_NAME)
if oldGui then
	oldGui:Destroy()
end

-- =====================
-- AJUSTES RÁPIDOS (cores, tamanhos, fonte)
-- =====================
local THEME = {
	window    = Color3.fromRGB(8, 12, 28),     -- fundo do painel
	sidebar   = Color3.fromRGB(4, 8, 21),
	bg        = Color3.fromRGB(2, 3, 12),      -- cabeçalho e aba ativa
	card      = Color3.fromRGB(22, 28, 45),    -- dropdowns e botões
	cardHover = Color3.fromRGB(34, 42, 66),
	stroke    = Color3.fromRGB(38, 46, 72),
	text      = Color3.fromRGB(228, 231, 238),
	muted     = Color3.fromRGB(126, 134, 158),
	accent    = Color3.fromRGB(240, 52, 10),   -- vermelho da referência
	purple    = Color3.fromRGB(139, 86, 255),
	danger    = Color3.fromRGB(235, 70, 90),
	success   = Color3.fromRGB(94, 224, 148),
}

local LAYOUT = {
	width = 440, height = 352,
	compactWidth = 372, compactHeight = 296,
	sidebar = 82, tabHeight = 64,
}

local FAMILY = Font.fromEnum(Enum.Font.RobotoCondensed).Family
local FONT = {
	regular = Font.new(FAMILY, Enum.FontWeight.Regular),
	bold = Font.new(FAMILY, Enum.FontWeight.Bold),
}
local WHITE = Color3.new(1, 1, 1)

-- =====================
-- BASE (lógica preservada)
-- =====================
local alive = true
local connections = {}

local function track(conn)
	table.insert(connections, conn)
	return conn
end

local function trim(s)
	return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Substitua aqui pela sua validação real (ex: lista/API externa)
local function validarKey(input)
	local k = trim(input)
	if #k == 0 then
		return false, "Digite uma key antes de validar."
	end
	return true, "Key aceita."
end

-- =====================
-- HELPERS VISUAIS
-- =====================
local function make(className, props, parent)
	local obj = Instance.new(className)
	for k, v in pairs(props) do
		obj[k] = v
	end
	if parent then
		obj.Parent = parent
	end
	return obj
end

local function with(defaults, props)
	for k, v in pairs(props or {}) do
		defaults[k] = v
	end
	return defaults
end

local function frame(parent, props)
	return make("Frame", with({ BorderSizePixel = 0 }, props), parent)
end

local function button(parent, props)
	return make("TextButton", with({
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = THEME.card,
		FontFace = FONT.regular,
	}, props), parent)
end

local function label(parent, text, props)
	return make("TextLabel", with({
		Text = text,
		BackgroundTransparency = 1,
		TextColor3 = THEME.text,
		FontFace = FONT.regular,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, props), parent)
end

local function addCorner(parent, radius)
	return make("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, parent)
end

local function addStroke(parent, color, thickness, transparency)
	return make("UIStroke", {
		Color = color or THEME.stroke,
		Thickness = thickness or 1,
		Transparency = transparency or 0.6,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

local function addGradient(parent, color1, color2, rotation)
	return make("UIGradient", {
		Color = ColorSequence.new(color1, color2),
		Rotation = rotation or 90,
	}, parent)
end

local function tween(obj, time, goal, style, direction)
	TweenService:Create(obj, TweenInfo.new(
		time,
		style or Enum.EasingStyle.Quad,
		direction or Enum.EasingDirection.Out
	), goal):Play()
end

-- =====================
-- SCREENGUI + UNLOAD
-- =====================
local screenGui = make("ScreenGui", {
	Name = OLD_NAME,
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 50,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local function unload()
	if not alive then return end
	alive = false
	for i = #connections, 1, -1 do
		local c = connections[i]
		if c and c.Connected then
			c:Disconnect()
		end
		connections[i] = nil
	end
	if screenGui and screenGui.Parent then
		screenGui:Destroy()
	end
end

track(screenGui.Destroying:Connect(unload))

-- Arrasto seguro (lógica do Gemini mantida)
local function makeDraggable(handle, target, onTap)
	handle.Active = true
	local dragging = false
	local moved = false
	local activeInput = nil
	local startPos = nil
	local startFramePos = nil

	track(handle.InputBegan:Connect(function(input)
		if not alive then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			activeInput = input
			startPos = input.Position
			startFramePos = target.Position
		end
	end))

	track(UserInputService.InputChanged:Connect(function(input)
		if not alive or not dragging then return end
		if input == activeInput
			or (input.UserInputType == Enum.UserInputType.MouseMovement
				and activeInput.UserInputType == Enum.UserInputType.MouseButton1) then
			local delta = input.Position - startPos
			if delta.Magnitude > 8 then
				moved = true
			end
			target.Position = UDim2.new(
				startFramePos.X.Scale,
				startFramePos.X.Offset + delta.X,
				startFramePos.Y.Scale,
				startFramePos.Y.Offset + delta.Y
			)
		end
	end))

	track(UserInputService.InputEnded:Connect(function(input)
		if not alive or not dragging then return end
		if input == activeInput then
			dragging = false
			activeInput = nil
			if not moved and onTap then
				onTap()
			end
		end
	end))
end

-- =====================
-- TOQUE (um só InputEnded solta botões e sliders)
-- =====================
local releases = {}
local sliding = nil

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

local function onHold(obj, down, up)
	track(obj.InputBegan:Connect(function(input)
		if alive and isPress(input) then
			releases[input] = releases[input] or {}
			table.insert(releases[input], up)
			down(input)
		end
	end))
end

track(UserInputService.InputEnded:Connect(function(input)
	local list = releases[input]
	if list then
		releases[input] = nil
		if alive then
			for _, up in ipairs(list) do up() end
		end
	end
end))

track(UserInputService.InputChanged:Connect(function(input)
	if not alive or not sliding then return end
	if input == sliding.input
		or (input.UserInputType == Enum.UserInputType.MouseMovement
			and sliding.input.UserInputType == Enum.UserInputType.MouseButton1) then
		sliding.move(input.Position.X)
	end
end))

local function pressColor(obj, normal, pressed)
	onHold(obj, function()
		tween(obj, 0.08, { BackgroundColor3 = pressed })
	end, function()
		tween(obj, 0.2, { BackgroundColor3 = normal })
	end)
end

local function pressScale(obj)
	local scale = make("UIScale", {}, obj)
	onHold(obj, function()
		tween(scale, 0.08, { Scale = 0.92 })
	end, function()
		tween(scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
end

-- =====================
-- JANELA E ÍCONES (desenhados, sem assets)
-- =====================
local function makeWindow(name, width, height)
	local root = frame(screenGui, {
		Name = name,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width, height),
	})
	for i, alpha in ipairs({ 0.72, 0.86 }) do
		local shadow = frame(root, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 3),
			Size = UDim2.new(1, i * 10, 1, i * 10),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = alpha,
		})
		addCorner(shadow, 14 + i * 5)
	end
	local body = frame(root, {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		Active = true,
		ZIndex = 2,
	})
	addCorner(body, 14)
	addGradient(body, THEME.window, THEME.sidebar, 90)
	addStroke(body, THEME.stroke, 1, 0.2)
	return root, body, make("UIScale", {}, root)
end

-- kind: "grid", "eye", "box" ou "gear"
local function makeIcon(kind, parent, props)
	local box = frame(parent, with({
		Size = UDim2.fromOffset(22, 22),
		BackgroundTransparency = 1,
	}, props))
	local fills, lines = {}, {}

	local function shape(x, y, w, h, radius, outline)
		local f = frame(box, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x / 22, y / 22),
			Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = THEME.muted,
			BackgroundTransparency = outline and 1 or 0,
		})
		addCorner(f, radius)
		if outline then
			table.insert(lines, addStroke(f, THEME.muted, 1.6, 0))
		else
			table.insert(fills, f)
		end
	end

	if kind == "grid" then
		for _, x in ipairs({ 6, 16 }) do
			for _, y in ipairs({ 6, 16 }) do
				shape(x, y, 6, 6, 2, true)
			end
		end
	elseif kind == "eye" then
		shape(11, 11, 18, 12, 6, true)
		shape(11, 11, 6, 6, 3, false)
	elseif kind == "box" then
		shape(11, 11, 14, 16, 3, true)
		shape(11, 9, 14, 2, 0, false)
		shape(11, 6, 2, 5, 0, false)
	else
		shape(11, 11, 10, 10, 5, true)
		for i = 0, 7 do
			local a = math.rad(i * 45)
			shape(11 + math.cos(a) * 8, 11 + math.sin(a) * 8, 3, 3, 1, false)
		end
	end

	local function paint(color)
		for _, f in ipairs(fills) do f.BackgroundColor3 = color end
		for _, s in ipairs(lines) do s.Color = color end
	end
	return box, paint
end

-- =====================
-- COMPONENTES
-- =====================
local closeDropdown = nil

local function addToggle(page, text, default, callback)
	local state = default == true
	local row = button(page, {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
		LayoutOrder = #page:GetChildren(),
	})
	addCorner(row, 6)

	local switch = frame(row, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.fromOffset(46, 26),
		BackgroundColor3 = THEME.card,
	})
	addCorner(switch, 13)
	addStroke(switch, THEME.stroke, 1, 0.2)

	local onFill = frame(switch, {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = state and 0 or 1,
	})
	addCorner(onFill, 13)
	addGradient(onFill, THEME.purple, THEME.accent, 0)

	local knob = frame(switch, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, state and 23 or 3, 0.5, 0),
		Size = UDim2.fromOffset(20, 20),
		BackgroundColor3 = state and WHITE or THEME.muted,
		ZIndex = 2,
	})
	addCorner(knob, 10)

	label(row, text, {
		Position = UDim2.fromOffset(60, 0),
		Size = UDim2.new(1, -62, 1, 0),
	})

	onHold(row, function()
		tween(row, 0.08, { BackgroundTransparency = 0.4 })
	end, function()
		tween(row, 0.25, { BackgroundTransparency = 1 })
	end)

	track(row.Activated:Connect(function()
		state = not state
		tween(knob, 0.22, {
			Position = UDim2.new(0, state and 23 or 3, 0.5, 0),
			BackgroundColor3 = state and WHITE or THEME.muted,
		}, Enum.EasingStyle.Back)
		tween(onFill, 0.16, { BackgroundTransparency = state and 0 or 1 })
		if callback then callback(state) end
	end))
end

local function addDropdown(page, text, options, default, callback)
	local ITEM, CLOSED = 40, 64
	local selected = default or options[1]
	local open = false

	local holder = frame(page, {
		Size = UDim2.new(1, 0, 0, CLOSED),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		LayoutOrder = #page:GetChildren(),
	})
	label(holder, text, { Position = UDim2.fromOffset(2, 0), Size = UDim2.new(1, -2, 0, 16) })

	local box = button(holder, { Position = UDim2.fromOffset(1, 19), Size = UDim2.new(1, -2, 0, 44) })
	addCorner(box, 6)
	addStroke(box, THEME.stroke, 1, 0.5)
	pressColor(box, THEME.card, THEME.cardHover)

	local current = label(box, selected, {
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -44, 1, 0),
	})

	local function dotPos(i, up)
		return UDim2.new(1, -20 + i, 0.5, (up and -1 or 1) * (2 - math.abs(i)))
	end
	local dots = {}
	for i = -4, 4 do
		dots[i] = frame(box, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = dotPos(i, false),
			Size = UDim2.fromOffset(2, 2),
			BackgroundColor3 = THEME.muted,
		})
	end

	local list = frame(holder, {
		Position = UDim2.fromOffset(1, CLOSED + 3),
		Size = UDim2.new(1, -2, 0, #options * ITEM),
		BackgroundColor3 = THEME.card,
	})
	addCorner(list, 6)

	local setOpen
	local function close() setOpen(false) end

	function setOpen(value)
		if open == value then return end
		open = value
		if value then
			if closeDropdown then closeDropdown() end
			closeDropdown = close
		elseif closeDropdown == close then
			closeDropdown = nil
		end
		local height = value and CLOSED + 4 + #options * ITEM or CLOSED
		tween(holder, 0.22, { Size = UDim2.new(1, 0, 0, height) }, Enum.EasingStyle.Quint)
		for i, dot in pairs(dots) do
			tween(dot, 0.18, { Position = dotPos(i, value) })
		end
	end

	local items = {}
	for i, option in ipairs(options) do
		local item = button(list, {
			Position = UDim2.fromOffset(0, (i - 1) * ITEM),
			Size = UDim2.new(1, 0, 0, ITEM),
			BackgroundColor3 = THEME.cardHover,
			BackgroundTransparency = 1,
		})
		addCorner(item, 6)
		local itemText = label(item, option, {
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.new(1, -16, 1, 0),
			TextColor3 = option == selected and THEME.accent or THEME.muted,
		})
		items[option] = itemText

		onHold(item, function()
			tween(item, 0.08, { BackgroundTransparency = 0 })
		end, function()
			tween(item, 0.2, { BackgroundTransparency = 1 })
		end)

		track(item.Activated:Connect(function()
			if items[selected] then items[selected].TextColor3 = THEME.muted end
			selected = option
			itemText.TextColor3 = THEME.accent
			current.Text = option
			setOpen(false)
			if callback then callback(option) end
		end))
	end

	track(box.Activated:Connect(function()
		setOpen(not open)
	end))
end

local function addSlider(page, text, minVal, maxVal, default, step, suffix, callback)
	local RADIUS = 9
	local decimals = #(tostring(step):match("%.(%d+)") or "")
	local value = math.clamp(default, minVal, maxVal)

	local row = frame(page, {
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundTransparency = 1,
		LayoutOrder = #page:GetChildren(),
	})
	local title = label(row, "", {
		Position = UDim2.fromOffset(2, 0),
		Size = UDim2.new(1, -2, 0, 18),
		RichText = true,
	})
	local bar = button(row, {
		Position = UDim2.fromOffset(0, 20),
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
	})
	local rail = frame(bar, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 4),
		BackgroundColor3 = THEME.card,
	})
	addCorner(rail, 2)
	local fill = frame(rail, { BackgroundColor3 = WHITE })
	addCorner(fill, 2)
	addGradient(fill, Color3.fromRGB(190, 32, 8), THEME.accent, 0)

	local knob = frame(bar, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = THEME.window,
		ZIndex = 2,
	})
	addCorner(knob, 8)
	addStroke(knob, THEME.accent, 5, 0)
	local knobScale = make("UIScale", {}, knob)

	local function render(instant)
		local rel = (value - minVal) / (maxVal - minVal)
		local offset = math.floor(RADIUS - 2 * RADIUS * rel + 0.5)
		local fillSize = UDim2.new(rel, offset, 1, 0)
		local knobPos = UDim2.new(rel, offset, 0.5, 0)
		if instant then
			fill.Size, knob.Position = fillSize, knobPos
		else
			tween(fill, 0.08, { Size = fillSize })
			tween(knob, 0.08, { Position = knobPos })
		end
		title.Text = string.format(
			'%s  <font color="#%s">%.' .. decimals .. 'f%s</font>',
			text, THEME.accent:ToHex(), value, suffix
		)
	end

	local function move(x)
		local width = math.max(bar.AbsoluteSize.X - 2 * RADIUS, 1)
		local rel = math.clamp((x - bar.AbsolutePosition.X - RADIUS) / width, 0, 1)
		local steps = math.floor(rel * (maxVal - minVal) / step + 0.5)
		local newValue = math.clamp(minVal + steps * step, minVal, maxVal)
		if newValue ~= value then
			value = newValue
			render(false)
			if callback then callback(value) end
		end
	end

	onHold(bar, function(input)
		page.ScrollingEnabled = false
		sliding = { input = input, move = move }
		tween(knobScale, 0.1, { Scale = 1.3 })
		move(input.Position.X)
	end, function()
		page.ScrollingEnabled = true
		if sliding and sliding.move == move then sliding = nil end
		tween(knobScale, 0.18, { Scale = 1 })
	end)

	render(true)
end

local function addButton(page, text, color, callback)
	local b = button(page, {
		Size = UDim2.new(1, 0, 0, 44),
		Text = text,
		TextColor3 = color,
		TextSize = 16,
		FontFace = FONT.bold,
		LayoutOrder = #page:GetChildren(),
	})
	addCorner(b, 6)
	addStroke(b, color, 1, 0.55)
	pressColor(b, THEME.card, THEME.cardHover)
	track(b.Activated:Connect(callback))
end

-- =====================
-- 1. TELA DE KEY
-- =====================
local keyFrame, keyBody, keyScale = makeWindow("KeyFrame", 320, 216)
keyFrame.ZIndex = 3

local keyHeader = frame(keyBody, { Size = UDim2.new(1, 0, 0, 60), BackgroundTransparency = 1 })
label(keyHeader, "SOUSA MODS", {
	Position = UDim2.fromOffset(18, 12),
	Size = UDim2.new(1, -70, 0, 22),
	FontFace = FONT.bold,
	TextSize = 20,
	TextColor3 = THEME.accent,
})
label(keyHeader, "Insira sua key para continuar", {
	Position = UDim2.fromOffset(18, 36),
	Size = UDim2.new(1, -70, 0, 16),
	TextSize = 14,
	TextColor3 = THEME.muted,
})

local keyCloseBtn = button(keyHeader, {
	Position = UDim2.new(1, -48, 0, 11),
	Size = UDim2.fromOffset(38, 38),
	Text = "×",
	TextSize = 24,
	TextColor3 = THEME.muted,
})
addCorner(keyCloseBtn, 8)
pressColor(keyCloseBtn, THEME.card, THEME.cardHover)
track(keyCloseBtn.Activated:Connect(unload))
makeDraggable(keyHeader, keyFrame)

local inputWrap = frame(keyBody, {
	Position = UDim2.fromOffset(18, 66),
	Size = UDim2.new(1, -36, 0, 46),
	BackgroundColor3 = THEME.card,
})
addCorner(inputWrap, 8)
local inputStroke = addStroke(inputWrap, THEME.stroke, 1, 0.2)

local keyBox = make("TextBox", {
	Position = UDim2.fromOffset(12, 0),
	Size = UDim2.new(1, -24, 1, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ClearTextOnFocus = false,
	Text = "",
	PlaceholderText = "Cole sua key aqui...",
	PlaceholderColor3 = THEME.muted,
	TextColor3 = THEME.text,
	FontFace = FONT.regular,
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left,
}, inputWrap)

track(keyBox.Focused:Connect(function()
	tween(inputStroke, 0.15, { Color = THEME.accent, Transparency = 0 })
end))
track(keyBox.FocusLost:Connect(function()
	tween(inputStroke, 0.15, { Color = THEME.stroke, Transparency = 0.2 })
end))

local statusLabel = label(keyBody, "Aguardando...", {
	Position = UDim2.fromOffset(18, 118),
	Size = UDim2.new(1, -36, 0, 18),
	TextSize = 13,
	TextColor3 = THEME.muted,
})

local validateBtn = button(keyBody, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 1, -39),
	Size = UDim2.new(1, -36, 0, 46),
	BackgroundColor3 = WHITE,
})
addCorner(validateBtn, 8)
addGradient(validateBtn, THEME.purple, THEME.accent, 0)
label(validateBtn, "Validar", {
	Size = UDim2.fromScale(1, 1),
	FontFace = FONT.bold,
	TextSize = 17,
	TextColor3 = WHITE,
	TextXAlignment = Enum.TextXAlignment.Center,
})
pressScale(validateBtn)

-- =====================
-- 2. BOLHA FLUTUANTE
-- =====================
local bubble = button(screenGui, {
	Name = "Bubble",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, 44, 0.5, 0),
	Size = UDim2.fromOffset(56, 56),
	BackgroundColor3 = THEME.window,
	Text = "SM",
	TextColor3 = THEME.text,
	TextSize = 20,
	FontFace = FONT.bold,
	Visible = false,
	ZIndex = 5,
})
addCorner(bubble, 100)
addGradient(addStroke(bubble, WHITE, 2.5, 0), THEME.purple, THEME.accent, 45)

local glow = frame(bubble, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, 8, 1, 8),
	BackgroundTransparency = 1,
})
addCorner(glow, 100)
addStroke(glow, THEME.purple, 4, 0.72)
pressScale(bubble)

-- =====================
-- 3. PAINEL PRINCIPAL
-- =====================
local mainFrame, mainBody, mainScale = makeWindow("MainFrame", LAYOUT.width, LAYOUT.height)
mainFrame.ZIndex = 2
mainFrame.Visible = false

local SIDE = LAYOUT.sidebar
local sidebar = frame(mainBody, { Size = UDim2.new(0, SIDE, 1, 0), BackgroundColor3 = THEME.sidebar })
addCorner(sidebar, 14)
frame(sidebar, {
	Position = UDim2.new(1, -14, 0, 0),
	Size = UDim2.new(0, 14, 1, 0),
	BackgroundColor3 = THEME.sidebar,
})
frame(mainBody, {
	Position = UDim2.fromOffset(SIDE, 0),
	Size = UDim2.new(0, 1, 1, 0),
	BackgroundColor3 = THEME.stroke,
	BackgroundTransparency = 0.55,
})

local tabList = make("ScrollingFrame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 0,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	CanvasSize = UDim2.fromOffset(0, 0),
	ZIndex = 2,
}, sidebar)

local indicator = frame(tabList, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 17),
	Size = UDim2.fromOffset(3, 46),
	BackgroundColor3 = THEME.accent,
	ZIndex = 3,
})
addCorner(indicator, 2)

local brand = label(sidebar, "SOUSA\nMODS", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -10),
	Size = UDim2.new(1, 0, 0, 28),
	FontFace = FONT.bold,
	TextSize = 12,
	TextColor3 = THEME.muted,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 2,
})

local header = frame(mainBody, {
	Position = UDim2.fromOffset(SIDE + 11, 10),
	Size = UDim2.new(1, -(SIDE + 21), 0, 46),
	BackgroundTransparency = 1,
})
local headerCard = frame(header, { Size = UDim2.new(1, -84, 1, 0), BackgroundColor3 = THEME.bg })
addCorner(headerCard, 8)
addStroke(headerCard, THEME.stroke, 1, 0.45)
local headerTitle = label(headerCard, "", {
	Position = UDim2.fromOffset(40, 0),
	Size = UDim2.new(0, 78, 1, 0),
	FontFace = FONT.bold,
	TextSize = 16,
	TextColor3 = THEME.accent,
})
local headerDivider = frame(headerCard, {
	Position = UDim2.fromOffset(121, 13),
	Size = UDim2.fromOffset(1, 20),
	BackgroundColor3 = THEME.stroke,
})
local headerDesc = label(headerCard, "", {
	Position = UDim2.fromOffset(130, 0),
	Size = UDim2.new(1, -136, 1, 0),
	TextSize = 13,
	TextWrapped = true,
})
makeDraggable(headerCard, mainFrame)

local function windowButton(text, x, color)
	local b = button(header, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, x, 0.5, 0),
		Size = UDim2.fromOffset(38, 38),
		Text = text,
		TextSize = 24,
		TextColor3 = color,
	})
	addCorner(b, 8)
	pressColor(b, THEME.card, THEME.cardHover)
	pressScale(b)
	return b
end
local minBtn = windowButton("−", -61, THEME.muted)
local unloadBtn = windowButton("×", -19, THEME.accent)

local pages = frame(mainBody, {
	Position = UDim2.fromOffset(SIDE + 1, 64),
	Size = UDim2.new(1, -(SIDE + 1), 1, -70),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
})

-- =====================
-- ABAS
-- =====================
local tabs = {}
local tabCount = 0
local currentTab = nil

local function selectTab(name)
	local tab = tabs[name]
	if not alive or not tab or tab == currentTab then return end
	currentTab = tab
	if closeDropdown then closeDropdown() end

	for _, t in pairs(tabs) do
		local on = t == tab
		t.page.Visible = on
		t.headerIcon.Visible = on
		t.title.TextColor3 = on and THEME.text or THEME.muted
		t.paint(on and THEME.text or THEME.muted)
		tween(t.button, 0.15, { BackgroundTransparency = on and 0 or 1 })
	end

	tween(indicator, 0.25, { Position = UDim2.new(1, 0, 0, tab.y + 9) }, Enum.EasingStyle.Quint)
	headerTitle.Text = string.upper(name)
	headerDesc.Text = tab.desc
	tab.page.Position = UDim2.fromOffset(0, 14)
	tween(tab.page, 0.22, { Position = UDim2.fromOffset(0, 0) })
end

local function createTab(name, icon, desc)
	local y = 8 + tabCount * LAYOUT.tabHeight
	tabCount = tabCount + 1

	local tabBtn = button(tabList, {
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, LAYOUT.tabHeight),
		BackgroundColor3 = THEME.bg,
		BackgroundTransparency = 1,
		ZIndex = 2,
	})
	local _, paint = makeIcon(icon, tabBtn, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
	})
	local title = label(tabBtn, name, {
		Position = UDim2.fromOffset(0, 38),
		Size = UDim2.new(1, 0, 0, 16),
		TextSize = 14,
		TextColor3 = THEME.muted,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local headerIcon, paintHeader = makeIcon(icon, headerCard, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 11, 0.5, 0),
		Visible = false,
	})
	paintHeader(THEME.accent)

	local page = make("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = THEME.muted,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, pages)
	make("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, page)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 2),
		PaddingBottom = UDim.new(0, 8),
	}, page)

	tabs[name] = {
		y = y, desc = desc, page = page, button = tabBtn,
		title = title, paint = paint, headerIcon = headerIcon,
	}
	tabList.CanvasSize = UDim2.fromOffset(0, y + LAYOUT.tabHeight + 4)
	track(tabBtn.Activated:Connect(function()
		selectTab(name)
	end))
	return page
end

-- =====================
-- RESPONSIVO, ABRIR E FECHAR
-- =====================
local compact = false

local function fitWindow(recenter)
	local screen = screenGui.AbsoluteSize
	if screen.X < 1 then return end
	local w = math.min(compact and LAYOUT.compactWidth or LAYOUT.width, screen.X - 16)
	local h = math.min(compact and LAYOUT.compactHeight or LAYOUT.height, screen.Y - 24)

	tween(mainFrame, 0.2, { Size = UDim2.fromOffset(w, h) })
	headerDesc.Visible = w >= 400
	headerDivider.Visible = w >= 400
	brand.Visible = h >= 310

	if recenter then
		mainFrame.Position = UDim2.fromScale(0.5, 0.5)
		bubble.Position = UDim2.new(0, 44, 0.5, 0)
	end
end

track(screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	fitWindow(true)
end))

local panelOpen = false
local panelToken = 0

track(mainFrame:GetPropertyChangedSignal("Visible"):Connect(function()
	if alive and mainFrame.Visible then
		panelOpen = true
		mainScale.Scale = 0.9
		tween(mainScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end))

local function setPanel(open)
	if not alive or open == panelOpen then return end
	panelOpen = open
	panelToken = panelToken + 1
	local token = panelToken

	if open then
		mainFrame.Visible = true
		tween(mainScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	else
		tween(mainScale, 0.14, { Scale = 0.85 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.14, function()
			if alive and token == panelToken then
				mainFrame.Visible = false
			end
		end)
	end
end

track(minBtn.Activated:Connect(function()
	setPanel(false)
end))
track(unloadBtn.Activated:Connect(unload))
makeDraggable(bubble, bubble, function()
	setPanel(not panelOpen)
end)

-- =====================
-- CONTEÚDO DAS ABAS (apenas visual)
-- =====================

local aimbot = createTab("Aimbot", "grid", "Em manutenção.")
addButton(aimbot, "Temporariamente indisponível", THEME.muted, function() end)

local trig = createTab("Trigger", "grid", "Controles de disparo.")
addToggle(trig, "Ativar Triggerbot", false, function(on) end)
addSlider(trig, "Delay antes do tiro", 0, 0.5, 0.05, 0.01, "s", function(v) end)
addSlider(trig, "Cliques por segundo", 1, 20, 8, 1, "", function(v) end)
addSlider(trig, "Distância máxima", 50, 1500, 600, 10, " studs", function(v) end)
addToggle(trig, "Só com Tool equipada", true, function(on) end)
addDropdown(trig, "Método de disparo", { "Tool", "Click" }, "Tool", function(opt) end)
addToggle(trig, "Ignorar aliados", true, function(on) end)
addToggle(trig, "Ignorar ForceField", true, function(on) end)
addToggle(trig, "Ignorar amigos", false, function(on) end)
addSlider(trig, "Distância do alvo", 0, 50000, 0, 250, " studs", function(v) end)
addToggle(trig, "Ativar Caça automática", false, function(on) end)
addSlider(trig, "Tempo por alvo", 1, 15, 4, 0.5, "s", function(v) end)
addSlider(trig, "Distância do teleport", 3, 30, 6, 1, " studs", function(v) end)

local silent = createTab("Silent", "grid", "Seleção e FOV.")
addToggle(silent, "Ativar Silent", false, function(on) end)
addDropdown(silent, "Parte do corpo", { "Head", "Neck", "Chest", "Root", "Closest" }, "Head", function(opt) end)
addSlider(silent, "FOV", 20, 800, 200, 10, "px", function(v) end)
addDropdown(silent, "Centro do FOV", { "Screen", "Mouse" }, "Screen", function(opt) end)
addSlider(silent, "Chance de acerto", 1, 100, 100, 1, "%", function(v) end)
addSlider(silent, "Predição", 0, 0.4, 0, 0.01, "s", function(v) end)
addToggle(silent, "Checar parede", true, function(on) end)
addToggle(silent, "Mostrar círculo de FOV", true, function(on) end)
addToggle(silent, "Marcador no alvo", true, function(on) end)

local esp = createTab("ESP", "eye", "Elementos na tela.")
addToggle(esp, "Ativar ESP", false, function(on) end)
addSlider(esp, "Distância máxima", 0, 50000, 0, 250, " studs", function(v) end)
addSlider(esp, "Tamanho do texto", 10, 20, 13, 1, "px", function(v) end)
addToggle(esp, "Mostrar aliados", true, function(on) end)
addToggle(esp, "Box", true, function(on) end)
addDropdown(esp, "Estilo do box", { "Corners", "Full" }, "Corners", function(opt) end)
addToggle(esp, "Barra de vida", true, function(on) end)
addToggle(esp, "Nome", true, function(on) end)
addToggle(esp, "Distância", true, function(on) end)
addToggle(esp, "Tracer", false, function(on) end)
addDropdown(esp, "Origem do tracer", { "Bottom", "Center", "Top" }, "Bottom", function(opt) end)
addToggle(esp, "Skeleton", false, function(on) end)
addToggle(esp, "Chams (Highlight)", false, function(on) end)
addToggle(esp, "Usar cor do time", false, function(on) end)
addToggle(esp, "Mudar cor se visível", false, function(on) end)

local mover = createTab("Mover", "box", "Movimento e posição.")
addToggle(mover, "Ativar Fly", false, function(on) end)
addDropdown(mover, "Modo do Fly", { "Híbrido", "Livre" }, "Híbrido", function(opt) end)
addToggle(mover, "Botões ▲ ▼ na tela", true, function(on) end)
addSlider(mover, "Vel. vertical (Híbrido)", 5, 150, 40, 5, "", function(v) end)
addToggle(mover, "Pairar sem cair", true, function(on) end)
addSlider(mover, "Velocidade do Fly (Livre)", 10, 300, 80, 5, "", function(v) end)
addDropdown(mover, "Direção do voo", { "Camera", "Horizontal" }, "Camera", function(opt) end)
addToggle(mover, "Alinhar com a câmera", true, function(on) end)
addToggle(mover, "Ativar Speed", false, function(on) end)
addDropdown(mover, "Modo da velocidade", { "WalkSpeed", "Velocity" }, "WalkSpeed", function(opt) end)
addSlider(mover, "Velocidade alvo", 16, 250, 60, 1, "", function(v) end)
addSlider(mover, "Rampa de aceleração", 0, 3, 0, 0.1, "s", function(v) end)
addSlider(mover, "Multiplicador sprint", 1, 3, 1.5, 0.1, "x", function(v) end)
addButton(mover, "Teleportar mais próximo", THEME.text, function() end)

local armas = createTab("Armas", "box", "Combate e Tools.")
addToggle(armas, "Anti-recoil", false, function(on) end)
addSlider(armas, "Força do anti-recoil", 0.1, 1, 0.6, 0.05, "", function(v) end)
addToggle(armas, "Munição infinita", false, function(on) end)
addSlider(armas, "Valor da munição", 50, 9999, 999, 50, "", function(v) end)
addButton(armas, "Clonar Tools", THEME.text, function() end)
addButton(armas, "Equipar próxima Tool", THEME.text, function() end)

local scanner = createTab("Scanner", "box", "Diagnóstico.")
addButton(scanner, "Diagnóstico de jogadores", THEME.text, function() end)
addToggle(scanner, "Mostrar no console (F9)", false, function(on) end)

local tela = createTab("Tela", "eye", "Desempenho e câmera.")
addToggle(tela, "Limite de 120 FPS", false, function(on) end)
addToggle(tela, "Efeito tela Wide", false, function(on) end)
addSlider(tela, "Intensidade Wide (FOV)", 70, 120, 100, 1, "°", function(v) end)

local config = createTab("Config", "gear", "Janela e sistema.")
addToggle(config, "HUD de status no topo", true, function(on) end)
addToggle(config, "Notificações", true, function(on) end)
addToggle(config, "Modo Compacto", false, function(on)
	compact = on
	fitWindow(false)
end)
addSlider(config, "Tamanho da bolha", 48, 72, 56, 1, "px", function(v)
	bubble.Size = UDim2.fromOffset(v, v)
end)
addToggle(config, "Mostrar bolha flutuante", true, function(on)
	bubble.Visible = on
end)
addButton(config, "Centralizar janela", THEME.text, function()
	fitWindow(true)
end)
addButton(config, "Descarregar UI", THEME.danger, unload)

-- =====================
-- [FIX] VALIDAÇÃO + ABRIR PAINEL
-- (bloco que estava faltando no V2 — por isso ficava em "Aguardando...")
-- =====================
local function abrirPainel()
	if not alive then return end
	keyFrame.Visible = false
	bubble.Visible = true
	mainFrame.Visible = true
end

local validating = false
track(validateBtn.Activated:Connect(function()
	if not alive or validating then return end
	validating = true
	local ok, msg = validarKey(keyBox.Text)
	if ok then
		statusLabel.Text = msg or "OK"
		statusLabel.TextColor3 = THEME.success
		task.delay(0.15, function()
			if alive then
				abrirPainel()
			end
		end)
	else
		statusLabel.Text = msg or "Key inválida."
		statusLabel.TextColor3 = THEME.danger
		validating = false
	end
end))

-- =====================
-- INIT
-- =====================
selectTab("Trigger")
fitWindow(true)

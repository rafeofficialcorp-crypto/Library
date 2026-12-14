local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer

local THEME = {
	Text = Color3.fromRGB(255, 255, 255),
	SubText = Color3.fromRGB(190, 190, 195),
	Accent = Color3.fromRGB(87, 255, 61),
	Background = Color3.fromRGB(0, 0, 0),
}

local ACCENTS = {
	Verde = THEME.Accent,
	Rojo = Color3.fromRGB(255, 70, 70),
	Azul = Color3.fromRGB(70, 160, 255),
	Morado = Color3.fromRGB(175, 100, 255),
	Rosa = Color3.fromRGB(255, 105, 190),
	Amarillo = Color3.fromRGB(255, 215, 60),
}

local FONT_FILE = "rbxasset://fonts/families/SourceSansPro.json"
local WIDTH = 170
local HEADER_H = 40
local MODULE_H = 47
local GAP = 14
local ENTRY_H = 28
local NOTIFY_W = 220
local NOTIFY_BODY_H = 40
local MOUSE_BIND = "MythosLib_Mouse"

local function create(class, props, parent)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

local function tween(inst, time, props, style, direction)
	local t = TweenService:Create(
		inst,
		TweenInfo.new(time, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

local function run(callback, ...)
	if callback then
		task.spawn(callback, ...)
	end
end

local function label(parent, props)
	local base = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		Font = Enum.Font.SourceSansBold,
		TextColor3 = THEME.Text,
		TextSize = 18,
		Text = "",
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	if props.FontFace then
		base.Font = nil
	end
	return create("TextLabel", base, parent)
end

local function button(parent, props)
	local base = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	return create("TextButton", base, parent)
end

local function box(parent, props)
	local base = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	return create("Frame", base, parent)
end

local THEMES = {
	["Mythos"] = {
		Color = Color3.fromRGB(0, 0, 0),
		Transparency = 0.4,
		Stroke = 1,
		Header = { 14, 6 },
		Body = { 6, 14 },
		Blur = "Light",
	},
	["Liquid Glass"] = {
		Color = Color3.fromRGB(235, 240, 255),
		Transparency = 0.8,
		Stroke = 0.25,
		Header = { 20, 20 },
		Body = { 22, 22 },
		Blur = "Heavy",
		Glass = true,
	},
	["Midnight"] = {
		Color = Color3.fromRGB(14, 15, 24),
		Transparency = 0.05,
		Stroke = 0.85,
		Header = { 8, 8 },
		Body = { 8, 8 },
		Blur = "Light",
	},
	["Neon"] = {
		Color = Color3.fromRGB(8, 8, 14),
		Transparency = 0.2,
		Stroke = 0,
		Header = { 3, 3 },
		Body = { 3, 3 },
		Blur = "Light",
		AccentStroke = true,
	},
}

local function setCorners(c, top, bottom)
	c.CornerRadius = UDim.new(0, math.max(top, bottom))
	pcall(function()
		c.TopLeftRadius = UDim.new(0, top)
		c.TopRightRadius = UDim.new(0, top)
		c.BottomLeftRadius = UDim.new(0, bottom)
		c.BottomRightRadius = UDim.new(0, bottom)
	end)
end

local function corners(parent, top, bottom)
	local c = create("UICorner", {}, parent)
	setCorners(c, top, bottom)
	return c
end

local function fit(object, max)
	object.TextScaled = true
	create("UITextSizeConstraint", { MaxTextSize = max, MinTextSize = 9 }, object)
end

local ACCENT_MARKS = {
	["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ñ"] = "n",
	["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ñ"] = "n",
}

local function normalize(text)
	text = tostring(text or "")
	for mark, plain in pairs(ACCENT_MARKS) do
		text = string.gsub(text, mark, plain)
	end
	return string.lower(text)
end

local function distance(a, b)
	local previous = {}
	for j = 0, #b do
		previous[j] = j
	end
	for i = 1, #a do
		local current = { [0] = i }
		for j = 1, #b do
			local cost = string.byte(a, i) == string.byte(b, j) and 0 or 1
			current[j] = math.min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost)
		end
		previous = current
	end
	return previous[#b]
end

local function matchScore(token, text)
	if text == "" then
		return 0
	end
	local at = string.find(text, token, 1, true)
	if at then
		return at == 1 and 100 or 70
	end
	if #token >= 4 then
		for word in string.gmatch(text, "%w+") do
			if distance(token, string.sub(word, 1, #token)) <= 1 or distance(token, word) <= 2 then
				return 45
			end
		end
	end
	local position = 1
	for i = 1, #token do
		position = string.find(text, string.sub(token, i, i), position, true)
		if not position then
			return 0
		end
		position += 1
	end
	return #token >= 2 and 30 or 0
end

local function shadow(parent, radius, color, transparency)
	local ok, result = pcall(function()
		local s = Instance.new("UIShadow")
		s.BlurRadius = UDim.new(0, radius)
		s.Color = color
		s.Transparency = transparency
		s.Parent = parent
		return s
	end)
	return ok and result or nil
end

local function blur(parent, transparency)
	local ok, result = pcall(function()
		local b = Instance.new("UIBlur")
		b.Color = Color3.fromRGB(120, 120, 120)
		b.Strength = Enum.UIBlurStrength.Light
		b.Transparency = transparency
		b.Parent = parent
		return b
	end)
	return ok and result or nil
end

local function defaultStorage(file)
	if type(writefile) ~= "function" or type(readfile) ~= "function" then
		return nil
	end
	return {
		Load = function()
			local ok, text = pcall(readfile, file)
			return ok and text or nil
		end,
		Save = function(text)
			writefile(file, text)
		end,
	}
end

local function toKey(name)
	if type(name) ~= "string" or name == "" then
		return nil
	end
	local ok, key = pcall(function()
		return Enum.KeyCode[name]
	end)
	return ok and key or nil
end

local Library = {}
Library.__index = Library
local Panel = {}
Panel.__index = Panel
local Module = {}
Module.__index = Module

function Library.new(options)
	options = options or {}
	local self = setmetatable({
		ToggleKey = options.ToggleKey or Enum.KeyCode.RightShift,
		Title = options.Title or "Mythos",
		IsOpen = false,
		Panels = {},
		Modules = {},
		Connections = {},
		Fades = {},
		Parts = {},
		Surfaces = {},
		Refreshers = {},
		Style = {
			Layout = "Mythos",
			Transparency = 0.4,
			Blur = true,
			Shadows = true,
			Accent = THEME.Accent,
			Scale = 1,
		},
		ArrayEnabled = true,
		ArrayTitle = true,
		ArraySide = "Derecha",
		NotifyEnabled = true,
		NotifyToggles = false,
		NotifyDuration = 3,
		Generation = 0,
		Scroll = 0,
	}, Library)

	self.Storage = options.Storage
		or defaultStorage(options.ConfigFile or ("MythosLib_" .. tostring(game.PlaceId) .. ".json"))
	self:_readStore()

	local parent = LocalPlayer:WaitForChild("PlayerGui")
	local old = parent:FindFirstChild("MythosLib")
	if old then
		old:Destroy()
	end

	self.Gui = create("ScreenGui", {
		Name = "MythosLib",
		DisplayOrder = 100,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, parent)

	self.Root = box(self.Gui, {
		Name = "Bg",
		BackgroundColor3 = THEME.Background,
		BackgroundTransparency = 0.5,
		Size = UDim2.new(1, 0, 1, 0),
		Visible = false,
	})
	self.Dim = self:_fade(self.Fades, self.Root, "BackgroundTransparency")
	self:_part(shadow(self.Root, 35, THEME.Background, 0.5), "Transparency", "shadow", self.Fades)

	self.Modal = button(self.Root, { Size = UDim2.new(0, 0, 0, 0), Modal = true })

	self:_buildArrayList()

	self.TooltipsEnabled = true
	self:_buildTooltip()

	self.WatermarkEnabled = false
	self.WatermarkText = options.Watermark or self.Title
	self.WatermarkSuffix = options.WatermarkSuffix or "X"
	self.WatermarkColor = "Acento"
	self.WatermarkCorner = "Arriba Izq"
	self:_buildWatermark()

	self.Notifications = box(self.Gui, {
		Name = "Notifications",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.new(0, NOTIFY_W, 1, -32),
	})
	create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 12),
	}, self.Notifications)

	self:_connect(UserInputService.InputBegan, function(input, processed)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		if UserInputService:GetFocusedTextBox() then
			return
		end

		if self.Listening then
			local handler = self.Listening
			self.Listening = nil
			handler(input.KeyCode)
		elseif input.KeyCode == self.ToggleKey then
			self:SetOpen(not self.IsOpen)
		elseif not processed then
			for _, module in ipairs(self.Modules) do
				if module.Key == input.KeyCode then
					module:Set(not module.Enabled)
				end
			end
		end
	end)

	self:_connect(self.Gui:GetPropertyChangedSignal("AbsoluteSize"), function()
		self:_arrange()
	end)

	self:_connect(UserInputService.InputChanged, function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			self:_moveTooltip()
		end
		if self.IsOpen and input.UserInputType == Enum.UserInputType.MouseWheel then
			self.Scroll -= input.Position.Z * 60
			self:_arrange()
		elseif self.Dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			self.Dragging(input.Position)
		end
	end)
	self:_connect(UserInputService.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			self.Dragging = nil
		end
	end)

	self:_connect(self.Gui.Destroying, function()
		self:_cleanup()
	end)

	table.insert(self.Refreshers, function()
		for _, surface in ipairs(self.Surfaces) do
			self:_styleSurface(surface)
		end
	end)

	self:_buildSearch()
	self:_buildSettings()

	self:Notify(self.Title, "Presiona " .. self.ToggleKey.Name .. " para abrir", 4)
	return self
end

function Library:_connect(signal, fn)
	table.insert(self.Connections, signal:Connect(fn))
end

function Library:_fade(list, inst, property)
	local record = { inst, property, inst[property] }
	table.insert(list, record)
	if not self.IsOpen then
		inst[property] = 1
	end
	return record
end

function Library:_applyFade(list, visible, time)
	for _, f in ipairs(list) do
		tween(f[1], time, { [f[2]] = visible and f[3] or 1 })
	end
end

function Library:_value(part)
	local style = self.Style
	if part.Kind == "back" then
		return style.Transparency
	elseif part.Kind == "blur" then
		return style.Blur and part.Base or 1
	elseif part.Kind == "stroke" then
		return THEMES[style.Layout].Stroke
	end
	return style.Shadows and part.Base or 1
end

function Library:_part(inst, property, kind, list)
	if not inst then
		return
	end
	local part = { Inst = inst, Property = property, Kind = kind, Base = inst[property] }
	inst[property] = self:_value(part)
	if list then
		part.Record = self:_fade(list, inst, property)
	end
	table.insert(self.Parts, part)
end

function Library:_restyle()
	for i = #self.Surfaces, 1, -1 do
		if not self.Surfaces[i].Frame.Parent then
			table.remove(self.Surfaces, i)
		end
	end
	for i = #self.Parts, 1, -1 do
		local part = self.Parts[i]
		if not part.Inst.Parent then
			table.remove(self.Parts, i)
		else
			local value = self:_value(part)
			if part.Record then
				part.Record[3] = value
			end
			if not part.Record or self.IsOpen then
				part.Inst[part.Property] = value
			end
		end
	end
end

function Library:_glass(frame, kind, list)
	local isHeader = kind == "header"
	local surface = { Frame = frame, Header = isHeader }
	surface.Corner = corners(frame, 6, 6)
	self:_part(frame, "BackgroundTransparency", "back", list)
	surface.Blur = blur(frame, isHeader and 0 or 0.11)
	self:_part(surface.Blur, "Transparency", "blur", list)
	self:_part(shadow(frame, 20, THEME.Background, 0.5), "Transparency", "shadow", list)
	if not isHeader then
		self:_part(shadow(frame, 120, THEME.Text, 0.9), "Transparency", "shadow", list)
	end

	surface.Stroke = create("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Thickness = 1.2,
		Color = THEME.Text,
	}, frame)
	self:_part(surface.Stroke, "Transparency", "stroke", list)
	surface.Edge = create("UIGradient", {
		Rotation = 60,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 0.85),
			NumberSequenceKeypoint.new(1, 0.15),
		}),
	}, surface.Stroke)
	surface.Sheen = create("UIGradient", {
		Rotation = 75,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.45, 0.6),
			NumberSequenceKeypoint.new(1, 0.3),
		}),
	}, frame)

	table.insert(self.Surfaces, surface)
	self:_styleSurface(surface)
end

function Library:_styleSurface(surface)
	if not surface.Frame.Parent then
		return
	end
	local theme = THEMES[self.Style.Layout]
	local radius = surface.Header and theme.Header or theme.Body
	setCorners(surface.Corner, radius[1], radius[2])
	surface.Frame.BackgroundColor3 = theme.Color
	surface.Stroke.Color = theme.AccentStroke and self.Style.Accent or THEME.Text
	surface.Edge.Enabled = theme.Glass == true
	surface.Sheen.Enabled = theme.Glass == true
	if surface.Blur then
		pcall(function()
			surface.Blur.Strength = Enum.UIBlurStrength[theme.Blur]
		end)
	end
end

function Library:SetLayout(name)
	if not THEMES[name] then
		return
	end
	self.Style.Layout = name
	for i = #self.Surfaces, 1, -1 do
		if self.Surfaces[i].Frame.Parent then
			self:_styleSurface(self.Surfaces[i])
		else
			table.remove(self.Surfaces, i)
		end
	end
	self:_restyle()
end

function Library:_buildSearch()
	local holder = box(self.Root, {
		Name = "Search",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.fromOffset(280, 34),
		ZIndex = 8,
	})
	local bar = box(holder, { Size = UDim2.new(1, 0, 1, 0) })
	self:_glass(bar, "header", self.Fades)
	local input = create("TextBox", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -24, 1, 0),
		ClearTextOnFocus = false,
		Font = Enum.Font.SourceSans,
		PlaceholderText = "Buscar módulo...",
		PlaceholderColor3 = THEME.SubText,
		Text = "",
		TextColor3 = THEME.Text,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, bar)
	self:_fade(self.Fades, input, "TextTransparency")
	self.SearchBox = input

	local results = box(holder, {
		Position = UDim2.new(0, 0, 1, 6),
		Size = UDim2.new(1, 0, 0, 0),
		Visible = false,
	})
	self:_glass(results, "body", self.Fades)
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, results)

	local rows, found = {}, {}
	for i = 1, 6 do
		local row = button(results, {
			Size = UDim2.new(1, 0, 0, 28),
			LayoutOrder = i,
			Font = Enum.Font.SourceSans,
			TextColor3 = THEME.Text,
			Visible = false,
		})
		fit(row, 17)
		rows[i] = row
		row.MouseButton1Click:Connect(function()
			local module = found[i]
			if not module then
				return
			end
			if module.Static then
				self:Reveal(module)
			else
				module:Set(not module.Enabled)
				row.TextColor3 = module.Enabled and self.Style.Accent or THEME.Text
			end
		end)
		row.MouseButton2Click:Connect(function()
			if found[i] then
				self:Reveal(found[i])
			end
		end)
		self:_tooltip(row, "Clic: activar. Clic derecho: ir al módulo.")
	end

	input:GetPropertyChangedSignal("Text"):Connect(function()
		found = self:Search(input.Text)
		local count = math.min(#found, #rows)
		for i, row in ipairs(rows) do
			local module = found[i]
			row.Visible = module ~= nil
			if module then
				row.Text = module.Name .. "  ·  " .. module.Panel.Name
				row.TextColor3 = module.Enabled and self.Style.Accent or THEME.Text
			end
		end
		results.Size = UDim2.new(1, 0, 0, count * 28)
		results.Visible = count > 0
	end)
	input.FocusLost:Connect(function(enter)
		if enter and found[1] then
			self:Reveal(found[1])
		end
	end)
end

function Library:Search(query)
	local tokens = {}
	for token in string.gmatch(normalize(query), "%S+") do
		table.insert(tokens, token)
	end
	if #tokens == 0 then
		return {}
	end

	local ranked = {}
	for order, module in ipairs(self.Modules) do
		local name = normalize(module.Name)
		local panel = normalize(module.Panel.Name)
		local tip = normalize(module.Tooltip)
		local settings = ""
		for key in pairs(module.Values) do
			settings ..= " " .. normalize(key)
		end

		local total = 0
		for _, token in ipairs(tokens) do
			local best = math.max(
				matchScore(token, name),
				matchScore(token, panel) * 0.5,
				string.find(settings, token, 1, true) and 40 or 0,
				string.find(tip, token, 1, true) and 30 or 0
			)
			if best == 0 then
				total = 0
				break
			end
			total += best
		end
		if total > 0 then
			table.insert(ranked, { module = module, score = total, order = order })
		end
	end

	table.sort(ranked, function(a, b)
		if a.score ~= b.score then
			return a.score > b.score
		end
		return a.order < b.order
	end)

	local modules = {}
	for i, entry in ipairs(ranked) do
		modules[i] = entry.module
	end
	return modules
end

function Library:Reveal(module)
	local panel = module.Panel
	self.SearchBox.Text = ""
	if panel.Collapsed then
		panel.Collapsed = false
		panel:_layout()
	end
	if not module.Expanded then
		module:_expand()
	end
	if not panel.Manual and panel.Slot then
		self.Scroll = math.max(0, panel.Slot.Y - 70)
		self:_arrange()
	end
	module.Title.TextColor3 = Color3.fromRGB(255, 215, 60)
	tween(module.Title, 1.2, { TextColor3 = module.Enabled and self.Style.Accent or THEME.Text })
end

function Library:_heading(parent, text, list)
	local title = label(parent, {
		Text = text,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(1, 0, 0, 32),
		FontFace = Font.new(FONT_FILE, Enum.FontWeight.Bold, Enum.FontStyle.Italic),
		TextScaled = true,
		TextSize = 20,
		TextWrapped = true,
	})
	create("UITextSizeConstraint", { MaxTextSize = 20 }, title)
	if list then
		self:_fade(list, title, "TextTransparency")
	end
	self:_part(shadow(title, 90, THEME.Text, 0.5), "Transparency", "shadow", list)
end

function Library:SetAccent(color)
	self.Style.Accent = color
	for _, refresh in ipairs(self.Refreshers) do
		refresh()
	end
end

function Library:_buildArrayList()
	self.ArrayList = box(self.Gui, {
		Name = "ArrayList",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 60),
		Size = UDim2.fromOffset(WIDTH, HEADER_H),
		Visible = false,
		ZIndex = 0,
	})

	self.ArrayHeader = box(self.ArrayList, { Size = UDim2.new(1, 0, 0, HEADER_H) })
	self:_glass(self.ArrayHeader, "header")
	self:_heading(self.ArrayHeader, "Activos")

	self.ArrayBody = box(self.ArrayList, {
		Position = UDim2.fromOffset(0, HEADER_H + 8),
		Size = UDim2.new(1, 0, 0, 0),
	})
	self:_glass(self.ArrayBody, "body")

	local clip = box(self.ArrayBody, {
		Size = UDim2.new(1, 0, 1, 0),
		ClipsDescendants = true,
	})
	self.ArrayClip = clip
	self.ArrayLayout = create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, clip)
	create("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, clip)
end

function Library:_buildTooltip()
	self.Tooltip = box(self.Gui, {
		Name = "Tooltip",
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = THEME.Background,
		BackgroundTransparency = 0.15,
		Visible = false,
		ZIndex = 10,
	})
	corners(self.Tooltip, 6, 6)
	create("UIPadding", {
		PaddingTop = UDim.new(0, 5),
		PaddingBottom = UDim.new(0, 5),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
	}, self.Tooltip)
	self.TooltipLabel = label(self.Tooltip, {
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		Font = Enum.Font.SourceSans,
		TextSize = 16,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	create("UISizeConstraint", { MaxSize = Vector2.new(230, 400) }, self.TooltipLabel)
end

function Library:_moveTooltip()
	if not self.Tooltip.Visible then
		return
	end
	local mouse = UserInputService:GetMouseLocation()
	local screen = self:_screen()
	local size = self.Tooltip.AbsoluteSize
	local x, y = mouse.X + 16, mouse.Y + 12
	if x + size.X > screen.X then
		x = mouse.X - size.X - 8
	end
	if y + size.Y > screen.Y then
		y = mouse.Y - size.Y - 8
	end
	self.Tooltip.Position = UDim2.fromOffset(math.max(0, x), math.max(0, y))
end

function Library:_hideTooltip()
	self.TooltipOwner = nil
	self.Tooltip.Visible = false
end

function Library:_tooltip(target, text)
	if not text then
		return
	end
	target.MouseEnter:Connect(function()
		if not self.IsOpen or not self.TooltipsEnabled then
			return
		end
		self.TooltipOwner = target
		self.TooltipLabel.Text = text
		self.Tooltip.Visible = true
		self:_moveTooltip()
	end)
	target.MouseLeave:Connect(function()
		if self.TooltipOwner == target then
			self:_hideTooltip()
		end
	end)
end

function Library:_buildWatermark()
	self.Watermark = box(self.Gui, {
		Name = "Watermark",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 34),
		Visible = false,
		ZIndex = 0,
	})
	self:_glass(self.Watermark, "header")
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, self.Watermark)
	create("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, self.Watermark)

	local function part(order)
		return label(self.Watermark, {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.new(0, 0, 1, 0),
			LayoutOrder = order,
			FontFace = Font.new(FONT_FILE, Enum.FontWeight.Bold, Enum.FontStyle.Italic),
			TextSize = 24,
		})
	end
	self.WatermarkMain = part(1)
	self.WatermarkExtra = part(2)

	table.insert(self.Refreshers, function()
		self:_updateWatermark()
	end)
end

function Library:_updateWatermark()
	local color = self.Style.Accent
	if self.WatermarkColor == "Blanco" then
		color = THEME.Text
	elseif ACCENTS[self.WatermarkColor] then
		color = ACCENTS[self.WatermarkColor]
	end
	self.WatermarkMain.Text = self.WatermarkText
	self.WatermarkExtra.Text = self.WatermarkSuffix
	self.WatermarkExtra.TextColor3 = color
	self.Watermark.Visible = self.WatermarkEnabled

	local corner = self.WatermarkCorner
	local right = corner == "Arriba Der"
	local bottom = corner == "Abajo Izq"
	self.Watermark.AnchorPoint = Vector2.new(right and 1 or 0, bottom and 1 or 0)
	self.Watermark.Position = UDim2.new(right and 1 or 0, right and -16 or 16, bottom and 1 or 0, bottom and -16 or 60)
	self:_placeArray()
end

function Library:_placeArray()
	local right = self.ArraySide == "Derecha"
	local shared = self.WatermarkEnabled and self.WatermarkCorner == (right and "Arriba Der" or "Arriba Izq")
	self.ArrayList.AnchorPoint = Vector2.new(right and 1 or 0, 0)
	self.ArrayList.Position = UDim2.new(right and 1 or 0, right and -16 or 16, 0, shared and 104 or 60)
	self.ArrayHeader.Visible = self.ArrayTitle
	self.ArrayBody.Position = UDim2.fromOffset(0, self.ArrayTitle and HEADER_H + 8 or 0)
end

function Library:_resizeArray()
	local count = 0
	for _, module in ipairs(self.Modules) do
		if module.Enabled and not module.Internal then
			count += 1
		end
	end
	self.ArrayList.Visible = self.ArrayEnabled and count > 0
	tween(self.ArrayBody, 0.25, { Size = UDim2.new(1, 0, 0, count > 0 and count * ENTRY_H + 8 or 0) })
end

function Library:_listen(keyButton, handler)
	self:_cancelListen()
	keyButton.Text = "Pulsa tecla..."
	self.Listening = handler
end

function Library:_cancelListen()
	local handler = self.Listening
	self.Listening = nil
	if handler then
		handler(nil)
	end
end

function Library:_lockMouse(open)
	if open then
		self.OldBehavior = UserInputService.MouseBehavior
		self.OldIcon = UserInputService.MouseIconEnabled
		local function unlock()
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end
		RunService:BindToRenderStep(MOUSE_BIND, Enum.RenderPriority.Last.Value + 1, unlock)
		self.MouseConnection = RunService.RenderStepped:Connect(unlock)
	elseif self.OldBehavior then
		RunService:UnbindFromRenderStep(MOUSE_BIND)
		self.MouseConnection:Disconnect()
		UserInputService.MouseBehavior = self.OldBehavior
		UserInputService.MouseIconEnabled = self.OldIcon
		self.OldBehavior = nil
	end
end

function Library:SetOpen(open)
	if open == self.IsOpen then
		return
	end
	self.IsOpen = open
	self.Generation += 1
	local generation = self.Generation

	self:_lockMouse(open)
	self.Modal.Visible = open
	if open then
		self.Root.Visible = true
	else
		self.Dragging = nil
		self:_cancelListen()
		self:_hideTooltip()
		self.SearchBox:ReleaseFocus()
		self.SearchBox.Text = ""
	end
	self:_applyFade(self.Fades, open, 0.3)

	for i, panel in ipairs(self.Panels) do
		task.delay((i - 1) * 0.04, function()
			if generation ~= self.Generation then
				return
			end
			local hidden = panel.Home - UDim2.fromOffset(0, 45)
			if open then
				tween(panel.Frame, 0.4, { Position = panel.Home }, Enum.EasingStyle.Back)
				tween(panel.Scale, 0.4, { Scale = panel.BaseScale }, Enum.EasingStyle.Back)
			else
				tween(panel.Frame, 0.25, { Position = hidden })
				tween(panel.Scale, 0.25, { Scale = panel.BaseScale * 0.85 })
			end
			self:_applyFade(panel.Fades, open, open and 0.3 or 0.2)
		end)
	end

	if not open then
		task.delay(0.3 + #self.Panels * 0.04, function()
			if generation == self.Generation then
				self.Root.Visible = false
			end
		end)
	end
end

function Library:Notify(title, text, duration)
	if not self.NotifyEnabled then
		return
	end
	local height = HEADER_H + 8 + NOTIFY_BODY_H
	local holder = box(self.Notifications, { Size = UDim2.new(1, 0, 0, height) })
	local card = box(holder, {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(1.3, 0, 0, 0),
	})

	local header = box(card, { Size = UDim2.new(1, 0, 0, HEADER_H) })
	self:_glass(header, "header")
	self:_heading(header, title)

	local body = box(card, {
		Position = UDim2.fromOffset(0, HEADER_H + 8),
		Size = UDim2.new(1, 0, 0, NOTIFY_BODY_H),
	})
	self:_glass(body, "body")
	local message = label(body, {
		Text = text,
		Position = UDim2.fromOffset(8, 5),
		Size = UDim2.new(1, -16, 1, -10),
		TextScaled = true,
		TextWrapped = true,
	})
	create("UITextSizeConstraint", { MaxTextSize = 18 }, message)

	tween(card, 0.45, { Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Back)
	task.delay(duration or self.NotifyDuration, function()
		if holder.Parent then
			tween(card, 0.3, { Position = UDim2.new(1.3, 0, 0, 0) })
			task.wait(0.3)
			holder:Destroy()
			self:_restyle()
		end
	end)
end

function Library:_cleanup()
	if self.Dead then
		return
	end
	self.Dead = true
	for _, module in ipairs(self.Modules) do
		if module.Enabled and not module.Internal then
			module.Enabled = false
			run(module.Callback, false)
		end
	end
	self:_lockMouse(false)
	for _, c in ipairs(self.Connections) do
		c:Disconnect()
	end
end

function Library:Destroy()
	self:_cleanup()
	self.Gui:Destroy()
end

function Library:_readStore()
	self.Store = { auto = "", configs = {} }
	if self.Storage then
		local ok, data = pcall(function()
			return HttpService:JSONDecode(self.Storage.Load())
		end)
		if ok and type(data) == "table" and type(data.configs) == "table" then
			self.Store.configs = data.configs
			self.Store.auto = type(data.auto) == "string" and data.auto or ""
		end
	end

	local auto = self.Store.configs[self.Store.auto]
	if auto then
		self.Selected = self.Store.auto
		self.Loaded = auto
		self:_applyMenuKey(auto)
	else
		self.Selected = self:ConfigNames()[1]
	end
end

function Library:_persist()
	if not self.Storage then
		return false
	end
	local ok = pcall(function()
		self.Storage.Save(HttpService:JSONEncode(self.Store))
	end)
	return ok
end

function Library:ConfigNames()
	local names = {}
	for name in pairs(self.Store.configs) do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

function Library:_snapshot()
	local data = { menuKey = self.ToggleKey.Name, modules = {}, panels = {} }
	for _, panel in ipairs(self.Panels) do
		data.panels[panel.Name] = {
			collapsed = panel.Collapsed,
			manual = panel.Manual,
			x = panel.Home.X.Offset,
			y = panel.Home.Y.Offset,
		}
		for _, module in ipairs(panel.Modules) do
			if not module.NoSave then
				local values = {}
				for name, value in pairs(module.Values) do
					values[name] = value.Get()
				end
				data.modules[module.Id] = {
					enabled = module.Enabled,
					key = module.Key and module.Key.Name or "",
					values = values,
				}
			end
		end
	end
	return data
end

function Library:_saved(module)
	if module.NoSave or not self.Loaded or not self.Loaded.modules then
		return nil
	end
	return self.Loaded.modules[module.Id]
end

function Library:_applyMenuKey(data)
	local key = toKey(data.menuKey)
	if key then
		self.ToggleKey = key
	end
	if self.MenuKeyButton then
		self.MenuKeyButton.Text = "Tecla: " .. self.ToggleKey.Name
	end
end

function Library:_restoreModule(module)
	local saved = self:_saved(module)
	if not saved then
		return
	end
	module:SetKey(toKey(saved.key))
	if not module.Static then
		module:Set(saved.enabled == true)
	end
end

function Library:_restorePanel(panel)
	local saved = self.Loaded and self.Loaded.panels and self.Loaded.panels[panel.Name]
	if not saved then
		return
	end
	panel.Collapsed = saved.collapsed == true
	panel.Manual = saved.manual == true
	if panel.Manual then
		panel.Home = UDim2.fromOffset(tonumber(saved.x) or 0, tonumber(saved.y) or 0)
	end
	panel:_layout()
end

function Library:SaveConfig(name)
	self.Store.configs[name] = self:_snapshot()
	self.Selected = name
	return self:_persist()
end

function Library:LoadConfig(name)
	local data = self.Store.configs[name]
	if not data then
		return false
	end
	self.Loaded = data
	self.Selected = name
	self:_applyMenuKey(data)
	for _, module in ipairs(self.Modules) do
		local saved = self:_saved(module)
		if saved then
			local layout = module.Values["Estilo"]
			if layout and saved.values and saved.values["Estilo"] then
				layout.Set(saved.values["Estilo"])
			end
			for key, value in pairs(module.Values) do
				if saved.values and saved.values[key] ~= nil then
					value.Set(saved.values[key])
				end
			end
			self:_restoreModule(module)
		end
	end
	for _, panel in ipairs(self.Panels) do
		self:_restorePanel(panel)
	end
	return true
end

function Library:DeleteConfig(name)
	self.Store.configs[name] = nil
	if self.Store.auto == name then
		self.Store.auto = ""
	end
	self.Selected = self:ConfigNames()[1]
	return self:_persist()
end

function Library:_screen()
	local size = self.Gui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		size = workspace.CurrentCamera.ViewportSize
	end
	return size
end

function Library:_arrange()
	local screen = self:_screen()
	local scale = math.clamp(screen.Y / 900, 0.65, 1) * self.Style.Scale
	local top, gap = 60, 22 * scale
	local width = WIDTH * scale
	local count = math.max(1, math.floor((screen.X - 48 + gap) / (width + gap)))
	local used = math.max(1, math.min(count, #self.Panels))
	local left = (screen.X - (used * width + (used - 1) * gap)) / 2

	local columns = {}
	for i = 1, count do
		columns[i] = top
	end

	local bottom = top
	for index, panel in ipairs(self.Panels) do
		panel.BaseScale = scale
		if not panel.Manual then
			local column = (index - 1) % count + 1
			local x = left + (column - 1) * (width + gap)
			local y = columns[column]
			panel.Slot = Vector2.new(x, y)
			columns[column] = y + panel.Height * scale + gap
			bottom = math.max(bottom, columns[column])
		end
	end

	self.Scroll = math.clamp(self.Scroll, 0, math.max(0, bottom - screen.Y))

	for _, panel in ipairs(self.Panels) do
		local x, y
		if panel.Manual then
			x = math.clamp(panel.Home.X.Offset, 0, math.max(0, screen.X - width))
			y = math.clamp(panel.Home.Y.Offset, 0, math.max(0, screen.Y - HEADER_H * scale))
		else
			x, y = panel.Slot.X, panel.Slot.Y - self.Scroll
		end
		panel.Home = UDim2.fromOffset(x, y)

		if self.IsOpen then
			tween(panel.Frame, 0.25, { Position = panel.Home })
			tween(panel.Scale, 0.25, { Scale = scale })
		else
			panel.Frame.Position = panel.Home - UDim2.fromOffset(0, 45)
			panel.Scale.Scale = scale * 0.85
		end
	end
end

function Library:Panel(name, tooltip)
	local panel = setmetatable({
		Library = self,
		Name = name,
		Modules = {},
		Fades = {},
		Collapsed = false,
		Manual = false,
		BaseScale = 1,
		Height = HEADER_H + 8,
		Home = UDim2.fromOffset(0, 0),
	}, Panel)

	panel.Frame = box(self.Root, {
		Name = name,
		Size = UDim2.fromOffset(WIDTH, HEADER_H + 8),
	})
	panel.Scale = create("UIScale", {}, panel.Frame)

	local header = button(panel.Frame, { Name = "Header", Size = UDim2.new(1, 0, 0, HEADER_H) })
	self:_glass(header, "header", panel.Fades)
	self:_heading(header, name, panel.Fades)

	panel.Body = box(panel.Frame, {
		Name = "Body",
		Position = UDim2.fromOffset(0, HEADER_H + 8),
		Size = UDim2.new(1, 0, 0, 0),
	})
	self:_glass(panel.Body, "body", panel.Fades)

	panel.Clip = box(panel.Body, {
		Size = UDim2.new(1, 0, 1, 0),
		ClipsDescendants = true,
	})
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, GAP) }, panel.Clip)

	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			local start, origin = input.Position, panel.Home
			self.Dragging = function(position)
				local delta = position - start
				local screen = self:_screen()
				panel.Manual = true
				panel.Home = UDim2.fromOffset(
					math.clamp(origin.X.Offset + delta.X, 0, math.max(0, screen.X - WIDTH * panel.BaseScale)),
					math.clamp(origin.Y.Offset + delta.Y, 0, math.max(0, screen.Y - HEADER_H * panel.BaseScale))
				)
				tween(panel.Frame, 0.12, { Position = panel.Home })
			end
		end
	end)
	self:_tooltip(header, tooltip or "Arrastra para mover. Clic derecho: plegar.")
	header.MouseButton2Click:Connect(function()
		panel.Collapsed = not panel.Collapsed
		panel:_layout()
	end)

	local index = #self.Panels + 1
	if self.SettingsPanel then
		index -= 1
	end
	table.insert(self.Panels, index, panel)
	panel:_layout()
	self:_restorePanel(panel)
	return panel
end

function Library:_buildSettings()
	local panel = self:Panel("Ajustes")
	self.SettingsPanel = panel

	local look = panel:Module({
		Name = "Apariencia",
		Tooltip = "Colores, transparencia y tamaño de la interfaz.",
		Static = true,
		Internal = true,
	})
	look:Dropdown({
		Name = "Estilo",
		Tooltip = "Diseño completo de la interfaz.",
		Options = { "Mythos", "Liquid Glass", "Midnight", "Neon" },
		Default = "Mythos",
		Callback = function(value)
			local transparency = THEMES[value].Transparency
			local slider = look.Values["Transp"]
			self:SetLayout(value)
			if slider then
				slider.Set(transparency)
			else
				self.Style.Transparency = transparency
				self:_restyle()
			end
		end,
	})
	look:Toggle({
		Name = "Tooltips",
		Tooltip = "Muestra estos cuadros de ayuda al pasar el mouse.",
		Default = true,
		Callback = function(value)
			self.TooltipsEnabled = value
			if not value then
				self:_hideTooltip()
			end
		end,
	})
	look:Slider({
		Tooltip = "Transparencia del fondo de paneles y avisos.",
		Name = "Transp",
		Min = 0,
		Max = 1,
		Step = 0.05,
		Default = self.Style.Transparency,
		Callback = function(value)
			self.Style.Transparency = value
			self:_restyle()
		end,
	})
	look:Slider({
		Tooltip = "Cuánto se oscurece el juego con el menú abierto.",
		Name = "Oscuro",
		Min = 0,
		Max = 1,
		Step = 0.05,
		Default = 0.5,
		Callback = function(value)
			local shown = 1 - value
			self.Dim[3] = shown
			if self.IsOpen then
				self.Root.BackgroundTransparency = shown
			end
		end,
	})
	look:Toggle({
		Name = "Blur",
		Tooltip = "Desenfoque detrás de los cuadros.",
		Default = true,
		Callback = function(value)
			self.Style.Blur = value
			self:_restyle()
		end,
	})
	look:Toggle({
		Name = "Sombras",
		Tooltip = "Sombras y brillos de la interfaz.",
		Default = true,
		Callback = function(value)
			self.Style.Shadows = value
			self:_restyle()
		end,
	})
	look:Dropdown({
		Name = "Color",
		Tooltip = "Color de lo que está activado.",
		Options = { "Verde", "Rojo", "Azul", "Morado", "Rosa", "Amarillo" },
		Default = "Verde",
		Callback = function(value)
			self:SetAccent(ACCENTS[value])
		end,
	})
	look:Dropdown({
		Name = "Tamaño",
		Tooltip = "Escala de los paneles.",
		Options = { "80%", "90%", "100%", "115%", "130%" },
		Default = "100%",
		Callback = function(value)
			self.Style.Scale = tonumber((value:gsub("%%", ""))) / 100
			self:_arrange()
		end,
	})

	local mark = panel:Module({
		Name = "Watermark",
		Tooltip = "Tu marca en una esquina. Clic derecho para editarla.",
		Internal = true,
		Callback = function(enabled)
			self.WatermarkEnabled = enabled
			self:_updateWatermark()
		end,
	})
	mark:Input({
		Name = "Texto",
		Tooltip = "Parte blanca del watermark. Enter para aplicar.",
		Default = self.WatermarkText,
		Callback = function(value)
			self.WatermarkText = value
			self:_updateWatermark()
		end,
	})
	mark:Input({
		Name = "Final",
		Tooltip = "Parte de color, por ejemplo X o V5. Enter para aplicar.",
		Default = self.WatermarkSuffix,
		Callback = function(value)
			self.WatermarkSuffix = value
			self:_updateWatermark()
		end,
	})
	mark:Dropdown({
		Name = "Tono",
		Tooltip = "Color de la parte final.",
		Options = { "Acento", "Blanco", "Verde", "Rojo", "Azul", "Morado", "Rosa", "Amarillo" },
		Callback = function(value)
			self.WatermarkColor = value
			self:_updateWatermark()
		end,
	})
	mark:Dropdown({
		Name = "En",
		Tooltip = "Esquina donde aparece.",
		Options = { "Arriba Izq", "Arriba Der", "Abajo Izq" },
		Callback = function(value)
			self.WatermarkCorner = value
			self:_updateWatermark()
		end,
	})

	local array = panel:Module({
		Name = "ArrayList",
		Tooltip = "Lista en pantalla de los módulos activos.",
		Internal = true,
		Callback = function(enabled)
			self.ArrayEnabled = enabled
			self:_resizeArray()
		end,
	})
	array:Dropdown({
		Name = "Lado",
		Tooltip = "Lado de la pantalla de la lista.",
		Options = { "Derecha", "Izquierda" },
		Callback = function(value)
			self.ArraySide = value
			self:_placeArray()
		end,
	})
	array:Toggle({
		Name = "Titulo",
		Tooltip = "Muestra la cabecera de la lista.",
		Default = true,
		Callback = function(value)
			self.ArrayTitle = value
			self:_placeArray()
		end,
	})
	array:Dropdown({
		Name = "Orden",
		Tooltip = "Ordena por largo del nombre o alfabéticamente.",
		Options = { "Largo", "A-Z" },
		Callback = function(value)
			self.ArrayLayout.SortOrder = value == "A-Z" and Enum.SortOrder.Name or Enum.SortOrder.LayoutOrder
		end,
	})

	local notify = panel:Module({
		Name = "Notificaciones",
		Tooltip = "Avisos en la esquina inferior derecha.",
		Internal = true,
		Callback = function(enabled)
			self.NotifyEnabled = enabled
		end,
	})
	notify:Slider({
		Name = "Duracion",
		Tooltip = "Segundos que dura cada aviso.",
		Min = 1,
		Max = 10,
		Default = self.NotifyDuration,
		Callback = function(value)
			self.NotifyDuration = value
		end,
	})
	notify:Toggle({
		Name = "Avisos",
		Tooltip = "Avisa al activar o desactivar módulos.",
		Default = false,
		Callback = function(value)
			self.NotifyToggles = value
		end,
	})

	local configs = panel:Module({
		Name = "Configs",
		Tooltip = "Guarda y carga tus configuraciones.",
		Static = true,
		Internal = true,
		NoSave = true,
	})
	local nameBox = configs:_textBox("Nombre")
	self:_tooltip(nameBox, "Nombre para la nueva config.")
	local selectButton, autoButton
	local function refresh()
		local selected = self.Selected
		selectButton.Text = "Config: " .. (selected or "ninguna")
		autoButton.Text = "Auto cargar: " .. ((selected and self.Store.auto == selected) and "si" or "no")
	end
	local function step(amount)
		local names = self:ConfigNames()
		if #names > 0 then
			local index = table.find(names, self.Selected) or 1
			self.Selected = names[(index - 1 + amount) % #names + 1]
		end
		refresh()
	end
	selectButton = configs:Button({
		Name = "",
		Tooltip = "Config seleccionada. Clic para cambiar.",
		Callback = function()
			step(1)
		end,
	})
	selectButton.MouseButton2Click:Connect(function()
		step(-1)
	end)
	configs:Button({
		Name = "Guardar",
		Tooltip = "Guarda el estado actual.",
		Callback = function()
			local name = string.sub(string.match(nameBox.Text, "^%s*(.-)%s*$"), 1, 20)
			if name == "" then
				name = self.Selected or "default"
			end
			local stored = self:SaveConfig(name)
			nameBox.Text = ""
			refresh()
			self:Notify("Config", stored and (name .. " guardada") or (name .. ": solo esta sesion"))
		end,
	})
	configs:Button({
		Name = "Cargar",
		Tooltip = "Aplica la config seleccionada.",
		Callback = function()
			local name = self.Selected
			if name and self:LoadConfig(name) then
				self:Notify("Config", name .. " cargada")
			end
			refresh()
		end,
	})
	configs:Button({
		Name = "Borrar",
		Tooltip = "Elimina la config seleccionada.",
		Callback = function()
			local name = self.Selected
			if name then
				self:DeleteConfig(name)
				self:Notify("Config", name .. " borrada")
			end
			refresh()
		end,
	})
	autoButton = configs:Button({
		Name = "",
		Tooltip = "Carga esta config sola al ejecutar.",
		Callback = function()
			local selected = self.Selected
			if selected then
				self.Store.auto = self.Store.auto == selected and "" or selected
				self:_persist()
			end
			refresh()
		end,
	})
	refresh()

	local menu = panel:Module({
		Name = "Menu",
		Tooltip = "Tecla del menú y cierre.",
		Static = true,
		Internal = true,
		NoSave = true,
	})
	local keyButton
	keyButton = menu:Button({
		Name = "Tecla: " .. self.ToggleKey.Name,
		Tooltip = "Tecla para abrir y cerrar el menú.",
		Callback = function()
			self:_listen(keyButton, function(key)
				if key == self.ToggleKey then
					self:SetOpen(false)
				elseif key and key ~= Enum.KeyCode.Backspace then
					self.ToggleKey = key
				end
				keyButton.Text = "Tecla: " .. self.ToggleKey.Name
			end)
		end,
	})
	self.MenuKeyButton = keyButton
	menu:Button({
		Name = "Cerrar GUI",
		Tooltip = "Cierra la interfaz y apaga los módulos.",
		Callback = function()
			self:Destroy()
		end,
	})

	mark:Set(true)
	array:Set(true)
	notify:Set(true)
end

function Panel:_layout()
	local height = 0
	if not self.Collapsed and #self.Modules > 0 then
		height = GAP * (#self.Modules - 1)
		for _, m in ipairs(self.Modules) do
			height += MODULE_H + (m.Expanded and m.SettingsHeight or 0)
		end
	end
	tween(self.Body, 0.3, { Size = UDim2.new(1, 0, 0, height) })
	self.Height = HEADER_H + 8 + height
	self.Frame.Size = UDim2.fromOffset(WIDTH, self.Height)
	self.Library:_arrange()
end

function Panel:Module(options)
	local library = self.Library
	local module = setmetatable({
		Panel = self,
		Library = library,
		Name = options.Name or "Modulo",
		Callback = options.Callback,
		Static = options.Static == true,
		Internal = options.Internal == true,
		Tooltip = options.Tooltip,
		NoSave = options.NoSave == true,
		Id = self.Name .. "/" .. (options.Name or "Modulo"),
		Values = {},
		Enabled = false,
		Expanded = false,
		SettingsHeight = 0,
		Key = options.Key,
	}, Module)

	module.Holder = box(self.Clip, {
		Size = UDim2.new(1, 0, 0, MODULE_H),
		ClipsDescendants = true,
		LayoutOrder = #self.Modules + 1,
	})

	local main = button(module.Holder, { Size = UDim2.new(1, 0, 0, MODULE_H) })
	module.Title = label(main, {
		Text = module.Name,
		TextWrapped = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
	})
	library:_fade(self.Fades, module.Title, "TextTransparency")
	local press = create("UIScale", {}, module.Title)

	module.Settings = box(module.Holder, {
		Position = UDim2.fromOffset(0, MODULE_H),
		Size = UDim2.new(1, 0, 0, 0),
	})
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, module.Settings)

	main.MouseEnter:Connect(function()
		tween(press, 0.2, { Scale = 1.1 })
	end)
	main.MouseLeave:Connect(function()
		tween(press, 0.2, { Scale = 1 })
	end)
	main.MouseButton1Click:Connect(function()
		press.Scale = 0.85
		tween(press, 0.3, { Scale = 1.1 }, Enum.EasingStyle.Back)
		if module.Static then
			module:_expand()
		else
			module:Set(not module.Enabled)
		end
	end)
	main.MouseButton2Click:Connect(function()
		module:_expand()
	end)

	table.insert(self.Modules, module)
	table.insert(library.Modules, module)
	library:_tooltip(main, options.Tooltip or "Clic: activar. Clic derecho: ajustes.")

	table.insert(library.Refreshers, function()
		if module.Enabled then
			module.Title.TextColor3 = library.Style.Accent
			if module.Entry then
				module.Entry:FindFirstChildOfClass("TextLabel").TextColor3 = library.Style.Accent
			end
		end
	end)

	if not module.Static then
		local keyRow = module:_row(24)
		keyRow.LayoutOrder = 1000
		module.KeyButton = module:_textButton(keyRow)
		library:_tooltip(module.KeyButton, "Tecla de este módulo. Backspace la quita.")
		module.KeyButton.MouseButton1Click:Connect(function()
			library:_listen(module.KeyButton, function(key)
				if key == library.ToggleKey then
					module:_refreshKey()
					library:SetOpen(false)
				elseif key == Enum.KeyCode.Backspace then
					module:SetKey(nil)
				elseif key then
					module:SetKey(key)
				else
					module:_refreshKey()
				end
			end)
		end)
		module:_refreshKey()
	end

	self:_layout()
	if library:_saved(module) then
		task.defer(function()
			library:_restoreModule(module)
		end)
	end
	return module
end

function Module:_register(name, get, set)
	self.Values[name] = { Get = get, Set = set }
	local saved = self.Library:_saved(self)
	if saved and saved.values and saved.values[name] ~= nil then
		set(saved.values[name])
	end
end

function Module:_textBox(placeholder)
	local input = create("TextBox", {
		Size = UDim2.new(1, -16, 1, -4),
		Position = UDim2.fromOffset(8, 2),
		BackgroundColor3 = THEME.Text,
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
		Font = Enum.Font.SourceSans,
		PlaceholderText = placeholder,
		PlaceholderColor3 = THEME.SubText,
		Text = "",
		TextColor3 = THEME.Text,
		TextSize = 15,
	}, self:_row(24))
	corners(input, 4, 4)
	self.Library:_fade(self.Panel.Fades, input, "TextTransparency")
	self.Library:_fade(self.Panel.Fades, input, "BackgroundTransparency")
	return input
end

function Module:_expand()
	self.Expanded = not self.Expanded
	tween(self.Holder, 0.3, {
		Size = UDim2.new(1, 0, 0, MODULE_H + (self.Expanded and self.SettingsHeight or 0)),
	})
	self.Panel:_layout()
end

function Module:Set(state)
	if state == self.Enabled then
		return
	end
	local library = self.Library
	self.Enabled = state
	tween(self.Title, 0.25, { TextColor3 = state and library.Style.Accent or THEME.Text })
	if not self.Internal then
		self:_arrayEntry(state)
		if library.NotifyToggles then
			library:Notify(self.Name, state and "Activado" or "Desactivado")
		end
	end
	run(self.Callback, state)
end

function Module:_arrayEntry(state)
	local library = self.Library
	local side = library.ArraySide == "Derecha" and 1 or -1
	if state then
		local holder = box(library.ArrayClip, {
			Name = self.Name,
			Size = UDim2.new(1, 0, 0, ENTRY_H),
			LayoutOrder = -#self.Name,
		})
		local text = label(holder, {
			Text = self.Name,
			Position = UDim2.new(side, 0, 0, 0),
			TextColor3 = library.Style.Accent,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		tween(text, 0.35, { Position = UDim2.new(0, 0, 0, 0) })
		self.Entry = holder
		library:_resizeArray()
	elseif self.Entry then
		local holder = self.Entry
		self.Entry = nil
		tween(holder:FindFirstChildOfClass("TextLabel"), 0.25, { Position = UDim2.new(side, 0, 0, 0) })
		task.delay(0.25, function()
			holder:Destroy()
			library:_resizeArray()
		end)
	end
end

function Module:SetKey(key)
	self.Key = key
	self:_refreshKey()
end

function Module:_refreshKey()
	if self.KeyButton then
		self.KeyButton.Text = "Tecla: " .. (self.Key and self.Key.Name or "ninguna")
	end
end

function Module:_row(height)
	local row = box(self.Settings, {
		Size = UDim2.new(1, 0, 0, height),
		LayoutOrder = #self.Settings:GetChildren(),
	})
	self.SettingsHeight += height
	self.Settings.Size = UDim2.new(1, 0, 0, self.SettingsHeight)
	if self.Expanded then
		self.Holder.Size = UDim2.new(1, 0, 0, MODULE_H + self.SettingsHeight)
		self.Panel:_layout()
	end
	return row
end

function Module:_textButton(row)
	local b = button(row, {
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -12, 1, 0),
		Font = Enum.Font.SourceSans,
		TextColor3 = THEME.SubText,
		TextSize = 15,
	})
	fit(b, 16)
	self.Library:_fade(self.Panel.Fades, b, "TextTransparency")
	return b
end

function Module:_resizeRow(row, height)
	local delta = height - row.Size.Y.Offset
	row.Size = UDim2.new(1, 0, 0, height)
	self.SettingsHeight += delta
	self.Settings.Size = UDim2.new(1, 0, 0, self.SettingsHeight)
	if self.Expanded then
		tween(self.Holder, 0.25, { Size = UDim2.new(1, 0, 0, MODULE_H + self.SettingsHeight) })
		self.Panel:_layout()
	end
end

function Module:Button(options)
	local b = self:_textButton(self:_row(24))
	b.Text = options.Name
	self.Library:_tooltip(b, options.Tooltip)
	b.MouseButton1Click:Connect(function()
		run(options.Callback)
	end)
	return b
end

function Module:Input(options)
	local value = tostring(options.Default or "")
	local input = self:_textBox(options.Name)
	input.Text = value
	self.Library:_tooltip(input, options.Tooltip)
	local function get()
		return value
	end
	local function set(new)
		if type(new) ~= "string" then
			return
		end
		new = string.sub(new, 1, 24)
		input.Text = new
		if new ~= value then
			value = new
			run(options.Callback, value)
		end
	end
	input.FocusLost:Connect(function()
		set(input.Text)
	end)
	self:_register(options.Name, get, set)
	return get
end

function Module:Toggle(options)
	local library = self.Library
	local value = options.Default == true
	local b = self:_textButton(self:_row(24))
	library:_tooltip(b, options.Tooltip)
	local function refresh()
		b.Text = options.Name .. (value and ": si" or ": no")
		tween(b, 0.2, { TextColor3 = value and library.Style.Accent or THEME.SubText })
	end
	local function get()
		return value
	end
	local function set(new)
		new = new == true
		if new ~= value then
			value = new
			refresh()
			run(options.Callback, value)
		end
	end
	b.MouseButton1Click:Connect(function()
		set(not value)
	end)
	table.insert(library.Refreshers, refresh)
	refresh()
	self:_register(options.Name, get, set)
	return get
end

function Module:_dropdown(options, multi)
	local library = self.Library
	local list = options.Options
	local selected = {}
	if multi then
		for _, item in ipairs(options.Default or {}) do
			if table.find(list, item) then
				selected[item] = true
			end
		end
	else
		selected[list[table.find(list, options.Default) or 1]] = true
	end

	local closed, optionHeight = 24, 22
	local row = self:_row(closed)
	row.ClipsDescendants = true
	local head = self:_textButton(row)
	head.Size = UDim2.new(1, -12, 0, closed)
	library:_tooltip(head, options.Tooltip)

	local open = false
	local entries = {}

	local function chosen()
		local out = {}
		for _, item in ipairs(list) do
			if selected[item] then
				table.insert(out, item)
			end
		end
		return out
	end

	local function get()
		if multi then
			return chosen()
		end
		return chosen()[1]
	end

	local function refresh()
		local current = chosen()
		local summary
		if #current == 0 then
			summary = "ninguno"
		elseif #current <= 2 then
			summary = table.concat(current, ", ")
		else
			summary = #current .. " elegidos"
		end
		head.Text = options.Name .. ": " .. summary .. (open and "  ▲" or "  ▼")
		for item, entry in pairs(entries) do
			entry.TextColor3 = selected[item] and library.Style.Accent or THEME.SubText
		end
	end

	local function setOpen(state)
		open = state
		self:_resizeRow(row, open and closed + #list * optionHeight or closed)
		refresh()
	end

	local function set(new)
		if multi then
			if type(new) ~= "table" then
				return
			end
			local before = table.concat(chosen(), "\0")
			selected = {}
			for _, item in ipairs(new) do
				if table.find(list, item) then
					selected[item] = true
				end
			end
			refresh()
			if before ~= table.concat(chosen(), "\0") then
				run(options.Callback, chosen())
			end
		elseif table.find(list, new) and not selected[new] then
			selected = { [new] = true }
			refresh()
			run(options.Callback, new)
		end
	end

	for i, item in ipairs(list) do
		local entry = button(row, {
			Position = UDim2.fromOffset(12, closed + (i - 1) * optionHeight),
			Size = UDim2.new(1, -24, 0, optionHeight),
			Font = Enum.Font.SourceSans,
			Text = tostring(item),
			TextSize = 15,
			TextColor3 = THEME.SubText,
		})
		fit(entry, 15)
		library:_fade(self.Panel.Fades, entry, "TextTransparency")
		entries[item] = entry
		entry.MouseButton1Click:Connect(function()
			if multi then
				selected[item] = not selected[item] or nil
				refresh()
				run(options.Callback, chosen())
			else
				set(item)
				setOpen(false)
			end
		end)
	end

	head.MouseButton1Click:Connect(function()
		setOpen(not open)
	end)
	table.insert(library.Refreshers, refresh)
	refresh()
	self:_register(options.Name, get, set)
	return get
end

function Module:Dropdown(options)
	return self:_dropdown(options, false)
end

function Module:MultiDropdown(options)
	return self:_dropdown(options, true)
end

function Module:Slider(options)
	local library = self.Library
	local min, max, step = options.Min, options.Max, options.Step or 1
	local value = math.clamp(options.Default or min, min, max)
	local row = self:_row(36)
	library:_tooltip(row, options.Tooltip)
	local text = label(row, {
		Size = UDim2.new(1, -12, 0, 20),
		Position = UDim2.fromOffset(6, 0),
		Font = Enum.Font.SourceSans,
		TextColor3 = THEME.SubText,
		TextSize = 15,
	})
	fit(text, 16)
	local bar = button(row, {
		Size = UDim2.new(1, -20, 0, 6),
		Position = UDim2.fromOffset(10, 23),
		BackgroundColor3 = THEME.Text,
		BackgroundTransparency = 0.8,
	})
	corners(bar, 3, 3)
	local fill = box(bar, { BackgroundColor3 = library.Style.Accent, BackgroundTransparency = 0 })
	corners(fill, 3, 3)

	local fades = self.Panel.Fades
	library:_fade(fades, text, "TextTransparency")
	library:_fade(fades, bar, "BackgroundTransparency")
	library:_fade(fades, fill, "BackgroundTransparency")
	table.insert(library.Refreshers, function()
		fill.BackgroundColor3 = library.Style.Accent
	end)

	local function refresh()
		text.Text = options.Name .. ": " .. tostring(value)
		local alpha = max > min and (value - min) / (max - min) or 0
		tween(fill, 0.1, { Size = UDim2.new(alpha, 0, 1, 0) })
	end
	local function get()
		return value
	end
	local function set(new)
		if type(new) ~= "number" then
			return
		end
		new = math.clamp(new, min, max)
		if new ~= value then
			value = new
			refresh()
			run(options.Callback, value)
		end
	end
	local function update(position)
		local alpha = math.clamp((position.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
		local raw = min + math.floor((max - min) * alpha / step + 0.5) * step
		set(math.clamp(math.floor(raw * 1000 + 0.5) / 1000, min, max))
	end
	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			library.Dragging = update
			update(input.Position)
		end
	end)
	refresh()
	self:_register(options.Name, get, set)
	return get
end

return Library

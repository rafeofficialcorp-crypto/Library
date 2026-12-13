--[[
	MythosLib - Click GUI estilo "hacked client"
	RightShift  : abrir / cerrar
	Clic izq.   : activar módulo
	Clic der.   : ajustes del módulo  |  en el título: plegar panel
	Arrastrar el título para mover el panel
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

local THEME = {
	Text = Color3.fromRGB(255, 255, 255),
	SubText = Color3.fromRGB(190, 190, 195),
	Accent = Color3.fromRGB(87, 255, 61),
	Fallback = Color3.fromRGB(18, 18, 22), -- si el cliente no soporta UIBlur
}

local WIDTH = 150
local HEADER_H = 40
local MODULE_H = 47
local GAP = 6
local PAD = 8
local MOUSE_BIND = "MythosLib_Mouse"

----------------------------------------------------------------------
-- Utilidades
----------------------------------------------------------------------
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
		base.Font = nil -- Font pisaría a FontFace (negrita + cursiva)
	end
	return create("TextLabel", base, parent)
end

local function button(parent, props)
	local base = {
		BackgroundTransparency = 1,
		BackgroundColor3 = THEME.Text,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	return create("TextButton", base, parent)
end

local function corners(parent, top, bottom)
	local c = create("UICorner", { CornerRadius = UDim.new(0, math.max(top, bottom)) }, parent)
	pcall(function()
		c.TopLeftRadius = UDim.new(0, top)
		c.TopRightRadius = UDim.new(0, top)
		c.BottomLeftRadius = UDim.new(0, bottom)
		c.BottomRightRadius = UDim.new(0, bottom)
	end)
end

-- UIShadow y UIBlur son nuevos: si no existen, no se rompe nada
local function shadow(parent, radius, color, transparency)
	local ok, s = pcall(function()
		local s = Instance.new("UIShadow")
		s.BlurRadius = UDim.new(0, radius)
		s.Color = color
		s.Transparency = transparency
		s.Parent = parent
		return s
	end)
	return ok and s or nil
end

local function blur(parent)
	local ok, b = pcall(function()
		local b = Instance.new("UIBlur")
		b.Color = Color3.fromRGB(120, 120, 120)
		b.Strength = Enum.UIBlurStrength.Light
		b.Transparency = 0.11
		b.Parent = parent
		return b
	end)
	return ok and b or nil
end

----------------------------------------------------------------------
-- Librería
----------------------------------------------------------------------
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
		Generation = 0,
		Scroll = 0,
	}, Library)

	local parent = LocalPlayer:WaitForChild("PlayerGui")
	local old = parent:FindFirstChild("MythosLib")
	if old then
		old:Destroy() -- evita duplicados al ejecutar dos veces
	end

	self.Gui = create("ScreenGui", {
		Name = "MythosLib",
		DisplayOrder = 100,
		IgnoreGuiInset = true,
		ResetOnSpawn = false, -- que no desaparezca al morir
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, parent)

	-- Fondo oscuro y paneles
	self.Root = create("Frame", {
		Name = "Bg",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		Visible = false,
	}, self.Gui)
	self:_fade(self.Fades, self.Root, "BackgroundTransparency")

	-- Un botón Modal libera el mouse incluso en primera persona
	self.Modal = button(self.Root, { Size = UDim2.new(0, 0, 0, 0), Modal = true })

	-- Lista de módulos activos (arriba a la derecha)
	self.ArrayList = create("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 60),
		Size = UDim2.new(0, 220, 1, -70),
		BackgroundTransparency = 1,
		ZIndex = 0, -- con el menú abierto queda detrás de los paneles
	}, self.Gui)
	create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
	}, self.ArrayList)

	-- Notificaciones (abajo a la derecha)
	self.Notifications = create("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 1, -12),
		Size = UDim2.new(0, 250, 0.5, 0),
		BackgroundTransparency = 1,
	}, self.Gui)
	create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 8),
	}, self.Notifications)

	self:_connect(UserInputService.InputBegan, function(input, processed)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		if UserInputService:GetFocusedTextBox() then
			return
		end

		if self.Listening then -- asignando una tecla
			local module = self.Listening
			self.Listening = nil
			if input.KeyCode == self.ToggleKey then
				module:_refreshKey() -- la tecla del menú no se puede asignar
				self:SetOpen(false)
			else
				module:SetKey(input.KeyCode ~= Enum.KeyCode.Backspace and input.KeyCode or nil)
			end
		elseif input.KeyCode == self.ToggleKey then
			-- se ignora "processed": el Shift Lock de Roblox también usa RightShift
			self:SetOpen(not self.IsOpen)
		elseif not processed then
			for _, module in ipairs(self.Modules) do
				if module.Key == input.KeyCode then
					module:Set(not module.Enabled)
				end
			end
		end
	end)

	-- Reacomodar si cambia el tamaño de la pantalla
	self:_connect(self.Gui:GetPropertyChangedSignal("AbsoluteSize"), function()
		self:_arrange()
	end)

	-- Arrastre de paneles y sliders, y scroll con la rueda
	self:_connect(UserInputService.InputChanged, function(input)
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

	self:Notify(self.Title, "Presiona " .. self.ToggleKey.Name .. " para abrir", 4)
	return self
end

function Library:_connect(signal, fn)
	table.insert(self.Connections, signal:Connect(fn))
end

-- Registra una propiedad de transparencia para animarla al abrir/cerrar
function Library:_fade(list, inst, property)
	if not inst then
		return
	end
	table.insert(list, { inst, property, inst[property] })
	if not self.IsOpen then
		inst[property] = 1
	end
end

function Library:_applyFade(list, visible, time)
	for _, f in ipairs(list) do
		tween(f[1], time, { [f[2]] = visible and f[3] or 1 })
	end
end

function Library:_lockMouse(open)
	if open then
		self.OldBehavior = UserInputService.MouseBehavior
		self.OldIcon = UserInputService.MouseIconEnabled
		-- Se fuerza cada frame, después de la cámara y de los scripts del juego
		local function unlock()
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end
		RunService:BindToRenderStep(MOUSE_BIND, Enum.RenderPriority.Last.Value + 1, unlock)
		-- por si el juego bloquea el mouse desde RenderStepped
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
		self.Listening = nil
		for _, module in ipairs(self.Modules) do
			module:_refreshKey()
		end
	end
	self:_applyFade(self.Fades, open, 0.3)

	-- Entrada en cascada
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
	local holder = create("Frame", {
		Size = UDim2.new(1, 0, 0, 52),
		BackgroundTransparency = 1,
	}, self.Notifications)
	local card = create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(1.2, 0, 0, 0),
		BackgroundColor3 = THEME.Fallback,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
	}, holder)
	corners(card, 8, 8)
	label(card, {
		Text = title,
		Size = UDim2.new(1, -20, 0, 24),
		Position = UDim2.fromOffset(10, 3),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = THEME.Accent,
	})
	label(card, {
		Text = text,
		Size = UDim2.new(1, -20, 0, 20),
		Position = UDim2.fromOffset(10, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 15,
	})
	tween(card, 0.35, { Position = UDim2.new(0, 0, 0, 0) })
	task.delay(duration or 3, function()
		if holder.Parent then
			tween(card, 0.3, { Position = UDim2.new(1.2, 0, 0, 0) })
			task.wait(0.3)
			holder:Destroy()
		end
	end)
end

function Library:_cleanup()
	if self.Dead then
		return
	end
	self.Dead = true
	for _, module in ipairs(self.Modules) do
		if module.Enabled then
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

----------------------------------------------------------------------
-- Acomodo automático
----------------------------------------------------------------------
function Library:_screen()
	local size = self.Gui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		size = workspace.CurrentCamera.ViewportSize
	end
	return size
end

-- Llena la fila de izquierda a derecha; el que no cabe baja a la
-- siguiente fila, y así sucesivamente
function Library:_arrange()
	local screen = self:_screen()
	local scale = math.clamp(screen.Y / 900, 0.65, 1)
	local margin, top, gap = 24, 70, 22 * scale
	local width = WIDTH * scale
	local count = math.max(1, math.floor((screen.X - margin * 2 + gap) / (width + gap)))

	local columns = {}
	for i = 1, count do
		columns[i] = top
	end

	local bottom = top
	for index, panel in ipairs(self.Panels) do
		panel.BaseScale = scale
		if not panel.Manual then
			-- columna fija según el orden: al abrir ajustes no saltan de lado
			local column = (index - 1) % count + 1
			local x = margin + (column - 1) * (width + gap)
			local y = columns[column]
			panel.Slot = Vector2.new(x, y)
			columns[column] = y + panel.Height * scale + gap
			bottom = math.max(bottom, columns[column])
		end
	end

	-- Si hay más paneles que alto de pantalla, se recorren con la rueda
	self.Scroll = math.clamp(self.Scroll, 0, math.max(0, bottom - screen.Y))

	for _, panel in ipairs(self.Panels) do
		local x, y
		if panel.Manual then -- movido a mano: solo se evita que se salga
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

----------------------------------------------------------------------
-- Paneles
----------------------------------------------------------------------
function Library:Panel(name)
	local panel = setmetatable({
		Library = self,
		Modules = {},
		Fades = {},
		Collapsed = false,
		Manual = false,
		BaseScale = 1,
		Height = HEADER_H + 8,
		Home = UDim2.fromOffset(0, 0),
	}, Panel)

	panel.Frame = create("Frame", {
		Name = name,
		Size = UDim2.fromOffset(WIDTH, HEADER_H + 8),
		BackgroundTransparency = 1,
	}, self.Root)
	panel.Scale = create("UIScale", {}, panel.Frame)

	local function glass(frame, top, bottom)
		corners(frame, top, bottom)
		local b = blur(frame)
		if b then
			self:_fade(panel.Fades, b, "Transparency")
		else
			frame.BackgroundColor3 = THEME.Fallback
			frame.BackgroundTransparency = 0.2
			self:_fade(panel.Fades, frame, "BackgroundTransparency")
		end
		self:_fade(panel.Fades, shadow(frame, 20, Color3.new(0, 0, 0), 0.5), "Transparency")
	end

	local header = button(panel.Frame, { Name = "Header", Size = UDim2.new(1, 0, 0, HEADER_H) })
	glass(header, 14, 6)
	local title = label(header, {
		Text = name,
		FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.Bold, Enum.FontStyle.Italic),
		TextSize = 20,
	})
	self:_fade(panel.Fades, title, "TextTransparency")

	panel.Body = create("Frame", {
		Name = "Body",
		Position = UDim2.fromOffset(0, HEADER_H + 8),
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, panel.Frame)
	glass(panel.Body, 6, 14)
	self:_fade(panel.Fades, shadow(panel.Body, 120, Color3.new(1, 1, 1), 0.9), "Transparency")

	panel.Clip = create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, panel.Body)
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, GAP) }, panel.Clip)
	create("UIPadding", { PaddingTop = UDim.new(0, PAD), PaddingBottom = UDim.new(0, PAD) }, panel.Clip)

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
	header.MouseButton2Click:Connect(function()
		panel.Collapsed = not panel.Collapsed
		panel:_layout()
	end)

	table.insert(self.Panels, panel)
	panel:_layout()
	return panel
end

function Panel:_layout()
	local height = 0
	if not self.Collapsed and #self.Modules > 0 then
		height = PAD * 2 + GAP * (#self.Modules - 1)
		for _, m in ipairs(self.Modules) do
			height += MODULE_H + (m.Expanded and m.SettingsHeight or 0)
		end
	end
	tween(self.Body, 0.3, { Size = UDim2.new(1, 0, 0, height) })
	self.Height = HEADER_H + 8 + height
	self.Frame.Size = UDim2.fromOffset(WIDTH, self.Height)
	self.Library:_arrange()
end

----------------------------------------------------------------------
-- Módulos
----------------------------------------------------------------------
function Panel:Module(options)
	local library = self.Library
	local module = setmetatable({
		Panel = self,
		Library = library,
		Name = options.Name or "Modulo",
		Callback = options.Callback,
		Enabled = false,
		Expanded = false,
		SettingsHeight = 0,
		Key = options.Key,
	}, Module)

	module.Holder = create("Frame", {
		Size = UDim2.new(1, 0, 0, MODULE_H),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		LayoutOrder = #self.Modules + 1,
	}, self.Clip)

	local main = button(module.Holder, { Size = UDim2.new(1, 0, 0, MODULE_H) })
	module.Title = label(main, { Text = module.Name, TextWrapped = true })
	library:_fade(self.Fades, module.Title, "TextTransparency")
	local press = create("UIScale", {}, module.Title)

	module.Settings = create("Frame", {
		Position = UDim2.fromOffset(0, MODULE_H),
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
	}, module.Holder)
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, module.Settings)

	main.MouseEnter:Connect(function()
		tween(main, 0.2, { BackgroundTransparency = 0.9 })
		tween(press, 0.2, { Scale = 1.08 })
	end)
	main.MouseLeave:Connect(function()
		tween(main, 0.2, { BackgroundTransparency = 1 })
		tween(press, 0.2, { Scale = 1 })
	end)
	main.MouseButton1Click:Connect(function()
		press.Scale = 0.85
		tween(press, 0.3, { Scale = 1.08 }, Enum.EasingStyle.Back)
		module:Set(not module.Enabled)
	end)
	main.MouseButton2Click:Connect(function()
		module.Expanded = not module.Expanded
		tween(module.Holder, 0.3, {
			Size = UDim2.new(1, 0, 0, MODULE_H + (module.Expanded and module.SettingsHeight or 0)),
		})
		self:_layout()
	end)

	table.insert(self.Modules, module)
	table.insert(library.Modules, module)

	-- Todos los módulos traen su fila de tecla
	local keyRow = module:_row(24)
	keyRow.LayoutOrder = 1000
	module.KeyButton = module:_textButton(keyRow)
	module.KeyButton.MouseButton1Click:Connect(function()
		library.Listening = module
		module.KeyButton.Text = "Presiona una tecla..."
	end)
	module:_refreshKey()

	self:_layout()
	return module
end

function Module:Set(state)
	if state == self.Enabled then
		return
	end
	self.Enabled = state
	-- Como pedía tu nota: cambia el color del título de blanco a verde
	tween(self.Title, 0.25, { TextColor3 = state and THEME.Accent or THEME.Text })
	self:_arrayEntry(state)
	run(self.Callback, state)
end

function Module:_arrayEntry(state)
	if state then
		local holder = create("Frame", {
			Size = UDim2.new(1, 0, 0, 22),
			BackgroundTransparency = 1,
			LayoutOrder = -#self.Name, -- los nombres largos arriba
		}, self.Library.ArrayList)
		local text = label(holder, {
			Text = self.Name,
			Position = UDim2.new(1, 0, 0, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = THEME.Accent,
			TextStrokeTransparency = 0.6,
		})
		tween(text, 0.35, { Position = UDim2.new(0, 0, 0, 0) })
		self.Entry = holder
	elseif self.Entry then
		local holder = self.Entry
		self.Entry = nil
		tween(holder:FindFirstChildOfClass("TextLabel"), 0.25, { Position = UDim2.new(1, 0, 0, 0) })
		task.delay(0.25, function()
			holder:Destroy()
		end)
	end
end

function Module:SetKey(key)
	self.Key = key
	self:_refreshKey()
end

function Module:_refreshKey()
	self.KeyButton.Text = "Tecla: " .. (self.Key and self.Key.Name or "ninguna")
end

function Module:_row(height)
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, height),
		BackgroundTransparency = 1,
		LayoutOrder = #self.Settings:GetChildren(),
	}, self.Settings)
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
		Size = UDim2.new(1, 0, 1, 0),
		Font = Enum.Font.SourceSans,
		TextColor3 = THEME.SubText,
		TextSize = 15,
	})
	self.Library:_fade(self.Panel.Fades, b, "TextTransparency")
	return b
end

function Module:Toggle(options)
	local value = options.Default == true
	local b = self:_textButton(self:_row(24))
	local function refresh()
		b.Text = options.Name .. (value and ": si" or ": no")
		tween(b, 0.2, { TextColor3 = value and THEME.Accent or THEME.SubText })
	end
	b.MouseButton1Click:Connect(function()
		value = not value
		refresh()
		run(options.Callback, value)
	end)
	refresh()
	return function()
		return value
	end
end

function Module:Dropdown(options)
	local list = options.Options
	local index = table.find(list, options.Default) or 1
	local b = self:_textButton(self:_row(24))
	local function refresh()
		b.Text = options.Name .. ": " .. tostring(list[index])
	end
	local function move(step)
		index = (index - 1 + step) % #list + 1
		refresh()
		run(options.Callback, list[index])
	end
	b.MouseButton1Click:Connect(function()
		move(1)
	end)
	b.MouseButton2Click:Connect(function()
		move(-1)
	end)
	refresh()
	return function()
		return list[index]
	end
end

function Module:Slider(options)
	local min, max, step = options.Min, options.Max, options.Step or 1
	local value = math.clamp(options.Default or min, min, max)
	local row = self:_row(36)
	local text = label(row, {
		Size = UDim2.new(1, -20, 0, 20),
		Position = UDim2.fromOffset(10, 0),
		Font = Enum.Font.SourceSans,
		TextColor3 = THEME.SubText,
		TextSize = 15,
	})
	local bar = button(row, {
		Size = UDim2.new(1, -24, 0, 6),
		Position = UDim2.fromOffset(12, 23),
		BackgroundTransparency = 0.8,
	})
	corners(bar, 3, 3)
	local fill = create("Frame", { BackgroundColor3 = THEME.Accent, BorderSizePixel = 0 }, bar)
	corners(fill, 3, 3)

	local fades = self.Panel.Fades
	self.Library:_fade(fades, text, "TextTransparency")
	self.Library:_fade(fades, bar, "BackgroundTransparency")
	self.Library:_fade(fades, fill, "BackgroundTransparency")

	local function refresh()
		text.Text = options.Name .. ": " .. tostring(value)
		local alpha = max > min and (value - min) / (max - min) or 0
		tween(fill, 0.1, { Size = UDim2.new(alpha, 0, 1, 0) })
	end
	local function update(position)
		local alpha = math.clamp((position.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
		local raw = min + math.floor((max - min) * alpha / step + 0.5) * step
		local new = math.clamp(math.floor(raw * 1000 + 0.5) / 1000, min, max)
		if new ~= value then
			value = new
			refresh()
			run(options.Callback, value)
		end
	end
	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			self.Library.Dragging = update
			update(input.Position)
		end
	end)
	refresh()
	return function()
		return value
	end
end

return Library

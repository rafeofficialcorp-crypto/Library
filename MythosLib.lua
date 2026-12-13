local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

local THEME = {
	Text = Color3.fromRGB(255, 255, 255),
	SubText = Color3.fromRGB(190, 190, 195),
	Accent = Color3.fromRGB(87, 255, 61),
	Fallback = Color3.fromRGB(18, 18, 22),
}

local FONT_FILE = "rbxasset://fonts/families/SourceSansPro.json"
local WIDTH = 113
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

local function corners(parent, top, bottom)
	local c = create("UICorner", { CornerRadius = UDim.new(0, math.max(top, bottom)) }, parent)
	pcall(function()
		c.TopLeftRadius = UDim.new(0, top)
		c.TopRightRadius = UDim.new(0, top)
		c.BottomLeftRadius = UDim.new(0, bottom)
		c.BottomRightRadius = UDim.new(0, bottom)
	end)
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

local function glass(frame, kind)
	local isHeader = kind == "header"
	corners(frame, isHeader and 14 or 6, isHeader and 6 or 14)

	local parts = {}
	local b = blur(frame, isHeader and 0 or 0.11)
	if b then
		table.insert(parts, { b, "Transparency" })
	else
		frame.BackgroundColor3 = THEME.Fallback
		frame.BackgroundTransparency = 0.2
		table.insert(parts, { frame, "BackgroundTransparency" })
	end

	local dark = shadow(frame, 20, Color3.new(0, 0, 0), 0.5)
	if dark then
		table.insert(parts, { dark, "Transparency" })
	end

	if not isHeader then
		local glow = shadow(frame, 120, Color3.new(1, 1, 1), 0.9)
		if glow then
			table.insert(parts, { glow, "Transparency" })
		end
	end

	return parts
end

local function heading(parent, text)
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
	local glow = shadow(title, 90, Color3.new(1, 1, 1), 0.5)
	return title, glow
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
		Generation = 0,
		Scroll = 0,
	}, Library)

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
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
		Size = UDim2.new(1, 0, 1, 0),
		Visible = false,
	})
	self:_fade(self.Fades, self.Root, "BackgroundTransparency")
	self:_fade(self.Fades, shadow(self.Root, 35, Color3.new(0, 0, 0), 0.5), "Transparency")

	self.Modal = button(self.Root, { Size = UDim2.new(0, 0, 0, 0), Modal = true })

	self:_buildArrayList()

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
			local module = self.Listening
			self.Listening = nil
			if input.KeyCode == self.ToggleKey then
				module:_refreshKey()
				self:SetOpen(false)
			else
				module:SetKey(input.KeyCode ~= Enum.KeyCode.Backspace and input.KeyCode or nil)
			end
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

function Library:_fade(list, inst, property)
	if not inst then
		return
	end
	table.insert(list, { inst, property, inst[property] })
	if not self.IsOpen then
		inst[property] = 1
	end
end

function Library:_fadeParts(list, parts)
	for _, part in ipairs(parts) do
		self:_fade(list, part[1], part[2])
	end
end

function Library:_applyFade(list, visible, time)
	for _, f in ipairs(list) do
		tween(f[1], time, { [f[2]] = visible and f[3] or 1 })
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

	local header = box(self.ArrayList, { Size = UDim2.new(1, 0, 0, HEADER_H) })
	glass(header, "header")
	heading(header, "Activos")

	self.ArrayBody = box(self.ArrayList, {
		Position = UDim2.fromOffset(0, HEADER_H + 8),
		Size = UDim2.new(1, 0, 0, 0),
	})
	glass(self.ArrayBody, "body")

	self.ArrayClip = box(self.ArrayBody, {
		Size = UDim2.new(1, 0, 1, 0),
		ClipsDescendants = true,
	})
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, self.ArrayClip)
	create("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, self.ArrayClip)
end

function Library:_resizeArray()
	local count = 0
	for _, module in ipairs(self.Modules) do
		if module.Enabled then
			count += 1
		end
	end
	self.ArrayList.Visible = count > 0
	tween(self.ArrayBody, 0.25, { Size = UDim2.new(1, 0, 0, count > 0 and count * ENTRY_H + 8 or 0) })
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
		self.Listening = nil
		for _, module in ipairs(self.Modules) do
			module:_refreshKey()
		end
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
	local height = HEADER_H + 8 + NOTIFY_BODY_H
	local holder = box(self.Notifications, { Size = UDim2.new(1, 0, 0, height) })
	local card = box(holder, {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(1.3, 0, 0, 0),
	})

	local header = box(card, { Size = UDim2.new(1, 0, 0, HEADER_H) })
	glass(header, "header")
	heading(header, title)

	local body = box(card, {
		Position = UDim2.fromOffset(0, HEADER_H + 8),
		Size = UDim2.new(1, 0, 0, NOTIFY_BODY_H),
	})
	glass(body, "body")
	local message = label(body, {
		Text = text,
		Position = UDim2.fromOffset(8, 5),
		Size = UDim2.new(1, -16, 1, -10),
		TextScaled = true,
		TextWrapped = true,
	})
	create("UITextSizeConstraint", { MaxTextSize = 18 }, message)

	tween(card, 0.45, { Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Back)
	task.delay(duration or 3, function()
		if holder.Parent then
			tween(card, 0.3, { Position = UDim2.new(1.3, 0, 0, 0) })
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

function Library:_screen()
	local size = self.Gui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		size = workspace.CurrentCamera.ViewportSize
	end
	return size
end

function Library:_arrange()
	local screen = self:_screen()
	local scale = math.clamp(screen.Y / 900, 0.65, 1)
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

	panel.Frame = box(self.Root, {
		Name = name,
		Size = UDim2.fromOffset(WIDTH, HEADER_H + 8),
	})
	panel.Scale = create("UIScale", {}, panel.Frame)

	local header = button(panel.Frame, { Name = "Header", Size = UDim2.new(1, 0, 0, HEADER_H) })
	self:_fadeParts(panel.Fades, glass(header, "header"))
	local title, titleGlow = heading(header, name)
	self:_fade(panel.Fades, title, "TextTransparency")
	self:_fade(panel.Fades, titleGlow, "Transparency")

	panel.Body = box(panel.Frame, {
		Name = "Body",
		Position = UDim2.fromOffset(0, HEADER_H + 8),
		Size = UDim2.new(1, 0, 0, 0),
	})
	self:_fadeParts(panel.Fades, glass(panel.Body, "body"))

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

	local keyRow = module:_row(24)
	keyRow.LayoutOrder = 1000
	module.KeyButton = module:_textButton(keyRow)
	module.KeyButton.MouseButton1Click:Connect(function()
		library.Listening = module
		module.KeyButton.Text = "Pulsa tecla..."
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
	tween(self.Title, 0.25, { TextColor3 = state and THEME.Accent or THEME.Text })
	self:_arrayEntry(state)
	run(self.Callback, state)
end

function Module:_arrayEntry(state)
	local library = self.Library
	if state then
		local holder = box(library.ArrayClip, {
			Size = UDim2.new(1, 0, 0, ENTRY_H),
			LayoutOrder = -#self.Name,
		})
		local text = label(holder, {
			Text = self.Name,
			Position = UDim2.new(1, 0, 0, 0),
			TextColor3 = THEME.Accent,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		tween(text, 0.35, { Position = UDim2.new(0, 0, 0, 0) })
		self.Entry = holder
		library:_resizeArray()
	elseif self.Entry then
		local holder = self.Entry
		self.Entry = nil
		tween(holder:FindFirstChildOfClass("TextLabel"), 0.25, { Position = UDim2.new(1, 0, 0, 0) })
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
	self.KeyButton.Text = "Tecla: " .. (self.Key and self.Key.Name or "ninguna")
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
		Size = UDim2.new(1, 0, 1, 0),
		Font = Enum.Font.SourceSans,
		TextColor3 = THEME.SubText,
		TextSize = 15,
		TextTruncate = Enum.TextTruncate.AtEnd,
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
		Size = UDim2.new(1, -12, 0, 20),
		Position = UDim2.fromOffset(6, 0),
		Font = Enum.Font.SourceSans,
		TextColor3 = THEME.SubText,
		TextSize = 15,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local bar = button(row, {
		Size = UDim2.new(1, -20, 0, 6),
		Position = UDim2.fromOffset(10, 23),
		BackgroundColor3 = THEME.Text,
		BackgroundTransparency = 0.8,
	})
	corners(bar, 3, 3)
	local fill = box(bar, { BackgroundColor3 = THEME.Accent, BackgroundTransparency = 0 })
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

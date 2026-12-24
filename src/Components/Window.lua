local UserInputService = game:GetService("UserInputService")
local Mouse = game:GetService("Players").LocalPlayer:GetMouse()
local Workspace = game:GetService("Workspace")

local Root = script.Parent.Parent
local Flipper = require(Root.Packages.Flipper)
local Creator = require(Root.Creator)
local Acrylic = require(Root.Acrylic)
local Assets = require(script.Parent.Assets)
local Components = script.Parent

local Spring = Flipper.Spring.new
local Instant = Flipper.Instant.new
local New = Creator.New

return function(Config)
	local Library = require(Root)
	local Camera = Workspace.CurrentCamera

	local Window = {
		Minimized = false,
		Maximized = false,
		Size = Config.Size,
		CurrentPos = 0,
		TabWidth = Config.TabWidth,
		Position = UDim2.fromOffset(
			(Camera and Camera.ViewportSize.X or 1920) / 2 - Config.Size.X.Offset / 2,
			(Camera and Camera.ViewportSize.Y or 1080) / 2 - Config.Size.Y.Offset / 2
		),
	}

	local Dragging, DragInput, MousePos, StartPos = false, nil, nil, nil
	local Resizing, ResizePos = false, nil
	local MinimizeNotif = false
	local ActiveMoveConn = nil
	local ActiveEndConn = nil
	local ActiveDragChangedConn = nil

	Window.AcrylicPaint = Acrylic.AcrylicPaint()

	local Selector = New("Frame", {
		Size = UDim2.fromOffset(4, 0),
		BackgroundColor3 = Color3.fromRGB(76, 194, 255),
		Position = UDim2.fromOffset(0, 17),
		AnchorPoint = Vector2.new(0, 0.5),
		ThemeTag = {
			BackgroundColor3 = "Accent",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 2),
		}),
	})

	local ResizeStartFrame = New("Frame", {
		Size = UDim2.fromOffset(20, 20),
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -20, 1, -20),
	})

	Window.TabHolder = New("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ScrollBarImageTransparency = 1,
		ScrollBarThickness = 0,
		BorderSizePixel = 0,
		CanvasSize = UDim2.fromScale(0, 0),
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, {
		New("UIListLayout", {
			Padding = UDim.new(0, 4),
		}),
	})

	local TabFrame = New("Frame", {
		Size = UDim2.new(0, Window.TabWidth, 1, -66),
		Position = UDim2.new(0, 12, 0, 54),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, {
		Window.TabHolder,
		Selector,
	})

	Window.TabDisplay = New("TextLabel", {
		RichText = true,
		Text = "Tab",
		TextTransparency = 0,
		FontFace = Creator.Fonts.DisplaySemiBold,
		TextSize = 28,
		TextXAlignment = "Left",
		TextYAlignment = "Center",
		Size = UDim2.new(1, -16, 0, 28),
		Position = UDim2.fromOffset(Window.TabWidth + 26, 56),
		BackgroundTransparency = 1,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	Window.ContainerHolder = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	})

	Window.ContainerAnim = New("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
	})

	Window.ContainerCanvas = New("Frame", {
		Size = UDim2.new(1, -Window.TabWidth - 32, 1, -102),
		Position = UDim2.fromOffset(Window.TabWidth + 26, 90),
		BackgroundTransparency = 1,
	}, {
		Window.ContainerAnim,
		Window.ContainerHolder,
	})

	Window.Root = New("Frame", {
		BackgroundTransparency = 1,
		Size = Window.Size,
		Position = Window.Position,
		Parent = Config.Parent,
	}, {
		Window.AcrylicPaint.Frame,
		Window.TabDisplay,
		Window.ContainerCanvas,
		TabFrame,
		ResizeStartFrame,
	})

	Window.TitleBar = require(script.Parent.TitleBar)({
		Title = Config.Title,
		SubTitle = Config.SubTitle,
		Parent = Window.Root,
		Window = Window,
	})

	if Library.UseAcrylic then
		Window.AcrylicPaint.AddParent(Window.Root)
	end

	local SizeMotor = Flipper.GroupMotor.new({
		X = Window.Size.X.Offset,
		Y = Window.Size.Y.Offset,
	})

	local PosMotor = Flipper.GroupMotor.new({
		X = Window.Position.X.Offset,
		Y = Window.Position.Y.Offset,
	})

	Window.SelectorPosMotor = Flipper.SingleMotor.new(17)
	Window.SelectorSizeMotor = Flipper.SingleMotor.new(0)
	Window.ContainerBackMotor = Flipper.SingleMotor.new(0)
	Window.ContainerPosMotor = Flipper.SingleMotor.new(0)

	SizeMotor:onStep(function(values)
		Window.Root.Size = UDim2.new(0, values.X, 0, values.Y)
	end)

	PosMotor:onStep(function(values)
		Window.Root.Position = UDim2.new(0, values.X, 0, values.Y)
	end)

	local LastValue = 0
	local LastTime = 0
	local LastTargetSize = 0
	Window.SelectorPosMotor:onStep(function(Value)
		Selector.Position = UDim2.new(0, 0, 0, Value + 17)
		local Now = os.clock()
		local DeltaTime = Now - LastTime

		if LastValue ~= nil and DeltaTime > 0.0001 then
			local TargetSize = (math.abs(Value - LastValue) / (DeltaTime * 60)) + 16
			if math.abs(TargetSize - LastTargetSize) > 0.5 then
				LastTargetSize = TargetSize
				Window.SelectorSizeMotor:setGoal(Spring(TargetSize))
			end
			LastValue = Value
		end
		LastTime = Now
	end)

	Window.SelectorSizeMotor:onStep(function(Value)
		Selector.Size = UDim2.new(0, 4, 0, Value)
	end)

	Window.ContainerBackMotor:onStep(function(Value)
		Window.ContainerAnim.GroupTransparency = Value
	end)

	Window.ContainerPosMotor:onStep(function(Value)
		Window.ContainerAnim.Position = UDim2.fromOffset(0, Value)
	end)

	local OldSizeX = Window.Size.X.Offset
	local OldSizeY = Window.Size.Y.Offset
	Window.Maximize = function(Value, NoPos, IsInstant)
		Window.Maximized = Value
		Window.TitleBar.MaxButton.Frame.Icon.Image = Value and Assets.Restore or Assets.Max

		if Value then
			OldSizeX = Window.Size.X.Offset
			OldSizeY = Window.Size.Y.Offset
		end
		local CurrentCam = Workspace.CurrentCamera
		local SizeX = Value and (CurrentCam and CurrentCam.ViewportSize.X or 1920) or OldSizeX
		local SizeY = Value and (CurrentCam and CurrentCam.ViewportSize.Y or 1080) or OldSizeY
		SizeMotor:setGoal({
			X = Flipper[IsInstant and "Instant" or "Spring"].new(SizeX, { frequency = 6 }),
			Y = Flipper[IsInstant and "Instant" or "Spring"].new(SizeY, { frequency = 6 }),
		})
		Window.Size = UDim2.fromOffset(SizeX, SizeY)

		if not NoPos then
			PosMotor:setGoal({
				X = Spring(Value and 0 or Window.Position.X.Offset, { frequency = 6 }),
				Y = Spring(Value and 0 or Window.Position.Y.Offset, { frequency = 6 }),
			})
		end
	end

	local function StopDragResizeConns()
		if not Dragging and not Resizing then
			if ActiveMoveConn then
				ActiveMoveConn:Disconnect()
				ActiveMoveConn = nil
			end
			if ActiveEndConn then
				ActiveEndConn:Disconnect()
				ActiveEndConn = nil
			end
		end
	end

	local function EnsureDragResizeConns()
		if not ActiveMoveConn then
			ActiveMoveConn = UserInputService.InputChanged:Connect(function(Input)
				if Input == DragInput and Dragging then
					local Delta = Input.Position - MousePos
					Window.Position = UDim2.fromOffset(StartPos.X.Offset + Delta.X, StartPos.Y.Offset + Delta.Y)
					PosMotor:setGoal({
						X = Instant(Window.Position.X.Offset),
						Y = Instant(Window.Position.Y.Offset),
					})

					if Window.Maximized then
						Window.Maximize(false, true, true)
					end
				end

				if
					(
						Input.UserInputType == Enum.UserInputType.MouseMovement
						or Input.UserInputType == Enum.UserInputType.Touch
					) and Resizing
				then
					local Delta = Input.Position - ResizePos
					local StartSize = Window.Size

					local TargetSize = Vector3.new(StartSize.X.Offset, StartSize.Y.Offset, 0)
						+ Vector3.new(1, 1, 0) * Delta
					local TargetSizeClamped =
						Vector2.new(math.clamp(TargetSize.X, 470, 2048), math.clamp(TargetSize.Y, 380, 2048))

					SizeMotor:setGoal({
						X = Instant(TargetSizeClamped.X),
						Y = Instant(TargetSizeClamped.Y),
					})
				end
			end)
		end

		if not ActiveEndConn then
			ActiveEndConn = UserInputService.InputEnded:Connect(function(Input)
				if
					Input.UserInputType == Enum.UserInputType.MouseButton1
					or Input.UserInputType == Enum.UserInputType.Touch
				then
					if Resizing then
						Resizing = false
						local Val = SizeMotor:getValue()
						Window.Size = UDim2.fromOffset(Val.X, Val.Y)
					end
					Dragging = false
					StopDragResizeConns()
				end
			end)
		end
	end

	Creator.AddSignal(Window.TitleBar.Frame.InputBegan, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			Dragging = true
			MousePos = Input.Position
			StartPos = Window.Root.Position

			if Window.Maximized then
				StartPos = UDim2.fromOffset(
					Mouse.X - (Mouse.X * ((OldSizeX - 100) / Window.Root.AbsoluteSize.X)),
					Mouse.Y - (Mouse.Y * (OldSizeY / Window.Root.AbsoluteSize.Y))
				)
			end

			if ActiveDragChangedConn then
				ActiveDragChangedConn:Disconnect()
				ActiveDragChangedConn = nil
			end

			ActiveDragChangedConn = Input.Changed:Connect(function()
				if Input.UserInputState == Enum.UserInputState.End then
					Dragging = false
					if ActiveDragChangedConn then
						ActiveDragChangedConn:Disconnect()
						ActiveDragChangedConn = nil
					end
					StopDragResizeConns()
				end
			end)

			EnsureDragResizeConns()
		end
	end)

	Creator.AddSignal(Window.TitleBar.Frame.InputChanged, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseMovement
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			DragInput = Input
		end
	end)

	Creator.AddSignal(ResizeStartFrame.InputBegan, function(Input)
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			Resizing = true
			ResizePos = Input.Position
			EnsureDragResizeConns()
		end
	end)

	Creator.AddSignal(Window.TabHolder.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		Window.TabHolder.CanvasSize = UDim2.new(0, 0, 0, Window.TabHolder.UIListLayout.AbsoluteContentSize.Y)
	end)

	Creator.AddSignal(UserInputService.InputBegan, function(Input)
		if
			type(Library.MinimizeKeybind) == "table"
			and Library.MinimizeKeybind.Type == "Keybind"
			and not UserInputService:GetFocusedTextBox()
		then
			if Input.KeyCode.Name == Library.MinimizeKeybind.Value then
				Window:Minimize()
			end
		elseif Input.KeyCode == Library.MinimizeKey and not UserInputService:GetFocusedTextBox() then
			Window:Minimize()
		end
	end)

	function Window:Minimize()
		Window.Minimized = not Window.Minimized
		if Window.Minimized and Library.CloseDropdowns then
			Library.CloseDropdowns()
		end
		Library.GUI.Enabled = not Window.Minimized
		if Library.UseAcrylic and Window.AcrylicPaint and Window.AcrylicPaint.SetVisibility then
			Window.AcrylicPaint.SetVisibility(not Window.Minimized and Library.Acrylic)
		end
		if not MinimizeNotif then
			MinimizeNotif = true
			if Library.MinimizeNotif ~= false then
				local Key = Library.MinimizeKeybind and Library.MinimizeKeybind.Value or Library.MinimizeKey.Name
				Library:Notify({
					Title = "Interface",
					Content = "Press " .. Key .. " to toggle the interface.",
					Duration = 6,
				})
			end
		end
	end

	function Window:Destroy()
		Dragging = false
		Resizing = false
		if ActiveDragChangedConn then
			ActiveDragChangedConn:Disconnect()
			ActiveDragChangedConn = nil
		end
		StopDragResizeConns()

		SizeMotor:stop()
		PosMotor:stop()
		Window.SelectorPosMotor:stop()
		Window.SelectorSizeMotor:stop()
		Window.ContainerBackMotor:stop()
		Window.ContainerPosMotor:stop()

		if Library.UseAcrylic and Window.AcrylicPaint and Window.AcrylicPaint.Model then
			Window.AcrylicPaint.Model:Destroy()
		end
		Creator.CleanUp(Window.Root)
		Window.Root:Destroy()
	end

	local DialogModule = require(Components.Dialog):Init(Window)
	function Window:Dialog(DialogConfig)
		local Dialog = DialogModule:Create()
		Dialog.Title.Text = DialogConfig.Title

		local Content = New("TextLabel", {
			FontFace = Creator.Fonts.Regular,
			Text = DialogConfig.Content,
			TextColor3 = Color3.fromRGB(240, 240, 240),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Size = UDim2.new(1, -40, 1, 0),
			Position = UDim2.fromOffset(20, 60),
			BackgroundTransparency = 1,
			Parent = Dialog.Root,
			ClipsDescendants = false,
			ThemeTag = {
				TextColor3 = "Text",
			},
		})

		New("UISizeConstraint", {
			MinSize = Vector2.new(300, 165),
			MaxSize = Vector2.new(620, math.huge),
			Parent = Dialog.Root,
		})

		Dialog.Root.Size = UDim2.fromOffset(Content.TextBounds.X + 40, 165)
		if Content.TextBounds.X + 40 > Window.Size.X.Offset - 120 then
			Dialog.Root.Size = UDim2.fromOffset(Window.Size.X.Offset - 120, 165)
			Content.TextWrapped = true
			Dialog.Root.Size = UDim2.fromOffset(Window.Size.X.Offset - 120, Content.TextBounds.Y + 150)
		end

		for _, Button in next, DialogConfig.Buttons do
			Dialog:Button(Button.Title, Button.Callback)
		end

		Dialog:Open()
	end

	local TabModule = require(Components.Tab):Init(Window)
	function Window:AddTab(TabConfig)
		return TabModule:New(TabConfig.Title, TabConfig.Icon, Window.TabHolder)
	end

	function Window:SelectTab(Tab)
		TabModule:SelectTab(Tab or 1)
	end

	Creator.AddSignal(Window.TabHolder:GetPropertyChangedSignal("CanvasPosition"), function()
		LastValue = TabModule:GetCurrentTabPos() + 16
		LastTime = 0
		Window.SelectorPosMotor:setGoal(Instant(TabModule:GetCurrentTabPos()))
	end)

	return Window
end

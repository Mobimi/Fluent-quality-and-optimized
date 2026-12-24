local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local Mouse = game:GetService("Players").LocalPlayer:GetMouse()
local Workspace = game:GetService("Workspace")

local Root = script.Parent.Parent
local Creator = require(Root.Creator)
local Flipper = require(Root.Packages.Flipper)

local New = Creator.New
local Components = Root.Components

local OpenTweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

local Element = {}
Element.__index = Element
Element.__type = "Dropdown"

function Element:New(Idx, Config)
	local Library = self.Library

	local Dropdown = {
		Values = Config.Values or {},
		Value = Config.Multi and {} or nil,
		Multi = Config.Multi,
		Buttons = {},
		Opened = false,
		Type = "Dropdown",
		Callback = Config.Callback or function() end,
	}

	local ListDirty = true
	local BuiltButtons = {}
	local OutsideClickConn = nil
	local PositionConn = nil

	local DropdownFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, false)
	DropdownFrame.DescLabel.Size = UDim2.new(1, -170, 0, 14)

	Dropdown.SetTitle = DropdownFrame.SetTitle
	Dropdown.SetDesc = DropdownFrame.SetDesc

	local DropdownDisplay = New("TextLabel", {
		FontFace = Creator.Fonts.Regular,
		Text = "Value",
		TextColor3 = Color3.fromRGB(240, 240, 240),
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -30, 0, 14),
		Position = UDim2.new(0, 8, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	local DropdownIco = New("ImageLabel", {
		Image = "rbxassetid://10709790948",
		Size = UDim2.fromOffset(16, 16),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		BackgroundTransparency = 1,
		ThemeTag = {
			ImageColor3 = "SubText",
		},
	})

	local DropdownInner = New("TextButton", {
		Size = UDim2.fromOffset(160, 30),
		Position = UDim2.new(1, -10, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 0.9,
		Parent = DropdownFrame.Frame,
		ThemeTag = {
			BackgroundColor3 = "DropdownFrame",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 5),
		}),
		New("UIStroke", {
			Transparency = 0.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			ThemeTag = {
				Color = "InElementBorder",
			},
		}),
		DropdownIco,
		DropdownDisplay,
	})

	local DropdownListLayout = New("UIListLayout", {
		Padding = UDim.new(0, 3),
	})

	local DropdownScrollFrame = New("ScrollingFrame", {
		Size = UDim2.new(1, -5, 1, -10),
		Position = UDim2.fromOffset(5, 5),
		BackgroundTransparency = 1,
		BottomImage = "rbxassetid://6889812791",
		MidImage = "rbxassetid://6889812721",
		TopImage = "rbxassetid://6276641225",
		ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255),
		ScrollBarImageTransparency = 0.95,
		ScrollBarThickness = 4,
		BorderSizePixel = 0,
		CanvasSize = UDim2.fromScale(0, 0),
	}, {
		DropdownListLayout,
	})

	local DropdownHolderFrame = New("Frame", {
		Size = UDim2.fromScale(1, 0.6),
		ThemeTag = {
			BackgroundColor3 = "DropdownHolder",
		},
	}, {
		DropdownScrollFrame,
		New("UICorner", {
			CornerRadius = UDim.new(0, 7),
		}),
		New("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			ThemeTag = {
				Color = "DropdownBorder",
			},
		}),
		New("ImageLabel", {
			BackgroundTransparency = 1,
			Image = "http://www.roblox.com/asset/?id=5554236805",
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(23, 23, 277, 277),
			Size = UDim2.fromScale(1, 1) + UDim2.fromOffset(30, 30),
			Position = UDim2.fromOffset(-15, -15),
			ImageColor3 = Color3.fromRGB(0, 0, 0),
			ImageTransparency = 0.1,
		}),
	})

	local DropdownHolderCanvas = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(170, 300),
		Parent = self.Library.GUI,
		Visible = false,
	}, {
		DropdownHolderFrame,
		New("UISizeConstraint", {
			MinSize = Vector2.new(170, 0),
		}),
	})
	table.insert(Library.OpenFrames, DropdownHolderCanvas)

	local function RecalculateListPosition()
		local Camera = Workspace.CurrentCamera
		local ViewportY = Camera and Camera.ViewportSize.Y or 1080
		local Add = 0
		if ViewportY - DropdownInner.AbsolutePosition.Y < DropdownHolderCanvas.AbsoluteSize.Y - 5 then
			Add = DropdownHolderCanvas.AbsoluteSize.Y
				- 5
				- (ViewportY - DropdownInner.AbsolutePosition.Y)
				+ 40
		end
		DropdownHolderCanvas.Position =
			UDim2.fromOffset(DropdownInner.AbsolutePosition.X - 1, DropdownInner.AbsolutePosition.Y - 5 - Add)
	end

	local ListSizeX = 170
	local function RecalculateListSize()
		if #Dropdown.Values > 10 then
			DropdownHolderCanvas.Size = UDim2.fromOffset(ListSizeX, 392)
		else
			DropdownHolderCanvas.Size = UDim2.fromOffset(ListSizeX, DropdownListLayout.AbsoluteContentSize.Y + 10)
		end
	end

	local function RecalculateCanvasSize()
		DropdownScrollFrame.CanvasSize = UDim2.fromOffset(0, DropdownListLayout.AbsoluteContentSize.Y)
	end

	local function ClearBuiltChildren()
		for _, Child in next, DropdownScrollFrame:GetChildren() do
			if not Child:IsA("UIListLayout") then
				Creator.CleanUp(Child)
				Child:Destroy()
			end
		end
		table.clear(BuiltButtons)
		table.clear(Dropdown.Buttons)
		Creator.SweepSignals()
	end

	local function DisconnectOpenSignals()
		if OutsideClickConn then
			OutsideClickConn:Disconnect()
			OutsideClickConn = nil
		end
		if PositionConn then
			PositionConn:Disconnect()
			PositionConn = nil
		end
	end

	Creator.AddSignal(DropdownInner.MouseButton1Click, function()
		Dropdown:Open()
	end)

	local ScrollFrame = self.ScrollFrame
	function Dropdown:Open()
		if Dropdown.Opened then
			return
		end
		if ListDirty then
			Dropdown:BuildDropdownList()
		end
		Dropdown.Opened = true
		ScrollFrame.ScrollingEnabled = false
		RecalculateListPosition()
		DropdownHolderCanvas.Visible = true
		TweenService:Create(DropdownHolderFrame, OpenTweenInfo, { Size = UDim2.fromScale(1, 1) }):Play()

		DisconnectOpenSignals()
		PositionConn = DropdownInner:GetPropertyChangedSignal("AbsolutePosition"):Connect(RecalculateListPosition)
		OutsideClickConn = UserInputService.InputBegan:Connect(function(Input)
			if
				Input.UserInputType == Enum.UserInputType.MouseButton1
				or Input.UserInputType == Enum.UserInputType.Touch
			then
				local AbsPos, AbsSize = DropdownHolderFrame.AbsolutePosition, DropdownHolderFrame.AbsoluteSize
				if
					Mouse.X < AbsPos.X
					or Mouse.X > AbsPos.X + AbsSize.X
					or Mouse.Y < (AbsPos.Y - 20 - 1)
					or Mouse.Y > AbsPos.Y + AbsSize.Y
				then
					Dropdown:Close()
				end
			end
		end)
	end

	function Dropdown:Close()
		if not Dropdown.Opened then
			return
		end
		Dropdown.Opened = false
		DisconnectOpenSignals()
		ScrollFrame.ScrollingEnabled = true
		DropdownHolderFrame.Size = UDim2.fromScale(1, 0.6)
		DropdownHolderCanvas.Visible = false
	end

	function Dropdown:Display()
		local Values = Dropdown.Values
		local Str = ""

		if Config.Multi then
			local Parts = {}
			for _, Value in next, Values do
				if Dropdown.Value[Value] then
					table.insert(Parts, tostring(Value))
				end
			end
			Str = table.concat(Parts, ", ")
		else
			Str = Dropdown.Value ~= nil and tostring(Dropdown.Value) or ""
		end

		DropdownDisplay.Text = (Str == "" and "--" or Str)
	end

	function Dropdown:GetActiveValues()
		if Config.Multi then
			local T = {}

			for Value in next, Dropdown.Value do
				table.insert(T, Value)
			end

			return T
		else
			return Dropdown.Value and 1 or 0
		end
	end

	function Dropdown:BuildDropdownList()
		local Values = Dropdown.Values
		ClearBuiltChildren()

		local MaxWidth = 0

		for _, Value in next, Values do
			local Table = {}

			local Selected
			if Config.Multi then
				Selected = Dropdown.Value[Value] == true
			else
				Selected = Dropdown.Value == Value
			end

			local ButtonSelector = New("Frame", {
				Size = UDim2.fromOffset(4, Selected and 14 or 6),
				BackgroundColor3 = Color3.fromRGB(76, 194, 255),
				BackgroundTransparency = Selected and 0 or 1,
				Position = UDim2.fromOffset(-1, 16),
				AnchorPoint = Vector2.new(0, 0.5),
				ThemeTag = {
					BackgroundColor3 = "Accent",
				},
			}, {
				New("UICorner", {
					CornerRadius = UDim.new(0, 2),
				}),
			})

			local ButtonLabel = New("TextLabel", {
				FontFace = Creator.Fonts.Regular,
				Text = Value,
				TextColor3 = Color3.fromRGB(200, 200, 200),
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Position = UDim2.fromOffset(10, 0),
				Name = "ButtonLabel",
				ThemeTag = {
					TextColor3 = "Text",
				},
			})

			local Button = New("TextButton", {
				Size = UDim2.new(1, -5, 0, 32),
				BackgroundTransparency = Selected and 0.89 or 1,
				ZIndex = 23,
				Text = "",
				Parent = DropdownScrollFrame,
				ThemeTag = {
					BackgroundColor3 = "DropdownOption",
				},
			}, {
				ButtonSelector,
				ButtonLabel,
				New("UICorner", {
					CornerRadius = UDim.new(0, 6),
				}),
			})

			-- Lazy-initialized SpringMotors: 0 Flipper motors allocated until hovered/toggled
			local SetBackTransparency, SetSelTransparency, SelectorSizeMotor

			local function EnsureBackMotor()
				if not SetBackTransparency then
					local _, setter = Creator.SpringMotor(Button.BackgroundTransparency, Button, "BackgroundTransparency")
					SetBackTransparency = setter
				end
				return SetBackTransparency
			end

			local function EnsureSelMotors()
				if not SetSelTransparency then
					local _, setter = Creator.SpringMotor(
						ButtonSelector.BackgroundTransparency,
						ButtonSelector,
						"BackgroundTransparency"
					)
					SetSelTransparency = setter
				end
				if not SelectorSizeMotor then
					SelectorSizeMotor = Flipper.SingleMotor.new(ButtonSelector.Size.Y.Offset)
					SelectorSizeMotor:onStep(function(value)
						ButtonSelector.Size = UDim2.new(0, 4, 0, value)
					end)
					Creator.RegisterMotor(ButtonSelector, SelectorSizeMotor, false)
				end
			end

			Creator.AddSignal(Button.MouseEnter, function()
				EnsureBackMotor()(Selected and 0.85 or 0.89)
			end)
			Creator.AddSignal(Button.MouseLeave, function()
				EnsureBackMotor()(Selected and 0.89 or 1)
			end)
			Creator.AddSignal(Button.MouseButton1Down, function()
				EnsureBackMotor()(0.92)
			end)
			Creator.AddSignal(Button.MouseButton1Up, function()
				EnsureBackMotor()(Selected and 0.85 or 0.89)
			end)

			function Table:UpdateButton(Animate)
				local WasSelected = Selected
				if Config.Multi then
					Selected = Dropdown.Value[Value] == true
				else
					Selected = Dropdown.Value == Value
				end

				if Animate then
					EnsureBackMotor()(Selected and 0.89 or 1)
					if WasSelected ~= Selected or SetSelTransparency then
						EnsureSelMotors()
						SelectorSizeMotor:setGoal(Flipper.Spring.new(Selected and 14 or 6, { frequency = 6 }))
						SetSelTransparency(Selected and 0 or 1)
					end
				else
					if SetBackTransparency then
						SetBackTransparency(Selected and 0.89 or 1)
					else
						Button.BackgroundTransparency = Selected and 0.89 or 1
					end
					if SetSelTransparency then
						SelectorSizeMotor:setGoal(Flipper.Spring.new(Selected and 14 or 6, { frequency = 6 }))
						SetSelTransparency(Selected and 0 or 1)
					else
						ButtonSelector.Size = UDim2.fromOffset(4, Selected and 14 or 6)
						ButtonSelector.BackgroundTransparency = Selected and 0 or 1
					end
				end
			end

			Creator.AddSignal(ButtonLabel.InputBegan, function(Input)
				if
					Input.UserInputType == Enum.UserInputType.MouseButton1
					or Input.UserInputType == Enum.UserInputType.Touch
				then
					local Try = not Selected

					if Dropdown:GetActiveValues() == 1 and not Try and not Config.AllowNull then
					else
						if Config.Multi then
							Selected = Try
							Dropdown.Value[Value] = Selected and true or nil
						else
							Selected = Try
							Dropdown.Value = Selected and Value or nil

							for _, OtherButton in next, BuiltButtons do
								OtherButton:UpdateButton(true)
							end
						end

						Table:UpdateButton(true)
						Dropdown:Display()

						Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
						Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
					end
				end
			end)

			BuiltButtons[Button] = Table
			Dropdown.Buttons[Button] = Table

			local BoundsX = ButtonLabel.TextBounds.X
			if BoundsX <= 0 then
				BoundsX = TextService:GetTextSize(
					tostring(Value),
					13,
					Enum.Font.Gotham,
					Vector2.new(math.huge, 32)
				).X
			end
			if BoundsX > MaxWidth then
				MaxWidth = BoundsX
			end
		end

		ListSizeX = math.max(170, MaxWidth + 30)
		ListDirty = false

		Dropdown:Display()
		RecalculateCanvasSize()
		RecalculateListSize()
	end

	function Dropdown:SetValues(NewValues)
		if NewValues then
			Dropdown.Values = NewValues
		end

		if Dropdown.Opened then
			Dropdown:BuildDropdownList()
		else
			if not ListDirty then
				ClearBuiltChildren()
			end
			ListDirty = true
			Dropdown:Display()
		end
	end

	function Dropdown:OnChanged(Func)
		Dropdown.Changed = Func
		Func(Dropdown.Value)
	end

	function Dropdown:SetValue(Val)
		if Dropdown.Multi then
			local nTable = {}

			if type(Val) == "table" then
				for Value, Bool in next, Val do
					if Bool and table.find(Dropdown.Values, Value) then
						nTable[Value] = true
					end
				end
			end

			Dropdown.Value = nTable
		else
			if not Val then
				Dropdown.Value = nil
			elseif table.find(Dropdown.Values, Val) then
				Dropdown.Value = Val
			end
		end

		if not ListDirty then
			for _, Table in next, BuiltButtons do
				Table:UpdateButton(false)
			end
		end

		Dropdown:Display()

		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
	end

	function Dropdown:Destroy()
		Dropdown:Close()
		ClearBuiltChildren()
		local OpenIdx = table.find(Library.OpenFrames, DropdownHolderCanvas)
		if OpenIdx then
			table.remove(Library.OpenFrames, OpenIdx)
		end
		Creator.CleanUp(DropdownHolderCanvas)
		DropdownHolderCanvas:Destroy()
		DropdownFrame:Destroy()
		Library.Options[Idx] = nil
	end

	-- Resolve Config.Default once before displaying (zero redundant BuildDropdownList!)
	local Defaults = {}
	if type(Config.Default) == "string" then
		local FoundIdx = table.find(Dropdown.Values, Config.Default)
		if FoundIdx then
			table.insert(Defaults, FoundIdx)
		end
	elseif type(Config.Default) == "table" then
		for k, Value in next, Config.Default do
			if type(k) == "number" then
				local FoundIdx = table.find(Dropdown.Values, Value)
				if FoundIdx then
					table.insert(Defaults, FoundIdx)
				end
			elseif Value == true then
				local FoundIdx = table.find(Dropdown.Values, k)
				if FoundIdx then
					table.insert(Defaults, FoundIdx)
				end
			end
		end
	elseif type(Config.Default) == "number" and Dropdown.Values[Config.Default] ~= nil then
		table.insert(Defaults, Config.Default)
	end

	if next(Defaults) then
		for i = 1, #Defaults do
			local Index = Defaults[i]
			if Config.Multi then
				Dropdown.Value[Dropdown.Values[Index]] = true
			else
				Dropdown.Value = Dropdown.Values[Index]
				break
			end
		end
	end

	Dropdown:Display()

	Library.Options[Idx] = Dropdown
	return Dropdown
end

return Element

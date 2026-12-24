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
local MAX_POOLED_ROWS = 150
local SEARCH_BAR_HEIGHT = 33

-- Single shared pooled popup per Library.GUI (caps RAM regardless of how many Dropdowns exist)
local SharedPopup = nil

local function GetSharedPopup(Library)
	if SharedPopup and SharedPopup.GUI == Library.GUI and SharedPopup.Canvas and SharedPopup.Canvas.Parent then
		return SharedPopup
	end

	local ListLayout = New("UIListLayout", {
		Padding = UDim.new(0, 3),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	local ScrollFrame = New("ScrollingFrame", {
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
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, {
		ListLayout,
	})

	local HolderFrame = New("Frame", {
		Size = UDim2.fromScale(1, 0.6),
		ThemeTag = {
			BackgroundColor3 = "DropdownHolder",
		},
	}, {
		ScrollFrame,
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

	local SearchBox = require(Components.Textbox)(HolderFrame, true)
	SearchBox.Frame.Position = UDim2.fromOffset(5, 5)
	SearchBox.Frame.Size = UDim2.new(1, -10, 0, 28)
	SearchBox.Frame.Visible = false
	SearchBox.Input.PlaceholderText = "Search..."
	SearchBox.Input.TextSize = 13

	local Canvas = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(170, 300),
		Parent = Library.GUI,
		Visible = false,
	}, {
		HolderFrame,
		New("UISizeConstraint", {
			MinSize = Vector2.new(170, 0),
		}),
	})
	table.insert(Library.OpenFrames, Canvas)

	local Popup = {
		GUI = Library.GUI,
		Canvas = Canvas,
		HolderFrame = HolderFrame,
		ScrollFrame = ScrollFrame,
		ListLayout = ListLayout,
		SearchBox = SearchBox,
		RowPool = {},
		Active = nil,
		OutsideClickConn = nil,
		PositionConn = nil,
		VisibleRowCount = 0,
	}

	local function AcquireRow(Index)
		local Row = Popup.RowPool[Index]
		if Row then
			return Row
		end

		local ButtonSelector = New("Frame", {
			Size = UDim2.fromOffset(4, 6),
			BackgroundColor3 = Color3.fromRGB(76, 194, 255),
			BackgroundTransparency = 1,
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
			Text = "",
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
			BackgroundTransparency = 1,
			ZIndex = 23,
			Text = "",
			Visible = false,
			Parent = ScrollFrame,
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

		Row = {
			Button = Button,
			Selector = ButtonSelector,
			Label = ButtonLabel,
			Value = nil,
			Selected = false,
			BackMotor = nil,
			SetBackTransparency = nil,
			SelMotor = nil,
			SetSelTransparency = nil,
			SelectorSizeMotor = nil,
		}

		local function EnsureBackMotor()
			if not Row.SetBackTransparency then
				local motor, setter = Creator.SpringMotor(Button.BackgroundTransparency, Button, "BackgroundTransparency")
				Row.BackMotor = motor
				Row.SetBackTransparency = setter
			end
			return Row.SetBackTransparency
		end

		local function EnsureSelMotors()
			if not Row.SetSelTransparency then
				local motor, setter = Creator.SpringMotor(
					ButtonSelector.BackgroundTransparency,
					ButtonSelector,
					"BackgroundTransparency"
				)
				Row.SelMotor = motor
				Row.SetSelTransparency = setter
			end
			if not Row.SelectorSizeMotor then
				local sizeMotor = Flipper.SingleMotor.new(ButtonSelector.Size.Y.Offset)
				sizeMotor:onStep(function(val)
					ButtonSelector.Size = UDim2.new(0, 4, 0, val)
				end)
				Creator.RegisterMotor(ButtonSelector, sizeMotor, false)
				Row.SelectorSizeMotor = sizeMotor
			end
		end

		function Row:ApplyState(IsSelected, Animate)
			local WasSelected = Row.Selected
			Row.Selected = IsSelected

			if Animate then
				EnsureBackMotor()(IsSelected and 0.89 or 1)
				if WasSelected ~= IsSelected or Row.SetSelTransparency then
					EnsureSelMotors()
					Row.SelectorSizeMotor:setGoal(Flipper.Spring.new(IsSelected and 14 or 6, { frequency = 6 }))
					Row.SetSelTransparency(IsSelected and 0 or 1)
				end
			else
				if Row.BackMotor then
					Row.BackMotor:stop()
				end
				if Row.SelMotor then
					Row.SelMotor:stop()
				end
				if Row.SelectorSizeMotor then
					Row.SelectorSizeMotor:stop()
				end
				Button.BackgroundTransparency = IsSelected and 0.89 or 1
				ButtonSelector.Size = UDim2.fromOffset(4, IsSelected and 14 or 6)
				ButtonSelector.BackgroundTransparency = IsSelected and 0 or 1
			end
		end

		Creator.AddSignal(Button.MouseEnter, function()
			EnsureBackMotor()(Row.Selected and 0.85 or 0.89)
		end)
		Creator.AddSignal(Button.MouseLeave, function()
			EnsureBackMotor()(Row.Selected and 0.89 or 1)
		end)
		Creator.AddSignal(Button.MouseButton1Down, function()
			EnsureBackMotor()(0.92)
		end)
		Creator.AddSignal(Button.MouseButton1Up, function()
			EnsureBackMotor()(Row.Selected and 0.85 or 0.89)
		end)

		Creator.AddSignal(ButtonLabel.InputBegan, function(Input)
			if
				Input.UserInputType == Enum.UserInputType.MouseButton1
				or Input.UserInputType == Enum.UserInputType.Touch
			then
				local Active = Popup.Active
				if not Active then
					return
				end

				local Val = Row.Value
				local Try = not Row.Selected
				if Active:GetActiveValues() == 1 and not Try and not Active._AllowNull then
					return
				end

				if Active.Multi then
					Active.Value[Val] = Try and true or nil
					Row:ApplyState(Try, true)
				else
					Active.Value = Try and Val or nil
					Popup:RefreshStates(true)
				end

				Active:Display()
				Library:SafeCallback(Active.Callback, Active.Value)
				Library:SafeCallback(Active.Changed, Active.Value)
			end
		end)

		Popup.RowPool[Index] = Row
		return Row
	end

	function Popup:RefreshStates(Animate)
		local Active = Popup.Active
		if not Active then
			return
		end
		for i = 1, Popup.VisibleRowCount do
			local Row = Popup.RowPool[i]
			if Row then
				local IsSelected
				if Active.Multi then
					IsSelected = Active.Value[Row.Value] == true
				else
					IsSelected = Active.Value == Row.Value
				end
				Row:ApplyState(IsSelected, Animate)
			end
		end
	end

	function Popup:RecalculatePosition()
		local Active = Popup.Active
		if not Active or not Active._Inner then
			return
		end
		local Inner = Active._Inner
		local Camera = Workspace.CurrentCamera
		local ViewportY = Camera and Camera.ViewportSize.Y or 1080
		local Add = 0
		if ViewportY - Inner.AbsolutePosition.Y < Canvas.AbsoluteSize.Y - 5 then
			Add = Canvas.AbsoluteSize.Y - 5 - (ViewportY - Inner.AbsolutePosition.Y) + 40
		end
		Canvas.Position = UDim2.fromOffset(Inner.AbsolutePosition.X - 1, Inner.AbsolutePosition.Y - 5 - Add)
	end

	function Popup:Render(Dropdown, FilterText)
		local Values = Dropdown.Values or {}
		local UseSearch = Dropdown.Searchable == true
		local Query = (UseSearch and FilterText and FilterText ~= "") and string.lower(FilterText) or nil

		SearchBox.Frame.Visible = UseSearch
		if UseSearch then
			ScrollFrame.Position = UDim2.fromOffset(5, 5 + SEARCH_BAR_HEIGHT)
			ScrollFrame.Size = UDim2.new(1, -5, 1, -10 - SEARCH_BAR_HEIGHT)
		else
			ScrollFrame.Position = UDim2.fromOffset(5, 5)
			ScrollFrame.Size = UDim2.new(1, -5, 1, -10)
		end

		table.clear(Dropdown.Buttons)
		local VisibleIdx = 0
		local MaxWidth = 0

		for _, Val in next, Values do
			local StrVal = tostring(Val)
			if not Query or string.find(string.lower(StrVal), Query, 1, true) then
				VisibleIdx = VisibleIdx + 1
				local Row = AcquireRow(VisibleIdx)
				Row.Value = Val
				Row.Label.Text = StrVal
				Row.Button.LayoutOrder = VisibleIdx
				Row.Button.Visible = true

				local IsSelected
				if Dropdown.Multi then
					IsSelected = Dropdown.Value[Val] == true
				else
					IsSelected = Dropdown.Value == Val
				end
				Row:ApplyState(IsSelected, false)
				Dropdown.Buttons[Row.Button] = Row

				local BoundsX = TextService:GetTextSize(StrVal, 13, Enum.Font.Gotham, Vector2.new(math.huge, 32)).X
				if Row.Label.TextBounds.X > BoundsX then
					BoundsX = Row.Label.TextBounds.X
				end
				if BoundsX > MaxWidth then
					MaxWidth = BoundsX
				end
			end
		end

		Popup.VisibleRowCount = VisibleIdx

		for i = VisibleIdx + 1, #Popup.RowPool do
			local Row = Popup.RowPool[i]
			if Row then
				Row.Button.Visible = false
				Row.Value = nil
			end
		end

		-- Cap steady-state pool size so opening one giant 500-item list doesn't retain 500 rows forever
		if #Popup.RowPool > MAX_POOLED_ROWS and VisibleIdx < 50 then
			for i = #Popup.RowPool, MAX_POOLED_ROWS + 1, -1 do
				local Row = table.remove(Popup.RowPool, i)
				if Row then
					Creator.CleanUp(Row.Button)
					Row.Button:Destroy()
				end
			end
			Creator.SweepSignals()
		end

		local ListSizeX = math.max(170, MaxWidth + 30)
		local ContentHeight = VisibleIdx > 0 and (VisibleIdx * 32 + (VisibleIdx - 1) * 3) or 0
		local ExtraHeight = UseSearch and SEARCH_BAR_HEIGHT or 0

		ScrollFrame.CanvasSize = UDim2.fromOffset(0, ContentHeight)
		if VisibleIdx > 10 then
			Canvas.Size = UDim2.fromOffset(ListSizeX, 392 + ExtraHeight)
		else
			Canvas.Size = UDim2.fromOffset(ListSizeX, ContentHeight + 10 + ExtraHeight)
		end
	end

	function Popup:DisconnectOpenSignals()
		if Popup.OutsideClickConn then
			Popup.OutsideClickConn:Disconnect()
			Popup.OutsideClickConn = nil
		end
		if Popup.PositionConn then
			Popup.PositionConn:Disconnect()
			Popup.PositionConn = nil
		end
	end

	Creator.AddSignal(SearchBox.Input:GetPropertyChangedSignal("Text"), function()
		local Active = Popup.Active
		if Active and Active.Opened and Active.Searchable then
			Popup:Render(Active, SearchBox.Input.Text)
			Popup:RecalculatePosition()
		end
	end)

	Library.CloseDropdowns = function()
		if Popup.Active then
			Popup.Active:Close()
		end
	end

	SharedPopup = Popup
	return Popup
end

local Element = {}
Element.__index = Element
Element.__type = "Dropdown"

function Element:New(Idx, Config)
	local Library = self.Library

	local Dropdown = {
		Values = Config.Values or {},
		Value = Config.Multi and {} or nil,
		Multi = Config.Multi,
		Searchable = Config.Searchable == true,
		SearchPlaceholder = Config.SearchPlaceholder or "Search...",
		Buttons = {},
		Opened = false,
		Type = "Dropdown",
		Callback = Config.Callback or function() end,
		_AllowNull = Config.AllowNull,
	}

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
	Dropdown._Inner = DropdownInner

	-- Ensure single shared popup exists on Library.GUI (1 frame total across all Dropdowns)
	GetSharedPopup(Library)

	Creator.AddSignal(DropdownInner.MouseButton1Click, function()
		if Dropdown.Opened then
			Dropdown:Close()
		else
			Dropdown:Open()
		end
	end)

	local ScrollFrame = self.ScrollFrame

	function Dropdown:Open()
		local Popup = GetSharedPopup(Library)
		if Popup.Active and Popup.Active ~= Dropdown then
			Popup.Active:Close()
		end
		if Dropdown.Opened then
			return
		end

		Popup.Active = Dropdown
		Dropdown.Opened = true
		ScrollFrame.ScrollingEnabled = false

		Popup.SearchBox.Input.PlaceholderText = Dropdown.SearchPlaceholder
		Popup.SearchBox.Input.Text = ""
		Popup:Render(Dropdown, "")
		Popup:RecalculatePosition()

		Popup.Canvas.Visible = true
		Popup.HolderFrame.Size = UDim2.fromScale(1, 0.6)
		TweenService:Create(Popup.HolderFrame, OpenTweenInfo, { Size = UDim2.fromScale(1, 1) }):Play()

		Popup:DisconnectOpenSignals()
		Popup.PositionConn = DropdownInner:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
			Popup:RecalculatePosition()
		end)
		Popup.OutsideClickConn = UserInputService.InputBegan:Connect(function(Input)
			if
				Input.UserInputType == Enum.UserInputType.MouseButton1
				or Input.UserInputType == Enum.UserInputType.Touch
			then
				local PosX = Input.Position and Input.Position.X or Mouse.X
				local PosY = Input.Position and Input.Position.Y or Mouse.Y

				local AbsPos, AbsSize = Popup.HolderFrame.AbsolutePosition, Popup.HolderFrame.AbsoluteSize
				local InsidePopup = PosX >= AbsPos.X
					and PosX <= AbsPos.X + AbsSize.X
					and PosY >= (AbsPos.Y - 21)
					and PosY <= AbsPos.Y + AbsSize.Y

				local InnerPos, InnerSize = DropdownInner.AbsolutePosition, DropdownInner.AbsoluteSize
				local InsideTrigger = PosX >= InnerPos.X
					and PosX <= InnerPos.X + InnerSize.X
					and PosY >= InnerPos.Y
					and PosY <= InnerPos.Y + InnerSize.Y

				if not InsidePopup and not InsideTrigger then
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
		ScrollFrame.ScrollingEnabled = true

		local Popup = SharedPopup
		if Popup and Popup.Active == Dropdown then
			Popup:DisconnectOpenSignals()
			Popup.Active = nil
			Popup.HolderFrame.Size = UDim2.fromScale(1, 0.6)
			Popup.Canvas.Visible = false
		end
	end

	function Dropdown:Display()
		local Values = Dropdown.Values
		local Str = ""

		if Dropdown.Multi then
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
		if Dropdown.Multi then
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
		local Popup = SharedPopup
		if Dropdown.Opened and Popup and Popup.Active == Dropdown then
			Popup:Render(Dropdown, Dropdown.Searchable and Popup.SearchBox.Input.Text or "")
			Popup:RecalculatePosition()
		end
		Dropdown:Display()
	end

	function Dropdown:SetValues(NewValues)
		if NewValues then
			Dropdown.Values = NewValues
		end
		Dropdown:BuildDropdownList()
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

		local Popup = SharedPopup
		if Dropdown.Opened and Popup and Popup.Active == Dropdown then
			Popup:RefreshStates(false)
		end

		Dropdown:Display()

		Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
		Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
	end

	function Dropdown:Destroy()
		Dropdown:Close()
		table.clear(Dropdown.Buttons)
		DropdownFrame:Destroy()
		Library.Options[Idx] = nil
	end

	-- Resolve Config.Default once before displaying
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
			if Dropdown.Multi then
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

local UserInputService = game:GetService("UserInputService")

local Root = script.Parent.Parent
local Creator = require(Root.Creator)

local New = Creator.New
local Components = Root.Components

local ActiveKeybinds = {}
local DispatcherConn = nil

local function IsMouseLeft(Key)
	return Key == "MouseLeft" or Key == "MB1"
end

local function IsMouseRight(Key)
	return Key == "MouseRight" or Key == "MB2"
end

local function EnsureDispatcher()
	if DispatcherConn and DispatcherConn.Connected then
		return
	end
	DispatcherConn = Creator.AddSignal(UserInputService.InputBegan, function(Input)
		if UserInputService:GetFocusedTextBox() then
			return
		end
		local InputType = Input.UserInputType
		local KeyName = InputType == Enum.UserInputType.Keyboard and Input.KeyCode.Name or nil

		for i = 1, #ActiveKeybinds do
			local Entry = ActiveKeybinds[i]
			if Entry and not Entry.Picking() and Entry.Keybind.Mode == "Toggle" then
				local Key = Entry.Keybind.Value
				if IsMouseLeft(Key) then
					if InputType == Enum.UserInputType.MouseButton1 then
						Entry.Keybind.Toggled = not Entry.Keybind.Toggled
						Entry.Keybind:DoClick()
					end
				elseif IsMouseRight(Key) then
					if InputType == Enum.UserInputType.MouseButton2 then
						Entry.Keybind.Toggled = not Entry.Keybind.Toggled
						Entry.Keybind:DoClick()
					end
				elseif KeyName and KeyName == Key then
					Entry.Keybind.Toggled = not Entry.Keybind.Toggled
					Entry.Keybind:DoClick()
				end
			end
		end
	end)
end

local Element = {}
Element.__index = Element
Element.__type = "Keybind"

function Element:New(Idx, Config)
	local Library = self.Library
	assert(Config.Title, "KeyBind - Missing Title")
	assert(Config.Default, "KeyBind - Missing default value.")

	local Keybind = {
		Value = Config.Default,
		Toggled = false,
		Mode = Config.Mode or "Toggle",
		Type = "Keybind",
		Callback = Config.Callback or function(Value) end,
		ChangedCallback = Config.ChangedCallback or function(NewVal) end,
	}

	local Picking = false
	local PickEvent = nil
	local PickEndedEvent = nil

	local KeybindFrame = require(Components.Element)(Config.Title, Config.Description, self.Container, true)

	Keybind.SetTitle = KeybindFrame.SetTitle
	Keybind.SetDesc = KeybindFrame.SetDesc

	local KeybindDisplayLabel = New("TextLabel", {
		FontFace = Creator.Fonts.Regular,
		Text = Config.Default,
		TextColor3 = Color3.fromRGB(240, 240, 240),
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(0, 0, 0, 14),
		Position = UDim2.new(0, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		ThemeTag = {
			TextColor3 = "Text",
		},
	})

	local KeybindDisplayFrame = New("TextButton", {
		Size = UDim2.fromOffset(0, 30),
		Position = UDim2.new(1, -10, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 0.9,
		Parent = KeybindFrame.Frame,
		AutomaticSize = Enum.AutomaticSize.X,
		ThemeTag = {
			BackgroundColor3 = "Keybind",
		},
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, 5),
		}),
		New("UIPadding", {
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
		}),
		New("UIStroke", {
			Transparency = 0.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			ThemeTag = {
				Color = "InElementBorder",
			},
		}),
		KeybindDisplayLabel,
	})

	local function CleanupPickEvents()
		if PickEvent then
			PickEvent:Disconnect()
			PickEvent = nil
		end
		if PickEndedEvent then
			PickEndedEvent:Disconnect()
			PickEndedEvent = nil
		end
		Picking = false
	end

	local DispatcherEntry = {
		Keybind = Keybind,
		Picking = function()
			return Picking
		end,
	}
	table.insert(ActiveKeybinds, DispatcherEntry)
	EnsureDispatcher()

	function Keybind:GetState()
		if UserInputService:GetFocusedTextBox() and Keybind.Mode ~= "Always" then
			return false
		end

		if Keybind.Mode == "Always" then
			return true
		elseif Keybind.Mode == "Hold" then
			if Keybind.Value == "None" then
				return false
			end

			local Key = Keybind.Value

			if IsMouseLeft(Key) then
				return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
			elseif IsMouseRight(Key) then
				return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
			else
				local Ok, KeyEnum = pcall(function()
					return Enum.KeyCode[Key]
				end)
				if Ok and KeyEnum then
					return UserInputService:IsKeyDown(KeyEnum)
				end
				return false
			end
		else
			return Keybind.Toggled
		end
	end

	function Keybind:SetValue(Key, Mode)
		Key = Key or Keybind.Value
		Mode = Mode or Keybind.Mode

		KeybindDisplayLabel.Text = Key
		Keybind.Value = Key
		Keybind.Mode = Mode
	end

	function Keybind:OnClick(Callback)
		Keybind.Clicked = Callback
	end

	function Keybind:OnChanged(Callback)
		Keybind.Changed = Callback
		Callback(Keybind.Value)
	end

	function Keybind:DoClick()
		Library:SafeCallback(Keybind.Callback, Keybind.Toggled)
		Library:SafeCallback(Keybind.Clicked, Keybind.Toggled)
	end

	function Keybind:Destroy()
		CleanupPickEvents()
		local EntryIdx = table.find(ActiveKeybinds, DispatcherEntry)
		if EntryIdx then
			local Last = #ActiveKeybinds
			ActiveKeybinds[EntryIdx] = ActiveKeybinds[Last]
			ActiveKeybinds[Last] = nil
		end
		KeybindFrame:Destroy()
		Library.Options[Idx] = nil
	end

	Creator.AddSignal(KeybindDisplayFrame.InputBegan, function(Input)
		if Picking then
			return
		end
		if
			Input.UserInputType == Enum.UserInputType.MouseButton1
			or Input.UserInputType == Enum.UserInputType.Touch
		then
			Picking = true
			KeybindDisplayLabel.Text = "..."

			task.wait(0.2)
			if not Picking then
				return
			end

			PickEvent = UserInputService.InputBegan:Connect(function(PressInput)
				local Key

				if PressInput.UserInputType == Enum.UserInputType.Keyboard then
					Key = PressInput.KeyCode.Name
				elseif PressInput.UserInputType == Enum.UserInputType.MouseButton1 then
					Key = "MouseLeft"
				elseif PressInput.UserInputType == Enum.UserInputType.MouseButton2 then
					Key = "MouseRight"
				else
					return
				end

				if PickEvent then
					PickEvent:Disconnect()
					PickEvent = nil
				end

				PickEndedEvent = UserInputService.InputEnded:Connect(function(ReleaseInput)
					if
						ReleaseInput.KeyCode.Name == Key
						or (Key == "MouseLeft" and ReleaseInput.UserInputType == Enum.UserInputType.MouseButton1)
						or (Key == "MouseRight" and ReleaseInput.UserInputType == Enum.UserInputType.MouseButton2)
					then
						CleanupPickEvents()

						KeybindDisplayLabel.Text = Key
						Keybind.Value = Key

						Library:SafeCallback(Keybind.ChangedCallback, ReleaseInput.KeyCode or ReleaseInput.UserInputType)
						Library:SafeCallback(Keybind.Changed, ReleaseInput.KeyCode or ReleaseInput.UserInputType)
					end
				end)
			end)
		end
	end)

	Library.Options[Idx] = Keybind
	return Keybind
end

return Element

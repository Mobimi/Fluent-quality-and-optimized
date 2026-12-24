local Root = script.Parent
local Themes = require(Root.Themes)
local Flipper = require(Root.Packages.Flipper)

local RootLibrary
local function GetLibrary()
	if not RootLibrary then
		RootLibrary = require(Root)
	end
	return RootLibrary
end

local RegistryCount = 0

local Creator = {
	Registry = {},
	Signals = {},
	TransparencyMotors = {},
	Motors = {},
	Fonts = {
		Regular = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal),
		Medium = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal),
		SemiBold = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.SemiBold, Enum.FontStyle.Normal),
		DisplaySemiBold = Font.new("rbxassetid://12187365364", Enum.FontWeight.SemiBold, Enum.FontStyle.Normal),
	},
	DefaultProperties = {
		ScreenGui = {
			ResetOnSpawn = false,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		},
		Frame = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
		},
		ScrollingFrame = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			ScrollBarImageColor3 = Color3.new(0, 0, 0),
		},
		TextLabel = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			Font = Enum.Font.SourceSans,
			Text = "",
			TextColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 1,
			TextSize = 14,
		},
		TextButton = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			AutoButtonColor = false,
			Font = Enum.Font.SourceSans,
			Text = "",
			TextColor3 = Color3.new(0, 0, 0),
			TextSize = 14,
		},
		TextBox = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			ClearTextOnFocus = false,
			Font = Enum.Font.SourceSans,
			Text = "",
			TextColor3 = Color3.new(0, 0, 0),
			TextSize = 14,
		},
		ImageLabel = {
			BackgroundTransparency = 1,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
		},
		ImageButton = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			AutoButtonColor = false,
		},
		CanvasGroup = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
		},
	},
}

local function ApplyThemeProperties(Object, Properties, ThemeTable, Fallback)
	for Property, ColorIdx in next, Properties do
		local Value = ThemeTable[ColorIdx]
		if Value == nil then
			Value = Fallback[ColorIdx]
		end
		Object[Property] = Value
	end
end

local function ApplyCustomProps(Object, Props)
	if Props and Props.ThemeTag then
		Creator.AddThemeObject(Object, Props.ThemeTag)
	end
end

function Creator.AddSignal(Signal, Function)
	local Connection = Signal:Connect(Function)
	table.insert(Creator.Signals, Connection)
	return Connection
end

function Creator.DisconnectSignal(Connection)
	if not Connection then
		return
	end
	if Connection.Connected then
		Connection:Disconnect()
	end
	local Signals = Creator.Signals
	local Idx = table.find(Signals, Connection)
	if Idx then
		local Last = #Signals
		Signals[Idx] = Signals[Last]
		Signals[Last] = nil
	end
end

function Creator.SweepSignals()
	local Signals = Creator.Signals
	local WriteIdx = 1
	for i = 1, #Signals do
		local Conn = Signals[i]
		Signals[i] = nil
		if Conn and Conn.Connected then
			Signals[WriteIdx] = Conn
			WriteIdx = WriteIdx + 1
		end
	end
end

function Creator.RegisterMotor(InstanceObj, Motor, ResetOnThemeChange)
	local List = Creator.Motors[InstanceObj]
	if not List then
		List = {}
		Creator.Motors[InstanceObj] = List
	end
	table.insert(List, Motor)

	if ResetOnThemeChange then
		table.insert(Creator.TransparencyMotors, Motor)
	end
end

local function CleanSingleInstance(Inst)
	Creator.Registry[Inst] = nil

	local MotorList = Creator.Motors[Inst]
	if MotorList then
		for i = 1, #MotorList do
			local Motor = MotorList[i]
			Motor:stop()
			local TIdx = table.find(Creator.TransparencyMotors, Motor)
			if TIdx then
				local Last = #Creator.TransparencyMotors
				Creator.TransparencyMotors[TIdx] = Creator.TransparencyMotors[Last]
				Creator.TransparencyMotors[Last] = nil
			end
		end
		Creator.Motors[Inst] = nil
	end
end

function Creator.CleanUp(RootInstance)
	if not RootInstance then
		return
	end

	CleanSingleInstance(RootInstance)
	for _, Descendant in ipairs(RootInstance:GetDescendants()) do
		CleanSingleInstance(Descendant)
	end
	Creator.SweepSignals()
end

function Creator.Disconnect()
	for Idx = #Creator.Signals, 1, -1 do
		local Connection = table.remove(Creator.Signals, Idx)
		if Connection and Connection.Connected then
			Connection:Disconnect()
		end
	end

	for _, MotorList in next, Creator.Motors do
		for i = 1, #MotorList do
			MotorList[i]:stop()
		end
	end

	for i = #Creator.TransparencyMotors, 1, -1 do
		local Motor = table.remove(Creator.TransparencyMotors, i)
		if Motor then
			Motor:stop()
		end
	end

	table.clear(Creator.Motors)
	table.clear(Creator.Registry)
end

function Creator.GetThemeProperty(Property)
	local ThemeTable = Themes[GetLibrary().Theme]
	if ThemeTable and ThemeTable[Property] ~= nil then
		return ThemeTable[Property]
	end
	return Themes.Dark[Property]
end

function Creator.UpdateTheme()
	local ThemeTable = Themes[GetLibrary().Theme] or Themes.Dark
	local Fallback = Themes.Dark

	for InstanceObj, Object in next, Creator.Registry do
		ApplyThemeProperties(InstanceObj, Object.Properties, ThemeTable, Fallback)
	end

	local ElementTransparency = ThemeTable.ElementTransparency
	if ElementTransparency == nil then
		ElementTransparency = Fallback.ElementTransparency
	end

	for i = 1, #Creator.TransparencyMotors do
		Creator.TransparencyMotors[i]:setGoal(Flipper.Instant.new(ElementTransparency))
	end
end

function Creator.AddThemeObject(Object, Properties)
	RegistryCount = RegistryCount + 1
	Creator.Registry[Object] = {
		Object = Object,
		Properties = Properties,
		Idx = RegistryCount,
	}

	local ThemeTable = Themes[GetLibrary().Theme] or Themes.Dark
	ApplyThemeProperties(Object, Properties, ThemeTable, Themes.Dark)
	return Object
end

function Creator.OverrideTag(Object, Properties)
	local Entry = Creator.Registry[Object]
	if Entry then
		Entry.Properties = Properties
	else
		RegistryCount = RegistryCount + 1
		Creator.Registry[Object] = {
			Object = Object,
			Properties = Properties,
			Idx = RegistryCount,
		}
	end

	local ThemeTable = Themes[GetLibrary().Theme] or Themes.Dark
	ApplyThemeProperties(Object, Properties, ThemeTable, Themes.Dark)
end

function Creator.New(Name, Properties, Children)
	local Object = Instance.new(Name)

	local Defaults = Creator.DefaultProperties[Name]
	if Defaults then
		for PropName, Value in next, Defaults do
			Object[PropName] = Value
		end
	end

	local Parent
	if Properties then
		for PropName, Value in next, Properties do
			if PropName == "Parent" then
				Parent = Value
			elseif PropName ~= "ThemeTag" then
				Object[PropName] = Value
			end
		end
	end

	if Children then
		for _, Child in next, Children do
			Child.Parent = Object
		end
	end

	ApplyCustomProps(Object, Properties)

	if Parent ~= nil then
		Object.Parent = Parent
	end

	return Object
end

function Creator.SpringMotor(Initial, InstanceObj, Prop, IgnoreDialogCheck, ResetOnThemeChange)
	IgnoreDialogCheck = IgnoreDialogCheck or false
	ResetOnThemeChange = ResetOnThemeChange or false
	local Motor = Flipper.SingleMotor.new(Initial)
	Motor:onStep(function(value)
		InstanceObj[Prop] = value
	end)

	Creator.RegisterMotor(InstanceObj, Motor, ResetOnThemeChange)

	local function SetValue(Value, Ignore)
		Ignore = Ignore or false
		if not IgnoreDialogCheck then
			if not Ignore then
				if Prop == "BackgroundTransparency" and GetLibrary().DialogOpen then
					return
				end
			end
		end
		Motor:setGoal(Flipper.Spring.new(Value, { frequency = 8 }))
	end

	return Motor, SetValue
end

return Creator

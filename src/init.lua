local RunService = game:GetService("RunService")
local LocalPlayer = game:GetService("Players").LocalPlayer

local Root = script
local Creator = require(Root.Creator)
local ElementsTable = require(Root.Elements)
local Acrylic = require(Root.Acrylic)
local Components = Root.Components
local NotificationModule = require(Components.Notification)

local New = Creator.New

local ProtectGui = protectgui or (syn and syn.protect_gui) or function() end

local function GetGuiParent()
	if RunService:IsStudio() then
		return LocalPlayer.PlayerGui
	end
	if type(gethui) == "function" then
		local Ok, Hui = pcall(gethui)
		if Ok and Hui then
			return Hui
		end
	end
	local Ok, CoreGui = pcall(game.GetService, game, "CoreGui")
	if Ok and CoreGui then
		return CoreGui
	end
	return LocalPlayer and LocalPlayer.PlayerGui or nil
end

local GuiParent = GetGuiParent()

local GUI = New("ScreenGui", {
	Name = "Fluent",
	DisplayOrder = 100,
	Parent = GuiParent,
})
ProtectGui(GUI)

local NotificationGUI = New("ScreenGui", {
	Name = "FluentNotifications",
	DisplayOrder = 110,
	Parent = GuiParent,
})
ProtectGui(NotificationGUI)
NotificationModule:Init(NotificationGUI)

local Library = {
	Version = "1.1.0",

	OpenFrames = {},
	Options = {},
	Themes = require(Root.Themes).Names,

	Window = nil,
	WindowFrame = nil,
	Unloaded = false,

	Theme = "Dark",
	DialogOpen = false,
	UseAcrylic = false,
	Acrylic = false,
	Transparency = true,
	TabAnimation = true,
	MinimizeNotif = true,
	MinimizeKeybind = nil,
	MinimizeKey = Enum.KeyCode.LeftControl,
	CloseDropdowns = nil,

	GUI = GUI,
	NotificationGUI = NotificationGUI,
}

function Library:SafeCallback(Function, ...)
	if not Function then
		return
	end

	local Success, Event = pcall(Function, ...)
	if not Success then
		local _, i = Event:find(":%d+: ")

		if not i then
			return Library:Notify({
				Title = "Interface",
				Content = "Callback error",
				SubContent = Event,
				Duration = 5,
			})
		end

		return Library:Notify({
			Title = "Interface",
			Content = "Callback error",
			SubContent = Event:sub(i + 1),
			Duration = 5,
		})
	end
end

function Library:Round(Number, Factor)
	if Factor == 0 then
		return math.floor(Number)
	end
	Number = tostring(Number)
	local dot = Number:find("%.")
	return dot and tonumber(Number:sub(1, dot + Factor)) or tonumber(Number) or Number
end

local Icons = require(Root.Icons).assets
function Library:GetIcon(Name)
	if Name ~= nil and Name ~= "" then
		return Icons[Name]
	end
	return nil
end

local Elements = {}
Elements.__index = Elements
Elements.__namecall = function(Table, Key, ...)
	return Elements[Key](...)
end

for _, ElementComponent in ipairs(ElementsTable) do
	Elements["Add" .. ElementComponent.__type] = function(self, Idx, Config)
		ElementComponent.Container = self.Container
		ElementComponent.Type = self.Type
		ElementComponent.ScrollFrame = self.ScrollFrame
		ElementComponent.Library = Library

		return ElementComponent:New(Idx, Config)
	end
end

Library.Elements = Elements

function Library:CreateWindow(Config)
	assert(Config.Title, "Window - Missing Title")

	if Library.Window then
		print("You cannot create more than one window.")
		return
	end

	Library.MinimizeKey = Config.MinimizeKey or Enum.KeyCode.LeftControl
	Library.UseAcrylic = Config.Acrylic or false
	Library.Acrylic = Config.Acrylic or false
	Library.Theme = Config.Theme or "Dark"
	if Config.TabAnimation ~= nil then
		Library.TabAnimation = not not Config.TabAnimation
	else
		Library.TabAnimation = true
	end
	if Config.MinimizeNotif ~= nil then
		Library.MinimizeNotif = not not Config.MinimizeNotif
	elseif Config.MinimizeNotification ~= nil then
		Library.MinimizeNotif = not not Config.MinimizeNotification
	else
		Library.MinimizeNotif = true
	end
	if Config.Acrylic then
		Acrylic.init()
	end

	local Window = require(Components.Window)({
		Parent = GUI,
		Size = Config.Size,
		Title = Config.Title,
		SubTitle = Config.SubTitle,
		TabWidth = Config.TabWidth,
	})

	Library.Window = Window
	Library:SetTheme(Library.Theme)

	return Window
end

function Library:SetTheme(Value)
	if Library.Window and table.find(Library.Themes, Value) then
		Library.Theme = Value
		Creator.UpdateTheme()
	end
end

function Library:Destroy()
	if Library.Window then
		Library.Unloaded = true
		if Library.CloseDropdowns then
			Library.CloseDropdowns()
		end
		if Library.UseAcrylic then
			if Library.Window.AcrylicPaint and Library.Window.AcrylicPaint.Model then
				Library.Window.AcrylicPaint.Model:Destroy()
			end
			Acrylic.Destroy()
		end
		if Library.Window.Destroy then
			Library.Window:Destroy()
		end
		Creator.Disconnect()
		table.clear(Library.OpenFrames)
		table.clear(Library.Options)
		Library.GUI:Destroy()
		Library.NotificationGUI:Destroy()
	end
end

function Library:ToggleAcrylic(Value)
	if Library.Window then
		if Library.UseAcrylic then
			Library.Acrylic = Value
			if Library.Window.AcrylicPaint.SetVisibility then
				Library.Window.AcrylicPaint.SetVisibility(Value and not Library.Window.Minimized)
			elseif Library.Window.AcrylicPaint.Model then
				Library.Window.AcrylicPaint.Model.Transparency = Value and 0.98 or 1
			end
			if Value then
				Acrylic.Enable()
			else
				Acrylic.Disable()
			end
		end
	end
end

function Library:ToggleTransparency(Value)
	if Library.Window then
		Library.Window.AcrylicPaint.Frame.Background.BackgroundTransparency = Value and 0.35 or 0
	end
end

function Library:ToggleTabAnimation(Value)
	Library.TabAnimation = not not Value
end

function Library:Notify(Config)
	return NotificationModule:New(Config)
end

if getgenv then
	getgenv().Fluent = Library
end

return Library

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Acrylic = {
	AcrylicBlur = require(script.AcrylicBlur),
	CreateAcrylic = require(script.CreateAcrylic),
	AcrylicPaint = require(script.AcrylicPaint),
}

local baseEffect = nil
local depthOfFieldDefaults = {}

function Acrylic.Enable()
	for effect in pairs(depthOfFieldDefaults) do
		if effect and effect.Parent then
			effect.Enabled = false
		end
	end
	if baseEffect then
		baseEffect.Parent = Lighting
	end
end

function Acrylic.Disable()
	for effect, data in pairs(depthOfFieldDefaults) do
		if effect and effect.Parent then
			effect.Enabled = data.enabled
		end
	end
	if baseEffect then
		baseEffect.Parent = nil
	end
end

function Acrylic.Destroy()
	Acrylic.Disable()
	if baseEffect then
		baseEffect:Destroy()
		baseEffect = nil
	end
	table.clear(depthOfFieldDefaults)
	Acrylic.AcrylicBlur.Destroy()
end

function Acrylic.init()
	if baseEffect then
		Acrylic.Enable()
		return
	end

	baseEffect = Instance.new("DepthOfFieldEffect")
	baseEffect.FarIntensity = 0
	baseEffect.InFocusRadius = 0.1
	baseEffect.NearIntensity = 1

	table.clear(depthOfFieldDefaults)

	local function register(object)
		if object:IsA("DepthOfFieldEffect") then
			depthOfFieldDefaults[object] = { enabled = object.Enabled }
		end
	end

	for _, child in pairs(Lighting:GetChildren()) do
		register(child)
	end

	if Workspace.CurrentCamera then
		for _, child in pairs(Workspace.CurrentCamera:GetChildren()) do
			register(child)
		end
	end

	Acrylic.Enable()
end

return Acrylic

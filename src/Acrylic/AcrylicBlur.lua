local Workspace = game:GetService("Workspace")
local Creator = require(script.Parent.Parent.Creator)
local createAcrylic = require(script.Parent.CreateAcrylic)
local viewportPointToWorld, getOffset = unpack(require(script.Parent.Utils))

local BlurFolder = nil

local function GetBlurFolder()
	local camera = Workspace.CurrentCamera
	if not BlurFolder or not BlurFolder.Parent then
		BlurFolder = Instance.new("Folder")
		BlurFolder.Name = "AcrylicBlur"
		BlurFolder.Parent = camera
	elseif camera and BlurFolder.Parent ~= camera then
		BlurFolder.Parent = camera
	end
	return BlurFolder
end

local function createAcrylicBlur(distance)
	local cameraCleanups = {}
	local isVisible = true
	local isDestroyed = false

	distance = distance or 0.001
	local positions = {
		topLeft = Vector2.new(),
		topRight = Vector2.new(),
		bottomRight = Vector2.new(),
	}
	local model = createAcrylic()
	model.Parent = GetBlurFolder()

	local function updatePositions(size, position)
		positions.topLeft = position
		positions.topRight = position + Vector2.new(size.X, 0)
		positions.bottomRight = position + size
	end

	local function render()
		if isDestroyed or not isVisible then
			return
		end
		local cam = Workspace.CurrentCamera
		local camera = cam and cam.CFrame or CFrame.new()

		local topLeft = positions.topLeft
		local topRight = positions.topRight
		local bottomRight = positions.bottomRight

		local topLeft3D = viewportPointToWorld(topLeft, distance)
		local topRight3D = viewportPointToWorld(topRight, distance)
		local bottomRight3D = viewportPointToWorld(bottomRight, distance)

		local width = (topRight3D - topLeft3D).Magnitude
		local height = (topRight3D - bottomRight3D).Magnitude

		model.CFrame =
			CFrame.fromMatrix((topLeft3D + bottomRight3D) / 2, camera.XVector, camera.YVector, camera.ZVector)
		model.Mesh.Scale = Vector3.new(width, height, 0)
	end

	local function disconnectCamera()
		for i = #cameraCleanups, 1, -1 do
			local conn = table.remove(cameraCleanups, i)
			if conn and conn.Connected then
				pcall(function()
					conn:Disconnect()
				end)
			end
		end
	end

	local function connectCamera()
		if isDestroyed or not isVisible or #cameraCleanups > 0 then
			return
		end
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end

		table.insert(cameraCleanups, camera:GetPropertyChangedSignal("CFrame"):Connect(render))
		table.insert(cameraCleanups, camera:GetPropertyChangedSignal("ViewportSize"):Connect(render))
		table.insert(cameraCleanups, camera:GetPropertyChangedSignal("FieldOfView"):Connect(render))
		task.spawn(render)
	end

	local function setVisibility(value)
		isVisible = not not value
		model.Transparency = isVisible and 0.98 or 1
		if isVisible then
			if model.Parent ~= GetBlurFolder() then
				model.Parent = GetBlurFolder()
			end
			connectCamera()
			render()
		else
			disconnectCamera()
		end
	end

	local function onChange(rbx)
		local offset = getOffset()
		local size = rbx.AbsoluteSize - Vector2.new(offset, offset)
		local position = rbx.AbsolutePosition + Vector2.new(offset / 2, offset / 2)

		updatePositions(size, position)
		if isVisible then
			task.spawn(render)
		end
	end

	model.Destroying:Connect(function()
		isDestroyed = true
		disconnectCamera()
	end)

	connectCamera()

	return onChange, model, setVisibility
end

local AcrylicBlur = {}

function AcrylicBlur.Destroy()
	if BlurFolder then
		BlurFolder:Destroy()
		BlurFolder = nil
	end
end

return setmetatable(AcrylicBlur, {
	__call = function(_, distance)
		local Blur = {}
		local onChange, model, setVisibility = createAcrylicBlur(distance)

		local comp = Creator.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
		})

		Creator.AddSignal(comp:GetPropertyChangedSignal("AbsolutePosition"), function()
			onChange(comp)
		end)

		Creator.AddSignal(comp:GetPropertyChangedSignal("AbsoluteSize"), function()
			onChange(comp)
		end)

		Blur.AddParent = function(Parent)
			Creator.AddSignal(Parent:GetPropertyChangedSignal("Visible"), function()
				Blur.SetVisibility(Parent.Visible)
			end)
		end

		Blur.SetVisibility = setVisibility
		Blur.Frame = comp
		Blur.Model = model

		return Blur
	end,
})

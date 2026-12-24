local RunService = game:GetService("RunService")

local Signal = require(script.Parent.Signal)

local noop = function() end

local ActiveMotors = {}
local ActiveSet = {}
local SharedConnection = nil
local IsStepping = false

local function StepAll(deltaTime)
	IsStepping = true
	local dt = math.min(deltaTime, 0.1)
	local writeIdx = 1
	local i = 1
	while i <= #ActiveMotors do
		local motor = ActiveMotors[i]
		ActiveMotors[i] = nil
		if ActiveSet[motor] then
			motor:step(dt)
			if ActiveSet[motor] then
				ActiveMotors[writeIdx] = motor
				writeIdx = writeIdx + 1
			end
		end
		i = i + 1
	end
	IsStepping = false

	if writeIdx == 1 and SharedConnection then
		SharedConnection:Disconnect()
		SharedConnection = nil
	end
end

local BaseMotor = {}
BaseMotor.__index = BaseMotor

function BaseMotor.new()
	return setmetatable({
		_onStep = Signal.new(),
		_onStart = Signal.new(),
		_onComplete = Signal.new(),
	}, BaseMotor)
end

function BaseMotor:onStep(handler)
	return self._onStep:connect(handler)
end

function BaseMotor:onStart(handler)
	return self._onStart:connect(handler)
end

function BaseMotor:onComplete(handler)
	return self._onComplete:connect(handler)
end

function BaseMotor:start()
	if not ActiveSet[self] then
		ActiveSet[self] = true
		self._connection = true
		table.insert(ActiveMotors, self)
		if not SharedConnection then
			SharedConnection = RunService.RenderStepped:Connect(StepAll)
		end
	end
end

function BaseMotor:stop()
	if ActiveSet[self] then
		ActiveSet[self] = nil
		self._connection = nil
		if not IsStepping and next(ActiveSet) == nil and SharedConnection then
			SharedConnection:Disconnect()
			SharedConnection = nil
			table.clear(ActiveMotors)
		end
	end
end

BaseMotor.destroy = BaseMotor.stop

BaseMotor.step = noop
BaseMotor.getValue = noop
BaseMotor.setGoal = noop

function BaseMotor:__tostring()
	return "Motor"
end

return BaseMotor

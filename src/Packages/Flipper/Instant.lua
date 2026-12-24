local Instant = {}
Instant.__index = Instant

function Instant.new(targetValue)
	return setmetatable({
		_targetValue = targetValue,
	}, Instant)
end

function Instant:step(state)
	if state then
		state.complete = true
		state.value = self._targetValue
		state.velocity = 0
		return state
	end
	return {
		complete = true,
		value = self._targetValue,
	}
end

return Instant

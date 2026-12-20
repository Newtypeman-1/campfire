--!strict
-- 테스트가 함께 쓰는 산행 수치. 실제 Config와 따로 두어서 수치를 조정해도 테스트가 깨지지 않는다.

local Fixtures = {}

function Fixtures.config(overrides: { [string]: any }?): any
	local config = {
		maxMembers = 4,
		logCarryLimit = 3,
		bulkChance = 0.1,
		bulkLogs = 2,
		warmthPerLog = 5,
		-- 평상시 10초, 경고 3초, 장마 5초. 장마 동안 쉼터 밖이면 초당 온기 2를 잃는다.
		monsoonCalmSeconds = 10,
		monsoonWarningSeconds = 3,
		monsoonSeconds = 5,
		monsoonWarmthLossPerSecond = 2,
		storyThresholds = { 300, 600, 900 },
	}
	for key, value in overrides or {} do
		config[key] = value
	end
	return config
end

-- 정해 둔 값을 차례로 돌려주는 난수. 값이 떨어지면 0.5(대량 획득 아님)를 돌려준다.
function Fixtures.rolls(...: number): () -> number
	local values = { ... }
	local i = 0
	return function()
		i += 1
		return values[i] or 0.5
	end
end

return Fixtures

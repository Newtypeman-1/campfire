--!strict
-- 산행 수치를 한곳에 모은다. 값마다 출처를 적는다.
--   원작: 원작 유즈맵의 대사나 설정에 나온 값
--   기획: docs/game-design.md에서 정한 값
--   새로 정함: 원작에서 알 수 없어서 새로 정한 값. 플레이 테스트로 조정한다.

local Config = {
	-- 기획: 산행 인원은 최대 4명
	maxMembers = 4,

	-- 원작: 모닥불에 통나무를 넣으면 온기 +5
	warmthPerLog = 5,
	-- 새로 정함: 한 사람이 들 수 있는 통나무 수
	logCarryLimit = 10,
	-- 새로 정함: 나무를 팰 때 통나무를 대량으로 얻을 확률(0 이상 1 이하)
	bulkChance = 0.1,
	-- 새로 정함: 대량으로 얻을 때의 통나무 수
	bulkLogs = 3,
	-- 새로 정함: 나무 근접 버튼을 누르고 있어야 하는 시간(초)
	chopSeconds = 2,
	-- 새로 정함: 팬 나무가 다시 자라는 시간(초)
	treeRegrowSeconds = 30,
	-- 새로 정함: 산에 있는 나무 수
	treeCount = 12,
	-- 새로 정함: 나무와 모닥불 근접 버튼이 보이는 거리(스터드)
	promptReach = 10,

	-- 새로 정함: 장마가 지나간 뒤 다음 경고까지 평상시가 이어지는 시간(초)
	monsoonCalmSeconds = 180,
	-- 새로 정함: 경고부터 장마가 시작될 때까지의 시간(초)
	monsoonWarningSeconds = 15,
	-- 새로 정함: 장마가 이어지는 시간(초)
	monsoonSeconds = 45,
	-- 새로 정함: 장마 동안 쉼터 밖에 있으면 1초마다 잃는 온기
	monsoonWarmthLossPerSecond = 2,

	-- 원작: 스토리 장면이 나오는 온기 ("스토리 온기300/600/900" 메모)
	storyThresholds = { 300, 600, 900 },
}

return Config

local Test = require("./lib/test")
local HikeRules = require("../src/shared/HikeRules")

local config = {
	maxMembers = 4,
	logCarryLimit = 3,
	bulkChance = 0.1,
	bulkLogs = 2,
	warmthPerLog = 5,
}

-- 정해 둔 값을 차례로 돌려주는 난수. 0.5는 대량 획득이 아니고, 0.05는 대량 획득이다.
local function rolls(...: number): () -> number
	local values = { ... }
	local i = 0
	return function()
		i += 1
		return values[i] or 0.5
	end
end

return function(test)
	test(
		"통나무가 없으면 모닥불에 넣어도 온기가 오르지 않고 안내가 나온다",
		function()
			local hike = HikeRules.new(config, rolls())
			hike:join("a")

			local events = hike:feedFire("a")

			Test.equal(events, { { type = "noLogs", member = "a" } })
			Test.equal(hike:snapshot().members.a.warmth, 0)
		end
	)

	test("나무를 다 패면 통나무를 하나 얻는다", function()
		local hike = HikeRules.new(config, rolls(0.5))
		hike:join("a")

		local events = hike:chopTree("a")

		Test.equal(events, { { type = "logsGained", member = "a", amount = 1, logs = 1, bulk = false } })
		Test.equal(hike:snapshot().members.a.logs, 1)
	end)

	test("통나무를 모닥불에 넣으면 넣은 사람의 온기만 5 오른다", function()
		local hike = HikeRules.new(config, rolls())
		hike:join("a")
		hike:join("b")
		hike:chopTree("a")

		local events = hike:feedFire("a")

		Test.equal(events, {
			{ type = "logsSpent", member = "a", logs = 0 },
			{ type = "warmthChanged", member = "a", amount = 5, warmth = 5, reason = "log" },
		})
		local members = hike:snapshot().members
		Test.equal(members.a.warmth, 5)
		Test.equal(members.a.logs, 0)
		Test.equal(members.b.warmth, 0)
	end)

	test("소지 한도가 차면 통나무를 더 얻지 못하고 안내가 나온다", function()
		local hike = HikeRules.new(config, rolls())
		hike:join("a")
		for _ = 1, 3 do
			hike:chopTree("a")
		end

		local events = hike:chopTree("a")

		Test.equal(events, { { type = "carryFull", member = "a" } })
		Test.equal(hike:snapshot().members.a.logs, 3)
	end)

	test("정해진 확률에 걸리면 통나무를 대량으로 얻는다", function()
		local hike = HikeRules.new(config, rolls(0.05))
		hike:join("a")

		local events = hike:chopTree("a")

		Test.equal(events, { { type = "logsGained", member = "a", amount = 2, logs = 2, bulk = true } })
	end)

	test(
		"대량으로 얻다가 소지 한도에 닿으면 들 수 있는 만큼만 얻고 안내가 나온다",
		function()
			local hike = HikeRules.new(config, rolls(0.5, 0.5, 0.05))
			hike:join("a")
			hike:chopTree("a")
			hike:chopTree("a")

			local events = hike:chopTree("a")

			Test.equal(events, {
				{ type = "logsGained", member = "a", amount = 1, logs = 3, bulk = false },
				{ type = "carryFull", member = "a" },
			})
			Test.equal(hike:snapshot().members.a.logs, 3)
		end
	)

	test(
		"산행에 없는 사람이 나무를 패거나 통나무를 넣으면 아무 일도 없다",
		function()
			local hike = HikeRules.new(config, rolls())

			Test.equal(hike:chopTree("x"), {})
			Test.equal(hike:feedFire("x"), {})
		end
	)
end

local Test = require("./lib/test")
local Fixtures = require("./lib/fixtures")
local HikeRules = require("../src/shared/HikeRules")

-- 평상시 10초, 경고 3초, 장마 5초, 장마 동안 쉼터 밖이면 초당 온기 2를 잃는다 (Fixtures 기본값)
local config = Fixtures.config()

local function newHike()
	return HikeRules.new(config, Fixtures.rolls())
end

-- 통나무를 패서 넣어 온기를 올린다. 한 번에 5씩 오른다.
local function warmUp(hike, id: string, times: number)
	for _ = 1, times do
		hike:chopTree(id)
		hike:feedFire(id)
	end
end

local function types(events: { any }): { string }
	local result = {}
	for _, event in events do
		table.insert(result, event.type)
	end
	return result
end

return function(test)
	test("장마는 평상시, 경고, 장마, 평상시 순서로 돈다", function()
		local hike = newHike()
		Test.equal(hike:snapshot().weather, { phase = "calm", secondsLeft = 10 })

		Test.equal(types(hike:advance(10)), { "monsoonWarning" })
		Test.equal(hike:snapshot().weather, { phase = "warning", secondsLeft = 3 })

		Test.equal(types(hike:advance(3)), { "monsoonStarted" })
		Test.equal(hike:snapshot().weather, { phase = "monsoon", secondsLeft = 5 })

		Test.equal(types(hike:advance(5)), { "monsoonEnded" })
		Test.equal(hike:snapshot().weather, { phase = "calm", secondsLeft = 10 })
	end)

	test(
		"한 번에 긴 시간이 흐르면 지나간 단계의 사건이 차례로 나오고 남은 시간이 이어진다",
		function()
			local hike = newHike()

			local events = hike:advance(15)

			Test.equal(types(events), { "monsoonWarning", "monsoonStarted" })
			Test.equal(hike:snapshot().weather, { phase = "monsoon", secondsLeft = 3 })
		end
	)

	test("장마 동안 쉼터 밖에 있는 사람만 흐른 시간만큼 온기를 잃는다", function()
		local hike = newHike()
		hike:join("a")
		hike:join("b")
		warmUp(hike, "a", 2)
		warmUp(hike, "b", 2)
		hike:advance(13)
		hike:enterShelter("a", "tent1")

		local events = hike:advance(2)

		Test.equal(events, {
			{ type = "warmthChanged", member = "b", amount = -4, warmth = 6, reason = "monsoon" },
		})
		local members = hike:snapshot().members
		Test.equal(members.a.warmth, 10)
		Test.equal(members.b.warmth, 6)
	end)

	test("장마 동안 온기는 0 아래로 내려가지 않는다", function()
		local hike = newHike()
		hike:join("a")
		warmUp(hike, "a", 1)
		hike:advance(13)

		local events = hike:advance(5)

		Test.equal(events, {
			{ type = "monsoonEnded" },
			{ type = "warmthChanged", member = "a", amount = -5, warmth = 0, reason = "monsoon" },
		})
		Test.equal(hike:snapshot().members.a.warmth, 0)
	end)

	test("겹친 쉼터 하나에서 나와도 다른 쉼터 안에 있으면 쉼터 안이다", function()
		local hike = newHike()
		hike:join("a")

		Test.equal(
			hike:enterShelter("a", "tent1"),
			{ { type = "shelterChanged", member = "a", sheltered = true } }
		)
		Test.equal(hike:enterShelter("a", "hut1"), {})
		Test.equal(hike:leaveShelter("a", "tent1"), {})
		Test.equal(hike:snapshot().members.a.sheltered, true)

		Test.equal(
			hike:leaveShelter("a", "hut1"),
			{ { type = "shelterChanged", member = "a", sheltered = false } }
		)
		Test.equal(hike:snapshot().members.a.sheltered, false)
	end)

	test("장마가 아닐 때는 쉼터 밖에 있어도 온기를 잃지 않는다", function()
		local hike = newHike()
		hike:join("a")
		warmUp(hike, "a", 1)

		Test.equal(hike:advance(13), { { type = "monsoonWarning" }, { type = "monsoonStarted" } })
		Test.equal(hike:snapshot().members.a.warmth, 5)
	end)

	test("장마 단계 길이가 0 이하면 산행을 만들 수 없다", function()
		for _, key in { "monsoonCalmSeconds", "monsoonWarningSeconds", "monsoonSeconds" } do
			local ok = pcall(HikeRules.new, Fixtures.config({ [key] = 0 }), Fixtures.rolls())
			Test.equal(ok, false, key)
		end
	end)
end

local Test = require("./lib/test")
local HikeRules = require("../src/shared/HikeRules")

local Fixtures = require("./lib/fixtures")

local config = Fixtures.config()
local noBulk = Fixtures.rolls()

return function(test)
	test("참가하면 온기 0과 개인 텐트를 받는다", function()
		local hike = HikeRules.new(config, noBulk)

		local events = hike:join("a")

		Test.equal(events, { { type = "joined", member = "a", tent = 1 } })
		Test.equal(
			hike:snapshot().members.a,
			{ warmth = 0, tent = 1, logs = 0, sheltered = false, scenesSeen = 0 }
		)
	end)

	test("참가하는 사람마다 서로 다른 개인 텐트를 받는다", function()
		local hike = HikeRules.new(config, noBulk)
		hike:join("a")

		local events = hike:join("b")

		Test.equal(events, { { type = "joined", member = "b", tent = 2 } })
		Test.equal(
			hike:snapshot().members.b,
			{ warmth = 0, tent = 2, logs = 0, sheltered = false, scenesSeen = 0 }
		)
	end)

	test("최대 인원이 차면 다음 참가는 거절된다", function()
		local hike = HikeRules.new(config, noBulk)
		for _, id in { "a", "b", "c", "d" } do
			hike:join(id)
		end

		local events = hike:join("e")

		Test.equal(events, { { type = "joinRefused", member = "e", reason = "full" } })
		Test.equal(hike:snapshot().members.e, nil)
	end)

	test("떠나면 개인 텐트가 비고, 새로 들어온 사람이 그 텐트를 받는다", function()
		local hike = HikeRules.new(config, noBulk)
		hike:join("a")
		hike:join("b")

		local leftEvents = hike:leave("a")
		local joinEvents = hike:join("c")

		Test.equal(leftEvents, { { type = "left", member = "a", tent = 1 } })
		Test.equal(hike:snapshot().members.a, nil)
		Test.equal(joinEvents, { { type = "joined", member = "c", tent = 1 } })
	end)

	test("떠난 자리만큼 다시 들어올 수 있다", function()
		local hike = HikeRules.new(config, noBulk)
		for _, id in { "a", "b", "c", "d" } do
			hike:join(id)
		end
		hike:leave("b")

		local events = hike:join("e")

		Test.equal(events, { { type = "joined", member = "e", tent = 2 } })
	end)
end

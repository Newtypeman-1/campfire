local Test = require("./lib/test")
local Fixtures = require("./lib/fixtures")
local HikeRules = require("../src/shared/HikeRules")
local Config = require("../src/shared/Config")
local Story = require("../src/shared/Story")

-- 통나무 하나에 온기 100. 소지 한도를 넉넉히 두어 한 번에 여러 개를 넣을 수 있게 한다.
local config = Fixtures.config({ warmthPerLog = 100, logCarryLimit = 20 })

-- 통나무를 times개 패서 하나씩 넣고, 넣을 때 나온 사건을 모두 모은다.
local function feed(hike, id: string, times: number): { any }
	local events = {}
	for _ = 1, times do
		hike:chopTree(id)
		for _, event in hike:feedFire(id) do
			table.insert(events, event)
		end
	end
	return events
end

local function scenes(events: { any }): { any }
	local result = {}
	for _, event in events do
		if event.type == "storyScene" then
			table.insert(result, event)
		end
	end
	return result
end

return function(test)
	test(
		"온기 300을 처음 넘으면 그 사람에게만 첫 스토리 장면이 한 번 나온다",
		function()
			local hike = HikeRules.new(config, Fixtures.rolls())
			hike:join("a")
			hike:join("b")
			feed(hike, "b", 2)

			local events = feed(hike, "a", 3)

			Test.equal(scenes(events), { { type = "storyScene", member = "a", scene = 1 } })
			Test.equal(hike:snapshot().members.a.scenesSeen, 1)
			Test.equal(hike:snapshot().members.b.scenesSeen, 0)
		end
	)

	test("300 근처를 오르내려도 같은 장면은 다시 나오지 않는다", function()
		local hike = HikeRules.new(config, Fixtures.rolls())
		hike:join("a")
		feed(hike, "a", 3)
		-- 장마 5초 동안 쉼터 밖에 있어서 온기 10을 잃고 290이 된다.
		hike:advance(18)
		Test.equal(hike:snapshot().members.a.warmth, 290)

		local events = feed(hike, "a", 1)

		Test.equal(scenes(events), {})
		Test.equal(hike:snapshot().members.a.scenesSeen, 1)
	end)

	test("한 번에 여러 기준을 넘으면 장면이 순서대로 모두 나온다", function()
		local hike = HikeRules.new(Fixtures.config({ warmthPerLog = 950 }), Fixtures.rolls())
		hike:join("a")

		local events = feed(hike, "a", 1)

		Test.equal(scenes(events), {
			{ type = "storyScene", member = "a", scene = 1 },
			{ type = "storyScene", member = "a", scene = 2 },
			{ type = "storyScene", member = "a", scene = 3 },
		})
	end)

	test(
		"스토리 장면 대사는 기준 온기마다 하나씩 있고 줄마다 다른 키를 가진다",
		function()
			Test.equal(#Story.scenes, #Config.storyThresholds)
			local keys = {}
			local lines = table.clone(Story.intro)
			for _, scene in Story.scenes do
				table.move(scene, 1, #scene, #lines + 1, lines)
			end
			for _, line in lines do
				Test.equal(keys[line.key], nil, line.key)
				Test.equal(Story.speakers[line.speaker] ~= nil, true, line.key)
				keys[line.key] = true
			end
		end
	)
end

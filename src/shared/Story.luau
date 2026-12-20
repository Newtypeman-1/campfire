--!strict
-- 스토리 대사. 모두 원작 맵 문자열을 그대로 옮겼다. 줄마다 키가 있어서 나중에 번역을 붙일 수 있다.
--
-- 복원했다는 표시: 원작 트리거가 난독화돼 있어서 어느 줄이 어느 장면인지는 직접 읽을 수 없었다.
-- 장면 카운터("스토리 온기300/600/900")에 걸린 트리거의 문구와 문자열 표 순서로 되살렸다.
-- 근거는 docs/original-map-analysis.md의 "스토리 장면 복원"에 있다.

export type Line = { key: string, speaker: string, text: string }

local Story = {}

Story.reconstructed = true

-- 화자 이름. 원작은 그녀가 아직 나타나지 않았으면 "지난날의 기억", 나타났으면 "비에 젖은 여자"로 띄운다.
-- 1단계에는 비에 젖은 여자가 없어서 장면은 모두 "지난날의 기억"으로 나온다.
Story.speakers = {
	memory = "지난날의 기억",
	woman = "비에 젖은 여자",
}

-- 산행을 시작할 때 나오는 독백 (원작 문자열 554, 553, 552, 551, 550, 555 순서)
Story.intro = {
	{ key = "intro.1", speaker = "memory", text = "어느 여름산에서..." },
	{ key = "intro.2", speaker = "memory", text = "비가 쏟아지던 어느 날, 나는 소중한 여자를 잃었다." },
	{ key = "intro.3", speaker = "memory", text = "그 뒤로 비가 오는 날이면, 습관처럼 이 산을 찾았다." },
	{ key = "intro.4", speaker = "memory", text = "오늘도 그녀를 잊을 수 없어 찾은 이 비 내리는 여름산." },
	{ key = "intro.5", speaker = "memory", text = "산 속은 짙은 안개에 잠겨 있었고" },
	{ key = "intro.6", speaker = "memory", text = "나는 모닥불 앞에 멍하니 앉아, 그녀를 회상했다." },
} :: { Line }

-- 온기 300, 600, 900에서 나오는 장면. 번호는 Config.storyThresholds의 순서와 같다.
Story.scenes = {
	-- 온기 300 (원작 문자열 462, 461)
	{
		{ key = "scene1.1", speaker = "memory", text = "너랑 이렇게 다시 만날 수 있잖아...... 헤헤..." },
		{ key = "scene1.2", speaker = "memory", text = "그래도 난 비가 좋아..." },
	},
	-- 온기 600 (원작 문자열 460, 457)
	{
		{ key = "scene2.1", speaker = "memory", text = "비가 엄청 쏟아지네..." },
		{ key = "scene2.2", speaker = "memory", text = "...이 비가 그치지 않으면 좋을 텐데." },
	},
	-- 온기 900 (원작 문자열 456)
	{
		{ key = "scene3.1", speaker = "memory", text = "......" },
	},
} :: { { Line } }

return Story

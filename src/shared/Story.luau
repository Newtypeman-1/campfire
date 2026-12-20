--!strict
-- 스토리 대사. 문구는 모두 원작 맵 문자열 그대로다. 줄마다 키가 있어서 나중에 번역을 붙일 수 있다.
-- 게임 안 문구는 이 모듈(스토리)과 Messages(안내) 두 곳에 있다.
-- 어느 줄이 어느 장면에 어떤 순서로 나오는지는 원작에서 복원했다. 근거는 docs/original-map-analysis.md에 있다.

export type Line = { key: string, speaker: string, text: string }

local Story = {}

-- 장면 구성을 원작에서 복원했다는 표시
Story.reconstructed = true

-- 화자 이름. 원작은 그녀가 아직 나타나지 않았으면 "지난날의 기억", 나타났으면 "비에 젖은 여자"로 띄운다.
-- 1단계에는 비에 젖은 여자가 없어서 장면은 모두 "지난날의 기억"으로 나온다.
Story.speakers = {
	memory = "지난날의 기억",
	woman = "비에 젖은 여자",
	-- 화자 없이 문구만 띄운다
	none = "",
}

-- 산행을 시작할 때 나오는 독백 (원작 문자열 554, 553, 552, 551, 550, 555 순서)
Story.intro = {
	{ key = "intro.1", speaker = "memory", text = "어느 여름산에서..." },
	{
		key = "intro.2",
		speaker = "memory",
		text = "비가 쏟아지던 어느 날, 나는 소중한 여자를 잃었다.",
	},
	{
		key = "intro.3",
		speaker = "memory",
		text = "그 뒤로 비가 오는 날이면, 습관처럼 이 산을 찾았다.",
	},
	{
		key = "intro.4",
		speaker = "memory",
		text = "오늘도 그녀를 잊을 수 없어 찾은 이 비 내리는 여름산.",
	},
	{ key = "intro.5", speaker = "memory", text = "산 속은 짙은 안개에 잠겨 있었고" },
	{
		key = "intro.6",
		speaker = "memory",
		text = "나는 모닥불 앞에 멍하니 앉아, 그녀를 회상했다.",
	},
} :: { Line }

-- 온기 300, 600, 900에서 나오는 장면. 번호는 Config.storyThresholds의 순서와 같다.
Story.scenes = {
	-- 온기 300 (원작 문자열 462, 461)
	{
		{
			key = "scene1.1",
			speaker = "memory",
			text = "너랑 이렇게 다시 만날 수 있잖아...... 헤헤...",
		},
		{ key = "scene1.2", speaker = "memory", text = "그래도 난 비가 좋아..." },
	},
	-- 온기 600 (원작 문자열 460, 457)
	{
		-- 추정: 원작 트리거에서 읽을 수 없던 줄이라 남은 사본으로 채웠다.
		{ key = "scene2.1", speaker = "memory", text = "비가 엄청 쏟아지네..." },
		{ key = "scene2.2", speaker = "memory", text = "...이 비가 그치지 않으면 좋을 텐데." },
	},
	-- 온기 900. 원작은 화자 없이 띄우고 슬픈 여자 목소리 효과음을 낸다.
	{
		{ key = "scene3.1", speaker = "none", text = "......" },
	},
} :: { { Line } }

return Story

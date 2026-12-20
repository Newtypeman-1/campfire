--!strict
-- 서버와 클라이언트가 함께 쓰는 속성 이름과 인스턴스 이름.

return {
	-- Player 속성: 그 사람의 온기
	warmthAttribute = "Warmth",
	-- Player 속성: 그 사람이 든 통나무 수
	logsAttribute = "Logs",
	-- 개인 텐트 모델 속성: 주인의 UserId
	tentOwnerAttribute = "OwnerUserId",
	-- workspace 아래 개인 텐트들이 모인 폴더
	tentsFolder = "Tents",
	-- 개인 텐트 모델 아래 서버가 붙이는 이름표
	tentLabel = "OwnerLabel",
	-- workspace 아래 나무들이 모인 폴더
	treesFolder = "Trees",
	-- 나무에 붙는 근접 버튼
	chopPrompt = "ChopPrompt",
	-- 모닥불에 붙는 근접 버튼
	feedPrompt = "FeedPrompt",
	-- Player 속성: 지금 쉼터 안에 있는지
	shelteredAttribute = "Sheltered",
	-- workspace 속성: 지금 장마 단계(calm, warning, monsoon)
	weatherAttribute = "Weather",
	-- workspace 아래 별도 쉼터들이 모인 폴더
	sheltersFolder = "Shelters",
	-- 개인 텐트와 쉼터 모델 안의 쉼터 영역 파트
	shelterZone = "ShelterZone",
	-- ReplicatedStorage 아래 원격 이벤트 폴더
	remotesFolder = "Remotes",
	-- 서버가 한 사람에게 안내 문구를 보내는 원격 이벤트
	noticeRemote = "Notice",
	-- 서버가 한 사람에게 볼 스토리 장면 번호를 보내는 원격 이벤트
	storySceneRemote = "StoryScene",
}

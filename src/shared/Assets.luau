--!strict
-- 로블록스 에셋 ID를 한곳에 모은다. 소리는 모두 로블록스 라이브러리(Creator Store) 음원만 쓴다.
-- 원작 wav나 스타크래프트 효과음은 쓰지 않는다.
-- 소리 ID가 빈 문자열이면 그 소리는 틀지 않는다. Studio의 Creator Store에서 만든 사람을 Roblox로
-- 걸러 고른 뒤 "rbxassetid://숫자" 꼴로 넣는다.

return {
	-- 모닥불 타는 소리(반복). 모닥불 가까이 갈수록 커진다.
	fireSound = "",
	-- 빗소리(반복). 어디서나 같은 크기로 들린다.
	rainSound = "",
	-- 장마 때 부는 바람 소리(반복). 장마 동안만 들린다.
	windSound = "",
	-- 빗줄기 입자 그림. 로블록스에 기본으로 들어 있는 그림을 늘려서 쓴다.
	rainTexture = "rbxasset://textures/particles/sparkles_main.dds",
}

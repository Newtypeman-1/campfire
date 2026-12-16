-- 산행 서버. 로블록스 이벤트를 산행 규칙에 넘기고, 나온 사건을 월드와 플레이어 속성에 반영한다.
-- 온기는 Player 속성(Names.warmthAttribute)으로 클라이언트에 보인다. 클라이언트가 바꾼 속성은 서버로 복제되지 않는다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HikeRules = require(Shared:WaitForChild("HikeRules"))
local Config = require(Shared:WaitForChild("Config"))
local Names = require(Shared:WaitForChild("Names"))
local World = require(script.Parent:WaitForChild("World"))

local FULL_MESSAGE = "이 산행은 인원이 가득 찼어요. 다른 서버로 들어와 주세요."

local world = World.build(Config.maxMembers)
local hike = HikeRules.new(Config)

local function memberId(player: Player): string
	return tostring(player.UserId)
end

local function playerOf(id: string): Player?
	return Players:GetPlayerByUserId(tonumber(id) :: number)
end

local function syncAttributes()
	for id, member in hike:snapshot().members do
		local player = playerOf(id)
		if player then
			player:SetAttribute(Names.warmthAttribute, member.warmth)
		end
	end
end

local function apply(events: { HikeRules.Event })
	for _, event in events do
		if event.type == "joined" then
			world.setTentOwner(event.tent, playerOf(event.member))
		elseif event.type == "left" then
			world.setTentOwner(event.tent, nil)
		elseif event.type == "joinRefused" then
			local player = playerOf(event.member)
			if player then
				player:Kick(FULL_MESSAGE)
			end
		end
	end
	syncAttributes()
end

local function onPlayerAdded(player: Player)
	apply(hike:join(memberId(player)))
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
	apply(hike:leave(memberId(player)))
end)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

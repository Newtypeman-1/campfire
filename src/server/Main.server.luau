-- 산행 서버. 로블록스 이벤트를 산행 규칙에 넘기고, 나온 사건을 월드와 플레이어 속성에 반영한다.
-- 온기와 통나무 수는 Player 속성으로 클라이언트에 보인다. 클라이언트가 바꾼 속성은 서버로 복제되지 않는다.
-- 한 사람에게만 보이는 안내 문구는 Notice 원격 이벤트로 보낸다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HikeRules = require(Shared:WaitForChild("HikeRules"))
local Config = require(Shared:WaitForChild("Config"))
local Messages = require(Shared:WaitForChild("Messages"))
local Names = require(Shared:WaitForChild("Names"))
local World = require(script.Parent:WaitForChild("World"))

local notice =
	ReplicatedStorage:WaitForChild(Names.remotesFolder):WaitForChild(Names.noticeRemote) :: RemoteEvent
local random = Random.new()
local hike = HikeRules.new(Config, function()
	return random:NextNumber()
end)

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
			player:SetAttribute(Names.logsAttribute, member.logs)
		end
	end
end

local function tell(id: string, message: string)
	local player = playerOf(id)
	if player then
		notice:FireClient(player, message)
	end
end

local world: World.World

local function apply(events: { HikeRules.Event })
	for _, event in events do
		if event.type == "joined" then
			world.setTentOwner(event.tent, playerOf(event.member))
		elseif event.type == "left" then
			world.setTentOwner(event.tent, nil)
		elseif event.type == "joinRefused" then
			local player = playerOf(event.member)
			if player then
				player:Kick(Messages.hikeFull)
			end
		elseif event.type == "logsGained" then
			tell(event.member, if event.bulk then Messages.logsGainedBulk else Messages.logGained)
		elseif event.type == "carryFull" then
			tell(event.member, Messages.carryFull)
		elseif event.type == "noLogs" then
			tell(event.member, Messages.noLogs)
		elseif event.type == "warmthChanged" and event.reason == "log" then
			world.flareFire()
		end
	end
	syncAttributes()
end

world = World.build({
	onChop = function(player, tree)
		local events = hike:chopTree(memberId(player))
		for _, event in events do
			if event.type == "logsGained" then
				world.fellTree(tree)
			end
		end
		apply(events)
	end,
	onFeed = function(player)
		apply(hike:feedFire(memberId(player)))
	end,
})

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

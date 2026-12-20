-- 산행 서버. 로블록스 이벤트를 산행 규칙에 넘기고, 나온 사건을 월드와 플레이어 속성에 반영한다.
-- 온기와 통나무 수는 Player 속성으로 클라이언트에 보인다. 클라이언트가 바꾼 속성은 서버로 복제되지 않는다.
-- 한 사람에게만 보이는 안내 문구는 Notice 원격 이벤트로 보낸다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HikeRules = require(Shared:WaitForChild("HikeRules"))
local Config = require(Shared:WaitForChild("Config"))
local Messages = require(Shared:WaitForChild("Messages"))
local Names = require(Shared:WaitForChild("Names"))
local World = require(script.Parent:WaitForChild("World"))

local notice =
	ReplicatedStorage:WaitForChild(Names.remotesFolder):WaitForChild(Names.noticeRemote) :: RemoteEvent
local storyScene =
	ReplicatedStorage:WaitForChild(Names.remotesFolder):WaitForChild(Names.storySceneRemote) :: RemoteEvent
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
	local snapshot = hike:snapshot()
	for id, member in snapshot.members do
		local player = playerOf(id)
		if player then
			player:SetAttribute(Names.warmthAttribute, member.warmth)
			player:SetAttribute(Names.logsAttribute, member.logs)
			player:SetAttribute(Names.shelteredAttribute, member.sheltered)
		end
	end
	workspace:SetAttribute(Names.weatherAttribute, snapshot.weather.phase)
end

local function tell(id: string, message: string)
	local player = playerOf(id)
	if player then
		notice:FireClient(player, message)
	end
end

local function tellAll(message: string)
	notice:FireAllClients(message)
end

local world: World.World

local function apply(events: { HikeRules.Event })
	for _, event in events do
		if event.type == "joined" then
			local player = playerOf(event.member)
			world.setTentOwner(event.tent, player)
			-- 참가가 정해진 사람에게만 도입 독백을 보낸다. 장면 번호 0이 도입 독백이다.
			if player then
				storyScene:FireClient(player, 0)
			end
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
		elseif event.type == "storyScene" then
			-- 스토리 장면은 그 사람 화면에만 보낸다.
			local player = playerOf(event.member)
			if player then
				storyScene:FireClient(player, event.scene)
			end
		elseif event.type == "monsoonWarning" then
			tellAll(`{Messages.monsoonWarning}\n{Messages.monsoonRule}`)
		elseif event.type == "monsoonStarted" then
			tellAll(`{Messages.monsoonStarted}\n{Messages.monsoonShelterHint}`)
		elseif event.type == "monsoonEnded" then
			tellAll(Messages.monsoonEnded)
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

-- 시간 흐름과 쉼터 판정. 정해진 간격마다 사람들이 어느 쉼터 영역 안에 있는지 보고 산행 규칙에 넘긴 뒤 시간을 흘린다.
local TICK_SECONDS = 0.5

local function isInside(zone: BasePart, position: Vector3): boolean
	local localPosition = zone.CFrame:PointToObjectSpace(position)
	local half = zone.Size / 2
	return math.abs(localPosition.X) <= half.X
		and math.abs(localPosition.Y) <= half.Y
		and math.abs(localPosition.Z) <= half.Z
end

-- 사람마다 지금 들어가 있는 쉼터. 바뀐 것만 산행 규칙에 넘긴다.
local insideShelters: { [string]: { [string]: boolean } } = {}

local function append(events: { HikeRules.Event }, more: { HikeRules.Event })
	for _, event in more do
		table.insert(events, event)
	end
end

local function updateShelters()
	local members = hike:snapshot().members
	local events: { HikeRules.Event } = {}
	for _, player in Players:GetPlayers() do
		local id = memberId(player)
		-- 산행에 없는 사람은 기록하지 않는다. 나중에 참가하면 그때부터 처음 들어간 것으로 본다.
		if members[id] == nil then
			continue
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local before = insideShelters[id] or {}
		local now = {}
		if root and root:IsA("BasePart") then
			for shelter, zone in world.shelterZones do
				if isInside(zone, root.Position) then
					now[shelter] = true
				end
			end
		end
		for shelter in now do
			if not before[shelter] then
				append(events, hike:enterShelter(id, shelter))
			end
		end
		for shelter in before do
			if not now[shelter] then
				append(events, hike:leaveShelter(id, shelter))
			end
		end
		insideShelters[id] = now
	end
	apply(events)
end

Players.PlayerRemoving:Connect(function(player)
	insideShelters[memberId(player)] = nil
end)

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	-- 늘 같은 간격으로 흘려서 온기가 소수로 쪼개지지 않게 한다.
	elapsed += dt
	while elapsed >= TICK_SECONDS do
		elapsed -= TICK_SECONDS
		updateShelters()
		apply(hike:advance(TICK_SECONDS))
	end
end)

syncAttributes()

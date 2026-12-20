--!strict
-- 산행 규칙. 로블록스 서비스에 의존하지 않는다. 명령을 받아 상태를 바꾸고 사건 목록을 돌려준다.

export type MemberId = string

export type Config = {
	maxMembers: number,
	logCarryLimit: number,
	bulkChance: number,
	bulkLogs: number,
	warmthPerLog: number,
	monsoonCalmSeconds: number,
	monsoonWarningSeconds: number,
	monsoonSeconds: number,
	monsoonWarmthLossPerSecond: number,
	-- 스토리 장면이 나오는 온기. 작은 값부터 차례로 1번, 2번, 3번 장면이다.
	storyThresholds: { number },
}

-- 장마 단계. 평상시, 경고, 장마 순서로 돈다.
export type Phase = "calm" | "warning" | "monsoon"
export type Weather = { phase: Phase, secondsLeft: number }

-- 0 이상 1 미만의 수를 돌려주는 난수 생성기. 테스트에서는 정해 둔 값을 넘긴다.
export type Rng = () -> number

export type Event =
	{ type: "joined", member: MemberId, tent: number }
	| { type: "joinRefused", member: MemberId, reason: "full" }
	| { type: "left", member: MemberId, tent: number }
	| { type: "noLogs", member: MemberId }
	| { type: "logsGained", member: MemberId, amount: number, logs: number, bulk: boolean }
	| { type: "logsSpent", member: MemberId, logs: number }
	| { type: "carryFull", member: MemberId }
	| { type: "monsoonWarning" }
	| { type: "monsoonStarted" }
	| { type: "monsoonEnded" }
	| { type: "warmthChanged", member: MemberId, amount: number, warmth: number, reason: "log" | "monsoon" }
	| { type: "shelterChanged", member: MemberId, sheltered: boolean }
	| { type: "storyScene", member: MemberId, scene: number }

export type ShelterId = string

export type Member = { warmth: number, tent: number, logs: number, sheltered: boolean, scenesSeen: number }

-- 규칙 안에서만 쓰는 사람 상태. 겹친 쉼터 여러 곳에 동시에 들어가 있을 수 있다.
-- scenesSeen은 이미 본 스토리 장면 수다. 장면은 늘 1번부터 차례로 보므로 수만 세면 된다.
type MemberState = {
	warmth: number,
	tent: number,
	logs: number,
	shelters: { [ShelterId]: true },
	scenesSeen: number,
}

export type Snapshot = {
	members: { [MemberId]: Member },
	weather: Weather,
}

local HikeRules = {}
HikeRules.__index = HikeRules

export type Hike = typeof(setmetatable(
	{} :: { config: Config, random: Rng, members: { [MemberId]: MemberState }, weather: Weather },
	HikeRules
))

function HikeRules.new(config: Config, random: Rng): Hike
	-- 단계 길이가 0 이하면 시간 흐름이 끝나지 않는다.
	for _, key in { "monsoonCalmSeconds", "monsoonWarningSeconds", "monsoonSeconds" } do
		assert((config :: any)[key] > 0, `{key}는 0보다 커야 한다`)
	end
	local weather: Weather = { phase = "calm", secondsLeft = config.monsoonCalmSeconds }
	return setmetatable({ config = config, random = random, members = {}, weather = weather }, HikeRules)
end

local function firstFreeTent(self: Hike): number
	local taken = {}
	for _, member in self.members do
		taken[member.tent] = true
	end
	local tent = 1
	while taken[tent] do
		tent += 1
	end
	return tent
end

local function memberCount(self: Hike): number
	local count = 0
	for _ in self.members do
		count += 1
	end
	return count
end

function HikeRules.join(self: Hike, id: MemberId): { Event }
	if memberCount(self) >= self.config.maxMembers then
		return { { type = "joinRefused", member = id, reason = "full" } }
	end
	local tent = firstFreeTent(self)
	self.members[id] = { warmth = 0, tent = tent, logs = 0, shelters = {}, scenesSeen = 0 }
	return { { type = "joined", member = id, tent = tent } }
end

function HikeRules.leave(self: Hike, id: MemberId): { Event }
	local member = self.members[id]
	if member == nil then
		return {}
	end
	self.members[id] = nil
	return { { type = "left", member = id, tent = member.tent } }
end

function HikeRules.chopTree(self: Hike, id: MemberId): { Event }
	local member = self.members[id]
	if member == nil then
		return {}
	end
	if member.logs >= self.config.logCarryLimit then
		return { { type = "carryFull", member = id } }
	end
	local wanted = if self.random() < self.config.bulkChance then self.config.bulkLogs else 1
	local amount = math.min(wanted, self.config.logCarryLimit - member.logs)
	member.logs += amount
	local events: { Event } =
		{ { type = "logsGained", member = id, amount = amount, logs = member.logs, bulk = amount > 1 } }
	if amount < wanted then
		table.insert(events, { type = "carryFull", member = id } :: Event)
	end
	return events
end

function HikeRules.feedFire(self: Hike, id: MemberId): { Event }
	local member = self.members[id]
	if member == nil then
		return {}
	end
	if member.logs == 0 then
		return { { type = "noLogs", member = id } }
	end
	member.logs -= 1
	local amount = self.config.warmthPerLog
	member.warmth += amount
	local events: { Event } = {
		{ type = "logsSpent", member = id, logs = member.logs },
		{ type = "warmthChanged", member = id, amount = amount, warmth = member.warmth, reason = "log" },
	}
	-- 아직 보지 않은 장면 중 온기가 넘은 것을 차례로 모두 낸다.
	local thresholds = self.config.storyThresholds
	while member.scenesSeen < #thresholds and member.warmth >= thresholds[member.scenesSeen + 1] do
		member.scenesSeen += 1
		table.insert(events, { type = "storyScene", member = id, scene = member.scenesSeen } :: Event)
	end
	return events
end

local function isSheltered(member: MemberState): boolean
	return next(member.shelters) ~= nil
end

-- 쉼터에 들어가거나 나온다. 쉼터 안인지 밖인지가 바뀔 때만 사건이 나온다.
local function setShelter(self: Hike, id: MemberId, shelter: ShelterId, inside: boolean): { Event }
	local member = self.members[id]
	if member == nil then
		return {}
	end
	local before = isSheltered(member)
	member.shelters[shelter] = if inside then true else nil
	local after = isSheltered(member)
	if before == after then
		return {}
	end
	return { { type = "shelterChanged", member = id, sheltered = after } }
end

function HikeRules.enterShelter(self: Hike, id: MemberId, shelter: ShelterId): { Event }
	return setShelter(self, id, shelter, true)
end

function HikeRules.leaveShelter(self: Hike, id: MemberId, shelter: ShelterId): { Event }
	return setShelter(self, id, shelter, false)
end

-- 장마 동안 쉼터 밖에 있는 사람의 온기를 줄이고, 사람마다 줄어든 양을 losses에 더한다.
local function loseWarmth(self: Hike, seconds: number, losses: { [MemberId]: number })
	for id, member in self.members do
		if not isSheltered(member) then
			local loss = math.min(member.warmth, self.config.monsoonWarmthLossPerSecond * seconds)
			if loss > 0 then
				member.warmth -= loss
				losses[id] = (losses[id] or 0) + loss
			end
		end
	end
end

-- 다음 장마 단계와 그 단계의 길이, 그리고 들어갈 때 나오는 사건
local function nextPhase(config: Config, phase: Phase): (Phase, number, Event)
	if phase == "calm" then
		return "warning", config.monsoonWarningSeconds, { type = "monsoonWarning" }
	elseif phase == "warning" then
		return "monsoon", config.monsoonSeconds, { type = "monsoonStarted" }
	else
		return "calm", config.monsoonCalmSeconds, { type = "monsoonEnded" }
	end
end

-- 시간이 흐른다. 한 번에 여러 단계를 지나가도 차례대로 처리한다.
function HikeRules.advance(self: Hike, seconds: number): { Event }
	local events: { Event } = {}
	local losses: { [MemberId]: number } = {}
	local left = seconds
	while left > 0 do
		local step = math.min(left, self.weather.secondsLeft)
		if self.weather.phase == "monsoon" then
			loseWarmth(self, step, losses)
		end
		self.weather.secondsLeft -= step
		left -= step
		if self.weather.secondsLeft <= 0 then
			local phase, length, event = nextPhase(self.config, self.weather.phase)
			self.weather = { phase = phase, secondsLeft = length }
			table.insert(events, event)
		end
	end
	-- 온기 변화는 사람마다 한 번씩, 순서가 늘 같도록 이름 순으로 낸다.
	local ids = {}
	for id in losses do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		table.insert(
			events,
			{
				type = "warmthChanged",
				member = id,
				amount = -losses[id],
				warmth = self.members[id].warmth,
				reason = "monsoon",
			} :: Event
		)
	end
	return events
end

function HikeRules.snapshot(self: Hike): Snapshot
	local members = {}
	for id, member in self.members do
		members[id] = {
			warmth = member.warmth,
			tent = member.tent,
			logs = member.logs,
			sheltered = isSheltered(member),
			scenesSeen = member.scenesSeen,
		}
	end
	return {
		members = members,
		weather = { phase = self.weather.phase, secondsLeft = self.weather.secondsLeft },
	}
end

return HikeRules

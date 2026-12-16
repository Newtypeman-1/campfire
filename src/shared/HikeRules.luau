--!strict
-- 산행 규칙. 로블록스 서비스에 의존하지 않는다. 명령을 받아 상태를 바꾸고 사건 목록을 돌려준다.

export type MemberId = string

export type Config = {
	maxMembers: number,
	logCarryLimit: number,
	bulkChance: number,
	bulkLogs: number,
	warmthPerLog: number,
}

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
	| { type: "warmthChanged", member: MemberId, amount: number, warmth: number, reason: "log" }

export type Member = { warmth: number, tent: number, logs: number }

export type Snapshot = {
	members: { [MemberId]: Member },
}

local HikeRules = {}
HikeRules.__index = HikeRules

export type Hike = typeof(setmetatable(
	{} :: { config: Config, random: Rng, members: { [MemberId]: Member } },
	HikeRules
))

function HikeRules.new(config: Config, random: Rng): Hike
	return setmetatable({ config = config, random = random, members = {} }, HikeRules)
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
	self.members[id] = { warmth = 0, tent = tent, logs = 0 }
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
	return {
		{ type = "logsSpent", member = id, logs = member.logs },
		{ type = "warmthChanged", member = id, amount = amount, warmth = member.warmth, reason = "log" },
	}
end

function HikeRules.snapshot(self: Hike): Snapshot
	local members = {}
	for id, member in self.members do
		members[id] = { warmth = member.warmth, tent = member.tent, logs = member.logs }
	end
	return { members = members }
end

return HikeRules

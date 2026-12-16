--!strict
-- 산행 규칙. 로블록스 서비스에 의존하지 않는다. 명령을 받아 상태를 바꾸고 사건 목록을 돌려준다.

export type MemberId = string

export type Config = {
	maxMembers: number,
}

export type Event =
	{ type: "joined", member: MemberId, tent: number }
	| { type: "joinRefused", member: MemberId, reason: "full" }
	| { type: "left", member: MemberId, tent: number }

export type Member = { warmth: number, tent: number }

export type Snapshot = {
	members: { [MemberId]: Member },
}

local HikeRules = {}
HikeRules.__index = HikeRules

export type Hike = typeof(setmetatable({} :: { config: Config, members: { [MemberId]: Member } }, HikeRules))

function HikeRules.new(config: Config): Hike
	return setmetatable({ config = config, members = {} }, HikeRules)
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
	self.members[id] = { warmth = 0, tent = tent }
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

function HikeRules.snapshot(self: Hike): Snapshot
	local members = {}
	for id, member in self.members do
		members[id] = { warmth = member.warmth, tent = member.tent }
	end
	return { members = members }
end

return HikeRules

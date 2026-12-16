--!strict
-- 아주 작은 테스트 도구. 테스트 파일은 test(name, fn)으로 케이스를 등록한다.

export type Case = { name: string, fn: () -> () }

local Test = {}

function Test.collect(define: (test: (string, () -> ()) -> ()) -> ()): { Case }
	local cases: { Case } = {}
	define(function(name, fn)
		table.insert(cases, { name = name, fn = fn })
	end)
	return cases
end

local function show(value: any): string
	if type(value) == "table" then
		local parts = {}
		for k, v in value do
			table.insert(parts, `{tostring(k)}={show(v)}`)
		end
		table.sort(parts)
		return "{" .. table.concat(parts, ", ") .. "}"
	end
	return tostring(value)
end

local function deepEqual(a: any, b: any): boolean
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not deepEqual(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

function Test.equal(actual: any, expected: any, label: string?)
	if not deepEqual(actual, expected) then
		error(`{label or "값이 다름"}: 기대 {show(expected)}, 실제 {show(actual)}`, 2)
	end
end

return Test

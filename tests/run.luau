-- 사용법: lune run tests/run [파일 이름 일부]
local fs = require("@lune/fs")
local process = require("@lune/process")
local Test = require("./lib/test")

local filter = process.args[1]
local files = {}
for _, name in fs.readDir("tests") do
	if name:match("%.spec%.luau$") and (filter == nil or name:find(filter, 1, true)) then
		table.insert(files, name)
	end
end
table.sort(files)

local passed, failed = 0, 0
for _, file in files do
	local define = require("./" .. file:gsub("%.luau$", ""))
	for _, case in Test.collect(define) do
		local ok, err = pcall(case.fn)
		if ok then
			passed += 1
		else
			failed += 1
			print(`실패  {file} > {case.name}\n      {err}`)
		end
	end
end

print(`통과 {passed}, 실패 {failed}`)
process.exit(if failed == 0 then 0 else 1)

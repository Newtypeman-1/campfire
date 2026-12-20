-- 한 사람에게만 보이는 안내 문구와 "나무 패는 중..." 표시.
-- 안내는 서버가 Notice 원격 이벤트로 보내고, 나무 패기 표시는 이 클라이언트의 근접 버튼 입력으로 띄운다.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Names"))
local Messages = require(Shared:WaitForChild("Messages"))

local NOTICE_SECONDS = 2.5

local gui = Instance.new("ScreenGui")
gui.Name = "Notices"
gui.ResetOnSpawn = false

local function centerLabel(name: string, y: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, y)
	label.Size = UDim2.new(0.8, 0, 0, 32)
	-- 두 줄 안내도 다 보이도록 글 높이에 맞춰 늘어난다.
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.TextWrapped = true
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 22
	label.TextColor3 = Color3.fromRGB(240, 232, 220)
	label.TextStrokeTransparency = 0.4
	label.Visible = false
	label.Parent = gui
	return label
end

local noticeLabel = centerLabel("Notice", 0.72)
local choppingLabel = centerLabel("Chopping", 0.64)

-- 안내가 연달아 오면 마지막 안내만 정해진 시간 동안 보인다.
local noticeVersion = 0
local function showNotice(message: string)
	noticeVersion += 1
	local version = noticeVersion
	noticeLabel.Text = message
	noticeLabel.Visible = true
	task.delay(NOTICE_SECONDS, function()
		if noticeVersion == version then
			noticeLabel.Visible = false
		end
	end)
end

local notice =
	ReplicatedStorage:WaitForChild(Names.remotesFolder):WaitForChild(Names.noticeRemote) :: RemoteEvent
notice.OnClientEvent:Connect(function(message)
	if type(message) == "string" then
		showNotice(message)
	end
end)

choppingLabel.Text = Messages.chopping
local function setChopping(prompt: ProximityPrompt, chopping: boolean)
	if prompt.Name == Names.chopPrompt then
		choppingLabel.Visible = chopping
	end
end
ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	setChopping(prompt, true)
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
	setChopping(prompt, false)
end)
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	setChopping(prompt, false)
end)
ProximityPromptService.PromptHidden:Connect(function(prompt)
	setChopping(prompt, false)
end)

gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

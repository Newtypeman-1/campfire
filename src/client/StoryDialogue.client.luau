-- 스토리 대사 창. 서버가 장면 번호를 보내면 그 대사를 보여준다. 0번은 산행에 참가했을 때의 도입 독백이다.
-- 원작처럼 한 줄씩 시간 간격을 두고 띄운다. 게임은 멈추지 않고, 대사 창은 화면 아래에만 뜬다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Names"))
local Story = require(Shared:WaitForChild("Story"))

-- 한 줄이 보이는 시간과 나타나고 사라지는 시간(초)
local LINE_SECONDS = 4
local FADE_SECONDS = 0.8
-- 산행에 들어오고 나서 도입 독백이 시작되기까지 기다리는 시간(초)
local INTRO_DELAY_SECONDS = 2

local gui = Instance.new("ScreenGui")
gui.Name = "StoryDialogue"
gui.ResetOnSpawn = false

local box = Instance.new("Frame")
box.Name = "Box"
box.AnchorPoint = Vector2.new(0.5, 1)
box.Position = UDim2.new(0.5, 0, 1, -96)
box.Size = UDim2.fromScale(0.7, 0)
box.AutomaticSize = Enum.AutomaticSize.Y
box.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
box.BackgroundTransparency = 1
box.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = box

local padding = Instance.new("UIPadding")
for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
	(padding :: any)[side] = UDim.new(0, 12)
end
padding.Parent = box

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 4)
layout.Parent = box

local function textLabel(name: string, order: number, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.LayoutOrder = order
	label.Size = UDim2.new(1, 0, 0, size + 6)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.BackgroundTransparency = 1
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Font = Enum.Font.GothamMedium
	label.TextSize = size
	label.TextColor3 = color
	label.TextTransparency = 1
	label.Parent = box
	return label
end

local speakerLabel = textLabel("Speaker", 0, 16, Color3.fromRGB(170, 190, 220))
local lineLabel = textLabel("Line", 1, 22, Color3.fromRGB(240, 234, 224))

local BOX_SHOWN = 0.45
local fade = TweenInfo.new(FADE_SECONDS, Enum.EasingStyle.Sine)

local function setShown(shown: boolean)
	local text = if shown then 0 else 1
	TweenService:Create(box, fade, { BackgroundTransparency = if shown then BOX_SHOWN else 1 }):Play()
	TweenService:Create(speakerLabel, fade, { TextTransparency = text }):Play()
	TweenService:Create(lineLabel, fade, { TextTransparency = text }):Play()
end

-- 보여줄 줄을 차례로 쌓아 두고, 하나씩 꺼내 보여준다.
local queue: { Story.Line } = {}
local playing = false

local function play()
	if playing then
		return
	end
	playing = true
	task.spawn(function()
		while #queue > 0 do
			local line = table.remove(queue, 1) :: Story.Line
			speakerLabel.Text = Story.speakers[line.speaker] or ""
			lineLabel.Text = line.text
			setShown(true)
			task.wait(LINE_SECONDS)
			setShown(false)
			task.wait(FADE_SECONDS)
		end
		playing = false
	end)
end

local function enqueue(lines: { Story.Line })
	for _, line in lines do
		table.insert(queue, line)
	end
	play()
end

gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local storyScene =
	ReplicatedStorage:WaitForChild(Names.remotesFolder):WaitForChild(Names.storySceneRemote) :: RemoteEvent
storyScene.OnClientEvent:Connect(function(scene)
	if scene == 0 then
		task.delay(INTRO_DELAY_SECONDS, enqueue, Story.intro)
		return
	end
	local lines = if type(scene) == "number" then Story.scenes[scene] else nil
	if lines then
		enqueue(lines)
	end
end)

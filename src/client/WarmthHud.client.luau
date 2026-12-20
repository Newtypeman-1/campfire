-- 온기 화면과 자기 개인 텐트 표시. 서버가 정한 Player 속성과 개인 텐트 속성만 읽는다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Messages = require(Shared:WaitForChild("Messages"))
local Names = require(Shared:WaitForChild("Names"))

local localPlayer = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "WarmthHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0, 0)
panel.Position = UDim2.fromOffset(12, 12)
panel.Size = UDim2.fromOffset(220, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundColor3 = Color3.fromRGB(20, 18, 16)
panel.BackgroundTransparency = 0.35
panel.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = panel

local padding = Instance.new("UIPadding")
for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
	(padding :: any)[side] = UDim.new(0, 8)
end
padding.Parent = panel

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 4)
layout.Parent = panel

local OWN_ROW = {
	height = 28,
	font = Enum.Font.GothamBold,
	textSize = 20,
	color = Color3.fromRGB(255, 200, 140),
	order = 0,
}
local OTHER_ROW = {
	height = 22,
	font = Enum.Font.Gotham,
	textSize = 16,
	color = Color3.fromRGB(230, 220, 210),
	order = 1,
}

local rows: { [Player]: TextLabel } = {}

-- 내 온기가 바뀌면 변화량을 패널 옆에 잠깐 띄운다.
local DELTA_SECONDS = 1.2
local DELTA_RISE = 24

local function showWarmthDelta(amount: number)
	local label = Instance.new("TextLabel")
	label.Name = "WarmthDelta"
	label.AnchorPoint = Vector2.new(0, 0)
	label.Position = UDim2.fromOffset(240, 14)
	label.Size = UDim2.fromOffset(80, 28)
	label.BackgroundTransparency = 1
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Font = Enum.Font.GothamBold
	label.TextSize = 22
	label.TextColor3 = if amount > 0 then OWN_ROW.color else Color3.fromRGB(150, 180, 230)
	label.TextStrokeTransparency = 0.5
	label.Text = if amount > 0 then `+{amount}` else tostring(amount)
	label.Parent = gui
	local info = TweenInfo.new(DELTA_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tween = TweenService:Create(label, info, {
		Position = label.Position - UDim2.fromOffset(0, DELTA_RISE),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	tween.Completed:Connect(function()
		label:Destroy()
	end)
	tween:Play()
end

-- 온기는 정수로 보인다. 장마 감소량이 소수가 되어도 화면이 어지럽지 않게 한다.
local function shownWarmth(warmth: any): number
	return if type(warmth) == "number" then math.floor(warmth) else 0
end

-- 장마가 오거나 올 때 쉼터 안팎을 보여준다. 평상시에는 쉼터 안일 때만 보여준다.
local function shelterTag(player: Player): string
	if player:GetAttribute(Names.shelteredAttribute) == true then
		return `   {Messages.sheltered}`
	end
	local weather = workspace:GetAttribute(Names.weatherAttribute)
	if weather == "warning" or weather == "monsoon" then
		return `   {Messages.unsheltered}`
	end
	return ""
end

local function refreshRow(player: Player)
	local row = rows[player]
	if row == nil then
		return
	end
	local warmth = player:GetAttribute(Names.warmthAttribute)
	-- 산행에 아직 참가하지 않은(또는 거절된) 사람은 온기가 없어서 보이지 않는다.
	row.Visible = warmth ~= nil
	if player == localPlayer then
		local logs = player:GetAttribute(Names.logsAttribute) or 0
		row.Text = `나   온기 {shownWarmth(warmth)}   통나무 {logs}{shelterTag(player)}`
	else
		row.Text = `{player.DisplayName}   온기 {shownWarmth(warmth)}`
	end
end

local function addRow(player: Player)
	local style = if player == localPlayer then OWN_ROW else OTHER_ROW
	local row = Instance.new("TextLabel")
	row.Name = player.Name
	row.Size = UDim2.new(1, 0, 0, style.height)
	row.BackgroundTransparency = 1
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.Font = style.font
	row.TextSize = style.textSize
	row.TextColor3 = style.color
	row.LayoutOrder = style.order
	row.Parent = panel
	rows[player] = row
	refreshRow(player)
	local lastWarmth = player:GetAttribute(Names.warmthAttribute)
	player:GetAttributeChangedSignal(Names.warmthAttribute):Connect(function()
		local warmth = player:GetAttribute(Names.warmthAttribute)
		if player == localPlayer and type(lastWarmth) == "number" and type(warmth) == "number" then
			local amount = shownWarmth(warmth) - shownWarmth(lastWarmth)
			-- 장마 동안 계속 깎이는 양은 띄우지 않는다. "쉼터 밖" 표시가 대신 알려준다.
			local monsoonLoss = amount < 0 and workspace:GetAttribute(Names.weatherAttribute) == "monsoon"
			if amount ~= 0 and not monsoonLoss then
				showWarmthDelta(amount)
			end
		end
		lastWarmth = warmth
		refreshRow(player)
	end)
	for _, attribute in { Names.logsAttribute, Names.shelteredAttribute } do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			refreshRow(player)
		end)
	end
end

Players.PlayerAdded:Connect(addRow)
Players.PlayerRemoving:Connect(function(player)
	local row = rows[player]
	if row then
		row:Destroy()
		rows[player] = nil
	end
end)
for _, player in Players:GetPlayers() do
	addRow(player)
end

workspace:GetAttributeChangedSignal(Names.weatherAttribute):Connect(function()
	refreshRow(localPlayer)
end)

gui.Parent = localPlayer:WaitForChild("PlayerGui")

-- 자기 개인 텐트는 이 클라이언트에서만 따로 표시한다.
-- 서버가 붙인 이름표는 건드리지 않고 숨기기만 하고, 그 자리에 이 화면 전용 이름표를 띄운다.
local OWN_MARK = "OwnTentMark"

local function ownMark(tent: Model): BillboardGui
	local mark = Instance.new("BillboardGui")
	mark.Name = OWN_MARK
	mark.Size = UDim2.fromOffset(160, 30)
	mark.StudsOffsetWorldSpace = Vector3.new(0, 7, 0)
	mark.MaxDistance = 200
	mark.Adornee = tent.PrimaryPart or tent
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = OWN_ROW.color
	label.TextStrokeTransparency = 0.5
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Text = "내 개인 텐트"
	label.Parent = mark
	local highlight = Instance.new("Highlight")
	highlight.FillTransparency = 1
	highlight.OutlineColor = OWN_ROW.color
	highlight.Adornee = tent
	highlight.Parent = mark
	return mark
end

local function watchTent(tent: Instance)
	if not tent:IsA("Model") then
		return
	end
	local function update()
		local own = tent:GetAttribute(Names.tentOwnerAttribute) == localPlayer.UserId
		local mark = tent:FindFirstChild(OWN_MARK)
		if own and mark == nil then
			ownMark(tent).Parent = tent
		elseif not own and mark then
			mark:Destroy()
		end
		local serverLabel = tent:FindFirstChild(Names.tentLabel)
		if serverLabel and serverLabel:IsA("BillboardGui") then
			serverLabel.Enabled = not own
		end
	end
	tent:GetAttributeChangedSignal(Names.tentOwnerAttribute):Connect(update)
	tent.ChildAdded:Connect(function(child)
		if child.Name == Names.tentLabel then
			update()
		end
	end)
	update()
end

local tents = workspace:WaitForChild(Names.tentsFolder)
tents.ChildAdded:Connect(watchTent)
for _, tent in tents:GetChildren() do
	watchTent(tent)
end

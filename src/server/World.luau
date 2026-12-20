-- 1단계 임시 맵. 모닥불, 개인 텐트, 쉼터, 나무를 코드로 세운다.
-- ServerStorage.Models 안에 같은 이름(Campfire, Tent, Shelter, Tree)의 모델을 넣으면 임시 모델 대신 그 모델을 쓴다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared:WaitForChild("Assets"))
local Config = require(Shared:WaitForChild("Config"))
local Messages = require(Shared:WaitForChild("Messages"))
local Names = require(Shared:WaitForChild("Names"))

local TENT_RING_RADIUS = 18
local SHELTER_RING_RADIUS = 32
local SHELTER_COUNT = 2
-- 쉼터 영역의 크기와 기준점에서의 높이. 이 상자 안에 서 있으면 쉼터 안이다.
local TENT_ZONE_SIZE = Vector3.new(6, 6, 8)
local SHELTER_ZONE_SIZE = Vector3.new(12, 8, 12)
local TREE_RING_RADIUS = 45
local FLARE_SCALE = 1.8
local FLARE_SECONDS = 0.8
-- 모닥불 소리가 줄기 시작하는 거리와 들리지 않게 되는 거리(스터드)
local FIRE_SOUND_NEAR = 8
local FIRE_SOUND_FAR = 70
local FIRE_SOUND_VOLUME = 0.8

local World = {}

local function template(name: string): Model?
	local models = ServerStorage:FindFirstChild("Models")
	local found = models and models:FindFirstChild(name)
	if found and found:IsA("Model") then
		return found:Clone()
	end
	return nil
end

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	return p
end

-- 임시 모델의 기준점. 바닥 중앙에 회전 없이 놓여서 PivotTo가 모델을 기울이지 않는다.
local function addRoot(model: Model): Part
	local root = part({
		Name = "Root",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(0, 0, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = model,
	})
	model.PrimaryPart = root
	return root
end

local function placeholderCampfire(): Model
	local model = Instance.new("Model")
	model.Name = "Campfire"
	addRoot(model)
	part({
		Name = "Base",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 5, 5),
		CFrame = CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(70, 70, 70),
		Parent = model,
	})
	local logs = part({
		Name = "Logs",
		Size = Vector3.new(3, 1, 3),
		CFrame = CFrame.new(0, 1.2, 0) * CFrame.Angles(0, math.rad(45), 0),
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(90, 60, 35),
		Parent = model,
	})
	local fire = Instance.new("Fire")
	fire.Size = 6
	fire.Heat = 9
	fire.Parent = logs
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 160, 80)
	light.Range = 24
	light.Brightness = 2
	light.Parent = logs
	return model
end

local function placeholderTent(): Model
	local model = Instance.new("Model")
	model.Name = "Tent"
	addRoot(model)
	local cloth = Color3.fromRGB(150, 120, 80)
	part({
		Name = "Left",
		Size = Vector3.new(0.4, 6, 7),
		CFrame = CFrame.new(-1.6, 2.4, 0) * CFrame.Angles(0, 0, math.rad(-30)),
		Material = Enum.Material.Fabric,
		Color = cloth,
		Parent = model,
	})
	part({
		Name = "Right",
		Size = Vector3.new(0.4, 6, 7),
		CFrame = CFrame.new(1.6, 2.4, 0) * CFrame.Angles(0, 0, math.rad(30)),
		Material = Enum.Material.Fabric,
		Color = cloth,
		Parent = model,
	})
	return model
end

local function placeholderTree(): Model
	local model = Instance.new("Model")
	model.Name = "Tree"
	addRoot(model)
	part({
		Name = "Trunk",
		Size = Vector3.new(1.6, 10, 1.6),
		CFrame = CFrame.new(0, 5, 0),
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(85, 60, 40),
		Parent = model,
	})
	part({
		Name = "Leaves",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(7, 7, 7),
		CFrame = CFrame.new(0, 11, 0),
		Material = Enum.Material.Grass,
		Color = Color3.fromRGB(45, 80, 45),
		Parent = model,
	})
	return model
end

local function prompt(name: string, action: string, object: string, holdSeconds: number): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = holdSeconds
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.MaxActivationDistance = Config.promptReach
	p.RequiresLineOfSight = false
	return p
end

local function placeholderShelter(): Model
	local model = Instance.new("Model")
	model.Name = "Shelter"
	addRoot(model)
	local wood = Color3.fromRGB(110, 80, 55)
	for _, corner in
		{ Vector3.new(6, 0, 6), Vector3.new(-6, 0, 6), Vector3.new(6, 0, -6), Vector3.new(-6, 0, -6) }
	do
		part({
			Name = "Post",
			Size = Vector3.new(0.8, 9, 0.8),
			CFrame = CFrame.new(corner + Vector3.new(0, 4.5, 0)),
			Material = Enum.Material.Wood,
			Color = wood,
			Parent = model,
		})
	end
	part({
		Name = "Roof",
		Size = Vector3.new(15, 0.8, 15),
		CFrame = CFrame.new(0, 9.4, 0),
		Material = Enum.Material.WoodPlanks,
		Color = wood,
		Parent = model,
	})
	return model
end

-- 쉼터 영역. 모델의 기준점 위에 보이지 않는 상자를 둔다. 서버가 사람이 이 상자 안에 있는지 본다.
-- 갈아 끼운 모델에 이미 쉼터 영역 파트가 있으면 그것을 쓴다.
local function addZone(model: Model, size: Vector3): BasePart
	local authored = model:FindFirstChild(Names.shelterZone, true)
	if authored and authored:IsA("BasePart") then
		return authored
	end
	return part({
		Name = Names.shelterZone,
		Size = size,
		CFrame = model:GetPivot() * CFrame.new(0, size.Y / 2, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = model,
	})
end

local function addLabel(model: Model): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = Names.tentLabel
	gui.Size = UDim2.fromOffset(160, 30)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 7, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 60
	gui.Adornee = model.PrimaryPart
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.5
	label.TextScaled = true
	label.Font = Enum.Font.GothamMedium
	label.Text = Messages.emptyTent
	label.Parent = gui
	gui.Parent = model
	return label
end

export type Options = {
	-- 누군가 나무 근접 버튼을 끝까지 눌렀을 때. 나무를 쓰러뜨릴지는 fellTree로 정한다.
	onChop: (player: Player, tree: Model) -> (),
	-- 누군가 모닥불 근접 버튼을 눌렀을 때
	onFeed: (player: Player) -> (),
}

export type World = {
	setTentOwner: (tent: number, owner: Player?) -> (),
	-- 나무를 쓰러뜨리고 정해진 시간 뒤 다시 자라게 한다. 이미 쓰러진 나무면 false를 돌려준다.
	fellTree: (tree: Model) -> boolean,
	-- 쉼터 이름과 그 쉼터 영역. 개인 텐트는 tent1부터, 별도 쉼터는 shelter1부터다.
	shelterZones: { [string]: BasePart },
	-- 모닥불 불꽃을 잠깐 키운다
	flareFire: () -> (),
}

type SavedPart = { transparency: number, canCollide: boolean }

-- 모델의 파트를 모두 숨기고, 다시 보일 때 쓸 원래 투명도와 충돌 여부를 돌려준다.
local function hide(model: Model): { [BasePart]: SavedPart }
	local saved = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			saved[d] = { transparency = d.Transparency, canCollide = d.CanCollide }
			d.Transparency = 1
			d.CanCollide = false
		end
	end
	return saved
end

local function show(saved: { [BasePart]: SavedPart })
	for hidden, original in saved do
		hidden.Transparency = original.transparency
		hidden.CanCollide = original.canCollide
	end
end

-- 중심을 둘러싼 원 위의 i번째 자리
local function ringPosition(i: number, count: number, radius: number, offset: number): Vector3
	local angle = (i - 1) / count * math.pi * 2 + offset
	return Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius
end

-- 근접 버튼이나 소리를 모델의 기준 파트에 붙인다. 붙일 파트가 없으면 경고한다.
local function attach(model: Model, child: Instance)
	local anchor = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if anchor == nil then
		warn(`{model.Name} 모델에 {child.Name} 붙일 파트가 없어요`)
	end
	child.Parent = anchor
end

-- 모닥불 소리. 모델에 이미 Sound가 있으면 그것을 쓰고, 없으면 Assets의 소리를 붙인다.
-- 파트에 붙은 소리라서 가까이 갈수록 커진다.
local function playFireSound(campfire: Model)
	local authored = campfire:FindFirstChildWhichIsA("Sound", true)
	if authored then
		authored.Looped = true
		authored:Play()
		return
	end
	if Assets.fireSound == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "FireSound"
	sound.SoundId = Assets.fireSound
	sound.Volume = FIRE_SOUND_VOLUME
	sound.Looped = true
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = FIRE_SOUND_NEAR
	sound.RollOffMaxDistance = FIRE_SOUND_FAR
	attach(campfire, sound)
	sound:Play()
end

function World.build(options: Options): World
	local campfire = template("Campfire") or placeholderCampfire()
	campfire:PivotTo(CFrame.new(0, 0, 0))
	campfire.Parent = workspace

	local feedPrompt = prompt(Names.feedPrompt, Messages.feedAction, Messages.campfire, 0)
	attach(campfire, feedPrompt)
	playFireSound(campfire)
	feedPrompt.Triggered:Connect(options.onFeed)

	local fire = campfire:FindFirstChildWhichIsA("Fire", true)
	local light = campfire:FindFirstChildWhichIsA("PointLight", true)
	local fireSize = fire and fire.Size
	local lightBrightness = light and light.Brightness
	local flareInfo = TweenInfo.new(FLARE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	local treesFolder = Instance.new("Folder")
	treesFolder.Name = Names.treesFolder
	treesFolder.Parent = workspace
	local chopPrompts: { [Model]: ProximityPrompt } = {}
	local felled: { [Model]: boolean } = {}
	for i = 1, Config.treeCount do
		local tree = template("Tree") or placeholderTree()
		tree.Name = `Tree{i}`
		tree:PivotTo(CFrame.new(ringPosition(i, Config.treeCount, TREE_RING_RADIUS, 0)))
		local chopPrompt = prompt(Names.chopPrompt, Messages.chopAction, Messages.tree, Config.chopSeconds)
		attach(tree, chopPrompt)
		chopPrompt.Triggered:Connect(function(player)
			if not felled[tree] then
				options.onChop(player, tree)
			end
		end)
		chopPrompts[tree] = chopPrompt
		tree.Parent = treesFolder
	end

	local folder = Instance.new("Folder")
	folder.Name = Names.tentsFolder
	folder.Parent = workspace

	local shelterZones: { [string]: BasePart } = {}
	local labels: { TextLabel } = {}
	local tents: { Model } = {}
	for i = 1, Config.maxMembers do
		local position = ringPosition(i, Config.maxMembers, TENT_RING_RADIUS, math.pi / 4)
		local tent = template("Tent") or placeholderTent()
		tent.Name = `Tent{i}`
		shelterZones[`tent{i}`] = addZone(tent, TENT_ZONE_SIZE)
		tent:PivotTo(CFrame.lookAt(position, Vector3.zero))
		labels[i] = addLabel(tent)
		tent.Parent = folder
		tents[i] = tent
	end

	local sheltersFolder = Instance.new("Folder")
	sheltersFolder.Name = Names.sheltersFolder
	sheltersFolder.Parent = workspace
	for i = 1, SHELTER_COUNT do
		local position = ringPosition(i, SHELTER_COUNT, SHELTER_RING_RADIUS, 0)
		local shelter = template("Shelter") or placeholderShelter()
		shelter.Name = `Shelter{i}`
		shelterZones[`shelter{i}`] = addZone(shelter, SHELTER_ZONE_SIZE)
		shelter:PivotTo(CFrame.lookAt(position, Vector3.zero))
		shelter.Parent = sheltersFolder
	end

	return {
		shelterZones = shelterZones,
		setTentOwner = function(tent: number, owner: Player?)
			local model = tents[tent]
			if model == nil then
				return
			end
			model:SetAttribute(Names.tentOwnerAttribute, if owner then owner.UserId else nil)
			labels[tent].Text = if owner
				then string.format(Messages.tentOf, owner.DisplayName)
				else Messages.emptyTent
		end,
		fellTree = function(tree: Model): boolean
			if felled[tree] then
				return false
			end
			felled[tree] = true
			local chopPrompt = chopPrompts[tree]
			chopPrompt.Enabled = false
			local saved = hide(tree)
			task.delay(Config.treeRegrowSeconds, function()
				show(saved)
				chopPrompt.Enabled = true
				felled[tree] = nil
			end)
			return true
		end,
		-- 곧바로 키운 뒤 원래 크기로 줄인다. 연달아 넣어도 끝은 늘 원래 크기다.
		flareFire = function()
			if fire and fireSize then
				fire.Size = fireSize * FLARE_SCALE
				TweenService:Create(fire, flareInfo, { Size = fireSize }):Play()
			end
			if light and lightBrightness then
				light.Brightness = lightBrightness * FLARE_SCALE
				TweenService:Create(light, flareInfo, { Brightness = lightBrightness }):Play()
			end
		end,
	}
end

return World

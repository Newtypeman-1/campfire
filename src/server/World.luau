-- 1단계 임시 맵. 모닥불과 개인 텐트를 코드로 세운다.
-- ServerStorage.Models 안에 같은 이름(Campfire, Tent)의 모델을 넣으면 임시 모델 대신 그 모델을 쓴다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Names = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Names"))

local TENT_RING_RADIUS = 18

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
	label.Text = "빈 텐트"
	label.Parent = gui
	gui.Parent = model
	return label
end

export type World = {
	setTentOwner: (tent: number, owner: Player?) -> (),
}

function World.build(tentCount: number): World
	local campfire = template("Campfire") or placeholderCampfire()
	campfire:PivotTo(CFrame.new(0, 0, 0))
	campfire.Parent = workspace

	local folder = Instance.new("Folder")
	folder.Name = Names.tentsFolder
	folder.Parent = workspace

	local labels: { TextLabel } = {}
	local tents: { Model } = {}
	for i = 1, tentCount do
		local angle = (i - 1) / tentCount * math.pi * 2 + math.pi / 4
		local position = Vector3.new(math.cos(angle), 0, math.sin(angle)) * TENT_RING_RADIUS
		local tent = template("Tent") or placeholderTent()
		tent.Name = `Tent{i}`
		tent:PivotTo(CFrame.lookAt(position, Vector3.zero))
		labels[i] = addLabel(tent)
		tent.Parent = folder
		tents[i] = tent
	end

	return {
		setTentOwner = function(tent: number, owner: Player?)
			local model = tents[tent]
			if model == nil then
				return
			end
			model:SetAttribute(Names.tentOwnerAttribute, if owner then owner.UserId else nil)
			labels[tent].Text = if owner then `{owner.DisplayName}의 텐트` else "빈 텐트"
		end,
	}
end

return World

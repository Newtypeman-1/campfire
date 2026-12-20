-- 비 내리는 여름산의 분위기. 가는 비, 빗소리, 도입 문구를 이 클라이언트에서만 만든다.
-- 안개와 빛은 Lighting과 Atmosphere 설정(default.project.json)이 맡는다.
-- 장마 동안에는 서버가 정한 workspace 속성(Names.weatherAttribute)을 보고 비, 바람, 소리, 안개를 거세게 한다.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared:WaitForChild("Assets"))
local Messages = require(Shared:WaitForChild("Messages"))
local Names = require(Shared:WaitForChild("Names"))

-- 빗줄기는 카메라 위에 띄운 넓은 판에서 떨어진다. 판이 카메라를 따라다녀서 넓은 맵을 덮지 않아도 된다.
local RAIN_AREA = 90
local RAIN_HEIGHT = 35
-- 그래픽 품질이 가장 높을 때의 초당 빗줄기 수. 품질을 낮추면 줄어든다.
local RAIN_RATE_MAX = 600
local RAIN_RATE_MIN_SHARE = 0.25
local RAIN_SPEED = 70
local RAIN_VOLUME = 0.5

-- 장마 때 평상시보다 몇 배로 거세지는지
local STORM_RAIN_RATE = 3
local STORM_RAIN_SPEED = 1.3
local STORM_RAIN_VOLUME = 2
local STORM_FOG_DENSITY = 1.5
-- 장마 바람이 빗줄기를 옆으로 미는 힘(스터드/초²)
local STORM_WIND = Vector3.new(40, 0, 15)
local WIND_VOLUME = 0.6
-- 평상시와 장마 사이를 넘어가는 시간(초)
local STORM_BLEND_SECONDS = 4

local INTRO_FADE_SECONDS = 2.5
local INTRO_HOLD_SECONDS = 3

-- 가는 비 ------------------------------------------------------------------

local rainPart = Instance.new("Part")
rainPart.Name = "RainCloud"
rainPart.Anchored = true
rainPart.CanCollide = false
rainPart.CanQuery = false
rainPart.CanTouch = false
rainPart.CastShadow = false
rainPart.Transparency = 1
rainPart.Size = Vector3.new(RAIN_AREA, 1, RAIN_AREA)

local rain = Instance.new("ParticleEmitter")
rain.Name = "Rain"
rain.Texture = Assets.rainTexture
rain.EmissionDirection = Enum.NormalId.Bottom
rain.Shape = Enum.ParticleEmitterShape.Box
rain.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
rain.Speed = NumberRange.new(RAIN_SPEED, RAIN_SPEED * 1.15)
rain.Lifetime = NumberRange.new(RAIN_HEIGHT / RAIN_SPEED * 1.4)
rain.Orientation = Enum.ParticleOrientation.VelocityParallel
rain.Size = NumberSequence.new(0.12)
-- 속도 방향으로 세운 입자를 양수 Squash로 길게 늘여 빗줄기처럼 보이게 한다.
rain.Squash = NumberSequence.new(3)
rain.Transparency = NumberSequence.new(0.4)
rain.Color = ColorSequence.new(Color3.fromRGB(200, 212, 225))
-- 해질녘 빛에 묻히지 않도록 빛의 영향을 줄인다.
rain.LightInfluence = 0.3
rain.Parent = rainPart

-- 카메라가 바뀌어도 새 카메라 밑으로 옮긴다.
local function attachToCamera()
	rainPart.Parent = workspace.CurrentCamera
end
attachToCamera()
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(attachToCamera)

-- 저사양 기기에서 프레임이 떨어지지 않도록 그래픽 품질에 맞춰 빗줄기 수를 줄인다.
local gameSettings = UserSettings():GetService("UserGameSettings")

-- 자동 품질일 때 쓰는 몫. 휴대폰은 대개 자동 품질이라 터치만 되는 기기는 낮게 잡는다.
local AUTO_SHARE_TOUCH = RAIN_RATE_MIN_SHARE
local AUTO_SHARE_DESKTOP = 0.5

local function qualityShare(): number
	local level = gameSettings.SavedQualityLevel.Value
	if level == 0 then
		local touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		return if touchOnly then AUTO_SHARE_TOUCH else AUTO_SHARE_DESKTOP
	end
	return math.max(level / 10, RAIN_RATE_MIN_SHARE)
end

local function isStorm(): boolean
	return workspace:GetAttribute(Names.weatherAttribute) == "monsoon"
end

local function updateRainRate()
	local storm = if isStorm() then STORM_RAIN_RATE else 1
	rain.Rate = math.floor(RAIN_RATE_MAX * qualityShare() * storm)
end
updateRainRate()
gameSettings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(updateRainRate)

RunService:BindToRenderStep("RainFollowCamera", Enum.RenderPriority.Camera.Value + 1, function()
	local camera = workspace.CurrentCamera
	if camera == nil then
		return
	end
	local position = camera.CFrame.Position
	rainPart.CFrame = CFrame.new(position.X, position.Y + RAIN_HEIGHT, position.Z)
end)

-- 빗소리 ------------------------------------------------------------------

-- 소리 ID가 비어 있으면 만들지 않는다.
local function loopSound(name: string, id: string, volume: number): Sound?
	if id == "" then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.Looped = true
	sound.Volume = volume
	sound.Parent = SoundService
	return sound
end

local rainSound = loopSound("RainSound", Assets.rainSound, RAIN_VOLUME)
if rainSound then
	rainSound:Play()
end
local windSound = loopSound("WindSound", Assets.windSound, 0)

-- 장마 ---------------------------------------------------------------------

-- Lighting이 늦게 복제될 수 있어서 잠시 기다린다. 끝내 없으면 안개는 그대로 둔다.
local atmosphere = Lighting:WaitForChild("Atmosphere", 10) :: Atmosphere?
local calmFogDensity = atmosphere and atmosphere.Density
local blend = TweenInfo.new(STORM_BLEND_SECONDS, Enum.EasingStyle.Sine)

local function updateStorm()
	local storm = isStorm()
	updateRainRate()
	local speed = if storm then RAIN_SPEED * STORM_RAIN_SPEED else RAIN_SPEED
	rain.Speed = NumberRange.new(speed, speed * 1.15)
	rain.Acceleration = if storm then STORM_WIND else Vector3.zero
	if rainSound then
		local volume = if storm then RAIN_VOLUME * STORM_RAIN_VOLUME else RAIN_VOLUME
		TweenService:Create(rainSound, blend, { Volume = volume }):Play()
	end
	if windSound then
		if storm and not windSound.IsPlaying then
			windSound:Play()
		end
		local fade = TweenService:Create(windSound, blend, { Volume = if storm then WIND_VOLUME else 0 })
		-- 장마가 끝나 소리가 다 줄면 멈춘다.
		fade.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and not isStorm() then
				windSound:Stop()
			end
		end)
		fade:Play()
	end
	if atmosphere and calmFogDensity then
		local density = if storm then math.min(calmFogDensity * STORM_FOG_DENSITY, 1) else calmFogDensity
		TweenService:Create(atmosphere, blend, { Density = density }):Play()
	end
end
updateStorm()
workspace:GetAttributeChangedSignal(Names.weatherAttribute):Connect(updateStorm)

-- 도입 문구 ----------------------------------------------------------------

local introGui = Instance.new("ScreenGui")
introGui.Name = "Intro"
introGui.ResetOnSpawn = false
introGui.IgnoreGuiInset = true

local intro = Instance.new("TextLabel")
intro.AnchorPoint = Vector2.new(0.5, 0.5)
intro.Position = UDim2.fromScale(0.5, 0.4)
intro.Size = UDim2.new(0.8, 0, 0, 48)
intro.BackgroundTransparency = 1
intro.Font = Enum.Font.GothamMedium
intro.TextSize = 32
intro.TextColor3 = Color3.fromRGB(235, 228, 215)
intro.TextStrokeTransparency = 1
intro.TextTransparency = 1
intro.Text = Messages.intro
intro.Parent = introGui
introGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local fade = TweenInfo.new(INTRO_FADE_SECONDS, Enum.EasingStyle.Sine)
local fadeIn = TweenService:Create(intro, fade, { TextTransparency = 0, TextStrokeTransparency = 0.7 })
fadeIn.Completed:Connect(function()
	task.wait(INTRO_HOLD_SECONDS)
	local fadeOut = TweenService:Create(intro, fade, { TextTransparency = 1, TextStrokeTransparency = 1 })
	fadeOut.Completed:Connect(function()
		introGui:Destroy()
	end)
	fadeOut:Play()
end)
fadeIn:Play()

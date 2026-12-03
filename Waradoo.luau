if not game:IsLoaded() then
	game.Loaded:Wait()
end

local env = getgenv()
if env.MichalychHubLoaded then
	return
end
env.MichalychHubLoaded = true

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer

local okUi, WindUI = pcall(function()
	return loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()
end)
if not okUi or not WindUI then
	env.MichalychHubLoaded = nil
	return
end

local halfPunch = ReplicatedStorage:WaitForChild("HalfPunch")
local remotes = halfPunch:WaitForChild("Remotes")

local config = nil
local controller = nil
pcall(function()
	config = require(halfPunch:WaitForChild("Config"))
end)
pcall(function()
	controller = require(halfPunch:WaitForChild("Controller"))
end)
if config then
	pcall(setreadonly, config, false)
end
if controller then
	pcall(setreadonly, controller, false)
end

local HIT_MULT = 6
local SLAM_MULT = 6
local BOOST = 6
local ARM_BOOST = 3
local LIGHT_BOOST = 8
local FAST_MOVE = 1e6
local FAST_GETUP = 1e4
local TILT_LIMIT = 0.97
local GAIN = 12
local MAX_SPEED = 14
local DRAG_THRESHOLD = 10
local LIGHT_FORCE_G = 80
local LIGHT_MIN_VELOCITY = 120
local LIGHT_RESPONSIVENESS = 200
local LIGHT_LIFT_BOOST = 2

local state = {
	stamina = false,
	knockout = false,
	unbreakable = false,
	antiRagdoll = false,
	noKnockback = false,
	deadly = false,
	grabCooldown = false,
	foreverGrab = false,
	titan = false,
	light = false,
	upgrades = false,
	autoRespawn = false,
	noInertia = false,
	noSlowdown = false,
	getUp = false,
	wallJump = false,
}

local TRACKED = {
	"HP_InfiniteStamina",
	"HP_NoGrabCooldown",
	"HP_NoGrabLimit",
	"Unconscious",
	"Consciousness",
	"ConsciousnessCap",
	"Tonus",
	"UpperTonus",
	"HeadTonus",
	"Tonus_LeftArm",
	"Tonus_RightArm",
	"Tonus_LeftLeg",
	"Tonus_RightLeg",
	"Broken_LeftArm",
	"Broken_RightArm",
}

local ADMIN = {
	"HP_InfiniteStamina",
	"HP_NoGrabCooldown",
	"HP_NoGrabLimit",
}

local TITAN_SCALE = {
	{ "GrabFighterArmG", BOOST },
	{ "GrabLiftStrengthMult", BOOST },
	{ "GrabStrengthMaxMult", BOOST },
	{ "GrabFighterMaxVelocity", BOOST },
	{ "GrabCarryMaxVelocity", BOOST },
	{ "GrabLiftRiseSpeed", 10 },
	{ "GrabFighterLead", 3 },
	{ "SlamWindow", 5 },
	{ "ArmForce", ARM_BOOST },
	{ "ArmMaxVelocity", ARM_BOOST },
}

local LIGHT_SCALE = {
	{ "GrabFighterArmG", LIGHT_BOOST },
	{ "GrabLiftStrengthMult", LIGHT_BOOST },
	{ "GrabStrengthMaxMult", LIGHT_BOOST },
	{ "GrabFighterMaxVelocity", LIGHT_BOOST },
	{ "GrabCarryMaxVelocity", LIGHT_BOOST },
	{ "GrabLiftRiseSpeed", 20 },
	{ "GrabFighterLead", 3 },
}

local UPGRADE_NAMES = { "HP_UpgradeEnergy", "HP_UpgradeSpeed", "HP_UpgradeJump", "HP_UpgradeGrabCooldown" }

local upgradeMult = {
	HP_UpgradeEnergy = 2,
	HP_UpgradeSpeed = 2,
	HP_UpgradeJump = 2,
	HP_UpgradeGrabCooldown = 0.5,
}

local upgradeBase = {}
local upgradeLast = {}
local upgradeNil = {}

local saved = {}
local moveActive = false
local slick = {}

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function setConfig(key, value)
	if not config then
		return
	end
	if saved[key] == nil then
		saved[key] = { value = config[key] }
	end
	config[key] = value
end

local function restoreConfig(key)
	local entry = saved[key]
	if entry and config then
		config[key] = entry.value
		saved[key] = nil
	end
end

local function originalOf(key)
	local entry = saved[key]
	if entry then
		return entry.value
	end
	return config and config[key]
end

local function setNumbers(keys, value)
	if not config then
		return
	end
	for _, key in keys do
		if type(config[key]) == "number" then
			setConfig(key, value)
		end
	end
end

local function scaleConfig(key, factor)
	if not config then
		return
	end
	local base = config[key]
	if type(base) == "number" then
		setConfig(key, base * factor)
	elseif type(base) == "table" then
		local copy = {}
		for k, v in base do
			copy[k] = type(v) == "number" and v * factor or v
		end
		setConfig(key, copy)
	end
end

local function raiseConfig(key, factor, floor)
	if not config then
		return
	end
	local base = config[key]
	if type(base) == "number" then
		setConfig(key, math.max(base * factor, floor))
	end
end

local function overrideFunction(key, make)
	if not config then
		return
	end
	local base = originalOf(key)
	if type(base) == "function" then
		setConfig(key, make(base))
	end
end

local function applyGrabFunctions(boost)
	overrideFunction("grabStrength", function()
		return function()
			return 1
		end
	end)
	overrideFunction("grabOneHandLift", function()
		return function()
			return 1
		end
	end)
	overrideFunction("grabUpgrade", function(original)
		return function(...)
			local ok, result = pcall(original, ...)
			return math.max(ok and tonumber(result) or 1, 1) * boost
		end
	end)
end

local function rebuildConfig()
	if not config then
		return
	end
	local keys = {}
	for key in saved do
		table.insert(keys, key)
	end
	for _, key in keys do
		restoreConfig(key)
	end
	if state.noInertia then
		setNumbers({ "MoveAcceleration", "BrakingDeceleration", "BigBodyMaxAcceleration" }, FAST_MOVE)
		scaleConfig("PelvisMaxForceG", 4)
	end
	if state.noSlowdown then
		scaleConfig("CapsuleMaxDislocation", 8)
		raiseConfig("UprightGain", 3, 45)
		raiseConfig("UprightMaxAngularVelocity", 4, 40)
		scaleConfig("UprightTorque", 3)
		setNumbers({ "MoveLean" }, 0)
	end
	if state.getUp then
		setNumbers({ "GetUpGain", "GetUpInterp" }, FAST_GETUP)
	end
	if state.wallJump then
		if type(config.WallJumpCooldown) == "number" then
			setConfig("WallJumpCooldown", 0)
		end
		if type(config.WallJumpWindow) == "number" then
			setConfig("WallJumpWindow", math.max(config.WallJumpWindow, 1))
		end
	end
	if state.foreverGrab then
		if type(config.GrabBreakDistance) == "number" then
			setConfig("GrabBreakDistance", config.GrabBreakDistance * 25)
		end
		if type(config.GrabBreakTime) == "number" then
			setConfig("GrabBreakTime", config.GrabBreakTime * 25)
		end
		if type(config.GrabFighterMaxTime) == "number" then
			setConfig("GrabFighterMaxTime", math.huge)
		end
	end
	local grabScale = {}
	if state.titan then
		for _, pair in TITAN_SCALE do
			grabScale[pair[1]] = pair[2]
		end
	end
	if state.light then
		for _, pair in LIGHT_SCALE do
			grabScale[pair[1]] = pair[2]
		end
	end
	for key, factor in grabScale do
		scaleConfig(key, factor)
	end
	if state.light then
		applyGrabFunctions(LIGHT_BOOST)
	elseif state.titan then
		applyGrabFunctions(BOOST)
	end
	if state.antiRagdoll then
		setNumbers({ "FallAngle", "FallAngleDown" }, 1e6)
		if type(config.GrabHeldSupport) == "table" then
			setConfig("GrabHeldSupport", { 1, 1 })
		end
		scaleConfig("UprightTorque", 4)
		raiseConfig("UprightGain", 1, 30)
		scaleConfig("UprightMaxAngularVelocity", 3)
	end
end

local function slipOn(model)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and slick[part] == nil then
			slick[part] = part.CustomPhysicalProperties or false
			local props = part.CurrentPhysicalProperties
			part.CustomPhysicalProperties = PhysicalProperties.new(props.Density, 0, props.Elasticity, 100, props.ElasticityWeight)
		end
	end
end

local function slipOff(part, original)
	if part.Parent then
		part.CustomPhysicalProperties = original or nil
	end
	slick[part] = nil
end

local function clearSlick()
	for part, original in slick do
		slipOff(part, original)
	end
end

local function lightStep(self)
	if type(self.grab) ~= "table" or type(self.arm) ~= "table" or type(self.reach) ~= "table" then
		return
	end
	local held = {}
	for _, side in { "Left", "Right" } do
		local info = self.grab[side]
		if info and info.kind == "fighter" and info.model and info.model.Parent then
			held[info.model] = true
			local arm = self.arm[side]
			if arm then
				arm.lift = 1
			end
			local reach = self.reach[side]
			local ap = reach and reach.ap
			if ap then
				ap.MaxForce = math.max(ap.MaxForce, self.mass * workspace.Gravity * LIGHT_FORCE_G)
				ap.MaxVelocity = math.max(ap.MaxVelocity, LIGHT_MIN_VELOCITY)
				ap.Responsiveness = math.max(ap.Responsiveness, LIGHT_RESPONSIVENESS)
			end
			local hand = self.parts[side .. "Hand"]
			local grip = hand and info.tag and hand:FindFirstChild(info.tag)
			local lift = grip and grip:FindFirstChild("Lift")
			local force = lift and lift:GetAttribute("Force")
			if typeof(force) == "Vector3" and not self.airborne and os.clock() >= (self.airborneUntil or 0) then
				lift.Force = force * LIGHT_LIFT_BOOST
			end
			slipOn(info.model)
		end
	end
	for part, original in slick do
		local model = part.Parent and part:FindFirstAncestorOfClass("Model")
		if not model or not held[model] then
			slipOff(part, original)
		end
	end
end

local function extraStep(self)
	if type(self) ~= "table" or moveActive then
		return
	end
	if state.noInertia and type(self.input) == "table" and type(self.parts) == "table" then
		if self.state == "standing" and not self.airborne and (self.hanging or 0) == 0 and self.input.move.Magnitude < 0.05 then
			for _, name in { "LowerTorso", "UpperTorso" } do
				local part = self.parts[name]
				if part then
					local velocity = part.AssemblyLinearVelocity
					part.AssemblyLinearVelocity = Vector3.new(0, velocity.Y, 0)
				end
			end
		end
	end
	if state.light then
		lightStep(self)
	elseif next(slick) ~= nil then
		clearSlick()
	end
end

if controller and type(controller.receiveHit) == "function" then
	local originalReceive = controller.receiveHit
	controller.receiveHit = function(self, part, impulse, getUp, balance, velocity, localPosition)
		if state.noKnockback then
			return
		end
		if state.antiRagdoll then
			return originalReceive(self, part, impulse, 0, 0, velocity, localPosition)
		end
		return originalReceive(self, part, impulse, getUp, balance, velocity, localPosition)
	end
end

if controller and type(controller.step) == "function" then
	local originalStep = controller.step
	controller.step = function(self, ...)
		originalStep(self, ...)
		pcall(extraStep, self)
	end
end

local function applyUpgrade(char, name)
	local value = char:GetAttribute(name)
	if value == nil then
		upgradeBase[name] = 1
		upgradeNil[name] = true
		upgradeLast[name] = nil
	elseif type(value) == "number" then
		if upgradeLast[name] == nil or math.abs(value - upgradeLast[name]) > 0.0001 then
			upgradeBase[name] = value
			upgradeNil[name] = false
		end
	else
		return
	end
	local target = upgradeBase[name] * upgradeMult[name]
	upgradeLast[name] = target
	if value == nil or math.abs(value - target) > 0.0001 then
		char:SetAttribute(name, target)
	end
end

local function upgradesOff()
	local char = player.Character
	if char and char.Parent then
		for _, name in UPGRADE_NAMES do
			if upgradeLast[name] ~= nil then
				if upgradeNil[name] then
					char:SetAttribute(name, nil)
				elseif upgradeBase[name] ~= nil then
					char:SetAttribute(name, upgradeBase[name])
				end
			end
		end
	end
	table.clear(upgradeBase)
	table.clear(upgradeLast)
	table.clear(upgradeNil)
end

local function fireGiveUp()
	local remote = remotes:FindFirstChild("GiveUp")
	if remote then
		remote:FireServer()
	end
end

local function desired(name)
	if name == "HP_InfiniteStamina" then
		return state.stamina and true or nil
	end
	if name == "HP_NoGrabCooldown" or name == "HP_NoGrabLimit" then
		return (state.grabCooldown or state.foreverGrab) and true or nil
	end
	if state.knockout then
		if name == "Unconscious" then
			return false
		end
		if name == "Consciousness" or name == "Tonus" then
			return 100
		end
	end
	if state.antiRagdoll then
		if name == "Consciousness" or name == "ConsciousnessCap" or name == "Tonus" then
			return 100
		end
		if name == "UpperTonus" or name == "HeadTonus" or name:find("^Tonus_") then
			return 1
		end
	end
	if state.unbreakable then
		if name:find("^Broken_") or name == "NeckBroken" then
			return false
		end
		if name:find("^Health_") or name == "HeadHealth" or name == "UpperHealth" or name == "LowerHealth" then
			return 100
		end
		if name == "Tonus" then
			return 100
		end
		if name == "UpperTonus" or name == "HeadTonus" or name:find("^Tonus_") then
			return 1
		end
		if name == "Pain" or name == "DamageTaken" then
			return 0
		end
	end
	if state.foreverGrab then
		if name == "Broken_LeftArm" or name == "Broken_RightArm" then
			return false
		end
		if name == "Tonus" then
			return 100
		end
	end
	return nil
end

local current = nil
local connection = nil
local lastGiveUp = 0

local function enforce(char)
	if not char or not char.Parent then
		return
	end
	for _, name in TRACKED do
		local want = desired(name)
		if want ~= nil and char:GetAttribute(name) ~= want then
			char:SetAttribute(name, want)
		end
	end
	if state.unbreakable then
		for name, value in char:GetAttributes() do
			local want = desired(name)
			if want ~= nil and value ~= want then
				char:SetAttribute(name, want)
			end
		end
	end
	if state.upgrades then
		for _, name in UPGRADE_NAMES do
			applyUpgrade(char, name)
		end
	end
end

local function autoRespawnTick()
	if not state.autoRespawn then
		return
	end
	local char = current
	if not char or not char.Parent then
		return
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local dead = humanoid ~= nil and humanoid.Health <= 0
	local down = char:GetAttribute("HP_Respawning") == true
	if not dead and not down then
		return
	end
	if not dead and state.knockout then
		return
	end
	local now = os.clock()
	if now - lastGiveUp < 0.2 then
		return
	end
	lastGiveUp = now
	fireGiveUp()
end

local function releaseAdmin()
	local char = current
	if not char or not char.Parent then
		return
	end
	for _, name in ADMIN do
		if desired(name) == nil and char:GetAttribute(name) ~= nil then
			char:SetAttribute(name, nil)
		end
	end
end

local function refresh()
	enforce(current)
	releaseAdmin()
end

local function watch(char)
	if connection then
		connection:Disconnect()
	end
	table.clear(upgradeBase)
	table.clear(upgradeLast)
	table.clear(upgradeNil)
	current = char
	enforce(char)
	connection = char.AttributeChanged:Connect(function(name)
		local want = desired(name)
		if want ~= nil and char:GetAttribute(name) ~= want then
			char:SetAttribute(name, want)
		end
		if state.upgrades and upgradeMult[name] then
			applyUpgrade(char, name)
		end
	end)
end

RunService.RenderStepped:Connect(function()
	enforce(current)
end)

local function correct(part)
	local up = part.CFrame.UpVector
	if up.Y >= TILT_LIMIT then
		return
	end
	local axis = up:Cross(Vector3.yAxis)
	if axis.Magnitude < 0.001 then
		axis = part.CFrame.RightVector
	end
	local angle = math.acos(math.clamp(up.Y, -1, 1))
	part.AssemblyAngularVelocity = axis.Unit * math.min(angle * GAIN, MAX_SPEED)
end

RunService.PreSimulation:Connect(function()
	enforce(current)
	if not state.antiRagdoll or moveActive then
		return
	end
	local char = current
	if not char or not char.Parent then
		return
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	for _, name in { "LowerTorso", "UpperTorso" } do
		local part = char:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			correct(part)
		end
	end
end)

RunService.Heartbeat:Connect(function()
	enforce(current)
	autoRespawnTick()
end)

player.CharacterAdded:Connect(watch)

if player.Character then
	watch(player.Character)
end

if hookmetamethod and getnamecallmethod then
	pcall(function()
		local hitRemote = remotes:WaitForChild("Hit", 10)
		local slamRemote = remotes:WaitForChild("SlamHit", 10)
		local bodyHitRemote = remotes:WaitForChild("BodyHit", 10)
		local wrap = newcclosure or function(f)
			return f
		end
		local old
		old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
			if getnamecallmethod() == "FireServer" then
				if state.deadly and self == hitRemote then
					local part, target, velocity = ...
					if typeof(velocity) == "Vector3" then
						return old(self, part, target, velocity * HIT_MULT)
					end
				elseif state.deadly and self == slamRemote then
					local part, impulse, position = ...
					if type(impulse) == "number" then
						return old(self, part, impulse * SLAM_MULT, position)
					end
				elseif state.unbreakable and self == bodyHitRemote then
					return
				end
			end
			return old(self, ...)
		end))
	end)
end

local function legPose(self, side, pitch, knee, roll, torqueMult)
	local hip = self.drives[side .. "Hip"]
	local kneeDrive = self.drives[side .. "Knee"]
	local ankle = self.drives[side .. "Ankle"]
	if hip then
		hip.att.CFrame = hip.base * CFrame.Angles(pitch, 0, roll)
		hip.ao.MaxTorque = hip.torque * torqueMult
	end
	if kneeDrive then
		kneeDrive.att.CFrame = kneeDrive.base * CFrame.Angles(knee, 0, 0)
		kneeDrive.ao.MaxTorque = kneeDrive.torque * torqueMult
	end
	if ankle then
		ankle.att.CFrame = ankle.base
		ankle.ao.MaxTorque = ankle.torque * torqueMult
	end
end

local function leanUpright(self, yaw, pitch)
	local torso = self.parts.LowerTorso
	local target = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local axis, angle = (target * torso.CFrame.Rotation:Inverse()):ToAxisAngle()
	if angle > math.pi then
		angle -= 2 * math.pi
	end
	local gain = config and config.UprightGain or 20
	local limit = config and config.UprightMaxAngularVelocity or 20
	self.upright.AngularVelocity = axis * math.clamp(angle * gain, -limit, limit)
end

local function runSpinKick()
	if moveActive or not controller or type(controller.step) ~= "function" then
		return
	end
	moveActive = true

	local TURNS = 1
	local DURATION = 0.6
	local JUMP_SCALE = 0.9
	local SPIN_DIRECTION = 1
	local KICK_SIDE = "Right"
	local SPREAD = 1.25
	local SPREAD_SIGN = 1
	local KICK_PITCH = 0.6
	local OTHER_PITCH = 0.2
	local HIP_TORQUE = 3
	local RAMP = 0.1
	local LAND_MAX = 1.5
	local LAND_GAIN = 14
	local LAND_SPEED = 16

	local originalStep = controller.step
	local wrapper = nil
	local started = false
	local finished = false
	local snapped = false
	local startTime = 0
	local omega = 2 * math.pi * TURNS / DURATION * SPIN_DIRECTION

	local function finish(self)
		if finished then
			return
		end
		finished = true
		if type(self) == "table" and type(self.bodyParts) == "table" then
			for _, part in self.bodyParts do
				part.AssemblyAngularVelocity = Vector3.zero
			end
		end
		if controller.step == wrapper then
			pcall(function()
				controller.step = originalStep
			end)
		end
		moveActive = false
	end

	local function begin(self)
		local char = self.char
		if self.state ~= "standing" or self.fallen or (self.hanging or 0) > 0 then
			return false
		end
		local cost = config and type(config.KickCost) == "number" and config.KickCost or 0
		if self.stamina < cost then
			return false
		end
		pcall(self._spend, self, cost)
		local jumpVelocity = config and type(config.JumpVelocity) == "number" and config.JumpVelocity or 20
		local upgrade = (tonumber(char:GetAttribute("HP_UpgradeJump")) or 1) * (tonumber(char:GetAttribute("HP_JumpMult")) or 1)
		local lift = Vector3.new(0, jumpVelocity * upgrade * JUMP_SCALE, 0)
		for _, part in self.bodyParts do
			part.AssemblyLinearVelocity = part.AssemblyLinearVelocity + lift
		end
		startTime = os.clock()
		self.kickSide = KICK_SIDE
		self.kickStart = startTime
		self.airborneUntil = startTime + DURATION
		return true
	end

	local function spin(self)
		local total = 0
		local center = Vector3.zero
		local velocity = Vector3.zero
		for _, part in self.bodyParts do
			local mass = part.Mass
			total += mass
			center += part.Position * mass
			velocity += part.AssemblyLinearVelocity * mass
		end
		if total <= 0 then
			return
		end
		center /= total
		velocity /= total
		local angular = Vector3.new(0, omega, 0)
		for _, part in self.bodyParts do
			part.AssemblyLinearVelocity = velocity + angular:Cross(part.Position - center)
			part.AssemblyAngularVelocity = angular
		end
	end

	local function spreadLegs(self, elapsed)
		local blend = math.clamp(elapsed / RAMP, 0, 1)
		local tail = math.clamp((DURATION - elapsed) / RAMP, 0, 1)
		blend = math.min(blend, tail)
		for _, side in { "Left", "Right" } do
			local sign = side == "Left" and -1 or 1
			local pitch = side == KICK_SIDE and KICK_PITCH or OTHER_PITCH
			local hip = self.drives[side .. "Hip"]
			local knee = self.drives[side .. "Knee"]
			local ankle = self.drives[side .. "Ankle"]
			if hip then
				hip.att.CFrame = hip.base * CFrame.Angles(pitch * blend, 0, sign * SPREAD_SIGN * SPREAD * blend)
				hip.ao.MaxTorque = hip.torque * HIP_TORQUE
			end
			if knee then
				knee.att.CFrame = knee.base
				knee.ao.MaxTorque = knee.torque * HIP_TORQUE
			end
			if ankle then
				ankle.att.CFrame = ankle.base
			end
		end
	end

	local function uprightPart(part)
		local up = part.CFrame.UpVector
		if up.Y >= 0.985 then
			part.AssemblyAngularVelocity = Vector3.zero
			return
		end
		local axis = up:Cross(Vector3.yAxis)
		if axis.Magnitude < 0.001 then
			axis = part.CFrame.RightVector
		end
		local angle = math.acos(math.clamp(up.Y, -1, 1))
		part.AssemblyAngularVelocity = axis.Unit * math.min(angle * LAND_GAIN, LAND_SPEED)
	end

	local function snapUpright(self)
		local torso = self.parts.LowerTorso
		if not torso or torso.CFrame.UpVector.Y > 0.9 then
			return
		end
		local look = torso.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude < 0.01 then
			local right = torso.CFrame.RightVector
			flat = Vector3.new(-right.Z, 0, right.X)
		end
		local target = CFrame.lookAt(torso.Position, torso.Position + flat.Unit)
		local delta = target * torso.CFrame:Inverse()
		self.char:PivotTo(delta * self.char:GetPivot())
		for _, part in self.bodyParts do
			part.AssemblyAngularVelocity = Vector3.zero
		end
	end

	local function land(self)
		if not snapped then
			snapped = true
			pcall(snapUpright, self)
		end
		for _, name in { "LowerTorso", "UpperTorso" } do
			local part = self.parts[name]
			if part then
				uprightPart(part)
			end
		end
	end

	wrapper = function(self, ...)
		originalStep(self, ...)
		if finished or type(self) ~= "table" or self.char ~= player.Character then
			return
		end
		if not started then
			started = true
			if not begin(self) then
				finish(self)
				return
			end
		end
		local elapsed = os.clock() - startTime
		if elapsed < DURATION then
			pcall(spin, self)
			pcall(spreadLegs, self, elapsed)
			return
		end
		if self.state == "dead" or elapsed > DURATION + LAND_MAX then
			finish(self)
			return
		end
		pcall(land, self)
		if not self.airborne and elapsed > DURATION + 0.15 then
			finish(self)
		end
	end

	controller.step = wrapper

	task.delay(DURATION + LAND_MAX + 1, function()
		finish(nil)
	end)
end

local function runDropkick()
	if moveActive or not controller or type(controller.step) ~= "function" then
		return
	end
	moveActive = true

	local DASH = 25
	local LIFT_SCALE = 0.9
	local FLIGHT = 0.6
	local TILT_MAX = 1.25
	local TILT_TIME = 0.25
	local LEG_PITCH = 0.3
	local LEG_ROLL = 0.06
	local TORQUE_MULT = 3

	local originalStep = controller.step
	local wrapper = nil
	local started = false
	local finished = false
	local startTime = 0
	local baseYaw = 0
	local rightVector = Vector3.xAxis

	local function finish()
		if finished then
			return
		end
		finished = true
		if controller.step == wrapper then
			pcall(function()
				controller.step = originalStep
			end)
		end
		moveActive = false
	end

	local function rotate(self, omega)
		local total = 0
		local center = Vector3.zero
		local velocity = Vector3.zero
		for _, part in self.bodyParts do
			local mass = part.Mass
			total += mass
			center += part.Position * mass
			velocity += part.AssemblyLinearVelocity * mass
		end
		if total <= 0 then
			return
		end
		center /= total
		velocity /= total
		for _, part in self.bodyParts do
			part.AssemblyLinearVelocity = velocity + omega:Cross(part.Position - center)
			part.AssemblyAngularVelocity = omega
		end
	end

	local function begin(self)
		if self.state ~= "standing" or self.fallen or (self.hanging or 0) > 0 then
			return false
		end
		local cost = config and type(config.KickCost) == "number" and config.KickCost or 0
		if self.stamina < cost then
			return false
		end
		pcall(self._spend, self, cost)
		local char = self.char
		baseYaw = self.yaw
		local frame = CFrame.Angles(0, baseYaw, 0)
		rightVector = frame.RightVector
		local jumpVelocity = config and type(config.JumpVelocity) == "number" and config.JumpVelocity or 20
		local upgrade = (tonumber(char:GetAttribute("HP_UpgradeJump")) or 1) * (tonumber(char:GetAttribute("HP_JumpMult")) or 1)
		local launch = frame.LookVector * DASH + Vector3.new(0, jumpVelocity * upgrade * LIFT_SCALE, 0)
		for _, part in self.bodyParts do
			part.AssemblyLinearVelocity = part.AssemblyLinearVelocity + launch
		end
		startTime = os.clock()
		self.airborneUntil = startTime + FLIGHT
		return true
	end

	wrapper = function(self, ...)
		if finished or type(self) ~= "table" or self.char ~= player.Character or type(self.input) ~= "table" then
			return originalStep(self, ...)
		end
		if not started then
			started = true
			if not begin(self) then
				finish()
				return originalStep(self, ...)
			end
		end
		local elapsed = os.clock() - startTime
		if elapsed >= FLIGHT or self.state == "dead" then
			finish()
			return originalStep(self, ...)
		end
		self.input.move = Vector3.zero
		self.input.yaw = baseYaw
		self.input.jump = false
		self.input.kick = false
		self.airborneUntil = startTime + FLIGHT
		originalStep(self, ...)
		local torso = self.parts.LowerTorso
		local tilt = math.acos(math.clamp(torso.CFrame.UpVector.Y, -1, 1))
		local speed = tilt < TILT_MAX and TILT_MAX / TILT_TIME or 0
		rotate(self, rightVector * speed)
		legPose(self, "Left", LEG_PITCH, -0.05, -LEG_ROLL, TORQUE_MULT)
		legPose(self, "Right", LEG_PITCH, -0.05, LEG_ROLL, TORQUE_MULT)
	end

	controller.step = wrapper

	task.delay(FLIGHT + 1, finish)
end

local function runHeadbutt()
	if moveActive or not controller or type(controller.step) ~= "function" then
		return
	end
	moveActive = true

	local WIND_TIME = 0.18
	local STRIKE_TIME = 0.12
	local HOLD_TIME = 0.1
	local RECOVER_TIME = 0.25
	local WIND_LEAN = 0.45
	local STRIKE_LEAN = 0.7
	local NECK_WIND = 0.5
	local NECK_STRIKE = 0.8
	local HEAD_SPEED = 42
	local LUNGE = 9
	local TORQUE_MULT = 3

	local originalStep = controller.step
	local wrapper = nil
	local started = false
	local finished = false
	local lunged = false
	local startTime = 0
	local baseYaw = 0
	local savedKeys = {}
	local limitSaved = {}
	local t1 = WIND_TIME
	local t2 = t1 + STRIKE_TIME
	local t3 = t2 + HOLD_TIME
	local total = t3 + RECOVER_TIME
	local peakSpeed = (WIND_LEAN + STRIKE_LEAN) / STRIKE_TIME * 1.5

	local function restore()
		if config then
			for key, value in savedKeys do
				config[key] = value
			end
		end
		table.clear(savedKeys)
		for socket, data in limitSaved do
			if socket.Parent then
				socket.UpperAngle = data[1]
				socket.LimitsEnabled = data[2]
			end
		end
		table.clear(limitSaved)
	end

	local function raise(key, factor, floor)
		if not config then
			return
		end
		local value = config[key]
		if type(value) == "number" then
			savedKeys[key] = value
			config[key] = math.max(value * factor, floor)
		end
	end

	local function loosen(self)
		for _, pair in { { "Head", "Neck" }, { "UpperTorso", "Waist" } } do
			local part = self.parts[pair[1]]
			local socket = part and part:FindFirstChild(pair[2] .. "BallSocket")
			if socket and socket:IsA("BallSocketConstraint") then
				limitSaved[socket] = { socket.UpperAngle, socket.LimitsEnabled }
				socket.LimitsEnabled = true
				socket.UpperAngle = 175
			end
		end
	end

	local function finish()
		if finished then
			return
		end
		finished = true
		restore()
		if controller.step == wrapper then
			pcall(function()
				controller.step = originalStep
			end)
		end
		moveActive = false
	end

	local function phase(elapsed)
		if elapsed < t1 then
			local p = smooth(elapsed / t1)
			return WIND_LEAN * p, NECK_WIND * p, false
		elseif elapsed < t2 then
			local p = smooth((elapsed - t1) / STRIKE_TIME)
			return lerp(WIND_LEAN, -STRIKE_LEAN, p), lerp(NECK_WIND, -NECK_STRIKE, p), true
		elseif elapsed < t3 then
			return -STRIKE_LEAN, -NECK_STRIKE, elapsed < t2 + HOLD_TIME * 0.5
		end
		local p = smooth((elapsed - t3) / RECOVER_TIME)
		return lerp(-STRIKE_LEAN, 0, p), lerp(-NECK_STRIKE, 0, p), false
	end

	local function begin(self)
		if self.state ~= "standing" or self.fallen or self.airborne or (self.hanging or 0) > 0 then
			return false
		end
		local cost = config and type(config.KickCost) == "number" and config.KickCost or 0
		if self.stamina < cost then
			return false
		end
		pcall(self._spend, self, cost)
		baseYaw = self.input.yaw
		startTime = os.clock()
		raise("UprightGain", 4, 60)
		raise("UprightMaxAngularVelocity", 6, peakSpeed * 1.5)
		raise("UprightTorque", 4, 0)
		raise("FallAngle", 1, 85)
		raise("FallAngleDown", 1, 85)
		loosen(self)
		return true
	end

	wrapper = function(self, ...)
		if finished or type(self) ~= "table" or self.char ~= player.Character or type(self.input) ~= "table" then
			return originalStep(self, ...)
		end
		if not started then
			started = true
			if not begin(self) then
				finish()
				return originalStep(self, ...)
			end
		end
		local elapsed = os.clock() - startTime
		if elapsed >= total then
			finish()
			return originalStep(self, ...)
		end
		local forward = CFrame.Angles(0, baseYaw, 0).LookVector
		self.input.yaw = baseYaw
		self.input.move = Vector3.zero
		self.input.jump = false
		self.input.kick = false
		originalStep(self, ...)
		if self.state == "dead" then
			finish()
			return
		end
		local lean, neckPitch, striking = phase(elapsed)
		leanUpright(self, baseYaw, lean)
		self.chest.MaxAxesForce = Vector3.zero
		local waist = self.drives.Waist
		if waist then
			waist.att.CFrame = waist.base * CFrame.Angles(lean * 0.6, 0, 0)
			waist.ao.MaxTorque = waist.torque * TORQUE_MULT
		end
		local neck = self.drives.Neck
		if neck then
			neck.att.CFrame = neck.base * CFrame.Angles(neckPitch, 0, 0)
			neck.ao.MaxTorque = neck.torque * TORQUE_MULT
		end
		if elapsed >= t1 and not lunged then
			lunged = true
			for _, part in self.bodyParts do
				part.AssemblyLinearVelocity = part.AssemblyLinearVelocity + forward * LUNGE
			end
		end
		if striking then
			local head = self.parts.Head
			local push = forward * HEAD_SPEED
			head.AssemblyLinearVelocity = push
			self.lastVel.Head = push
		end
	end

	controller.step = wrapper

	task.delay(total + 1, finish)
end

local MOVES = {
	{ name = "Spin Kick", run = runSpinKick },
	{ name = "Dropkick", run = runDropkick },
	{ name = "Headbutt", run = runHeadbutt },
}

local shortcutGui = Instance.new("ScreenGui")
shortcutGui.Name = "MichalychShortcuts"
shortcutGui.ResetOnSpawn = false
shortcutGui.IgnoreGuiInset = true
shortcutGui.DisplayOrder = 999
shortcutGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function()
	shortcutGui.Parent = CoreGui
end)
if not shortcutGui.Parent then
	pcall(function()
		shortcutGui.Parent = (gethui and gethui()) or player:WaitForChild("PlayerGui")
	end)
end

local function createShortcut(name, action, index)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Size = UDim2.fromOffset(104, 42)
	button.Position = UDim2.fromOffset(70, 140 + (index - 1) * 52)
	button.BackgroundColor3 = Color3.new(0, 0, 0)
	button.BackgroundTransparency = 0
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Selectable = false
	button.Text = name
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 15
	button.Visible = false
	button.Parent = shortcutGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Thickness = 1.5
	stroke.Transparency = 0.5
	stroke.Parent = button

	local drag = {
		active = false,
		moved = false,
		input = nil,
		origin = Vector3.zero,
		start = Vector2.zero,
	}

	button.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if drag.active then
			return
		end
		drag.active = true
		drag.moved = false
		drag.origin = input.Position
		drag.start = Vector2.new(button.Position.X.Offset, button.Position.Y.Offset)
		local endConnection = nil
		endConnection = input.Changed:Connect(function()
			if input.UserInputState ~= Enum.UserInputState.End then
				return
			end
			endConnection:Disconnect()
			local wasMoved = drag.moved
			drag.active = false
			drag.moved = false
			if not wasMoved then
				action()
			end
		end)
	end)

	button.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			drag.input = input
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not drag.active or input ~= drag.input then
			return
		end
		local delta = input.Position - drag.origin
		if not drag.moved and Vector2.new(delta.X, delta.Y).Magnitude < DRAG_THRESHOLD then
			return
		end
		drag.moved = true
		local size = shortcutGui.AbsoluteSize
		local x = math.clamp(drag.start.X + delta.X, 0, math.max(size.X - button.AbsoluteSize.X, 0))
		local y = math.clamp(drag.start.Y + delta.Y, 0, math.max(size.Y - button.AbsoluteSize.Y, 0))
		button.Position = UDim2.fromOffset(x, y)
	end)

	return button
end

local function setLocked(element, locked)
	pcall(function()
		if locked then
			element:Lock()
		else
			element:Unlock()
		end
	end)
end

local Window = WindUI:CreateWindow({
	Title = "MichalychHub",
	Icon = "swords",
	Folder = "MichalychHub",
})

local PlayerTab = Window:Tab({
	Title = "Player",
	Icon = "user",
})

local MovementTab = Window:Tab({
	Title = "Movement",
	Icon = "footprints",
})

local CombatTab = Window:Tab({
	Title = "Combat",
	Icon = "swords",
})

local GrabTab = Window:Tab({
	Title = "Grab",
	Icon = "hand",
})

local FunTab = Window:Tab({
	Title = "Fun",
	Icon = "sparkles",
})

local UpgradesTab = Window:Tab({
	Title = "Upgrades",
	Icon = "zap",
})

PlayerTab:Toggle({
	Title = "Infinite Stamina",
	Desc = "Stamina never drains",
	Value = false,
	Callback = function(value)
		state.stamina = value
		refresh()
	end,
})

PlayerTab:Toggle({
	Title = "Anti Knockout",
	Desc = "No unconscious state on your side",
	Value = false,
	Callback = function(value)
		state.knockout = value
		refresh()
	end,
})

PlayerTab:Toggle({
	Title = "Unbreakable Body",
	Desc = "No broken limbs, full limb health",
	Value = false,
	Callback = function(value)
		state.unbreakable = value
		refresh()
	end,
})

PlayerTab:Toggle({
	Title = "Auto Respawn",
	Desc = "Instant respawn on death or KO (KO skipped if Anti Knockout is on)",
	Value = false,
	Callback = function(value)
		state.autoRespawn = value
	end,
})

MovementTab:Toggle({
	Title = "No Inertia",
	Desc = "Stop and start instantly, no sliding",
	Value = false,
	Callback = function(value)
		state.noInertia = value
		rebuildConfig()
	end,
})

MovementTab:Toggle({
	Title = "No Slowdown",
	Desc = "Fast turning, no slowdown on direction change",
	Value = false,
	Callback = function(value)
		state.noSlowdown = value
		rebuildConfig()
	end,
})

MovementTab:Toggle({
	Title = "Instant Get Up",
	Desc = "Stand up right after falling",
	Value = false,
	Callback = function(value)
		state.getUp = value
		rebuildConfig()
	end,
})

MovementTab:Toggle({
	Title = "Anti Ragdoll",
	Desc = "Stay on your feet, no ragdoll from hits",
	Value = false,
	Callback = function(value)
		state.antiRagdoll = value
		rebuildConfig()
		refresh()
	end,
})

MovementTab:Toggle({
	Title = "Infinite Wall Jump",
	Desc = "Jump off walls without a cooldown",
	Value = false,
	Callback = function(value)
		state.wallJump = value
		rebuildConfig()
	end,
})

CombatTab:Toggle({
	Title = "Anti Knockback",
	Desc = "Hits do not push you",
	Value = false,
	Callback = function(value)
		state.noKnockback = value
	end,
})

CombatTab:Toggle({
	Title = "Deadly Punches",
	Desc = "Boosts hit and slam strength",
	Value = false,
	Callback = function(value)
		state.deadly = value
	end,
})

GrabTab:Toggle({
	Title = "No Grab Cooldown",
	Desc = "Grab again right away",
	Value = false,
	Callback = function(value)
		state.grabCooldown = value
		refresh()
	end,
})

GrabTab:Toggle({
	Title = "Forever Grab",
	Desc = "Grab holds much longer and resists breaking",
	Value = false,
	Callback = function(value)
		state.foreverGrab = value
		rebuildConfig()
		refresh()
	end,
})

GrabTab:Toggle({
	Title = "Titan Grab",
	Desc = "Easy lift and powerful throw",
	Value = false,
	Callback = function(value)
		state.titan = value
		rebuildConfig()
	end,
})

GrabTab:Toggle({
	Title = "Light Grab",
	Desc = "Drag and lift players with ease, even one-handed",
	Value = false,
	Callback = function(value)
		state.light = value
		rebuildConfig()
		if not value then
			clearSlick()
		end
	end,
})

for _, move in MOVES do
	FunTab:Button({
		Title = move.name,
		Desc = "Perform the move once",
		Callback = function()
			move.run()
		end,
	})
end

local ShortcutsSection = FunTab:Section({
	Title = "Shortcuts",
	Opened = true,
})

for index, move in MOVES do
	local button = createShortcut(move.name, move.run, index)
	ShortcutsSection:Toggle({
		Title = move.name,
		Desc = "Draggable button on screen",
		Value = false,
		Callback = function(value)
			button.Visible = value
		end,
	})
end

local energySlider = nil
local speedSlider = nil
local jumpSlider = nil
local grabCooldownSlider = nil

UpgradesTab:Toggle({
	Title = "Change Upgrades",
	Desc = "Multiplies your purchased upgrades",
	Value = false,
	Callback = function(value)
		state.upgrades = value
		setLocked(energySlider, not value)
		setLocked(speedSlider, not value)
		setLocked(jumpSlider, not value)
		setLocked(grabCooldownSlider, not value)
		if value then
			enforce(current)
		else
			upgradesOff()
		end
	end,
})

energySlider = UpgradesTab:Slider({
	Title = "Energy Multiplier",
	Desc = "Max stamina",
	Step = 0.1,
	Value = { Min = 1, Max = 10, Default = 2 },
	Locked = true,
	Callback = function(value)
		upgradeMult.HP_UpgradeEnergy = value
		if state.upgrades then
			enforce(current)
		end
	end,
})

speedSlider = UpgradesTab:Slider({
	Title = "Speed Multiplier",
	Desc = "Run speed",
	Step = 0.1,
	Value = { Min = 1, Max = 5, Default = 2 },
	Locked = true,
	Callback = function(value)
		upgradeMult.HP_UpgradeSpeed = value
		if state.upgrades then
			enforce(current)
		end
	end,
})

jumpSlider = UpgradesTab:Slider({
	Title = "Jump Multiplier",
	Desc = "Jump height",
	Step = 0.1,
	Value = { Min = 1, Max = 5, Default = 2 },
	Locked = true,
	Callback = function(value)
		upgradeMult.HP_UpgradeJump = value
		if state.upgrades then
			enforce(current)
		end
	end,
})

grabCooldownSlider = UpgradesTab:Slider({
	Title = "Grab Cooldown Scale",
	Desc = "Lower = shorter grab cooldown",
	Step = 0.05,
	Value = { Min = 0.1, Max = 1, Default = 0.5 },
	Locked = true,
	Callback = function(value)
		upgradeMult.HP_UpgradeGrabCooldown = value
		if state.upgrades then
			enforce(current)
		end
	end,
})

setLocked(energySlider, true)
setLocked(speedSlider, true)
setLocked(jumpSlider, true)
setLocked(grabCooldownSlider, true)

if not game:IsLoaded() then
	game.Loaded:Wait()
end

if game.PlaceId ~= 73547227876007 then
	game:GetService("TeleportService"):Teleport(73547227876007, game:GetService("Players").LocalPlayer)
end

requiredApi = {
	{ "getgenv", getgenv },
	{ "hookmetamethod", hookmetamethod },
	{ "getnamecallmethod", getnamecallmethod },
	{ "newcclosure", newcclosure },
	{ "loadstring", loadstring },
	{ "setreadonly", setreadonly },
	{ "writefile", writefile },
	{ "readfile", readfile },
	{ "isfile", isfile },
	{ "delfile", delfile },
	{ "makefolder", makefolder },
	{ "isfolder", isfolder },
	{ "getcustomasset", getcustomasset },
}

missingApi = {}
for _, item in requiredApi do
	if type(item[2]) ~= "function" then
		table.insert(missingApi, item[1])
	end
end

okHttp, httpGet = pcall(function()
	return game.HttpGet
end)
if not okHttp or type(httpGet) ~= "function" then
	table.insert(missingApi, "game.HttpGet")
end

if #missingApi > 0 then
	print("You're executor is too weak")
	print("Missing: " .. table.concat(missingApi, ", "))
	return
end

env = getgenv()
if env.MichalychHubLoaded then
	return
end
env.MichalychHubLoaded = true

Players = game:GetService("Players")
ReplicatedStorage = game:GetService("ReplicatedStorage")
RunService = game:GetService("RunService")
UserInputService = game:GetService("UserInputService")
CoreGui = game:GetService("CoreGui")
HttpService = game:GetService("HttpService")
CollectionService = game:GetService("CollectionService")

player = Players.LocalPlayer

okUi, WindUI = pcall(function()
	return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
end)
if not okUi or not WindUI then warn("MichalychHub: WindUI failed to load: " .. tostring(WindUI))
	env.MichalychHubLoaded = nil
	return
end

halfPunch = ReplicatedStorage:WaitForChild("HalfPunch")
remotes = halfPunch:WaitForChild("Remotes")

config = nil
controller = nil
weaponsLib = nil
meleeLib = nil
pcall(function()
	config = require(halfPunch:WaitForChild("Config"))
end)
pcall(function()
	controller = require(halfPunch:WaitForChild("Controller"))
end)
pcall(function()
	weaponsLib = require(halfPunch:WaitForChild("Weapons"))
end)
pcall(function()
	meleeLib = require(halfPunch:WaitForChild("MeleeWeapons"))
end)
if config then
	pcall(setreadonly, config, false)
end
if controller then
	pcall(setreadonly, controller, false)
end
if meleeLib then
	pcall(setreadonly, meleeLib, false)
	if type(meleeLib.List) == "table" then
		pcall(setreadonly, meleeLib.List, false)
		for _, data in meleeLib.List do
			if type(data) == "table" then
				pcall(setreadonly, data, false)
			end
		end
	end
end

FAST_MOVE = 1e6
FAST_GETUP = 1e4
TILT_LIMIT = 0.97
GAIN = 12
MAX_SPEED = 14
DRAG_THRESHOLD = 10
KICK_RANGE = 14
CONFIG_FOLDER = "Half Punch Hub"
CONFIG_FILE = CONFIG_FOLDER .. "/Config.json"
CREDITS_USER_ID = 9398837022

state = {
	stamina = false,
	knockout = false,
	unbreakable = false,
	antiRagdoll = false,
	noKnockback = false,
	grabCooldown = false,
	foreverGrab = false,
	upgrades = false,
	autoRespawn = false,
	noInertia = false,
	noSlowdown = false,
	getUp = false,
	wallJump = false,
	kickForce = false,
	killAura = false,
	noWallSlam = false,
	autoGuard = false,
	airControl = false,
	saferGrab = false,
	antiGrab = false,
	grabKill = false,
	actionGrab = false,
	fly = false,
	autoVote = false,
	autoPickup = false,
}

tune = {
	hit = 1,
	slam = 1,
	weaponHit = 1,
	armG = 1,
	liftStrength = 1,
	maxStrength = 1,
	fighterVel = 1,
	carryVel = 1,
	riseSpeed = 1,
	lead = 1,
	slamWindow = 1,
	armForce = 1,
	armVel = 1,
	grabUpgrade = 1,
	grabStrength = 0,
	oneHand = 0,
	handForce = 0,
	handVel = 0,
	handResp = 0,
	liftBoost = 1,
	slip = 0,
	kickForce = 90,
	flySpeed = 45,
}

GRAB_SCALES = {
	{ "GrabFighterArmG", "armG" },
	{ "GrabLiftStrengthMult", "liftStrength" },
	{ "GrabStrengthMaxMult", "maxStrength" },
	{ "GrabFighterMaxVelocity", "fighterVel" },
	{ "GrabCarryMaxVelocity", "carryVel" },
	{ "GrabLiftRiseSpeed", "riseSpeed" },
	{ "GrabFighterLead", "lead" },
	{ "SlamWindow", "slamWindow" },
	{ "ArmForce", "armForce" },
	{ "ArmMaxVelocity", "armVel" },
}

TRACKED = {
	"HP_InfiniteStamina",
	"HP_NoGrabCooldown",
	"HP_NoGrabLimit",
	"HP_Fly",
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

ADMIN = {
	"HP_InfiniteStamina",
	"HP_NoGrabCooldown",
	"HP_NoGrabLimit",
	"HP_Fly",
}

UPGRADE_NAMES = { "HP_UpgradeEnergy", "HP_UpgradeSpeed", "HP_UpgradeJump", "HP_UpgradeGrabCooldown" }

upgradeMult = {
	HP_UpgradeEnergy = 2,
	HP_UpgradeSpeed = 2,
	HP_UpgradeJump = 2,
	HP_UpgradeGrabCooldown = 0.5,
}

upgradeBase = {}
upgradeLast = {}
upgradeNil = {}

saved = {}
moveActive = false
slick = {}
slickBase = {}
slickLevel = {}
kickActive = setmetatable({}, { __mode = "k" })
playerController = nil
jobBusy = false
saferActive = false
grabbedActive = false
armHitting = false
armLast = setmetatable({}, { __mode = "k" })
autoGuarding = setmetatable({}, { __mode = "k" })
airSaved = setmetatable({}, { __mode = "k" })
aura = { range = 10.5, cooldown = 0.13, part = "Head" }
drive = { on = false, yaw = nil }

function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

function lerp(a, b, t)
	return a + (b - a) * t
end

function changed(value, base)
	return math.abs(value - base) > 0.001
end

function setConfig(key, value)
	if not config then
		return
	end
	if saved[key] == nil then
		saved[key] = { value = config[key] }
	end
	config[key] = value
end

function restoreConfig(key)
	local entry = saved[key]
	if entry and config then
		config[key] = entry.value
		saved[key] = nil
	end
end

function originalOf(key)
	local entry = saved[key]
	if entry then
		return entry.value
	end
	return config and config[key]
end

function setNumbers(keys, value)
	if not config then
		return
	end
	for _, key in keys do
		if type(config[key]) == "number" then
			setConfig(key, value)
		end
	end
end

function scaleConfig(key, factor)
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

function raiseConfig(key, factor, floor)
	if not config then
		return
	end
	local base = config[key]
	if type(base) == "number" then
		setConfig(key, math.max(base * factor, floor))
	end
end

function overrideFunction(key, make)
	if not config then
		return
	end
	local base = originalOf(key)
	if type(base) == "function" then
		setConfig(key, make(base))
	end
end

function applyGrabFunctions()
	if changed(tune.grabStrength, 0) then
		overrideFunction("grabStrength", function(original)
			return function(...)
				local ok, result = pcall(original, ...)
				return math.max(ok and tonumber(result) or 0, tune.grabStrength)
			end
		end)
	end
	if changed(tune.oneHand, 0) then
		overrideFunction("grabOneHandLift", function(original)
			return function(...)
				local ok, result = pcall(original, ...)
				return math.max(ok and tonumber(result) or 0, tune.oneHand)
			end
		end)
	end
	if changed(tune.grabUpgrade, 1) then
		overrideFunction("grabUpgrade", function(original)
			return function(...)
				local ok, result = pcall(original, ...)
				return math.max(ok and tonumber(result) or 1, 1) * tune.grabUpgrade
			end
		end)
	end
end

function rebuildConfig()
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
	if state.noInertia and not state.fly then
		setNumbers({ "MoveAcceleration", "BrakingDeceleration", "BigBodyMaxAcceleration" }, FAST_MOVE)
		scaleConfig("PelvisMaxForceG", 4)
	end
	if state.noSlowdown and not state.fly then
		scaleConfig("CapsuleMaxDislocation", 8)
		raiseConfig("UprightGain", 3, 45)
		raiseConfig("UprightMaxAngularVelocity", 4, 40)
		scaleConfig("UprightTorque", 3)
		setNumbers({ "MoveLean" }, 0)
	end
	if state.fly then
		setConfig("FlySpeed", tune.flySpeed)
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
	if state.actionGrab then
		if type(config.GrabBreakDistance) == "number" then
			setConfig("GrabBreakDistance", math.huge)
		end
		if type(config.GrabBreakTime) == "number" then
			setConfig("GrabBreakTime", math.huge)
		end
		if type(config.GrabFighterMaxTime) == "number" then
			setConfig("GrabFighterMaxTime", math.huge)
		end
	end
	for _, pair in GRAB_SCALES do
		local factor = tune[pair[2]]
		if changed(factor, 1) then
			scaleConfig(pair[1], factor)
		end
	end
	applyGrabFunctions()
	if state.noWallSlam then
		setNumbers({ "BodyHitMinImpulse", "BodyHitCooldown" }, 9e9)
	end
	if state.autoGuard then
		setNumbers({ "HighGuardDelay" }, 0)
		setNumbers({ "HighGuardSwingFrom", "HighGuardSwingTo" }, 999)
		scaleConfig("GuardForce", 2)
		scaleConfig("GuardResponsiveness", 2)
		scaleConfig("GuardMaxVelocity", 2)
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

function lightActive()
	return changed(tune.oneHand, 0)
		or changed(tune.handForce, 0)
		or changed(tune.handVel, 0)
		or changed(tune.handResp, 0)
		or changed(tune.liftBoost, 1)
		or changed(tune.slip, 0)
end

function slipOn(model)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			if slick[part] == nil then
				slick[part] = part.CustomPhysicalProperties or false
				slickBase[part] = part.CurrentPhysicalProperties
			end
			if slickLevel[part] ~= tune.slip then
				slickLevel[part] = tune.slip
				local props = slickBase[part]
				part.CustomPhysicalProperties = PhysicalProperties.new(props.Density, props.Friction * (1 - tune.slip), props.Elasticity, 100, props.ElasticityWeight)
			end
		end
	end
end

function slipOff(part, original)
	if part.Parent then
		part.CustomPhysicalProperties = original or nil
	end
	slick[part] = nil
	slickBase[part] = nil
	slickLevel[part] = nil
end

function clearSlick()
	for part, original in slick do
		slipOff(part, original)
	end
end

function lightStep(self)
	if type(self.grab) ~= "table" or type(self.arm) ~= "table" or type(self.reach) ~= "table" then
		return
	end
	local held = {}
	for _, side in { "Left", "Right" } do
		local info = self.grab[side]
		if info and info.kind == "fighter" and info.model and info.model.Parent then
			held[info.model] = true
			local arm = self.arm[side]
			if arm and changed(tune.oneHand, 0) then
				arm.lift = math.max(tonumber(arm.lift) or 0, tune.oneHand)
			end
			local reach = self.reach[side]
			local ap = reach and reach.ap
			if ap then
				if changed(tune.handForce, 0) then
					ap.MaxForce = math.max(ap.MaxForce, self.mass * workspace.Gravity * tune.handForce)
				end
				if changed(tune.handVel, 0) then
					ap.MaxVelocity = math.max(ap.MaxVelocity, tune.handVel)
				end
				if changed(tune.handResp, 0) then
					ap.Responsiveness = math.max(ap.Responsiveness, tune.handResp)
				end
			end
			if changed(tune.liftBoost, 1) then
				local hand = self.parts[side .. "Hand"]
				local grip = hand and info.tag and hand:FindFirstChild(info.tag)
				local lift = grip and grip:FindFirstChild("Lift")
				local force = lift and lift:GetAttribute("Force")
				if typeof(force) == "Vector3" and not self.airborne and os.clock() >= (self.airborneUntil or 0) then
					lift.Force = force * tune.liftBoost
				end
			end
			if changed(tune.slip, 0) then
				slipOn(info.model)
			end
		end
	end
	for part, original in slick do
		local model = part.Parent and part:FindFirstAncestorOfClass("Model")
		if not model or not held[model] or not changed(tune.slip, 0) then
			slipOff(part, original)
		end
	end
end

function extraStep(self)
	if type(self) ~= "table" or moveActive then
		return
	end
	if state.noInertia and not state.fly and type(self.input) == "table" and type(self.parts) == "table" then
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
	if lightActive() then
		lightStep(self)
	elseif next(slick) ~= nil then
		clearSlick()
	end
end

function nearestFighter(self)
	local root = self.parts.LowerTorso
	local best = nil
	local bestDist = KICK_RANGE
	for _, char in CollectionService:GetTagged("HP_Fighter") do
		if char ~= self.char then
			local torso = char:FindFirstChild("UpperTorso")
			local humanoid = char:FindFirstChildOfClass("Humanoid")
			if torso and humanoid and humanoid.Health > 0 then
				local distance = (torso.Position - root.Position).Magnitude
				if distance < bestDist then
					best = torso
					bestDist = distance
				end
			end
		end
	end
	return best
end

function kickStep(self, before)
	if type(self) ~= "table" or type(self.parts) ~= "table" or type(self.lastVel) ~= "table" then
		return
	end
	if self.kickStart ~= before then
		kickActive[self] = self.kickStart
	end
	local started = kickActive[self]
	if not started then
		return
	end
	local elapsed = os.clock() - started
	if elapsed > 0.45 then
		kickActive[self] = nil
		return
	end
	if elapsed < 0.12 then
		return
	end
	local root = self.parts.LowerTorso
	local target = nearestFighter(self)
	local direction
	if target then
		direction = (target.Position - root.Position).Unit
	else
		direction = CFrame.Angles(0, self.yaw, 0).LookVector
	end
	local side = self.kickSide
	for _, name in { side .. "Foot", side .. "LowerLeg" } do
		self.lastVel[name] = direction * tune.kickForce
	end
end

ragdollRig = nil
pcall(function()
	ragdollRig = require(halfPunch:WaitForChild("RagdollRig"))
end)

FIGHTER_TAG = "HP_Fighter"
BODY_PARTS = { "Head", "UpperTorso", "LowerTorso" }
if type(ragdollRig) == "table" then
	if type(ragdollRig.Tag) == "string" then
		FIGHTER_TAG = ragdollRig.Tag
	end
	if type(ragdollRig.BodyParts) == "table" then
		BODY_PARTS = ragdollRig.BodyParts
	end
end

function isWeaponPart(part)
	if typeof(part) ~= "Instance" then
		return false
	end
	if type(ragdollRig) == "table" and type(ragdollRig.weaponRoot) == "function" then
		local ok, root = pcall(ragdollRig.weaponRoot, part)
		if ok and root then
			return true
		end
	end
	return part:GetAttribute("HP_Weapon") ~= nil
end

PRIORITY_PARTS = { "Head", "UpperTorso", "LowerTorso" }
STRIKE_PARTS = { "LeftHand", "RightHand", "LeftLowerArm", "RightLowerArm", "LeftFoot", "RightFoot" }
GUARD_RANGE = 7.5
KILL_COOLDOWN = 0.1
lastSwingSide = "Left"
lastSwingAt = 0

function collectFighters(myChar)
	local list = {}
	local seen = {}
	local function tryAdd(model)
		if not model or seen[model] or model == myChar then
			return
		end
		seen[model] = true
		if not model:GetAttribute("HP_Ready") then
			return
		end
		if model:FindFirstChildOfClass("ForceField") then
			return
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return
		end
		local root = model:FindFirstChild("Head") or model:FindFirstChild("UpperTorso") or model:FindFirstChild("LowerTorso")
		if root then
			table.insert(list, {
				model = model,
				root = root,
				unconscious = model:GetAttribute("Unconscious") == true,
			})
		end
	end
	for _, model in CollectionService:GetTagged(FIGHTER_TAG) do
		tryAdd(model)
	end
	for _, plr in Players:GetPlayers() do
		if plr ~= player and plr.Character then
			tryAdd(plr.Character)
		end
	end
	return list
end

function pickBestHitPart(model, handPos)
	local order = { aura.part }
	for _, name in PRIORITY_PARTS do
		if name ~= aura.part then
			table.insert(order, name)
		end
	end
	for _, name in order do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") and (part.Position - handPos).Magnitude <= 6.8 then
			return part
		end
	end
	local bestPart = nil
	local bestDist = 6.8
	for _, name in BODY_PARTS do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			local distance = (part.Position - handPos).Magnitude
			if distance <= bestDist then
				bestPart = part
				bestDist = distance
			end
		end
	end
	return bestPart
end

function aimToward(ctrl, targetPos)
	local upper = ctrl.parts and ctrl.parts.UpperTorso
	if not upper then
		return
	end
	local frame = CFrame.new(upper.Position) * CFrame.Angles(0, ctrl.yaw or 0, 0)
	local localDir = frame:VectorToObjectSpace(targetPos - upper.Position)
	if localDir.Magnitude < 0.01 then
		return
	end
	local aimRadius = config and config.AimRadius or 90
	local yawScale = config and config.ArmYawScale or 1.25
	local yawDeg = math.deg(math.atan2(localDir.X, -localDir.Z))
	local elevDeg = math.deg(math.asin(math.clamp(localDir.Unit.Y, -1, 1)))
	ctrl.input.aimTarget = Vector2.new(
		math.clamp(yawDeg / yawScale, -aimRadius, aimRadius),
		math.clamp(elevDeg, -aimRadius, aimRadius)
	)
end

function auraHitSpeed()
	local minSpeed = math.max(config and config.MinHitSpeed or 5, 6)
	local maxSpeed = config and config.MaxHitSpeed or 90
	return math.clamp(maxSpeed - 8, minSpeed, maxSpeed)
end

function getHands(ctrl)
	local hands = {}
	local right = ctrl.parts.RightHand
	local left = ctrl.parts.LeftHand
	if right and not (type(ctrl.grab) == "table" and ctrl.grab.Right) then
		table.insert(hands, right)
	end
	if left and not (type(ctrl.grab) == "table" and ctrl.grab.Left) then
		table.insert(hands, left)
	end
	return hands
end

function strikeModel(ctrl, model, hands, now, cooldown, hitSpeed)
	if type(ctrl.cooldowns) ~= "table" then
		return
	end
	local climbing = type(ctrl.climbing) == "table" and ctrl.climbing[model] or 0
	if climbing > now then
		return
	end
	local cdTable = ctrl.cooldowns[model]
	if not cdTable then
		cdTable = {}
		ctrl.cooldowns[model] = cdTable
	end
	for _, striker in hands do
		local last = cdTable[striker.Name]
		if not last or now - last >= cooldown then
			local hitPart = pickBestHitPart(model, striker.Position)
			if hitPart then
				local delta = hitPart.Position - striker.Position
				local direction = delta.Magnitude > 0.01 and delta.Unit or ctrl.parts.UpperTorso.CFrame.LookVector
				cdTable[striker.Name] = now
				pcall(ctrl.opts.onHit, {
					part = striker,
					target = hitPart,
					character = model,
					velocity = direction * hitSpeed,
				})
				break
			end
		end
	end
end

RunService.Heartbeat:Connect(function()
	if not state.killAura or jobBusy or moveActive or saferActive or grabbedActive then
		return
	end
	local myChar = player.Character
	local ctrl = playerController
	if not myChar or type(ctrl) ~= "table" or ctrl.destroyed or ctrl.char ~= myChar or ctrl.state == "dead" or ctrl.driving then
		return
	end
	if type(ctrl.opts) ~= "table" or type(ctrl.opts.onHit) ~= "function" or type(ctrl.parts) ~= "table" or type(ctrl.input) ~= "table" then
		return
	end
	if myChar:GetAttribute("Unconscious") == true then
		return
	end
	local myTorso = ctrl.parts.UpperTorso
	if not myTorso or not (ctrl.parts.LeftHand or ctrl.parts.RightHand) then
		return
	end
	local now = os.clock()
	local hitSpeed = auraHitSpeed()
	local fighters = collectFighters(myChar)
	local nearestEnemy = nil
	local nearestDist = aura.range
	for _, entry in fighters do
		local distance = (entry.root.Position - myTorso.Position).Magnitude
		if distance <= aura.range then
			local score = distance + (entry.unconscious and 3 or 0)
			if not nearestEnemy or score < nearestDist then
				nearestEnemy = entry.root
				nearestDist = score
			end
		end
	end
	local manualGuard = ctrl.input.guardLeft or ctrl.input.guardRight
	if nearestEnemy and not manualGuard then
		aimToward(ctrl, nearestEnemy.Position)
		if now - lastSwingAt >= aura.cooldown and type(ctrl.grab) == "table" then
			local nextSide = lastSwingSide == "Left" and "Right" or "Left"
			local fallbackSide = nextSide == "Left" and "Right" or "Left"
			local chosen = nil
			if not ctrl.grab[nextSide] then
				chosen = nextSide
			elseif not ctrl.grab[fallbackSide] then
				chosen = fallbackSide
			end
			if chosen then
				ctrl.input["thrust" .. chosen] = true
				lastSwingSide = chosen
				lastSwingAt = now
			end
		end
	elseif not manualGuard and ctrl.input.aimTarget ~= nil then
		ctrl.input.aimTarget = nil
	end
	local hands = getHands(ctrl)
	if #hands == 0 then
		return
	end
	for _, entry in fighters do
		if (entry.root.Position - myTorso.Position).Magnitude <= aura.range + 2 then
			strikeModel(ctrl, entry.model, hands, now, aura.cooldown, hitSpeed)
		end
	end
end)

ARM_PARTS = {
	Left = { "LeftHand", "LeftLowerArm", "LeftUpperArm" },
	Right = { "RightHand", "RightLowerArm", "RightUpperArm" },
}
ARM_HIT_SPEED = 45
ARM_COOLDOWN = 0.15
GRAB_NEAR = 8

function touchesChar(root, myChar)
	local function check(obj)
		for _, prop in { "Attachment0", "Attachment1", "Part0", "Part1" } do
			local ok, value = pcall(function()
				return obj[prop]
			end)
			if ok and typeof(value) == "Instance" and value:IsDescendantOf(myChar) then
				return true
			end
		end
		return false
	end
	if check(root) then
		return true
	end
	for _, obj in root:GetDescendants() do
		if check(obj) then
			return true
		end
	end
	return false
end

function isWeaponThing(obj)
	while obj and obj ~= workspace do
		if obj:GetAttribute("HP_Weapon") ~= nil then
			return true
		end
		if weaponsLib and type(weaponsLib.Tag) == "string" and CollectionService:HasTag(obj, weaponsLib.Tag) then
			return true
		end
		obj = obj.Parent
	end
	return false
end

function refersWeapon(root)
	local list = root:GetDescendants()
	table.insert(list, root)
	for _, obj in list do
		for _, prop in { "Attachment0", "Attachment1", "Part0", "Part1", "Value" } do
			local ok, value = pcall(function()
				return obj[prop]
			end)
			if ok and typeof(value) == "Instance" and isWeaponThing(value) then
				return true
			end
		end
	end
	return false
end

function gripSides(model, myChar, myTorso)
	local sides = {}
	for _, side in { "Left", "Right" } do
		local hand = model:FindFirstChild(side .. "Hand")
		if hand then
			for _, child in hand:GetChildren() do
				if child:FindFirstChild("Lift") then
					if touchesChar(child, myChar) or ((hand.Position - myTorso.Position).Magnitude <= GRAB_NEAR and not refersWeapon(child)) then
						sides[side] = true
						break
					end
				end
			end
		end
	end
	return sides
end

function strikeArm(ctrl, model, side, hands, now, speed)
	local record = armLast[model]
	if not record then
		record = {}
		armLast[model] = record
	end
	if record[side] and now - record[side] < ARM_COOLDOWN then
		return
	end
	for _, striker in hands do
		for _, name in ARM_PARTS[side] do
			local part = model:FindFirstChild(name)
			if part and part:IsA("BasePart") and (part.Position - striker.Position).Magnitude <= 6.8 then
				local delta = part.Position - striker.Position
				local direction = delta.Magnitude > 0.01 and delta.Unit or ctrl.parts.UpperTorso.CFrame.LookVector
				record[side] = now
				armHitting = true
				pcall(ctrl.opts.onHit, {
					part = striker,
					target = part,
					character = model,
					velocity = direction * speed,
				})
				armHitting = false
				return
			end
		end
	end
end

RunService.Heartbeat:Connect(function()
	grabbedActive = false
	if not state.antiGrab or moveActive then
		return
	end
	local myChar = player.Character
	local ctrl = playerController
	if not myChar or type(ctrl) ~= "table" or ctrl.destroyed or ctrl.char ~= myChar or ctrl.state == "dead" or ctrl.driving then
		return
	end
	if type(ctrl.opts) ~= "table" or type(ctrl.opts.onHit) ~= "function" or type(ctrl.parts) ~= "table" then
		return
	end
	local myTorso = ctrl.parts.UpperTorso
	if not myTorso then
		return
	end
	local now = os.clock()
	local minSpeed = config and config.MinHitSpeed or 5
	local maxSpeed = config and config.MaxHitSpeed or 90
	local speed = math.clamp(ARM_HIT_SPEED, minSpeed, maxSpeed)
	local hands = getHands(ctrl)
	for _, entry in collectFighters(myChar) do
		local sides = gripSides(entry.model, myChar, myTorso)
		for side in sides do
			grabbedActive = true
			if entry.model:GetAttribute("Broken_" .. side .. "Arm") ~= true and #hands > 0 then
				strikeArm(ctrl, entry.model, side, hands, now, speed)
			end
		end
	end
end)

function hasIncomingStrike(myChar, myHead)
	local seen = {}
	local function check(model)
		if not model or seen[model] or model == myChar then
			return false
		end
		seen[model] = true
		if not model:GetAttribute("HP_Ready") or model:GetAttribute("Unconscious") == true then
			return false
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return false
		end
		local torso = model:FindFirstChild("UpperTorso")
		if not torso or (torso.Position - myHead.Position).Magnitude > GUARD_RANGE + 3 then
			return false
		end
		for _, name in STRIKE_PARTS do
			local limb = model:FindFirstChild(name)
			if limb and limb:IsA("BasePart") then
				local toHead = myHead.Position - limb.Position
				local distance = toHead.Magnitude
				local velocity = limb.AssemblyLinearVelocity
				if distance <= GUARD_RANGE and distance > 0.01 and velocity.Magnitude >= 8 and velocity:Dot(toHead.Unit) > 4 then
					return true
				end
			end
		end
		return false
	end
	for _, model in CollectionService:GetTagged(FIGHTER_TAG) do
		if check(model) then
			return true
		end
	end
	for _, plr in Players:GetPlayers() do
		if plr ~= player and plr.Character and check(plr.Character) then
			return true
		end
	end
	return false
end

function guardStep(self)
	if type(self) ~= "table" or self.char ~= player.Character or type(self.input) ~= "table" then
		return
	end
	if not state.autoGuard then
		if autoGuarding[self] then
			self.input.guardLeft = false
			self.input.guardRight = false
			autoGuarding[self] = nil
		end
		return
	end
	if self.destroyed or self.state == "dead" or self.driving or self.char:GetAttribute("Unconscious") == true then
		return
	end
	local head = type(self.parts) == "table" and self.parts.Head
	local grabbing = type(self.grab) == "table" and (self.grab.Left or self.grab.Right)
	if head and not grabbing and hasIncomingStrike(self.char, head) then
		self.input.guardLeft = true
		self.input.guardRight = true
		self.highGuard = 1
		self.guardStrike = 0
		autoGuarding[self] = true
	elseif autoGuarding[self] then
		self.input.guardLeft = false
		self.input.guardRight = false
		autoGuarding[self] = nil
	end
end

function airStep(self)
	if type(self) ~= "table" or self.char ~= player.Character or type(self.opts) ~= "table" then
		return
	end
	local opts = self.opts
	if state.airControl then
		if airSaved[opts] == nil then
			airSaved[opts] = { value = opts.airControl }
		end
		if opts.airControl ~= true then
			if table.isfrozen(opts) then
				pcall(setreadonly, opts, false)
			end
			opts.airControl = true
		end
	else
		local entry = airSaved[opts]
		if entry then
			airSaved[opts] = nil
			opts.airControl = entry.value
		end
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

if controller and type(controller._detectBodyHits) == "function" then
	local originalDetect = controller._detectBodyHits
	controller._detectBodyHits = function(self, ...)
		if state.noWallSlam and type(self) == "table" and self.char == player.Character then
			return
		end
		return originalDetect(self, ...)
	end
end

if controller and type(controller.step) == "function" then
	local originalStep = controller.step
	controller.step = function(self, ...)
		if type(self) == "table" and self.char == player.Character then
			playerController = self
			local grab = type(self.grab) == "table" and self.grab
			saferActive = state.saferGrab and grab and (grab.Left or grab.Right) and true or false
			if drive.on and jobBusy and type(self.input) == "table" then
				if drive.yaw then
					self.input.yaw = drive.yaw
				end
				self.input.grabLeft = true
				self.input.grabRight = true
				self.input.guardLeft = false
				self.input.guardRight = false
				self.input.noFighterGrab = false
			end
		end
		if not moveActive then
			pcall(airStep, self)
			pcall(guardStep, self)
		end
		local before = type(self) == "table" and self.kickStart or nil
		originalStep(self, ...)
		if state.kickForce and not moveActive then
			pcall(kickStep, self, before)
		end
		pcall(extraStep, self)
	end
end

function applyUpgrade(char, name)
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

function upgradesOff()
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

function fireGiveUp()
	local remote = remotes:FindFirstChild("GiveUp")
	if remote then
		remote:FireServer()
	end
end

function desired(name)
	if name == "HP_InfiniteStamina" then
		return state.stamina and true or nil
	end
	if name == "HP_NoGrabCooldown" or name == "HP_NoGrabLimit" then
		return (state.grabCooldown or state.foreverGrab or jobBusy) and true or nil
	end
	if name == "HP_Fly" then
		return state.fly and true or nil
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

current = nil
connection = nil
lastGiveUp = 0

function enforce(char)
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

function autoRespawnTick()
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

function releaseAdmin()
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

function refresh()
	enforce(current)
	releaseAdmin()
end

function watch(char)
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

function correct(part)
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
				if self == hitRemote then
					local part, target, velocity, info = ...
					if typeof(velocity) == "Vector3" then
						local scale = (saferActive or armHitting) and 1 or tune.hit
						if not saferActive and changed(tune.weaponHit, 1) and isWeaponPart(part) then
							scale = scale * tune.weaponHit
						end
						if changed(scale, 1) then
							return old(self, part, target, velocity * scale, info)
						end
					end
				elseif self == slamRemote then
					local slamScale = saferActive and 1 or tune.slam
					if changed(slamScale, 1) then
						local part, impulse, position = ...
						if type(impulse) == "number" then
							return old(self, part, impulse * slamScale, position)
						end
					end
				elseif state.unbreakable and self == bodyHitRemote then
					return
				end
			end
			return old(self, ...)
		end))
	end)
end

suspended = nil

function suspendMoveStates()
	if suspended then
		return
	end
	suspended = {
		antiRagdoll = state.antiRagdoll,
		noSlowdown = state.noSlowdown,
	}
	if suspended.antiRagdoll or suspended.noSlowdown then
		state.antiRagdoll = false
		state.noSlowdown = false
		rebuildConfig()
		refresh()
	end
end

function resumeMoveStates()
	local previous = suspended
	if not previous then
		return
	end
	suspended = nil
	if previous.antiRagdoll or previous.noSlowdown then
		state.antiRagdoll = previous.antiRagdoll
		state.noSlowdown = previous.noSlowdown
		rebuildConfig()
		refresh()
	end
end

function legPose(self, side, pitch, knee, roll, torqueMult)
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

function leanUpright(self, yaw, pitch)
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

function runSpinKick()
	if moveActive or not controller or type(controller.step) ~= "function" then
		return
	end
	moveActive = true
	suspendMoveStates()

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
		resumeMoveStates()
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

function runDropkick()
	if moveActive or not controller or type(controller.step) ~= "function" then
		return
	end
	moveActive = true
	suspendMoveStates()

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
		resumeMoveStates()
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

function runHeadbutt()
	if moveActive or not controller or type(controller.step) ~= "function" then
		return
	end
	moveActive = true
	suspendMoveStates()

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
		resumeMoveStates()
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

MOVES = {
	{ name = "Spin Kick", run = runSpinKick },
	{ name = "Dropkick", run = runDropkick },
	{ name = "Headbutt", run = runHeadbutt },
}

shortcutGui = Instance.new("ScreenGui")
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

function createShortcut(name, action, index)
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
	button.TextSize = 18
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

function setLocked(element, locked)
	pcall(function()
		if locked then
			element:Unlock()
		else
			element:Unlock()
		end
	end)
end

controls = {}
controlOrder = {}
loading = false

flyButton = nil
flySlider = nil

function updateFlyButton()
	if flyButton then
		flyButton.Text = state.fly and "Fly: ON" or "Fly: OFF"
	end
end

function setFly(value)
	local entry = controls.fly
	if not entry or entry.value == value then
		return
	end
	loading = true
	pcall(function()
		entry.element:Set(value)
	end)
	loading = false
	entry.value = value
	pcall(entry.apply, value)
end

function addToggle(container, id, title, desc, apply)
	local entry = { kind = "toggle", type = "boolean", value = false, apply = apply }
	entry.element = container:Toggle({
		Title = title,
		Desc = desc,
		Value = false,
		Callback = function(value)
			entry.value = value
			if not loading then
				apply(value)
			end
		end,
	})
	controls[id] = entry
	table.insert(controlOrder, id)
	return entry.element
end

function addSlider(container, id, props, apply)
	local entry = { kind = "slider", type = "number", value = props.Default, apply = apply }
	entry.element = container:Slider({
		Title = props.Title,
		Desc = props.Desc,
		Step = props.Step,
		Value = { Min = props.Min, Max = props.Max, Default = props.Default },
		Locked = false,
		Callback = function(value)
			entry.value = value
			if not loading then
				apply(value)
			end
		end,
	})
	controls[id] = entry
	table.insert(controlOrder, id)
	return entry.element
end

function addDropdown(container, id, props, apply)
	local entry = { kind = "dropdown", type = "string", value = props.Default, apply = apply }
	entry.element = container:Dropdown({
		Title = props.Title,
		Desc = props.Desc,
		Values = props.Values,
		Value = props.Default,
		Locked = false,
		Callback = function(selected)
			local name = type(selected) == "table" and selected.Title or selected
			if type(name) ~= "string" then
				return
			end
			entry.value = name
			if not loading then
				apply(name)
			end
		end,
	})
	controls[id] = entry
	table.insert(controlOrder, id)
	return entry.element
end

function addTune(tab, title, desc, key, min, max, step, onChange)
	return addSlider(tab, "tune_" .. key, {
		Title = title,
		Desc = desc,
		Step = step,
		Min = min,
		Max = max,
		Default = min,
	}, function(value)
		tune[key] = value
		if onChange then
			onChange()
		end
	end)
end

function addTuneToggle(tab, title, desc, key, onChange)
	return addToggle(tab, "tune_" .. key, title, desc, function(value)
		tune[key] = value and 1 or 0
		if onChange then
			onChange()
		end
	end)
end

Window = WindUI:CreateWindow({
	Title = "MichalychHub",
	Icon = "swords",
	Folder = "MichalychHub",
})

PlayerTab = Window:Tab({
	Title = "Player",
	Icon = "user",
})

PlayersTab = Window:Tab({
	Title = "Players",
	Icon = "crosshair",
})

MovementTab = Window:Tab({
	Title = "Movement",
	Icon = "footprints",
})

CombatTab = Window:Tab({
	Title = "Combat",
	Icon = "swords",
})

GrabTab = Window:Tab({
	Title = "Grab",
	Icon = "hand",
})

FunTab = Window:Tab({
	Title = "Fun",
	Icon = "sparkles",
})

GameTab = Window:Tab({
	Title = "Game",
	Icon = "map",
})

ShortcutsTab = Window:Tab({
	Title = "Shortcuts",
	Icon = "mouse-pointer-click",
})

UpgradesTab = Window:Tab({
	Title = "Upgrades",
	Icon = "zap",
})

pcall(function()
	Window:Divider()
end)

ThemesTab = Window:Tab({
	Title = "Themes",
	Icon = "palette",
})

CreditsTab = Window:Tab({
	Title = "Credits",
	Icon = "users",
})

ConfigTab = Window:Tab({
	Title = "Config",
	Icon = "settings",
})

addToggle(PlayerTab, "stamina", "Infinite Stamina", "Stamina never drains", function(value)
	state.stamina = value
	refresh()
end)

addToggle(PlayerTab, "knockout", "Anti Knockout", "No unconscious state on your side", function(value)
	state.knockout = value
	refresh()
end)

addToggle(PlayerTab, "unbreakable", "Unbreakable Body", "No broken limbs, full limb health", function(value)
	state.unbreakable = value
	refresh()
end)

addToggle(PlayerTab, "autoRespawn", "Auto Respawn", "Instant respawn on death or KO (KO skipped if Anti Knockout is on)", function(value)
	state.autoRespawn = value
end)

addToggle(PlayerTab, "noWallSlam", "No Wall Slam", "Wall and object collisions do not hurt you", function(value)
	state.noWallSlam = value
	rebuildConfig()
end)

addToggle(PlayerTab, "saferGrab", "Safer Grab", "While grabbing, Kill Aura turns off and Hit and Slam Strength drop to minimum, then return when you let go", function(value)
	state.saferGrab = value
	if not value then
		saferActive = false
	end
end)

player.CharacterAdded:Connect(function()
	saferActive = false
end)

addToggle(PlayerTab, "autoGuard", "Auto High Guard Block", "Blocks incoming strikes with a high guard automatically", function(value)
	state.autoGuard = value
	rebuildConfig()
end)

addToggle(PlayerTab, "fly", "Fly", "Built-in fly, turns off No Slowdown and Faster Turning while active", function(value)
	state.fly = value
	setLocked(flySlider, not value)
	rebuildConfig()
	refresh()
	updateFlyButton()
end)

flySlider = addSlider(PlayerTab, "fly_speed", {
	Title = "Fly Speed",
	Desc = "Speed while flying",
	Step = 1,
	Min = 10,
	Max = 300,
	Default = 45,
	Locked = false,
}, function(value)
	tune.flySpeed = value
	if state.fly then
		rebuildConfig()
	end
end)

setLocked(flySlider, true)

addToggle(MovementTab, "noInertia", "No Slowdown", "Stop and start instantly, no sliding", function(value)
	state.noInertia = value
	rebuildConfig()
end)

addToggle(MovementTab, "noSlowdown", "Faster Turning", "Fast turning, no slowdown on direction change", function(value)
	if suspended then
		suspended.noSlowdown = value
	else
		state.noSlowdown = value
	end
	rebuildConfig()
end)

addToggle(MovementTab, "getUp", "Instant Get Up", "Stand up right after falling", function(value)
	state.getUp = value
	rebuildConfig()
end)

addToggle(MovementTab, "antiRagdoll", "Anti Ragdoll", "Stay on your feet, no ragdoll from hits", function(value)
	if suspended then
		suspended.antiRagdoll = value
	else
		state.antiRagdoll = value
	end
	rebuildConfig()
	refresh()
end)

addToggle(MovementTab, "wallJump", "Infinite Wall Jump", "Jump off walls without a cooldown", function(value)
	state.wallJump = value
	rebuildConfig()
end)

addToggle(MovementTab, "airControl", "Air Control", "Full directional control while airborne", function(value)
	state.airControl = value
end)

addToggle(CombatTab, "noKnockback", "Anti Knockback", "Hits do not push you", function(value)
	state.noKnockback = value
end)

addTune(CombatTab, "Hit Strength", "Punch strength multiplier, minimum is default", "hit", 1, 300, 0.5)
addTune(CombatTab, "Slam Strength", "Slam strength multiplier, minimum is default", "slam", 1, 300, 0.5)

kickForceSlider = nil

addToggle(CombatTab, "kickForce", "Kick Force", "Unlocks the Force slider and boosts your kick", function(value)
	state.kickForce = value
	setLocked(kickForceSlider, not value)
	if not value then
		table.clear(kickActive)
	end
end)

kickForceSlider = addSlider(CombatTab, "kick_force", {
	Title = "Force",
	Desc = "Kick power, 90 is the base boost",
	Step = 5,
	Min = 10,
	Max = 300,
	Default = 90,
	Locked = false,
}, function(value)
	tune.kickForce = value
end)

setLocked(kickForceSlider, true)

auraElements = {}

addToggle(CombatTab, "killAura", "Kill Aura", "Automatically attacks nearby enemies", function(value)
	state.killAura = value
	for _, element in auraElements do
		setLocked(element, not value)
	end
	if not value then
		pcall(function()
			playerController.input.aimTarget = nil
		end)
	end
end)

table.insert(auraElements, addSlider(CombatTab, "aura_range", {
	Title = "Range",
	Desc = "Attack and detection radius",
	Step = 0.5,
	Min = 3,
	Max = 30,
	Default = 10.5,
	Locked = false,
}, function(value)
	aura.range = value
end))

table.insert(auraElements, addSlider(CombatTab, "aura_cooldown", {
	Title = "Attack Cooldown",
	Desc = "Delay between each aura hit in seconds",
	Step = 0.01,
	Min = 0.05,
	Max = 1,
	Default = 0.13,
	Locked = false,
}, function(value)
	aura.cooldown = value
end))

table.insert(auraElements, addDropdown(CombatTab, "aura_part", {
	Title = "Priority Target Part",
	Desc = "Body part the aura hits first",
	Values = { "Head", "UpperTorso", "LowerTorso" },
	Default = "Head",
	Locked = false,
}, function(value)
	aura.part = value
end))

for _, element in auraElements do
	setLocked(element, true)
end

addToggle(GrabTab, "grabCooldown", "No Grab Cooldown", "Grab again right away", function(value)
	state.grabCooldown = value
	refresh()
end)

addToggle(GrabTab, "foreverGrab", "Forever Grab", "Grab holds much longer and resists breaking", function(value)
	state.foreverGrab = value
	rebuildConfig()
	refresh()
end)

addToggle(GrabTab, "antiGrab", "Anti Grab", "When someone grabs you, Kill Aura stops hitting others and breaks the arms that hold you", function(value)
	state.antiGrab = value
	if not value then
		grabbedActive = false
	end
end)

addTune(GrabTab, "Arm G", "Fighter arm strength multiplier", "armG", 1, 30, 0.5, rebuildConfig)
addTune(GrabTab, "Lift Strength", "Lift strength multiplier", "liftStrength", 1, 30, 0.5, rebuildConfig)
addTune(GrabTab, "Max Strength", "Maximum grab strength multiplier", "maxStrength", 1, 30, 0.5, rebuildConfig)
addTune(GrabTab, "Fighter Max Velocity", "Fighter grab speed multiplier", "fighterVel", 1, 30, 0.5, rebuildConfig)
addTune(GrabTab, "Carry Max Velocity", "Carry speed multiplier", "carryVel", 1, 30, 0.5, rebuildConfig)
addTune(GrabTab, "Lift Rise Speed", "Lift speed multiplier", "riseSpeed", 1, 40, 1, rebuildConfig)
addTune(GrabTab, "Fighter Lead", "Grab lead multiplier", "lead", 1, 6, 0.25, rebuildConfig)
addTune(GrabTab, "Slam Window", "Slam window multiplier", "slamWindow", 1, 10, 0.5, rebuildConfig)
addTune(GrabTab, "Arm Force", "Arm force multiplier", "armForce", 1, 10, 0.5, rebuildConfig)
addTune(GrabTab, "Arm Max Velocity", "Arm speed multiplier", "armVel", 1, 10, 0.5, rebuildConfig)
addTune(GrabTab, "Grab Upgrade Boost", "Grab upgrade multiplier", "grabUpgrade", 1, 30, 0.5, rebuildConfig)
addTuneToggle(GrabTab, "Grab Strength", "Minimum grab strength", "grabStrength", rebuildConfig)
addTuneToggle(GrabTab, "One Hand Lift", "Minimum one hand lift", "oneHand", rebuildConfig)
addTune(GrabTab, "Hand Force", "Minimum hand force, 0 is default", "handForce", 0, 160, 5)
addTune(GrabTab, "Hand Velocity", "Minimum hand speed, 0 is default", "handVel", 0, 240, 5)
addTune(GrabTab, "Hand Responsiveness", "Minimum hand responsiveness, 0 is default", "handResp", 0, 400, 10)
addTune(GrabTab, "Lift Force Boost", "Lift force multiplier", "liftBoost", 1, 4, 0.1)
addTuneToggle(GrabTab, "Grabbed Slipperiness", "Grabbed players slide easier", "slip")

for _, move in MOVES do
	FunTab:Button({
		Title = move.name,
		Desc = "Perform the move once",
		Callback = function()
			move.run()
		end,
	})
end

shortcutButtons = {}

for index, move in MOVES do
	local button = createShortcut(move.name, move.run, index)
	shortcutButtons[move.name] = button
	addToggle(ShortcutsTab, "shortcut_" .. index, move.name, "Draggable button on screen", function(value)
		button.Visible = value
	end)
end

flyButton = createShortcut("Fly", function()
	setFly(not state.fly)
end, #MOVES + 1)
shortcutButtons["Fly"] = flyButton
updateFlyButton()

addToggle(ShortcutsTab, "shortcut_fly", "Fly", "Draggable button on screen, shows Fly: ON or Fly: OFF", function(value)
	flyButton.Visible = value
end)

energySlider = nil
speedSlider = nil
jumpSlider = nil
grabCooldownSlider = nil

addToggle(UpgradesTab, "upgrades", "Change Upgrades", "Multiplies your purchased upgrades", function(value)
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
end)

energySlider = addSlider(UpgradesTab, "upgrade_energy", {
	Title = "Energy Multiplier",
	Desc = "Max stamina",
	Step = 0.1,
	Min = 1,
	Max = 10,
	Default = 2,
	Locked = false,
}, function(value)
	upgradeMult.HP_UpgradeEnergy = value
	if state.upgrades then
		enforce(current)
	end
end)

speedSlider = addSlider(UpgradesTab, "upgrade_speed", {
	Title = "Speed Multiplier",
	Desc = "Run speed",
	Step = 0.1,
	Min = 1,
	Max = 5,
	Default = 2,
	Locked = false,
}, function(value)
	upgradeMult.HP_UpgradeSpeed = value
	if state.upgrades then
		enforce(current)
	end
end)

jumpSlider = addSlider(UpgradesTab, "upgrade_jump", {
	Title = "Jump Multiplier",
	Desc = "Jump height",
	Step = 0.1,
	Min = 1,
	Max = 5,
	Default = 2,
	Locked = false,
}, function(value)
	upgradeMult.HP_UpgradeJump = value
	if state.upgrades then
		enforce(current)
	end
end)

grabCooldownSlider = addSlider(UpgradesTab, "upgrade_grabcooldown", {
	Title = "Grab Cooldown Scale",
	Desc = "Lower = shorter grab cooldown",
	Step = 0.05,
	Min = 0.1,
	Max = 1,
	Default = 0.5,
	Locked = false,
}, function(value)
	upgradeMult.HP_UpgradeGrabCooldown = value
	if state.upgrades then
		enforce(current)
	end
end)

setLocked(energySlider, true)
setLocked(speedSlider, true)
setLocked(jumpSlider, true)
setLocked(grabCooldownSlider, true)

themeNames = {}
for name in pairs(WindUI:GetThemes()) do
	table.insert(themeNames, name)
end
table.sort(themeNames)

themeDropdown = ThemesTab:Dropdown({
	Title = "Theme",
	Desc = "Switch WindUI theme",
	Values = themeNames,
	Value = WindUI:GetCurrentTheme(),
	Callback = function(selected)
		local name = type(selected) == "table" and selected.Title or selected
		if type(name) == "string" then
			WindUI:SetTheme(name)
		end
	end,
})

function fetchProfile(userId)
	local displayName = nil
	local userName = nil
	pcall(function()
		local body = game:HttpGet("https://users.roblox.com/v1/users/" .. userId)
		local data = HttpService:JSONDecode(body)
		if type(data) == "table" then
			displayName = data.displayName
			userName = data.name
		end
	end)
	if not userName then
		pcall(function()
			userName = Players:GetNameFromUserIdAsync(userId)
		end)
	end
	return displayName or userName or tostring(userId), userName or tostring(userId)
end

function fetchAvatar(userId)
	local asset = nil
	pcall(function()
		local body = game:HttpGet("https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds=" .. userId .. "&size=420x420&format=Png&isCircular=false")
		local data = HttpService:JSONDecode(body)
		local entry = type(data) == "table" and type(data.data) == "table" and data.data[1]
		if entry and type(entry.imageUrl) == "string" and entry.imageUrl ~= "" then
			local bytes = game:HttpGet(entry.imageUrl)
			if not isfolder(CONFIG_FOLDER) then
				makefolder(CONFIG_FOLDER)
			end
			local path = CONFIG_FOLDER .. "/avatar_" .. userId .. ".png"
			writefile(path, bytes)
			asset = getcustomasset(path)
		end
	end)
	return asset or ("rbxthumb://type=AvatarHeadShot&id=" .. userId .. "&w=420&h=420")
end

task.spawn(function()
	local displayName, userName = fetchProfile(CREDITS_USER_ID)
	local avatar = fetchAvatar(CREDITS_USER_ID)
	CreditsTab:Paragraph({
		Title = displayName,
		Desc = "@" .. userName,
		Image = avatar,
		ImageSize = 72,
	})
end)

function notify(title, content)
	pcall(function()
		WindUI:Notify({
			Title = title,
			Content = content,
			Duration = 3,
		})
	end)
end

KILL_UP = 55
KILL_DOWN = -140
KILL_LIMIT = 30
BRING_HEIGHT = 80
BRING_RISE = 25
BRING_SPEED = 30
BRING_LOWER = 15
GRAB_TRIES = 5
GRAB_CHECK = 1.5
GRAB_NATIVE_TIME = 2.5
HOLD_GRACE = 1

grabRemote = remotes:FindFirstChild("Grab")
grabCounter = 100
selectedTargets = { "All" }
applyingSelection = false
bringActive = false
jobId = 0
loopActive = false
freezeActive = false
freezeToggle = nil
loopToggle = nil
friendCache = {}
playerDropdown = nil
labelToName = {}
nameToLabel = {}

function isCurrent(token)
	return token == jobId
end

function aliveChar(char)
	if not char or not char.Parent then
		return false
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	if char:GetAttribute("Unconscious") == true then
		return false
	end
	return char:FindFirstChild("UpperTorso") ~= nil
end

function targetValid(plr, char)
	return char ~= nil and plr.Parent == Players and plr.Character == char and aliveChar(char)
end

function relatedToTarget(value, target)
	return typeof(value) == "Instance" and (value == target or value:IsDescendantOf(target))
end

function controllerHeld(target)
	local self = playerController
	if type(self) ~= "table" or type(self.grab) ~= "table" or self.char ~= player.Character then
		return false
	end
	for _, side in { "Left", "Right" } do
		local info = self.grab[side]
		if type(info) == "table" then
			for _, value in info do
				if relatedToTarget(value, target) then
					return true
				end
			end
		end
	end
	return false
end

function gripHeld(target)
	local char = player.Character
	local torso = target and target:FindFirstChild("UpperTorso")
	if not char or not torso then
		return false
	end
	for _, name in { "LeftHand", "RightHand" } do
		local hand = char:FindFirstChild(name)
		if hand and (hand.Position - torso.Position).Magnitude < 12 then
			for _, child in hand:GetChildren() do
				if child:FindFirstChild("Lift") then
					return true
				end
			end
		end
	end
	return false
end

function isHeld(target)
	if controllerHeld(target) or gripHeld(target) then
		return true
	end
	local self = playerController
	if type(self) ~= "table" or type(self.grab) ~= "table" then
		return true
	end
	return false
end

function holdWatcher(target)
	local lostSince = nil
	return function()
		if isHeld(target) then
			lostSince = nil
			return true
		end
		lostSince = lostSince or os.clock()
		return os.clock() - lostSince < HOLD_GRACE
	end
end

function isMulti()
	return selectedTargets[1] == "All" or selectedTargets[1] == "Nonfriends"
end

function isFriend(plr)
	local cached = friendCache[plr.UserId]
	if cached == nil then
		local ok, result = pcall(function()
			return player:IsFriendsWith(plr.UserId)
		end)
		cached = ok and result == true
		friendCache[plr.UserId] = cached
	end
	return cached
end

function findPlayer(name)
	local plr = Players:FindFirstChild(name)
	if plr and plr:IsA("Player") and plr ~= player then
		return plr
	end
	return nil
end

function gatherTargets()
	local list = {}
	if isMulti() then
		local mode = selectedTargets[1]
		for _, plr in Players:GetPlayers() do
			if plr ~= player and (mode == "All" or not isFriend(plr)) then
				table.insert(list, plr)
			end
		end
	else
		for _, name in selectedTargets do
			local plr = findPlayer(name)
			if plr then
				table.insert(list, plr)
			end
		end
	end
	return list
end

function releaseGrab()
	drive.on = false
	drive.yaw = nil
	if not grabRemote then
		grabRemote = remotes:FindFirstChild("Grab")
	end
	if grabRemote then
		grabRemote:FireServer("Left", nil)
		grabRemote:FireServer("Right", nil)
	end
end

function grabSide(side, hand, torso)
	grabCounter += 1
	grabRemote:FireServer(side, hand, torso, torso.Position, grabCounter)
end

function settle(char)
	for _, part in char:GetDescendants() do
		if part:IsA("BasePart") then
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		end
	end
end

function placeBehind(char, torso)
	local back = torso.CFrame.LookVector * -2.2
	local position = Vector3.new(torso.Position.X + back.X, torso.Position.Y, torso.Position.Z + back.Z)
	char:PivotTo(CFrame.lookAt(position, Vector3.new(torso.Position.X, position.Y, torso.Position.Z)))
	return position
end

function setControl(id, value)
	local entry = controls[id]
	if not entry or entry.value == value then
		return
	end
	loading = true
	pcall(function()
		entry.element:Set(value)
	end)
	loading = false
	entry.value = value
	pcall(entry.apply, value)
end

GRAB_RESET = {
	{ "tune_armG", 1 },
	{ "tune_liftStrength", 1 },
	{ "tune_maxStrength", 1 },
	{ "tune_fighterVel", 1 },
	{ "tune_carryVel", 1 },
	{ "tune_riseSpeed", 1 },
	{ "tune_lead", 1 },
	{ "tune_slamWindow", 1 },
	{ "tune_armForce", 1 },
	{ "tune_armVel", 1 },
	{ "tune_grabUpgrade", 1 },
	{ "tune_grabStrength", false },
	{ "tune_oneHand", false },
	{ "tune_handForce", 0 },
	{ "tune_handVel", 0 },
	{ "tune_handResp", 0 },
	{ "tune_liftBoost", 1 },
	{ "tune_slip", false },
}

ACTION_CONTROLS = {
	"unbreakable",
	"knockout",
	"noKnockback",
	"tune_hit",
	"tune_slam",
	"tune_weaponHit",
	"noSlowdown",
}

savedControls = nil

function snapshotControls()
	if savedControls then
		return
	end
	savedControls = {}
	for _, id in ACTION_CONTROLS do
		local entry = controls[id]
		if entry then
			savedControls[id] = entry.value
		end
	end
	for _, pair in GRAB_RESET do
		local entry = controls[pair[1]]
		if entry then
			savedControls[pair[1]] = entry.value
		end
	end
end

function restoreControls()
	local snapshot = savedControls
	if not snapshot then
		return
	end
	savedControls = nil
	for id, value in snapshot do
		setControl(id, value)
	end
end

function prepareAction()
	snapshotControls()
	setControl("unbreakable", true)
	setControl("knockout", true)
	setControl("noKnockback", true)
	setControl("tune_hit", 1)
	setControl("tune_slam", 1)
	setControl("tune_weaponHit", 1)
	for _, pair in GRAB_RESET do
		setControl(pair[1], pair[2])
	end
	setControl("noSlowdown", false)
	state.actionGrab = true
	rebuildConfig()
end

homeCF = nil

function goHome()
	local cf = homeCF
	homeCF = nil
	local char = player.Character
	if cf and char and char.Parent then
		char:PivotTo(cf)
		settle(char)
	end
end

function startJob(runner, returnHome)
	jobId += 1
	local token = jobId
	local startChar = player.Character
	homeCF = returnHome and startChar and startChar.Parent and startChar:GetPivot() or nil
	releaseGrab()
	prepareAction()
	jobBusy = true
	task.spawn(function()
		pcall(runner, token)
		if isCurrent(token) then
			jobBusy = false
			releaseGrab()
			goHome()
			state.actionGrab = false
			restoreControls()
			rebuildConfig()
		end
	end)
end

function stopJob()
	jobId += 1
	jobBusy = false
	releaseGrab()
	goHome()
	state.actionGrab = false
	restoreControls()
	rebuildConfig()
end

function waitLocal(token)
	while isCurrent(token) and not aliveChar(player.Character) do
		task.wait(0.2)
	end
	return isCurrent(token)
end

function nativeGrab(token, plr, target)
	drive.on = true
	local deadline = os.clock() + GRAB_NATIVE_TIME
	while isCurrent(token) and os.clock() < deadline do
		local char = player.Character
		if not aliveChar(char) or not targetValid(plr, target) then
			break
		end
		local torso = target:FindFirstChild("UpperTorso")
		if not torso then
			break
		end
		local position = placeBehind(char, torso)
		drive.yaw = math.atan2(-(torso.Position.X - position.X), -(torso.Position.Z - position.Z))
		settle(char)
		RunService.Heartbeat:Wait()
		if controllerHeld(target) then
			task.wait(0.15)
			if isCurrent(token) and controllerHeld(target) then
				return true
			end
		end
	end
	return false
end

function directGrab(token, plr, target)
	drive.on = false
	drive.yaw = nil
	if not grabRemote then
		grabRemote = remotes:FindFirstChild("Grab")
	end
	local char = player.Character
	local torso = target:FindFirstChild("UpperTorso")
	local left = char and char:FindFirstChild("LeftHand")
	local right = char and char:FindFirstChild("RightHand")
	if not grabRemote or not torso or not left or not right then
		return false
	end
	placeBehind(char, torso)
	task.wait(0.15)
	if not isCurrent(token) or not targetValid(plr, target) then
		return false
	end
	grabSide("Left", left, torso)
	grabSide("Right", right, torso)
	local t0 = os.clock()
	while isCurrent(token) and os.clock() - t0 < GRAB_CHECK do
		if isHeld(target) then
			task.wait(0.2)
			return isCurrent(token) and isHeld(target) and targetValid(plr, target)
		end
		task.wait(0.05)
	end
	return false
end

function latch(token, plr)
	for _ = 1, GRAB_TRIES do
		if not waitLocal(token) then
			return nil
		end
		local target = plr.Character
		if not targetValid(plr, target) then
			return nil
		end
		if isHeld(target) and controllerHeld(target) then
			drive.on = true
			return player.Character, target
		end
		player:SetAttribute("HP_GrabUnlocked", true)
		if nativeGrab(token, plr, target) then
			return player.Character, target
		end
		if not isCurrent(token) then
			return nil
		end
		releaseGrab()
		task.wait(0.1)
		if not targetValid(plr, plr.Character) then
			return nil
		end
		if directGrab(token, plr, plr.Character) then
			return player.Character, plr.Character
		end
		if not isCurrent(token) then
			return nil
		end
		releaseGrab()
		task.wait(0.1)
	end
	return nil
end

function killTarget(token, plr, limit)
	local started = os.clock()
	while isCurrent(token) and os.clock() - started < limit do
		local target = plr.Character
		if not targetValid(plr, target) then
			break
		end
		if not waitLocal(token) then
			return
		end
		local char = player.Character
		local ctrl = playerController
		local torso = target:FindFirstChild("UpperTorso")
		if char and torso and type(ctrl) == "table" and type(ctrl.opts) == "table" and type(ctrl.opts.onHit) == "function" and type(ctrl.parts) == "table" then
			local position = (torso.CFrame * CFrame.new(0, 0, 2.5)).Position
			char:PivotTo(CFrame.lookAt(position, Vector3.new(torso.Position.X, position.Y, torso.Position.Z)))
			settle(char)
			pcall(strikeModel, ctrl, target, getHands(ctrl), os.clock(), KILL_COOLDOWN, auraHitSpeed())
		end
		RunService.Heartbeat:Wait()
	end
end

function killPass(token)
	local attempted = false
	local targets = gatherTargets()
	local limit = (isMulti() or #targets > 1) and KILL_LIMIT or math.huge
	for _, plr in targets do
		if not isCurrent(token) then
			break
		end
		if targetValid(plr, plr.Character) then
			attempted = true
			killTarget(token, plr, limit)
		end
	end
	return attempted
end

function bringTarget(token, plr)
	if not waitLocal(token) then
		return
	end
	local origin = player.Character:GetPivot()
	local delivered = false
	while isCurrent(token) and not delivered do
		local target = plr.Character
		if not targetValid(plr, target) then
			break
		end
		local char, held = latch(token, plr)
		if not char then
			if not isCurrent(token) then
				return
			end
			releaseGrab()
			task.wait(0.2)
		else
			local startCF = char:GetPivot()
			local startPos = startCF.Position
			local rotation = startCF.Rotation
			local topY = math.max(startPos.Y, origin.Position.Y) + BRING_HEIGHT
			local highStart = Vector3.new(startPos.X, topY, startPos.Z)
			local highEnd = Vector3.new(origin.Position.X, topY, origin.Position.Z)
			local watcher = holdWatcher(held)
			local function active()
				return isCurrent(token) and aliveChar(char) and targetValid(plr, held) and watcher()
			end
			local function travel(fromPos, toPos, speed)
				local duration = math.max((toPos - fromPos).Magnitude / speed, 0.05)
				local t0 = os.clock()
				while active() do
					local alpha = (os.clock() - t0) / duration
					if alpha >= 1 then
						break
					end
					char:PivotTo(CFrame.new(fromPos:Lerp(toPos, smooth(alpha))) * rotation)
					settle(char)
					RunService.Heartbeat:Wait()
				end
				return active()
			end
			if travel(startPos, highStart, BRING_RISE) and travel(highStart, highEnd, BRING_SPEED) and travel(highEnd, origin.Position, BRING_LOWER) then
				char:PivotTo(origin)
				delivered = true
				task.wait(0.5)
			end
			if isCurrent(token) then
				releaseGrab()
				if not delivered then
					task.wait(0.1)
				end
			end
		end
	end
	if isCurrent(token) then
		releaseGrab()
	end
end

FREEZE_HEIGHT = 40

function freezeTarget(token, plr)
	while isCurrent(token) and plr.Parent == Players do
		if not waitLocal(token) then
			return
		end
		if not targetValid(plr, plr.Character) then
			task.wait(0.3)
		else
			local char, held = latch(token, plr)
			if not char then
				if not isCurrent(token) then
					return
				end
				releaseGrab()
				task.wait(0.2)
			else
				local startCF = char:GetPivot()
				local startPos = startCF.Position
				local rotation = startCF.Rotation
				local topPos = startPos + Vector3.new(0, FREEZE_HEIGHT, 0)
				local watcher = holdWatcher(held)
				local function active()
					return isCurrent(token) and aliveChar(char) and targetValid(plr, held) and watcher()
				end
				local function place(position)
					char:PivotTo(CFrame.new(position) * rotation)
					settle(char)
				end
				local duration = FREEZE_HEIGHT / BRING_RISE
				local t0 = os.clock()
				while active() do
					local alpha = (os.clock() - t0) / duration
					if alpha >= 1 then
						break
					end
					place(startPos:Lerp(topPos, smooth(alpha)))
					RunService.Heartbeat:Wait()
				end
				while active() do
					place(topPos)
					RunService.Heartbeat:Wait()
				end
				if isCurrent(token) then
					releaseGrab()
					task.wait(0.1)
				end
			end
		end
	end
	if isCurrent(token) then
		releaseGrab()
	end
end

function listTargets(action)
	if isMulti() then
		notify("Error", action .. " does not work with All or Nonfriends")
		return nil
	end
	local list = gatherTargets()
	if #list == 0 then
		notify("Error", "Player not found")
		return nil
	end
	return list
end

function singleTarget(action)
	local list = listTargets(action)
	if not list then
		return nil
	end
	if #list > 1 then
		notify("Error", action .. " works with a single player only")
		return nil
	end
	return list[1]
end

function playerValues(excluded)
	table.clear(labelToName)
	table.clear(nameToLabel)
	local entries = {}
	for _, plr in Players:GetPlayers() do
		if plr ~= player and plr ~= excluded then
			local label = plr.DisplayName .. " (@" .. plr.Name .. ")"
			table.insert(entries, { label = label, name = plr.Name, userId = plr.UserId })
		end
	end
	table.sort(entries, function(a, b)
		return a.label:lower() < b.label:lower()
	end)
	local values = {
		{ Title = "All", Icon = "users" },
		{ Title = "Nonfriends", Icon = "user-x" },
	}
	labelToName.All = "All"
	labelToName.Nonfriends = "Nonfriends"
	nameToLabel.All = "All"
	nameToLabel.Nonfriends = "Nonfriends"
	for _, entry in entries do
		table.insert(values, {
			Title = entry.label,
			Icon = "rbxthumb://type=AvatarHeadShot&id=" .. entry.userId .. "&w=150&h=150",
		})
		labelToName[entry.label] = entry.name
		nameToLabel[entry.name] = entry.label
	end
	return values
end

function selectedLabels()
	local labels = {}
	for _, name in selectedTargets do
		if nameToLabel[name] then
			table.insert(labels, nameToLabel[name])
		end
	end
	return labels
end

function applySelection()
	applyingSelection = true
	pcall(function()
		playerDropdown:Select(selectedLabels())
	end)
	applyingSelection = false
end

function refreshPlayers(excluded)
	if not playerDropdown then
		return
	end
	local values = playerValues(excluded)
	local kept = {}
	for _, name in selectedTargets do
		if nameToLabel[name] then
			table.insert(kept, name)
		end
	end
	if #kept == 0 then
		kept = { "All" }
	end
	selectedTargets = kept
	applyingSelection = true
	pcall(function()
		playerDropdown:Refresh(values)
	end)
	applyingSelection = false
	applySelection()
end

function normalizeTargets(names)
	local previous = {}
	for _, name in selectedTargets do
		previous[name] = true
	end
	local special = nil
	for _, name in names do
		if (name == "All" or name == "Nonfriends") and not previous[name] then
			special = name
		end
	end
	if special then
		return { special }
	end
	local result = {}
	for _, name in names do
		if name ~= "All" and name ~= "Nonfriends" then
			table.insert(result, name)
		end
	end
	if #result == 0 then
		return { names[1] or "All" }
	end
	return result
end

playerDropdown = PlayersTab:Dropdown({
	Title = "Target",
	Desc = "All, Nonfriends or any number of players",
	Values = playerValues(nil),
	Value = { "All" },
	Multi = true,
	Callback = function(selected)
		if applyingSelection then
			return
		end
		local names = {}
		local items = type(selected) == "table" and selected or { selected }
		for _, item in items do
			local label = type(item) == "table" and item.Title or item
			local name = type(label) == "string" and labelToName[label]
			if name then
				table.insert(names, name)
			end
		end
		local result = normalizeTargets(names)
		local same = #result == #names
		if same then
			local lookup = {}
			for _, name in names do
				lookup[name] = true
			end
			for _, name in result do
				if not lookup[name] then
					same = false
				end
			end
		end
		selectedTargets = result
		if not same then
			applySelection()
		end
	end,
})

Players.PlayerAdded:Connect(function()
	refreshPlayers(nil)
end)

Players.PlayerRemoving:Connect(function(plr)
	refreshPlayers(plr)
end)

loopToggle = PlayersTab:Toggle({
	Title = "LoopKill",
	Desc = "Keeps killing the selected targets nonstop",
	Value = false,
	Callback = function(value)
		if value then
			if loopActive then
				return
			end
			if freezeActive or bringActive then
				notify("Error", "Turn off Freeze and Bring first")
				task.defer(function()
					pcall(function()
						loopToggle:Set(false)
					end)
				end)
				return
			end
			loopActive = true
			startJob(function(token)
				while isCurrent(token) do
					if not killPass(token) then
						task.wait(0.5)
					end
				end
			end, true)
		elseif loopActive then
			loopActive = false
			stopJob()
		end
	end,
})

freezeToggle = PlayersTab:Toggle({
	Title = "Freeze",
	Desc = "Lifts the target up and holds them in the air",
	Value = false,
	Callback = function(value)
		if value then
			if freezeActive then
				return
			end
			local plr = nil
			if loopActive or bringActive then
				notify("Error", "Turn off LoopKill and Bring first")
			else
				plr = singleTarget("Freeze")
			end
			if not plr then
				task.defer(function()
					pcall(function()
						freezeToggle:Set(false)
					end)
				end)
				return
			end
			freezeActive = true
			startJob(function(token)
				freezeTarget(token, plr)
				if isCurrent(token) and freezeActive then
					freezeActive = false
					pcall(function()
						freezeToggle:Set(false)
					end)
				end
			end, true)
		elseif freezeActive then
			freezeActive = false
			stopJob()
		end
	end,
})

PlayersTab:Button({
	Title = "Kill",
	Desc = "Kill the selected targets once",
	Callback = function()
		if loopActive or freezeActive or bringActive then
			notify("Error", "Turn off LoopKill, Freeze and Bring first")
			return
		end
		startJob(function(token)
			if not killPass(token) and isCurrent(token) then
				notify("Kill", "No valid targets")
			end
		end, true)
	end,
})

PlayersTab:Button({
	Title = "Bring",
	Desc = "Carry the selected players to where you stand one by one, press again to cancel",
	Callback = function()
		if bringActive then
			bringActive = false
			stopJob()
			notify("Bring", "Cancelled")
			return
		end
		if loopActive or freezeActive then
			notify("Error", "Turn off LoopKill and Freeze first")
			return
		end
		local list = listTargets("Bring")
		if not list then
			return
		end
		bringActive = true
		startJob(function(token)
			for _, plr in list do
				if not isCurrent(token) then
					break
				end
				bringTarget(token, plr)
			end
			if isCurrent(token) then
				bringActive = false
			end
		end, true)
	end,
})

PlayersTab:Button({
	Title = "Tp",
	Desc = "Teleport to the target",
	Callback = function()
		local plr = singleTarget("Tp")
		if not plr then
			return
		end
		local char = player.Character
		local torso = plr.Character and plr.Character:FindFirstChild("UpperTorso")
		if not char or not char.Parent or not torso then
			notify("Error", "Target is unavailable")
			return
		end
		char:PivotTo(torso.CFrame * CFrame.new(0, 0, 3))
	end,
})

addTune(CombatTab, "Weapon Hit Strength", "Strength multiplier for hits made with weapons, minimum is default", "weaponHit", 1, 300, 0.5)

mapVote = ReplicatedStorage:FindFirstChild("MapVote") or ReplicatedStorage:WaitForChild("MapVote", 10)
voter = mapVote and mapVote:FindFirstChild("Voter")
voteLabelToKey = {}
voteLabel = nil
voteDropdown = nil
voteSession = nil
voteValuesKey = ""

function voteMapValues()
	table.clear(voteLabelToKey)
	local values = {}
	local raw = mapVote and mapVote:GetAttribute("Cartes")
	if type(raw) == "string" then
		for key in string.gmatch(raw, "[^,]+") do
			local label = mapVote:GetAttribute("Label_" .. key) or string.upper(key)
			if voteLabelToKey[label] then
				label = label .. " (" .. key .. ")"
			end
			voteLabelToKey[label] = key
			table.insert(values, label)
		end
	end
	if #values == 0 then
		values = { "No maps yet" }
	end
	return values
end

function currentVoteKey()
	local key = voteLabel and voteLabelToKey[voteLabel]
	if key then
		return key
	end
	return nil
end

function doVote(force)
	if not state.autoVote or not mapVote or not voter then
		return
	end
	local phase = mapVote:GetAttribute("Phase")
	if phase ~= "Choix" and phase ~= "Vote" then
		voteSession = nil
		return
	end
	local key = currentVoteKey()
	if not key then
		return
	end
	local raw = mapVote:GetAttribute("Cartes")
	if type(raw) ~= "string" or not string.find("," .. raw .. ",", "," .. key .. ",", 1, true) then
		return
	end
	local session = tostring(phase) .. "|" .. tostring(mapVote:GetAttribute("Fin"))
	if voteSession == session and not force then
		return
	end
	voteSession = session
	task.spawn(function()
		task.wait(0.4)
		pcall(function()
			voter:FireServer(key)
		end)
		task.wait(1.5)
		local nowPhase = mapVote:GetAttribute("Phase")
		if state.autoVote and (nowPhase == "Choix" or nowPhase == "Vote") then
			pcall(function()
				voter:FireServer(key)
			end)
		end
	end)
end

initialVoteValues = voteMapValues()
voteLabel = initialVoteValues[1]

voteDropdown = addDropdown(GameTab, "vote_map", {
	Title = "Map to Vote For",
	Desc = "Map that Auto Vote picks in the voting window",
	Values = initialVoteValues,
	Default = initialVoteValues[1],
}, function(value)
	voteLabel = value
	voteSession = nil
	doVote(false)
end)

addToggle(GameTab, "autoVote", "Auto Vote", "Automatically votes for the chosen map when the vote window appears", function(value)
	state.autoVote = value
	voteSession = nil
	if value then
		doVote(true)
	end
end)

function refreshVoteDropdown()
	local values = voteMapValues()
	local key = table.concat(values, "|")
	if key == voteValuesKey then
		return
	end
	voteValuesKey = key
	if not voteLabelToKey[voteLabel or ""] then
		voteLabel = values[1]
	end
	pcall(function()
		voteDropdown:Refresh(values)
	end)
	pcall(function()
		voteDropdown:Select(voteLabel)
	end)
	if controls.vote_map then
		controls.vote_map.value = voteLabel
	end
end

voteValuesKey = table.concat(initialVoteValues, "|")

if mapVote then
	mapVote.AttributeChanged:Connect(function(name)
		if name == "Cartes" or string.sub(name, 1, 6) == "Label_" then
			pcall(refreshVoteDropdown)
		end
		if name == "Phase" or name == "Cartes" or name == "Fin" then
			doVote(false)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(3)
			pcall(doVote, false)
		end
	end)
end

function saveConfig()
	local values = {}
	for _, id in controlOrder do
		values[id] = controls[id].value
	end
	local positions = {}
	for name, button in shortcutButtons do
		positions[name] = { x = button.Position.X.Offset, y = button.Position.Y.Offset }
	end
	local payload = {
		values = values,
		positions = positions,
		theme = WindUI:GetCurrentTheme(),
	}
	local ok = pcall(function()
		if not isfolder(CONFIG_FOLDER) then
			makefolder(CONFIG_FOLDER)
		end
		writefile(CONFIG_FILE, HttpService:JSONEncode(payload))
	end)
	if ok then
		notify("Config", "Config saved")
	else
		notify("Config", "Failed to save config")
	end
end

function clearConfig()
	local ok = pcall(function()
		if isfile(CONFIG_FILE) then
			delfile(CONFIG_FILE)
		end
	end)
	if ok then
		notify("Config", "Config cleared")
	else
		notify("Config", "Failed to clear config")
	end
end

function loadConfig()
	local okExists, exists = pcall(isfile, CONFIG_FILE)
	if not okExists or not exists then
		return
	end
	local okRead, raw = pcall(readfile, CONFIG_FILE)
	if not okRead then
		return
	end
	local okDecode, data = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not okDecode or type(data) ~= "table" then
		return
	end
	local values = type(data.values) == "table" and data.values or {}
	loading = true
	for _, kind in { "slider", "dropdown", "toggle" } do
		for _, id in controlOrder do
			local entry = controls[id]
			local value = values[id]
			if entry.kind == kind and value ~= nil and type(value) == entry.type then
				if kind ~= "toggle" then
					setLocked(entry.element, false)
				end
				pcall(function()
					if kind == "dropdown" then
						entry.element:Select(value)
					else
						entry.element:Set(value)
					end
				end)
				entry.value = value
				pcall(entry.apply, value)
			end
		end
	end
	loading = false
	setLocked(kickForceSlider, not state.kickForce)
	setLocked(flySlider, not state.fly)
	setLocked(energySlider, not state.upgrades)
	setLocked(speedSlider, not state.upgrades)
	setLocked(jumpSlider, not state.upgrades)
	setLocked(grabCooldownSlider, not state.upgrades)
	for _, element in auraElements do
		setLocked(element, not state.killAura)
	end
	if type(data.positions) == "table" then
		for name, button in shortcutButtons do
			local position = data.positions[name]
			if type(position) == "table" and type(position.x) == "number" and type(position.y) == "number" then
				button.Position = UDim2.fromOffset(position.x, position.y)
			end
		end
	end
	if type(data.theme) == "string" and WindUI:GetThemes()[data.theme] then
		WindUI:SetTheme(data.theme)
		pcall(function()
			themeDropdown:Select(data.theme)
		end)
	end
end

ConfigTab:Button({
	Title = "Save Config",
	Desc = "Save all settings to the config file",
	Callback = saveConfig,
})

ConfigTab:Button({
	Title = "Clear Config",
	Desc = "Delete the saved config file",
	Callback = clearConfig,
})

loadConfig()

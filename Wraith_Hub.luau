-- [HALLOWS] THE WRAITH: SURVIVAL (PlaceId: 118511908531842) | Puzish Hub (v7.7)
-- Toggle UI: Insert (configurable & auto-saved in Misc & UI)

-- === 0. ADONIS FULL BYPASS (startup auto-run: debug.setupvalue + adonisbypass hookfunction/debug.info stealth) ===
do
    local noop = function() end
    local patched = 0
    local getgcFn = getgc or (type(debug) == "table" and rawget(debug, "getgc"))
    if getgcFn and debug and debug.setupvalue and debug.getinfo then
        pcall(function()
            for _, v in ipairs(getgcFn(true)) do
                if type(v) == "table" and rawget(v, "Detected") and rawget(v, "AddDetector") and type(v.Detected) == "function" then
                    pcall(debug.setupvalue, v.Detected, 7, noop)   -- Remote.Send
                    pcall(debug.setupvalue, v.Detected, 13, noop)  -- Disconnect
                    pcall(debug.setupvalue, v.Detected, 14, noop)  -- Kill
                    patched += 1
                elseif type(v) == "function" and islclosure and islclosure(v) and not (isexecutorclosure and isexecutorclosure(v)) then
                    local info = debug.getinfo(v)
                    if info and info.short_src and string.find(info.short_src, "Core.Anti") then
                        if info.name == "runDetector" then
                            pcall(debug.setupvalue, v, 3, noop) -- Disconnect
                            pcall(debug.setupvalue, v, 4, noop) -- Kill
                            patched += 1
                        elseif info.name == "checkNamecallInstance" then
                            pcall(debug.setupvalue, v, 4, function() return true end)
                        end
                    end
                end
            end
        end)
    end
    if not (getgenv and getgenv()._Wraith_AdonisHooked) then
        pcall(function()
            local hf = hookfunction
            local gr = getrenv
            local debugInfo = (gr and gr().debug and gr().debug.info) or (debug and debug.info)
            local newcc = newcclosure or function(f) return f end
            if not (getgcFn and hf and gr and debugInfo) then
                return
            end

            local DetectedMeth, KillMeth
            local AdonisFound = false

            for _, value in ipairs(getgcFn(true)) do
                if type(value) == "table" then
                    local hasDetected = type(rawget(value, "Detected")) == "function"
                    local hasKill = type(rawget(value, "Kill")) == "function"
                    local hasVars = rawget(value, "Variables") ~= nil
                    local hasProcess = rawget(value, "Process") ~= nil
                    if hasDetected or (hasKill and hasVars and hasProcess) then
                        AdonisFound = true
                        break
                    end
                end
            end

            if not AdonisFound then
                return
            end

            for _, value in ipairs(getgcFn(true)) do
                if type(value) == "table" then
                    local detected = rawget(value, "Detected")
                    local kill = rawget(value, "Kill")

                    if type(detected) == "function" and not DetectedMeth then
                        DetectedMeth = detected
                        hf(DetectedMeth, function(methodName, methodFunc)
                            return true
                        end)
                        patched += 1
                    end

                    if rawget(value, "Variables") and rawget(value, "Process") and type(kill) == "function" and not KillMeth then
                        KillMeth = kill
                        hf(KillMeth, function(killFunc)
                        end)
                        patched += 1
                    end
                end
            end

            if DetectedMeth and debugInfo then
                local origDebugInfo
                origDebugInfo = hf(debugInfo, newcc(function(...)
                    local functionName = ...
                    if functionName == DetectedMeth then
                        return coroutine.yield(coroutine.running())
                    end
                    return origDebugInfo(...)
                end))
                patched += 1
            end

            if getgenv then
                getgenv()._Wraith_AdonisHooked = true
            end
        end)
    elseif getgenv and getgenv()._Wraith_AdonisPatched then
        patched = math.max(patched, tonumber(getgenv()._Wraith_AdonisPatched) or 0)
    end
    if getgenv then
        getgenv()._Wraith_AdonisPatched = patched
    end
end

local MENU_BIND_FILE = "PuzishHub/wraith/menu_bind.json"
local TG_NOTIFY_FILE = "PuzishHub/wraith/tg_notify.json"
do
    local prevLib = getgenv and rawget(getgenv(), "Library")
    if prevLib and prevLib.Options and prevLib.Options.MenuKeybind and writefile and isfolder then
        pcall(function()
            if not isfolder("PuzishHub") and makefolder then makefolder("PuzishHub") end
            if not isfolder("PuzishHub/wraith") and makefolder then makefolder("PuzishHub/wraith") end
            if not isfile or not isfile(MENU_BIND_FILE) then
                local mk = prevLib.Options.MenuKeybind
                writefile(MENU_BIND_FILE, game:GetService("HttpService"):JSONEncode({
                    key = mk.Value,
                    mode = mk.Mode or "Toggle",
                    modifiers = mk.Modifiers,
                }))
            end
        end)
    end
end

if getgenv()._Wraith_Cleanup then
    pcall(getgenv()._Wraith_Cleanup)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")

local lp = Players.LocalPlayer
local guiParent = (gethui and gethui()) or game:GetService("CoreGui")

local cfg = {
    -- Survival / Defense
    InfStamina = false,
    InfBatteries = false,
    NVUpgrade = false,
    LanternDarkeyeUpgrade = false,
    NoCooldowns = false,
    AntiDebuff = false,
    AntiHealSlow = false,
    AntiCamLockUI = false,
    NoJumpCD = false,
    NoRadiation = false,
    InstantPrompt = false,
    InstantVest = false,
    InstantHeal = false,
    InstantVitamins = false,
    InstantGear = false,
    AutoAdrenaline = false,
    AutoHealOrb = false,
    AutoHealDrinks = false,
    AutoHealThreshold = 70,
    AutoHealPriority1 = "Medkit",
    AutoHealPriority2 = "Witches Brew",
    AutoHealPriority3 = "REDBLOX",
    AutoHealPriority4 = "Energy",
    AutoHealPriority5 = "Bloxy Cola",
    HazardAlerts = false,
    SpecialRoundHUD = false,
    -- Combat (Melee & Ranged)
    MeleeAura = false,
    KillAuraMode = "Hitbox Touch",
    MeleeRate = 5.00,
    MeleeRange = 150,
    MeleeAutoEquip = false,
    MeleeMultiSwap = false,
    MeleeMultiSwapWeapons = {},
    AutoStunHumanoidPSR = false,
    AutoParry = false,
    AutoParryRange = 35,
    FastMelee = false,
    AutoEvade = false,
    AutoEvadeDist = 100,
    GunMods = false,
    SilentAim = false,
    InstantReload = false,
    AutoAssist = false,
    AutoKillWraith = false,
    RunAndGun = false,
    Multishot = false,
    MultishotCount = 1,
    InstantOrbEerie = false,
    NoEquipDelay = false,
    -- ESP & Radar
    WraithESP = false,
    WraithBoxESP = false,
    WraithTracers = false,
    WraithRGB = false,
    WraithRGBSpeed = 0.45,
    WraithColor = Color3.fromRGB(255, 45, 45),
    TPWarningESP = false,
    PlayerESP = false,
    PlayerBoxESP = false,
    PlayerTracers = false,
    PlayerRGB = false,
    PlayerColor = Color3.fromRGB(80, 200, 255),
    ScrapESP = false,
    ScrapBoxESP = false,
    ScrapTracers = false,
    ScrapRGB = false,
    ScrapColor = Color3.fromRGB(255, 210, 65),
    ValuableScrapESPOnly = false,
    ValuableScrapMinPoints = 4000,
    GiftESP = false,
    GiftBoxESP = false,
    GiftTracers = false,
    GiftRGB = false,
    GiftRarityColor = true,
    GiftColor = Color3.fromRGB(255, 75, 225),
    OrbESP = false,
    OrbBoxESP = false,
    OrbTracers = false,
    OrbRGB = false,
    OrbColor = Color3.fromRGB(0, 235, 255),
    KeenEyeUnlock = false,
    -- Auto-Farm Scraps & Orbs
    AutoScraps = false,
    AutoScrapTypes = {
        ["Rusty Scrap"] = true,
        ["Wet Scrap"] = true,
        ["Metal Scrap"] = true,
        ["Golden Scrap"] = true,
        ["Diamond Scrap"] = true,
        ["Depressed Scrap"] = true,
        ["Emerald Scrap"] = true,
        ["Windy Scrap"] = true,
        ["Lightning Scrap"] = true,
        ["Godly Scrap"] = true,
        ["Cursed Scrap"] = true,
        ["Other / Weather Scraps"] = true,
    },
    AutoOrb = false,
    AutoPutOrb = false,
    AutoPutOrbTypes = { ["Orb of Wind"] = true },
    AutoLoot = false,
    AutoLootItems = false,
    AntiLootAnchor = false,
    AutoSkipDay = false,
    SmartLootPriority = false,
    SkipLowScraps = false,
    SkipScrapsMinPoints = 25,
    -- Auto-Buy Shop & Calculator
    BuyItems = {},
    BuyWeapons = {},
    BuyVests = {},
    AutoBuyTrigger = false,
    StopFarmOnBuy = true,
    -- Movement (Adonis Bypassed)
    Fly = false,
    FlySpeed = 65,
    Noclip = false,
    InfJump = false,
    ClickTP = false,
    SpeedEnabled = false,
    WalkSpeed = 32,
    JumpEnabled = false,
    JumpPower = 50,
    -- Visuals / Misc / Observe / Telegram / Staff
    FullBright = false,
    NoFog = false,
    ClearBlur = false,
    NoCamShake = false,
    AntiAFK = false,
    Freecam = false,
    FreecamSpeed = 80,
    SpectateBoss = false,
    SpectatePlayer = "None",
    TgNotify = false,
    TgBotToken = "",
    TgChatId = "",
    StaffDetector = false,
    StaffAutoHop = false,
    StaffLegitSwitch = false,
    LuckHunter = false,
    MinLuckPct = 200,
    MaxNightTimer = 300,
}

local sessionStats = HttpService:JSONDecode("{}")
sessionStats.startTime = os.clock()
sessionStats.nights = 0
sessionStats.scraps = 0
sessionStats.specials = 0
sessionStats.lastSpecial = "None"
sessionStats._lastSpecAt = 0

local conns = {}
local function track(c)
    table.insert(conns, c)
    return c
end
local alive = true
local isAutoAssisting = false
local LibraryRef = nil

-- === SAFE MODULE REQUIRES ===
local RemoteMessenger, StaminaMod, BatteriesMod, NightVisionMod, LanternMod, DarkeyeMod, _TrackerMod
local SprintMod, ConfigsMod, RangedMod, CastObjectMod, VestMod, HealerMod, VitaminsMod
local CursorManagerMod, BackpackMod, AbilitiesMod, CursedLinkMod, BlockVFXMod, ToolHandlerMod
local EerieMod, FrostOrbMod, OrbMod, GearToolMod, GearMod, RumbleMod, ShopMod, MythicShopMod

pcall(function() RemoteMessenger = require(ReplicatedStorage.Util.RemoteMessenger) end)
pcall(function() StaminaMod = require(ReplicatedStorage.Modules.UIbased.Stamina) end)
pcall(function() BatteriesMod = require(ReplicatedStorage.Modules.UIbased.Batteries) end)
pcall(function() NightVisionMod = require(ReplicatedStorage.Modules.Gear.gears["Night Vision"]) end)
pcall(function() LanternMod = require(ReplicatedStorage.Modules.Gear.gears.Lantern) end)
pcall(function() DarkeyeMod = require(ReplicatedStorage.Modules.Gear.gears.Darkeye) end)
pcall(function() _TrackerMod = require(ReplicatedStorage.Modules.Gear.tracker) end)
pcall(function() SprintMod = require(ReplicatedStorage.Modules.Sprint) end)
pcall(function() ConfigsMod = require(ReplicatedStorage.Modules.Configs) end)
pcall(function() ToolHandlerMod = require(ReplicatedStorage.Modules.ToolHandler) end)
pcall(function() RangedMod = require(ReplicatedStorage.Modules.ToolHandler.tools.Ranged) end)
pcall(function() CastObjectMod = require(ReplicatedStorage.Modules.VFX.casting.castObject) end)
pcall(function() VestMod = require(ReplicatedStorage.Modules.ToolHandler.tools.Vest) end)
pcall(function() HealerMod = require(ReplicatedStorage.Modules.ToolHandler.tools.Healer) end)
pcall(function() VitaminsMod = require(ReplicatedStorage.Modules.ToolHandler.tools.Vitamins) end)
pcall(function() EerieMod = require(ReplicatedStorage.Modules.ToolHandler.tools.eerie) end)
pcall(function() FrostOrbMod = require(ReplicatedStorage.Modules.ToolHandler.tools["Frost Orb"]) end)
pcall(function() OrbMod = require(ReplicatedStorage.Modules.ToolHandler.tools.Orb) end)
pcall(function() GearToolMod = require(ReplicatedStorage.Modules.ToolHandler.tools.Gear) end)
pcall(function() GearMod = require(ReplicatedStorage.Modules.Gear) end)
pcall(function() CursorManagerMod = require(ReplicatedStorage.Modules.FPS.cursorManager) end)
pcall(function() BackpackMod = require(ReplicatedStorage.Modules.UIbased.backpack) end)
pcall(function() AbilitiesMod = require(ReplicatedStorage.Modules.UIbased.abilities) end)
pcall(function() CursedLinkMod = require(ReplicatedStorage.Modules.VFX.CursedLink) end)
pcall(function() BlockVFXMod = require(ReplicatedStorage.Modules.UIbased.abilities.ability_VFX.Block) end)
pcall(function() RumbleMod = require(ReplicatedStorage.Modules.VFX.Rumble) end)
pcall(function() ShopMod = require(ReplicatedStorage.Modules.UIbased.Shop) end)
pcall(function() MythicShopMod = require(ReplicatedStorage.Modules.UIbased.mythicShop) end)

local function getChar()
    local c = lp.Character
    if not c then return nil, nil, nil end
    return c, c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
end


local function getMonsters()
    local list = {}
    local seen = {}
    local st = workspace:FindFirstChild("Storage")
    local function add(m)
        if m and m:IsA("Model") and not seen[m] and not Players:GetPlayerFromCharacter(m) then
            if not m:IsDescendantOf(workspace) or (st and m:IsDescendantOf(st)) then
                return
            end
            local hum = m:FindFirstChildOfClass("Humanoid")
            local head = m:FindFirstChild("Head")
            local hrp = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart or head or m:FindFirstChildWhichIsA("BasePart")
            if hum and hum.Health > 0 and hrp then
                seen[m] = true
                table.insert(list, { Model = m, Hum = hum, Part = hrp, Head = head or hrp })
            end
        end
    end
    local vals = ReplicatedStorage:FindFirstChild("Values")
    local wObj = vals and vals:FindFirstChild("Wraith")
    if wObj and wObj.Value then add(wObj.Value) end
    local ents = workspace:FindFirstChild("Entities")
    if ents then
        for _, e in ipairs(ents:GetChildren()) do add(e) end
    end
    for _, npc in ipairs(CollectionService:GetTagged("NPC")) do add(npc) end
    return list
end

local function getNearestMonster()
    local _, _, hrp = getChar()
    local monsters = getMonsters()
    if #monsters == 0 then return nil end
    if not hrp then return monsters[1] end
    local myPos = hrp.Position
    local best, bestDist = nil, math.huge
    for _, info in ipairs(monsters) do
        local d = (info.Part.Position - myPos).Magnitude
        if d < bestDist then
            bestDist = d
            best = info
        end
    end
    return best, bestDist
end

-- === 1. HOOKS (SILENT AIM + WALLBANG, INSTANT VEST/HEAL/VITAMINS, NO CAM SHAKE) ===
if BlockVFXMod and type(BlockVFXMod.begin) == "function" then
    if not getgenv()._Wraith_OrigBlockBegin then
        getgenv()._Wraith_OrigBlockBegin = BlockVFXMod.begin
    end
    local origBlockBegin = getgenv()._Wraith_OrigBlockBegin
    BlockVFXMod.begin = function(plr, ...)
        if alive and plr == lp and cfg.SpeedEnabled then
            return
        end
        return origBlockBegin(plr, ...)
    end
end

if VestMod and type(VestMod.Use) == "function" then
    if not getgenv()._Wraith_OrigVestUse then
        getgenv()._Wraith_OrigVestUse = VestMod.Use
    end
    local origVestUse = getgenv()._Wraith_OrigVestUse
    VestMod.Use = function(self, ...)
        if alive and cfg.InstantVest and RemoteMessenger then
            local char = lp.Character
            if char then
                if char:GetAttribute("wearingVest") then
                    RemoteMessenger.SendServer("removeVest")
                    return
                elseif self and self.tool then
                    RemoteMessenger.SendServer("useVest", self.tool)
                    return
                end
            end
        end
        return origVestUse(self, ...)
    end
end

if HealerMod and type(HealerMod.Use) == "function" then
    if not getgenv()._Wraith_OrigHealerUse then
        getgenv()._Wraith_OrigHealerUse = HealerMod.Use
    end
    local origHealerUse = getgenv()._Wraith_OrigHealerUse
    HealerMod.Use = function(self, tool, ...)
        if alive and cfg.InstantHeal and RemoteMessenger then
            local char = lp.Character
            local t = tool or (self and self.tool) or (char and char:FindFirstChildOfClass("Tool"))
            if t then
                RemoteMessenger.SendServer("bandage", t)
                RemoteMessenger.SendServer("heal", t)
                return
            end
        end
        return origHealerUse(self, tool, ...)
    end
end

if VitaminsMod and type(VitaminsMod.Use) == "function" then
    if not getgenv()._Wraith_OrigVitaminsUse then
        getgenv()._Wraith_OrigVitaminsUse = VitaminsMod.Use
    end
    local origVitaminsUse = getgenv()._Wraith_OrigVitaminsUse
    VitaminsMod.Use = function(self, tool, ...)
        if alive and cfg.InstantVitamins and RemoteMessenger then
            local char = lp.Character
            local t = tool or (self and self.tool)
            if char and t then
                if char:GetAttribute("vitaminBoost") and not t:GetAttribute("is_vile") then
                    return
                end
                if char:GetAttribute("vileBoost") and t:GetAttribute("is_vile") then
                    return
                end
                local okCD, ready = pcall(function() return self:checkCD() end)
                if okCD and ready then
                    local dur = t:GetAttribute("duration") or 0
                    local cd = cfg.NoCooldowns and 0 or ((t:GetAttribute("cooldown") or 20) + dur)
                    if BackpackMod and type(BackpackMod.getSlotFromTool) == "function" then
                        local slot = BackpackMod.getSlotFromTool(t)
                        if slot and type(slot.setCooldown) == "function" then
                            pcall(slot.setCooldown, slot, cd)
                        end
                    end
                    if StaminaMod and type(StaminaMod.getINFStaminaTime) == "function" and type(StaminaMod.Vitamins) == "function" then
                        pcall(function()
                            StaminaMod.Vitamins(StaminaMod.getINFStaminaTime() + dur)
                        end)
                    end
                    RemoteMessenger.SendServer("drink", t)
                    RemoteMessenger.SendServer("useVitamin", t)
                    return
                end
            end
        end
        return origVitaminsUse(self, tool, ...)
    end
end

local hookedCursorObj = nil
if CursorManagerMod and type(CursorManagerMod.getCursor) == "function" then
    local ok, cur = pcall(CursorManagerMod.getCursor)
    if ok and type(cur) == "table" and type(cur.Shove) == "function" then
        hookedCursorObj = cur
        if not getgenv()._Wraith_OrigCursorShove then
            getgenv()._Wraith_OrigCursorShove = cur.Shove
        end
        local origShove = getgenv()._Wraith_OrigCursorShove
        cur.Shove = function(self, ...)
            if alive and cfg.NoCamShake then
                return
            end
            return origShove(self, ...)
        end
    end
end

local hookedRumbleShake = nil
if RumbleMod and type(RumbleMod.getShake) == "function" then
    local okR, rShake = pcall(RumbleMod.getShake)
    if okR and type(rShake) == "table" then
        hookedRumbleShake = rShake
        local dummyShakeInst = {
            StartFadeOut = function() end,
            SetScaleMagnitude = function() end,
            SetScaleRoughness = function() end,
            PositionInfluence = Vector3.zero,
            RotationInfluence = Vector3.zero,
        }
        for _, fnName in ipairs({ "Shake", "ShakeOnce", "ShakeSustain" }) do
            if type(rShake[fnName]) == "function" then
                local gk = "_Wraith_OrigRumble_" .. fnName
                if not getgenv()[gk] then getgenv()[gk] = rShake[fnName] end
                local origFn = getgenv()[gk]
                rShake[fnName] = function(self, ...)
                    if alive and cfg.NoCamShake then
                        return dummyShakeInst
                    end
                    return origFn(self, ...)
                end
            end
        end
    end
end

if EerieMod and type(EerieMod.Use) == "function" then
    if not getgenv()._Wraith_OrigEerieUse then
        getgenv()._Wraith_OrigEerieUse = EerieMod.Use
    end
    local origEerieUse = getgenv()._Wraith_OrigEerieUse
    EerieMod.Use = function(self, ...)
        if alive and cfg.InstantOrbEerie and self and self.tool and RemoteMessenger then
            task.spawn(function()
                local dir = Vector3.new(0, 0, -1)
                local target = getNearestMonster()
                local targetPart = target and (target.Head or target.Part)
                local _, _, hrp = getChar()
                if targetPart and hrp then
                    local delta = targetPart.Position - hrp.Position
                    if delta.Magnitude > 0.01 then dir = delta.Unit end
                elseif CursorManagerMod and type(CursorManagerMod.getCursor) == "function" then
                    local okC, cur = pcall(CursorManagerMod.getCursor)
                    if okC and cur and type(cur.getCursorDirection) == "function" then
                        local okD, cd = pcall(function() return cur:getCursorDirection() end)
                        if okD and cd and cd.Direction then dir = cd.Direction end
                    end
                end
                local okR, resCD = pcall(RemoteMessenger.GetFromServer, "throwEerie", self.tool, dir)
                if okR and resCD and not cfg.NoCooldowns and BackpackMod and type(BackpackMod.getSlotFromTool) == "function" then
                    local slot = BackpackMod.getSlotFromTool(self.tool)
                    if slot and type(slot.setCooldownData) == "function" then
                        pcall(slot.setCooldownData, slot, resCD, self.tool:GetAttribute("global_cd") or 1)
                    end
                end
            end)
            return
        end
        return origEerieUse(self, ...)
    end
end

if FrostOrbMod and type(FrostOrbMod.Use) == "function" then
    if not getgenv()._Wraith_OrigFrostOrbUse then
        getgenv()._Wraith_OrigFrostOrbUse = FrostOrbMod.Use
    end
    local origFrostOrbUse = getgenv()._Wraith_OrigFrostOrbUse
    FrostOrbMod.Use = function(self, ...)
        if alive and cfg.InstantOrbEerie and self and self.tool and RemoteMessenger then
            task.spawn(function()
                local okR, _, v4, v5 = pcall(RemoteMessenger.GetFromServer, "frostOrbACTIVATE", self.tool)
                if okR and v4 and v5 and not cfg.NoCooldowns and BackpackMod and type(BackpackMod.getSlotFromTool) == "function" then
                    local slot = BackpackMod.getSlotFromTool(self.tool)
                    if slot and type(slot.setCooldownData) == "function" then
                        pcall(slot.setCooldownData, slot, v4, v5)
                    end
                end
            end)
            return
        end
        return origFrostOrbUse(self, ...)
    end
end

if OrbMod and type(OrbMod.Use) == "function" then
    if not getgenv()._Wraith_OrigOrbUse then
        getgenv()._Wraith_OrigOrbUse = OrbMod.Use
    end
    local origOrbUse = getgenv()._Wraith_OrigOrbUse
    OrbMod.Use = function(self, ...)
        if alive and cfg.InstantOrbEerie and self and self.mockOrb and RemoteMessenger then
            RemoteMessenger.SendServer("ACTIVATE_ORB", self.mockOrb)
            return
        end
        return origOrbUse(self, ...)
    end
end

if GearToolMod and type(GearToolMod.Use) == "function" then
    if not getgenv()._Wraith_OrigGearToolUse then
        getgenv()._Wraith_OrigGearToolUse = GearToolMod.Use
    end
    local origGearToolUse = getgenv()._Wraith_OrigGearToolUse
    GearToolMod.Use = function(self, tool, ...)
        if alive and cfg.InstantGear and RemoteMessenger then
            local char = lp.Character
            local t = tool or (self and self.tool) or (char and char:FindFirstChildOfClass("Tool"))
            if char and t then
                local tid = t:GetAttribute("id")
                local hasEquipped = GearMod and type(GearMod.hasID) == "function" and GearMod.hasID(tid)
                if not hasEquipped then
                    RemoteMessenger.SendServer("wearGear", t)
                    return
                else
                    local charge = cfg.InfBatteries and 100 or nil
                    if not charge and GearMod and type(GearMod.hasGear) == "function" then
                        local g = GearMod.hasGear(char:GetAttribute("wearingGear") or "none")
                        local bat = g and g.class and (g.class.batteries or (g.class.NVclass and g.class.NVclass.batteries))
                        if bat then charge = bat.currentCharge end
                    end
                    RemoteMessenger.SendServer("removeGear", charge)
                    return
                end
            end
        end
        return origGearToolUse(self, tool, ...)
    end
end

if ToolHandlerMod and type(ToolHandlerMod.use) == "function" then
    if not getgenv()._Wraith_OrigToolHandlerUse then
        getgenv()._Wraith_OrigToolHandlerUse = ToolHandlerMod.use
    end
    local origTHUse = getgenv()._Wraith_OrigToolHandlerUse
    local equipDelayUvIdx = nil
    if debug and debug.getupvalues then
        for idx, uv in pairs(debug.getupvalues(origTHUse)) do
            if type(uv) == "boolean" then
                equipDelayUvIdx = idx
                break
            end
        end
    end
    ToolHandlerMod.use = function(action, ...)
        if alive and (cfg.NoEquipDelay or cfg.FastMelee or cfg.MeleeAutoEquip) and debug and debug.setupvalue and equipDelayUvIdx then
            pcall(debug.setupvalue, origTHUse, equipDelayUvIdx, false)
        end
        local wasExec = getthreadidentity and getthreadidentity() >= 6
        local res = { origTHUse(action, ...) }
        if wasExec and setthreadidentity then
            pcall(setthreadidentity, 2)
            pcall(setthreadidentity, 8)
        end
        return table.unpack(res)
    end
end

do
    if StaminaMod and type(StaminaMod.Deplete) == "function" then
        if not getgenv()._Wraith_OrigStaminaDeplete then
            getgenv()._Wraith_OrigStaminaDeplete = StaminaMod.Deplete
        end
        local origDeplete = getgenv()._Wraith_OrigStaminaDeplete
        StaminaMod.Deplete = function(...)
            if alive and cfg.InfStamina then return end
            return origDeplete(...)
        end
    end
end

if CastObjectMod and type(CastObjectMod.GetSpread) == "function" then
    if not getgenv()._Wraith_OrigGetSpread then
        getgenv()._Wraith_OrigGetSpread = CastObjectMod.GetSpread
    end
    local origGetSpread = getgenv()._Wraith_OrigGetSpread
    CastObjectMod.GetSpread = function(dir, minS, maxS)
        if alive and (cfg.SilentAim or isAutoAssisting) then
            local char = lp.Character
            local tool = char and char:FindFirstChildOfClass("Tool")
            local barrel = tool and tool:FindFirstChild("Barrel")
            local target = getNearestMonster()
            local targetPart = target and (target.Head or target.Part)
            if barrel and targetPart then
                return (targetPart.Position - barrel.Position).Unit
            end
        end
        return origGetSpread(dir, minS, maxS)
    end
end

if RemoteMessenger then
    if type(RemoteMessenger.SendServerUnreliable) == "function" then
        if not getgenv()._Wraith_OrigSendUnreliable then
            getgenv()._Wraith_OrigSendUnreliable = RemoteMessenger.SendServerUnreliable
        end
        local origSendUnreliable = getgenv()._Wraith_OrigSendUnreliable
        RemoteMessenger.SendServerUnreliable = function(ev, ...)
            if alive and cfg.InfBatteries and ev == "nightvsiont" then
                local args = { ... }
                args[2] = 100
                return origSendUnreliable(ev, unpack(args))
            end
            return origSendUnreliable(ev, ...)
        end
    end
end

-- === 2. INFINITE NIGHT VISION, LANTERN & DARKEYE UPGRADE + NO COOLDOWNS (ZERO-LAG) ===
if BatteriesMod and type(BatteriesMod.update) == "function" then
    if not getgenv()._Wraith_OrigBatUpdate then
        getgenv()._Wraith_OrigBatUpdate = BatteriesMod.update
    end
    local origBatUpdate = getgenv()._Wraith_OrigBatUpdate
    BatteriesMod.update = function(self, dt, pause)
        if alive and cfg.InfBatteries then
            local maxC = self.maxCharge or 100
            self.currentCharge = maxC
            self.previousCharge = maxC
            self.deplete = 0
            return
        end
        return origBatUpdate(self, dt, pause)
    end
end

if NightVisionMod and type(NightVisionMod.update) == "function" then
    if not getgenv()._Wraith_OrigNVUpdate then
        getgenv()._Wraith_OrigNVUpdate = NightVisionMod.update
    end
    local origNVUpdate = getgenv()._Wraith_OrigNVUpdate
    NightVisionMod.update = function(self, dt)
        if alive then
            if cfg.InfBatteries then
                self.outOfBatteries = false
                self.chargeCooldown = 0
                if self.batteries then
                    local maxC = self.batteries.maxCharge or 100
                    self.batteries.currentCharge = maxC
                    self.batteries.previousCharge = maxC
                    self.batteries.deplete = 0
                end
            end
            if cfg.NVUpgrade then
                self.immune = true
                self.foreverTracker = true
                if not self.hasTracker and type(self.enableTracker) == "function" then
                    pcall(self.enableTracker, self, true)
                end
                if self.trackerObj then
                    self.trackerObj.maxTrackerStuds = 1000
                    self.trackerObj.cooldown = 0.6
                end
            end
        end
        return origNVUpdate(self, dt)
    end
end

if LanternMod and type(LanternMod.update) == "function" then
    if not getgenv()._Wraith_OrigLanternUpdate then
        getgenv()._Wraith_OrigLanternUpdate = LanternMod.update
    end
    local origLanternUpdate = getgenv()._Wraith_OrigLanternUpdate
    LanternMod.update = function(self, dt)
        if alive and cfg.LanternDarkeyeUpgrade then
            if self.outOfBatteries ~= nil then self.outOfBatteries = false end
            if self.chargeCooldown ~= nil then self.chargeCooldown = 0 end
            if self.fuel ~= nil then self.fuel = self.maxFuel or 100 end
            if self.batteries then
                local maxC = self.batteries.maxCharge or 100
                self.batteries.currentCharge = maxC
                self.batteries.previousCharge = maxC
                self.batteries.deplete = 0
            end
            if self.light and typeof(self.light) == "Instance" and self.light:IsA("Light") then
                self.light.Range = math.max(self.light.Range, 60)
                self.light.Brightness = math.max(self.light.Brightness, 2.5)
            end
        end
        return origLanternUpdate(self, dt)
    end
end

if DarkeyeMod and type(DarkeyeMod.update) == "function" then
    if not getgenv()._Wraith_OrigDarkeyeUpdate then
        getgenv()._Wraith_OrigDarkeyeUpdate = DarkeyeMod.update
    end
    local origDarkeyeUpdate = getgenv()._Wraith_OrigDarkeyeUpdate
    DarkeyeMod.update = function(self, dt)
        if alive and cfg.LanternDarkeyeUpgrade then
            if self.outOfBatteries ~= nil then self.outOfBatteries = false end
            if self.chargeCooldown ~= nil then self.chargeCooldown = 0 end
            self.immune = true
            self.foreverTracker = true
            if self.batteries then
                local maxC = self.batteries.maxCharge or 100
                self.batteries.currentCharge = maxC
                self.batteries.previousCharge = maxC
                self.batteries.deplete = 0
            end
            if self.trackerObj then
                self.trackerObj.maxTrackerStuds = 1000
                self.trackerObj.cooldown = 0.6
            end
        end
        return origDarkeyeUpdate(self, dt)
    end
end

local function refillActiveGogglesInGC()
    if not getgc then return end
    pcall(function()
        for _, v in ipairs(getgc(true)) do
            if type(v) == "table" then
                if rawget(v, "currentCharge") ~= nil and rawget(v, "maxCharge") ~= nil then
                    v.currentCharge = v.maxCharge or 100
                    v.previousCharge = v.currentCharge
                end
                if rawget(v, "outOfBatteries") ~= nil and (rawget(v, "goggles") ~= nil or rawget(v, "lantern") ~= nil or rawget(v, "darkeye") ~= nil) then
                    v.outOfBatteries = false
                    if cfg.NVUpgrade or cfg.LanternDarkeyeUpgrade then
                        v.immune = true
                        v.foreverTracker = true
                    end
                end
            end
        end
    end)
end
if cfg.InfBatteries or cfg.NVUpgrade or cfg.LanternDarkeyeUpgrade then
    refillActiveGogglesInGC()
end

local cachedAbilityObjs = {}
local function refreshAbilityCache()
    table.clear(cachedAbilityObjs)
    local seen = {}
    if AbilitiesMod and type(AbilitiesMod.getAbility) == "function" and debug and debug.getupvalues then
        pcall(function()
            for _, uv in pairs(debug.getupvalues(AbilitiesMod.getAbility)) do
                if type(uv) == "table" then
                    for _, entry in pairs(uv) do
                        if type(entry) == "table" and rawget(entry, "cooldown") ~= nil and not seen[entry] then
                            seen[entry] = true
                            table.insert(cachedAbilityObjs, entry)
                        end
                    end
                end
            end
        end)
    end
    if #cachedAbilityObjs == 0 and getgc then
        pcall(function()
            for _, v in ipairs(getgc(true)) do
                if type(v) == "table" and rawget(v, "cooldown") ~= nil and rawget(v, "zero") ~= nil and rawget(v, "ui") ~= nil and not seen[v] then
                    seen[v] = true
                    table.insert(cachedAbilityObjs, v)
                end
            end
        end)
    end
end
track(lp.CharacterAdded:Connect(function()
    task.delay(1, refreshAbilityCache)
end))

local function clearClientCooldowns()
    if not cfg.NoCooldowns then return end
    if #cachedAbilityObjs == 0 then
        refreshAbilityCache()
    end
    local char = lp.Character
    local bp = lp:FindFirstChild("Backpack")
    local function resetTools(parent)
        if not parent then return end
        for _, t in ipairs(parent:GetChildren()) do
            if t:IsA("Tool") then
                if t:GetAttribute("isSwinging") then
                    t:SetAttribute("isSwinging", false)
                end
                if BackpackMod and type(BackpackMod.getSlotFromTool) == "function" then
                    local slot = BackpackMod.getSlotFromTool(t)
                    if slot then
                        if type(slot.setCooldownData) == "function" and (slot.cooldown or 0) > 0 then
                            pcall(slot.setCooldownData, slot, 0, 0)
                        elseif type(slot.setCooldown) == "function" then
                            pcall(slot.setCooldown, slot, 0)
                        end
                    end
                end
            end
        end
    end
    resetTools(char)
    resetTools(bp)
    for _, v in ipairs(cachedAbilityObjs) do
        if type(v.cooldown) == "number" and v.cooldown > 0 then
            v.cooldown = 0
        end
        if v.onCooldown == true then
            v.onCooldown = false
        end
    end
    if setthreadidentity then pcall(setthreadidentity, 2); pcall(setthreadidentity, 8) end
end

-- === 3. FREE KEEN EYE GAMEPASS ===
if ConfigsMod and type(ConfigsMod.getConfigValue) == "function" then
    if not getgenv()._Wraith_OrigGetCfgVal then
        getgenv()._Wraith_OrigGetCfgVal = ConfigsMod.getConfigValue
    end
    local origGetCfgVal = getgenv()._Wraith_OrigGetCfgVal
    ConfigsMod.getConfigValue = function(name, ...)
        if alive and cfg.KeenEyeUnlock and name == "keeneye" then
            return true
        end
        return origGetCfgVal(name, ...)
    end
end

local function triggerFreeKeenEye()
    if not RemoteMessenger or not debug or not debug.getupvalues then return end
    pcall(function()
        for _, uv in pairs(debug.getupvalues(RemoteMessenger.AddListener)) do
            if type(uv) == "table" then
                for _, entry in pairs(uv) do
                    if type(entry) == "table" and entry.Command == "startKeenEye" and type(entry.Callback) == "function" then
                        task.spawn(entry.Callback)
                    end
                end
            end
        end
    end)
end
if cfg.KeenEyeUnlock then triggerFreeKeenEye() end

-- === 4. ANTI-DEBUFF / ANTI-CONTROL ===
local antiDebuff = HttpService:JSONDecode("{}")
antiDebuff.hazardMeta = {}
antiDebuff.hazardDispatch = nil
antiDebuff.lastHazardTime = {}
antiDebuff.lastMeleeHitAt = 0
do
    local StarterGui = game:GetService("StarterGui")
    local SoundService = game:GetService("SoundService")
    local MuffleMod, UIGlitchMod, UIEnragedMod
    pcall(function() MuffleMod = require(ReplicatedStorage.Util.Muffle) end)
    pcall(function() UIGlitchMod = require(ReplicatedStorage.Modules.VFX.UI_Glitch) end)
    pcall(function() UIEnragedMod = require(ReplicatedStorage.Modules.VFX.UI_ENRAGED) end)

    local blockedClientCommands = {
        deafening = true,
        DEPRAVITY_GLITCH = true,
        GLITCH = true,
        startSnowstorm = true,
        vfx_charge = true,
        FROSBITE_ALTER = true,
        brave_blade = true,
        astralite_boom = true,
        astralite_death = true,
        astralite_rage_warning = true,
        astralite_warning1 = true,
        typhoon_warning = true,
        frozen_warning = true,
        hades_skill_target = true,
        v01d_warning1 = true,
        LMS_DESPAIR_INTRO = true,
        LMS_DESPAIR_INTRO_SPECTATE = true,
    }

    local throttledClientCommands = {
        hitVFX = 0.08,
        hitmarker = 0.06,
    }
    local lastThrottleAt = {}

    local wrapRunToken = tostring({})
    local wrappedRemoteEntries = {}

    local function wrapRemoteListeners()
        if not RemoteMessenger or not debug or not debug.getupvalues then return end
        pcall(function()
            for _, uv in pairs(debug.getupvalues(RemoteMessenger.AddListener)) do
                if type(uv) == "table" then
                    for _, entry in pairs(uv) do
                        if type(entry) == "table" and type(entry.Command) == "string" and type(entry.Callback) == "function" then
                            local cmd = entry.Command
                            if (blockedClientCommands[cmd] or antiDebuff.hazardMeta[cmd] or throttledClientCommands[cmd]) and entry._c4Token ~= wrapRunToken then
                                if type(entry._c4OrigCb) ~= "function" then
                                    entry._c4OrigCb = entry.Callback
                                end
                                entry._c4Token = wrapRunToken
                                table.insert(wrappedRemoteEntries, entry)
                                local origCb = entry._c4OrigCb
                                entry.Callback = function(...)
                                    if alive then
                                        local hm = antiDebuff.hazardMeta[cmd]
                                        if hm and cfg.HazardAlerts and antiDebuff.hazardDispatch then
                                            local now = os.clock()
                                            if (now - (antiDebuff.lastHazardTime[cmd] or 0)) > 0.25 then
                                                antiDebuff.lastHazardTime[cmd] = now
                                                pcall(antiDebuff.hazardDispatch, hm[1], hm[2], hm[3])
                                            end
                                        end
                                        if blockedClientCommands[cmd] and cfg.AntiDebuff then
                                            return
                                        end
                                        local thMin = throttledClientCommands[cmd]
                                        if thMin and cfg.MeleeAura and (tonumber(cfg.MeleeRate) or 0) > 20 then
                                            local now = os.clock()
                                            if (now - (lastThrottleAt[cmd] or 0)) < thMin then
                                                return
                                            end
                                            lastThrottleAt[cmd] = now
                                        end
                                    end
                                    return origCb(...)
                                end
                            end
                        end
                    end
                end
            end
        end)
    end
    antiDebuff.wrapRemoteListeners = wrapRemoteListeners
    wrapRemoteListeners()

    if CursedLinkMod and type(CursedLinkMod.OnceCursed) == "function" then
        if not getgenv()._Wraith_OrigOnceCursed then
            getgenv()._Wraith_OrigOnceCursed = CursedLinkMod.OnceCursed
        end
        local origOnceCursed = getgenv()._Wraith_OrigOnceCursed
        CursedLinkMod.OnceCursed = function(...)
            if alive and cfg.AntiDebuff then return end
            return origOnceCursed(...)
        end
    end

    if MuffleMod and type(MuffleMod.change) == "function" then
        if not getgenv()._Wraith_OrigMuffleChange then
            getgenv()._Wraith_OrigMuffleChange = MuffleMod.change
        end
        local origMuffleChange = getgenv()._Wraith_OrigMuffleChange
        MuffleMod.change = function(...)
            if alive and cfg.AntiDebuff then
                return origMuffleChange(0, 0, 0, 0, 999)
            end
            return origMuffleChange(...)
        end
    end

    if UIGlitchMod and type(UIGlitchMod.enable) == "function" then
        if not getgenv()._Wraith_OrigUIGlitchEnable then
            getgenv()._Wraith_OrigUIGlitchEnable = UIGlitchMod.enable
        end
        local origUIGlitchEnable = getgenv()._Wraith_OrigUIGlitchEnable
        UIGlitchMod.enable = function(...)
            if alive and cfg.AntiDebuff then return end
            return origUIGlitchEnable(...)
        end
    end

    if UIEnragedMod and type(UIEnragedMod.enable) == "function" then
        if not getgenv()._Wraith_OrigUIEnragedEnable then
            getgenv()._Wraith_OrigUIEnragedEnable = UIEnragedMod.enable
        end
        local origUIEnragedEnable = getgenv()._Wraith_OrigUIEnragedEnable
        UIEnragedMod.enable = function(...)
            if alive and cfg.AntiDebuff then return end
            return origUIEnragedEnable(...)
        end
    end

    if BackpackMod and type(BackpackMod.enablingEquipping) == "function" then
        if not getgenv()._Wraith_OrigEnablingEquipping then
            getgenv()._Wraith_OrigEnablingEquipping = BackpackMod.enablingEquipping
        end
        local origEnablingEquipping = getgenv()._Wraith_OrigEnablingEquipping
        BackpackMod.enablingEquipping = function(state, ...)
            if alive and (cfg.AntiDebuff or cfg.NoEquipDelay or cfg.FastMelee or cfg.MeleeAutoEquip) and state == false then
                return origEnablingEquipping(true, ...)
            end
            return origEnablingEquipping(state, ...)
        end
    end

    if SprintMod and type(SprintMod.setModeFOV) == "function" then
        if not getgenv()._Wraith_OrigSetModeFOV then
            getgenv()._Wraith_OrigSetModeFOV = SprintMod.setModeFOV
        end
        local origSetModeFOV = getgenv()._Wraith_OrigSetModeFOV
        SprintMod.setModeFOV = function(ti, fov, ...)
            if alive and cfg.AntiDebuff then
                local cam = workspace.CurrentCamera
                if cam then cam:SetAttribute("modeFOV", nil) end
                return
            end
            return origSetModeFOV(ti, fov, ...)
        end
    end

    local blockedUnreliableCommands = {
        false_damage = true,
        damage = true,
        enraged_damage = true,
    }
    if RemoteMessenger and type(rawget(RemoteMessenger, "SendServerUnreliable")) == "function" then
        if not getgenv()._Wraith_OrigSendServerUnreliable then
            getgenv()._Wraith_OrigSendServerUnreliable = RemoteMessenger.SendServerUnreliable
        end
        local origSendUnreliable = getgenv()._Wraith_OrigSendServerUnreliable
        RemoteMessenger.SendServerUnreliable = function(cmd, ...)
            if alive and cfg.AntiDebuff and blockedUnreliableCommands[cmd] then
                return
            end
            return origSendUnreliable(cmd, ...)
        end
    end

    if not getgenv()._Wraith_OrigGazeHooks then
        getgenv()._Wraith_OrigGazeHooks = {}
    end
    local origGazeHooks = getgenv()._Wraith_OrigGazeHooks
    local hookedGazeModules = {}

    local function hookGazeModuleScript(ms)
        if not (ms and ms:IsA("ModuleScript") and ms.Name ~= "TEMPLATE!") then return end
        local ok, mod = pcall(require, ms)
        if not ok or type(mod) ~= "table" then return end
        local cl = rawget(mod, "checkLooking")
        local sc = rawget(mod, "showSCARYVFX")
        if type(cl) ~= "function" and type(sc) ~= "function" then return end

        local saved = origGazeHooks[ms]
        if not saved then
            saved = {
                mod = mod,
                checkLooking = type(cl) == "function" and cl or nil,
                showSCARYVFX = type(sc) == "function" and sc or nil,
            }
            origGazeHooks[ms] = saved
        else
            saved.mod = mod
        end
        hookedGazeModules[ms] = saved

        if saved.checkLooking then
            local origCheck = saved.checkLooking
            rawset(mod, "checkLooking", function(...)
                if alive and cfg.AntiDebuff then
                    return false
                end
                return origCheck(...)
            end)
        end
        if saved.showSCARYVFX then
            local origScary = saved.showSCARYVFX
            rawset(mod, "showSCARYVFX", function(state, ...)
                if alive and cfg.AntiDebuff and state then
                    return origScary(false, ...)
                end
                return origScary(state, ...)
            end)
        end
    end

    local function installGazeHooks()
        local modsFolder = ReplicatedStorage:FindFirstChild("Modules")
        local mvRoot = modsFolder and modsFolder:FindFirstChild("modeVFX")
        if not mvRoot then return end
        for _, child in ipairs(mvRoot:GetChildren()) do
            if child:IsA("ModuleScript") then
                hookGazeModuleScript(child)
            elseif child:IsA("Folder") then
                for _, sub in ipairs(child:GetChildren()) do
                    if sub:IsA("ModuleScript") then
                        hookGazeModuleScript(sub)
                    end
                end
            end
        end
    end
    installGazeHooks()

    local function resetActiveGazeDebuffs()
        for _, saved in pairs(hookedGazeModules) do
            local fn = saved.showSCARYVFX or rawget(saved.mod, "showSCARYVFX")
            if type(fn) == "function" then
                pcall(fn, false)
            end
        end
        local st = workspace:FindFirstChild("Storage")
        local audios = st and st:FindFirstChild("Audios")
        local modeSfx = audios and audios:FindFirstChild("modeSFX")
        if modeSfx then
            for _, sfxName in ipairs({ "whispers", "EnragedTrueEntityStare" }) do
                local sfx = modeSfx:FindFirstChild(sfxName)
                if sfx and sfx:IsA("Sound") and sfx.IsPlaying then
                    pcall(function() sfx:Stop() end)
                end
            end
        end
    end

    local debuffLightingZeroBlur = {
        deafeningBlur = true,
        damaged = true,
    }
    local debuffLightingDisable = {
        F_SnowStormBlur = true,
        F_SnowStormCC = true,
        SCREETCH = true,
        black_flash = true,
        fb = true,
        Color1 = true,
        gsr = true,
        gsr2 = true,
        IF1 = true,
        IF2 = true,
        IF3 = true,
        IF4 = true,
    }
    local debuffModeVfxNames = {
        frostbite = true,
        frostbite2 = true,
        Flash = true,
        Flash1 = true,
        Flash2 = true,
        FLASH = true,
        GIVEITYOURALL = true,
        DESPAIR_CUTSCENE = true,
        SNOW_CUTSCENE = true,
        TV_BARS = true,
        haint_text = true,
        DarknessText = true,
        LightsOutText = true,
        LightsOutText2 = true,
        VisionTressorText = true,
        VisionTressorText2 = true,
        LightsOutWarning = true,
        VisionTressorWarning = true,
        despair_noise = true,
        blackFlashFrame = true,
        glitch = true,
        GLITCH = true,
        DEPRAVITY_GLITCH = true,
    }

    local function isDebuffGuiName(name)
        if debuffModeVfxNames[name] then return true end
        if string.sub(name, 1, 6) == "noise_" then return true end
        if string.sub(name, 1, 9) == "vignette_" then return true end
        if string.sub(name, 1, 9) == "frostbite" then return true end
        if string.sub(name, 1, 17) == "EnragedUnderworld" then return true end
        return false
    end

    local function clearModeVfxContainer(container)
        if not container then return end
        for _, child in ipairs(container:GetChildren()) do
            if isDebuffGuiName(child.Name) then
                if child:IsA("GuiObject") and child.Visible then
                    child.Visible = false
                elseif child:IsA("Sound") and child.IsPlaying then
                    pcall(function() child:Stop() end)
                end
            end
        end
    end

    local function clearActiveDebuffs(forceFull)
        local deafWasActive = false
        for _, eff in ipairs(Lighting:GetChildren()) do
            if debuffLightingZeroBlur[eff.Name] and eff:IsA("BlurEffect") then
                if eff.Size > 0 then
                    if eff.Name == "deafeningBlur" then deafWasActive = true end
                    eff.Size = 0
                end
            elseif debuffLightingDisable[eff.Name] then
                if eff:IsA("BlurEffect") and eff.Size > 0 then
                    eff.Size = 0
                end
                if eff:IsA("PostEffect") and eff.Enabled then
                    eff.Enabled = false
                end
            end
        end
        local sr = Lighting:FindFirstChild("SoundRumble")
        if sr and sr:IsA("ColorCorrectionEffect") and sr.Brightness ~= 0 then
            sr.Brightness = 0
        end

        local cam = workspace.CurrentCamera
        if cam then
            local windy = cam:FindFirstChild("F_windy")
            if windy then windy:Destroy() end
            if cam:GetAttribute("modeFOV") ~= nil then
                cam:SetAttribute("modeFOV", nil)
            end
        end

        local pg = lp:FindFirstChild("PlayerGui")
        if pg then
            local mv = pg:FindFirstChild("modeVFX")
            if mv then
                clearModeVfxContainer(mv)
                clearModeVfxContainer(mv:FindFirstChild("main"))
            end
            local ug = pg:FindFirstChild("Util")
            if ug then
                for _, itemName in ipairs({ "damageVignette", "noise", "blackFlashFrame" }) do
                    local obj = ug:FindFirstChild(itemName)
                    if obj and obj:IsA("GuiObject") and obj.Visible then
                        obj.Visible = false
                    end
                end
            end
        end

        if not forceFull then return end

        if MuffleMod then
            local fn = getgenv()._Wraith_OrigMuffleChange or MuffleMod.change
            if type(fn) == "function" then
                pcall(fn, 0, 0, 0, 0, 999)
            end
        end
        for _, inst in ipairs(CollectionService:GetTagged("soundMuffler")) do
            local eq = inst:FindFirstChild("Muffle Effect")
            if eq and eq:IsA("EqualizerSoundEffect") then
                eq.HighGain = 0
                eq.MidGain = 0
                eq.LowGain = 0
            end
        end
        for _, inst in ipairs(SoundService:GetDescendants()) do
            if inst.Name == "Muffle Effect" and inst:IsA("EqualizerSoundEffect") then
                inst.HighGain = 0
                inst.MidGain = 0
                inst.LowGain = 0
            end
        end

        local glitchGui = pg and (pg:FindFirstChild("DEPRAVITY_GLITCH") or pg:FindFirstChild("UI_Glitch"))
        if workspace:GetAttribute("GLITCHING") or (glitchGui and glitchGui:IsA("ScreenGui") and glitchGui.Enabled) or deafWasActive then
            workspace:SetAttribute("GLITCHING", false)
            if UIGlitchMod and type(UIGlitchMod.disable) == "function" then pcall(UIGlitchMod.disable) end
            if UIEnragedMod and type(UIEnragedMod.disable) == "function" then pcall(UIEnragedMod.disable) end
        end

        if (deafWasActive or workspace:GetAttribute("Deafened")) and BackpackMod and type(BackpackMod.enablingEquipping) == "function" then
            pcall(BackpackMod.enablingEquipping, true)
        end

        local curses = Lighting:FindFirstChild("ColorCorrection")
        local hasCursedFx = (curses and curses:IsA("ColorCorrectionEffect") and curses.TintColor ~= Color3.new(1, 1, 1))
            or (lp.Character and lp.Character:GetAttribute("Cursed"))
        if CursedLinkMod and type(CursedLinkMod.OnceLeftCurse) == "function" and hasCursedFx then
            pcall(CursedLinkMod.OnceLeftCurse)
        end

        for _, p in ipairs(CollectionService:GetTagged("playerCharacter")) do
            if p:IsDescendantOf(ReplicatedStorage) then
                p.Parent = workspace
            end
        end
        if workspace:GetAttribute("currentMode") == "FORGOTTEN" then
            for _, s in ipairs(CollectionService:GetTagged("character_sound")) do
                if s:IsA("Sound") and s.Volume == 0 then
                    s.Volume = 0.5
                end
            end
            pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Chat, true)
            pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.PlayerList, true)
        end
        resetActiveGazeDebuffs()
        if setthreadidentity then pcall(setthreadidentity, 2); pcall(setthreadidentity, 8) end
    end

    antiDebuff.clearActive = clearActiveDebuffs
    antiDebuff.onEnable = function()
        wrapRemoteListeners()
        installGazeHooks()
        resetActiveGazeDebuffs()
        clearActiveDebuffs(true)
        if UIGlitchMod and type(UIGlitchMod.disable) == "function" then pcall(UIGlitchMod.disable) end
        if UIEnragedMod and type(UIEnragedMod.disable) == "function" then pcall(UIEnragedMod.disable) end
        if BackpackMod and type(BackpackMod.enablingEquipping) == "function" then pcall(BackpackMod.enablingEquipping, true) end
        if CursedLinkMod and type(CursedLinkMod.OnceLeftCurse) == "function" then pcall(CursedLinkMod.OnceLeftCurse) end
        if setthreadidentity then pcall(setthreadidentity, 2); pcall(setthreadidentity, 8) end
    end
    local MeleeMod = nil
    pcall(function() MeleeMod = require(ReplicatedStorage.Modules.ToolHandler.tools.Melee) end)
    if MeleeMod and type(MeleeMod.Use) == "function" then
        if not getgenv()._Wraith_OrigMeleeUse then
            getgenv()._Wraith_OrigMeleeUse = MeleeMod.Use
        end
        local origMeleeUse = getgenv()._Wraith_OrigMeleeUse
        MeleeMod.Use = function(self, tool, ...)
            local t = tool or (self and self.tool)
            if alive and cfg.FastMelee and t then
                pcall(function()
                    t:SetAttribute("isSwinging", false)
                    t:SetAttribute("Swingrate", 0)
                    t:SetAttribute("StaminaDeplete", 0)
                end)
            end
            local res = { origMeleeUse(self, tool, ...) }
            if alive and cfg.FastMelee and t then
                pcall(function()
                    if self and type(self.animations) == "table" then
                        for _, k in ipairs({ "Swing", "Swing2", "Swing3" }) do
                            local tr = self.animations[k]
                            if tr and tr.IsPlaying and tr.AdjustSpeed then
                                tr:AdjustSpeed(4)
                            end
                        end
                    end
                    if BackpackMod and type(BackpackMod.getSlotFromTool) == "function" then
                        local slot = BackpackMod.getSlotFromTool(t)
                        if slot and type(slot.setCooldownData) == "function" then
                            slot:setCooldownData(0, 0)
                        end
                    end
                    task.delay(0.08, function()
                        if t and t.Parent then
                            pcall(t.SetAttribute, t, "isSwinging", false)
                        end
                    end)
                end)
            end
            return table.unpack(res)
        end
    end

    antiDebuff.cleanup = function()
        if MeleeMod and getgenv()._Wraith_OrigMeleeUse then MeleeMod.Use = getgenv()._Wraith_OrigMeleeUse end
        if CursedLinkMod and getgenv()._Wraith_OrigOnceCursed then CursedLinkMod.OnceCursed = getgenv()._Wraith_OrigOnceCursed end
        if MuffleMod and getgenv()._Wraith_OrigMuffleChange then MuffleMod.change = getgenv()._Wraith_OrigMuffleChange end
        if UIGlitchMod and getgenv()._Wraith_OrigUIGlitchEnable then UIGlitchMod.enable = getgenv()._Wraith_OrigUIGlitchEnable end
        if UIEnragedMod and getgenv()._Wraith_OrigUIEnragedEnable then UIEnragedMod.enable = getgenv()._Wraith_OrigUIEnragedEnable end
        if BackpackMod and getgenv()._Wraith_OrigEnablingEquipping then BackpackMod.enablingEquipping = getgenv()._Wraith_OrigEnablingEquipping end
        if SprintMod and getgenv()._Wraith_OrigSetModeFOV then SprintMod.setModeFOV = getgenv()._Wraith_OrigSetModeFOV end
        if RemoteMessenger and getgenv()._Wraith_OrigSendServerUnreliable then RemoteMessenger.SendServerUnreliable = getgenv()._Wraith_OrigSendServerUnreliable end
        for _, saved in pairs(hookedGazeModules) do
            if type(saved.mod) == "table" then
                if saved.checkLooking then rawset(saved.mod, "checkLooking", saved.checkLooking) end
                if saved.showSCARYVFX then rawset(saved.mod, "showSCARYVFX", saved.showSCARYVFX) end
            end
        end
        for _, entry in ipairs(wrappedRemoteEntries) do
            if type(entry) == "table" and type(entry._c4OrigCb) == "function" then
                entry.Callback = entry._c4OrigCb
                entry._c4Token = nil
            end
        end
        table.clear(wrappedRemoteEntries)
    end
end

-- === 5. RANGED TRUE INFINITE HOLD / INSTANT RELOAD, CASTER WALLBANG & WEAPON MODS ===
local lastProactiveReload = {}
local hookedCasterObj = nil
local origToolAttrs = {}
local origToolHitboxes = {}

if RangedMod then
    local multishotBusyUntil = {}
    local multishotToken = {}

    if type(RangedMod.Reload) == "function" then
        if not getgenv()._Wraith_OrigReload then
            getgenv()._Wraith_OrigReload = RangedMod.Reload
        end
        local origReload = getgenv()._Wraith_OrigReload
        RangedMod.Reload = function(self, ...)
            if alive and cfg.InstantReload and self and self.tool and RemoteMessenger then
                if (self.tool:GetAttribute("ammo") or 0) < (self.tool:GetAttribute("maxAmmo") or 0) then
                    self.reloading = false
                    RemoteMessenger.SendServer("reload", self.tool)
                    return nil
                end
            end
            return origReload(self, ...)
        end
    end

    if type(RangedMod.Fire) == "function" then
        if not getgenv()._Wraith_OrigFire then
            getgenv()._Wraith_OrigFire = RangedMod.Fire
        end
        local origFire = getgenv()._Wraith_OrigFire

        if debug and debug.getupvalues then
            pcall(function()
                for _, uv in pairs(debug.getupvalues(origFire)) do
                    if type(uv) == "table" and type(uv.fire) == "function" then
                        hookedCasterObj = uv
                        if not getgenv()._Wraith_OrigCasterFire then
                            getgenv()._Wraith_OrigCasterFire = uv.fire
                        end
                        local origCasterFire = getgenv()._Wraith_OrigCasterFire
                        uv.fire = function(self, origin, direction, velocity, rcParams, meta, ...)
                            if alive and (cfg.SilentAim or isAutoAssisting) and not (meta and meta.perpetrator) then
                                local target = getNearestMonster()
                                local targetPart = target and (target.Head or target.Part)
                                if target and targetPart then
                                    local tPos = targetPart.Position
                                    local dir = ((tPos - origin).Magnitude > 0.01) and (tPos - origin).Unit or direction
                                    if type(self) == "table" and type(self.behavior) == "table" then
                                        self.behavior.MaxDistance = 100000
                                    end
                                    if typeof(rcParams) == "RaycastParams" then
                                        rcParams.FilterType = Enum.RaycastFilterType.Include
                                        rcParams.FilterDescendantsInstances = { target.Model }
                                    end
                                    if type(meta) == "table" then
                                        meta.direction = dir
                                        meta.gravity = 0
                                        meta.lifetime = 15
                                    else
                                        meta = { origin = origin, direction = dir, gravity = 0, lifetime = 15 }
                                    end
                                    local castVel = math.max(tonumber(velocity) or 500, 10000)
                                    return origCasterFire(self, origin, dir, castVel, rcParams, meta, ...)
                                end
                            end
                            return origCasterFire(self, origin, direction, velocity, rcParams, meta, ...)
                        end
                        break
                    end
                end
            end)
        end

        local function fireSingleRound(self, tool, useAutoAim)
            local prevAutoAssist = isAutoAssisting
            if useAutoAim then isAutoAssisting = true end
            local ok, err = pcall(function()
                if alive and cfg.InstantReload and tool then
                    local maxAmmo = tonumber(tool:GetAttribute("maxAmmo")) or 10
                    local ammo = tonumber(tool:GetAttribute("ammo")) or 0
                    if ammo <= 1 then
                        tool:SetAttribute("ammo", maxAmmo)
                    end
                    origFire(self)
                    local afterAmmo = tonumber(tool:GetAttribute("ammo")) or 0
                    local threshold = math.max(1, math.floor(maxAmmo * 0.5))
                    if afterAmmo <= threshold and RemoteMessenger then
                        local now = os.clock()
                        if afterAmmo <= 0 or (now - (lastProactiveReload[tool] or 0)) >= 0.25 then
                            lastProactiveReload[tool] = now
                            RemoteMessenger.SendServer("reload", tool)
                        end
                        tool:SetAttribute("ammo", maxAmmo)
                    end
                else
                    origFire(self)
                end
            end)
            isAutoAssisting = prevAutoAssist
            if not ok then warn("[c4] Ranged.Fire err:", err) end
        end

        RangedMod.Fire = function(self, ...)
            local tool = self and self.tool
            if not (alive and tool) then
                return origFire(self, ...)
            end
            if not cfg.Multishot then
                return fireSingleRound(self, tool, isAutoAssisting)
            end
            local burstTotal = math.clamp(math.floor(tonumber(cfg.MultishotCount) or 1), 1, 10)
            if burstTotal <= 1 then
                return fireSingleRound(self, tool, isAutoAssisting)
            end
            local now = os.clock()
            if (multishotBusyUntil[tool] or 0) > now then
                return nil
            end
            local srvCd = (origToolAttrs[tool] and tonumber(origToolAttrs[tool].cooldown)) or tonumber(tool:GetAttribute("cooldown")) or 0.2
            local stepCd = math.max(srvCd + 0.015, 0.08)
            local tok = (multishotToken[tool] or 0) + 1
            multishotToken[tool] = tok
            multishotBusyUntil[tool] = now + (burstTotal - 1) * stepCd

            local useAutoAim = isAutoAssisting
            fireSingleRound(self, tool, useAutoAim)

            task.spawn(function()
                for _ = 2, burstTotal do
                    task.wait(stepCd)
                    if not alive or not cfg.Multishot or multishotToken[tool] ~= tok then
                        break
                    end
                    local char = lp.Character
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if not char or not hum or hum.Health <= 0 or tool.Parent ~= char then
                        break
                    end
                    if not cfg.InstantReload and (tonumber(tool:GetAttribute("ammo")) or 0) <= 0 then
                        break
                    end
                    fireSingleRound(self, tool, useAutoAim)
                end
                if multishotToken[tool] == tok then
                    multishotBusyUntil[tool] = 0
                end
            end)
            return nil
        end
    end

    if type(RangedMod.Unequip) == "function" then
        if not getgenv()._Wraith_OrigRangedUnequip then
            getgenv()._Wraith_OrigRangedUnequip = RangedMod.Unequip
        end
        local origRangedUnequip = getgenv()._Wraith_OrigRangedUnequip
        RangedMod.Unequip = function(self, ...)
            local tool = self and self.tool
            if tool then
                multishotToken[tool] = (multishotToken[tool] or 0) + 1
                multishotBusyUntil[tool] = 0
            end
            return origRangedUnequip(self, ...)
        end
    end

    if type(RangedMod.Use) == "function" then
        if not getgenv()._Wraith_OrigRangedUse then
            getgenv()._Wraith_OrigRangedUse = RangedMod.Use
        end
        local origRangedUse = getgenv()._Wraith_OrigRangedUse
        RangedMod.Use = function(self, ...)
            if alive and cfg.RunAndGun and self and self.tracks and self.tracks.running and self.tracks.running.IsPlaying then
                pcall(function() self.tracks.running:Stop(0) end)
            end
            return origRangedUse(self, ...)
        end
    end

    if type(RangedMod.sprinting) == "function" then
        if not getgenv()._Wraith_OrigRangedSprinting then
            getgenv()._Wraith_OrigRangedSprinting = RangedMod.sprinting
        end
        local origRangedSprinting = getgenv()._Wraith_OrigRangedSprinting
        RangedMod.sprinting = function(self, running, ...)
            if alive and cfg.RunAndGun and running then
                if self and self.tracks and self.tracks.running and self.tracks.running.IsPlaying then
                    pcall(function() self.tracks.running:Stop(0) end)
                end
                return nil
            end
            local wasExec = getthreadidentity and getthreadidentity() >= 6
            local ok, res = pcall(origRangedSprinting, self, running, ...)
            if wasExec and setthreadidentity then
                pcall(setthreadidentity, 2)
                pcall(setthreadidentity, 8)
            end
            if ok then return res end
            return nil
        end
    end
end

local function updateWeaponMods()
    local char = lp.Character
    local bp = lp:FindFirstChild("Backpack")
    local tools = {}
    if char then
        for _, c in ipairs(char:GetChildren()) do
            if c:IsA("Tool") then table.insert(tools, c) end
        end
    end
    if bp then
        for _, c in ipairs(bp:GetChildren()) do
            if c:IsA("Tool") then table.insert(tools, c) end
        end
    end

    for _, t in ipairs(tools) do
        local id = t:GetAttribute("id")
        if id == "Ranged" or t:FindFirstChild("Barrel") then
            if not origToolAttrs[t] then
                origToolAttrs[t] = {
                    Recoil = t:GetAttribute("Recoil"),
                    default_spread = t:GetAttribute("default_spread"),
                    aiming_spread = t:GetAttribute("aiming_spread"),
                    automatic = t:GetAttribute("automatic"),
                    cooldown = t:GetAttribute("cooldown"),
                    bullet_velocity = t:GetAttribute("bullet_velocity"),
                    pelletsPerRound = t:GetAttribute("pelletsPerRound"),
                }
            end
            local oa = origToolAttrs[t]
            if cfg.GunMods then
                t:SetAttribute("Recoil", 0)
                t:SetAttribute("default_spread", NumberRange.new(0, 0))
                t:SetAttribute("aiming_spread", NumberRange.new(0, 0))
                t:SetAttribute("automatic", true)
                if oa.cooldown then t:SetAttribute("cooldown", math.min(oa.cooldown, 0.08)) end
                if oa.bullet_velocity then t:SetAttribute("bullet_velocity", math.max(oa.bullet_velocity, 1500)) end
            else
                if oa.Recoil ~= nil then t:SetAttribute("Recoil", oa.Recoil) end
                if oa.default_spread ~= nil then t:SetAttribute("default_spread", oa.default_spread) end
                if oa.aiming_spread ~= nil then t:SetAttribute("aiming_spread", oa.aiming_spread) end
                if oa.automatic ~= nil then t:SetAttribute("automatic", oa.automatic) end
                if oa.cooldown ~= nil then t:SetAttribute("cooldown", oa.cooldown) end
                if oa.bullet_velocity ~= nil then t:SetAttribute("bullet_velocity", oa.bullet_velocity) end
            end
            -- Keep server-authoritative pellet count (client spoofed pellets are discarded by server)
            t:SetAttribute("pelletsPerRound", oa.pelletsPerRound)

            if cfg.InstantReload and RemoteMessenger and char and t.Parent == char then
                local ammo = t:GetAttribute("ammo")
                local maxAmmo = t:GetAttribute("maxAmmo")
                if type(ammo) == "number" and type(maxAmmo) == "number" and ammo <= math.max(1, math.floor(maxAmmo * 0.5)) and maxAmmo > 0 then
                    local now = os.clock()
                    if (now - (lastProactiveReload[t] or 0)) >= 0.25 then
                        lastProactiveReload[t] = now
                        RemoteMessenger.SendServer("reload", t)
                    end
                    t:SetAttribute("ammo", maxAmmo)
                end
            end
        elseif id == "Melee" or t:FindFirstChild("Hitbox") then
            if not origToolAttrs[t] then
                origToolAttrs[t] = {
                    Swingrate = t:GetAttribute("Swingrate"),
                    StaminaDeplete = t:GetAttribute("StaminaDeplete"),
                }
            end
            local oa = origToolAttrs[t]
            antiDebuff.origDmgPoints = antiDebuff.origDmgPoints or {}
            local dmgMap = antiDebuff.origDmgPoints
            local targetHBSize = Vector3.new(50, 50, 50)
            for _, hbName in ipairs({ "Hitbox", "Hitbox2" }) do
                local hb = t:FindFirstChild(hbName)
                if hb and hb:IsA("BasePart") then
                    if not origToolHitboxes[hb] then
                        origToolHitboxes[hb] = hb.Size
                    end
                    local origSz = origToolHitboxes[hb]
                    for _, ch in ipairs(hb:GetChildren()) do
                        if ch.Name == "DmgPoint" and ch:IsA("Attachment") and not dmgMap[ch] then
                            local curSz = hb.Size
                            if curSz ~= origSz and curSz.X > 0 and curSz.Y > 0 and curSz.Z > 0 then
                                dmgMap[ch] = Vector3.new(
                                    ch.Position.X * (origSz.X / curSz.X),
                                    ch.Position.Y * (origSz.Y / curSz.Y),
                                    ch.Position.Z * (origSz.Z / curSz.Z)
                                )
                            else
                                dmgMap[ch] = ch.Position
                            end
                        end
                    end
                    if cfg.FastMelee then
                        hb.Size = targetHBSize
                        hb.Massless = true
                        hb.CanCollide = false
                        local sx = targetHBSize.X / math.max(origSz.X, 0.25)
                        local sy = targetHBSize.Y / math.max(origSz.Y, 0.25)
                        local szScale = targetHBSize.Z / math.max(origSz.Z, 0.25)
                        for _, ch in ipairs(hb:GetChildren()) do
                            if ch.Name == "DmgPoint" and ch:IsA("Attachment") and dmgMap[ch] then
                                local op = dmgMap[ch]
                                local np = Vector3.new(op.X * sx, op.Y * sy, op.Z * szScale)
                                ch.Position = np
                                ch:SetAttribute("CFrame", CFrame.new(np))
                            end
                        end
                    else
                        hb.Size = origSz
                        for _, ch in ipairs(hb:GetChildren()) do
                            if ch.Name == "DmgPoint" and ch:IsA("Attachment") and dmgMap[ch] then
                                local op = dmgMap[ch]
                                ch.Position = op
                                ch:SetAttribute("CFrame", CFrame.new(op))
                            end
                        end
                    end
                end
            end
            if cfg.FastMelee then
                t:SetAttribute("Swingrate", 0)
                t:SetAttribute("StaminaDeplete", 0)
                t:SetAttribute("isSwinging", false)
            else
                if oa.Swingrate ~= nil then t:SetAttribute("Swingrate", oa.Swingrate) end
                if oa.StaminaDeplete ~= nil then t:SetAttribute("StaminaDeplete", oa.StaminaDeplete) end
                if cfg.NoCooldowns and t:GetAttribute("isSwinging") then
                    t:SetAttribute("isSwinging", false)
                end
            end
        else
            if origToolAttrs[t] == nil and t:GetAttribute("cooldown") ~= nil then
                origToolAttrs[t] = { cooldown = t:GetAttribute("cooldown") }
            end
            local oa = origToolAttrs[t]
            if oa and oa.cooldown ~= nil then
                t:SetAttribute("cooldown", cfg.NoCooldowns and 0 or oa.cooldown)
            end
        end
    end
end

local function restoreAllWeaponMods()
    for t, oa in pairs(origToolAttrs) do
        pcall(function()
            if t and t.Parent then
                for k, v in pairs(oa) do
                    t:SetAttribute(k, v)
                end
            end
        end)
    end
    for hb, sz in pairs(origToolHitboxes) do
        pcall(function()
            if hb and hb.Parent then hb.Size = sz end
        end)
    end
    if antiDebuff and antiDebuff.origDmgPoints then
        for att, op in pairs(antiDebuff.origDmgPoints) do
            pcall(function()
                if att and att.Parent then
                    att.Position = op
                    att:SetAttribute("CFrame", CFrame.new(op))
                end
            end)
        end
    end
end

do
    local StatsService = game:GetService("Stats")
    local lastSeenHeld = nil
    local toolReadyAt = 0
    local lastEquipCallAt = 0
    local lastToolHitAt = {}
    local basePingMs = 85
    local cachedPingMs = 85
    local prevPingMs = 85
    local lastPingSampleAt = 0
    local pingPauseUntil = 0
    local targetRRIdx = 0

    local function samplePingMs(now, isIdle)
        if (now - lastPingSampleAt) >= 0.06 then
            lastPingSampleAt = now
            local ok, v = pcall(function()
                return StatsService.Network.ServerStatsItem["Data Ping"]:GetValue()
            end)
            if ok and type(v) == "number" and v > 0 and v < 60000 then
                prevPingMs = cachedPingMs
                cachedPingMs = v
                if isIdle or v <= (basePingMs + 15) then
                    basePingMs = math.clamp(basePingMs * 0.88 + v * 0.12, 30, 130)
                end
            end
        end
        return cachedPingMs
    end

    antiDebuff.MULTI_WEAPON_LIST = {
        "Stone Sword",
        "Mark XIX",
        "Stun Stick",
        "Bat",
        "Iron Sword",
        "Anguisher",
        "Upgraded Stun Stick",
        "Stone Axe",
        "Prototype Stun Stick",
        "Battle Axe",
        "Boost Bar",
        "Diamond Sword",
        "M1 Garand",
        "Pekka's Sword",
        "MP40",
        "Plasma Sword",
        "Emerald Axe",
        "Blessed Stun Stick",
        "Slayer",
        "Electrified Blade",
        "Void Seeker",
        "Upgraded Boost Bar",
        "Vaporsword",
        "Enhanced Plasma Sword",
        "Illumina",
        "Omega Boost Bar",
        "Banhammer",
        "Great Sword",
        "Upgraded Omega Boost Bar",
        "Molten Axe",
        "DARKH3ART",
        "D00MBR1NG3R",
        "B.50",
        "ILLUM1NATING_H3ART",
        "[REDACTED] Claws",
        "Omega Banhammer",
        "AMPUTATOR",
    }

    local function hasMultiWeaponSelection()
        local sel = cfg.MeleeMultiSwapWeapons
        if type(sel) ~= "table" then return false end
        for _, on in pairs(sel) do
            if on == true then return true end
        end
        return false
    end

    local function isMultiWeaponSelected(t)
        if not t then return false end
        local sel = cfg.MeleeMultiSwapWeapons
        if type(sel) ~= "table" then return false end
        if sel[t.Name] == true then return true end
        local nl = string.lower(tostring(t.Name or ""))
        for k, on in pairs(sel) do
            if on == true and string.lower(tostring(k)) == nl then
                return true
            end
        end
        return false
    end

    local function isMeleeTool(t)
        return t and t:IsA("Tool") and (t:GetAttribute("id") == "Melee" or t:FindFirstChild("Hitbox") ~= nil)
    end

    local function getServerSwingCooldown(t)
        local oa = origToolAttrs[t]
        local sr = (oa and tonumber(oa.Swingrate)) or tonumber(t:GetAttribute("Swingrate")) or 0
        return math.max(0.35, sr + 0.35)
    end

    local function collectSortedMelees(char)
        local list = {}
        local bestDmg = 0
        local function push(t)
            if isMeleeTool(t) then
                local dmg = tonumber(t:GetAttribute("Damage")) or 0
                if dmg > bestDmg then bestDmg = dmg end
                table.insert(list, { Tool = t, Dmg = dmg })
            end
        end
        if char then
            for _, c in ipairs(char:GetChildren()) do push(c) end
        end
        local bp = lp:FindFirstChild("Backpack")
        if bp then
            for _, c in ipairs(bp:GetChildren()) do push(c) end
        end
        table.sort(list, function(a, b) return a.Dmg > b.Dmg end)
        return list, bestDmg
    end

    antiDebuff.psrStunBusy = false

    local psrTrackedMode = nil
    local psrHitDoneForMode = false
    local psrEquipAt = 0
    local psrEquipReadyAt = 0
    local psrRestoreTool = nil
    local psrLastStatusText = ""
    local psrLastStatusAt = 0
    local psrCurModeText = "RESET"
    local psrCurRoundText = "?"
    local psrCurStateText = "OFF"

    local function syncPsrStatusLabel(force)
        local now = os.clock()
        if not force and (now - psrLastStatusAt) < 0.25 then return end
        local txt = string.format("Mode: %s | Round: %s | PSR: %s", psrCurModeText, psrCurRoundText, psrCurStateText)
        if not force and txt == psrLastStatusText then return end
        psrLastStatusText = txt
        psrLastStatusAt = now
        if antiDebuff.setPsrStatusText then
            antiDebuff.setPsrStatusText(txt)
        end
    end

    local function readLiveModeAndRound()
        local vals = ReplicatedStorage:FindFirstChild("Values")
        local cmAttr = workspace:GetAttribute("currentMode")
        local cmObj = vals and vals:FindFirstChild("currentMode")
        local cmObjName = (cmObj and cmObj.Value and cmObj.Value.Name) or nil
        local modeRaw = (cmAttr ~= nil and tostring(cmAttr) ~= "" and tostring(cmAttr))
            or (cmObjName ~= nil and tostring(cmObjName) ~= "" and tostring(cmObjName))
            or "RESET"
        local phaseRaw = tostring(workspace:GetAttribute("Time") or "?")
        return modeRaw, phaseRaw, vals
    end

    local function findBlessedStunStick(char)
        local function isStick(t)
            return t and t:IsA("Tool") and string.lower(tostring(t.Name or "")) == "blessed stun stick"
        end
        if char then
            for _, c in ipairs(char:GetChildren()) do
                if isStick(c) then return c end
            end
        end
        local bp = lp:FindFirstChild("Backpack")
        if bp then
            for _, c in ipairs(bp:GetChildren()) do
                if isStick(c) then return c end
            end
        end
        return nil
    end

    local function findHumanoidPsrTarget(modeUpper, vals)
        local isHumanoidMode = (string.find(modeUpper, "HUMANOID", 1, true) ~= nil)
        if modeUpper == "" or modeUpper == "RESET" then
            return nil, isHumanoidMode
        end
        local monsters = getMonsters()
        if #monsters == 0 then
            return nil, isHumanoidMode
        end
        for _, info in ipairs(monsters) do
            local m = info.Model
            local hay = string.lower(tostring(m.Name or "") .. " " .. tostring(m:GetAttribute("Team") or "") .. " " .. tostring(m:GetAttribute("Name") or ""))
            if string.find(hay, "humanoid", 1, true) ~= nil then
                return info, true
            end
        end
        if isHumanoidMode then
            local wObj = vals and vals:FindFirstChild("Wraith")
            local wModel = wObj and wObj.Value
            if wModel then
                for _, info in ipairs(monsters) do
                    if info.Model == wModel then
                        return info, true
                    end
                end
            end
            return monsters[1], true
        end
        return nil, false
    end

    local function getDirectHitPartAndDist(info, hrp)
        local bestPart = info.Head or info.Part
        local bestTier = -1
        local bestDist = math.huge
        local minSurfDist = math.huge
        local function checkP(p)
            if not p or not p:IsA("BasePart") then return end
            local cDist = (p.Position - hrp.Position).Magnitude
            local halfRad = math.max(p.Size.X, p.Size.Y, p.Size.Z) * 0.5
            local sDist = math.max(0, cDist - halfRad)
            if sDist < minSurfDist then minSurfDist = sDist end
            local onModel = (p.Parent == info.Model)
            local hasLimb = CollectionService:HasTag(p, "Limbs")
            local tier = 0
            if onModel and hasLimb and p.Name ~= "HumanoidRootPart" then
                tier = 4
            elseif onModel and p.Name ~= "HumanoidRootPart" and (p.Name == "Head" or p.Name == "Torso" or p.Name == "UpperTorso" or p.Name == "LowerTorso" or string.find(p.Name, "Arm") ~= nil or string.find(p.Name, "Leg") ~= nil) then
                tier = 3
            elseif hasLimb then
                tier = 2
            elseif onModel then
                tier = 1
            end
            if tier > bestTier or (tier == bestTier and cDist < bestDist) then
                bestTier = tier
                bestDist = cDist
                bestPart = p
            end
        end
        checkP(info.Head)
        for _, desc in ipairs(info.Model:GetDescendants()) do
            if desc:IsA("BasePart") then
                checkP(desc)
            end
        end
        checkP(info.Part)
        return bestPart, minSurfDist
    end

    antiDebuff.stepHumanoidPSRStun = function(char, hum, hrp)
        local modeRaw, phaseRaw, vals = readLiveModeAndRound()
        local modeUpper = string.upper(modeRaw)
        psrCurModeText = modeRaw
        psrCurRoundText = phaseRaw

        if psrTrackedMode ~= modeUpper then
            psrTrackedMode = modeUpper
            psrHitDoneForMode = false
            psrEquipAt = 0
            psrEquipReadyAt = 0
            psrRestoreTool = nil
            antiDebuff.psrStunBusy = false
        end

        if modeUpper == "RESET" or string.lower(phaseRaw) == "day" or string.lower(phaseRaw) == "dawn" then
            psrHitDoneForMode = false
            antiDebuff.psrStunBusy = false
        end

        if not cfg.AutoStunHumanoidPSR then
            antiDebuff.psrStunBusy = false
            psrCurStateText = "OFF"
            syncPsrStatusLabel(false)
            return
        end

        if not RemoteMessenger or not hrp then
            antiDebuff.psrStunBusy = false
            psrCurStateText = "No Remote"
            syncPsrStatusLabel(false)
            return
        end

        if psrHitDoneForMode then
            antiDebuff.psrStunBusy = false
            psrCurStateText = "Hit Done (1/1)"
            syncPsrStatusLabel(false)
            return
        end

        local targetInfo, matchedMode = findHumanoidPsrTarget(modeUpper, vals)
        if not targetInfo then
            antiDebuff.psrStunBusy = false
            psrCurStateText = matchedMode and "Waiting Spawn" or "Idle"
            syncPsrStatusLabel(false)
            return
        end

        local stick = findBlessedStunStick(char)
        if not stick then
            antiDebuff.psrStunBusy = false
            psrCurStateText = "No Blessed Stun Stick"
            syncPsrStatusLabel(false)
            return
        end

        local hitPart, surfDist = getDirectHitPartAndDist(targetInfo, hrp)
        if not hitPart or not hitPart.Parent then
            antiDebuff.psrStunBusy = false
            psrCurStateText = "No HitPart"
            syncPsrStatusLabel(false)
            return
        end

        local maxReach = math.max(tonumber(cfg.MeleeRange) or 150, 250)
        if surfDist > maxReach then
            antiDebuff.psrStunBusy = false
            psrCurStateText = string.format("Too far (%.0fm)", surfDist)
            syncPsrStatusLabel(false)
            return
        end

        if char:GetAttribute("Healing") then
            antiDebuff.psrStunBusy = false
            psrCurStateText = "Paused (Healing)"
            syncPsrStatusLabel(false)
            return
        end

        local now = os.clock()
        antiDebuff.psrStunBusy = true
        local curEq = char:FindFirstChildOfClass("Tool")
        if curEq ~= stick then
            if curEq and curEq ~= stick and not psrRestoreTool then
                psrRestoreTool = curEq
            end
            if (now - psrEquipAt) >= 0.08 then
                psrEquipAt = now
                psrEquipReadyAt = now + 0.12
                pcall(function() hum:EquipTool(stick) end)
            end
            psrCurStateText = "Equipping Stick..."
            syncPsrStatusLabel(true)
            return
        end

        if now < psrEquipReadyAt then
            psrCurStateText = "Ready..."
            syncPsrStatusLabel(false)
            return
        end

        local swingName = (stick:FindFirstChild("Swing") and "Swing")
            or (stick:FindFirstChild("Swing2") and "Swing2")
            or (stick:FindFirstChild("Swing3") and "Swing3")
            or "Swing"

        if cfg.InfStamina and StaminaMod and StaminaMod.stamina then
            StaminaMod.stamina.Value = 100
        end

        local okHit = pcall(function()
            stick:SetAttribute("isSwinging", false)
            RemoteMessenger.SendServer("beginSwing", stick, swingName)
            RemoteMessenger.SendServer("resetMultiple", stick)
            RemoteMessenger.SendServer("toolHit", stick, hitPart, hitPart.Position)
            RemoteMessenger.SendServer("endSwing", stick)
        end)

        lastToolHitAt[stick] = now
        psrHitDoneForMode = true
        antiDebuff.psrStunBusy = false
        psrCurStateText = okHit and "Stunned (1/1)" or "Hit Failed"
        syncPsrStatusLabel(true)

        local restoreT = psrRestoreTool
        psrRestoreTool = nil
        if restoreT and restoreT.Parent == lp:FindFirstChild("Backpack") then
            task.delay(0.08, function()
                if not alive or antiDebuff.psrStunBusy then return end
                local c, h = getChar()
                if c and h and h.Health > 0 and restoreT and restoreT.Parent == lp:FindFirstChild("Backpack") then
                    pcall(function() h:EquipTool(restoreT) end)
                end
            end)
        end

        if okHit and LibraryRef then
            local hasFF = targetInfo.Model and targetInfo.Model:FindFirstChildOfClass("ForceField") ~= nil
            LibraryRef:Notify("PSR Humanoid: hit once with Blessed Stun Stick" .. (hasFF and " (through ForceField)!" or "!"), 3)
        end
    end

    antiDebuff.stepMeleeAura = function(char, hum, hrp)
        local equippedTool = char:FindFirstChildOfClass("Tool")
        if equippedTool ~= lastSeenHeld then
            lastSeenHeld = equippedTool
            toolReadyAt = os.clock() + 0.05
        end

        if antiDebuff.psrStunBusy then return end

        if not cfg.MeleeAura or not RemoteMessenger or not hrp then return end
        local rate = tonumber(cfg.MeleeRate) or 0
        if rate <= 0 then return end

        local now = os.clock()
        local useHitboxTouch = (cfg.KillAuraMode ~= "Range (Meters)")
        local range = math.clamp(tonumber(cfg.MeleeRange) or 150, 15, 250)
        local equipPreRange = useHitboxTouch and 18 or (math.max(range, 55) + 30)
        local inJump = (hum:GetState() == Enum.HumanoidStateType.Freefall)
        local jumpHorizCap = math.max(math.min(range, 95), 28)

        local myBodyParts = {}
        if useHitboxTouch then
            for _, ch in ipairs(char:GetChildren()) do
                if ch:IsA("BasePart") then
                    table.insert(myBodyParts, ch)
                end
            end
        end
        if #myBodyParts == 0 then
            table.insert(myBodyParts, hrp)
        end

        local targets = {}
        local nearestGap = math.huge
        for _, info in ipairs(getMonsters()) do
            local bestSurfDist, bestHorizSurfDist, bestAbsDY = math.huge, math.huge, math.huge
            local bestCenterDist = math.huge
            local bestPart = nil
            local bestTier, bestTierDist = -1, math.huge
            local bestValidPart = nil
            local headPart, headDist = nil, math.huge
            local monsterGap = math.huge
            local seenParts = {}

            local function getPartTier(p)
                local onModel = (p.Parent == info.Model)
                local hasLimb = CollectionService:HasTag(p, "Limbs")
                if onModel and hasLimb and p.Name ~= "HumanoidRootPart" then return 4 end
                if onModel and p.Name ~= "HumanoidRootPart" and (p.Name == "Head" or p.Name == "Torso" or p.Name == "UpperTorso" or p.Name == "LowerTorso" or string.find(p.Name, "Arm") ~= nil or string.find(p.Name, "Leg") ~= nil) then return 3 end
                if hasLimb then return 2 end
                if onModel then return 1 end
                return 0
            end

            local function checkPart(p)
                if not p or not p:IsA("BasePart") or seenParts[p] then return end
                seenParts[p] = true
                local delta = p.Position - hrp.Position
                local cDist = delta.Magnitude
                local halfRad = math.max(p.Size.X, p.Size.Y, p.Size.Z) * 0.5
                local sDist = math.max(0, cDist - halfRad)
                local hCenter = Vector3.new(delta.X, 0, delta.Z).Magnitude
                local hHalf = math.max(p.Size.X, p.Size.Z) * 0.5
                local hSurf = math.max(0, hCenter - hHalf)
                local aDY = math.abs(delta.Y)
                if sDist < bestSurfDist then bestSurfDist = sDist end
                if hSurf < bestHorizSurfDist then bestHorizSurfDist = hSurf end
                if aDY < bestAbsDY then bestAbsDY = aDY end
                if cDist < bestCenterDist then
                    bestCenterDist = cDist
                    bestPart = p
                end
                local tier = getPartTier(p)
                if tier > bestTier or (tier == bestTier and cDist < bestTierDist) then
                    bestTier = tier
                    bestTierDist = cDist
                    bestValidPart = p
                end
                if p.Name == "Head" and p.Parent == info.Model then
                    headPart = p
                    headDist = cDist
                end

                if useHitboxTouch then
                    local pCF = p.CFrame
                    local pHalf = p.Size * 0.5
                    for _, myP in ipairs(myBodyParts) do
                        local rel = pCF:ToObjectSpace(myP.CFrame)
                        local pos = rel.Position
                        local mh = myP.Size * 0.5
                        local rv, uv, lv = rel.RightVector, rel.UpVector, rel.LookVector
                        local rx = math.abs(rv.X) * mh.X + math.abs(uv.X) * mh.Y + math.abs(lv.X) * mh.Z
                        local ry = math.abs(rv.Y) * mh.X + math.abs(uv.Y) * mh.Y + math.abs(lv.Y) * mh.Z
                        local rz = math.abs(rv.Z) * mh.X + math.abs(uv.Z) * mh.Y + math.abs(lv.Z) * mh.Z

                        local gx = math.max(0, math.abs(pos.X) - (pHalf.X + rx))
                        local gy = math.max(0, math.abs(pos.Y) - (pHalf.Y + ry))
                        local gz = math.max(0, math.abs(pos.Z) - (pHalf.Z + rz))
                        local gap = Vector3.new(gx, gy, gz).Magnitude
                        if gap < monsterGap then
                            monsterGap = gap
                        end
                    end
                end
            end

            checkPart(info.Head)
            for _, desc in ipairs(info.Model:GetDescendants()) do
                if desc:IsA("BasePart") then
                    checkPart(desc)
                end
            end
            checkPart(info.Part)

            if bestPart then
                local chosenPart = bestValidPart or bestPart
                if headPart and headDist <= (bestTierDist + 5) and getPartTier(headPart) >= bestTier then
                    chosenPart = headPart
                end
                local curGap = useHitboxTouch and monsterGap or bestSurfDist
                if curGap < nearestGap then nearestGap = curGap end
                if useHitboxTouch then
                    if monsterGap <= 3.0 then
                        table.insert(targets, { info = info, hitPart = chosenPart })
                    end
                else
                    local monsterInRange = (bestSurfDist <= range)
                        or ((inJump or bestAbsDY > 10) and bestHorizSurfDist <= jumpHorizCap and bestAbsDY <= 240)
                    if monsterInRange then
                        table.insert(targets, { info = info, hitPart = chosenPart })
                    end
                end
            end
        end

        local wantInteract = (#targets > 0) or (nearestGap <= equipPreRange)
        local isMelee = isMeleeTool(equippedTool)

        if wantInteract and not isAutoAssisting and not antiDebuff.rangedBotActive and not char:GetAttribute("Healing") then
            local customMulti = hasMultiWeaponSelection()
            if cfg.MeleeMultiSwap and isMelee and equippedTool and equippedTool.Parent == char then
                local melees, bestDmg = collectSortedMelees(char)
                if customMulti then
                    local selectedMelees = {}
                    for _, entry in ipairs(melees) do
                        if isMultiWeaponSelected(entry.Tool) then
                            table.insert(selectedMelees, entry)
                        end
                    end
                    local curAllowed = isMultiWeaponSelected(equippedTool)
                    if #selectedMelees > 0 and ((not curAllowed) or #selectedMelees > 1) then
                        local curHitAt = lastToolHitAt[equippedTool] or 0
                        local curCd = getServerSwingCooldown(equippedTool)
                        local interval = 1 / math.clamp(rate, 0.01, 750)
                        local needSwap = (not curAllowed) or (curHitAt > 0 and (now - curHitAt) < curCd and (now - antiDebuff.lastMeleeHitAt) >= (interval - 0.06))
                        if needSwap and (now - lastEquipCallAt) >= 0.09 then
                            local bestCand, bestReadyAge = nil, -1
                            for _, entry in ipairs(selectedMelees) do
                                local mt = entry.Tool
                                if mt ~= equippedTool then
                                    local age = now - (lastToolHitAt[mt] or 0)
                                    local mCd = getServerSwingCooldown(mt)
                                    if age >= mCd then
                                        bestCand = mt
                                        break
                                    elseif age > bestReadyAge then
                                        bestReadyAge = age
                                        bestCand = mt
                                    end
                                end
                            end
                            if bestCand and bestCand.Parent == lp:FindFirstChild("Backpack") then
                                lastEquipCallAt = now
                                pcall(function() hum:EquipTool(bestCand) end)
                                return
                            end
                        end
                    end
                elseif #melees > 1 then
                    local curHitAt = lastToolHitAt[equippedTool] or 0
                    local curCd = getServerSwingCooldown(equippedTool)
                    local interval = 1 / math.clamp(rate, 0.01, 750)
                    if curHitAt > 0 and (now - curHitAt) < curCd and (now - antiDebuff.lastMeleeHitAt) >= (interval - 0.06) and (now - lastEquipCallAt) >= 0.09 then
                        local minDmg = math.max(1000, bestDmg * 0.15)
                        local bestCand, bestReadyAge = nil, -1
                        for _, entry in ipairs(melees) do
                            local mt = entry.Tool
                            if mt ~= equippedTool and (entry.Dmg >= minDmg or bestDmg < 1000) then
                                local age = now - (lastToolHitAt[mt] or 0)
                                local mCd = getServerSwingCooldown(mt)
                                if age >= mCd then
                                    bestCand = mt
                                    break
                                elseif age > bestReadyAge then
                                    bestReadyAge = age
                                    bestCand = mt
                                end
                            end
                        end
                        if bestCand and bestCand.Parent == lp:FindFirstChild("Backpack") then
                            lastEquipCallAt = now
                            pcall(function() hum:EquipTool(bestCand) end)
                            return
                        end
                    end
                end
            elseif not isMelee and cfg.MeleeAutoEquip then
                local melees = collectSortedMelees(char)
                local bestMelee = nil
                if cfg.MeleeMultiSwap and customMulti then
                    for _, entry in ipairs(melees) do
                        if isMultiWeaponSelected(entry.Tool) then
                            bestMelee = entry.Tool
                            break
                        end
                    end
                end
                if not bestMelee then
                    bestMelee = melees[1] and melees[1].Tool or nil
                end
                if bestMelee and (now - lastEquipCallAt) >= 0.09 then
                    lastEquipCallAt = now
                    pcall(function() hum:EquipTool(bestMelee) end)
                    return
                end
            end
        end

        if #targets == 0 then
            samplePingMs(now, true)
            return
        end
        if not isMelee or not equippedTool or equippedTool.Parent ~= char or now < toolReadyAt then
            samplePingMs(now, true)
            return
        end

        local curPing = samplePingMs(now, rate <= 25)
        if rate > 25 then
            if now < pingPauseUntil then
                antiDebuff.lastMeleeHitAt = now
                return
            end
            local emergencyThresh = math.max(basePingMs + 160, 290)
            if curPing > emergencyThresh or ((curPing - prevPingMs) > 70 and curPing > 180) then
                pingPauseUntil = now + 0.35
                antiDebuff.lastMeleeHitAt = now
                return
            end
        end

        local maxCap = 750
        local frameBurstCap = 12
        local antiPing = (rate > 15)
        local effRate = math.min(rate, maxCap)
        local maxBurst = frameBurstCap
        local pressure = 0
        if rate > 25 then
            local softThresh = math.max(basePingMs + 20, 105)
            local hardThresh = math.max(basePingMs + 100, 200)
            if curPing > softThresh then
                pressure = math.clamp((curPing - softThresh) / math.max(hardThresh - softThresh, 1), 0, 1)
                local scale = (1 - pressure) * (1 - pressure)
                effRate = math.max(8, 8 + (effRate - 8) * scale)
                maxBurst = math.max(1, math.floor(1 + (frameBurstCap - 1) * scale))
            end
        end

        local interval = 1 / math.clamp(effRate, 0.01, maxCap)
        if (now - antiDebuff.lastMeleeHitAt) < interval then
            return
        end
        local maxBacklog = (pressure > 0.25) and (interval * math.min(maxBurst, 2)) or math.max(interval * maxBurst, 0.02)
        if (now - antiDebuff.lastMeleeHitAt) > maxBacklog then
            antiDebuff.lastMeleeHitAt = now - maxBacklog
        end

        local swingName = (equippedTool:FindFirstChild("Swing") and "Swing")
            or (equippedTool:FindFirstChild("Swing2") and "Swing2")
            or (equippedTool:FindFirstChild("Swing3") and "Swing3")
            or "Swing"

        if cfg.InfStamina and StaminaMod and StaminaMod.stamina then
            StaminaMod.stamina.Value = 100
        end

        pcall(function()
            equippedTool:SetAttribute("isSwinging", false)
            if antiPing then
                RemoteMessenger.SendServer("beginSwing", equippedTool, swingName)
            end
            local burst = 0
            while burst < maxBurst and (now - antiDebuff.lastMeleeHitAt) >= interval do
                burst += 1
                antiDebuff.lastMeleeHitAt += interval
                if not antiPing then
                    RemoteMessenger.SendServer("beginSwing", equippedTool, swingName)
                end
                if antiPing and #targets > 1 then
                    targetRRIdx = (targetRRIdx % #targets) + 1
                    local trg = targets[targetRRIdx]
                    if trg and trg.hitPart and trg.hitPart.Parent then
                        RemoteMessenger.SendServer("resetMultiple", equippedTool)
                        RemoteMessenger.SendServer("toolHit", equippedTool, trg.hitPart, trg.hitPart.Position)
                    end
                else
                    for _, trg in ipairs(targets) do
                        if trg.hitPart and trg.hitPart.Parent then
                            RemoteMessenger.SendServer("resetMultiple", equippedTool)
                            RemoteMessenger.SendServer("toolHit", equippedTool, trg.hitPart, trg.hitPart.Position)
                        end
                    end
                end
                if not antiPing then
                    RemoteMessenger.SendServer("endSwing", equippedTool)
                end
            end
            if antiPing then
                RemoteMessenger.SendServer("endSwing", equippedTool)
            end
        end)

        lastToolHitAt[equippedTool] = now
    end
end

-- === 6. SPRINT HOOK FOR SMOOTH WALKSPEED SLIDER (1..300) & AUTO-ASSIST WALK LOCK ===
local assistSuppressSpeed = false
if SprintMod and type(SprintMod.getOriginalSpeed) == "function" then
    if not getgenv()._Wraith_OrigGetSpeed then
        getgenv()._Wraith_OrigGetSpeed = SprintMod.getOriginalSpeed
    end
    local origGetSpeed = getgenv()._Wraith_OrigGetSpeed
    SprintMod.getOriginalSpeed = function(char, ...)
        if alive and assistSuppressSpeed then
            return 16
        end
        if alive and cfg.SpeedEnabled then
            return cfg.WalkSpeed
        end
        return origGetSpeed(char, ...)
    end
end
if SprintMod and type(SprintMod.Sprint) == "function" then
    if not getgenv()._Wraith_OrigSprintFn then
        getgenv()._Wraith_OrigSprintFn = SprintMod.Sprint
    end
    local origSprintFn = getgenv()._Wraith_OrigSprintFn
    SprintMod.Sprint = function(self, wantSprint, ...)
        if alive and assistSuppressSpeed and wantSprint then
            return
        end
        return origSprintFn(self, wantSprint, ...)
    end
end

-- === 7. TELEPORT WARNING ESP + BOSS HAZARD & TOP-RIGHT PITY / STATUS OVERLAY + TELEGRAM ===
local activeTPWarnings = {}
local function clearTPWarnings()
    for _, w in ipairs(activeTPWarnings) do
        pcall(function() if w and w.Parent then w:Destroy() end end)
    end
    table.clear(activeTPWarnings)
end

local oldOverlay = guiParent:FindFirstChild("C4_Wraith_Overlay")
if oldOverlay then oldOverlay:Destroy() end

local overlayGui = Instance.new("ScreenGui")
overlayGui.Name = "C4_Wraith_Overlay"
overlayGui.ResetOnSpawn = false
overlayGui.IgnoreGuiInset = true
overlayGui.DisplayOrder = 999999
overlayGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
overlayGui.Parent = guiParent

local TweenService = game:GetService("TweenService")

local srFrame = Instance.new("Frame")
srFrame.Name = "PuzishSRHud"
srFrame.Size = UDim2.fromOffset(356, 106)
srFrame.Position = UDim2.new(1, -16, 0, 16)
srFrame.AnchorPoint = Vector2.new(1, 0)
srFrame.BackgroundColor3 = Color3.fromRGB(19, 20, 26)
srFrame.BackgroundTransparency = 0.06
srFrame.BorderSizePixel = 0
srFrame.Active = true
srFrame.Visible = cfg.SpecialRoundHUD
srFrame.Parent = overlayGui
Instance.new("UICorner", srFrame).CornerRadius = UDim.new(0, 8)
local srStroke = Instance.new("UIStroke", srFrame)
srStroke.Thickness = 1
srStroke.Color = Color3.fromRGB(48, 52, 68)
srStroke.Transparency = 0

-- Drag support (event-driven, zero per-frame loop)
do
    local dragging = false
    local dragStart, startPos
    track(srFrame.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = inp.Position
            startPos = srFrame.Position
            inp.Changed:Connect(function()
                if inp.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end))
    track(UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local delta = inp.Position - dragStart
            srFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
end

-- Row 1: phase dot + Mode + Luck label
local srPhaseDot = Instance.new("Frame")
srPhaseDot.Size = UDim2.fromOffset(7, 7)
srPhaseDot.Position = UDim2.fromOffset(10, 15)
srPhaseDot.AnchorPoint = Vector2.new(0, 0.5)
srPhaseDot.BackgroundColor3 = Color3.fromRGB(235, 186, 72)
srPhaseDot.BorderSizePixel = 0
srPhaseDot.Parent = srFrame
Instance.new("UICorner", srPhaseDot).CornerRadius = UDim.new(1, 0)

local srModeLbl = Instance.new("TextLabel")
srModeLbl.Size = UDim2.new(1, -124, 0, 18)
srModeLbl.Position = UDim2.fromOffset(22, 6)
srModeLbl.BackgroundTransparency = 1
srModeLbl.Font = Enum.Font.GothamSemibold
srModeLbl.TextSize = 13
srModeLbl.TextXAlignment = Enum.TextXAlignment.Left
srModeLbl.TextTruncate = Enum.TextTruncate.AtEnd
srModeLbl.TextColor3 = Color3.fromRGB(236, 238, 245)
srModeLbl.Text = "RESET"
srModeLbl.Parent = srFrame

local srLuckPill = Instance.new("Frame")
srLuckPill.Size = UDim2.fromOffset(88, 18)
srLuckPill.Position = UDim2.new(1, -10, 0, 6)
srLuckPill.AnchorPoint = Vector2.new(1, 0)
srLuckPill.BackgroundColor3 = Color3.fromRGB(28, 30, 39)
srLuckPill.BorderSizePixel = 0
srLuckPill.Parent = srFrame
Instance.new("UICorner", srLuckPill).CornerRadius = UDim.new(0, 4)
local srLuckStroke = Instance.new("UIStroke", srLuckPill)
srLuckStroke.Thickness = 1
srLuckStroke.Color = Color3.fromRGB(58, 63, 82)
srLuckStroke.Transparency = 0

local srLuckLbl = Instance.new("TextLabel")
srLuckLbl.Size = UDim2.fromScale(1, 1)
srLuckLbl.BackgroundTransparency = 1
srLuckLbl.Font = Enum.Font.GothamMedium
srLuckLbl.TextSize = 11
srLuckLbl.TextColor3 = Color3.fromRGB(185, 224, 198)
srLuckLbl.Text = "Luck 100%"
srLuckLbl.Parent = srLuckPill

-- Row 2: phase timer + day/night lengths
local srTimeLbl = Instance.new("TextLabel")
srTimeLbl.Size = UDim2.new(0.58, -10, 0, 14)
srTimeLbl.Position = UDim2.fromOffset(10, 28)
srTimeLbl.BackgroundTransparency = 1
srTimeLbl.Font = Enum.Font.GothamMedium
srTimeLbl.TextSize = 11
srTimeLbl.TextXAlignment = Enum.TextXAlignment.Left
srTimeLbl.TextColor3 = Color3.fromRGB(214, 218, 230)
srTimeLbl.Text = "Day --:-- / --:--"
srTimeLbl.Parent = srFrame

local srLengthsLbl = Instance.new("TextLabel")
srLengthsLbl.Size = UDim2.new(0.42, -10, 0, 14)
srLengthsLbl.Position = UDim2.new(1, -10, 0, 28)
srLengthsLbl.AnchorPoint = Vector2.new(1, 0)
srLengthsLbl.BackgroundTransparency = 1
srLengthsLbl.Font = Enum.Font.Gotham
srLengthsLbl.TextSize = 10
srLengthsLbl.TextXAlignment = Enum.TextXAlignment.Right
srLengthsLbl.TextColor3 = Color3.fromRGB(132, 138, 158)
srLengthsLbl.Text = "D 3:00 · N 5:00"
srLengthsLbl.Parent = srFrame

-- Row 3: smooth phase progress bar
local srBarBg = Instance.new("Frame")
srBarBg.Size = UDim2.new(1, -20, 0, 4)
srBarBg.Position = UDim2.fromOffset(10, 45)
srBarBg.BackgroundColor3 = Color3.fromRGB(34, 37, 48)
srBarBg.BorderSizePixel = 0
srBarBg.Parent = srFrame
Instance.new("UICorner", srBarBg).CornerRadius = UDim.new(1, 0)

local srBarFill = Instance.new("Frame")
srBarFill.Size = UDim2.fromScale(0, 1)
srBarFill.BackgroundColor3 = Color3.fromRGB(235, 186, 72)
srBarFill.BorderSizePixel = 0
srBarFill.Parent = srBarBg
Instance.new("UICorner", srBarFill).CornerRadius = UDim.new(1, 0)

-- Row 4: clean weather line
local srWeatherLbl = Instance.new("TextLabel")
srWeatherLbl.Size = UDim2.new(1, -20, 0, 14)
srWeatherLbl.Position = UDim2.fromOffset(10, 53)
srWeatherLbl.BackgroundTransparency = 1
srWeatherLbl.Font = Enum.Font.Gotham
srWeatherLbl.TextSize = 11
srWeatherLbl.TextXAlignment = Enum.TextXAlignment.Left
srWeatherLbl.TextColor3 = Color3.fromRGB(154, 162, 184)
srWeatherLbl.Text = "Weather: ..."
srWeatherLbl.Parent = srFrame

-- Row 5: 3 flat symmetrical pity cells (356 - 20 = 336 = 3 * 108 + 2 * 6)
local srPityCards = {}
local function makePityCard(idx, label, maxVal, col)
    local card = Instance.new("Frame")
    card.Size = UDim2.fromOffset(108, 28)
    card.Position = UDim2.fromOffset(10 + (idx - 1) * 114, 71)
    card.BackgroundColor3 = Color3.fromRGB(26, 28, 36)
    card.BorderSizePixel = 0
    card.Parent = srFrame
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 5)
    local st = Instance.new("UIStroke", card)
    st.Thickness = 1
    st.Color = Color3.fromRGB(46, 50, 64)
    st.Transparency = 0

    local nm = Instance.new("TextLabel")
    nm.Size = UDim2.fromOffset(38, 14)
    nm.Position = UDim2.fromOffset(7, 4)
    nm.BackgroundTransparency = 1
    nm.Font = Enum.Font.GothamSemibold
    nm.TextSize = 10
    nm.TextXAlignment = Enum.TextXAlignment.Left
    nm.TextColor3 = col
    nm.Text = label
    nm.Parent = card

    local vl = Instance.new("TextLabel")
    vl.Size = UDim2.fromOffset(56, 14)
    vl.Position = UDim2.new(1, -7, 0, 4)
    vl.AnchorPoint = Vector2.new(1, 0)
    vl.BackgroundTransparency = 1
    vl.Font = Enum.Font.GothamMedium
    vl.TextSize = 10
    vl.TextXAlignment = Enum.TextXAlignment.Right
    vl.TextColor3 = Color3.fromRGB(224, 228, 238)
    vl.Text = "?/" .. tostring(maxVal)
    vl.Parent = card

    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, -14, 0, 3)
    bg.Position = UDim2.fromOffset(7, 21)
    bg.BackgroundColor3 = Color3.fromRGB(38, 41, 52)
    bg.BorderSizePixel = 0
    bg.Parent = card
    Instance.new("UICorner", bg).CornerRadius = UDim.new(1, 0)

    local fl = Instance.new("Frame")
    fl.Size = UDim2.fromScale(0, 1)
    fl.BackgroundColor3 = col
    fl.BorderSizePixel = 0
    fl.Parent = bg
    Instance.new("UICorner", fl).CornerRadius = UDim.new(1, 0)

    srPityCards[label] = { card = card, stroke = st, valLbl = vl, fill = fl, maxVal = maxVal, col = col }
end

makePityCard(1, "GSR", 75, Color3.fromRGB(232, 96, 114))
makePityCard(2, "PSR", 50, Color3.fromRGB(232, 186, 76))
makePityCard(3, "SR", 20, Color3.fromRGB(92, 184, 232))

-- Legacy compatibility references
local srCounters = { Parent = nil, Text = "" }
local srStatus = { Parent = nil, Text = "" }

local srAlert = Instance.new("TextLabel")
srAlert.Size = UDim2.new(1, -20, 0, 20)
srAlert.Position = UDim2.fromOffset(10, 105)
srAlert.BackgroundColor3 = Color3.fromRGB(38, 30, 22)
srAlert.BackgroundTransparency = 0.1
srAlert.Font = Enum.Font.GothamSemibold
srAlert.TextSize = 11
srAlert.TextXAlignment = Enum.TextXAlignment.Center
srAlert.TextColor3 = Color3.fromRGB(240, 200, 90)
srAlert.Text = ""
srAlert.Visible = false
srAlert.Parent = srFrame
Instance.new("UICorner", srAlert).CornerRadius = UDim.new(0, 4)

local function fmtClockMMSS(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
end

local lastSrHudSig = ""
local function tweenBar(bar, frac, dur)
    local target = UDim2.new(math.clamp(frac, 0, 1), 0, 1, 0)
    if bar.Size == target then return end
    if TweenService then
        TweenService:Create(bar, TweenInfo.new(dur or 0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = target }):Play()
    else
        bar.Size = target
    end
end

local function updateSpecialRoundHud(s, pityTbl)
    if not srFrame or not srFrame.Parent or not cfg.SpecialRoundHUD then return end
    local vals = ReplicatedStorage:FindFirstChild("Values")
    local misc = vals and vals:FindFirstChild("Misc")
    local dLen = (misc and misc:FindFirstChild("dayLength") and tonumber(misc.dayLength.Value)) or 180
    local nLen = (misc and misc:FindFirstChild("nightLength") and tonumber(misc.nightLength.Value)) or 300
    local phase = tostring(s and s.phase or "Day")
    local isNight = string.lower(phase):find("night") ~= nil
    local maxLen = math.max(1, isNight and nLen or dLen)
    local curT = math.max(0, tonumber(s and s.curTime) or 0)
    local mode = tostring(s and s.mode or "?")
    local weather = tostring(s and s.weather or "?")
    local luck = tonumber(s and s.totalLuckPct) or 100
    local gsr = pityTbl and pityTbl.GSR
    local psr = pityTbl and pityTbl.PSR
    local sr = pityTbl and pityTbl.SR

    local sig = string.format("%s|%s|%d|%d|%d|%s|%d|%s|%s|%s", mode, phase, curT, dLen, nLen, weather, luck, tostring(gsr), tostring(psr), tostring(sr))
    if sig == lastSrHudSig then return end

    local phaseCol = isNight and Color3.fromRGB(130, 148, 224) or Color3.fromRGB(235, 186, 72)
    srPhaseDot.BackgroundColor3 = phaseCol
    srBarFill.BackgroundColor3 = phaseCol
    srModeLbl.Text = mode
    srTimeLbl.Text = string.format("%s  %s / %s", isNight and "Night" or "Day", fmtClockMMSS(curT), fmtClockMMSS(maxLen))
    srLengthsLbl.Text = string.format("D %s · N %s", fmtClockMMSS(dLen), fmtClockMMSS(nLen))
    tweenBar(srBarFill, curT / maxLen, 0.45)

    local wLow = string.lower(weather)
    if wLow:find("typhoon") or wLow:find("windstorm") or wLow:find("blizzard") or wLow:find("thunder") or wLow:find("blood") then
        srWeatherLbl.TextColor3 = Color3.fromRGB(232, 168, 104)
    else
        srWeatherLbl.TextColor3 = Color3.fromRGB(154, 162, 184)
    end
    srWeatherLbl.Text = "Weather: " .. weather

    srLuckLbl.Text = string.format("Luck %d%%", luck)
    if luck >= 250 then
        srLuckStroke.Color = Color3.fromRGB(185, 152, 68)
        srLuckLbl.TextColor3 = Color3.fromRGB(240, 206, 106)
    elseif luck >= 150 then
        srLuckStroke.Color = Color3.fromRGB(64, 168, 118)
        srLuckLbl.TextColor3 = Color3.fromRGB(122, 228, 174)
    else
        srLuckStroke.Color = Color3.fromRGB(58, 63, 82)
        srLuckLbl.TextColor3 = Color3.fromRGB(190, 198, 216)
    end

    local function setPityCard(key, num)
        local c = srPityCards[key]
        if not c then return end
        local n = tonumber(num)
        if n then
            c.valLbl.Text = string.format("%d/%d", n, c.maxVal)
            tweenBar(c.fill, n / c.maxVal, 0.35)
            c.stroke.Color = (n >= c.maxVal) and c.col or Color3.fromRGB(46, 50, 64)
        else
            c.valLbl.Text = "?/" .. tostring(c.maxVal)
            tweenBar(c.fill, 0, 0.25)
            c.stroke.Color = Color3.fromRGB(46, 50, 64)
        end
    end
    setPityCard("GSR", gsr)
    setPityCard("PSR", psr)
    setPityCard("SR", sr)
    lastSrHudSig = sig
end
antiDebuff.updateSpecialRoundHud = updateSpecialRoundHud

local hzFrame = Instance.new("Frame")
hzFrame.Size = UDim2.fromOffset(360, 36)
hzFrame.Position = UDim2.new(0.5, 0, 0, 18)
hzFrame.AnchorPoint = Vector2.new(0.5, 0)
hzFrame.BackgroundColor3 = Color3.fromRGB(45, 12, 18)
hzFrame.BackgroundTransparency = 0.08
hzFrame.BorderSizePixel = 0
hzFrame.Visible = false
hzFrame.Parent = overlayGui
Instance.new("UICorner", hzFrame).CornerRadius = UDim.new(0, 6)
local hzStroke = Instance.new("UIStroke", hzFrame)
hzStroke.Thickness = 1.5
hzStroke.Color = Color3.fromRGB(255, 75, 95)

local hzLabel = Instance.new("TextLabel")
hzLabel.Size = UDim2.fromScale(1, 1)
hzLabel.BackgroundTransparency = 1
hzLabel.Font = Enum.Font.Code
hzLabel.TextSize = 14
hzLabel.TextColor3 = Color3.fromRGB(255, 190, 190)
hzLabel.Text = ""
hzLabel.Parent = hzFrame

local hzSeq = 0
local function showHazardAlert(text, col, duration)
    if not alive or not cfg.HazardAlerts then return end
    if setthreadidentity then pcall(setthreadidentity, 2); pcall(setthreadidentity, 8) end
    hzSeq += 1
    local mySeq = hzSeq
    pcall(function()
        hzLabel.Text = "⚠ " .. tostring(text) .. " ⚠"
        hzStroke.Color = col or Color3.fromRGB(255, 75, 95)
        hzFrame.Visible = true
    end)
    task.delay(duration or 4, function()
        if setthreadidentity then pcall(setthreadidentity, 2); pcall(setthreadidentity, 8) end
        pcall(function()
            if hzSeq == mySeq and hzFrame and hzFrame.Parent then
                hzFrame.Visible = false
            end
        end)
    end)
end

local tierColors = {
    SR  = Color3.fromRGB(255, 215, 70),
    PSR = Color3.fromRGB(255, 115, 45),
    GSR = Color3.fromRGB(210, 75, 255),
    SSR = Color3.fromRGB(60, 255, 240),
}

local pityCounts = HttpService:JSONDecode("{}")
local prevPityCounts = HttpService:JSONDecode("{}")
local prevDayCounts = HttpService:JSONDecode("{}")
local alertedForReset = HttpService:JSONDecode("{}")
local srSeq = 0
local lastTgTier = nil
local lastTgTime = 0

local function getGameSnapshot()
    local vals = ReplicatedStorage:FindFirstChild("Values")
    local curTime = vals and vals:FindFirstChild("currentTime") and vals.currentTime.Value or 0
    local phase = tostring(workspace:GetAttribute("Time") or "?")
    local mode = tostring(workspace:GetAttribute("currentMode") or (vals and vals:FindFirstChild("currentMode") and vals.currentMode.Value) or "Standard")
    local weather = tostring(workspace:GetAttribute("Weather") or "Clear")
    local sLuck = tonumber(vals and vals:GetAttribute("serverLuck")) or 1
    local dLuck = tonumber(vals and vals:GetAttribute("donationLuck")) or 0
    local totalLuckPct = math.floor((sLuck + dLuck) * 100 + 0.5)
    local isSaving = vals and vals:GetAttribute("isSaving")
    local pityTimer = lp:GetAttribute("pityTimer")
    local elapsed = math.floor(os.clock() - sessionStats.startTime)
    return {
        curTime = curTime,
        phase = phase,
        mode = mode,
        weather = weather,
        totalLuckPct = totalLuckPct,
        isSaving = isSaving,
        pityTimer = pityTimer,
        plrCount = #Players:GetPlayers(),
        maxPlrs = Players.MaxPlayers,
        mins = math.floor(elapsed / 60),
        secs = elapsed % 60,
    }
end

local function buildTgControlMarkup()
    local rows = {
        {
            { text = "Auto Scraps: " .. (cfg.AutoScraps and "ON" or "OFF"), callback_data = "toggle_scraps" },
            { text = "Auto Assist: " .. (cfg.AutoAssist and "ON" or "OFF"), callback_data = "toggle_assist" },
        },
        {
            { text = "Screen", callback_data = "take_screen" },
        },
    }
    local appUrl = type(antiDebuff) == "table" and antiDebuff.miniAppUrl or nil
    if type(appUrl) == "string" and appUrl:sub(1, 8) == "https://" then
        table.insert(rows[2], { text = "📱 Open Hub + Screen", web_app = { url = appUrl } })
    end
    return { inline_keyboard = rows }
end

local function tgSendRaw(text, notifyOnResult, replyMarkup)
    local httpRequest = request or http_request or (syn and syn.request) or (fluxus and fluxus.request)
    if not httpRequest then
        if notifyOnResult and LibraryRef then
            LibraryRef:Notify("HTTP request() is not supported by your executor", 4)
        end
        return
    end
    local token = tostring(cfg.TgBotToken or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local chatId = tostring(cfg.TgChatId or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if token == "" or chatId == "" then
        if notifyOnResult and LibraryRef then
            LibraryRef:Notify("Enter Bot Token and Chat ID in Telegram Alert", 4)
        end
        return
    end
    task.spawn(function()
        local payload = {
            chat_id = chatId,
            text = text,
            parse_mode = "HTML",
        }
        if replyMarkup == nil then
            replyMarkup = buildTgControlMarkup()
        end
        if replyMarkup then
            payload.reply_markup = replyMarkup
        end
        local ok, res = pcall(httpRequest, {
            Url = "https://api.telegram.org/bot" .. token .. "/sendMessage",
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = HttpService:JSONEncode(payload),
        })
        if notifyOnResult and LibraryRef then
            if ok and type(res) == "table" and (res.StatusCode == 200 or res.Success) then
                LibraryRef:Notify("TG test sent!", 3)
            else
                local code = type(res) == "table" and tostring(res.StatusCode) or tostring(res)
                LibraryRef:Notify("TG error: " .. code, 5)
            end
        end
    end)
end

local function buildFullTgInfoText(header)
    local s = getGameSnapshot()
    return string.format(
        "%s\nMode: <code>%s</code> | Phase: <code>%s (%ds)</code>\nWeather: <code>%s</code> | Luck: <b>%d%%</b>\nPlayers: %d/%d\nPity: GSR=<b>%s</b> | PSR=<b>%s</b> | SR=<b>%s</b>\nSession: %02d:%02d | Nights: %d | Scraps: %d\nSpecials: %d (%s)\nAutoScraps: <b>%s</b> | AutoAssist: <b>%s</b>\n\nCommands: /start /pity /weather /scraps /screen /status",
        header,
        s.mode, s.phase, s.curTime,
        s.weather, s.totalLuckPct,
        s.plrCount, s.maxPlrs,
        tostring(pityCounts.GSR or "?"),
        tostring(pityCounts.PSR or "?"),
        tostring(pityCounts.SR or "?"),
        s.mins, s.secs, sessionStats.nights, sessionStats.scraps,
        sessionStats.specials, tostring(sessionStats.lastSpecial),
        cfg.AutoScraps and "ON" or "OFF",
        cfg.AutoAssist and "ON" or "OFF"
    )
end

local function sendTelegramAlert(tier, isTest)
    if not isTest then
        local now = os.clock()
        if lastTgTier == tier and (now - lastTgTime) < 25 then
            return
        end
        lastTgTier = tier
        lastTgTime = now
    end
    local header = isTest and "🧪 <b>[THE WRAITH] TEST PING</b>" or string.format("🚨 <b>[THE WRAITH] %s THIS NIGHT!</b>", tostring(tier))
    tgSendRaw(buildFullTgInfoText(header), isTest)
end

local function triggerPityAlert(tier)
    srSeq += 1
    local mySeq = srSeq
    if sessionStats.lastSpecial ~= tier or (os.clock() - (sessionStats._lastSpecAt or 0)) > 15 then
        sessionStats.specials += 1
        sessionStats.lastSpecial = tier
        sessionStats._lastSpecAt = os.clock()
    end
    if cfg.TgNotify then
        sendTelegramAlert(tier, false)
    end
    if cfg.SpecialRoundHUD then
        if setthreadidentity then pcall(setthreadidentity, 2); pcall(setthreadidentity, 8) end
        pcall(function()
            local col = tierColors[tier] or Color3.fromRGB(255, 215, 70)
            srStroke.Color = col
            srAlert.TextColor3 = col
            srAlert.Text = string.format("%s THIS NIGHT", tier)
            srAlert.Visible = true
            srFrame.Size = UDim2.fromOffset(356, 132)
        end)
        task.delay(10, function()
            if setthreadidentity then pcall(setthreadidentity, 2); pcall(setthreadidentity, 8) end
            pcall(function()
                if alive and srSeq == mySeq and srFrame and srFrame.Parent then
                    srAlert.Visible = false
                    srFrame.Size = UDim2.fromOffset(356, 106)
                    srStroke.Color = Color3.fromRGB(48, 52, 68)
                end
            end)
        end)
    end
end

local function isAtPityCap(tier, num)
    if tier == "SR" then
        return num >= 20
    elseif tier == "PSR" then
        return num >= 50
    elseif tier == "GSR" then
        return num >= 75
    end
    return false
end

local function isResetFromLowerToCap(tier, prev, num)
    if prev == nil then return false end
    if tier == "SR" then
        return prev >= 1 and prev <= 19 and num >= 20
    elseif tier == "PSR" then
        return prev >= 1 and prev <= 49 and num >= 50
    elseif tier == "GSR" then
        return prev >= 1 and prev <= 74 and num >= 75
    end
    return false
end

local lastRemotePityFetch = 0
local function readShopPityCounters(checkDayPassed)
    if not alive then return end
    if setthreadidentity then pcall(setthreadidentity, 2); pcall(setthreadidentity, 8) end
    pcall(function()
        if srFrame and srFrame.Parent then
            srFrame.Visible = cfg.SpecialRoundHUD
        end
    end)

    local function applyTierValue(tier, num, allowDayCheck)
        if not tier or type(num) ~= "number" then return end
        local prev = prevPityCounts[tier]
        pityCounts[tier] = num
        local firedReset = false
        if isResetFromLowerToCap(tier, prev, num) then
            if not alertedForReset[tier] then
                alertedForReset[tier] = true
                firedReset = true
                triggerPityAlert(tier)
            end
        elseif not isAtPityCap(tier, num) then
            alertedForReset[tier] = false
        end
        if allowDayCheck then
            local prevDay = prevDayCounts[tier]
            if prevDay ~= nil and num == prevDay and isAtPityCap(tier, num) and not firedReset then
                triggerPityAlert(tier)
            end
            prevDayCounts[tier] = num
        elseif prevDayCounts[tier] == nil then
            prevDayCounts[tier] = num
        end
        prevPityCounts[tier] = num
    end

    local function updateCountersLabel()
        if setthreadidentity then pcall(setthreadidentity, 2); pcall(setthreadidentity, 8) end
        pcall(function()
            if srCounters and srCounters.Parent then
                srCounters.Text = string.format(
                    "GSR: %s  |  PSR: %s  |  SR: %s",
                    tostring(pityCounts.GSR or "?"),
                    tostring(pityCounts.PSR or "?"),
                    tostring(pityCounts.SR or "?")
                )
            end
        end)
    end

    local function readShopUI(allowDayCheck)
        local pg = lp:FindFirstChild("PlayerGui")
        local shp = pg and pg:FindFirstChild("Shop")
        local mn = shp and shp:FindFirstChild("Main")
        local cnt = mn and mn:FindFirstChild("Counter")
        local scr = cnt and cnt:FindFirstChild("scroll")
        if scr then
            for _, child in ipairs(scr:GetChildren()) do
                if child:IsA("TextLabel") then
                    local tier, numStr = string.match(child.Text or "", "^(%u+):%s*(%d+)%s*DAYS")
                    local num = tonumber(numStr)
                    if tier and num then
                        applyTierValue(tier, num, allowDayCheck)
                    end
                end
            end
        end
    end

    local now = os.clock()
    if checkDayPassed then
        local gotFromServer = false
        if RemoteMessenger and type(RemoteMessenger.GetFromServer) == "function" then
            lastRemotePityFetch = now
            local okP, pityData = pcall(RemoteMessenger.GetFromServer, "getPityData")
            if alive and okP and type(pityData) == "table" then
                for tier, info in pairs(pityData) do
                    if type(info) == "table" and type(info.daysUntil) == "number" and type(info.daysWithout) == "number" then
                        applyTierValue(tostring(tier), info.daysUntil - info.daysWithout, true)
                        gotFromServer = true
                    end
                end
            end
        end
        if not gotFromServer then
            readShopUI(true)
        end
        updateCountersLabel()
        return
    end

    readShopUI(false)
    if RemoteMessenger and type(RemoteMessenger.GetFromServer) == "function" and (now - lastRemotePityFetch) >= 10 then
        lastRemotePityFetch = now
        task.spawn(function()
            local okP, pityData = pcall(RemoteMessenger.GetFromServer, "getPityData")
            if alive and okP and type(pityData) == "table" then
                for tier, info in pairs(pityData) do
                    if type(info) == "table" and type(info.daysUntil) == "number" and type(info.daysWithout) == "number" then
                        applyTierValue(tostring(tier), info.daysUntil - info.daysWithout, false)
                    end
                end
                updateCountersLabel()
            end
        end)
    end
    updateCountersLabel()
end

task.spawn(function()
    local pg = lp:WaitForChild("PlayerGui", 10)
    local shp = pg and pg:WaitForChild("Shop", 10)
    local scr = shp and shp:WaitForChild("Main", 10) and shp.Main:WaitForChild("Counter", 10) and shp.Main.Counter:WaitForChild("scroll", 10)
    if scr then
        local function hookLabel(lbl)
            if lbl:IsA("TextLabel") then
                track(lbl:GetPropertyChangedSignal("Text"):Connect(function()
                    readShopPityCounters(false)
                end))
            end
        end
        for _, c in ipairs(scr:GetChildren()) do hookLabel(c) end
        track(scr.ChildAdded:Connect(function(c)
            hookLabel(c)
            task.defer(function() readShopPityCounters(false) end)
        end))
    end
    readShopPityCounters(false)
end)

local lastTimeAttr = workspace:GetAttribute("Time")
track(workspace:GetAttributeChangedSignal("Time"):Connect(function()
    local cur = workspace:GetAttribute("Time")
    if cur == "Day" then
        if lastTimeAttr == "Night" then
            sessionStats.nights += 1
        end
        task.delay(1.5, function()
            readShopPityCounters(true)
        end)
    end
    lastTimeAttr = cur
end))


local lastLootObjTarget = nil
if RemoteMessenger and type(RemoteMessenger.AddListener) == "function" then
    local function regRM(cmd, fn)
        local lObj = RemoteMessenger.AddListener(cmd, fn)
        if lObj and type(lObj.StopListening) == "function" then
            table.insert(conns, { Disconnect = function() pcall(lObj.StopListening, lObj) end })
        end
    end

    regRM("collectScrap", function()
        if alive then
            sessionStats.scraps += 1
        end
    end)

    regRM("getData", function(lootData)
        if not alive or not cfg.AutoLootItems or type(lootData) ~= "table" or type(lootData.Contents) ~= "table" then return end
        local targetObj = lastLootObjTarget
        if not (targetObj and targetObj.Parent) then
            local pg = lp:FindFirstChild("PlayerGui")
            local lg = pg and pg:FindFirstChild("Loot")
            local lo = lg and lg:FindFirstChild("main") and lg.main:FindFirstChild("Frame") and lg.main.Frame:FindFirstChild("LootObject")
            targetObj = lo and lo.Value
        end
        if not (targetObj and targetObj.Parent) then return end
        local char = lp.Character
        local bp = lp:FindFirstChild("Backpack")
        for _, itemInfo in ipairs(lootData.Contents) do
            local itemName = type(itemInfo) == "table" and itemInfo.name
            if type(itemName) == "string" and itemName ~= "" then
                local alreadyOwns = (char and char:FindFirstChild(itemName)) or (bp and bp:FindFirstChild(itemName))
                if not alreadyOwns then
                    pcall(RemoteMessenger.SendServer, "collectLOOTING", targetObj, itemName)
                end
            end
        end
    end)

    regRM("modeNotif", function(p11, p12)
        if not alive then return end
        local s1 = p11 and tostring(p11) or nil
        local s2 = p12 and tostring(p12) or nil
        local tier = (tierColors[s1] and s1) or (tierColors[s2] and s2)
        if tier then
            triggerPityAlert(tier)
        end
    end)

    regRM("teleportingWarning", function(initPos, targetPart, dist, duration)
        if not alive or not cfg.TPWarningESP or not targetPart or not targetPart:IsA("BasePart") then return end
        local hl = Instance.new("Highlight")
        hl.Name = "C4_TPWarnHL"
        hl.FillColor = Color3.fromRGB(190, 50, 255)
        hl.OutlineColor = Color3.fromRGB(80, 255, 255)
        hl.FillTransparency = 0.25
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Adornee = targetPart
        hl.Parent = targetPart

        local bb = Instance.new("BillboardGui")
        bb.Name = "C4_TPWarnBB"
        bb.Size = UDim2.fromOffset(180, 32)
        bb.StudsOffset = Vector3.new(0, 3.5, 0)
        bb.AlwaysOnTop = true
        bb.Adornee = targetPart
        bb.Parent = targetPart

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.fromScale(1, 1)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Code
        lbl.TextSize = 13
        lbl.TextColor3 = Color3.fromRGB(255, 95, 255)
        lbl.TextStrokeTransparency = 0
        lbl.Text = "⚠ WRAITH TP TARGET ⚠"
        lbl.Parent = bb

        table.insert(activeTPWarnings, hl)
        table.insert(activeTPWarnings, bb)
        task.delay((type(duration) == "number" and duration or 6) + 1, function()
            pcall(function() hl:Destroy() end)
            pcall(function() bb:Destroy() end)
        end)
    end)

    antiDebuff.hazardDispatch = showHazardAlert
    local hazardEvents = {
        { "BLOOD_TARGET", "BLOODBORNE TARGET ON YOU", Color3.fromRGB(255, 40, 60), 4 },
        { "hades_skill_target", "HADES SKILL TARGET", Color3.fromRGB(255, 85, 40), 4 },
        { "nuclear_explode", "HADES NUCLEAR EXPLOSION!", Color3.fromRGB(255, 60, 20), 4.5 },
        { "brave_blade", "HADES BRAVE BLADE!", Color3.fromRGB(255, 110, 40), 3.5 },
        { "UNDEAD_BOSS_KILLED", "HADES DEFEATED", Color3.fromRGB(120, 255, 140), 4 },
        { "OverflowRageIntro", "TARTARUS OVERFLOW RAGE!", Color3.fromRGB(255, 45, 70), 4.5 },
        { "OverflowRageStart", "TARTARUS RAGE ACTIVE!", Color3.fromRGB(255, 35, 60), 4 },
        { "OverflowRageEnd", "TARTARUS RAGE ENDED", Color3.fromRGB(130, 255, 170), 3.5 },
        { "spikes_ability", "REDEMPTION SPIKES", Color3.fromRGB(255, 65, 65), 3.5 },
        { "pandemonium_begin", "PANDEMONIUM MINIGAME", Color3.fromRGB(255, 190, 50), 5 },
        { "red_circle_indicator", "DANGER ZONE INDICATOR", Color3.fromRGB(255, 60, 60), 3 },
        { "typhoon_warning", "TYPHOON KNOCKBACK INCOMING!", Color3.fromRGB(90, 190, 255), 4 },
        { "frozen_warning", "FROZEN PULSE WARNING", Color3.fromRGB(110, 235, 255), 4 },
        { "astralite_warning1", "ASTRALITE STRIKE", Color3.fromRGB(210, 120, 255), 4 },
        { "astralite_rage_warning", "ASTRALITE RAGE", Color3.fromRGB(255, 80, 240), 4.5 },
        { "astralite_boom", "ASTRALITE BOOM!", Color3.fromRGB(255, 110, 255), 4 },
        { "v01d_warning1", "V01D ATTACK WARNING", Color3.fromRGB(185, 60, 255), 4 },
    }
    -- Watch Windstorm / Typhoon / Thunderous weather changes & strong wind spikes
    do
        local lastWeatherWarn = 0
        local function checkWeatherHazard()
            if not alive or not cfg.HazardAlerts then return end
            local now = os.clock()
            if (now - lastWeatherWarn) < 8 then return end
            local w = string.lower(tostring(workspace:GetAttribute("Weather") or ""))
            local mode = string.lower(tostring(workspace:GetAttribute("currentMode") or ""))
            local windMag = workspace.GlobalWind and workspace.GlobalWind.Magnitude or 0
            if (w:find("windstorm") or mode:find("windstorm")) and windMag >= 18 then
                lastWeatherWarn = now
                showHazardAlert("WINDSTORM GUST / TORNADO WARNING!", Color3.fromRGB(120, 215, 255), 4)
            elseif (w:find("typhoon") or mode:find("typhoon")) and windMag >= 22 then
                lastWeatherWarn = now
                showHazardAlert("TYPHOON WIND SPIKE (KNOCKBACK)!", Color3.fromRGB(90, 190, 255), 4)
            elseif (w:find("thunder") or mode:find("thunderous")) and windMag >= 18 then
                lastWeatherWarn = now
                showHazardAlert("THUNDEROUS STORM WARNING!", Color3.fromRGB(255, 235, 90), 3.5)
            end
        end
        track(workspace:GetAttributeChangedSignal("Weather"):Connect(function()
            if not alive or not cfg.HazardAlerts then return end
            local w = tostring(workspace:GetAttribute("Weather") or "")
            local wl = string.lower(w)
            if wl:find("windstorm") or wl:find("typhoon") or wl:find("thunder") then
                showHazardAlert("WEATHER ALERT: " .. string.upper(w), Color3.fromRGB(100, 210, 255), 4)
            end
        end))
        track(workspace:GetAttributeChangedSignal("wind"):Connect(checkWeatherHazard))
        track(workspace:GetPropertyChangedSignal("GlobalWind"):Connect(checkWeatherHazard))
        local entsFolder = workspace:FindFirstChild("Entities")
        if entsFolder then
            track(entsFolder.ChildAdded:Connect(function(ch)
                if not alive or not cfg.HazardAlerts then return end
                local ln = string.lower(ch.Name)
                if ln:find("hades") or ln:find("tartarus") then
                    showHazardAlert("HALLOWEEN BOSS SPAWNED: " .. string.upper(ch.Name), Color3.fromRGB(255, 95, 35), 4.5)
                end
            end))
        end
    end
    for _, h in ipairs(hazardEvents) do
        local cmd, text, col, dur = h[1], h[2], h[3], h[4]
        antiDebuff.hazardMeta[cmd] = { text, col, dur }
        regRM(cmd, function()
            if not alive or not cfg.HazardAlerts then return end
            local now = os.clock()
            if (now - (antiDebuff.lastHazardTime[cmd] or 0)) <= 0.25 then return end
            antiDebuff.lastHazardTime[cmd] = now
            showHazardAlert(text, col, dur)
        end)
    end
    antiDebuff.wrapRemoteListeners()
end

-- === HELPERS: PROMPTS, TOUCH, EVADE, RADIATION BARRIER, SCRAPS & LOOT ===
local function firePrompt(prompt)
    if not prompt or not prompt:IsA("ProximityPrompt") then return end
    prompt.HoldDuration = 0
    if fireproximityprompt then
        pcall(fireproximityprompt, prompt)
    else
        pcall(function()
            prompt:InputHoldBegin()
            task.wait(0.05)
            prompt:InputHoldEnd()
        end)
    end
end

local function tpToPart(part, yOffset)
    local _, _, hrp = getChar()
    if hrp and part and part:IsA("BasePart") then
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.CFrame = part.CFrame + Vector3.new(0, yOffset or 4, 0)
    end
end

local function tpToBuilding(name)
    local st = workspace:FindFirstChild("Storage")
    local mp = st and st:FindFirstChild("Map")
    local bld = mp and mp:FindFirstChild("Buildings")
    local target = bld and bld:FindFirstChild(name)
    if not target then return end
    local bestPart = target:IsA("Model") and target.PrimaryPart or nil
    if not bestPart then
        for _, d in ipairs(target:GetDescendants()) do
            if d:IsA("BasePart") and d.Name ~= "Barrier" and not string.find(string.lower(d.Name), "barrier") then
                bestPart = d
                break
            end
        end
    end
    if not bestPart then
        bestPart = target:FindFirstChildWhichIsA("BasePart", true)
    end
    if bestPart then
        local _, _, hrp = getChar()
        if hrp then
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.CFrame = CFrame.new(bestPart.Position + Vector3.new(0, 5, 0))
        end
    end
end

local function evadeAwayFrom(monsterPos)
    local char, _, hrp = getChar()
    if not char or not hrp then return end
    local myPos = hrp.Position
    local delta = Vector3.new(myPos.X - monsterPos.X, 0, myPos.Z - monsterPos.Z)
    local away = (delta.Magnitude > 0.1) and delta.Unit or Vector3.new(1, 0, 0)

    local rcParams = RaycastParams.new()
    rcParams.FilterType = Enum.RaycastFilterType.Exclude
    local excl = { char }
    local ents = workspace:FindFirstChild("Entities")
    if ents then table.insert(excl, ents) end
    rcParams.FilterDescendantsInstances = excl

    local rad = cfg.NoRadiation and workspace:FindFirstChild("Radation AREA") or nil
    for _, dir in ipairs({ away, -away, Vector3.new(-away.Z, 0, away.X), Vector3.new(away.Z, 0, -away.X) }) do
        local candXZ = myPos + dir * 105
        local hit = workspace:Raycast(Vector3.new(candXZ.X, myPos.Y + 80, candXZ.Z), Vector3.new(0, -260, 0), rcParams)
        if hit and hit.Instance then
            local inRad = false
            if rad and rad:IsA("BasePart") then
                local half = rad.Size * 0.5
                local rel = rad.CFrame:PointToObjectSpace(hit.Position)
                inRad = math.abs(rel.X) <= (half.X + 3) and math.abs(rel.Y) <= (half.Y + 3) and math.abs(rel.Z) <= (half.Z + 3)
            end
            if not inRad then
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.CFrame = CFrame.new(hit.Position + Vector3.new(0, 4, 0))
                return
            end
        end
    end
    local sp = workspace:FindFirstChild("spawnPos")
    if sp and sp:IsA("BasePart") then
        tpToPart(sp, 4)
    end
end

local function tpToNearestInFolder(folderName, yOffset)
    local st = workspace:FindFirstChild("Storage")
    local folder = st and st:FindFirstChild(folderName)
    if not folder then return end
    local _, _, hrp = getChar()
    local myPos = hrp and hrp.Position or nil
    local best, bestDist = nil, math.huge
    for _, c in ipairs(folder:GetChildren()) do
        local p = c:IsA("BasePart") and c or c:FindFirstChildWhichIsA("BasePart", true)
        if p then
            local d = myPos and (p.Position - myPos).Magnitude or 0
            if d < bestDist then
                bestDist = d
                best = p
            end
        end
    end
    if best then tpToPart(best, yOffset or 4) end
end

local shopForceOpen = false
local mythicShopForceOpen = false
if ShopMod and type(ShopMod.visible) == "function" then
    if not getgenv()._Wraith_OrigShopVisible then
        getgenv()._Wraith_OrigShopVisible = ShopMod.visible
    end
    local origShopVisible = getgenv()._Wraith_OrigShopVisible
    ShopMod.visible = function(show, ...)
        if alive and shopForceOpen and show == false then
            return
        end
        return origShopVisible(show, ...)
    end
end
if MythicShopMod and type(MythicShopMod.visible) == "function" then
    if not getgenv()._Wraith_OrigMythicVisible then
        getgenv()._Wraith_OrigMythicVisible = MythicShopMod.visible
    end
    local origMythicVisible = getgenv()._Wraith_OrigMythicVisible
    MythicShopMod.visible = function(show, ...)
        if alive and mythicShopForceOpen and show == false then
            return
        end
        return origMythicVisible(show, ...)
    end
end

local function setRadiationBarrier(enable)
    local rad = workspace:FindFirstChild("Radation AREA")
    if rad and rad:IsA("BasePart") then
        rad.CanCollide = enable
        rad.CanTouch = not enable
    end
end

local function getRadiationAreaInfo(pos)
    local rad = workspace:FindFirstChild("Radation AREA")
    if not rad or not rad:IsA("BasePart") or not pos then return false, nil, nil end
    local half = rad.Size * 0.5
    local pad = 2.5
    local rel = rad.CFrame:PointToObjectSpace(pos)
    local inside = math.abs(rel.X) <= (half.X + pad) and math.abs(rel.Y) <= (half.Y + pad) and math.abs(rel.Z) <= (half.Z + pad)
    return inside, rad, rel, half, pad
end

local function enforceRadiationBarrier(hrp)
    if not cfg.NoRadiation or not hrp then return end
    local inside, rad, rel, half, pad = getRadiationAreaInfo(hrp.Position)
    if not inside then return end
    local dx = (half.X + pad + 2) - math.abs(rel.X)
    local dz = (half.Z + pad + 2) - math.abs(rel.Z)
    local outLocal
    if dx <= dz then
        outLocal = Vector3.new((rel.X >= 0 and 1 or -1) * (half.X + pad + 2.5), rel.Y, rel.Z)
    else
        outLocal = Vector3.new(rel.X, rel.Y, (rel.Z >= 0 and 1 or -1) * (half.Z + pad + 2.5))
    end
    local worldPos = rad.CFrame:PointToWorldSpace(outLocal)
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.CFrame = CFrame.new(worldPos) * (hrp.CFrame - hrp.CFrame.Position)
end

local function getScrapsFolder()
    local st = workspace:FindFirstChild("Storage")
    local mp = st and st:FindFirstChild("Map")
    return mp and mp:FindFirstChild("Scraps")
end

antiDebuff.WEATHER_ORB_LIST = {
    "Orb of Wind",
    "Orb of Rain",
    "Orb of Thunder",
    "Orb of Shadow",
    "Orb of Dreams",
    "Orb of the Sun",
    "Orb of Aurora",
    "Orb of the Sea",
}
antiDebuff.SCRAP_FILTER_LIST = {
    "Rusty Scrap",
    "Wet Scrap",
    "Metal Scrap",
    "Golden Scrap",
    "Diamond Scrap",
    "Depressed Scrap",
    "Emerald Scrap",
    "Windy Scrap",
    "Lightning Scrap",
    "Godly Scrap",
    "Cursed Scrap",
    "Other / Weather Scraps",
}
local orbCache = {}

do
    local function getOrbTargetRoot(inst)
        if not inst or not inst.Parent then return nil end
        if not inst:IsDescendantOf(workspace) then return nil end
        if not (inst:IsA("Model") or inst:IsA("BasePart") or inst:IsA("Tool")) then return nil end

        local p = inst.Parent
        if p and (p:IsA("Model") or p:IsA("Tool")) and (string.find(string.lower(p.Name), "orb") or p:GetAttribute("id") == "weather_orb") then
            inst = p
        end

        if not string.find(string.lower(inst.Name), "orb") and inst:GetAttribute("id") ~= "weather_orb" then return nil end
        if CollectionService:HasTag(inst, "clientORB") or CollectionService:HasTag(inst, "VoidOrb") then return nil end

        local wm = workspace:FindFirstChild("weather_machine")
        if wm and (inst == wm or inst:IsDescendantOf(wm)) then return nil end
        local vfx = workspace:FindFirstChild("VFX")
        if vfx and (inst == vfx or inst:IsDescendantOf(vfx)) then return nil end
        local ents = workspace:FindFirstChild("Entities")
        if ents and (inst == ents or inst:IsDescendantOf(ents)) then return nil end

        local anc = inst
        while anc and anc ~= workspace do
            if Players:GetPlayerFromCharacter(anc) then return nil end
            anc = anc.Parent
        end

        if inst:IsA("Model") and not inst.PrimaryPart and not inst:FindFirstChildWhichIsA("BasePart", true) then
            return nil
        end
        return inst
    end

    local function isOrbItem(item)
        if not item or not item.Parent then return false end
        return getOrbTargetRoot(item) == item
    end

    local function isGiftItem(item)
        if not item or isOrbItem(item) then return false end
        return CollectionService:HasTag(item, "LootObject") or string.find(string.lower(item.Name), "gift") ~= nil
    end

    local function isScrapItem(item)
        if not item or isOrbItem(item) or isGiftItem(item) then return false end
        if CollectionService:HasTag(item, "Scrap") then return true end
        local folder = getScrapsFolder()
        return folder ~= nil and item.Parent == folder and item:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil
    end

    local function classifyScrapFilterName(item)
        if not item then return nil end
        local nl = string.lower(tostring(item.Name or ""))
        local attrId = string.lower(tostring(item:GetAttribute("id") or ""))
        local attrType = string.lower(tostring(item:GetAttribute("Type") or item:GetAttribute("type") or ""))
        local hay = nl .. " " .. attrId .. " " .. attrType
        if string.find(hay, "fake", 1, true) then
            return nil
        elseif string.find(hay, "rusty", 1, true) then
            return "Rusty Scrap"
        elseif string.find(hay, "wet", 1, true) then
            return "Wet Scrap"
        elseif string.find(hay, "metal", 1, true) then
            return "Metal Scrap"
        elseif string.find(hay, "gold", 1, true) then
            return "Golden Scrap"
        elseif string.find(hay, "diamond", 1, true) then
            return "Diamond Scrap"
        elseif string.find(hay, "depress", 1, true) or string.find(hay, "somber", 1, true) then
            return "Depressed Scrap"
        elseif string.find(hay, "emerald", 1, true) then
            return "Emerald Scrap"
        elseif string.find(hay, "wind", 1, true) then
            return "Windy Scrap"
        elseif string.find(hay, "lightn", 1, true) or string.find(hay, "lighting", 1, true) or string.find(hay, "thunder", 1, true) then
            return "Lightning Scrap"
        elseif string.find(hay, "god", 1, true) then
            return "Godly Scrap"
        elseif string.find(hay, "curs", 1, true) then
            return "Cursed Scrap"
        end
        return "Other / Weather Scraps"
    end

    local function isScrapAllowedByFilter(item)
        if not isScrapItem(item) then return false end
        local cat = classifyScrapFilterName(item)
        if not cat then return false end
        local sel = type(cfg.AutoScrapTypes) == "table" and cfg.AutoScrapTypes or nil
        if not sel then return true end
        return sel[cat] == true
    end

    antiDebuff.getOrbTargetRoot = getOrbTargetRoot
    antiDebuff.isOrbItem = isOrbItem
    antiDebuff.isGiftItem = isGiftItem
    antiDebuff.isScrapItem = isScrapItem
    antiDebuff.classifyScrapFilterName = classifyScrapFilterName
    antiDebuff.isScrapAllowedByFilter = isScrapAllowedByFilter
end

local function getAllScrapAndLootItems()
    local list = {}
    local seen = {}
    local function getItemScore(inst)
        local nl = string.lower(inst.Name)
        local tier = tonumber(inst:GetAttribute("Tier"))
        if CollectionService:HasTag(inst, "LootObject") or string.find(nl, "gift") then
            if tier == 4 or string.find(nl, "exotic") then return 100000 end
            if tier == 3 or string.find(nl, "rare") then return 50000 end
            if tier == 2 or string.find(nl, "uncommon") then return 20000 end
            return 10000
        end
        return tonumber(inst:GetAttribute("bonus")) or 0
    end
    local function add(inst)
        if inst and inst.Parent and not seen[inst] and not antiDebuff.isOrbItem(inst) then
            if cfg.SkipLowScraps then
                local nl = string.lower(inst.Name)
                local isLoot = CollectionService:HasTag(inst, "LootObject") or string.find(nl, "gift") ~= nil
                local bonus = tonumber(inst:GetAttribute("bonus")) or 0
                local minP = tonumber(cfg.SkipScrapsMinPoints) or 25
                if not isLoot and bonus < minP then
                    return
                end
            end
            seen[inst] = true
            table.insert(list, inst)
        end
    end
    for _, s in ipairs(CollectionService:GetTagged("Scrap")) do add(s) end
    for _, l in ipairs(CollectionService:GetTagged("LootObject")) do add(l) end
    local folder = getScrapsFolder()
    if folder then
        for _, c in ipairs(folder:GetChildren()) do add(c) end
    end
    table.sort(list, function(a, b)
        if cfg.SmartLootPriority then
            return getItemScore(a) > getItemScore(b)
        end
        local ba = tonumber(a:GetAttribute("bonus")) or (CollectionService:HasTag(a, "LootObject") and 5000 or 0)
        local bb = tonumber(b:GetAttribute("bonus")) or (CollectionService:HasTag(b, "LootObject") and 5000 or 0)
        return ba > bb
    end)
    return list
end

antiDebuff.getFilteredItemsByKind = function(kind)
    local out = {}
    if kind == "orb" then
        local seen = {}
        local function addOrb(inst)
            local root = antiDebuff.getOrbTargetRoot(inst)
            if root and root.Parent and not seen[root] then
                seen[root] = true
                table.insert(out, root)
            end
        end
        for orb, _ in pairs(orbCache) do addOrb(orb) end
        local folder = getScrapsFolder()
        if folder then
            for _, c in ipairs(folder:GetChildren()) do
                if antiDebuff.isOrbItem(c) then addOrb(c) end
            end
        end
        table.sort(out, function(a, b)
            local ca = tonumber(a:GetAttribute("chance")) or 1
            local cb = tonumber(b:GetAttribute("chance")) or 1
            return ca < cb
        end)
        return out
    end
    for _, item in ipairs(getAllScrapAndLootItems()) do
        if kind == "scrap" and antiDebuff.isScrapAllowedByFilter(item) then
            table.insert(out, item)
        end
    end
    return out
end

local function lootObjectRemote(obj)
    if not RemoteMessenger or not obj or not obj.Parent then return end
    lastLootObjTarget = obj
    pcall(function()
        RemoteMessenger.SendServer("getLoot", obj)
        RemoteMessenger.SendServer("scavenge", obj, true)
        RemoteMessenger.SendServer("collectLOOTING", obj, "TakeValuables")
        RemoteMessenger.SendServer("scavenge", obj, false)
    end)
end

local function lootNearbyObjects()
    if not RemoteMessenger then return end
    local _, _, hrp = getChar()
    if not hrp then return end
    local candidates = {}
    for _, obj in ipairs(CollectionService:GetTagged("LootObject")) do
        table.insert(candidates, obj)
    end
    local folder = getScrapsFolder()
    if folder then
        for _, c in ipairs(folder:GetChildren()) do
            if c:FindFirstChildWhichIsA("ProximityPrompt", true) or CollectionService:HasTag(c, "LootObject") then
                table.insert(candidates, c)
            end
        end
    end
    local pg = lp:FindFirstChild("PlayerGui")
    local lootGui = pg and pg:FindFirstChild("Loot")
    local loVal = lootGui and lootGui:FindFirstChild("main") and lootGui.main:FindFirstChild("Frame") and lootGui.main.Frame:FindFirstChild("LootObject")
    if loVal and loVal.Value then
        table.insert(candidates, loVal.Value)
    end

    local seen = {}
    local myPos = hrp.Position
    for _, obj in ipairs(candidates) do
        if obj and obj.Parent and not seen[obj] then
            seen[obj] = true
            local p = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
            local pr = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
            if not p or (p.Position - myPos).Magnitude <= 35 then
                if pr and pr.Enabled then firePrompt(pr) end
                lootObjectRemote(obj)
            end
        end
    end
end

local function collectScrapOrGift(item, isManual, expectedKind)
    if not item or not item.Parent then return false end
    local char, _, hrp = getChar()
    if not char or not hrp then return false end

    if expectedKind == "scrap" and not antiDebuff.isScrapAllowedByFilter(item) then
        return false
    end

    local activeOk = isManual
        or (expectedKind == "orb" and cfg.AutoOrb)
        or (expectedKind == "scrap" and cfg.AutoScraps)
        or (expectedKind == nil and (cfg.AutoScraps or cfg.AutoOrb))
    if not activeOk then return false end

    for _, p in ipairs(char:GetChildren()) do
        if p:IsA("BasePart") and not p.CanTouch then
            p.CanTouch = true
        end
    end

    local tt = item:FindFirstChildWhichIsA("TouchTransmitter", true)
    local pr = item:FindFirstChildWhichIsA("ProximityPrompt", true)
    local touchPart = (tt and tt.Parent and tt.Parent:IsA("BasePart") and tt.Parent)
        or item:FindFirstChild("Main")
        or item:FindFirstChild("Handle")
        or (item:IsA("BasePart") and item)
        or item:FindFirstChildWhichIsA("BasePart", true)

    if cfg.NoRadiation and touchPart and getRadiationAreaInfo(touchPart.Position) then
        return false
    end

    if tt and touchPart then
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.CFrame = touchPart.CFrame + Vector3.new(0, 1.5, 0)
        task.wait(0.08)
        if not alive then return false end
        if firetouchinterest then
            local ftiBox = HttpService:JSONDecode("{}")
            ftiBox[1] = firetouchinterest
            pcall(ftiBox[1], hrp, touchPart, 0)
            task.wait(0.03)
            pcall(ftiBox[1], hrp, touchPart, 1)
        end
        task.wait(antiDebuff.isOrbItem(item) and 0.14 or 0.08)
        return true
    end

    if pr and pr.Enabled and touchPart then
        if (touchPart.Position - hrp.Position).Magnitude > 14 then
            tpToPart(touchPart, 3)
            task.wait(0.1)
            if not alive then return false end
        end
        firePrompt(pr)
        lootObjectRemote(item)
        task.wait(0.06)
        return true
    elseif CollectionService:HasTag(item, "LootObject") then
        lootObjectRemote(item)
        task.wait(0.06)
        return true
    end
    return false
end

local isFarmingScraps = false
local function farmAllScrapsOnce(isManual)
    if antiDebuff.farmItemsByKind then
        antiDebuff.farmItemsByKind("scrap", isManual)
    end
end

do
    local nextPutOrbTry = 0
    local blockedWeatherKey = nil

    local WEATHER_CANON = {
        [""] = "",
        ["none"] = "",
        ["clear"] = "",
        ["sunny"] = "",
        ["reset"] = "",
        ["normal"] = "",
        ["wind"] = "windy",
        ["windy"] = "windy",
        ["rain"] = "rain",
        ["rainy"] = "rain",
        ["lightning storm"] = "lightning storm",
        ["thunderstorm"] = "lightning storm",
        ["thunder"] = "lightning storm",
        ["storm"] = "lightning storm",
        ["fog"] = "fog",
        ["foggy"] = "fog",
        ["eclipse"] = "eclipse",
        ["shadow"] = "eclipse",
        ["dreamy"] = "dreamy",
        ["dreams"] = "dreamy",
        ["sun shower"] = "sun shower",
        ["sunshower"] = "sun shower",
        ["aurora borealis"] = "aurora borealis",
        ["aurora"] = "aurora borealis",
        ["monsoon"] = "monsoon",
    }

    local WEATHER_LUCK_PCT = {
        [""] = 0,
        ["windy"] = 0,
        ["rain"] = 10,
        ["lightning storm"] = 25,
        ["fog"] = 50,
        ["eclipse"] = 100,
        ["dreamy"] = 250,
        ["sun shower"] = 300,
        ["aurora borealis"] = 1000,
        ["monsoon"] = 1200,
    }

    local ORB_WEATHER_INFO = {
        ["orb of wind"] = { key = "windy", name = "Windy", luck = 0 },
        ["orb of rain"] = { key = "rain", name = "Rain", luck = 10 },
        ["orb of thunder"] = { key = "lightning storm", name = "Lightning Storm", luck = 25 },
        ["orb of shadow"] = { key = "eclipse", name = "Eclipse", luck = 100 },
        ["orb of dreams"] = { key = "dreamy", name = "Dreamy", luck = 250 },
        ["orb of the sun"] = { key = "sun shower", name = "Sun Shower", luck = 300 },
        ["orb of aurora"] = { key = "aurora borealis", name = "Aurora Borealis", luck = 1000 },
        ["orb of the sea"] = { key = "monsoon", name = "Monsoon", luck = 1200 },
    }

    local function normalizeWeatherKey(raw)
        local s = string.lower((tostring(raw or ""):gsub("^%s+", ""):gsub("%s+$", "")))
        return WEATHER_CANON[s] or s
    end

    local function getCurrentWeatherInfo()
        local raw = tostring(workspace:GetAttribute("Weather") or "")
        local key = normalizeWeatherKey(raw)
        local luck = WEATHER_LUCK_PCT[key]
        if luck == nil then
            if key == "" then
                luck = 0
            else
                local sv = tonumber(workspace:GetAttribute("serverLuck")) or 1
                luck = math.max(50, math.floor((sv - 1) * 100 + 0.5))
            end
        end
        return key, luck, (raw ~= "" and raw or "Sunny")
    end

    local function readWeatherMachineStatus(wm)
        local text = ""
        if wm then
            local scr = wm:FindFirstChild("Screen")
            local inner = scr and scr:FindFirstChild("screen")
            local lbl = inner and inner:FindFirstChild("text")
            if lbl and lbl:IsA("TextLabel") then
                text = tostring(lbl.Text or "")
            else
                local anyLbl = wm:FindFirstChildWhichIsA("TextLabel", true)
                if anyLbl then
                    text = tostring(anyLbl.Text or "")
                end
            end
        end
        local low = string.lower(text)
        local cantOverride = string.find(low, "cant override", 1, true) ~= nil
            or string.find(low, "cannot override", 1, true) ~= nil
        local onCooldown = string.find(low, "cooldown", 1, true) ~= nil
            or string.find(low, "remaining", 1, true) ~= nil
        return text, cantOverride, onCooldown
    end

    local function canUseOrbForWeather(orbName)
        local info = ORB_WEATHER_INFO[string.lower(tostring(orbName or ""))]
        local curKey, curLuck, rawLabel = getCurrentWeatherInfo()
        if curLuck >= 50 then
            return false, string.format("Waiting: %s (+%d%% luck) cannot be overridden", rawLabel, curLuck)
        end
        if blockedWeatherKey and blockedWeatherKey == curKey then
            return false, string.format("Waiting for %s to finish", rawLabel)
        end
        if not info then
            return true, nil
        end
        if curKey == info.key then
            return false, string.format("Already %s", info.name)
        end
        if info.luck == 0 then
            if curLuck == 0 and curKey == "" then
                return true, nil
            end
            return false, string.format("Waiting: %s active (%d%% luck)", rawLabel, curLuck)
        end
        if info.luck <= curLuck then
            return false, string.format("Waiting: %s (+%d%%) >= %s (+%d%%)", rawLabel, curLuck, info.name, info.luck)
        end
        return true, nil
    end

    table.insert(conns, workspace:GetAttributeChangedSignal("Weather"):Connect(function()
        blockedWeatherKey = nil
        nextPutOrbTry = 0
    end))

    local function restoreFarmCFrame(savedCF)
        if savedCF then
            local _, _, newHrp = getChar()
            if newHrp then
                newHrp.AssemblyLinearVelocity = Vector3.zero
                newHrp.CFrame = savedCF
            end
        end
    end

    local function farmItemsByKind(kind, isManual)
        if isFarmingScraps then return end
        isFarmingScraps = true
        local _, _, hrp = getChar()
        local savedCF = hrp and hrp.CFrame
        for _, item in ipairs(antiDebuff.getFilteredItemsByKind(kind)) do
            if not alive then break end
            if not isManual then
                local keepGoing = (kind == "scrap" and cfg.AutoScraps)
                    or (kind == "orb" and cfg.AutoOrb)
                if not keepGoing then break end
            end
            if item and item.Parent then
                collectScrapOrGift(item, isManual, kind)
            end
        end
        restoreFarmCFrame(savedCF)
        isFarmingScraps = false
    end
    antiDebuff.farmItemsByKind = farmItemsByKind

    local function findSelectedWeatherOrb(char, checkWeather)
        local bp = lp:FindFirstChild("Backpack")
        local sel = type(cfg.AutoPutOrbTypes) == "table" and cfg.AutoPutOrbTypes or {}
        local selLower = {}
        for k, on in pairs(sel) do
            if on then
                selLower[string.lower(tostring(k))] = true
            end
        end
        local function findInContainerByLower(container, targetLower)
            if not container then return nil end
            for _, t in ipairs(container:GetChildren()) do
                if t:IsA("Tool") and string.lower(t.Name) == targetLower then
                    return t
                end
            end
            return nil
        end
        for _, orbName in ipairs(antiDebuff.WEATHER_ORB_LIST) do
            local orbLow = string.lower(orbName)
            if sel[orbName] or selLower[orbLow] then
                if not checkWeather or canUseOrbForWeather(orbName) then
                    local eq = findInContainerByLower(char, orbLow)
                    if eq then return eq end
                    local inBp = findInContainerByLower(bp, orbLow)
                    if inBp then return inBp end
                end
            end
        end
        for _, container in ipairs({ char, bp }) do
            if container then
                for _, t in ipairs(container:GetChildren()) do
                    if t:IsA("Tool") and (sel[t.Name] or selLower[string.lower(t.Name)]) then
                        if not checkWeather or canUseOrbForWeather(t.Name) then
                            return t
                        end
                    end
                end
            end
        end
        return nil
    end

    local function putSelectedOrbInternal(isManual, skipLock)
        if not alive then return false end
        if not skipLock and isFarmingScraps then return false end
        local char, hum, hrp = getChar()
        if not (char and hum and hum.Health > 0 and hrp) then return false end
        local sel = type(cfg.AutoPutOrbTypes) == "table" and cfg.AutoPutOrbTypes or {}
        if isManual and next(sel) == nil then
            if LibraryRef then LibraryRef:Notify("Select at least 1 orb in Put Orb Filter!", 3) end
            return false
        end
        local orbTool = findSelectedWeatherOrb(char, true)
        if not orbTool then
            local fallbackTool = findSelectedWeatherOrb(char, false)
            if fallbackTool then
                local _, reason = canUseOrbForWeather(fallbackTool.Name)
                if not isManual then
                    nextPutOrbTry = os.clock() + 3.0
                elseif LibraryRef then
                    LibraryRef:Notify(reason or "Waiting for better weather timing.", 3)
                end
            elseif isManual and LibraryRef then
                LibraryRef:Notify("No selected weather orb found in Backpack!", 3)
            end
            return false
        end
        local wm = workspace:FindFirstChild("weather_machine")
        local _, cantOverride, onCooldown = readWeatherMachineStatus(wm)
        local curKey = getCurrentWeatherInfo()
        if cantOverride then
            blockedWeatherKey = curKey
            nextPutOrbTry = os.clock() + 3.0
            if isManual and LibraryRef then
                LibraryRef:Notify("Weather Machine cannot override current weather.", 3)
            end
            return false
        end
        local pr = wm and wm:FindFirstChildWhichIsA("ProximityPrompt", true)
        if not pr or not pr.Enabled or onCooldown then
            nextPutOrbTry = os.clock() + 3.0
            if isManual and LibraryRef then LibraryRef:Notify("Weather Machine is on cooldown or not ready.", 3) end
            return false
        end
        local prPart = pr.Parent and pr.Parent:IsA("BasePart") and pr.Parent or wm:FindFirstChildWhichIsA("BasePart", true)
        if not prPart then return false end

        local ownLock = not skipLock
        if ownLock then isFarmingScraps = true end
        local savedCF = hrp.CFrame
        local consumed = false
        pcall(function()
            tpToPart(prPart, 3.5)
            task.wait(0.1)
            if not alive or not hum or hum.Health <= 0 then return end
            if orbTool.Parent ~= char then
                hum:EquipTool(orbTool)
                local eqWait = os.clock() + 0.3
                while alive and orbTool.Parent ~= char and os.clock() < eqWait do
                    task.wait(0.03)
                end
            end
            if orbTool.Parent == char and pr.Enabled then
                firePrompt(pr)
                task.wait(0.25)
                local bp = lp:FindFirstChild("Backpack")
                consumed = (not orbTool.Parent) or (orbTool.Parent ~= char and orbTool.Parent ~= bp)
                if not consumed and hum then
                    pcall(function() hum:UnequipTools() end)
                end
            end
        end)
        restoreFarmCFrame(savedCF)
        if ownLock then isFarmingScraps = false end

        if consumed then
            blockedWeatherKey = nil
            nextPutOrbTry = os.clock() + 1.5
            if isManual and LibraryRef then
                LibraryRef:Notify("Inserted " .. orbTool.Name .. " into Weather Machine!", 3)
            end
        else
            local _, postCantOverride = readWeatherMachineStatus(wm)
            if postCantOverride then
                blockedWeatherKey = getCurrentWeatherInfo()
            end
            nextPutOrbTry = os.clock() + 3.0
            if isManual and LibraryRef then
                LibraryRef:Notify("Weather Machine did not accept orb (active/locked/cooldown).", 3)
            end
        end
        return consumed
    end

    antiDebuff.canUseOrbForWeather = canUseOrbForWeather
    antiDebuff.getWeatherMachineState = function()
        local curKey, curLuck, rawLabel = getCurrentWeatherInfo()
        local wm = workspace:FindFirstChild("weather_machine")
        local scrText, cantOv, onCd = readWeatherMachineStatus(wm)
        return {
            key = curKey,
            luck = curLuck,
            label = rawLabel,
            blockedKey = blockedWeatherKey,
            screenText = scrText,
            cantOverride = cantOv,
            onCooldown = onCd,
        }
    end
    antiDebuff.farmAllOrbsOnce = function(isManual)
        farmItemsByKind("orb", isManual)
    end
    antiDebuff.putSelectedOrbOnce = function(isManual)
        return putSelectedOrbInternal(isManual, false)
    end
    antiDebuff.runAutoFarmCycle = function()
        if isFarmingScraps or not alive then return end
        if not (cfg.AutoOrb or cfg.AutoScraps or (cfg.AutoPutOrb and os.clock() >= nextPutOrbTry)) then
            return
        end
        isFarmingScraps = true
        local _, _, hrp = getChar()
        local savedCF = hrp and hrp.CFrame
        local didTp = false

        pcall(function()
            if cfg.AutoOrb then
                for _, item in ipairs(antiDebuff.getFilteredItemsByKind("orb")) do
                    if not alive or not cfg.AutoOrb then break end
                    if item and item.Parent and collectScrapOrGift(item, false, "orb") then
                        didTp = true
                    end
                end
            end
            if cfg.AutoScraps then
                for _, item in ipairs(antiDebuff.getFilteredItemsByKind("scrap")) do
                    if not alive or not cfg.AutoScraps then break end
                    if item and item.Parent and collectScrapOrGift(item, false, "scrap") then
                        didTp = true
                    end
                end
            end
            if cfg.AutoPutOrb and alive and os.clock() >= nextPutOrbTry then
                if putSelectedOrbInternal(false, true) then
                    didTp = true
                end
            end
        end)

        if didTp then
            restoreFarmCFrame(savedCF)
        end
        isFarmingScraps = false
    end
end

for _, obj in ipairs(workspace:GetDescendants()) do
    if obj.Name == "C4_EventESP" or obj.Name == "C4_EventTag" then
        pcall(function() obj:Destroy() end)
    end
end

-- === FLY / NOCLIP / FREECAM / SPECTATE HELPERS ===
local function setFlyState(on)
    local _, hum, hrp = getChar()
    if hrp then
        local bv = hrp:FindFirstChild("C4_FlyBV")
        if on then
            if not bv then
                bv = Instance.new("BodyVelocity")
                bv.Name = "C4_FlyBV"
                bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
                bv.Velocity = Vector3.zero
                bv.Parent = hrp
            end
        elseif bv then
            bv:Destroy()
        end
    end
    if hum then
        hum.PlatformStand = on
    end
end

local function setNoclipState(on)
    local char = lp.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            if on then
                p.CanCollide = false
            elseif p.Name == "HumanoidRootPart" or p.Name == "Torso" or p.Name == "UpperTorso" or p.Name == "LowerTorso" then
                p.CanCollide = true
            end
        end
    end
end

local freecamCF = nil
local freecamPitch, freecamYaw = 0, 0
local lastFcMousePos = nil
local FREECAM_BIND_NAME = "C4_Freecam"

local function restoreCamera()
    local cam = workspace.CurrentCamera
    local _, hum, hrp = getChar()
    if hrp then hrp.Anchored = false end
    UserInputService.MouseBehavior = Enum.MouseBehavior.Default
    if cam then
        cam.CameraType = Enum.CameraType.Custom
        if hum then cam.CameraSubject = hum end
    end
end

local function setFreecamState(on)
    pcall(function() RunService:UnbindFromRenderStep(FREECAM_BIND_NAME) end)
    local cam = workspace.CurrentCamera
    local _, _, hrp = getChar()
    lastFcMousePos = nil
    if not on then
        freecamCF = nil
        restoreCamera()
        return
    end
    if hrp then hrp.Anchored = true end
    if cam then
        freecamCF = cam.CFrame
        local rx, ry, _ = cam.CFrame:ToEulerAnglesYXZ()
        freecamPitch = rx
        freecamYaw = ry
        cam.CameraType = Enum.CameraType.Scriptable
    end
    RunService:BindToRenderStep(FREECAM_BIND_NAME, Enum.RenderPriority.Camera.Value + 5, function(dt)
        if not alive or not cfg.Freecam then return end
        local c = workspace.CurrentCamera
        if not c or not freecamCF then return end
        c.CameraType = Enum.CameraType.Scriptable
        local rmb = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
        if rmb then
            UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
            local d = UserInputService:GetMouseDelta()
            if d.Magnitude > 0 then
                freecamYaw -= d.X * 0.0045
                freecamPitch = math.clamp(freecamPitch - d.Y * 0.0045, -1.48, 1.48)
            end
        elseif UserInputService.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition then
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
        end
        local rot = CFrame.fromEulerAnglesYXZ(freecamPitch, freecamYaw, 0)
        local move = Vector3.zero
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += rot.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= rot.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += rot.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= rot.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.E) or UserInputService:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.Q) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move -= Vector3.new(0, 1, 0) end
        local mult = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and 2.2 or 1
        local pos = freecamCF.Position
        if move.Magnitude > 0 then
            pos += move.Unit * cfg.FreecamSpeed * mult * dt
        end
        freecamCF = CFrame.new(pos) * rot
        c.CFrame = freecamCF
    end)
end

local function updateSpectateCamera()
    if cfg.Freecam then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    if cfg.SpectateBoss then
        local monsters = getMonsters()
        local w = monsters[1]
        if w and w.Hum then
            cam.CameraType = Enum.CameraType.Custom
            cam.CameraSubject = w.Hum
            return
        end
    elseif cfg.SpectatePlayer and cfg.SpectatePlayer ~= "None" then
        local targetPlr = Players:FindFirstChild(cfg.SpectatePlayer)
        local tHum = targetPlr and targetPlr.Character and targetPlr.Character:FindFirstChildOfClass("Humanoid")
        if tHum then
            cam.CameraType = Enum.CameraType.Custom
            cam.CameraSubject = tHum
            return
        end
    end
    local _, hum = getChar()
    if hum and cam.CameraSubject ~= hum then
        cam.CameraType = Enum.CameraType.Custom
        cam.CameraSubject = hum
    end
end

local function getPlayerNamesList()
    local list = { "None" }
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp then
            table.insert(list, p.Name)
        end
    end
    return list
end

local clearOrbESP = function() end

-- === OBSIDIAN UI (PUZISH HUB - REWORKED UI) ===
local uiRepo = "https://raw.githubusercontent.com/JustANoviceCoder/THE-WRAITH-Survival-hub/main/"
local fallbackRepo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library, ThemeManager, SaveManager
do
    local function fetchUiModule(path, fallbackUrl)
        local cachePath = "PuzishHub/" .. path
        local function tryLoadSource(src)
            if type(src) ~= "string" or #src < 200 then return nil end
            local chunk = loadstring(src)
            if type(chunk) ~= "function" then return nil end
            local okRun, mod = pcall(chunk)
            if okRun and type(mod) == "table" then
                return mod
            end
            return nil
        end

        local candidates = fallbackUrl and { uiRepo .. path, fallbackUrl } or { uiRepo .. path }
        for _, url in ipairs(candidates) do
            for attempt = 1, 2 do
                local ok, src = pcall(function()
                    return game:HttpGet(url)
                end)
                if ok then
                    local mod = tryLoadSource(src)
                    if mod then
                        if writefile and isfolder and makefolder then
                            pcall(function()
                                if not isfolder("PuzishHub") then makefolder("PuzishHub") end
                                if not isfolder("PuzishHub/ui") then makefolder("PuzishHub/ui") end
                                writefile(cachePath, src)
                            end)
                        end
                        return mod, src
                    end
                end
                task.wait(0.2)
            end
        end

        if isfile and readfile and isfile(cachePath) then
            local okRead, diskSrc = pcall(readfile, cachePath)
            if okRead then
                local mod = tryLoadSource(diskSrc)
                if mod then
                    return mod, diskSrc
                end
            end
        end
        return nil, nil
    end

    local _, moltoSrc = fetchUiModule("ui/Molto.lua", "https://molto.pages.dev/source.lua")
    if type(moltoSrc) == "string" and getgenv then
        getgenv()._REV_EMBEDDED_MOLTO = moltoSrc
    end

    Library = fetchUiModule("ui/Library.lua", fallbackRepo .. "Library.lua")
    ThemeManager = fetchUiModule("ui/ThemeManager.lua", fallbackRepo .. "addons/ThemeManager.lua")
    SaveManager = fetchUiModule("ui/SaveManager.lua", fallbackRepo .. "addons/SaveManager.lua")

    if Library and type(Library.SetIconModule) == "function" and type(moltoSrc) == "string" then
        pcall(function()
            local chunk = loadstring(moltoSrc)
            if type(chunk) ~= "function" then return end
            local chunkEnvBox = HttpService:JSONDecode("{}")
            chunkEnvBox[1] = setmetatable({ getcustomasset = false }, { __index = getgenv() })
            setfenv(chunk, chunkEnvBox[1])
            local molto = chunk()
            if type(molto) ~= "table" or type(molto.GetAsset) ~= "function" then return end
            local iconPacks = {
                lucide = "lucide",
                tabler = "tabler",
                heroicons = "heroicons",
                ph = "phosphor",
                fluent = "fluent",
                solar = "solar",
                ["material-symbols"] = "material",
            }
            Library:SetIconModule({
                Icons = molto.GetIcons and molto.GetIcons() or {},
                GetAsset = function(iconKey)
                    local prefix, iconName = string.match(iconKey, "^([%w%-]+):(.+)$")
                    iconName = iconName or iconKey
                    local packName = prefix and iconPacks[prefix] or nil
                    local okAsset, asset = pcall(molto.GetAsset, iconName, packName)
                    if okAsset and asset then
                        return {
                            IconName = asset.IconName,
                            Url = asset.Url,
                            ImageRectSize = asset.ImageRectSize,
                            ImageRectOffset = asset.ImageRectOffset,
                        }
                    end
                    return nil
                end,
            })
        end)
    end
end
if not Library or not ThemeManager or not SaveManager then
    warn("[c4] Obsidian UI failed to load")
    return
end

LibraryRef = Library
local Options = Library.Options

do
    if not Library._puzishOrigNotify then
        Library._puzishOrigNotify = Library.Notify
    end
    Library.Notify = function(self, arg, dur)
        if Library.Unloaded then return end
        local vol = (Options and Options.UIVolume and Options.UIVolume.Value) or 1
        if type(arg) ~= "table" then
            return Library._puzishOrigNotify(self, {
                Title = "Puzish Hub",
                Description = tostring(arg or ""),
                Time = tonumber(dur) or 4,
                SoundId = 106145041472451,
                Volume = vol,
            })
        end
        arg.Title = arg.Title or "Puzish Hub"
        arg.Description = arg.Description or tostring(arg.Content or "")
        arg.Time = arg.Time or arg.Duration or 4
        arg.SoundId = arg.SoundId or 106145041472451
        arg.Volume = arg.Volume or vol
        return Library._puzishOrigNotify(self, arg)
    end
end

local hubIconUrl = uiRepo .. "ui/hub_icon.png"
local hubIconResolved = "ph:ghost"
pcall(function()
    if Library.GetCustomIcon and Library:GetCustomIcon(hubIconUrl) then
        hubIconResolved = hubIconUrl
    end
end)

local Window = Library:CreateWindow({
    Title = "Puzish Hub",
    Footer = "v8.4 | Wraith: Survival",
    Icon = hubIconResolved,
    IconSize = UDim2.fromOffset(36, 36),
    CornerRadius = 8,
    Font = Enum.Font.GothamMedium,
    SidebarCompacted = false,
    EnableSidebarResize = true,
    TabButtonsStyle = {
        Gap = 4,
        Padding = 8,
        CornerRadius = 8,
        Indicator = true,
        IndicatorWidth = 4,
        IndicatorHeight = 20,
        Slide = true,
    },
    NotifySide = "TopRight",
    ShowCustomCursor = false,
    Resizable = true,
    Center = true,
    AutoShow = true,
    Animations = { ToggleWindow = true, TabSwitch = true, Groupbox = true, Dropdown = true, KeyPicker = true },
    TabSwipeFrom = "auto",
})

do
    if type(Window.SetFooterCycle) == "function" then
        pcall(function()
            Window:SetFooterCycle({
                "Puzish Hub | Wraith: Survival",
                "v8.4 | ESP Tab, Smart Put Orb & Scrap Filter",
                "THE WRAITH: SURVIVAL | Keyless",
            })
        end)
    end
    local SIDEBAR_FILE = "PuzishHub/wraith/sidebar.json"
    local expandedWidth = 160
    pcall(function()
        if isfile and readfile and isfile(SIDEBAR_FILE) then
            local data = HttpService:JSONDecode(readfile(SIDEBAR_FILE))
            if type(data) == "table" then
                if type(data.expanded) == "number" then expandedWidth = data.expanded end
                if Window.SetSidebarWidth then Window:SetSidebarWidth(expandedWidth) end
                if data.compact == true and Window.SetCompact then Window:SetCompact(true) end
            end
        end
    end)
    local lastSidebarJson = nil
    local function saveSidebarState()
        if not writefile then return end
        pcall(function()
            if not Window.GetSidebarWidth or not Window.IsSidebarCompacted then return end
            local w = Window:GetSidebarWidth()
            local c = Window:IsSidebarCompacted()
            if not c then expandedWidth = w end
            local json = HttpService:JSONEncode({ width = w, compact = c, expanded = expandedWidth })
            if json ~= lastSidebarJson then
                if isfolder and makefolder then
                    if not isfolder("PuzishHub") then makefolder("PuzishHub") end
                    if not isfolder("PuzishHub/wraith") then makefolder("PuzishHub/wraith") end
                end
                writefile(SIDEBAR_FILE, json)
                lastSidebarJson = json
            end
        end)
    end
    task.spawn(function()
        while alive and not Library.Unloaded do
            task.wait(0.75)
            saveSidebarState()
        end
    end)
    Library:OnUnload(saveSidebarState)
end

local Tabs = {
    Home     = Window:AddTab("Home", "ph:house", "Profile, executor & changelog"),
    Survival = Window:AddTab("Survival", "ph:shield-check", "Defense, alerts & teleports"),
    ESP      = Window:AddTab("ESP", "ph:eye", "Wraith, players, scraps, gifts & orbs ESP"),
    Combat   = Window:AddTab("Combat", "ph:sword", "Ranged, KillAura & evade"),
    Scraps   = Window:AddTab("Scraps & Move", "ph:package", "Scraps, shops & movement"),
    Misc     = Window:AddTab("Misc & UI", "ph:gear-six", "Visuals, effects, themes & config"),
}

-- HOME TAB
do
    pcall(function()
        if Tabs.Home.SetHeader then
            Tabs.Home:SetHeader({
                Icon = hubIconResolved,
                Title = "Puzish Hub",
                Subtitle = "THE WRAITH: SURVIVAL | v8.4",
                Name = lp.DisplayName or lp.Name,
                Greeting = true,
                Clock = true,
            })
        end
    end)

    pcall(function()
        if Tabs.Home.UpdateWarningBox then
            local changelog = table.concat({
                "<b>[v8.4] Dedicated ESP Tab, Smart Put Orb &amp; Scrap Filter</b>",
                '<font color="#017b40">[+]</font> Added dedicated ESP tab (ESP toggles &amp; colors left, Box/Tracers/RGB settings right)',
                '<font color="#017b40">[+]</font> Added Scrap Filter multi-select (all scraps including Wet/Windy/Lightning &amp; weather)',
                '<font color="#017b40">[+]</font> Added Orb of the Sun &amp; Orb of Aurora + smart luck/50%+ check in Auto Put Orb',
                '<font color="#017b40">[+]</font> Full ESP ColorPickers, Box ESP, Tracers, Rainbow RGB &amp; shared RGB Speed slider',
                '<font color="#0268ca">[*]</font> Improved Presence Beacon reliability &amp; separated Alerts/TP from Scraps',
                '<font color="#ca2b37">[-]</font> Removed Auto Gift &amp; Collect All Gifts',
            }, "\n")
            Tabs.Home:UpdateWarningBox({ Visible = true, IsNormal = true, LockSize = true, Title = "Changelog", Text = changelog })
            if Tabs.Home.Container then
                for _, desc in ipairs(Tabs.Home.Container:GetDescendants()) do
                    if desc:IsA("TextLabel") and desc.Text == changelog then
                        desc.RichText = true
                    end
                end
            end
        end
    end)

    local gbHomeInfo = Tabs.Home:AddLeftGroupbox("Info", "ph:info")
    local homeExecIcon = nil
    pcall(function()
        if gbHomeInfo.AddImage then
            homeExecIcon = gbHomeInfo:AddImage("HomeExecutorIcon", { Image = "cpu", Height = 72 })
        end
    end)

    local execName = "Unknown"
    local execVer = ""
    pcall(function()
        if type(identifyexecutor) == "function" then
            local n, v = identifyexecutor()
            if type(n) == "string" and n ~= "" then execName = n end
            if type(v) == "string" and v ~= "" then execVer = v end
        elseif type(getexecutorname) == "function" then
            local n = getexecutorname()
            if type(n) == "string" and n ~= "" then execName = n end
        end
    end)
    local execDisplay = execVer ~= "" and (execName .. " " .. execVer) or execName

    gbHomeInfo:AddLabel(string.format("Executor: <b>%s</b>", execDisplay), true)
    gbHomeInfo:AddLabel(string.format("Username: <b>%s</b> (@%s)", tostring(lp.DisplayName), tostring(lp.Name)), true)
    gbHomeInfo:AddLabel(string.format("UserId: <b>%s</b> | Exec: Public", tostring(lp.UserId)), true)
    pcall(function()
        if gbHomeInfo.AddImage then
            gbHomeInfo:AddImage("HomeUserAvatar", {
                Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(lp.UserId) .. "&w=150&h=150",
                Height = 74,
            })
        end
    end)
    gbHomeInfo:AddDivider()
    local homeSessionLbl = gbHomeInfo:AddLabel("Session: 00:00:00", true)
    gbHomeInfo:AddLabel("Job: " .. tostring(game.JobId):sub(1, 12) .. "...", true)
    gbHomeInfo:AddButton({
        Text = "Rejoin Server",
        Tooltip = "Rejoin your current server",
        Func = function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp)
        end,
    }):AddButton({
        Text = "Copy Job ID",
        Tooltip = "Copy current JobId to clipboard",
        Func = function()
            if setclipboard then
                setclipboard(tostring(game.JobId))
                Library:Notify("Job ID copied to clipboard", 3)
            end
        end,
    })
    gbHomeInfo:AddButton({
        Text = "Copy Loadstring",
        Tooltip = "Copy Public Hub loadstring to clipboard",
        Func = function()
            if setclipboard then
                setclipboard('loadstring(game:HttpGet("https://raw.githubusercontent.com/JustANoviceCoder/THE-WRAITH-Survival-hub/main/Wraith_Hub.luau"))()')
                Library:Notify("Loadstring copied!", 3)
            end
        end,
    })

    if homeExecIcon and execName ~= "Unknown" then
        task.spawn(function()
            local lowerExec = string.lower(execName)
            local iconUrl = nil
            local iconCacheFile = "PuzishHub/executor-icon.json"
            pcall(function()
                if isfile and readfile and isfile(iconCacheFile) then
                    local cached = HttpService:JSONDecode(readfile(iconCacheFile))
                    if type(cached) == "table" and cached.name == lowerExec and type(cached.url) == "string" then
                        iconUrl = cached.url
                    end
                end
            end)
            if not iconUrl then
                pcall(function()
                    local raw = game:HttpGet("https://voxlis.net/api/directory/roblox")
                    local decoded = HttpService:JSONDecode(raw)
                    if type(decoded) == "table" and type(decoded.cards) == "table" then
                        for _, card in ipairs(decoded.cards) do
                            local titleLow = string.lower(tostring(card.title or ""))
                            local slugLow = string.lower(tostring(card.slug or ""))
                            if titleLow == lowerExec or slugLow == lowerExec or string.sub(lowerExec, 1, #titleLow + 1) == (titleLow .. " ") then
                                local servers = card.discordServers
                                local urls = card.discordUrls
                                if type(servers) == "table" then
                                    local first = (type(urls) == "table" and urls[1] and servers[urls[1]]) or select(2, next(servers))
                                    if first and type(first.icon) == "string" and first.icon ~= "" then
                                        iconUrl = first.icon
                                        if writefile and isfolder and makefolder then
                                            pcall(function()
                                                if not isfolder("PuzishHub") then makefolder("PuzishHub") end
                                                writefile(iconCacheFile, HttpService:JSONEncode({ name = lowerExec, url = iconUrl }))
                                            end)
                                        end
                                        break
                                    end
                                end
                            end
                        end
                    end
                end)
            end
            if iconUrl and type(iconUrl) == "string" then
                pcall(function() homeExecIcon:SetImage(iconUrl) end)
            end
        end)
    end

    local gbHomeStatus = Tabs.Home:AddRightGroupbox("Server & Session", "ph:activity")
    gbHomeStatus:AddLabel("Edition: <b>Public (750 Hits/s)</b>\nAdonis Bypass: <b>" .. tostring(getgenv()._Wraith_AdonisPatched or 0) .. " patched</b>", true)
    local homeLiveLbl = gbHomeStatus:AddLabel("Players: ... | Ping: ... ms\nMode: ... | Phase: ...\nWeather: ... | Luck: 0%\nPity: GSR=? | PSR=? | SR=?", true)
    local homeBindsLbl = gbHomeStatus:AddLabel("Keybinds: loading...", true)
    gbHomeStatus:AddButton({
        Text = "Reset Session",
        Tooltip = "Reset session nights/scraps/specials timer",
        Func = function()
            sessionStats.startTime = os.clock()
            sessionStats.nights = 0
            sessionStats.scraps = 0
            sessionStats.specials = 0
            sessionStats.lastSpecial = "None"
            Library:Notify("Session counters reset", 2)
        end,
    })

    antiDebuff.updateHomeBinds = function()
        pcall(function()
            local function bindStr(idx)
                local opt = Options and Options[idx]
                local val = opt and tostring(opt.Value or "None") or "None"
                return (val ~= "" and val) or "None"
            end
            homeBindsLbl:SetText(string.format(
                "Keybinds:\n• KillAura: <b>%s</b>\n• Auto Assist: <b>%s</b>\n• Auto Kill Wraith: <b>%s</b>\n• Panic Mode: <b>%s</b>",
                bindStr("MeleeAuraKeybind"),
                bindStr("AutoAssistKeybind"),
                bindStr("AutoKillWraithKeybind"),
                bindStr("PanicKeybind")
            ))
        end)
    end

    antiDebuff.updateHomeStats = function(s, curPingMs)
        pcall(function()
            if not s then return end
            homeLiveLbl:SetText(string.format(
                "Players: <b>%d/%d</b> | Ping: <b>%d ms</b>\nMode: <b>%s</b> | Phase: <b>%s (%ds)</b>\nWeather: <b>%s</b> | Luck: <b>%d%%</b>\nPity: GSR=<b>%s</b>/75 | PSR=<b>%s</b>/50 | SR=<b>%s</b>/20\nScraps: <b>%d</b> | Specials: <b>%d</b> (%s)",
                s.plrCount, s.maxPlrs, math.floor(tonumber(curPingMs) or 0),
                s.mode, s.phase, s.curTime, s.weather, s.totalLuckPct,
                tostring(pityCounts.GSR or "?"), tostring(pityCounts.PSR or "?"), tostring(pityCounts.SR or "?"),
                sessionStats.scraps, sessionStats.specials, tostring(sessionStats.lastSpecial)
            ))
        end)
    end

    task.spawn(function()
        while alive and not Library.Unloaded do
            local elapsed = math.max(0, math.floor(os.clock() - sessionStats.startTime))
            pcall(function()
                homeSessionLbl:SetText(string.format("Session: <b>%02d:%02d:%02d</b>", math.floor(elapsed / 3600), math.floor((elapsed % 3600) / 60), elapsed % 60))
            end)
            task.wait(1)
        end
    end)
end

-- SURVIVAL TAB
do
local gbDef = Tabs.Survival:AddLeftGroupbox("Defense", "ph:shield")
gbDef:AddToggle("InfStamina", { Text = "Inf Stamina", Tooltip = "Unlimited sprint stamina", Default = cfg.InfStamina, Callback = function(v) cfg.InfStamina = v; if StaminaMod then StaminaMod.isInfinite = v end end })
gbDef:AddToggle("InfBatteries", { Text = "Inf NV Batteries", Tooltip = "Keeps Night Vision battery at 100%", Default = cfg.InfBatteries, Callback = function(v) cfg.InfBatteries = v; if v then refillActiveGogglesInGC() end end })
gbDef:AddToggle("NVUpgrade", { Text = "NV Upgrade (1000m)", Tooltip = "Blackout immunity & 1000m radar range", Default = cfg.NVUpgrade, Callback = function(v) cfg.NVUpgrade = v; if v then refillActiveGogglesInGC() end end })
gbDef:AddToggle("LanternDarkeyeUpgrade", { Text = "Lantern & Darkeye+", Tooltip = "Upgrades charge, light & immunity for Lantern and Darkeye", Default = cfg.LanternDarkeyeUpgrade, Callback = function(v) cfg.LanternDarkeyeUpgrade = v; if v then refillActiveGogglesInGC() end end })
gbDef:AddToggle("NoCooldowns", { Text = "No Cooldowns", Tooltip = "Removes client-side slot and ability cooldowns", Default = cfg.NoCooldowns, Callback = function(v) cfg.NoCooldowns = v; updateWeaponMods(); if v then refreshAbilityCache(); clearClientCooldowns() end end })
gbDef:AddToggle("AntiDebuff", { Text = "Anti-Debuffs", Tooltip = "Removes deafening, glitch, blizzard, flashbangs & False/True/Enraged Entity gaze damage", Default = cfg.AntiDebuff, Callback = function(v)
    cfg.AntiDebuff = v
    if v and antiDebuff.onEnable then
        antiDebuff.onEnable()
    end
end })
gbDef:AddToggle("AntiHealSlow", { Text = "Anti-Heal Slowdown", Tooltip = "Prevents walkspeed drop while healing", Default = cfg.AntiHealSlow, Callback = function(v) cfg.AntiHealSlow = v end })
gbDef:AddToggle("AntiCamLockUI", { Text = "Anti-CamLock & UI Hide", Tooltip = "Unlocks LockFirstPerson and prevents forced UI hiding", Default = cfg.AntiCamLockUI, Callback = function(v) cfg.AntiCamLockUI = v end })
gbDef:AddToggle("NoJumpCD", { Text = "No Jump CD", Tooltip = "Removes jump cooldown", Default = cfg.NoJumpCD, Callback = function(v) cfg.NoJumpCD = v end })
gbDef:AddToggle("NoRadiation", { Text = "Rad Barrier", Tooltip = "Barrier that prevents walking into radiation zones", Default = cfg.NoRadiation, Callback = function(v) cfg.NoRadiation = v; setRadiationBarrier(v) end })
gbDef:AddToggle("InstantPrompt", { Text = "Instant Prompts", Tooltip = "Zero hold duration for all ProximityPrompts", Default = cfg.InstantPrompt, Callback = function(v)
    cfg.InstantPrompt = v
    if v then
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("ProximityPrompt") then d.HoldDuration = 0 end
        end
    end
end })
gbDef:AddToggle("InstantVest", { Text = "Instant Vest", Tooltip = "Equip/unequip armor vest without animation", Default = cfg.InstantVest, Callback = function(v) cfg.InstantVest = v end })
gbDef:AddToggle("InstantHeal", { Text = "Instant Heal", Tooltip = "Instant heal with bandages/medkits", Default = cfg.InstantHeal, Callback = function(v) cfg.InstantHeal = v end })
gbDef:AddToggle("InstantVitamins", { Text = "Instant Vitamins", Tooltip = "Instant speed boost from vitamins/drinks", Default = cfg.InstantVitamins, Callback = function(v) cfg.InstantVitamins = v end })
gbDef:AddToggle("InstantGear", { Text = "Instant Gear", Tooltip = "Instant Gear equip/unequip (100% charge with Inf)", Default = cfg.InstantGear, Callback = function(v) cfg.InstantGear = v end })
gbDef:AddToggle("AutoAdrenaline", { Text = "Auto Adrenaline", Tooltip = "Auto-uses adrenaline at <75% HP or in combat", Default = cfg.AutoAdrenaline, Callback = function(v) cfg.AutoAdrenaline = v end })
gbDef:AddDivider({ Text = "Auto Heal & Drinks" })
gbDef:AddToggle("AutoHealOrb", { Text = "Auto Heal Orb", Tooltip = "Automatically activates Heal Orb when HP drops below threshold", Default = cfg.AutoHealOrb, Callback = function(v) cfg.AutoHealOrb = v end })
gbDef:AddToggle("AutoHealDrinks", { Text = "Auto Heal / Drinks", Tooltip = "Uses Medkit/drinks in your priority order below (skips items on CD)", Default = cfg.AutoHealDrinks, Callback = function(v) cfg.AutoHealDrinks = v end })
gbDef:AddSlider("AutoHealThreshold", { Text = "Heal HP Threshold (%)", Tooltip = "Trigger Auto Heal / Heal Orb when HP <= %", Default = cfg.AutoHealThreshold, Min = 15, Max = 95, Rounding = 0, Suffix = "%", Callback = function(v) cfg.AutoHealThreshold = v end })
local healItemChoices = { "None", "Medkit", "Witches Brew", "REDBLOX", "Energy", "Bloxy Cola" }
gbDef:AddDropdown("AutoHealPriority1", { Values = healItemChoices, Default = cfg.AutoHealPriority1, Multi = false, Text = "Heal Priority #1", Callback = function(v) cfg.AutoHealPriority1 = v or "None" end })
gbDef:AddDropdown("AutoHealPriority2", { Values = healItemChoices, Default = cfg.AutoHealPriority2, Multi = false, Text = "Heal Priority #2", Callback = function(v) cfg.AutoHealPriority2 = v or "None" end })
gbDef:AddDropdown("AutoHealPriority3", { Values = healItemChoices, Default = cfg.AutoHealPriority3, Multi = false, Text = "Heal Priority #3", Callback = function(v) cfg.AutoHealPriority3 = v or "None" end })
gbDef:AddDropdown("AutoHealPriority4", { Values = healItemChoices, Default = cfg.AutoHealPriority4, Multi = false, Text = "Heal Priority #4", Callback = function(v) cfg.AutoHealPriority4 = v or "None" end })
gbDef:AddDropdown("AutoHealPriority5", { Values = healItemChoices, Default = cfg.AutoHealPriority5, Multi = false, Text = "Heal Priority #5", Callback = function(v) cfg.AutoHealPriority5 = v or "None" end })
end

do
local gbSurvVis = Tabs.Survival:AddRightGroupbox("Alerts & Teleports", "ph:compass")
gbSurvVis:AddToggle("HazardAlerts", { Text = "Hazard Alerts", Tooltip = "Boss attack and hazard warnings", Default = cfg.HazardAlerts, Callback = function(v) cfg.HazardAlerts = v end })
gbSurvVis:AddToggle("SpecialRoundHUD", { Text = "SR/PSR/GSR HUD", Tooltip = "Top HUD with mode, phase, timer, weather & pity", Default = cfg.SpecialRoundHUD, Callback = function(v) cfg.SpecialRoundHUD = v; readShopPityCounters(false) end })
gbSurvVis:AddButton({ Text = "Heal (Fruit Plate)", Tooltip = "TP to fruit plate & instant heal", Func = function()
    local st = workspace:FindFirstChild("Storage")
    local mp = st and st:FindFirstChild("Map")
    local bld = mp and mp:FindFirstChild("Buildings")
    local shp = bld and bld:FindFirstChild("Shop")
    local fp = shp and shp:FindFirstChild("fruitPlate")
    if fp then
        local pr = fp:FindFirstChildOfClass("ProximityPrompt")
        local base = fp:IsA("BasePart") and fp or fp:FindFirstChildWhichIsA("BasePart")
        if base then tpToPart(base, 3) end
        task.wait(0.12)
        if pr then firePrompt(pr) end
    end
end })
gbSurvVis:AddButton({ Text = "TP: Weather Machine", Tooltip = "TP to weather machine & trigger prompt", Func = function()
    local wm = workspace:FindFirstChild("weather_machine")
    if wm then
        local pr = wm:FindFirstChildWhichIsA("ProximityPrompt", true)
        local base = wm:IsA("BasePart") and wm or wm:FindFirstChildWhichIsA("BasePart", true)
        if base then tpToPart(base, 4) end
        task.wait(0.12)
        if pr then firePrompt(pr) end
    end
end })
gbSurvVis:AddButton({ Text = "TP: Shop", Tooltip = "Teleport to main shop", Func = function() tpToPart(workspace:FindFirstChild("shop"), 4) end })
    :AddButton({ Text = "TP: Mythic", Tooltip = "Teleport to mythic shop", Func = function() tpToPart(workspace:FindFirstChild("mythicshop"), 4) end })
gbSurvVis:AddButton({ Text = "TP: Hide", Tooltip = "Teleport to safe hide spot", Func = function() tpToPart(workspace:FindFirstChild("hideSpot"), 4) end })
    :AddButton({ Text = "TP: Cave", Tooltip = "Teleport to cave entrance", Func = function() tpToPart(workspace:FindFirstChild("cave"), 4) end })
gbSurvVis:AddButton({ Text = "TP: Spawn", Tooltip = "Teleport to spawn point", Func = function() tpToPart(workspace:FindFirstChild("spawnPos"), 4) end })
    :AddButton({ Text = "TP: Camp", Tooltip = "Teleport to Camp", Func = function() tpToBuilding("Camp") end })
gbSurvVis:AddButton({ Text = "TP: Power Station", Tooltip = "Teleport to Power Station", Func = function() tpToBuilding("Power Station") end })
    :AddButton({ Text = "TP: Lab", Tooltip = "Teleport to main Lab", Func = function() tpToBuilding("Lab") end })
gbSurvVis:AddButton({ Text = "TP: Sec. Lab", Tooltip = "Teleport to Secondary Lab", Func = function() tpToBuilding("Secondary Lab") end })
    :AddButton({ Text = "TP: Obs. Tower", Tooltip = "Teleport to Observation Tower", Func = function() tpToBuilding("Observation Tower") end })
gbSurvVis:AddButton({ Text = "TP: Cemetery", Tooltip = "Teleport to Cemetery", Func = function() tpToBuilding("Cemetery") end })
gbSurvVis:AddButton({ Text = "TP: Nearest Altar", Tooltip = "Teleport to nearest Altar", Func = function() tpToNearestInFolder("Altar", 4) end })
    :AddButton({ Text = "TP: Campfire", Tooltip = "Teleport to nearest Campfire", Func = function() tpToNearestInFolder("Campfire Spawns", 4) end })
end

-- ESP TAB
do
local gbEspMain = Tabs.ESP:AddLeftGroupbox("ESP", "ph:eye")
gbEspMain:AddToggle("WraithESP", {
    Text = "Wraith ESP",
    Tooltip = "Highlights active Wraith through walls (only when on map)",
    Default = cfg.WraithESP,
    Callback = function(v)
        cfg.WraithESP = v
        if not v and antiDebuff.clearWraithHighlights then antiDebuff.clearWraithHighlights() end
    end,
}):AddColorPicker("WraithColor", {
    Default = cfg.WraithColor,
    Title = "Wraith ESP Color",
    Callback = function(v)
        if typeof(v) == "Color3" then
            cfg.WraithColor = v
        end
    end,
})
gbEspMain:AddToggle("TPWarningESP", { Text = "TP Warning ESP", Tooltip = "Shows Wraith teleport destination", Default = cfg.TPWarningESP, Callback = function(v) cfg.TPWarningESP = v; if not v then clearTPWarnings() end end })
gbEspMain:AddToggle("PlayerESP", { Text = "Player ESP", Tooltip = "Name, HP (0-100), held tool & distance", Default = cfg.PlayerESP, Callback = function(v) cfg.PlayerESP = v; if not v and antiDebuff.clearPlayerESP then pcall(antiDebuff.clearPlayerESP) end end }):AddColorPicker("PlayerColor", { Default = cfg.PlayerColor, Title = "Player ESP Color", Callback = function(v) if typeof(v) == "Color3" then cfg.PlayerColor = v end end })
gbEspMain:AddToggle("ScrapESP", { Text = "Scrap ESP", Tooltip = "Highlights scraps (+P)", Default = cfg.ScrapESP, Callback = function(v) cfg.ScrapESP = v; if not v and antiDebuff.clearScrapESP then pcall(antiDebuff.clearScrapESP) end end }):AddColorPicker("ScrapColor", { Default = cfg.ScrapColor, Title = "Scrap ESP Color", Callback = function(v) if typeof(v) == "Color3" then cfg.ScrapColor = v end end })
gbEspMain:AddToggle("GiftESP", { Text = "Gift ESP", Tooltip = "Highlights gifts by rarity or custom color", Default = cfg.GiftESP, Callback = function(v) cfg.GiftESP = v; if not v and antiDebuff.clearGiftESP then pcall(antiDebuff.clearGiftESP) end end }):AddColorPicker("GiftColor", { Default = cfg.GiftColor, Title = "Gift ESP Color", Callback = function(v) if typeof(v) == "Color3" then cfg.GiftColor = v end end })
gbEspMain:AddToggle("OrbESP", { Text = "Orb ESP", Tooltip = "Highlights orbs on map with distance", Default = cfg.OrbESP, Callback = function(v) cfg.OrbESP = v; if not v then pcall(clearOrbESP) end end }):AddColorPicker("OrbColor", { Default = cfg.OrbColor, Title = "Orb ESP Color", Callback = function(v) if typeof(v) == "Color3" then cfg.OrbColor = v end end })

local gbEspCfg = Tabs.ESP:AddRightGroupbox("ESP Settings", "ph:sliders-horizontal")
gbEspCfg:AddSlider("WraithRGBSpeed", { Text = "ESP RGB Speed", Tooltip = "Shared rainbow color cycling speed for all ESPs", Default = cfg.WraithRGBSpeed, Min = 0.1, Max = 2.0, Rounding = 2, Callback = function(v) cfg.WraithRGBSpeed = v end })
gbEspCfg:AddToggle("GiftRarityColor", { Text = "Gift Rarity Colors", Tooltip = "Use Common/Uncommon/Rare/Exotic colors instead of custom Gift Color", Default = cfg.GiftRarityColor, Callback = function(v) cfg.GiftRarityColor = v end })
gbEspCfg:AddToggle("WraithBoxESP", { Text = "Wraith Box ESP", Tooltip = "Clean 2D tracker rectangle on Wraith (only when on map)", Default = cfg.WraithBoxESP, Callback = function(v) cfg.WraithBoxESP = v; if not v and antiDebuff.clearWraithOverlay then antiDebuff.clearWraithOverlay() end end })
gbEspCfg:AddToggle("WraithTracers", { Text = "Wraith Tracers", Tooltip = "Single tracer line from bottom-center screen to active Wraith", Default = cfg.WraithTracers, Callback = function(v) cfg.WraithTracers = v; if not v and antiDebuff.clearWraithOverlay then antiDebuff.clearWraithOverlay() end end })
gbEspCfg:AddToggle("WraithRGB", { Text = "Wraith Rainbow RGB", Tooltip = "Smooth RGB rainbow cycling for Wraith ESP, Box & Tracers", Default = cfg.WraithRGB, Callback = function(v) cfg.WraithRGB = v end })
gbEspCfg:AddToggle("PlayerBoxESP", { Text = "Player Box ESP", Tooltip = "2D tracker rectangle on players", Default = cfg.PlayerBoxESP, Callback = function(v) cfg.PlayerBoxESP = v end })
gbEspCfg:AddToggle("PlayerTracers", { Text = "Player Tracers", Tooltip = "Tracer lines from bottom-center screen to players", Default = cfg.PlayerTracers, Callback = function(v) cfg.PlayerTracers = v end })
gbEspCfg:AddToggle("PlayerRGB", { Text = "Player Rainbow RGB", Tooltip = "Smooth RGB rainbow cycling for Player ESP, Box & Tracers", Default = cfg.PlayerRGB, Callback = function(v) cfg.PlayerRGB = v end })
gbEspCfg:AddToggle("ScrapBoxESP", { Text = "Scrap Box ESP", Tooltip = "2D tracker rectangle on scraps", Default = cfg.ScrapBoxESP, Callback = function(v) cfg.ScrapBoxESP = v end })
gbEspCfg:AddToggle("ScrapTracers", { Text = "Scrap Tracers", Tooltip = "Tracer lines to scraps", Default = cfg.ScrapTracers, Callback = function(v) cfg.ScrapTracers = v end })
gbEspCfg:AddToggle("ScrapRGB", { Text = "Scrap Rainbow RGB", Tooltip = "Smooth RGB rainbow cycling for Scrap ESP, Box & Tracers", Default = cfg.ScrapRGB, Callback = function(v) cfg.ScrapRGB = v end })
gbEspCfg:AddToggle("ValuableScrapESPOnly", { Text = "Valuable Scrap ESP Only", Tooltip = "Show Scrap ESP only for scraps at or above min points", Default = cfg.ValuableScrapESPOnly, Callback = function(v) cfg.ValuableScrapESPOnly = v end })
gbEspCfg:AddSlider("ValuableScrapMinPoints", { Text = "Valuable Scrap Min (P)", Tooltip = "Minimum scrap value shown when Valuable Scrap ESP Only is enabled (4000 - 150000)", Default = cfg.ValuableScrapMinPoints, Min = 4000, Max = 150000, Rounding = 0, Suffix = " P", Callback = function(v) cfg.ValuableScrapMinPoints = v end })
gbEspCfg:AddToggle("GiftBoxESP", { Text = "Gift Box ESP", Tooltip = "2D tracker rectangle on gifts", Default = cfg.GiftBoxESP, Callback = function(v) cfg.GiftBoxESP = v end })
gbEspCfg:AddToggle("GiftTracers", { Text = "Gift Tracers", Tooltip = "Tracer lines to gifts", Default = cfg.GiftTracers, Callback = function(v) cfg.GiftTracers = v end })
gbEspCfg:AddToggle("GiftRGB", { Text = "Gift Rainbow RGB", Tooltip = "Smooth RGB rainbow cycling for Gift ESP, Box & Tracers", Default = cfg.GiftRGB, Callback = function(v) cfg.GiftRGB = v end })
gbEspCfg:AddToggle("OrbBoxESP", { Text = "Orb Box ESP", Tooltip = "2D tracker rectangle on ground orbs", Default = cfg.OrbBoxESP, Callback = function(v) cfg.OrbBoxESP = v end })
gbEspCfg:AddToggle("OrbTracers", { Text = "Orb Tracers", Tooltip = "Tracer lines from bottom-center screen to orbs", Default = cfg.OrbTracers, Callback = function(v) cfg.OrbTracers = v end })
gbEspCfg:AddToggle("OrbRGB", { Text = "Orb Rainbow RGB", Tooltip = "Smooth RGB rainbow cycling for Orb ESP, Box & Tracers", Default = cfg.OrbRGB, Callback = function(v) cfg.OrbRGB = v end })
end

-- COMBAT TAB
do
local gbRanged = Tabs.Combat:AddLeftGroupbox("Ranged & Tools", "ph:crosshair")
gbRanged:AddToggle("GunMods", { Text = "Gun Mods", Tooltip = "No recoil/spread + full auto", Default = cfg.GunMods, Callback = function(v) cfg.GunMods = v; updateWeaponMods() end })
gbRanged:AddToggle("SilentAim", { Text = "Silent Aim", Tooltip = "Headshot lock & wallbang", Default = cfg.SilentAim, Callback = function(v) cfg.SilentAim = v end })
gbRanged:AddToggle("InstantReload", { Text = "Inf Hold / Reload", Tooltip = "Continuous fire without reloading", Default = cfg.InstantReload, Callback = function(v) cfg.InstantReload = v end })
gbRanged:AddToggle("RunAndGun", { Text = "Run & Gun", Tooltip = "Shoot while sprinting", Default = cfg.RunAndGun, Callback = function(v) cfg.RunAndGun = v end })
gbRanged:AddToggle("Multishot", { Text = "Multishot (Burst)", Tooltip = "Fires a real server-side shot burst per click", Default = cfg.Multishot, Callback = function(v) cfg.Multishot = v; updateWeaponMods() end })
gbRanged:AddSlider("MultishotCount", { Text = "Multishot Count", Tooltip = "Shots per burst trigger (1-10)", Default = cfg.MultishotCount, Min = 1, Max = 10, Rounding = 0, Callback = function(v) cfg.MultishotCount = v; updateWeaponMods() end })
gbRanged:AddToggle("InstantOrbEerie", { Text = "Instant Eerie / Orbs", Tooltip = "Instant throw for Eerie (auto-aim), Frost Orb & Void Orb", Default = cfg.InstantOrbEerie, Callback = function(v) cfg.InstantOrbEerie = v end })
gbRanged:AddToggle("NoEquipDelay", { Text = "No Equip Delay", Tooltip = "Removes swing/shoot delay after equipping", Default = cfg.NoEquipDelay, Callback = function(v) cfg.NoEquipDelay = v end })
gbRanged:AddToggle("AutoAssist", { Text = "Auto Assist", Tooltip = "Equips M1 Garand/MP4/Mark XIX/B50 & shoots until Has Assisted! (skips GSR/SSR)", Default = cfg.AutoAssist, Callback = function(v) cfg.AutoAssist = v end }):AddKeyPicker("AutoAssistKeybind", { Default = "None", SyncToggleState = true, Mode = "Toggle", Text = "Auto Assist", NoUI = false })
gbRanged:AddToggle("AutoKillWraith", {
    Text = "Auto Kill Wraith",
    Tooltip = "Equips strongest gun (Mark XIX/M1 Garand/MP4/B50) & attacks with Silent Aim from range",
    Default = cfg.AutoKillWraith,
    Callback = function(v)
        cfg.AutoKillWraith = v
        if not v then
            antiDebuff.rangedBotActive = false
            assistSuppressSpeed = false
        end
    end,
}):AddKeyPicker("AutoKillWraithKeybind", { Default = "None", SyncToggleState = true, Mode = "Toggle", Text = "Auto Kill Wraith", NoUI = false })
end

do
local gbMelee = Tabs.Combat:AddRightGroupbox("Melee & Evade", "ph:sword")
gbMelee:AddToggle("MeleeAura", { Text = "Melee KillAura", Tooltip = "Auto-attacks entities with built-in adaptive Anti-Ping protection", Default = cfg.MeleeAura, Callback = function(v) cfg.MeleeAura = v end }):AddKeyPicker("MeleeAuraKeybind", { Default = "None", SyncToggleState = true, Mode = "Toggle", Text = "Melee KillAura", NoUI = false })
gbMelee:AddDropdown("KillAuraMode", {
    Values = { "Hitbox Touch", "Range (Meters)" },
    Default = cfg.KillAuraMode,
    Multi = false,
    Text = "KillAura Trigger",
    Tooltip = "Hitbox Touch = hits on close/touch contact | Range (Meters) = distance-based",
    Callback = function(v)
        cfg.KillAuraMode = v
    end,
})
gbMelee:AddSlider("MeleeRate", {
    Text = "KillAura Hits/Sec",
    Tooltip = "Target hits per second for Melee KillAura (0.00 - 750.00, built-in Anti-Ping auto-throttles if ping spikes)",
    Default = cfg.MeleeRate,
    Min = 0,
    Max = 750,
    Rounding = 2,
    FormatDisplayValue = function(_, val)
        return string.format("%.2f / 750.00", val)
    end,
    Callback = function(v)
        cfg.MeleeRate = v
    end,
})
gbMelee:AddSlider("MeleeRange", {
    Text = "KillAura Range (m)",
    Tooltip = "Melee KillAura range in Range mode (accounts for target surface & high jumps)",
    Default = cfg.MeleeRange,
    Min = 15,
    Max = 250,
    Rounding = 0,
    Callback = function(v)
        cfg.MeleeRange = v
    end,
})
gbMelee:AddToggle("MeleeAutoEquip", { Text = "Auto-Equip Melee", Tooltip = "Automatically equips best melee when target is nearby", Default = cfg.MeleeAutoEquip, Callback = function(v) cfg.MeleeAutoEquip = v end })
gbMelee:AddToggle("MeleeMultiSwap", { Text = "Multi-Melee Swap", Tooltip = "Cycles selected or strong melee tools to bypass Swingrate cooldown", Default = cfg.MeleeMultiSwap, Callback = function(v) cfg.MeleeMultiSwap = v end })
gbMelee:AddDropdown("MeleeMultiSwapWeapons", {
    Values = antiDebuff.MULTI_WEAPON_LIST,
    Default = {},
    Multi = true,
    AllowNull = true,
    Searchable = true,
    MaxVisibleDropdownItems = 12,
    Text = "Multi-Melee Weapons",
    Tooltip = "Search and choose weapons for Multi-Melee Swap (Stone Sword -> AMPUTATOR; empty = auto strong melees; saved in config)",
    Callback = function(v)
        local nextMap = {}
        if type(v) == "table" then
            for k, on in pairs(v) do
                if on == true then
                    nextMap[tostring(k)] = true
                elseif type(on) == "string" then
                    nextMap[on] = true
                end
            end
        end
        cfg.MeleeMultiSwapWeapons = nextMap
    end,
})
gbMelee:AddToggle("AutoStunHumanoidPSR", {
    Text = "Auto Stun Humanoid (PSR)",
    Tooltip = "Tracks current mode & round; hits spawned Humanoid once with Blessed Stun Stick ignoring ForceField until next mode",
    Default = cfg.AutoStunHumanoidPSR,
    Callback = function(v)
        cfg.AutoStunHumanoidPSR = v
        if not v then
            antiDebuff.psrStunBusy = false
        end
    end,
})
local psrModeStatusLbl = gbMelee:AddLabel("Mode: ? | Round: ? | PSR: OFF", true)
antiDebuff.setPsrStatusText = function(txt)
    pcall(function()
        if psrModeStatusLbl then
            psrModeStatusLbl:SetText(txt)
        end
    end)
end
gbMelee:AddToggle("FastMelee", { Text = "Fast Melee", Tooltip = "0 CD, 4x swing speed, 0 stamina & 50x hitbox + DmgPoints", Default = cfg.FastMelee, Callback = function(v) cfg.FastMelee = v; updateWeaponMods() end })
gbMelee:AddToggle("AutoEvade", { Text = "Auto-Evade Wraith", Tooltip = "Dashes 105m away when boss gets close", Default = cfg.AutoEvade, Callback = function(v) cfg.AutoEvade = v end })
gbMelee:AddSlider("AutoEvadeDist", { Text = "Evade Trigger (m)", Tooltip = "Auto-Evade activation radius", Default = cfg.AutoEvadeDist, Min = 15, Max = 200, Rounding = 0, Callback = function(v) cfg.AutoEvadeDist = v end })
gbMelee:AddDivider({ Text = "Auto-Parry & Scanner" })
gbMelee:AddToggle("AutoParry", { Text = "Auto Parry (Wraith)", Tooltip = "Automatically sends meleeParry when boss is nearby with a parry-capable weapon", Default = cfg.AutoParry, Callback = function(v) cfg.AutoParry = v end })
gbMelee:AddSlider("AutoParryRange", { Text = "Parry Range (m)", Tooltip = "Distance to active Wraith to trigger Auto Parry", Default = cfg.AutoParryRange, Min = 15, Max = 120, Rounding = 0, Callback = function(v) cfg.AutoParryRange = v end })
local parryWeaponsLbl = gbMelee:AddLabel("Parry weapons: not scanned yet", true)
antiDebuff.scanParryWeapons = function(notify)
    local found = {}
    local seen = {}
    local function checkEntry(nm, cd)
        if not nm or seen[nm] then return end
        seen[nm] = true
        local owned = false
        local bp = lp:FindFirstChild("Backpack")
        local char = lp.Character
        if (bp and bp:FindFirstChild(nm)) or (char and char:FindFirstChild(nm)) then owned = true end
        table.insert(found, string.format("%s (CD %ss)%s", nm, tostring(cd), owned and " [OWNED]" or ""))
    end
    local bp = lp:FindFirstChild("Backpack")
    local char = lp.Character
    for _, container in ipairs({ bp, char }) do
        if container then
            for _, t in ipairs(container:GetChildren()) do
                if t:IsA("Tool") then
                    local cd = t:GetAttribute("parryCooldown")
                    if cd then checkEntry(t.Name, cd) end
                end
            end
        end
    end
    if RemoteMessenger and type(RemoteMessenger.GetFromServer) == "function" then
        local ok, sdata = pcall(RemoteMessenger.GetFromServer, "sendItemData")
        if ok and type(sdata) == "table" and type(sdata.Weapons) == "table" then
            antiDebuff._shopDataCache = sdata
            for name, v in pairs(sdata.Weapons) do
                if type(v) == "table" then
                    local at = type(v.attributes) == "table" and v.attributes or {}
                    local cd = v.parryCooldown or at.parryCooldown
                    if cd then checkEntry(tostring(v.Name or name), cd) end
                end
            end
        end
    end
    table.sort(found)
    local txt = #found > 0 and ("Parry weapons:\n" .. table.concat(found, "\n")) or "Parry weapons: none found"
    if parryWeaponsLbl then pcall(function() parryWeaponsLbl:SetText(txt) end) end
    if notify then Library:Notify(#found > 0 and ("Found " .. #found .. " parry weapon(s)") or "No parry weapons found", 4) end
    return found
end
gbMelee:AddButton({ Text = "Scan Parry Weapons", Tooltip = "Scans game shop & inventory for weapons with parryCooldown", Func = function()
    task.spawn(antiDebuff.scanParryWeapons, true)
end })
end

-- SCRAPS & MOVE TAB
do
local gbScraps = Tabs.Scraps:AddLeftGroupbox("Scraps & Loot", "ph:sketch-logo")
gbScraps:AddToggle("KeenEyeUnlock", { Text = "Free Keen Eye", Tooltip = "Unlocks Keen Eye pass radar for free", Default = cfg.KeenEyeUnlock, Callback = function(v) cfg.KeenEyeUnlock = v; if v then triggerFreeKeenEye() end end })
gbScraps:AddToggle("AutoScraps", { Text = "Auto Scrap", Tooltip = "Auto-collects selected scrap types safely around radiation zones", Default = cfg.AutoScraps, Callback = function(v) cfg.AutoScraps = v end })
gbScraps:AddDropdown("AutoScrapTypes", {
    Values = antiDebuff.SCRAP_FILTER_LIST,
    Default = table.clone(antiDebuff.SCRAP_FILTER_LIST),
    Multi = true,
    Text = "Scrap Filter",
    Tooltip = "Choose which scraps (including weather scraps) Auto Scrap & Collect All Scraps pick up",
    Callback = function(v)
        local nextMap = {}
        if type(v) == "table" then
            for k, on in pairs(v) do
                if on then nextMap[k] = true end
            end
        end
        cfg.AutoScrapTypes = nextMap
    end,
})
gbScraps:AddToggle("AutoOrb", { Text = "Auto Orb", Tooltip = "Auto-collects ONLY ground weather/map orbs safely around radiation zones", Default = cfg.AutoOrb, Callback = function(v) cfg.AutoOrb = v end })
gbScraps:AddToggle("AutoPutOrb", { Text = "Auto Put Orb", Tooltip = "Smart Weather Machine: waits if weather grants better luck or 50%+, swaps worse weather", Default = cfg.AutoPutOrb, Callback = function(v) cfg.AutoPutOrb = v end })
gbScraps:AddDropdown("AutoPutOrbTypes", {
    Values = antiDebuff.WEATHER_ORB_LIST,
    Default = { "Orb of Wind" },
    Multi = true,
    Text = "Put Orb Filter",
    Tooltip = "Choose which weather orbs (Wind to Sea) Auto Put Orb inserts",
    Callback = function(v)
        local nextMap = {}
        if type(v) == "table" then
            for k, on in pairs(v) do
                if on then nextMap[k] = true end
            end
        end
        cfg.AutoPutOrbTypes = nextMap
    end,
})
gbScraps:AddToggle("AutoLoot", { Text = "Auto Loot Nearby", Tooltip = "Auto-loots nearby gifts & crates without teleporting", Default = cfg.AutoLoot, Callback = function(v) cfg.AutoLoot = v end })
gbScraps:AddToggle("AutoLootItems", { Text = "Loot Gift Tools", Tooltip = "Collects tools as well as Points from gifts/crates", Default = cfg.AutoLootItems, Callback = function(v) cfg.AutoLootItems = v end })
gbScraps:AddToggle("SmartLootPriority", { Text = "Smart Loot Priority", Tooltip = "Collect Exotic/Rare gifts first, then Uncommon/Common & high scraps", Default = cfg.SmartLootPriority, Callback = function(v) cfg.SmartLootPriority = v end })
gbScraps:AddToggle("SkipLowScraps", { Text = "Skip Low Scraps", Tooltip = "Auto-farm ignores scraps worth less than Min Points below", Default = cfg.SkipLowScraps, Callback = function(v) cfg.SkipLowScraps = v end })
gbScraps:AddSlider("SkipScrapsMinPoints", { Text = "Skip Scraps Below (P)", Tooltip = "Minimum scrap value for Auto Scrap when Skip Low Scraps is ON", Default = cfg.SkipScrapsMinPoints, Min = 0, Max = 150000, Rounding = 0, Suffix = " P", Callback = function(v) cfg.SkipScrapsMinPoints = v end })
gbScraps:AddToggle("AntiLootAnchor", { Text = "Anti-Loot Anchor", Tooltip = "Prevents character freeze when opening crates/gifts", Default = cfg.AntiLootAnchor, Callback = function(v) cfg.AntiLootAnchor = v end })
gbScraps:AddToggle("AutoSkipDay", { Text = "Auto Skip Day (<=119s)", Tooltip = "When Day <= 119s, pauses Auto-Farm, TPs to Shop, waits 1s, skips day & returns (active only when enabled)", Default = cfg.AutoSkipDay, Callback = function(v)
    cfg.AutoSkipDay = v
    if antiDebuff.onAutoSkipDayToggle then
        antiDebuff.onAutoSkipDayToggle(v)
    end
end })
gbScraps:AddButton({ Text = "Collect All Scraps", Tooltip = "Collects selected scraps and returns", Func = function() farmAllScrapsOnce(true) end })
    :AddButton({ Text = "Collect All Orbs", Tooltip = "Collects all ground orbs and returns", Func = function() if antiDebuff.farmAllOrbsOnce then task.spawn(antiDebuff.farmAllOrbsOnce, true) end end })
gbScraps:AddButton({ Text = "Put Orb Now", Tooltip = "Insert a selected weather orb into Weather Machine", Func = function() if antiDebuff.putSelectedOrbOnce then task.spawn(antiDebuff.putSelectedOrbOnce, true) end end })
gbScraps:AddButton({ Text = "TP Best Scrap/Gift", Tooltip = "Teleport to highest value scrap or gift", Func = function()
    for _, item in ipairs(getAllScrapAndLootItems()) do
        if collectScrapOrGift(item, true) then break end
    end
end })
gbScraps:AddButton({ Text = "Loot Nearby", Tooltip = "Open and loot nearby crates", Func = lootNearbyObjects })
gbScraps:AddButton({ Text = "Toggle Shop (Anywhere)", Tooltip = "Open/close main shop from anywhere", Func = function()
    if not ShopMod or type(ShopMod.visible) ~= "function" then return end
    shopForceOpen = not shopForceOpen
    local orig = getgenv()._Wraith_OrigShopVisible or ShopMod.visible
    pcall(orig, shopForceOpen)
end }):AddButton({ Text = "Toggle Mythic Shop", Tooltip = "Open/close mythic shop from anywhere", Func = function()
    if not MythicShopMod or type(MythicShopMod.visible) ~= "function" then return end
    mythicShopForceOpen = not mythicShopForceOpen
    local orig = getgenv()._Wraith_OrigMythicVisible or MythicShopMod.visible
    pcall(orig, mythicShopForceOpen)
end })
gbScraps:AddButton({ Text = "Skip Day (2000 P)", Tooltip = "Remote skip day via server", Func = function()
    if not RemoteMessenger then return end
    task.spawn(function()
        local ok, res, reason = pcall(RemoteMessenger.GetFromServer, "skipDay")
        if ok and res then
            Library:Notify("Day skipped!", 3)
        else
            Library:Notify("Skip Day: " .. tostring(reason or "denied"), 4)
        end
    end)
end }):AddButton({ Text = "Check Mythic Stock", Tooltip = "Check current mythic item stock", Func = function()
    if not RemoteMessenger then return end
    task.spawn(function()
        local parts = {}
        for _, nm in ipairs({ "Mythic Vial", "Mythic Bottle", "Mythic Jug" }) do
            local ok, st = pcall(RemoteMessenger.GetFromServer, "getMythicStock", nm)
            table.insert(parts, nm .. "=" .. tostring(ok and st or "?"))
        end
        Library:Notify("Mythic Stock: " .. table.concat(parts, " | "), 6)
    end)
end })
end

do
local gbMove = Tabs.Scraps:AddRightGroupbox("Movement", "ph:sneaker-move")
gbMove:AddToggle("Fly", { Text = "Fly", Tooltip = "Free flight using WASD + Space / Ctrl", Default = cfg.Fly, Callback = function(v) cfg.Fly = v; setFlyState(v) end })
gbMove:AddSlider("FlySpeed", { Text = "Fly Speed", Tooltip = "Flight speed (10-300)", Default = cfg.FlySpeed, Min = 10, Max = 300, Rounding = 0, Callback = function(v) cfg.FlySpeed = v end })
gbMove:AddToggle("Noclip", { Text = "Noclip", Tooltip = "Walk through walls and objects", Default = cfg.Noclip, Callback = function(v) cfg.Noclip = v; setNoclipState(v) end })
gbMove:AddToggle("InfJump", { Text = "Infinite Jump", Tooltip = "Unlimited mid-air jumps", Default = cfg.InfJump, Callback = function(v) cfg.InfJump = v end })
gbMove:AddToggle("ClickTP", { Text = "ClickTP (Ctrl+LMB)", Tooltip = "Teleport to cursor while holding Ctrl", Default = cfg.ClickTP, Callback = function(v) cfg.ClickTP = v end })
gbMove:AddToggle("SpeedEnabled", { Text = "WalkSpeed", Tooltip = "Enable custom walk speed", Default = cfg.SpeedEnabled, Callback = function(v)
    cfg.SpeedEnabled = v
    local _, hum = getChar()
    if hum and not v then hum.WalkSpeed = 16 end
end })
gbMove:AddSlider("WalkSpeed", { Text = "Speed Value", Tooltip = "Walk speed value (1-300)", Default = cfg.WalkSpeed, Min = 1, Max = 300, Rounding = 0, Callback = function(v)
    cfg.WalkSpeed = v
    local _, hum = getChar()
    if hum and cfg.SpeedEnabled then hum.WalkSpeed = v end
end })
gbMove:AddToggle("JumpEnabled", { Text = "JumpPower", Tooltip = "Enable custom jump power", Default = cfg.JumpEnabled, Callback = function(v)
    cfg.JumpEnabled = v
    local _, hum = getChar()
    if hum then hum.UseJumpPower = true; hum.JumpPower = v and cfg.JumpPower or 50 end
end })
gbMove:AddSlider("JumpPower", { Text = "Jump Value", Tooltip = "Jump power value (1-200)", Default = cfg.JumpPower, Min = 1, Max = 200, Rounding = 0, Callback = function(v)
    cfg.JumpPower = v
    local _, hum = getChar()
    if hum and cfg.JumpEnabled then hum.UseJumpPower = true; hum.JumpPower = v end
end })
end

-- AUTO SHOP & CALCULATOR (3 searchable sections: Items / Weapons / Vests)
do
    local fallbackShopItems = {
        "Darkeye", "Vitamins", "Medkit", "Lantern", "Night Vision", "Energy", "REDBLOX",
        "Witches Brew", "Night Vision-II", "Malice", "Night Vision Tracker", "Heal Orb",
        "Bloxy Cola", "Frost Orb", "Upgraded Night Vision", "Ominous", "Spectral",
        "Void Orb", "Tartarean's Calamity",
    }
    local fallbackShopWeapons = {
        "Stone Sword", "Mark XIX", "Stun Stick", "Bat", "Iron Sword", "Anguisher",
        "Upgraded Stun Stick", "Stone Axe", "Prototype Stun Stick", "Battle Axe", "Boost Bar",
        "Diamond Sword", "M1 Garand", "Pekka's Sword", "MP40", "Plasma Sword", "Emerald Axe",
        "Blessed Stun Stick", "Slayer", "Electrified Blade", "Void Seeker", "Upgraded Boost Bar",
        "Vaporsword", "Enhanced Plasma Sword", "Illumina", "Omega Boost Bar", "Banhammer",
        "Great Sword", "Upgraded Omega Boost Bar", "Molten Axe", "DARKH3ART", "D00MBR1NG3R",
        "B.50", "ILLUM1NATING_H3ART", "[REDACTED] Claws", "Omega Banhammer", "AMPUTATOR",
    }
    local fallbackShopVests = {
        "Vest", "Upgraded Vest", "Reinforced Vest", "Upgraded Reinforced Vest", "Metal Vest",
        "Steel Vest", "Iron Vest", "Diamond Vest", "Ruby Vest", "Emerald Vest", "Void's Vest",
        "Blood's Vest", "Vision's Vest", "Stardust Vest", "Neon Vest", "False's Vest",
        "[REDACTED] Chestplate", "Enhanced [REDACTED] Chestplate", "True's Vest", "OVERLORD Armor Mark-II",
    }

    local function fetchShopData()
        if antiDebuff._shopDataCache then return antiDebuff._shopDataCache end
        if RemoteMessenger and type(RemoteMessenger.GetFromServer) == "function" then
            local ok, d = pcall(RemoteMessenger.GetFromServer, "sendItemData")
            if ok and type(d) == "table" then
                antiDebuff._shopDataCache = d
                return d
            end
        end
        return nil
    end

    local function buildShopChoices(catName, fallbackList)
        local d = fetchShopData()
        local out = {}
        local tbl = d and d[catName]
        if type(tbl) == "table" then
            for k, v in pairs(tbl) do
                if type(v) == "table" then
                    local nm = tostring(v.Name or v.name or k)
                    table.insert(out, nm)
                end
            end
        end
        if #out == 0 then
            for _, nm in ipairs(fallbackList) do table.insert(out, nm) end
        end
        table.sort(out)
        return out
    end

    local function getShopCostMultiplier()
        local vals = ReplicatedStorage:FindFirstChild("Values")
        local mult = vals and vals:FindFirstChild("globalShopCostMultiplier")
        return (mult and tonumber(mult.Value)) or 1
    end

    local function getPlayerPoints()
        local ls = lp:FindFirstChild("leaderstats")
        if ls then
            local pVal = ls:FindFirstChild("Points")
            if pVal and tonumber(pVal.Value) then return tonumber(pVal.Value) end
        end
        local pg = lp:FindFirstChild("PlayerGui")
        local shp = pg and pg:FindFirstChild("Shop")
        local main = shp and shp:FindFirstChild("Main")
        local pLbl = main and main:FindFirstChild("Points")
        if pLbl and pLbl:IsA("TextLabel") then
            local digits = tostring(pLbl.Text or ""):gsub("[^%d]", "")
            if #digits > 0 then return tonumber(digits) or 0 end
        end
        return 0
    end

    local function isToolOwned(name)
        local bp = lp:FindFirstChild("Backpack")
        local sg = lp:FindFirstChild("StarterGear")
        local char = lp.Character
        if (bp and bp:FindFirstChild(name)) or (sg and sg:FindFirstChild(name)) or (char and char:FindFirstChild(name)) then
            return true
        end
        return false
    end

    local function formatPts(n)
        local s = tostring(math.floor(math.max(0, tonumber(n) or 0)))
        local k
        while true do
            s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
            if k == 0 then break end
        end
        return s
    end

    local function getSelectedBuyEntries()
        local d = fetchShopData()
        local mult = getShopCostMultiplier()
        local list = {}
        local total = 0
        local cats = {
            { "Items", cfg.BuyItems },
            { "Weapons", cfg.BuyWeapons },
            { "Vests", cfg.BuyVests },
        }
        for _, pair in ipairs(cats) do
            local catName, map = pair[1], pair[2]
            if type(map) == "table" then
                for nm, on in pairs(map) do
                    if on == true then
                        local entry = d and d[catName] and d[catName][nm]
                        local rawPts = entry and entry.attributes and tonumber(entry.attributes.Points) or 0
                        local cost = math.floor(rawPts * mult)
                        local owned = isToolOwned(nm)
                        if not owned and entry then
                            table.insert(list, { name = nm, cat = catName, cost = cost, entry = entry })
                            total = total + cost
                        end
                    end
                end
            end
        end
        return list, total
    end

    local gbAutoShop = Tabs.Scraps:AddRightGroupbox("Auto Shop & Calculator", "ph:shopping-cart")
    local itemDrop = gbAutoShop:AddDropdown("BuyItems", {
        Values = buildShopChoices("Items", fallbackShopItems),
        Default = {}, Multi = true, AllowNull = true, Searchable = true, MaxVisibleDropdownItems = 10,
        Text = "Items",
        Tooltip = "Search & select Items to auto-buy",
        Callback = function(v)
            local m = {}
            if type(v) == "table" then
                for k, on in pairs(v) do if on == true then m[tostring(k)] = true elseif type(on) == "string" then m[on] = true end end
            end
            cfg.BuyItems = m
            if antiDebuff.updateShopCalc then antiDebuff.updateShopCalc() end
        end,
    })
    local weapDrop = gbAutoShop:AddDropdown("BuyWeapons", {
        Values = buildShopChoices("Weapons", fallbackShopWeapons),
        Default = {}, Multi = true, AllowNull = true, Searchable = true, MaxVisibleDropdownItems = 10,
        Text = "Weapons",
        Tooltip = "Search & select Weapons to auto-buy",
        Callback = function(v)
            local m = {}
            if type(v) == "table" then
                for k, on in pairs(v) do if on == true then m[tostring(k)] = true elseif type(on) == "string" then m[on] = true end end
            end
            cfg.BuyWeapons = m
            if antiDebuff.updateShopCalc then antiDebuff.updateShopCalc() end
        end,
    })
    local vestDrop = gbAutoShop:AddDropdown("BuyVests", {
        Values = buildShopChoices("Vests", fallbackShopVests),
        Default = {}, Multi = true, AllowNull = true, Searchable = true, MaxVisibleDropdownItems = 10,
        Text = "Vests",
        Tooltip = "Search & select Vests to auto-buy",
        Callback = function(v)
            local m = {}
            if type(v) == "table" then
                for k, on in pairs(v) do if on == true then m[tostring(k)] = true elseif type(on) == "string" then m[on] = true end end
            end
            cfg.BuyVests = m
            if antiDebuff.updateShopCalc then antiDebuff.updateShopCalc() end
        end,
    })
    local shopCalcLbl = gbAutoShop:AddLabel("Selected: 0 | Need: 0 P\nYou: 0 P | Missing: 0 P", true)
    gbAutoShop:AddToggle("AutoBuyTrigger", {
        Text = "Auto-Buy When Enough Points",
        Tooltip = "Works even if Auto-Farm is OFF: TPs to Shop & buys all selected items when Points >= Need",
        Default = cfg.AutoBuyTrigger,
        Callback = function(v) cfg.AutoBuyTrigger = v end,
    })
    gbAutoShop:AddToggle("StopFarmOnBuy", {
        Text = "Stop Auto-Farm On Buy",
        Tooltip = "Turns off Auto Scrap / Auto Orb when triggering Auto-Buy",
        Default = cfg.StopFarmOnBuy,
        Callback = function(v) cfg.StopFarmOnBuy = v end,
    })

    antiDebuff.updateShopCalc = function()
        local list, total = getSelectedBuyEntries()
        local pts = getPlayerPoints()
        local miss = math.max(0, total - pts)
        if shopCalcLbl then
            pcall(function()
                shopCalcLbl:SetText(string.format(
                    "Selected (unowned): <b>%d</b> | Need: <b>%s P</b>\nYou: <b>%s P</b> | Missing: <b>%s P</b>",
                    #list, formatPts(total), formatPts(pts), formatPts(miss)
                ))
            end)
        end
        return list, total, pts
    end

    antiDebuff.runShopPurchaseNow = function(forceManual)
        if antiDebuff._buyingShopNow or not RemoteMessenger then return end
        local list, total, pts = antiDebuff.updateShopCalc()
        if #list == 0 then
            if forceManual then Library:Notify("No unowned shop items selected", 3) end
            return
        end
        if not forceManual and pts < total then return end

        antiDebuff._buyingShopNow = true
        if cfg.StopFarmOnBuy then
            for _, fk in ipairs({ "AutoScraps", "AutoOrb" }) do
                if cfg[fk] then
                    cfg[fk] = false
                    if Library.Toggles and Library.Toggles[fk] then
                        pcall(function() Library.Toggles[fk]:SetValue(false) end)
                    end
                end
            end
        end

        local shopPart = workspace:FindFirstChild("shop")
        if shopPart then tpToPart(shopPart, 4) end
        task.wait(0.6)

        local boughtCount = 0
        for _, item in ipairs(list) do
            if not isToolOwned(item.name) then
                local ok, res, reason = pcall(RemoteMessenger.GetFromServer, "Buy", item.entry)
                if ok and res then
                    boughtCount = boughtCount + 1
                    Library:Notify("Bought: " .. item.name, 3)
                else
                    Library:Notify("Buy failed (" .. item.name .. "): " .. tostring(reason or "err"), 3.5)
                end
                task.wait(0.2)
            end
        end
        antiDebuff._buyingShopNow = false
        antiDebuff.updateShopCalc()
        if forceManual or boughtCount > 0 then
            Library:Notify("Auto Shop finished: bought " .. tostring(boughtCount) .. "/" .. tostring(#list), 4)
        end
    end

    gbAutoShop:AddButton({ Text = "Buy Selected Now", Tooltip = "TP to Shop and buy selected unowned items", Func = function()
        task.spawn(antiDebuff.runShopPurchaseNow, true)
    end }):AddButton({ Text = "Refresh Shop", Tooltip = "Reload live item list & prices from server", Func = function()
        antiDebuff._shopDataCache = nil
        task.spawn(function()
            itemDrop:SetValues(buildShopChoices("Items", fallbackShopItems))
            weapDrop:SetValues(buildShopChoices("Weapons", fallbackShopWeapons))
            vestDrop:SetValues(buildShopChoices("Vests", fallbackShopVests))
            antiDebuff.updateShopCalc()
            Library:Notify("Shop catalog refreshed!", 2.5)
        end)
    end })
end

-- MISC & UI TAB
do
local gbMisc = Tabs.Misc:AddLeftGroupbox("World & Visuals", "ph:sparkle")
gbMisc:AddToggle("FullBright", { Text = "FullBright", Tooltip = "Full brightness everywhere", Default = cfg.FullBright, Callback = function(v) cfg.FullBright = v end })
gbMisc:AddToggle("NoFog", { Text = "No Fog", Tooltip = "Removes fog & camera FOG sphere", Default = cfg.NoFog, Callback = function(v) cfg.NoFog = v end })
gbMisc:AddToggle("ClearBlur", { Text = "Clear Blur", Tooltip = "Removes screen blur and flash effects", Default = cfg.ClearBlur, Callback = function(v) cfg.ClearBlur = v end })
gbMisc:AddToggle("NoCamShake", { Text = "No Cam Shake", Tooltip = "Disables crosshair & camera shake", Default = cfg.NoCamShake, Callback = function(v) cfg.NoCamShake = v end })
gbMisc:AddToggle("AntiAFK", { Text = "Anti-AFK", Tooltip = "Prevents 20-minute idle kick", Default = cfg.AntiAFK, Callback = function(v) cfg.AntiAFK = v end })
gbMisc:AddButton({ Text = "Rejoin", Tooltip = "Rejoin current server", Func = function()
    TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp)
end }):AddButton({ Text = "ServerHop", Tooltip = "Join a different public server", Func = function()
    local ok, res = pcall(function()
        return HttpService:JSONDecode(game:HttpGet(
            ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId)
        ))
    end)
    if ok and res and res.data then
        for _, s in ipairs(res.data) do
            if s.id ~= game.JobId and s.playing < s.maxPlayers then
                TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, lp)
                return
            end
        end
    end
    TeleportService:Teleport(game.PlaceId, lp)
end })
gbMisc:AddToggle("LuckHunter", {
    Text = "Luck & Night Hunter",
    Tooltip = "Auto-hops public servers (with AutoExec) until Min Luck % & Max Timer match",
    Default = cfg.LuckHunter,
    Callback = function(v)
        cfg.LuckHunter = v
        if antiDebuff.saveLuckHunterState then antiDebuff.saveLuckHunterState(v) end
        if v and antiDebuff.checkAndHopLuckHunter then
            task.spawn(antiDebuff.checkAndHopLuckHunter, false)
        end
    end,
})
gbMisc:AddSlider("MinLuckPct", { Text = "Min Server Luck (%)", Tooltip = "Minimum total server+donation luck to stop hopping", Default = cfg.MinLuckPct, Min = 100, Max = 500, Rounding = 0, Callback = function(v) cfg.MinLuckPct = v end })
gbMisc:AddSlider("MaxNightTimer", { Text = "Max Timer (s)", Tooltip = "300 = any time; lower = hop unless Night or timer <= threshold", Default = cfg.MaxNightTimer, Min = 30, Max = 300, Rounding = 0, Callback = function(v) cfg.MaxNightTimer = v end })
gbMisc:AddButton({ Text = "Hop High-Luck Server", Tooltip = "Check current server and hop cleanly to search for high luck", Func = function()
    if antiDebuff.checkAndHopLuckHunter then
        task.spawn(antiDebuff.checkAndHopLuckHunter, true)
    end
end })
end

local spectateDrop, SessionLabel
do
local gbObs = Tabs.Misc:AddLeftGroupbox("Observe & Session", "ph:binoculars")
gbObs:AddToggle("Freecam", { Text = "Freecam", Tooltip = "Free camera (WASD + RMB + Shift)", Default = cfg.Freecam, Callback = function(v)
    cfg.Freecam = v
    setFreecamState(v)
    if not v then updateSpectateCamera() end
end })
gbObs:AddSlider("FreecamSpeed", { Text = "Freecam Speed", Tooltip = "Camera flight speed", Default = cfg.FreecamSpeed, Min = 10, Max = 250, Rounding = 0, Callback = function(v) cfg.FreecamSpeed = v end })
gbObs:AddToggle("SpectateBoss", { Text = "Wraith Cam", Tooltip = "Spectate active Wraith boss", Default = cfg.SpectateBoss, Callback = function(v)
    cfg.SpectateBoss = v
    updateSpectateCamera()
end })
spectateDrop = gbObs:AddDropdown("SpectatePlayer", {
    Values = getPlayerNamesList(),
    Default = 1,
    Multi = false,
    Text = "Spectate Player",
    Tooltip = "Spectate selected player",
    Callback = function(v)
        cfg.SpectatePlayer = v or "None"
        updateSpectateCamera()
    end,
})
gbObs:AddButton({ Text = "Refresh Players", Tooltip = "Refresh player list", Func = function()
    spectateDrop:SetValues(getPlayerNamesList())
end })
SessionLabel = gbObs:AddLabel("Session: 00:00 | Nights: 0\nScraps: 0 | Specials: 0 (None)", true)
gbObs:AddButton({ Text = "Reset Session", Tooltip = "Reset session counters", Func = function()
    sessionStats.startTime = os.clock()
    sessionStats.nights = 0
    sessionStats.scraps = 0
    sessionStats.specials = 0
    sessionStats.lastSpecial = "None"
end })
end

local staffRankNames = {
    [99999] = "Creator", [100] = "Co-Owner", [50] = "Developer", [45] = "Overseer",
    [40] = "StaffManager", [35] = "S.Admin", [30] = "Admin", [25] = "S.Mod",
    [20] = "Mod", [15] = "TrialMod", [10] = "Collab", [9.5] = "Modeler",
    [9] = "Animator", [8.5] = "Composer", [8] = "ConceptArtist", [7.5] = "QATester",
    [5.5] = "Artist", [5] = "ContentCreator",
}
local knownStaffIds = {}
local staffLbl = nil
local function serverHopNow()
    local ok, res = pcall(function()
        return HttpService:JSONDecode(game:HttpGet(
            ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId)
        ))
    end)
    if ok and res and res.data then
        for _, s in ipairs(res.data) do
            if s.id ~= game.JobId and s.playing < s.maxPlayers then
                TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, lp)
                return
            end
        end
    end
    TeleportService:Teleport(game.PlaceId, lp)
end

local function scanStaffPlayers(manual)
    local found = {}
    local activeIds = {}
    local newStaff = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp then
            local r1 = tonumber(p:GetAttribute("commandRank")) or 0
            local r2 = tonumber(p:GetAttribute("tempcommandRank")) or 0
            local rank = math.max(r1, r2)
            if rank > 0 then
                local rName = staffRankNames[rank] or ("Rank " .. tostring(rank))
                local entry = string.format("%s [%s]", p.Name, rName)
                table.insert(found, entry)
                activeIds[p.UserId] = true
                if not knownStaffIds[p.UserId] then
                    knownStaffIds[p.UserId] = true
                    table.insert(newStaff, entry)
                end
            end
        end
    end
    for uid in pairs(knownStaffIds) do
        if not activeIds[uid] then knownStaffIds[uid] = nil end
    end
    if staffLbl then
        pcall(function()
            staffLbl:SetText(#found > 0 and ("Staff on server:\n" .. table.concat(found, "\n")) or "Staff on server: None")
        end)
    end
    if manual then
        Library:Notify(#found > 0 and ("Staff detected: " .. table.concat(found, ", ")) or "No staff detected on server.", 5)
    elseif #newStaff > 0 and cfg.StaffDetector then
        local msg = "STAFF DETECTED: " .. table.concat(newStaff, ", ")
        Library:Notify(msg, 7)
        if cfg.TgNotify then
            tgSendRaw("⚠️ <b>[THE WRAITH] " .. msg .. "</b>", false)
        end
        if cfg.StaffLegitSwitch and antiDebuff.triggerLegitSwitch then
            antiDebuff.triggerLegitSwitch(true)
        end
        if cfg.StaffAutoHop then
            task.delay(0.5, serverHopNow)
        end
    end
end

do
local gbStaff = Tabs.Misc:AddLeftGroupbox("Staff Detector", "ph:shield-warning")
gbStaff:AddToggle("StaffDetector", {
    Text = "Staff / Admin Detector",
    Tooltip = "Alerts via UI & Telegram when staff (commandRank > 0) joins",
    Default = cfg.StaffDetector,
    Callback = function(v)
        cfg.StaffDetector = v
        if v then scanStaffPlayers(false) end
    end,
})
gbStaff:AddToggle("StaffAutoHop", {
    Text = "Auto-Hop on Staff",
    Tooltip = "Automatically ServerHop when staff is detected",
    Default = cfg.StaffAutoHop,
    Callback = function(v) cfg.StaffAutoHop = v end,
})
gbStaff:AddToggle("StaffLegitSwitch", {
    Text = "Auto-Legit on Staff",
    Tooltip = "Switches to stealth legit profile (disables ESP/Fly/high KillAura) when staff joins",
    Default = cfg.StaffLegitSwitch,
    Callback = function(v) cfg.StaffLegitSwitch = v end,
})
staffLbl = gbStaff:AddLabel("Staff on server: None", true)
gbStaff:AddButton({ Text = "Scan Staff Now", Tooltip = "Check current server for staff", Func = function() scanStaffPlayers(true) end })
    :AddButton({ Text = "Legit Switch", Tooltip = "Instantly switch to stealth legit profile", Func = function()
        if antiDebuff.triggerLegitSwitch then antiDebuff.triggerLegitSwitch(false) end
    end })
end

-- === LUCK & NIGHT HUNTER PERSISTENCE + HOPPER + LEGIT STEALTH ===
do
    local LUCK_FILE = "PuzishHub/wraith/luck_hunter.json"
    local visitedJobs = {}
    local hoppingNow = false

    local function readLuckFile()
        if not (isfile and readfile and isfile(LUCK_FILE)) then return nil end
        local ok, data = pcall(function() return HttpService:JSONDecode(readfile(LUCK_FILE)) end)
        return ok and type(data) == "table" and data or nil
    end

    local function writeLuckFile(activeFlag)
        if not writefile then return end
        pcall(function()
            local list = {}
            for _, j in ipairs(visitedJobs) do table.insert(list, j) end
            writefile(LUCK_FILE, HttpService:JSONEncode({
                active = activeFlag == true,
                minLuck = tonumber(cfg.MinLuckPct) or 200,
                maxTimer = tonumber(cfg.MaxNightTimer) or 300,
                visited = list,
            }))
        end)
    end

    antiDebuff.saveLuckHunterState = function(activeFlag)
        writeLuckFile(activeFlag)
    end

    local function serverHopFresh()
        if hoppingNow then return end
        hoppingNow = true
        table.insert(visitedJobs, game.JobId)
        while #visitedJobs > 20 do table.remove(visitedJobs, 1) end
        writeLuckFile(true)

        local seen = {}
        for _, j in ipairs(visitedJobs) do seen[j] = true end
        local ok, res = pcall(function()
            return HttpService:JSONDecode(game:HttpGet(
                ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId)
            ))
        end)
        if ok and type(res) == "table" and type(res.data) == "table" then
            for _, s in ipairs(res.data) do
                if s.id and s.id ~= game.JobId and not seen[s.id] and (tonumber(s.playing) or 0) < (tonumber(s.maxPlayers) or 0) then
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, lp)
                    return
                end
            end
        end
        serverHopNow()
    end

    antiDebuff.checkAndHopLuckHunter = function(forceManual)
        if not alive then return end
        local s = getGameSnapshot()
        local minL = tonumber(cfg.MinLuckPct) or 200
        local maxT = tonumber(cfg.MaxNightTimer) or 300
        local luckOk = (s.totalLuckPct >= minL)
        local timeOk = (maxT >= 300) or (s.phase == "Night") or (s.curTime <= maxT)

        if luckOk and timeOk then
            cfg.LuckHunter = false
            writeLuckFile(false)
            if Library and Library.Toggles and Library.Toggles.LuckHunter then
                pcall(function() Library.Toggles.LuckHunter:SetValue(false) end)
            end
            local msg = string.format("Luck Hunter match: Luck %d%% | %s (%ds)", s.totalLuckPct, s.phase, s.curTime)
            Library:Notify(msg, 6)
            if cfg.TgNotify then
                tgSendRaw("🍀 <b>[THE WRAITH] " .. msg .. "</b>", false, buildTgControlMarkup())
            end
            return true
        end

        if forceManual or cfg.LuckHunter then
            Library:Notify(string.format("Luck %d%% < %d%% or timer %ds > %ds -> hopping...", s.totalLuckPct, minL, s.curTime, maxT), 3)
            task.wait(1.2)
            if cfg.LuckHunter or forceManual then
                serverHopFresh()
            end
        end
        return false
    end

    task.spawn(function()
        local saved = readLuckFile()
        if saved and saved.active == true then
            if type(saved.visited) == "table" then visitedJobs = saved.visited end
            cfg.LuckHunter = true
            if tonumber(saved.minLuck) then cfg.MinLuckPct = tonumber(saved.minLuck) end
            if tonumber(saved.maxTimer) then cfg.MaxNightTimer = tonumber(saved.maxTimer) end
            task.wait(2.5)
            if Library and Library.Toggles and Library.Toggles.LuckHunter then
                pcall(function() Library.Toggles.LuckHunter:SetValue(true) end)
            end
            if Library and Library.Options then
                if Library.Options.MinLuckPct then pcall(function() Library.Options.MinLuckPct:SetValue(cfg.MinLuckPct) end) end
                if Library.Options.MaxNightTimer then pcall(function() Library.Options.MaxNightTimer:SetValue(cfg.MaxNightTimer) end) end
            end
            antiDebuff.checkAndHopLuckHunter(false)
        end
    end)

    antiDebuff.triggerLegitSwitch = function(fromStaff)
        local stealthDisable = {
            "Fly", "Noclip", "SpeedEnabled", "JumpEnabled", "ClickTP", "InfJump", "Freecam",
            "WraithESP", "WraithBoxESP", "WraithTracers", "WraithRGB", "TPWarningESP",
            "PlayerESP", "PlayerBoxESP", "PlayerTracers", "PlayerRGB",
            "ScrapESP", "ScrapBoxESP", "ScrapTracers", "ScrapRGB",
            "GiftESP", "GiftBoxESP", "GiftTracers", "GiftRGB",
            "OrbESP", "OrbBoxESP", "OrbTracers", "OrbRGB",
            "AutoScraps", "AutoOrb", "AutoPutOrb", "AutoLoot",
            "AutoSkipDay", "AutoKillWraith", "AutoAssist", "AutoEvade", "FastMelee",
            "Multishot", "SilentAim", "LuckHunter", "AutoOrbitWraith", "AutoStunHumanoidPSR",
            "AutoParry", "AutoHealOrb", "AutoHealDrinks", "AutoBuyTrigger",
        }
        for _, key in ipairs(stealthDisable) do
            if cfg[key] ~= nil then cfg[key] = false end
            local tog = Library and Library.Toggles and Library.Toggles[key]
            if tog and type(tog.SetValue) == "function" then
                pcall(function() if tog.Value ~= false then tog:SetValue(false) end end)
            end
        end
        cfg.MeleeRate = 6
        if Options and Options.MeleeRate and type(Options.MeleeRate.SetValue) == "function" then
            pcall(function() Options.MeleeRate:SetValue(6) end)
        end
        writeLuckFile(false)
        pcall(setFlyState, false)
        pcall(setNoclipState, false)
        pcall(setFreecamState, false)
        pcall(clearTPWarnings)
        pcall(clearOrbESP)
        if antiDebuff.clearWraithOverlay then pcall(antiDebuff.clearWraithOverlay) end
        if antiDebuff.clearWraithHighlights then pcall(antiDebuff.clearWraithHighlights) end
        if antiDebuff.saveLuckHunterState then pcall(antiDebuff.saveLuckHunterState, false) end
        local _, hum = getChar()
        if hum then
            hum.WalkSpeed = 16
            hum.JumpPower = 50
        end
        Library:Notify(fromStaff and "Staff joined -> Switched to Stealth Legit profile!" or "Stealth Legit Mode enabled!", 4)
    end
end

task.spawn(function()
    while alive do
        task.wait(2.5)
        if not alive then break end
        if cfg.StaffDetector then
            scanStaffPlayers(false)
        end
    end
end)

do
local gbMenuFx = Tabs.Misc:AddRightGroupbox("Menu & Effects", "ph:sliders-horizontal")
local legacyNotifyMap = { Left = "TopLeft", Right = "TopRight" }
local notifySideDrop = gbMenuFx:AddDropdown("NotificationSide", {
    Values = { "TopLeft", "TopRight", "BottomLeft", "BottomRight" },
    Default = "TopRight",
    Text = "Notification Side",
    Callback = function(val)
        if Library.SetNotifySide then
            Library:SetNotifySide(legacyNotifyMap[val] or val)
        end
    end,
})
local origNotifySetValue = notifySideDrop.SetValue
notifySideDrop.SetValue = function(self, val)
    return origNotifySetValue(self, legacyNotifyMap[val] or val)
end

gbMenuFx:AddSlider("UIVolume", { Text = "UI Volume", Default = 1, Min = 0, Max = 1, Rounding = 2 })
gbMenuFx:AddDivider({ Text = "Menu Effects" })
gbMenuFx:AddToggle("MenuBlur", { Text = "Blur Behind Menu", Default = true })
gbMenuFx:AddToggle("MenuSnow", { Text = "Snowflakes", Default = true })
gbMenuFx:AddToggle("TypewriterSounds", { Text = "Typewriter Sounds", Default = true })
gbMenuFx:AddDropdown("TypewriterSoundChoice", {
    Values = { "Soft Tap", "Laptop", "Keycap", "Mechanical", "Terminal" },
    Default = "Soft Tap",
    Text = "Typewriter Sound",
})
gbMenuFx:AddToggle("ClickSounds", { Text = "Click Sounds", Default = true })
gbMenuFx:AddDivider({ Text = "Keybind Menu" })
gbMenuFx:AddToggle("KeybindMenuOpen", {
    Text = "Show Keybinds",
    Default = Library.KeybindFrame and Library.KeybindFrame.Visible or false,
    Callback = function(visible)
        if Library.KeybindFrame then Library.KeybindFrame.Visible = visible end
    end,
})
gbMenuFx:AddToggle("CustomCursor", {
    Text = "Custom Cursor",
    Default = false,
    Callback = function(v) Library.ShowCustomCursor = v end,
})

local SoundService = game:GetService("SoundService")
local menuFxGui = Instance.new("ScreenGui")
menuFxGui.Name = "PuzishMenuFx"
menuFxGui.IgnoreGuiInset = true
menuFxGui.ResetOnSpawn = false
menuFxGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
menuFxGui.DisplayOrder = (Library.ScreenGui and Library.ScreenGui.DisplayOrder or 100) - 1
menuFxGui.Enabled = false
menuFxGui.Parent = (Library.ScreenGui and Library.ScreenGui.Parent) or guiParent

local snowTintFrame = Instance.new("Frame")
snowTintFrame.Name = "Tint"
snowTintFrame.BorderSizePixel = 0
snowTintFrame.BackgroundTransparency = 1
snowTintFrame.Size = UDim2.new(1, 0, 1, 0)
snowTintFrame.Parent = menuFxGui

local menuBlur = Instance.new("BlurEffect")
menuBlur.Name = "PuzishMenuBlur"
menuBlur.Size = 0
menuBlur.Enabled = false
menuBlur.Parent = Lighting

local snowIcon = Library.GetIcon and Library:GetIcon("snowflake") or nil
local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
local flakes = {}
for i = 1, 36 do
    local sz = math.random(9, 19)
    local img = Instance.new("ImageLabel")
    img.Name = "Flake"
    img.BackgroundTransparency = 1
    img.AnchorPoint = Vector2.new(0.5, 0.5)
    img.Size = UDim2.fromOffset(sz, sz)
    img.ImageColor3 = Color3.new(1, 1, 1)
    if snowIcon then
        img.Image = snowIcon.Url
        img.ImageRectOffset = snowIcon.ImageRectOffset
        img.ImageRectSize = snowIcon.ImageRectSize
    else
        img.BackgroundColor3 = Color3.new(1, 1, 1)
        img.BackgroundTransparency = 0.25
        Instance.new("UICorner", img).CornerRadius = UDim.new(1, 0)
    end
    img.Parent = menuFxGui
    flakes[i] = {
        gui = img,
        x = math.random() * vp.X,
        y = math.random() * vp.Y,
        speed = math.random(35, 90),
        sway = math.random(8, 26),
        freq = 0.6 + math.random() * 1.2,
        phase = math.random() * math.pi * 2,
        spin = (math.random() - 0.5) * 90,
        base = 0.18 + math.random() * 0.45,
    }
end

local typewriterIds = {
    ["Soft Tap"] = 9113142220,
    Laptop = 9113140784,
    Keycap = 99381679014350,
    Mechanical = 134118397503452,
    Terminal = 79419912895902,
}
local function makeFxSound(name, id)
    local s = Instance.new("Sound")
    s.Name = name
    s.SoundId = "rbxassetid://" .. tostring(id)
    s.Volume = 0
    s.Parent = SoundService
    return s
end
local typePool = {}
for i = 1, 6 do
    typePool[i] = makeFxSound("PuzishTypeSound" .. i, typewriterIds["Soft Tap"])
end
local clickSound = makeFxSound("PuzishClickSound", 6895079853)
local typePreload = {}
for k, id in pairs(typewriterIds) do
    typePreload[k] = makeFxSound("PuzishTypePreload" .. k:gsub("%s", ""), id)
end
task.spawn(function()
    local list = { clickSound }
    for _, s in ipairs(typePool) do table.insert(list, s) end
    for _, s in pairs(typePreload) do table.insert(list, s) end
    pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
end)

local function getUiVol()
    return (Options and Options.UIVolume and Options.UIVolume.Value) or 1
end
local function applyTypeSoundChoice()
    local id = Options and Options.TypewriterSoundChoice and typewriterIds[Options.TypewriterSoundChoice.Value] or typewriterIds["Soft Tap"]
    for _, s in ipairs(typePool) do s.SoundId = "rbxassetid://" .. tostring(id) end
end
local typeIdx = 0
local function playTypeClick()
    typeIdx = (typeIdx % #typePool) + 1
    local s = typePool[typeIdx]
    s.Volume = 0.3 * getUiVol()
    s.PlaybackSpeed = 0.88 + math.random() * 0.14
    s.TimePosition = 0
    s:Play()
end
if Options.TypewriterSoundChoice then
    Options.TypewriterSoundChoice:OnChanged(function()
        applyTypeSoundChoice()
        if Library.Toggles.TypewriterSounds and Library.Toggles.TypewriterSounds.Value then
            playTypeClick()
        end
    end)
end

local hookedBtns = setmetatable({}, { __mode = "k" })
local function hookBtnSound(inst)
    if inst:IsA("GuiButton") and not hookedBtns[inst] then
        hookedBtns[inst] = inst.Activated:Connect(function()
            if Library.Toggles and Library.Toggles.ClickSounds and Library.Toggles.ClickSounds.Value then
                clickSound.Volume = 0.5 * getUiVol()
                clickSound.TimePosition = 0
                clickSound:Play()
            end
        end)
    end
end
if Library.ScreenGui then
    for _, d in ipairs(Library.ScreenGui:GetDescendants()) do hookBtnSound(d) end
    track(Library.ScreenGui.DescendantAdded:Connect(hookBtnSound))
end

local fxBlend = 0
local snowClock = 0
local settledOff = false
track(RunService.RenderStepped:Connect(function(dt)
    if not alive or Library.Unloaded then return end
    local wantOpen = Library.Toggled == true and not Library.Unloaded
    if settledOff and not wantOpen then return end
    settledOff = false
    local target = wantOpen and 1 or 0
    fxBlend = fxBlend + (target - fxBlend) * math.min(1, dt * 9)
    if math.abs(target - fxBlend) < 0.005 then
        fxBlend = target
        if not wantOpen then settledOff = true end
    end
    if fxBlend <= 0 then
        menuFxGui.Enabled = false
        menuBlur.Enabled = false
        return
    end
    menuFxGui.Enabled = true
    local useBlur = Library.Toggles and Library.Toggles.MenuBlur and Library.Toggles.MenuBlur.Value
    local useSnow = Library.Toggles and Library.Toggles.MenuSnow and Library.Toggles.MenuSnow.Value
    menuBlur.Enabled = (useBlur == true)
    menuBlur.Size = 22 * fxBlend
    snowTintFrame.BackgroundColor3 = (Library.Scheme and Library.Scheme.BackgroundColor or Color3.fromRGB(10, 28, 69)):Lerp(Color3.new(0, 0, 0), 0.3)
    snowTintFrame.BackgroundTransparency = useBlur and (1 - 0.55 * fxBlend) or 1

    if useSnow then
        snowClock += dt
        if workspace.CurrentCamera then vp = workspace.CurrentCamera.ViewportSize end
        for _, fl in ipairs(flakes) do
            fl.y += fl.speed * dt
            if fl.y > vp.Y + 24 then
                fl.y = -24
                fl.x = math.random() * vp.X
            end
            fl.gui.Visible = true
            fl.gui.Position = UDim2.fromOffset(fl.x + math.sin(snowClock * fl.freq + fl.phase) * fl.sway, fl.y)
            fl.gui.Rotation = snowClock * fl.spin
            fl.gui.ImageTransparency = 1 - fxBlend * (1 - fl.base)
            if not snowIcon then fl.gui.BackgroundTransparency = fl.gui.ImageTransparency end
        end
    else
        for _, fl in ipairs(flakes) do fl.gui.Visible = false end
    end
end))

antiDebuff.cleanupMenuFx = function()
    pcall(function() menuFxGui:Destroy() end)
    pcall(function() menuBlur:Destroy() end)
    for _, s in ipairs(typePool) do pcall(function() s:Destroy() end) end
    for _, s in pairs(typePreload) do pcall(function() s:Destroy() end) end
    pcall(function() clickSound:Destroy() end)
end
end

do
local gbMenu = Tabs.Misc:AddRightGroupbox("Menu & Unload", "ph:layout")
gbMenu:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", {
    Default = "Insert",
    NoUI = true,
    Text = "Menu keybind",
})
Library.ToggleKeybind = Options.MenuKeybind
gbMenu:AddLabel("Panic bind"):AddKeyPicker("PanicKeybind", {
    Default = "None",
    Mode = "Press",
    NoUI = false,
    Text = "Panic Mode",
    Callback = function()
        if alive and antiDebuff.triggerPanicMode then
            antiDebuff.triggerPanicMode()
        end
    end,
})
gbMenu:AddButton({ Text = "Panic Mode", Tooltip = "Instantly disables every active feature", Risky = true, Func = function()
    if antiDebuff.triggerPanicMode then
        antiDebuff.triggerPanicMode()
    end
end })
gbMenu:AddButton({ Text = "Unload Hub", Tooltip = "Unloads hub UI and restores all hooks", Risky = true, Func = function()
    if type(Window.AddDialog) == "function" then
        Window:AddDialog("PuzishUnloadConfirm", {
            Title = "Unload Hub",
            Description = "Unload Puzish Hub and restore all game hooks?",
            AutoDismiss = true,
            OutsideClickDismiss = true,
            FooterButtons = {
                Cancel = { Title = "Cancel", Variant = "Ghost", Order = 1, Callback = function() end },
                Unload = { Title = "Unload", Variant = "Destructive", Order = 2, Callback = function() Library:Unload() end },
            },
        })
    else
        Library:Unload()
    end
end })
end

local function saveTgNotifyFile()
    if not writefile then return end
    pcall(function()
        if isfolder and makefolder then
            if not isfolder("PuzishHub") then makefolder("PuzishHub") end
            if not isfolder("PuzishHub/wraith") then makefolder("PuzishHub/wraith") end
        end
        writefile(TG_NOTIFY_FILE, HttpService:JSONEncode({
            enabled = cfg.TgNotify,
            token = cfg.TgBotToken,
            chatId = cfg.TgChatId,
        }))
    end)
end

do
local gbTg = Tabs.Misc:AddRightGroupbox("Telegram Alert", "ph:paper-plane-tilt")
gbTg:AddToggle("TgNotify", {
    Text = "TG Rare Hour Ping",
    Tooltip = "Telegram alerts on SR / PSR / GSR / SSR + bot commands",
    Default = cfg.TgNotify,
    Callback = function(v)
        cfg.TgNotify = v
        saveTgNotifyFile()
    end,
})
gbTg:AddInput("TgBotToken", {
    Default = "",
    Numeric = false,
    Finished = false,
    Text = "Bot Token",
    Tooltip = "Telegram bot token from @BotFather",
    Placeholder = "123456789:AAH...",
    Callback = function(v)
        cfg.TgBotToken = tostring(v or "")
        saveTgNotifyFile()
    end,
})
gbTg:AddInput("TgChatId", {
    Default = "",
    Numeric = false,
    Finished = false,
    Text = "Chat ID",
    Tooltip = "Your Telegram Chat ID (from @userinfobot)",
    Placeholder = "123456789",
    Callback = function(v)
        cfg.TgChatId = tostring(v or "")
        saveTgNotifyFile()
    end,
})
gbTg:AddButton({
    Text = "Test TG Ping",
    Tooltip = "Send a test message to Telegram",
    Func = function()
        sendTelegramAlert("TEST", true)
    end,
})
end

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
ThemeManager:SetFolder("PuzishHub")
SaveManager:SetFolder("PuzishHub/wraith")
SaveManager:BuildFolderTree()
SaveManager:BuildConfigSection(Tabs.Misc, "ph:folder-cog")
ThemeManager:ApplyToTab(Tabs.Misc, "ph:palette")

local function saveMenuBindFile()
    if not writefile or not Options.MenuKeybind then return end
    pcall(function()
        if isfolder and makefolder then
            if not isfolder("PuzishHub") then makefolder("PuzishHub") end
            if not isfolder("PuzishHub/wraith") then makefolder("PuzishHub/wraith") end
        end
        writefile(MENU_BIND_FILE, HttpService:JSONEncode({
            key = Options.MenuKeybind.Value,
            mode = Options.MenuKeybind.Mode or "Toggle",
            modifiers = Options.MenuKeybind.Modifiers,
        }))
    end)
end

if isfile and readfile and isfile(MENU_BIND_FILE) then
    pcall(function()
        local data = HttpService:JSONDecode(readfile(MENU_BIND_FILE))
        if type(data) == "table" and data.key then
            Options.MenuKeybind:SetValue({ data.key, data.mode or "Toggle", data.modifiers })
        end
    end)
end

if isfile and readfile and isfile(TG_NOTIFY_FILE) then
    pcall(function()
        local data = HttpService:JSONDecode(readfile(TG_NOTIFY_FILE))
        if type(data) == "table" then
            if data.token and Options.TgBotToken then
                cfg.TgBotToken = tostring(data.token)
                Options.TgBotToken:SetValue(cfg.TgBotToken)
            end
            if data.chatId and Options.TgChatId then
                cfg.TgChatId = tostring(data.chatId)
                Options.TgChatId:SetValue(cfg.TgChatId)
            end
            if data.enabled ~= nil and Library.Toggles and Library.Toggles.TgNotify then
                cfg.TgNotify = data.enabled == true
                Library.Toggles.TgNotify:SetValue(cfg.TgNotify)
            end
        end
    end)
end

SaveManager:LoadAutoloadConfig()

if Options.MenuKeybind and Options.MenuKeybind.OnChanged then
    Options.MenuKeybind:OnChanged(function()
        saveMenuBindFile()
    end)
end

for _, bindIdx in ipairs({ "MeleeAuraKeybind", "AutoAssistKeybind", "AutoKillWraithKeybind", "PanicKeybind" }) do
    local opt = Options[bindIdx]
    if opt and opt.OnChanged then
        opt:OnChanged(function()
            if antiDebuff.updateHomeBinds then antiDebuff.updateHomeBinds() end
        end)
    end
end
if antiDebuff.updateHomeBinds then antiDebuff.updateHomeBinds() end

-- === TELEGRAM BOT COMMAND POLLER (/start, /pity, /weather, /scraps, /status) ===
task.spawn(function()
    local httpRequest = request or http_request or (syn and syn.request) or (fluxus and fluxus.request)
    if not httpRequest then return end
    local offset = 0
    local commandsRegisteredFor = ""
    while alive do
        task.wait(2.5)
        if not alive then break end
        if cfg.TgNotify then
            local token = tostring(cfg.TgBotToken or ""):gsub("^%s+", ""):gsub("%s+$", "")
            local chatId = tostring(cfg.TgChatId or ""):gsub("^%s+", ""):gsub("%s+$", "")
            if token ~= "" and chatId ~= "" then
                if commandsRegisteredFor ~= token then
                    commandsRegisteredFor = token
                    pcall(httpRequest, {
                        Url = "https://api.telegram.org/bot" .. token .. "/setMyCommands",
                        Method = "POST",
                        Headers = { ["Content-Type"] = "application/json" },
                        Body = HttpService:JSONEncode({
                            commands = {
                                { command = "start", description = "Full server, pity & session info" },
                                { command = "pity", description = "GSR / PSR / SR pity counters" },
                                { command = "weather", description = "Weather, mode & time of day" },
                                { command = "scraps", description = "Active map scraps & session total" },
                                { command = "screen", description = "Send PC screenshot to bot" },
                                { command = "app", description = "Open live Mini App (Roblox + Hub)" },
                                { command = "status", description = "Full status (same as /start)" },
                            },
                        }),
                    })
                end

                local ok, res = pcall(httpRequest, {
                    Url = string.format("https://api.telegram.org/bot%s/getUpdates?offset=%d&timeout=0", token, offset),
                    Method = "GET",
                })
                if ok and type(res) == "table" and res.StatusCode == 200 and type(res.Body) == "string" then
                    local okDec, data = pcall(HttpService.JSONDecode, HttpService, res.Body)
                    if okDec and type(data) == "table" and data.ok and type(data.result) == "table" then
                        for _, upd in ipairs(data.result) do
                            if type(upd.update_id) == "number" and upd.update_id >= offset then
                                offset = upd.update_id + 1
                            end
                            local msg = upd.message
                            if type(msg) == "table" and msg.chat and tostring(msg.chat.id) == chatId and type(msg.text) == "string" then
                                local cmd = string.lower(string.match(msg.text, "^(/[%w_]+)") or "")
                                if cmd == "/start" or cmd == "/status" or cmd == "/info" or cmd == "/help" then
                                    tgSendRaw(buildFullTgInfoText("📊 <b>[THE WRAITH] STATUS</b>"), false, buildTgControlMarkup())
                                elseif cmd == "/pity" then
                                    tgSendRaw(string.format(
                                        "🎯 <b>[THE WRAITH] PITY</b>\nGSR: <b>%s</b> / 75\nPSR: <b>%s</b> / 50\nSR: <b>%s</b> / 20\nLast Special: <code>%s</code> (%d this session)",
                                        tostring(pityCounts.GSR or "?"),
                                        tostring(pityCounts.PSR or "?"),
                                        tostring(pityCounts.SR or "?"),
                                        tostring(sessionStats.lastSpecial),
                                        sessionStats.specials
                                    ), false, buildTgControlMarkup())
                                elseif cmd == "/weather" then
                                    local s = getGameSnapshot()
                                    tgSendRaw(string.format(
                                        "🌦 <b>[THE WRAITH] WEATHER & TIME</b>\nWeather: <code>%s</code>\nMode: <code>%s</code>\nPhase: <code>%s (%ds)</code>",
                                        s.weather, s.mode, s.phase, s.curTime
                                    ), false, buildTgControlMarkup())
                                elseif cmd == "/scraps" then
                                    local items = getAllScrapAndLootItems()
                                    tgSendRaw(string.format(
                                        "💎 <b>[THE WRAITH] SCRAPS</b>\nOn map now: <b>%d</b>\nCollected this session: <b>%d</b>",
                                        #items, sessionStats.scraps
                                    ), false, buildTgControlMarkup())
                                elseif cmd == "/app" then
                                    local url = type(antiDebuff) == "table" and antiDebuff.miniAppUrl or nil
                                    if type(url) == "string" and url:sub(1, 8) == "https://" then
                                        tgSendRaw("📱 <b>Live Mini App Ready</b>\nTap the button below to stream Roblox and control Puzish Hub:", false, buildTgControlMarkup())
                                    else
                                        tgSendRaw("⚠️ Tunnel URL is not ready yet. Start <code>tg_screen_helper\\start_screen_helper.bat</code> on PC.", false, buildTgControlMarkup())
                                    end
                                elseif cmd == "/screen" then
                                    task.spawn(function()
                                        local s = getGameSnapshot()
                                        local caption = string.format("📸 <b>THE WRAITH</b> | %s | %s (%ds)", s.mode, s.phase, s.curTime)
                                        local okScr, resScr = pcall(httpRequest, {
                                            Url = "http://127.0.0.1:17890/screen",
                                            Method = "POST",
                                            Headers = { ["Content-Type"] = "application/json" },
                                            Body = HttpService:JSONEncode({
                                                token = token,
                                                chat_id = chatId,
                                                caption = caption,
                                                reply_markup = buildTgControlMarkup(),
                                            }),
                                        })
                                        if not (okScr and type(resScr) == "table" and resScr.StatusCode == 200) then
                                            tgSendRaw("⚠️ Screen helper is not running on PC (start <code>start_screen_helper.bat</code>)", false, buildTgControlMarkup())
                                        end
                                    end)
                                end
                            end

                            local cq = upd.callback_query
                            if type(cq) == "table" and cq.message and cq.message.chat and tostring(cq.message.chat.id) == chatId then
                                local cbData = tostring(cq.data or "")
                                local answerText = nil
                                if cbData == "toggle_scraps" then
                                    local newVal = not cfg.AutoScraps
                                    cfg.AutoScraps = newVal
                                    if Library and Library.Toggles and Library.Toggles.AutoScraps then
                                        pcall(function() Library.Toggles.AutoScraps:SetValue(newVal) end)
                                    end
                                    answerText = "Auto Scraps: " .. (newVal and "ON" or "OFF")
                                elseif cbData == "toggle_assist" then
                                    local newVal = not cfg.AutoAssist
                                    cfg.AutoAssist = newVal
                                    if Library and Library.Toggles and Library.Toggles.AutoAssist then
                                        pcall(function() Library.Toggles.AutoAssist:SetValue(newVal) end)
                                    end
                                    answerText = "Auto Assist: " .. (newVal and "ON" or "OFF")
                                elseif cbData == "take_screen" then
                                    pcall(httpRequest, {
                                        Url = "https://api.telegram.org/bot" .. token .. "/answerCallbackQuery",
                                        Method = "POST",
                                        Headers = { ["Content-Type"] = "application/json" },
                                        Body = HttpService:JSONEncode({
                                            callback_query_id = cq.id,
                                            text = "Taking screenshot...",
                                        }),
                                    })
                                    task.spawn(function()
                                        local s = getGameSnapshot()
                                        local caption = string.format("📸 <b>THE WRAITH</b> | %s | %s (%ds)", s.mode, s.phase, s.curTime)
                                        local okScr, resScr = pcall(httpRequest, {
                                            Url = "http://127.0.0.1:17890/screen",
                                            Method = "POST",
                                            Headers = { ["Content-Type"] = "application/json" },
                                            Body = HttpService:JSONEncode({
                                                token = token,
                                                chat_id = chatId,
                                                caption = caption,
                                                reply_markup = buildTgControlMarkup(),
                                            }),
                                        })
                                        if not (okScr and type(resScr) == "table" and resScr.StatusCode == 200) then
                                            tgSendRaw("⚠️ Screen helper is not running on PC (start <code>start_screen_helper.bat</code>)", false, buildTgControlMarkup())
                                        end
                                    end)
                                end
                                if answerText then
                                    pcall(httpRequest, {
                                        Url = "https://api.telegram.org/bot" .. token .. "/answerCallbackQuery",
                                        Method = "POST",
                                        Headers = { ["Content-Type"] = "application/json" },
                                        Body = HttpService:JSONEncode({
                                            callback_query_id = cq.id,
                                            text = answerText,
                                        }),
                                    })
                                    if cq.message.photo then
                                        pcall(httpRequest, {
                                            Url = "https://api.telegram.org/bot" .. token .. "/editMessageCaption",
                                            Method = "POST",
                                            Headers = { ["Content-Type"] = "application/json" },
                                            Body = HttpService:JSONEncode({
                                                chat_id = chatId,
                                                message_id = cq.message.message_id,
                                                caption = buildFullTgInfoText("📸 <b>[THE WRAITH]</b>"),
                                                parse_mode = "HTML",
                                                reply_markup = buildTgControlMarkup(),
                                            }),
                                        })
                                    else
                                        pcall(httpRequest, {
                                            Url = "https://api.telegram.org/bot" .. token .. "/editMessageText",
                                            Method = "POST",
                                            Headers = { ["Content-Type"] = "application/json" },
                                            Body = HttpService:JSONEncode({
                                                chat_id = chatId,
                                                message_id = cq.message.message_id,
                                                text = buildFullTgInfoText("📊 <b>[THE WRAITH] STATUS</b>"),
                                                parse_mode = "HTML",
                                                reply_markup = buildTgControlMarkup(),
                                            }),
                                        })
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end)

-- === SERVER PRESENCE BEACON (PUBLIC -> OWNER TRACKER) ===
do
    local httpRequest = request or http_request or (http and http.request) or (syn and syn.request) or (fluxus and fluxus.request)
    local function getBeaconTopic()
        local rawJob = (game.JobId and game.JobId ~= "") and game.JobId or "studio"
        return "puzishwraith_" .. rawJob:gsub("[^%w]", ""):sub(1, 24), rawJob
    end
    local function sendPublicBeacon(isGoodbye)
        if not httpRequest then return false end
        local topic, rawJob = getBeaconTopic()
        local ok, res = pcall(httpRequest, {
            Url = "https://ntfy.sh/" .. topic,
            Method = "POST",
            Headers = {
                ["Content-Type"] = "text/plain",
                ["Accept"] = "application/json",
            },
            Body = HttpService:JSONEncode({
                r = "user",
                u = lp.UserId,
                n = lp.Name,
                j = rawJob,
                g = isGoodbye == true or nil,
            }),
        })
        if not ok then
            antiDebuff._lastBeaconOk = false
            antiDebuff._lastBeaconErr = tostring(res)
            return false
        end
        local sc = type(res) == "table" and tonumber(res.StatusCode or res.status_code) or nil
        local good = (sc == nil and type(res) == "table" and res.Success == true) or (sc ~= nil and sc >= 200 and sc < 300)
        antiDebuff._lastBeaconOk = good
        antiDebuff._lastBeaconErr = good and "" or ("HTTP " .. tostring(sc or "err"))
        return good
    end
    antiDebuff.sendPresenceBeacon = sendPublicBeacon
    if httpRequest then
        task.spawn(function()
            local jWait = os.clock() + 4
            while alive and (not game.JobId or game.JobId == "") and os.clock() < jWait do
                task.wait(0.25)
            end
            while alive do
                local sent = sendPublicBeacon(false)
                local waitSec = sent and 25 or 4
                local elapsed = 0
                while alive and elapsed < waitSec do
                    task.wait(1)
                    elapsed += 1
                end
            end
        end)
    end
end

-- === TELEGRAM MINI APP TWO-WAY HUB SYNC (PUBLIC) ===
do
    local httpRequest = request or http_request or (syn and syn.request) or (fluxus and fluxus.request)
    if httpRequest then
        local miniAppSchema = {
            tabs = {
                {
                    id = "survival",
                    title = "Survival",
                    groups = {
                        {
                            title = "Survivability & Gear",
                            items = {
                                { kind = "toggle", id = "InfStamina", text = "Inf Stamina" },
                                { kind = "toggle", id = "InfBatteries", text = "Inf NV Batteries" },
                                { kind = "toggle", id = "NVUpgrade", text = "NV Upgrade (1000m)" },
                                { kind = "toggle", id = "LanternDarkeyeUpgrade", text = "Lantern & Darkeye+" },
                                { kind = "toggle", id = "NoCooldowns", text = "No Cooldowns" },
                                { kind = "toggle", id = "AntiDebuff", text = "Anti-Debuffs" },
                                { kind = "toggle", id = "AntiHealSlow", text = "Anti-Heal Slowdown" },
                                { kind = "toggle", id = "AntiCamLockUI", text = "Anti-CamLock & UI Hide" },
                                { kind = "toggle", id = "NoJumpCD", text = "No Jump CD" },
                                { kind = "toggle", id = "NoRadiation", text = "Rad Barrier" },
                                { kind = "toggle", id = "InstantPrompt", text = "Instant Prompts" },
                                { kind = "toggle", id = "InstantVest", text = "Instant Vest" },
                                { kind = "toggle", id = "InstantHeal", text = "Instant Heal" },
                                { kind = "toggle", id = "InstantVitamins", text = "Instant Vitamins" },
                                { kind = "toggle", id = "InstantGear", text = "Instant Gear" },
                                { kind = "toggle", id = "AutoAdrenaline", text = "Auto Adrenaline" },
                            },
                        },
                        {
                            title = "Alerts & Teleports",
                            items = {
                                { kind = "toggle", id = "HazardAlerts", text = "Hazard Alerts" },
                                { kind = "toggle", id = "SpecialRoundHUD", text = "SR/PSR/GSR HUD" },
                                { kind = "button", id = "heal_plate", text = "Heal (Fruit Plate)" },
                                { kind = "button", id = "tp_weather", text = "TP: Weather Machine" },
                                { kind = "button", id = "tp_shop", text = "TP: Shop" },
                                { kind = "button", id = "tp_mythic", text = "TP: Mythic" },
                                { kind = "button", id = "tp_hide", text = "TP: Hide" },
                                { kind = "button", id = "tp_cave", text = "TP: Cave" },
                                { kind = "button", id = "tp_spawn", text = "TP: Spawn" },
                                { kind = "button", id = "tp_camp", text = "TP: Camp" },
                                { kind = "button", id = "tp_power", text = "TP: Power Station" },
                                { kind = "button", id = "tp_lab", text = "TP: Lab" },
                                { kind = "button", id = "tp_seclab", text = "TP: Sec. Lab" },
                                { kind = "button", id = "tp_obs", text = "TP: Obs. Tower" },
                                { kind = "button", id = "tp_cemetery", text = "TP: Cemetery" },
                                { kind = "button", id = "tp_altar", text = "TP: Nearest Altar" },
                                { kind = "button", id = "tp_campfire", text = "TP: Campfire" },
                            },
                        },
                    },
                },
                {
                    id = "esp",
                    title = "ESP",
                    groups = {
                        {
                            title = "ESP",
                            items = {
                                { kind = "toggle", id = "WraithESP", text = "Wraith ESP" },
                                { kind = "toggle", id = "TPWarningESP", text = "TP Warning ESP" },
                                { kind = "toggle", id = "PlayerESP", text = "Player ESP" },
                                { kind = "toggle", id = "ScrapESP", text = "Scrap ESP" },
                                { kind = "toggle", id = "GiftESP", text = "Gift ESP" },
                                { kind = "toggle", id = "OrbESP", text = "Orb ESP" },
                            },
                        },
                        {
                            title = "ESP Settings",
                            items = {
                                { kind = "slider", id = "WraithRGBSpeed", text = "ESP RGB Speed", min = 0.1, max = 2.0, round = 2 },
                                { kind = "toggle", id = "GiftRarityColor", text = "Gift Rarity Colors" },
                                { kind = "toggle", id = "WraithBoxESP", text = "Wraith Box ESP" },
                                { kind = "toggle", id = "WraithTracers", text = "Wraith Tracers" },
                                { kind = "toggle", id = "WraithRGB", text = "Wraith Rainbow RGB" },
                                { kind = "toggle", id = "PlayerBoxESP", text = "Player Box ESP" },
                                { kind = "toggle", id = "PlayerTracers", text = "Player Tracers" },
                                { kind = "toggle", id = "PlayerRGB", text = "Player Rainbow RGB" },
                                { kind = "toggle", id = "ScrapBoxESP", text = "Scrap Box ESP" },
                                { kind = "toggle", id = "ScrapTracers", text = "Scrap Tracers" },
                                { kind = "toggle", id = "ScrapRGB", text = "Scrap Rainbow RGB" },
                                { kind = "toggle", id = "GiftBoxESP", text = "Gift Box ESP" },
                                { kind = "toggle", id = "GiftTracers", text = "Gift Tracers" },
                                { kind = "toggle", id = "GiftRGB", text = "Gift Rainbow RGB" },
                                { kind = "toggle", id = "OrbBoxESP", text = "Orb Box ESP" },
                                { kind = "toggle", id = "OrbTracers", text = "Orb Tracers" },
                                { kind = "toggle", id = "OrbRGB", text = "Orb Rainbow RGB" },
                            },
                        },
                    },
                },
                {
                    id = "combat",
                    title = "Combat",
                    groups = {
                        {
                            title = "Ranged & Tools",
                            items = {
                                { kind = "toggle", id = "GunMods", text = "Gun Mods" },
                                { kind = "toggle", id = "SilentAim", text = "Silent Aim" },
                                { kind = "toggle", id = "InstantReload", text = "Inf Hold / Reload" },
                                { kind = "toggle", id = "RunAndGun", text = "Run & Gun" },
                                { kind = "toggle", id = "Multishot", text = "Multishot (Burst)" },
                                { kind = "slider", id = "MultishotCount", text = "Multishot Count", min = 1, max = 10, round = 0 },
                                { kind = "toggle", id = "InstantOrbEerie", text = "Instant Eerie / Orbs" },
                                { kind = "toggle", id = "NoEquipDelay", text = "No Equip Delay" },
                                { kind = "toggle", id = "AutoAssist", text = "Auto Assist" },
                                { kind = "toggle", id = "AutoKillWraith", text = "Auto Kill Wraith" },
                            },
                        },
                        {
                            title = "Melee & Evade",
                            items = {
                                { kind = "toggle", id = "MeleeAura", text = "Melee KillAura" },
                                { kind = "dropdown", id = "KillAuraMode", text = "KillAura Trigger", values = { "Hitbox Touch", "Range (Meters)" } },
                                { kind = "slider", id = "MeleeRate", text = "KillAura Hits/Sec", min = 0, max = 750, round = 2 },
                                { kind = "slider", id = "MeleeRange", text = "KillAura Range (m)", min = 15, max = 250, round = 0 },
                                { kind = "toggle", id = "MeleeAutoEquip", text = "Auto-Equip Melee" },
                                { kind = "toggle", id = "MeleeMultiSwap", text = "Multi-Melee Swap" },
                                { kind = "toggle", id = "FastMelee", text = "Fast Melee" },
                                { kind = "toggle", id = "AutoEvade", text = "Auto-Evade Wraith" },
                                { kind = "slider", id = "AutoEvadeDist", text = "Evade Trigger (m)", min = 15, max = 200, round = 0 },
                            },
                        },
                    },
                },
                {
                    id = "scraps",
                    title = "Scraps & Move",
                    groups = {
                        {
                            title = "Scraps & Loot",
                            items = {
                                { kind = "toggle", id = "KeenEyeUnlock", text = "Free Keen Eye" },
                                { kind = "toggle", id = "AutoScraps", text = "Auto Scrap" },
                                { kind = "toggle", id = "AutoOrb", text = "Auto Orb" },
                                { kind = "toggle", id = "AutoPutOrb", text = "Auto Put Orb" },
                                { kind = "toggle", id = "AutoLoot", text = "Auto Loot Nearby" },
                                { kind = "toggle", id = "AutoLootItems", text = "Loot Gift Tools" },
                                { kind = "toggle", id = "SmartLootPriority", text = "Smart Loot Priority" },
                                { kind = "toggle", id = "SkipLowScraps", text = "Skip Low Scraps (<25P)" },
                                { kind = "toggle", id = "AntiLootAnchor", text = "Anti-Loot Anchor" },
                                { kind = "toggle", id = "AutoSkipDay", text = "Auto Skip Day (<=119s)" },
                                { kind = "button", id = "collect_scraps", text = "Collect All Scraps" },
                                { kind = "button", id = "collect_orbs", text = "Collect All Orbs" },
                                { kind = "button", id = "put_orb_now", text = "Put Orb Now" },
                                { kind = "button", id = "best_scrap", text = "TP Best Scrap/Gift" },
                                { kind = "button", id = "loot_nearby", text = "Loot Nearby" },
                                { kind = "button", id = "toggle_shop", text = "Toggle Shop" },
                                { kind = "button", id = "toggle_mythic", text = "Toggle Mythic Shop" },
                                { kind = "button", id = "skip_day", text = "Skip Day (2000 P)" },
                                { kind = "button", id = "check_mythic_stock", text = "Check Mythic Stock" },
                            },
                        },
                        {
                            title = "Movement",
                            items = {
                                { kind = "toggle", id = "Fly", text = "Fly" },
                                { kind = "slider", id = "FlySpeed", text = "Fly Speed", min = 10, max = 300, round = 0 },
                                { kind = "toggle", id = "Noclip", text = "Noclip" },
                                { kind = "toggle", id = "InfJump", text = "Infinite Jump" },
                                { kind = "toggle", id = "ClickTP", text = "ClickTP (Ctrl+LMB)" },
                                { kind = "toggle", id = "SpeedEnabled", text = "WalkSpeed" },
                                { kind = "slider", id = "WalkSpeed", text = "Speed Value", min = 1, max = 300, round = 0 },
                                { kind = "toggle", id = "JumpEnabled", text = "JumpPower" },
                                { kind = "slider", id = "JumpPower", text = "Jump Value", min = 1, max = 200, round = 0 },
                            },
                        },
                    },
                },
                {
                    id = "misc",
                    title = "Misc & Safety",
                    groups = {
                        {
                            title = "Environment & Staff",
                            items = {
                                { kind = "toggle", id = "FullBright", text = "FullBright" },
                                { kind = "toggle", id = "NoFog", text = "No Fog" },
                                { kind = "toggle", id = "ClearBlur", text = "Clear Blur" },
                                { kind = "toggle", id = "NoCamShake", text = "No Cam Shake" },
                                { kind = "toggle", id = "AntiAFK", text = "Anti-AFK" },
                                { kind = "toggle", id = "Freecam", text = "Freecam" },
                                { kind = "slider", id = "FreecamSpeed", text = "Freecam Speed", min = 10, max = 250, round = 0 },
                                { kind = "toggle", id = "SpectateBoss", text = "Wraith Cam" },
                                { kind = "toggle", id = "StaffDetector", text = "Staff Detector" },
                                { kind = "toggle", id = "StaffAutoHop", text = "Auto-Hop on Staff" },
                                { kind = "toggle", id = "StaffLegitSwitch", text = "Auto-Legit on Staff" },
                                { kind = "toggle", id = "LuckHunter", text = "Luck & Night Hunter" },
                                { kind = "slider", id = "MinLuckPct", text = "Min Server Luck (%)", min = 100, max = 500, round = 0 },
                                { kind = "slider", id = "MaxNightTimer", text = "Max Timer (s)", min = 30, max = 300, round = 0 },
                                { kind = "toggle", id = "TgNotify", text = "Telegram Alerts" },
                                { kind = "button", id = "hop_luck_server", text = "Hop High-Luck Server" },
                                { kind = "button", id = "scan_staff", text = "Scan Staff Now" },
                                { kind = "button", id = "legit_switch", text = "Legit Switch", danger = true },
                                { kind = "button", id = "reset_session", text = "Reset Session" },
                                { kind = "button", id = "rejoin", text = "Rejoin Server" },
                                { kind = "button", id = "server_hop", text = "ServerHop" },
                                { kind = "button", id = "panic_mode", text = "Panic Mode", danger = true },
                            },
                        },
                    },
                },
            },
        }

        local remoteActions = {
            heal_plate = function()
                local st = workspace:FindFirstChild("Storage")
                local mp = st and st:FindFirstChild("Map")
                local bld = mp and mp:FindFirstChild("Buildings")
                local shp = bld and bld:FindFirstChild("Shop")
                local fp = shp and shp:FindFirstChild("fruitPlate")
                if fp then
                    local pr = fp:FindFirstChildOfClass("ProximityPrompt")
                    local base = fp:IsA("BasePart") and fp or fp:FindFirstChildWhichIsA("BasePart")
                    if base then tpToPart(base, 3) end
                    task.wait(0.12)
                    if pr then firePrompt(pr) end
                end
            end,
            tp_weather = function()
                local wm = workspace:FindFirstChild("weather_machine")
                if wm then
                    local pr = wm:FindFirstChildWhichIsA("ProximityPrompt", true)
                    local base = wm:IsA("BasePart") and wm or wm:FindFirstChildWhichIsA("BasePart", true)
                    if base then tpToPart(base, 4) end
                    task.wait(0.12)
                    if pr then firePrompt(pr) end
                end
            end,
            tp_shop = function() tpToPart(workspace:FindFirstChild("shop"), 4) end,
            tp_mythic = function() tpToPart(workspace:FindFirstChild("mythicshop"), 4) end,
            tp_hide = function() tpToPart(workspace:FindFirstChild("hideSpot"), 4) end,
            tp_cave = function() tpToPart(workspace:FindFirstChild("cave"), 4) end,
            tp_spawn = function() tpToPart(workspace:FindFirstChild("spawnPos"), 4) end,
            tp_camp = function() tpToBuilding("Camp") end,
            tp_power = function() tpToBuilding("Power Station") end,
            tp_lab = function() tpToBuilding("Lab") end,
            tp_seclab = function() tpToBuilding("Secondary Lab") end,
            tp_obs = function() tpToBuilding("Observation Tower") end,
            tp_cemetery = function() tpToBuilding("Cemetery") end,
            tp_altar = function() tpToNearestInFolder("Altar", 4) end,
            tp_campfire = function() tpToNearestInFolder("Campfire Spawns", 4) end,
            collect_scraps = function() farmAllScrapsOnce(true) end,
            collect_orbs = function() if antiDebuff.farmAllOrbsOnce then antiDebuff.farmAllOrbsOnce(true) end end,
            put_orb_now = function() if antiDebuff.putSelectedOrbOnce then antiDebuff.putSelectedOrbOnce(true) end end,
            best_scrap = function()
                for _, item in ipairs(getAllScrapAndLootItems()) do
                    if collectScrapOrGift(item, true) then break end
                end
            end,
            loot_nearby = function() lootNearbyObjects() end,
            toggle_shop = function()
                if not ShopMod or type(ShopMod.visible) ~= "function" then return end
                shopForceOpen = not shopForceOpen
                local orig = getgenv()._Wraith_OrigShopVisible or ShopMod.visible
                pcall(orig, shopForceOpen)
            end,
            toggle_mythic = function()
                if not MythicShopMod or type(MythicShopMod.visible) ~= "function" then return end
                mythicShopForceOpen = not mythicShopForceOpen
                local orig = getgenv()._Wraith_OrigMythicVisible or MythicShopMod.visible
                pcall(orig, mythicShopForceOpen)
            end,
            skip_day = function()
                if RemoteMessenger then
                    local ok, res, reason = pcall(RemoteMessenger.GetFromServer, "skipDay")
                    if Library then
                        Library:Notify(ok and res and "Day skipped!" or ("Skip Day: " .. tostring(reason or "denied")), 3)
                    end
                end
            end,
            check_mythic_stock = function()
                if RemoteMessenger and Library then
                    local parts = {}
                    for _, nm in ipairs({ "Mythic Vial", "Mythic Bottle", "Mythic Jug" }) do
                        local ok, st = pcall(RemoteMessenger.GetFromServer, "getMythicStock", nm)
                        table.insert(parts, nm .. "=" .. tostring(ok and st or "?"))
                    end
                    Library:Notify("Mythic Stock: " .. table.concat(parts, " | "), 6)
                end
            end,
            scan_staff = function() scanStaffPlayers(true) end,
            hop_luck_server = function()
                if antiDebuff.checkAndHopLuckHunter then antiDebuff.checkAndHopLuckHunter(true) end
            end,
            legit_switch = function()
                if antiDebuff.triggerLegitSwitch then antiDebuff.triggerLegitSwitch(false) end
            end,
            reset_session = function()
                sessionStats.nights = 0
                sessionStats.scraps = 0
                sessionStats.specials = 0
                sessionStats.lastSpecial = "None"
                sessionStats.startTime = os.clock()
            end,
            rejoin = function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end,
            server_hop = function() serverHopNow() end,
            panic_mode = function()
                if antiDebuff.triggerPanicMode then antiDebuff.triggerPanicMode() end
            end,
        }

        local function collectSyncState()
            local togglesOut = {}
            local optionsOut = {}
            for _, tab in ipairs(miniAppSchema.tabs) do
                for _, grp in ipairs(tab.groups) do
                    for _, it in ipairs(grp.items) do
                        if it.kind == "toggle" then
                            local obj = Library and Library.Toggles and Library.Toggles[it.id]
                            togglesOut[it.id] = obj and (obj.Value == true) or (cfg[it.id] == true)
                        elseif it.kind == "slider" or it.kind == "dropdown" then
                            local obj = Library and Library.Options and Library.Options[it.id]
                            local val = obj and obj.Value or cfg[it.id]
                            if type(val) == "number" or type(val) == "string" then
                                optionsOut[it.id] = val
                            end
                        end
                    end
                end
            end
            local s = getGameSnapshot()
            local okPing, rawPing = pcall(function() return lp:GetNetworkPing() end)
            local pingMs = okPing and type(rawPing) == "number" and math.floor(rawPing * 1000 + 0.5) or 0
            local statsOut = {
                Mode = s.mode,
                Phase = string.format("%s (%ds)", s.phase, s.curTime),
                Weather = s.weather,
                Luck = tostring(s.totalLuckPct) .. "%",
                Pity = string.format("%s/%s/%s", tostring(pityCounts.GSR or "?"), tostring(pityCounts.PSR or "?"), tostring(pityCounts.SR or "?")),
                Scraps = tostring(sessionStats.scraps or 0),
                Players = string.format("%d/%d", s.plrCount, s.maxPlrs),
                Ping = tostring(pingMs) .. "ms",
            }
            return togglesOut, optionsOut, statsOut
        end

        task.spawn(function()
            local tickCount = 0
            while alive do
                local token = tostring(cfg.TgBotToken or ""):gsub("^%s+", ""):gsub("%s+$", "")
                local chatId = tostring(cfg.TgChatId or ""):gsub("^%s+", ""):gsub("%s+$", "")
                local tOut, oOut, stOut = collectSyncState()
                local payload = {
                    token = token,
                    chat_id = chatId,
                    edition = "Public (750 Hits/s)",
                    stats = stOut,
                    toggles = tOut,
                    options = oOut,
                }
                if (tickCount % 12) == 0 then
                    payload.schema = miniAppSchema
                end
                local ok, res = pcall(httpRequest, {
                    Url = "http://127.0.0.1:17890/hub/sync",
                    Method = "POST",
                    Headers = { ["Content-Type"] = "application/json" },
                    Body = HttpService:JSONEncode(payload),
                })
                if ok and type(res) == "table" and res.StatusCode == 200 and type(res.Body) == "string" then
                    tickCount = tickCount + 1
                    local okDec, dec = pcall(HttpService.JSONDecode, HttpService, res.Body)
                    if okDec and type(dec) == "table" and dec.ok then
                        if type(dec.mini_app_url) == "string" and dec.mini_app_url ~= "" then
                            antiDebuff.miniAppUrl = dec.mini_app_url
                        end
                        if type(dec.actions) == "table" then
                            for _, act in ipairs(dec.actions) do
                                if type(act) == "table" then
                                    local atype = tostring(act.type or "")
                                    local aname = tostring(act.name or "")
                                    if atype == "toggle" and aname ~= "" then
                                        local nv = act.value == true
                                        local obj = Library and Library.Toggles and Library.Toggles[aname]
                                        if obj and type(obj.SetValue) == "function" then
                                            pcall(function() obj:SetValue(nv) end)
                                        elseif cfg[aname] ~= nil then
                                            cfg[aname] = nv
                                        end
                                    elseif atype == "option" and aname ~= "" then
                                        local obj = Library and Library.Options and Library.Options[aname]
                                        if obj and type(obj.SetValue) == "function" then
                                            local val = act.value
                                            local numVal = tonumber(val)
                                            if type(obj.Min) == "number" and type(obj.Max) == "number" and numVal then
                                                val = math.clamp(numVal, obj.Min, obj.Max)
                                            end
                                            pcall(function() obj:SetValue(val) end)
                                        end
                                    elseif atype == "button" and type(remoteActions[aname]) == "function" then
                                        task.spawn(function() pcall(remoteActions[aname], act.value) end)
                                    end
                                end
                            end
                        end
                    end
                    task.wait(0.9)
                else
                    tickCount = 0
                    task.wait(4.5)
                end
            end
        end)
    end
end

track(Players.PlayerAdded:Connect(function()
    pcall(function() spectateDrop:SetValues(getPlayerNamesList()) end)
end))
track(Players.PlayerRemoving:Connect(function(p)
    if cfg.SpectatePlayer == p.Name then
        cfg.SpectatePlayer = "None"
        pcall(function() spectateDrop:SetValue("None") end)
        updateSpectateCamera()
    end
    task.defer(function()
        pcall(function() spectateDrop:SetValues(getPlayerNamesList()) end)
    end)
end))

-- === NORMAL ROBLOX CURSOR ENFORCER WHILE MENU IS OPEN (DOES NOT LOCK CAMERA) ===
local CURSOR_BIND_NAME = "C4_WraithCursor"
pcall(function() RunService:UnbindFromRenderStep(CURSOR_BIND_NAME) end)
RunService:BindToRenderStep(CURSOR_BIND_NAME, Enum.RenderPriority.Last.Value + 100, function()
    if not alive then return end
    local menuOpen = Library and Library.Toggled
    local pg = lp:FindFirstChild("PlayerGui")
    local cursorGui = pg and pg:FindFirstChild("cursor")
    if menuOpen then
        UserInputService.MouseIconEnabled = true
        local m = lp:GetMouse()
        if m and m.Icon ~= "" then
            m.Icon = ""
        end
        if cursorGui and cursorGui:IsA("ScreenGui") and cursorGui.Enabled then
            cursorGui.Enabled = false
        end
    else
        if cursorGui and cursorGui:IsA("ScreenGui") and not cursorGui.Enabled then
            cursorGui.Enabled = true
        end
    end
end)

-- === INPUTS & CONNECTIONS ===
track(UserInputService.InputChanged:Connect(function(inp)
    if alive and cfg.Freecam and inp.UserInputType == Enum.UserInputType.MouseMovement then
        local rmb = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
        if rmb then
            local dx, dy = inp.Delta.X, inp.Delta.Y
            if dx == 0 and dy == 0 and lastFcMousePos then
                dx = inp.Position.X - lastFcMousePos.X
                dy = inp.Position.Y - lastFcMousePos.Y
            end
            freecamYaw -= dx * 0.0045
            freecamPitch = math.clamp(freecamPitch - dy * 0.0045, -1.48, 1.48)
        end
        lastFcMousePos = inp.Position
    end
end))

track(UserInputService.InputBegan:Connect(function(inp, gp)
    if not gp and cfg.ClickTP and inp.UserInputType == Enum.UserInputType.MouseButton1 then
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl) then
            local mouse = lp:GetMouse()
            local _, _, hrp = getChar()
            if hrp and mouse and mouse.Hit then
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3.5, 0))
            end
        end
    end
end))

track(UserInputService.JumpRequest:Connect(function()
    if alive and cfg.InfJump and not cfg.Freecam then
        local _, hum = getChar()
        if hum and hum.Health > 0 then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end))

track(lp.Idled:Connect(function()
    if cfg.AntiAFK then
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end
end))

track(workspace.DescendantAdded:Connect(function(d)
    if cfg.InstantPrompt and d:IsA("ProximityPrompt") then
        d.HoldDuration = 0
    end
end))

if cfg.InstantPrompt then
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") then d.HoldDuration = 0 end
    end
end

setRadiationBarrier(cfg.NoRadiation)
if StaminaMod then StaminaMod.isInfinite = cfg.InfStamina end

local blurEffectNames = {
    deafeningBlur = true,
    shopBlur = true,
    gunBlur = true,
    Blur = true,
    DepthOfField = true,
    SCREETCH = true,
    BloodMoon = true,
    black_flash = true,
    damaged = true,
    SoundRumble = true,
    fb = true,
}

local darkCCNames = {
    Regular = true,
    Mode = true,
    gsr = true,
    gsr2 = true,
    BloodMoon = true,
    star = true,
    dead = true,
    IF1 = true,
    IF2 = true,
    IF3 = true,
    IF4 = true,
}

track(RunService.Stepped:Connect(function()
    if not alive then return end
    if cfg.Noclip then
        local char = lp.Character
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then
                    p.CanCollide = false
                end
            end
        end
    end
end))

track(RunService.Heartbeat:Connect(function()
    if not alive then return end
    local _, hum, hrp = getChar()
    if hum and hum.Health > 0 and not cfg.Freecam then
        if cfg.Fly and hrp then
            local bv = hrp:FindFirstChild("C4_FlyBV")
            if not bv then
                setFlyState(true)
                bv = hrp:FindFirstChild("C4_FlyBV")
            end
            local cam = workspace.CurrentCamera
            if bv and cam then
                local move = Vector3.zero
                if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += cam.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= cam.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += cam.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= cam.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0, 1, 0) end
                if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
                    move -= Vector3.new(0, 1, 0)
                end
                bv.Velocity = (move.Magnitude > 0) and (move.Unit * cfg.FlySpeed) or Vector3.zero
            end
        elseif assistSuppressSpeed then
            hum.WalkSpeed = 16
        elseif cfg.SpeedEnabled then
            hum.WalkSpeed = cfg.WalkSpeed
        end

        if cfg.JumpEnabled then
            if not hum.UseJumpPower then hum.UseJumpPower = true end
            hum.JumpPower = cfg.JumpPower
        end

        if cfg.NoRadiation and hrp then
            enforceRadiationBarrier(hrp)
        end
    end

    if StaminaMod and cfg.InfStamina then
        StaminaMod.isInfinite = true
        if StaminaMod.stamina then StaminaMod.stamina.Value = 100 end
    end

    if cfg.FullBright then
        Lighting.Brightness = 3.5
        Lighting.ClockTime = 14
        Lighting.GlobalShadows = false
        Lighting.Ambient = Color3.fromRGB(255, 255, 255)
        Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
        Lighting.ColorShift_Top = Color3.fromRGB(255, 255, 255)
        Lighting.ColorShift_Bottom = Color3.fromRGB(255, 255, 255)
        Lighting.ExposureCompensation = 0.35
        Lighting.EnvironmentDiffuseScale = 1
        Lighting.EnvironmentSpecularScale = 1
        for _, eff in ipairs(Lighting:GetChildren()) do
            if eff:IsA("Atmosphere") then
                eff.Density = 0
                eff.Haze = 0
            elseif eff:IsA("ColorCorrectionEffect") and darkCCNames[eff.Name] then
                eff.Brightness = 0
                eff.Contrast = 0
                eff.TintColor = Color3.new(1, 1, 1)
            end
        end
    end

    if cfg.NoFog then
        Lighting.FogEnd = 100000
        Lighting.FogStart = 99999
        local cam = workspace.CurrentCamera
        local camFog = cam and cam:FindFirstChild("FOG")
        if camFog and camFog:IsA("BasePart") and camFog.Transparency < 1 then
            camFog.Transparency = 1
        end
    end

    if cfg.ClearBlur then
        for _, eff in ipairs(Lighting:GetChildren()) do
            if blurEffectNames[eff.Name] then
                if eff:IsA("BlurEffect") and eff.Size > 0 then
                    eff.Size = 0
                elseif eff:IsA("PostEffect") and eff.Enabled then
                    eff.Enabled = false
                end
            end
        end
    end

    if cfg.AntiDebuff and antiDebuff.clearActive then
        antiDebuff.clearActive(false)
    end

    if cfg.NoCamShake then
        local sr = Lighting:FindFirstChild("SoundRumble")
        if sr and sr.Brightness ~= 0 then sr.Brightness = 0 end
    end

    local char = lp.Character
    if char and hum and hum.Health > 0 then
        if cfg.AntiHealSlow and char:GetAttribute("Healing") and hum.WalkSpeed < 16 and not cfg.Fly then
            hum.WalkSpeed = cfg.SpeedEnabled and cfg.WalkSpeed or 16
        end
        if cfg.AntiLootAnchor and hrp and hrp.Anchored and not cfg.Freecam then
            local pg = lp:FindFirstChild("PlayerGui")
            local lg = pg and pg:FindFirstChild("Loot")
            if lg and lg.Enabled then
                hrp.Anchored = false
            end
        end
        local jcd = char:FindFirstChild("JumpCD")
        if jcd and jcd:IsA("LocalScript") and jcd.Disabled ~= cfg.NoJumpCD then
            jcd.Disabled = cfg.NoJumpCD
        end

        if antiDebuff.stepHumanoidPSRStun then
            antiDebuff.stepHumanoidPSRStun(char, hum, hrp)
        end

        if antiDebuff.stepAutoKillWraith then
            antiDebuff.stepAutoKillWraith(char, hum)
        end

        if antiDebuff.stepMeleeAura then
            antiDebuff.stepMeleeAura(char, hum, hrp)
        end
    end

    if cfg.AntiCamLockUI and not cfg.Freecam then
        if lp.CameraMode ~= Enum.CameraMode.Classic then
            lp.CameraMode = Enum.CameraMode.Classic
        end
        if lp.CameraMaxZoomDistance < 25 then
            lp.CameraMaxZoomDistance = 25
        end
        local cam = workspace.CurrentCamera
        if cam and cam.CameraType == Enum.CameraType.Scriptable then
            cam.CameraType = Enum.CameraType.Custom
        end
        local pg = lp:FindFirstChild("PlayerGui")
        local bpGui = pg and pg:FindFirstChild("Backpack")
        local shopGui = pg and pg:FindFirstChild("Shop")
        local mShopGui = pg and pg:FindFirstChild("MythicShop")
        local shopOpen = (shopGui and shopGui:IsA("ScreenGui") and shopGui.Enabled) or (mShopGui and mShopGui:IsA("ScreenGui") and mShopGui.Enabled)
        if bpGui and bpGui:IsA("ScreenGui") and not bpGui.Enabled and not shopOpen then
            bpGui.Enabled = true
        end
    end
end))


local function ensurePlayerESPTag(p, char, myHrp, pCol)
    local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not head or not hum then return end

    local tagCol = pCol or Color3.fromRGB(140, 225, 255)
    local bb = char:FindFirstChild("C4_PlrTag")
    if not bb then
        bb = Instance.new("BillboardGui")
        bb.Name = "C4_PlrTag"
        bb.Size = UDim2.fromOffset(180, 44)
        bb.StudsOffset = Vector3.new(0, 3.1, 0)
        bb.AlwaysOnTop = true
        bb.Adornee = head
        bb.Parent = char

        local topLbl = Instance.new("TextLabel")
        topLbl.Name = "Top"
        topLbl.Size = UDim2.new(1, 0, 0, 16)
        topLbl.BackgroundTransparency = 1
        topLbl.Font = Enum.Font.Code
        topLbl.TextSize = 12
        topLbl.TextColor3 = tagCol
        topLbl.TextStrokeTransparency = 0
        topLbl.Parent = bb

        local barBg = Instance.new("Frame")
        barBg.Name = "BarBg"
        barBg.Size = UDim2.new(0.8, 0, 0, 5)
        barBg.Position = UDim2.new(0.1, 0, 0, 18)
        barBg.BackgroundColor3 = Color3.fromRGB(25, 25, 32)
        barBg.BorderSizePixel = 0
        barBg.Parent = bb
        Instance.new("UICorner", barBg).CornerRadius = UDim.new(0, 2)

        local fill = Instance.new("Frame")
        fill.Name = "Fill"
        fill.Size = UDim2.fromScale(1, 1)
        fill.BackgroundColor3 = Color3.fromRGB(80, 240, 120)
        fill.BorderSizePixel = 0
        fill.Parent = barBg
        Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 2)

        local botLbl = Instance.new("TextLabel")
        botLbl.Name = "Bot"
        botLbl.Size = UDim2.new(1, 0, 0, 16)
        botLbl.Position = UDim2.fromOffset(0, 25)
        botLbl.BackgroundTransparency = 1
        botLbl.Font = Enum.Font.Code
        botLbl.TextSize = 11
        botLbl.TextColor3 = Color3.fromRGB(255, 220, 120)
        botLbl.TextStrokeTransparency = 0
        botLbl.Parent = bb
    end

    local hpPct = math.clamp(math.floor((hum.Health / math.max(hum.MaxHealth, 1)) * 100 + 0.5), 0, 100)
    local myPos = myHrp and myHrp.Position or nil
    local dist = myPos and math.floor((head.Position - myPos).Magnitude) or 0
    local held = char:FindFirstChildOfClass("Tool")
    local heldName = held and held.Name or "Empty"
    local hpColor = Color3.fromRGB(math.floor(255 * (1 - hpPct / 100)), math.floor(255 * (hpPct / 100)), 70)

    local topLbl = bb:FindFirstChild("Top")
    if topLbl then
        topLbl.TextColor3 = tagCol
        topLbl.Text = string.format("%s [%dm] | %d HP", p.DisplayName or p.Name, dist, hpPct)
    end
    local barBg = bb:FindFirstChild("BarBg")
    local fill = barBg and barBg:FindFirstChild("Fill")
    if fill then
        fill.Size = UDim2.new(hpPct / 100, 0, 1, 0)
        fill.BackgroundColor3 = hpColor
    end
    local botLbl = bb:FindFirstChild("Bot")
    if botLbl then
        botLbl.Text = "Hand: " .. heldName
    end
end

do
    local giftRarityColors = {
        Common   = Color3.fromRGB(205, 210, 220),
        Uncommon = Color3.fromRGB(85, 245, 130),
        Rare     = Color3.fromRGB(75, 165, 255),
        Exotic   = Color3.fromRGB(255, 75, 225),
    }

    local function getGiftRarity(item)
        local nl = string.lower(item.Name)
        local tier = tonumber(item:GetAttribute("Tier"))
        if tier == 4 or string.find(nl, "exotic") then
            return "Exotic"
        elseif tier == 3 or string.find(nl, "rare") then
            return "Rare"
        elseif tier == 2 or string.find(nl, "uncommon") then
            return "Uncommon"
        else
            return "Common"
        end
    end

    antiDebuff.resolveGiftColor = function(item, baseCustomCol)
        if cfg.GiftRGB then
            return baseCustomCol
        end
        if cfg.GiftRarityColor ~= false then
            local rarity = getGiftRarity(item)
            return giftRarityColors[rarity] or giftRarityColors.Common
        end
        return baseCustomCol
    end

    antiDebuff.ensureGiftBillboard = function(item, myHrp, customCol)
        local bb = item:FindFirstChild("C4_GiftTag")
        local rarity = getGiftRarity(item)
        local col = antiDebuff.resolveGiftColor(item, customCol or (giftRarityColors[rarity] or giftRarityColors.Common))

        if not bb then
            bb = Instance.new("BillboardGui")
            bb.Name = "C4_GiftTag"
            bb.Size = UDim2.fromOffset(185, 24)
            bb.StudsOffset = Vector3.new(0, 2.4, 0)
            bb.AlwaysOnTop = true
            bb.Parent = item

            local lbl = Instance.new("TextLabel")
            lbl.Name = "Lbl"
            lbl.Size = UDim2.fromScale(1, 1)
            lbl.BackgroundTransparency = 1
            lbl.Font = Enum.Font.Code
            lbl.TextSize = 12
            lbl.TextStrokeTransparency = 0
            lbl.Parent = bb
        end
        local lbl = bb:FindFirstChild("Lbl")
        if lbl then
            local pos
            if item:IsA("BasePart") then
                pos = item.Position
            else
                local bp = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart", true)
                pos = bp and bp.Position
            end
            local myPos = myHrp and myHrp.Position or nil
            local distStr = (myPos and pos) and string.format(" [%.0fm]", (pos - myPos).Magnitude) or ""
            lbl.TextColor3 = col
            lbl.Text = string.format("[%s] %s%s", rarity, item.Name, distStr)
        end
        return col
    end

    antiDebuff.ensureScrapBillboard = function(item, customCol)
        local bb = item:FindFirstChild("C4_ScrapTag")
        local bonus = item:GetAttribute("bonus")
        local tier = item:GetAttribute("Tier")
        local col = customCol or Color3.fromRGB(255, 210, 65)

        if not bb then
            bb = Instance.new("BillboardGui")
            bb.Name = "C4_ScrapTag"
            bb.Size = UDim2.fromOffset(160, 22)
            bb.StudsOffset = Vector3.new(0, 2.2, 0)
            bb.AlwaysOnTop = true
            bb.Parent = item

            local lbl = Instance.new("TextLabel")
            lbl.Name = "Lbl"
            lbl.Size = UDim2.fromScale(1, 1)
            lbl.BackgroundTransparency = 1
            lbl.Font = Enum.Font.Code
            lbl.TextSize = 11
            lbl.TextStrokeTransparency = 0
            lbl.Parent = bb
        end
        local lbl = bb:FindFirstChild("Lbl")
        if lbl then
            lbl.TextColor3 = col
            if bonus then
                lbl.Text = string.format("%s [+%sP]", item.Name, tostring(bonus))
            elseif tier then
                lbl.Text = string.format("%s [T%s]", item.Name, tostring(tier))
            else
                lbl.Text = item.Name
            end
        end
        return col
    end

    antiDebuff.clearPlayerESP = function()
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp and p.Character then
                local hl = p.Character:FindFirstChild("C4_PlrESP")
                local bb = p.Character:FindFirstChild("C4_PlrTag")
                if hl then hl:Destroy() end
                if bb then bb:Destroy() end
            end
        end
    end

    antiDebuff.clearScrapESP = function()
        local seen = {}
        local function wipe(item)
            if not item or seen[item] then return end
            seen[item] = true
            local hl = item:FindFirstChild("C4_ScrapESP")
            local bb = item:FindFirstChild("C4_ScrapTag")
            if hl then hl:Destroy() end
            if bb then bb:Destroy() end
        end
        for _, item in ipairs(CollectionService:GetTagged("Scrap")) do wipe(item) end
        local folder = getScrapsFolder()
        if folder then
            for _, item in ipairs(folder:GetChildren()) do wipe(item) end
        end
    end

    antiDebuff.clearGiftESP = function()
        local seen = {}
        local function wipe(item)
            if not item or seen[item] then return end
            seen[item] = true
            local hl = item:FindFirstChild("C4_GiftESP")
            local bb = item:FindFirstChild("C4_GiftTag")
            if hl then hl:Destroy() end
            if bb then bb:Destroy() end
        end
        for _, item in ipairs(CollectionService:GetTagged("LootObject")) do wipe(item) end
        local folder = getScrapsFolder()
        if folder then
            for _, item in ipairs(folder:GetChildren()) do
                if antiDebuff.isGiftItem(item) then wipe(item) end
            end
        end
    end
end

clearOrbESP = function()
    for orb, _ in pairs(orbCache) do
        if orb and orb.Parent then
            local hl = orb:FindFirstChild("C4_OrbESP")
            local bb = orb:FindFirstChild("C4_OrbTag")
            if hl then hl:Destroy() end
            if bb then bb:Destroy() end
        end
    end
end

local function trackOrbCandidate(inst)
    local root = antiDebuff.getOrbTargetRoot(inst)
    if root then
        orbCache[root] = true
    end
end

for _, d in ipairs(workspace:GetDescendants()) do
    trackOrbCandidate(d)
end
table.insert(conns, workspace.DescendantAdded:Connect(trackOrbCandidate))
table.insert(conns, workspace.DescendantRemoving:Connect(function(inst)
    orbCache[inst] = nil
end))

local function updateOrbESP(myHrp, orbCol)
    local col = orbCol or Color3.fromRGB(0, 235, 255)
    local outlineCol = Color3.new(math.min(1, col.R + 0.35), math.min(1, col.G + 0.35), math.min(1, col.B + 0.35))
    for orb, _ in pairs(orbCache) do
        if not orb or not orb.Parent or not orb:IsDescendantOf(workspace) then
            orbCache[orb] = nil
        else
            local hl = orb:FindFirstChild("C4_OrbESP")
            local bb = orb:FindFirstChild("C4_OrbTag")
            if cfg.OrbESP then
                if not hl then
                    hl = Instance.new("Highlight")
                    hl.Name = "C4_OrbESP"
                    hl.FillTransparency = 0.25
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.Parent = orb
                end
                hl.FillColor = col
                hl.OutlineColor = outlineCol
                if not bb then
                    bb = Instance.new("BillboardGui")
                    bb.Name = "C4_OrbTag"
                    bb.Size = UDim2.fromOffset(180, 24)
                    bb.StudsOffset = Vector3.new(0, 2.5, 0)
                    bb.AlwaysOnTop = true
                    bb.Parent = orb

                    local lbl = Instance.new("TextLabel")
                    lbl.Name = "Lbl"
                    lbl.Size = UDim2.fromScale(1, 1)
                    lbl.BackgroundTransparency = 1
                    lbl.Font = Enum.Font.Code
                    lbl.TextSize = 12
                    lbl.TextColor3 = col
                    lbl.TextStrokeTransparency = 0
                    lbl.Parent = bb
                end
                local lbl = bb:FindFirstChild("Lbl")
                if lbl then
                    local pos
                    if orb:IsA("BasePart") then
                        pos = orb.Position
                    else
                        local bp = orb.PrimaryPart or orb:FindFirstChildWhichIsA("BasePart", true)
                        pos = bp and bp.Position
                    end
                    local myPos = myHrp and myHrp.Position or nil
                    local distStr = (myPos and pos) and string.format(" [%.0fm]", (pos - myPos).Magnitude) or ""
                    lbl.TextColor3 = col
                    lbl.Text = string.format("[ORB] %s%s", orb.Name, distStr)
                end
            else
                if hl then hl:Destroy() end
                if bb then bb:Destroy() end
            end
        end
    end
end

local lastAdrenaline = 0
local lastEvade = 0
local lastAutoAssistShot = 0
local rangedObjCache = setmetatable({}, { __mode = "k" })

local assistBlockedModes = {}
do
    local mv = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("modeVFX")
    if mv then
        for _, folderName in ipairs({ "GSRs", "SSRs" }) do
            local f = mv:FindFirstChild(folderName)
            if f then
                for _, ch in ipairs(f:GetChildren()) do
                    assistBlockedModes[string.lower(ch.Name)] = true
                end
            end
        end
    end
end

local function isAssistBlockedMode()
    local vals = ReplicatedStorage:FindFirstChild("Values")
    local mode = tostring(workspace:GetAttribute("currentMode") or (vals and vals:FindFirstChild("currentMode") and vals.currentMode.Value) or "")
    local ml = string.lower(mode)
    if ml == "" or ml == "standard" or ml == "none" then
        return false
    end
    if assistBlockedModes[ml] or string.find(ml, "gsr") or string.find(ml, "ssr") then
        return true
    end
    return false
end

local function hasAssistedAlready()
    local pg = lp:FindFirstChild("PlayerGui")
    local util = pg and pg:FindFirstChild("Util")
    local ms = util and util:FindFirstChild("moreStats")
    local lbl = ms and ms:FindFirstChild("Assisted")
    if lbl and lbl:IsA("TextLabel") then
        return string.find(string.lower(lbl.Text or ""), "has assisted") ~= nil
    end
    return false
end

local function isAssistGun(t)
    if not t or not t:IsA("Tool") then return false end
    local nl = string.lower(t.Name)
    local nodot = string.gsub(nl, "%.", "")
    return string.find(nl, "m1 garand") ~= nil
        or string.find(nl, "mp4") ~= nil
        or string.find(nl, "mark xix") ~= nil
        or string.find(nodot, "b50") ~= nil
end

local function getGunDamageScore(t)
    local perBullet = tonumber(t:GetAttribute("damagePerBullet")) or tonumber(t:GetAttribute("Damage")) or 0
    local pellets = math.max(1, tonumber(t:GetAttribute("pelletsPerRound")) or 1)
    local nl = string.lower(t.Name)
    local nodot = string.gsub(nl, "%.", "")
    local tier = (string.find(nodot, "b50") and 4)
        or (string.find(nl, "mark xix") and 3)
        or (string.find(nl, "m1 garand") and 2)
        or (string.find(nl, "mp4") and 1)
        or 0
    return perBullet * pellets, tier
end

local function getAssistGun()
    local bestGun, bestDmg, bestTier, inHand = nil, -1, -1, false
    local function consider(t, held)
        if not isAssistGun(t) then return end
        local dmg, tier = getGunDamageScore(t)
        if dmg > bestDmg or (dmg == bestDmg and tier > bestTier) or (dmg == bestDmg and tier == bestTier and held and not inHand) then
            bestGun = t
            bestDmg = dmg
            bestTier = tier
            inHand = held
        end
    end
    local char = lp.Character
    if char then
        for _, c in ipairs(char:GetChildren()) do consider(c, true) end
    end
    local bp = lp:FindFirstChild("Backpack")
    if bp then
        for _, c in ipairs(bp:GetChildren()) do consider(c, false) end
    end
    return bestGun, inHand
end

local function getRangedInstanceForTool(gun)
    if ToolHandlerMod and type(ToolHandlerMod.classes) == "table" and ToolHandlerMod.classes[gun] then
        local thObj = ToolHandlerMod.classes[gun]
        rangedObjCache[gun] = thObj
        return thObj
    end
    local cached = rangedObjCache[gun]
    if cached and cached.tracks then
        return cached
    end
    if getgc then
        for _, v in ipairs(getgc(true)) do
            if type(v) == "table" and rawget(v, "tool") == gun and type(v.Fire) == "function" and rawget(v, "tracks") then
                rangedObjCache[gun] = v
                return v
            end
        end
    end
    if RangedMod and type(RangedMod.new) == "function" then
        local okNew, obj = pcall(RangedMod.new, gun)
        if okNew and type(obj) == "table" then
            rangedObjCache[gun] = obj
            return obj
        end
    end
    return { tool = gun }
end

local function forceWalkForAutoAssist(char, hum)
    assistSuppressSpeed = true
    local shiftHeld = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
    local isRunningAttr = char:GetAttribute("Running") == true
    local isSprintFlag = SprintMod and (SprintMod.isSprinting or SprintMod.animationSprint)
    local isFastWS = hum.WalkSpeed > 18
    local stoppedSomething = false

    if isRunningAttr or isSprintFlag or isFastWS then
        stoppedSomething = true
    end

    if stoppedSomething or shiftHeld then
        if SprintMod then
            local sprintFn = getgenv()._Wraith_OrigSprintFn or SprintMod.Sprint
            if type(sprintFn) == "function" then
                pcall(sprintFn, SprintMod, false)
            end
            SprintMod.isSprinting = false
            SprintMod.animationSprint = false
            if SprintMod.isRunning and type(SprintMod.isRunning.Fire) == "function" then
                pcall(SprintMod.isRunning.Fire, SprintMod.isRunning, false)
            end
            if type(SprintMod.setDefault) == "function" then
                pcall(SprintMod.setDefault, char, 0.1)
            end
        end
        if StaminaMod then
            StaminaMod.isRunning = false
        end
        if isRunningAttr then
            char:SetAttribute("Running", false)
        end
        hum.WalkSpeed = 16
    end
    return stoppedSomething
end

do
    local ViewmodelMod = nil
    pcall(function() ViewmodelMod = require(ReplicatedStorage.Modules.FPS.viewmodel) end)
    local lastKillEquipAt = 0
    local killEquipReadyAt = 0
    local lastKillSeenGun = nil
    local lastKillReloadAt = 0
    local lastKillShotAt = 0

    antiDebuff.stepAutoKillWraith = function(char, hum)
        if antiDebuff.psrStunBusy then
            antiDebuff.rangedBotActive = false
            return
        end
        if not cfg.AutoKillWraith or not RangedMod or type(RangedMod.Fire) ~= "function" then
            if not cfg.AutoAssist then
                antiDebuff.rangedBotActive = false
                assistSuppressSpeed = false
            end
            return
        end
        local monsters = getMonsters()
        if #monsters == 0 or not char or not hum or hum.Health <= 0 then
            antiDebuff.rangedBotActive = false
            assistSuppressSpeed = false
            return
        end

        local bestGun, inHand = getAssistGun()
        if not bestGun then
            antiDebuff.rangedBotActive = false
            if not cfg.AutoAssist then assistSuppressSpeed = false end
            return
        end

        antiDebuff.rangedBotActive = true
        local now = os.clock()
        if bestGun ~= lastKillSeenGun then
            lastKillSeenGun = bestGun
            if inHand then killEquipReadyAt = now + 0.05 end
        end

        local wasRunning = forceWalkForAutoAssist(char, hum)

        if not inHand then
            if (now - lastKillEquipAt) >= 0.1 then
                lastKillEquipAt = now
                killEquipReadyAt = now + 0.06
                pcall(function() hum:EquipTool(bestGun) end)
            end
            return
        end

        if now < killEquipReadyAt then return end
        if ViewmodelMod and type(ViewmodelMod.getCurrent) == "function" and not ViewmodelMod.getCurrent() then
            return
        end

        local rObj = getRangedInstanceForTool(bestGun)
        if rObj and rObj.tracks and rObj.tracks.running and rObj.tracks.running.IsPlaying then
            pcall(function() rObj.tracks.running:Stop(0) end)
            wasRunning = true
        end
        if wasRunning then return end

        local ammo = tonumber(bestGun:GetAttribute("ammo")) or 0
        if ammo <= 0 then
            local maxAmmo = tonumber(bestGun:GetAttribute("maxAmmo")) or 1
            if cfg.InstantReload then
                if RemoteMessenger and (now - lastKillReloadAt) >= 0.2 then
                    lastKillReloadAt = now
                    RemoteMessenger.SendServer("reload", bestGun)
                end
                bestGun:SetAttribute("ammo", maxAmmo)
            else
                if RemoteMessenger and (now - lastKillReloadAt) >= 0.25 then
                    lastKillReloadAt = now
                    RemoteMessenger.SendServer("reload", bestGun)
                end
                return
            end
        end

        local shotCd = math.max(0.10, tonumber(bestGun:GetAttribute("cooldown")) or 0.25)
        if (now - lastKillShotAt) < shotCd then return end
        lastKillShotAt = now

        isAutoAssisting = true
        pcall(RangedMod.Fire, rObj)
        isAutoAssisting = false
    end
end

local function runAutoAssistStep(monsters, char, hum)
    if cfg.AutoKillWraith then
        local killGun = getAssistGun()
        if killGun and #monsters > 0 then
            return
        end
    end
    if not cfg.AutoAssist or not RangedMod or type(RangedMod.Fire) ~= "function" then
        antiDebuff.rangedBotActive = false
        assistSuppressSpeed = false
        return
    end
    if #monsters == 0 or not char or not hum or hum.Health <= 0 then
        antiDebuff.rangedBotActive = false
        assistSuppressSpeed = false
        return
    end
    if isAssistBlockedMode() or hasAssistedAlready() then
        antiDebuff.rangedBotActive = false
        assistSuppressSpeed = false
        return
    end

    local gun, inHand = getAssistGun()
    if not gun then
        antiDebuff.rangedBotActive = false
        assistSuppressSpeed = false
        return
    end
    antiDebuff.rangedBotActive = true

    local wasRunning = forceWalkForAutoAssist(char, hum)

    if not inHand then
        hum:EquipTool(gun)
        return
    end

    local rObj = getRangedInstanceForTool(gun)
    if rObj and rObj.tracks and rObj.tracks.running and rObj.tracks.running.IsPlaying then
        pcall(function() rObj.tracks.running:Stop(0) end)
        wasRunning = true
    end

    if wasRunning then
        return
    end

    if (os.clock() - lastAutoAssistShot) < 0.25 then return end
    lastAutoAssistShot = os.clock()

    local ammo = tonumber(gun:GetAttribute("ammo")) or 0
    if ammo <= 0 then
        if cfg.InstantReload then
            gun:SetAttribute("ammo", tonumber(gun:GetAttribute("maxAmmo")) or 10)
        elseif RemoteMessenger then
            RemoteMessenger.SendServer("reload", gun)
            return
        end
    end

    isAutoAssisting = true
    pcall(RangedMod.Fire, rObj)
    isAutoAssisting = false
end

do
    local ownerKeepCfgKeys = {
        GiftRarityColor = true,
    }
    local ownerKeepToggles = {
        MenuBlur = true,
        MenuSnow = true,
        TypewriterSounds = true,
        ClickSounds = true,
        CustomCursor = true,
        KeybindMenuOpen = true,
        GiftRarityColor = true,
    }

    antiDebuff.triggerPanicMode = function()
        for k, v in pairs(cfg) do
            if not ownerKeepCfgKeys[k] then
                if type(v) == "boolean" then
                    cfg[k] = false
                elseif k == "SpectatePlayer" then
                    cfg[k] = "None"
                end
            end
        end

        if Library and Library.Toggles then
            for tName, tog in pairs(Library.Toggles) do
                if not ownerKeepToggles[tName] and tog and type(tog.SetValue) == "function" then
                    pcall(function()
                        if tog.Value ~= false then
                            tog:SetValue(false)
                        end
                    end)
                end
            end
        end

        if Options and Options.SpectatePlayer and type(Options.SpectatePlayer.SetValue) == "function" then
            pcall(function() Options.SpectatePlayer:SetValue("None") end)
        end

        isAutoAssisting = false
        antiDebuff.rangedBotActive = false
        antiDebuff.psrStunBusy = false
        assistSuppressSpeed = false
        shopForceOpen = false
        mythicShopForceOpen = false
        if ShopMod and getgenv()._Wraith_OrigShopVisible then pcall(getgenv()._Wraith_OrigShopVisible, false) end
        if MythicShopMod and getgenv()._Wraith_OrigMythicVisible then pcall(getgenv()._Wraith_OrigMythicVisible, false) end
        if srFrame then srFrame.Visible = false end
        pcall(setFlyState, false)
        pcall(setNoclipState, false)
        pcall(setFreecamState, false)
        pcall(setRadiationBarrier, false)
        pcall(restoreCamera)
        pcall(updateSpectateCamera)
        pcall(restoreAllWeaponMods)
        pcall(clearTPWarnings)
        pcall(clearOrbESP)
        if antiDebuff.clearWraithOverlay then pcall(antiDebuff.clearWraithOverlay) end
        if antiDebuff.clearWraithHighlights then pcall(antiDebuff.clearWraithHighlights) end
        if antiDebuff.saveLuckHunterState then pcall(antiDebuff.saveLuckHunterState, false) end
        table.clear(orbCache)

        for _, info in ipairs(getMonsters()) do
            local hl = info.Model and info.Model:FindFirstChild("C4_WraithESP")
            if hl then hl:Destroy() end
        end
        for _, item in ipairs(getAllScrapAndLootItems()) do
            for _, tag in ipairs({ "C4_GiftESP", "C4_GiftTag", "C4_ScrapESP", "C4_ScrapTag" }) do
                local obj = item:FindFirstChild(tag)
                if obj then obj:Destroy() end
            end
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp and p.Character then
                local hl = p.Character:FindFirstChild("C4_PlrESP")
                local bb = p.Character:FindFirstChild("C4_PlrTag")
                if hl then hl:Destroy() end
                if bb then bb:Destroy() end
            end
        end

        local char, hum = getChar()
        if hum then
            hum.WalkSpeed = 16
            hum.JumpPower = 50
        end
        local jcd = char and char:FindFirstChild("JumpCD")
        if jcd and jcd:IsA("LocalScript") then
            jcd.Disabled = false
        end
        if StaminaMod then
            StaminaMod.isInfinite = false
        end

        if Library then
            pcall(function() Library:Notify("Panic Mode: all features disabled!", 4) end)
        end
    end
end

do
    local busy = false
    local daySkipDone = false
    local retryAfter = 0
    local lastFailReason = nil

    local function stepAutoSkipDay()
        if not alive or not cfg.AutoSkipDay then return end
        local vals = ReplicatedStorage:FindFirstChild("Values")
        local ctObj = vals and vals:FindFirstChild("currentTime")
        local curTime = ctObj and tonumber(ctObj.Value)
        if not curTime then return end
        local phase = workspace:GetAttribute("Time")
        if phase ~= "Day" or curTime > 119 then
            daySkipDone = false
            retryAfter = 0
            lastFailReason = nil
            return
        end
        if curTime <= 10 or busy or daySkipDone or os.clock() < retryAfter then return end
        if not RemoteMessenger or type(RemoteMessenger.GetFromServer) ~= "function" then return end
        local shop = workspace:FindFirstChild("shop")
        if not (shop and shop:IsA("BasePart")) then return end
        local _, hum, hrp = getChar()
        if not (hrp and hrp.Parent and hum and hum.Health > 0) then return end

        busy = true
        task.spawn(function()
            local resumeScraps = (cfg.AutoScraps == true)
            local resumeOrb = (cfg.AutoOrb == true)
            local resumePutOrb = (cfg.AutoPutOrb == true)
            if resumeScraps or resumeOrb or resumePutOrb then
                for _, fk in ipairs({ "AutoScraps", "AutoOrb", "AutoPutOrb" }) do
                    if cfg[fk] then
                        cfg[fk] = false
                        if Library and Library.Toggles and Library.Toggles[fk] then
                            pcall(function() Library.Toggles[fk]:SetValue(false) end)
                        end
                    end
                end
                local farmWaitEnd = os.clock() + 0.5
                while isFarmingScraps and os.clock() < farmWaitEnd do
                    task.wait(0.05)
                end
            end
            local _, curHum, curHrp = getChar()
            if not (curHrp and curHrp.Parent and curHum and curHum.Health > 0) then
                if (resumeScraps or resumeOrb or resumePutOrb) and alive then
                    task.wait(1)
                    if alive and cfg.AutoSkipDay then
                        local rMap = { AutoScraps = resumeScraps, AutoOrb = resumeOrb, AutoPutOrb = resumePutOrb }
                        for fk, wasOn in pairs(rMap) do
                            if wasOn then
                                cfg[fk] = true
                                if Library and Library.Toggles and Library.Toggles[fk] then
                                    pcall(function() Library.Toggles[fk]:SetValue(true) end)
                                end
                            end
                        end
                    end
                end
                busy = false
                return
            end
            local savedCF = curHrp.CFrame
            local shopCF = CFrame.new(shop.Position + Vector3.new(0, 3.5, 0))
            local ok, skipped, reason
            local execOk, err = pcall(function()
                if curHrp and curHrp.Parent then
                    curHrp.AssemblyLinearVelocity = Vector3.zero
                    curHrp.CFrame = shopCF
                end
                task.wait(1)
                if alive and cfg.AutoSkipDay and curHrp and curHrp.Parent then
                    if RemoteMessenger and type(RemoteMessenger.GetFromServer) == "function" then
                        ok, skipped, reason = pcall(RemoteMessenger.GetFromServer, "skipDay")
                    end
                end
            end)
            if curHrp and curHrp.Parent then
                curHrp.AssemblyLinearVelocity = Vector3.zero
                curHrp.CFrame = savedCF
            end
            if alive then
                if execOk and ok and skipped then
                    daySkipDone = true
                    if LibraryRef then
                        pcall(function() LibraryRef:Notify("Auto Skip Day: day skipped!", 3) end)
                    end
                elseif ok ~= nil or err ~= nil then
                    retryAfter = os.clock() + 5
                    local msg = tostring(reason or err or "denied")
                    if msg ~= lastFailReason and LibraryRef then
                        lastFailReason = msg
                        pcall(function() LibraryRef:Notify("Auto Skip Day: " .. msg, 4) end)
                    end
                end
                if resumeScraps or resumeOrb or resumePutOrb then
                    task.wait(1)
                    if alive and cfg.AutoSkipDay then
                        local rMap = { AutoScraps = resumeScraps, AutoOrb = resumeOrb, AutoPutOrb = resumePutOrb }
                        for fk, wasOn in pairs(rMap) do
                            if wasOn then
                                cfg[fk] = true
                                if Library and Library.Toggles and Library.Toggles[fk] then
                                    pcall(function() Library.Toggles[fk]:SetValue(true) end)
                                end
                            end
                        end
                    end
                end
            end
            busy = false
        end)
    end

    antiDebuff.stepAutoSkipDay = stepAutoSkipDay
    antiDebuff.onAutoSkipDayToggle = function(v)
        retryAfter = 0
        lastFailReason = nil
        if v then
            daySkipDone = false
            task.spawn(stepAutoSkipDay)
        end
    end

    local vals = ReplicatedStorage:FindFirstChild("Values")
    local ctObj = vals and vals:FindFirstChild("currentTime")
    if ctObj then
        track(ctObj:GetPropertyChangedSignal("Value"):Connect(stepAutoSkipDay))
    end
end

task.spawn(function()
    while alive do
        task.wait(0.2)
        if not alive then break end
        if setthreadidentity then pcall(setthreadidentity, 2); pcall(setthreadidentity, 8) end

        pcall(setRadiationBarrier, cfg.NoRadiation)
        if antiDebuff.wrapRemoteListeners then pcall(antiDebuff.wrapRemoteListeners) end
        if cfg.AntiDebuff and antiDebuff.clearActive then pcall(antiDebuff.clearActive, true) end
        if cfg.AutoSkipDay and antiDebuff.stepAutoSkipDay then pcall(antiDebuff.stepAutoSkipDay) end
        pcall(updateWeaponMods)
        pcall(clearClientCooldowns)
        pcall(readShopPityCounters, false)
        pcall(updateSpectateCamera)

        if cfg.AutoLoot then
            pcall(lootNearbyObjects)
        end

        local monsters = getMonsters()
        local char, hum, hrp = getChar()
        pcall(runAutoAssistStep, monsters, char, hum)

        pcall(function()
            if setthreadidentity then pcall(setthreadidentity, 2); pcall(setthreadidentity, 8) end
            local s = getGameSnapshot()
            if antiDebuff.updateSpecialRoundHud then
                antiDebuff.updateSpecialRoundHud(s, pityCounts)
            end
            SessionLabel:SetText(string.format(
                "Session: %02d:%02d | Nights: %d\nScraps: %d | Specials: %d (%s)",
                s.mins, s.secs, sessionStats.nights, sessionStats.scraps, sessionStats.specials, sessionStats.lastSpecial
            ))
            if antiDebuff.updateHomeStats then
                local pingOk, pingVal = pcall(function()
                    return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
                end)
                antiDebuff.updateHomeStats(s, pingOk and pingVal or 0)
            end
        end)

        if cfg.AutoAdrenaline and RemoteMessenger and hum and hum.Health > 0 and (os.clock() - lastAdrenaline) >= 2.5 then
            local _, nearestDist = getNearestMonster()
            if hum.Health < hum.MaxHealth * 0.75 or (nearestDist and nearestDist <= 45) then
                lastAdrenaline = os.clock()
                task.spawn(function()
                    pcall(RemoteMessenger.GetFromServer, "proceed_ability", "Adrenaline")
                end)
            end
        end

        -- Auto Parry (meleeParry when boss nearby with parry-capable weapon)
        if cfg.AutoParry and RemoteMessenger and hrp and hum and hum.Health > 0 then
            antiDebuff._lastParryAt = antiDebuff._lastParryAt or 0
            local _, nearestDist = getNearestMonster()
            if nearestDist and nearestDist <= (tonumber(cfg.AutoParryRange) or 35) then
                local char = lp.Character
                local bp = lp:FindFirstChild("Backpack")
                local parryTool = nil
                if char then
                    for _, t in ipairs(char:GetChildren()) do
                        if t:IsA("Tool") and t:GetAttribute("parryCooldown") then parryTool = t break end
                    end
                end
                if not parryTool and bp then
                    for _, t in ipairs(bp:GetChildren()) do
                        if t:IsA("Tool") and t:GetAttribute("parryCooldown") then parryTool = t break end
                    end
                end
                if parryTool then
                    local cd = tonumber(parryTool:GetAttribute("parryCooldown")) or 2
                    if (os.clock() - antiDebuff._lastParryAt) >= cd and not parryTool:GetAttribute("isSwinging") then
                        antiDebuff._lastParryAt = os.clock()
                        if parryTool.Parent == bp then hum:EquipTool(parryTool) task.wait(0.05) end
                        pcall(RemoteMessenger.SendServer, "meleeParry", parryTool)
                    end
                end
            end
        end

        -- Auto Heal Orb & Priority Heal / Drinks
        if (cfg.AutoHealOrb or cfg.AutoHealDrinks) and RemoteMessenger and hum and hum.Health > 0 then
            local hpPct = (hum.Health / math.max(1, hum.MaxHealth)) * 100
            if hpPct <= (tonumber(cfg.AutoHealThreshold) or 70) then
                local nowH = os.clock()
                antiDebuff._healCdMap = antiDebuff._healCdMap or {}
                local char = lp.Character
                local bp = lp:FindFirstChild("Backpack")

                if cfg.AutoHealOrb and (nowH - (antiDebuff._healCdMap["Heal Orb"] or 0)) >= 12 then
                    local orbTool = (char and char:FindFirstChild("Heal Orb")) or (bp and bp:FindFirstChild("Heal Orb"))
                    if orbTool and orbTool:IsA("Tool") then
                        antiDebuff._healCdMap["Heal Orb"] = nowH
                        task.spawn(function()
                            if orbTool.Parent == bp then hum:EquipTool(orbTool) task.wait(0.06) end
                            pcall(function() orbTool:Activate() end)
                        end)
                    end
                end

                if cfg.AutoHealDrinks and (nowH - (antiDebuff._lastDrinkAttempt or 0)) >= 0.8 then
                    local prioList = {
                        cfg.AutoHealPriority1, cfg.AutoHealPriority2, cfg.AutoHealPriority3,
                        cfg.AutoHealPriority4, cfg.AutoHealPriority5,
                    }
                    for _, nm in ipairs(prioList) do
                        if nm and nm ~= "None" then
                            local tool = (char and char:FindFirstChild(nm)) or (bp and bp:FindFirstChild(nm))
                            if tool and tool:IsA("Tool") then
                                local isVile = tool:GetAttribute("is_vile") == true
                                local boostActive = char and ((isVile and char:GetAttribute("vileBoost")) or (not isVile and char:GetAttribute("vitaminBoost")))
                                local localCdEnd = antiDebuff._healCdMap[nm] or 0
                                if nm == "Medkit" then
                                    if nowH >= localCdEnd then
                                        antiDebuff._lastDrinkAttempt = nowH
                                        antiDebuff._healCdMap[nm] = nowH + 5.2
                                        task.spawn(function()
                                            if tool.Parent == bp then hum:EquipTool(tool) task.wait(0.05) end
                                            pcall(RemoteMessenger.SendServer, "bandage", tool)
                                            pcall(RemoteMessenger.SendServer, "heal", tool)
                                        end)
                                        break
                                    end
                                elseif not boostActive and nowH >= localCdEnd then
                                    antiDebuff._lastDrinkAttempt = nowH
                                    local cdSec = (tonumber(tool:GetAttribute("cooldown")) or 20) + (tonumber(tool:GetAttribute("duration")) or 5)
                                    antiDebuff._healCdMap[nm] = nowH + (tool:GetAttribute("INFINITE") and cdSec or 2.0)
                                    task.spawn(function()
                                        if tool.Parent == bp then hum:EquipTool(tool) task.wait(0.05) end
                                        pcall(RemoteMessenger.SendServer, "drink", tool)
                                        pcall(RemoteMessenger.SendServer, "useVitamin", tool)
                                    end)
                                    break
                                end
                            end
                        end
                    end
                end
            end
        end

        -- Auto Shop Calculator refresh + Auto-Buy trigger (independent of Auto-Farm)
        if antiDebuff.updateShopCalc and (os.clock() - (antiDebuff._lastShopCalcTick or 0)) >= 1.5 then
            antiDebuff._lastShopCalcTick = os.clock()
            local list, total, pts = antiDebuff.updateShopCalc()
            if cfg.AutoBuyTrigger and #list > 0 and total > 0 and pts >= total and antiDebuff.runShopPurchaseNow then
                task.spawn(antiDebuff.runShopPurchaseNow, false)
            end
        end

        pcall(function()
            local wInfo = antiDebuff.getWraithEspTarget and antiDebuff.getWraithEspTarget() or nil
            local wModel = wInfo and wInfo.Model or nil
            if cfg.WraithESP and wModel then
                local col = antiDebuff.getWraithColor and antiDebuff.getWraithColor() or Color3.fromRGB(255, 45, 45)
                local hl = wModel:FindFirstChild("C4_WraithESP")
                if not hl then
                    hl = Instance.new("Highlight")
                    hl.Name = "C4_WraithESP"
                    hl.FillTransparency = 0.45
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.Parent = wModel
                end
                hl.FillColor = col
                hl.OutlineColor = Color3.new(math.min(1, col.R + 0.35), math.min(1, col.G + 0.35), math.min(1, col.B + 0.35))
            end

            for _, info in ipairs(monsters) do
                local m = info.Model
                if m ~= wModel or not cfg.WraithESP then
                    local hl = m and m:FindFirstChild("C4_WraithESP")
                    if hl then hl:Destroy() end
                end

                if hrp then
                    local dist = (info.Part.Position - hrp.Position).Magnitude
                    if cfg.AutoEvade and dist <= cfg.AutoEvadeDist and (os.clock() - lastEvade) >= 0.35 then
                        lastEvade = os.clock()
                        evadeAwayFrom(info.Part.Position)
                    end
                end
            end
            if (not cfg.WraithESP or not wModel) and antiDebuff.clearWraithHighlights then
                antiDebuff.clearWraithHighlights(wModel)
            end
        end)

        pcall(function()
            local pCol = antiDebuff.getEspColor and antiDebuff.getEspColor("PlayerRGB", "PlayerColor", "PlayerColor", Color3.fromRGB(80, 200, 255)) or Color3.fromRGB(80, 200, 255)
            local sCol = antiDebuff.getEspColor and antiDebuff.getEspColor("ScrapRGB", "ScrapColor", "ScrapColor", Color3.fromRGB(255, 210, 65)) or Color3.fromRGB(255, 210, 65)
            local gCustomCol = antiDebuff.getEspColor and antiDebuff.getEspColor("GiftRGB", "GiftColor", "GiftColor", Color3.fromRGB(255, 75, 225)) or Color3.fromRGB(255, 75, 225)
            local oCol = antiDebuff.getEspColor and antiDebuff.getEspColor("OrbRGB", "OrbColor", "OrbColor", Color3.fromRGB(0, 235, 255)) or Color3.fromRGB(0, 235, 255)

            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= lp and p.Character then
                    local hl = p.Character:FindFirstChild("C4_PlrESP")
                    local bb = p.Character:FindFirstChild("C4_PlrTag")
                    if cfg.PlayerESP then
                        if not hl then
                            hl = Instance.new("Highlight")
                            hl.Name = "C4_PlrESP"
                            hl.FillTransparency = 0.65
                            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            hl.Parent = p.Character
                        end
                        hl.FillColor = pCol
                        hl.OutlineColor = Color3.new(math.min(1, pCol.R + 0.35), math.min(1, pCol.G + 0.35), math.min(1, pCol.B + 0.35))
                        ensurePlayerESPTag(p, p.Character, hrp, pCol)
                    else
                        if hl then hl:Destroy() end
                        if bb then bb:Destroy() end
                    end
                end
            end

            local items = getAllScrapAndLootItems()
            local cachedScraps, cachedGifts = {}, {}
            for _, item in ipairs(items) do
                if antiDebuff.isGiftItem(item) then
                    local oldScrapHl = item:FindFirstChild("C4_ScrapESP")
                    local oldScrapBb = item:FindFirstChild("C4_ScrapTag")
                    if oldScrapHl then oldScrapHl:Destroy() end
                    if oldScrapBb then oldScrapBb:Destroy() end

                    local col = antiDebuff.resolveGiftColor(item, gCustomCol)
                    table.insert(cachedGifts, item)
                    local hl = item:FindFirstChild("C4_GiftESP")
                    local bb = item:FindFirstChild("C4_GiftTag")
                    if cfg.GiftESP then
                        antiDebuff.ensureGiftBillboard(item, hrp, gCustomCol)
                        if not hl then
                            hl = Instance.new("Highlight")
                            hl.Name = "C4_GiftESP"
                            hl.FillTransparency = 0.35
                            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            hl.Parent = item
                        end
                        hl.FillColor = col
                        hl.OutlineColor = Color3.new(math.min(1, col.R + 0.35), math.min(1, col.G + 0.35), math.min(1, col.B + 0.35))
                    else
                        if hl then hl:Destroy() end
                        if bb then bb:Destroy() end
                    end
                else
                    local bonus = tonumber(item:GetAttribute("bonus")) or 0
                    local minVal = tonumber(cfg.ValuableScrapMinPoints) or 4000
                    local passValuable = (not cfg.ValuableScrapESPOnly) or (bonus >= minVal)
                    local hl = item:FindFirstChild("C4_ScrapESP")
                    local bb = item:FindFirstChild("C4_ScrapTag")
                    if cfg.ScrapESP and passValuable then
                        table.insert(cachedScraps, item)
                        local col = antiDebuff.ensureScrapBillboard(item, sCol)
                        if not hl then
                            hl = Instance.new("Highlight")
                            hl.Name = "C4_ScrapESP"
                            hl.FillTransparency = 0.45
                            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            hl.Parent = item
                        end
                        hl.FillColor = col
                        hl.OutlineColor = Color3.new(math.min(1, col.R + 0.35), math.min(1, col.G + 0.35), math.min(1, col.B + 0.35))
                    else
                        if hl then hl:Destroy() end
                        if bb then bb:Destroy() end
                    end
                end
            end
            antiDebuff._espScrapItems = cachedScraps
            antiDebuff._espGiftItems = cachedGifts

            updateOrbESP(hrp, oCol)
        end)

        if (cfg.AutoScraps or cfg.AutoOrb or cfg.AutoPutOrb) and not isFarmingScraps then
            if antiDebuff.runAutoFarmCycle then
                task.spawn(antiDebuff.runAutoFarmCycle)
            elseif cfg.AutoScraps then
                task.spawn(farmAllScrapsOnce, false)
            end
        end
    end
end)

do
    local function destroyDuplicateGuis(parent)
        if not parent then return end
        for _, ch in ipairs(parent:GetChildren()) do
            if ch.Name == "C4_Wraith2DEsp" then
                pcall(function() ch:Destroy() end)
            end
        end
    end
    destroyDuplicateGuis(guiParent)
    pcall(function() destroyDuplicateGuis(game:GetService("CoreGui")) end)
    pcall(function() destroyDuplicateGuis(lp:FindFirstChild("PlayerGui")) end)
    if type(gethui) == "function" then pcall(function() destroyDuplicateGuis(gethui()) end) end

    local wraithGui = Instance.new("ScreenGui")
    wraithGui.Name = "C4_Wraith2DEsp"
    wraithGui.IgnoreGuiInset = true
    wraithGui.ResetOnSpawn = false
    wraithGui.DisplayOrder = 10
    wraithGui.Parent = guiParent

    local trackedHlModel = nil

    antiDebuff.getEspColor = function(rgbKey, optKey, cfgKey, defaultCol)
        if cfg[rgbKey] then
            local spd = math.clamp(tonumber(cfg.WraithRGBSpeed) or 0.45, 0.05, 3)
            return Color3.fromHSV((os.clock() * spd) % 1, 0.9, 1)
        end
        if Options and Options[optKey] and typeof(Options[optKey].Value) == "Color3" then
            return Options[optKey].Value
        end
        return typeof(cfg[cfgKey]) == "Color3" and cfg[cfgKey] or defaultCol
    end

    antiDebuff.getWraithColor = function()
        return antiDebuff.getEspColor("WraithRGB", "WraithColor", "WraithColor", Color3.fromRGB(255, 45, 45))
    end

    antiDebuff.getWraithEspTarget = function()
        local st = workspace:FindFirstChild("Storage")
        local function isValidOnMap(m)
            if not m or not m:IsA("Model") then return nil end
            if Players:GetPlayerFromCharacter(m) then return nil end
            if not m:IsDescendantOf(workspace) then return nil end
            if st and m:IsDescendantOf(st) then return nil end
            local root = m:FindFirstChild("HumanoidRootPart")
                or m.PrimaryPart
                or m:FindFirstChild("Torso")
                or m:FindFirstChild("UpperTorso")
                or m:FindFirstChild("Head")
                or m:FindFirstChildWhichIsA("BasePart", true)
            if not root then return nil end
            local hum = m:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health <= 0 then return nil end
            return m, root, hum
        end

        local vals = ReplicatedStorage:FindFirstChild("Values")
        local wObj = vals and vals:FindFirstChild("Wraith")
        if wObj and wObj.Value then
            local m, root, hum = isValidOnMap(wObj.Value)
            if m then
                return { Model = m, Part = root, Hum = hum }
            end
        end

        local ents = workspace:FindFirstChild("Entities")
        if ents then
            local bestInfo, bestScore = nil, -1
            for _, e in ipairs(ents:GetChildren()) do
                local m, root, hum = isValidOnMap(e)
                if m then
                    local ln = string.lower(m.Name)
                    local score = (ln:find("wraith") or ln:find("entity") or ln:find("despair") or ln:find("hades") or ln:find("tartarus") or ln:find("undead")) and 2 or 1
                    if score > bestScore then
                        bestScore = score
                        bestInfo = { Model = m, Part = root, Hum = hum }
                    end
                end
            end
            if bestInfo then
                return bestInfo
            end
        end
        return nil
    end

    antiDebuff.clearWraithHighlights = function(keepModel)
        if trackedHlModel and trackedHlModel ~= keepModel then
            local oldHl = trackedHlModel:FindFirstChild("C4_WraithESP")
            if oldHl then oldHl:Destroy() end
            trackedHlModel = nil
        end
        for _, d in ipairs(workspace:GetDescendants()) do
            if d.Name == "C4_WraithESP" and d:IsA("Highlight") and (not keepModel or d.Parent ~= keepModel) then
                pcall(function() d:Destroy() end)
            end
        end
    end

    local pool = {}
    local function getEntry(idx)
        local entry = pool[idx]
        if entry then return entry end
        local box = Instance.new("Frame")
        box.Name = "Box" .. idx
        box.AnchorPoint = Vector2.new(0.5, 0.5)
        box.BackgroundTransparency = 1
        box.BorderSizePixel = 0
        box.Visible = false
        box.Parent = wraithGui
        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(255, 40, 40)
        stroke.Thickness = 1.6
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Parent = box

        local line = Instance.new("Frame")
        line.Name = "Tracer" .. idx
        line.AnchorPoint = Vector2.new(0.5, 0.5)
        line.BackgroundColor3 = Color3.fromRGB(255, 40, 40)
        line.BorderSizePixel = 0
        line.Visible = false
        line.Parent = wraithGui

        entry = { box = box, stroke = stroke, line = line }
        pool[idx] = entry
        return entry
    end

    local function hideAllFrom(startIdx)
        for i = startIdx, #pool do
            local e = pool[i]
            if e.box.Visible then e.box.Visible = false end
            if e.line.Visible then e.line.Visible = false end
        end
    end

    antiDebuff.clearWraithOverlay = function()
        hideAllFrom(1)
    end

    antiDebuff.destroyWraithOverlay = function()
        table.clear(pool)
        if antiDebuff.clearWraithHighlights then pcall(antiDebuff.clearWraithHighlights) end
        if wraithGui and wraithGui.Parent then
            pcall(function() wraithGui:Destroy() end)
        end
    end

    track(RunService.RenderStepped:Connect(function()
        if not alive then
            hideAllFrom(1)
            return
        end

        local wCol = antiDebuff.getWraithColor()
        local pCol = antiDebuff.getEspColor("PlayerRGB", "PlayerColor", "PlayerColor", Color3.fromRGB(80, 200, 255))
        local oCol = antiDebuff.getEspColor("OrbRGB", "OrbColor", "OrbColor", Color3.fromRGB(0, 235, 255))
        local sCol = antiDebuff.getEspColor("ScrapRGB", "ScrapColor", "ScrapColor", Color3.fromRGB(255, 210, 65))
        local gCustomCol = antiDebuff.getEspColor("GiftRGB", "GiftColor", "GiftColor", Color3.fromRGB(255, 75, 225))

        local wInfo = (cfg.WraithESP or cfg.WraithBoxESP or cfg.WraithTracers) and antiDebuff.getWraithEspTarget() or nil
        local wModel = wInfo and wInfo.Model or nil

        -- Live 60fps RGB/Color update on Wraith Highlight + clear stale highlight when Wraith despawns
        if cfg.WraithESP and wModel then
            if trackedHlModel and trackedHlModel ~= wModel then
                local oldHl = trackedHlModel:FindFirstChild("C4_WraithESP")
                if oldHl then oldHl:Destroy() end
            end
            trackedHlModel = wModel
            local hl = wModel:FindFirstChild("C4_WraithESP")
            if hl then
                hl.FillColor = wCol
                hl.OutlineColor = Color3.new(math.min(1, wCol.R + 0.35), math.min(1, wCol.G + 0.35), math.min(1, wCol.B + 0.35))
            end
        elseif trackedHlModel then
            local oldHl = trackedHlModel:FindFirstChild("C4_WraithESP")
            if oldHl then oldHl:Destroy() end
            trackedHlModel = nil
        end

        if cfg.PlayerRGB and cfg.PlayerESP then
            local oOut = Color3.new(math.min(1, pCol.R + 0.35), math.min(1, pCol.G + 0.35), math.min(1, pCol.B + 0.35))
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= lp and p.Character then
                    local hl = p.Character:FindFirstChild("C4_PlrESP")
                    if hl then hl.FillColor = pCol; hl.OutlineColor = oOut end
                    local bb = p.Character:FindFirstChild("C4_PlrTag")
                    local top = bb and bb:FindFirstChild("Top")
                    if top then top.TextColor3 = pCol end
                end
            end
        end
        if cfg.OrbRGB and cfg.OrbESP then
            local oOut = Color3.new(math.min(1, oCol.R + 0.35), math.min(1, oCol.G + 0.35), math.min(1, oCol.B + 0.35))
            for orb, _ in pairs(orbCache) do
                if orb and orb.Parent then
                    local hl = orb:FindFirstChild("C4_OrbESP")
                    if hl then hl.FillColor = oCol; hl.OutlineColor = oOut end
                    local bb = orb:FindFirstChild("C4_OrbTag")
                    local lbl = bb and bb:FindFirstChild("Lbl")
                    if lbl then lbl.TextColor3 = oCol end
                end
            end
        end
        if cfg.ScrapRGB and cfg.ScrapESP and antiDebuff._espScrapItems then
            local sOut = Color3.new(math.min(1, sCol.R + 0.35), math.min(1, sCol.G + 0.35), math.min(1, sCol.B + 0.35))
            for _, item in ipairs(antiDebuff._espScrapItems) do
                if item and item.Parent then
                    local hl = item:FindFirstChild("C4_ScrapESP")
                    if hl then hl.FillColor = sCol; hl.OutlineColor = sOut end
                    local bb = item:FindFirstChild("C4_ScrapTag")
                    local lbl = bb and bb:FindFirstChild("Lbl")
                    if lbl then lbl.TextColor3 = sCol end
                end
            end
        end
        if cfg.GiftRGB and cfg.GiftESP and antiDebuff._espGiftItems then
            local gOut = Color3.new(math.min(1, gCustomCol.R + 0.35), math.min(1, gCustomCol.G + 0.35), math.min(1, gCustomCol.B + 0.35))
            for _, item in ipairs(antiDebuff._espGiftItems) do
                if item and item.Parent then
                    local hl = item:FindFirstChild("C4_GiftESP")
                    if hl then hl.FillColor = gCustomCol; hl.OutlineColor = gOut end
                    local bb = item:FindFirstChild("C4_GiftTag")
                    local lbl = bb and bb:FindFirstChild("Lbl")
                    if lbl then lbl.TextColor3 = gCustomCol end
                end
            end
        end

        local any2D = cfg.WraithBoxESP or cfg.WraithTracers
            or cfg.PlayerBoxESP or cfg.PlayerTracers
            or cfg.OrbBoxESP or cfg.OrbTracers
            or cfg.ScrapBoxESP or cfg.ScrapTracers
            or cfg.GiftBoxESP or cfg.GiftTracers
        if not any2D then
            hideAllFrom(1)
            return
        end

        local cam = workspace.CurrentCamera
        if not cam then
            hideAllFrom(1)
            return
        end

        local vp = cam.ViewportSize
        local originX, originY = vp.X * 0.5, vp.Y - 2
        local camPos = cam.CFrame.Position
        local nextIdx = 1

        local function renderTarget2D(pos, showBox, showTracer, col, baseW, baseH, minW, minH)
            if not showBox and not showTracer then return end
            local scrPos, onScreen = cam:WorldToViewportPoint(pos)
            local drawBox = showBox and scrPos.Z > 0 and onScreen
            if not drawBox and not showTracer then return end

            local e = getEntry(nextIdx)
            nextIdx += 1
            e.stroke.Color = col
            e.line.BackgroundColor3 = col

            if drawBox then
                local dist = (camPos - pos).Magnitude
                local clamped = math.clamp(dist, 0, 100)
                local farScale = dist > 100 and math.clamp(100 / dist, 0.48, 1) or 1
                local bw = (baseW + (minW - baseW) * (clamped / 100)) * farScale
                local bh = (baseH + (minH - baseH) * (clamped / 100)) * farScale
                e.box.Position = UDim2.fromOffset(scrPos.X, scrPos.Y)
                e.box.Size = UDim2.fromOffset(math.max(12, bw), math.max(12, bh))
                e.box.Visible = true
            else
                e.box.Visible = false
            end

            if showTracer then
                local tx, ty
                if scrPos.Z > 0 then
                    tx = math.clamp(scrPos.X, 2, vp.X - 2)
                    ty = math.clamp(scrPos.Y, 2, vp.Y - 2)
                else
                    local rel = cam.CFrame:PointToObjectSpace(pos)
                    local dx2, dy2 = rel.X, -rel.Y
                    local len2 = math.sqrt(dx2 * dx2 + dy2 * dy2)
                    if len2 < 1e-4 then
                        dx2, dy2, len2 = 0, 1, 1
                    end
                    local nx, ny = dx2 / len2, dy2 / len2
                    local edgeScale = math.max(vp.X, vp.Y)
                    tx = math.clamp(vp.X * 0.5 + nx * edgeScale, 2, vp.X - 2)
                    ty = math.clamp(vp.Y * 0.5 + ny * edgeScale, 2, vp.Y - 2)
                end
                local dx = tx - originX
                local dy = ty - originY
                local dist2d = math.sqrt(dx * dx + dy * dy)
                e.line.Position = UDim2.fromOffset((originX + tx) * 0.5, (originY + ty) * 0.5)
                e.line.Size = UDim2.fromOffset(math.max(1, dist2d), 1.6)
                e.line.Rotation = math.deg(math.atan2(dy, dx))
                e.line.Visible = true
            else
                e.line.Visible = false
            end
        end

        if (cfg.WraithBoxESP or cfg.WraithTracers) and wInfo and wInfo.Part and wInfo.Part.Parent then
            renderTarget2D(wInfo.Part.Position, cfg.WraithBoxESP, cfg.WraithTracers, wCol, 246, 378, 41, 63)
        end

        if cfg.PlayerBoxESP or cfg.PlayerTracers then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= lp and p.Character then
                    local prt = p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChild("Torso") or p.Character:FindFirstChild("Head")
                    if prt then
                        renderTarget2D(prt.Position, cfg.PlayerBoxESP, cfg.PlayerTracers, pCol, 210, 320, 34, 52)
                    end
                end
            end
        end

        if cfg.OrbBoxESP or cfg.OrbTracers then
            for orb, _ in pairs(orbCache) do
                if orb and orb.Parent and orb:IsDescendantOf(workspace) then
                    local bp = orb:IsA("BasePart") and orb or orb.PrimaryPart or orb:FindFirstChildWhichIsA("BasePart", true)
                    if bp then
                        renderTarget2D(bp.Position, cfg.OrbBoxESP, cfg.OrbTracers, oCol, 120, 120, 18, 18)
                    end
                end
            end
        end

        if (cfg.GiftBoxESP or cfg.GiftTracers) and antiDebuff._espGiftItems then
            for _, item in ipairs(antiDebuff._espGiftItems) do
                if item and item.Parent and item:IsDescendantOf(workspace) then
                    local bp = item:IsA("BasePart") and item or item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart", true)
                    if bp then
                        renderTarget2D(bp.Position, cfg.GiftBoxESP, cfg.GiftTracers, antiDebuff.resolveGiftColor(item, gCustomCol), 120, 120, 18, 18)
                    end
                end
            end
        end

        if (cfg.ScrapBoxESP or cfg.ScrapTracers) and antiDebuff._espScrapItems then
            for _, item in ipairs(antiDebuff._espScrapItems) do
                if item and item.Parent and item:IsDescendantOf(workspace) then
                    local bp = item:IsA("BasePart") and item or item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart", true)
                    if bp then
                        renderTarget2D(bp.Position, cfg.ScrapBoxESP, cfg.ScrapTracers, sCol, 100, 100, 15, 15)
                    end
                end
            end
        end

        hideAllFrom(nextIdx)
    end))
end

local cleaningUp = false
getgenv()._Wraith_Cleanup = function()
    if cleaningUp then return end
    cleaningUp = true
    alive = false
    isFarmingScraps = false
    pcall(function() RunService:UnbindFromRenderStep(CURSOR_BIND_NAME) end)
    pcall(function() RunService:UnbindFromRenderStep(FREECAM_BIND_NAME) end)
    restoreCamera()
    local pg = lp:FindFirstChild("PlayerGui")
    local cursorGui = pg and pg:FindFirstChild("cursor")
    if cursorGui and cursorGui:IsA("ScreenGui") then
        cursorGui.Enabled = true
    end
    setFlyState(false)
    setNoclipState(false)
    setRadiationBarrier(false)
    shopForceOpen = false
    mythicShopForceOpen = false
    if ShopMod and getgenv()._Wraith_OrigShopVisible then ShopMod.visible = getgenv()._Wraith_OrigShopVisible end
    if MythicShopMod and getgenv()._Wraith_OrigMythicVisible then MythicShopMod.visible = getgenv()._Wraith_OrigMythicVisible end
    if EerieMod and getgenv()._Wraith_OrigEerieUse then EerieMod.Use = getgenv()._Wraith_OrigEerieUse end
    if FrostOrbMod and getgenv()._Wraith_OrigFrostOrbUse then FrostOrbMod.Use = getgenv()._Wraith_OrigFrostOrbUse end
    if OrbMod and getgenv()._Wraith_OrigOrbUse then OrbMod.Use = getgenv()._Wraith_OrigOrbUse end
    if GearToolMod and getgenv()._Wraith_OrigGearToolUse then GearToolMod.Use = getgenv()._Wraith_OrigGearToolUse end
    if ToolHandlerMod and getgenv()._Wraith_OrigToolHandlerUse then ToolHandlerMod.use = getgenv()._Wraith_OrigToolHandlerUse end
    if RangedMod and getgenv()._Wraith_OrigRangedUse then RangedMod.Use = getgenv()._Wraith_OrigRangedUse end
    if hookedRumbleShake then
        for _, fnName in ipairs({ "Shake", "ShakeOnce", "ShakeSustain" }) do
            local gk = "_Wraith_OrigRumble_" .. fnName
            if getgenv()[gk] then hookedRumbleShake[fnName] = getgenv()[gk] end
        end
    end
    local jcd = lp.Character and lp.Character:FindFirstChild("JumpCD")
    if jcd and jcd:IsA("LocalScript") then jcd.Disabled = false end
    restoreAllWeaponMods()
    clearTPWarnings()
    clearOrbESP()
    if antiDebuff.clearScrapESP then antiDebuff.clearScrapESP() end
    if antiDebuff.clearGiftESP then antiDebuff.clearGiftESP() end
    if antiDebuff.clearPlayerESP then antiDebuff.clearPlayerESP() end
    table.clear(orbCache)
    for _, item in ipairs(getAllScrapAndLootItems()) do
        local ghl = item:FindFirstChild("C4_GiftESP")
        local gbb = item:FindFirstChild("C4_GiftTag")
        if ghl then ghl:Destroy() end
        if gbb then gbb:Destroy() end
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp and p.Character then
            local hl = p.Character:FindFirstChild("C4_PlrESP")
            local bb = p.Character:FindFirstChild("C4_PlrTag")
            if hl then hl:Destroy() end
            if bb then bb:Destroy() end
        end
    end
    local _, hum = getChar()
    if hum then
        hum.WalkSpeed = 16
        hum.JumpPower = 50
    end
    if RemoteMessenger and getgenv()._Wraith_OrigSendUnreliable then
        RemoteMessenger.SendServerUnreliable = getgenv()._Wraith_OrigSendUnreliable
    end
    if hookedCasterObj and getgenv()._Wraith_OrigCasterFire then
        hookedCasterObj.fire = getgenv()._Wraith_OrigCasterFire
    end
    if hookedCursorObj and getgenv()._Wraith_OrigCursorShove then
        hookedCursorObj.Shove = getgenv()._Wraith_OrigCursorShove
    end
    if VestMod and getgenv()._Wraith_OrigVestUse then VestMod.Use = getgenv()._Wraith_OrigVestUse end
    if HealerMod and getgenv()._Wraith_OrigHealerUse then HealerMod.Use = getgenv()._Wraith_OrigHealerUse end
    if VitaminsMod and getgenv()._Wraith_OrigVitaminsUse then VitaminsMod.Use = getgenv()._Wraith_OrigVitaminsUse end
    if CastObjectMod and getgenv()._Wraith_OrigGetSpread then CastObjectMod.GetSpread = getgenv()._Wraith_OrigGetSpread end
    if BlockVFXMod and getgenv()._Wraith_OrigBlockBegin then BlockVFXMod.begin = getgenv()._Wraith_OrigBlockBegin end
    if BatteriesMod and getgenv()._Wraith_OrigBatUpdate then BatteriesMod.update = getgenv()._Wraith_OrigBatUpdate end
    if NightVisionMod and getgenv()._Wraith_OrigNVUpdate then NightVisionMod.update = getgenv()._Wraith_OrigNVUpdate end
    if LanternMod and getgenv()._Wraith_OrigLanternUpdate then LanternMod.update = getgenv()._Wraith_OrigLanternUpdate end
    if DarkeyeMod and getgenv()._Wraith_OrigDarkeyeUpdate then DarkeyeMod.update = getgenv()._Wraith_OrigDarkeyeUpdate end
    if ConfigsMod and getgenv()._Wraith_OrigGetCfgVal then ConfigsMod.getConfigValue = getgenv()._Wraith_OrigGetCfgVal end
    if antiDebuff.cleanup then pcall(antiDebuff.cleanup) end
    if antiDebuff.sendPresenceBeacon then
        task.spawn(pcall, antiDebuff.sendPresenceBeacon, true)
    end
    if RangedMod and getgenv()._Wraith_OrigReload then RangedMod.Reload = getgenv()._Wraith_OrigReload end
    if RangedMod and getgenv()._Wraith_OrigFire then RangedMod.Fire = getgenv()._Wraith_OrigFire end
    if RangedMod and getgenv()._Wraith_OrigRangedUnequip then RangedMod.Unequip = getgenv()._Wraith_OrigRangedUnequip end
    if RangedMod and getgenv()._Wraith_OrigRangedSprinting then RangedMod.sprinting = getgenv()._Wraith_OrigRangedSprinting end
    assistSuppressSpeed = false
    if SprintMod and getgenv()._Wraith_OrigGetSpeed then SprintMod.getOriginalSpeed = getgenv()._Wraith_OrigGetSpeed end
    if SprintMod and getgenv()._Wraith_OrigSprintFn then SprintMod.Sprint = getgenv()._Wraith_OrigSprintFn end
    if StaminaMod and getgenv()._Wraith_OrigStaminaDeplete then StaminaMod.Deplete = getgenv()._Wraith_OrigStaminaDeplete end
    if StaminaMod then StaminaMod.isInfinite = false end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    if overlayGui and overlayGui.Parent then overlayGui:Destroy() end
    if antiDebuff.destroyWraithOverlay then pcall(antiDebuff.destroyWraithOverlay) end
    if antiDebuff.cleanupMenuFx then pcall(antiDebuff.cleanupMenuFx) end
    getgenv()._Wraith_Cleanup = nil
    if Library and not Library.Unloaded then
        pcall(function() Library:Unload() end)
    end
end

Library:OnUnload(function()
    if getgenv()._Wraith_Cleanup then
        getgenv()._Wraith_Cleanup()
    end
end)

print("[c4] Puzish Hub v8.4 loaded | Adonis patched=" .. tostring(getgenv()._Wraith_AdonisPatched) .. " | MenuKeybind=" .. tostring(Options.MenuKeybind and Options.MenuKeybind.Value))

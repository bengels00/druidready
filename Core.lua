local addonName, ns = ...
local L = ns.L

local DEFAULTS = {
    solo = true,
    hideResting = true,
    thorns = true,
    reagents = true,
    consumables = true,
    readySound = true,
    food = true,
    sleepingBag = true,
    transparency = 15, -- percent, 0 is solid
}

local frame = CreateFrame("Frame")
local isDruid, forced, dismissed, pending, category = false, false, false, false, nil
local readyCheck = false
local example = 0 -- number of the simulated example, 0 shows the real state

-- The game plays its own ready check sound first.
local SOUND_DELAY = 1

local function Print(text)
    print("|cffff7d0aDruidReady:|r " .. text)
end

local function ShouldShow()
    if forced then return true end
    if dismissed or UnitIsDeadOrGhost("player") or UnitOnTaxi("player") then return false end
    return readyCheck or not IsMounted()
end

-- Returns whether the window shows something that is missing.
function ns.Refresh()
    if not isDruid or InCombatLockdown() then return end
    ns.CreateUI()
    if example > 0 then
        ns.Render(ns.Examples()[example], true)
    elseif ShouldShow() then
        local notesOnly = not forced and not readyCheck and ns.db.hideResting and IsResting()
        return ns.Render(ns.Evaluate(ns.db, notesOnly), forced)
    else
        ns.HideUI()
    end
end

-- Many events arrive in bursts, so they are collected into one refresh.
local function QueueRefresh()
    if pending or not isDruid then return end
    pending = true
    C_Timer.After(0.1, function()
        pending = false
        ns.Refresh()
    end)
end

function ns.Dismiss()
    forced, dismissed, example = false, true, 0
    ns.HideUI()
end

local function ToggleWindow()
    if InCombatLockdown() then return Print(L.COMBAT) end
    forced, dismissed, example = not forced, false, 0
    Print(forced and L.PREVIEW_ON or L.PREVIEW_OFF)
    ns.Refresh()
end

-- Each click shows the next example, the one after the last returns to the real state.
local function Simulate()
    if InCombatLockdown() then return Print(L.COMBAT) end
    local count = #ns.Examples()
    example = (example + 1) % (count + 1)
    Print(example > 0 and L.SIMULATE_ON:format(example, count) or L.SIMULATE_OFF)
    ns.Refresh()
end

local function RegisterOptions()
    category = Settings.RegisterVerticalLayoutCategory("DruidReady")
    local function Checkbox(key, label, tooltip)
        local setting = Settings.RegisterAddOnSetting(category, "DRUIDREADY_" .. key:upper(), key, ns.db,
            Settings.VarType.Boolean, label, DEFAULTS[key])
        setting:SetValueChangedCallback(QueueRefresh)
        Settings.CreateCheckbox(category, setting, tooltip)
    end
    Checkbox("solo", L.OPT_SOLO, L.OPT_SOLO_TIP)
    Checkbox("hideResting", L.OPT_RESTING, L.OPT_RESTING_TIP)
    Checkbox("thorns", L.OPT_THORNS, L.OPT_THORNS_TIP)
    Checkbox("food", L.OPT_FOOD, L.OPT_FOOD_TIP)
    Checkbox("sleepingBag", L.OPT_SLEEPINGBAG, L.OPT_SLEEPINGBAG_TIP)
    Checkbox("reagents", L.OPT_REAGENTS, L.OPT_REAGENTS_TIP)
    Checkbox("consumables", L.OPT_CONSUMABLES, L.OPT_CONSUMABLES_TIP)
    Checkbox("readySound", L.OPT_READYSOUND, L.OPT_READYSOUND_TIP)

    local function Button(label, text, click, tooltip)
        SettingsPanel:GetLayout(category):AddInitializer(
            CreateSettingsButtonInitializer(label, text, click, tooltip, true))
    end
    Button(L.OPT_SHOW, L.OPT_SHOW_BUTTON, ToggleWindow, L.OPT_SHOW_TIP)

    local transparency = Settings.RegisterAddOnSetting(category, "DRUIDREADY_TRANSPARENCY", "transparency", ns.db,
        Settings.VarType.Number, L.OPT_TRANSPARENCY, DEFAULTS.transparency)
    transparency:SetValueChangedCallback(ns.ApplyTransparency)
    local slider = Settings.CreateSliderOptions(0, 100, 5)
    slider:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return L.PERCENT:format(value)
    end)
    Settings.CreateSlider(category, transparency, slider, L.OPT_TRANSPARENCY_TIP)
    Button(L.OPT_SIMULATE, L.OPT_SIMULATE_BUTTON, Simulate, L.OPT_SIMULATE_TIP)
    Settings.RegisterAddOnCategory(category)
end

local function ToggleTank()
    local name = (UnitInParty("target") or UnitInRaid("target")) and UnitIsPlayer("target") and ns.Plain((UnitName("target")))
    if not name then return Print(L.TANK_NONE) end
    if ns.manualTanks[name] then
        ns.manualTanks[name] = nil
        Print(L.TANK_OFF:format(name))
    else
        ns.manualTanks[name] = true
        Print(L.TANK_ON:format(name))
    end
    ns.Refresh()
end

local function PrintStatus()
    Print(("Build %s, Interface %s"):format((select(2, GetBuildInfo())), tostring((select(4, GetBuildInfo())))))
    Print(("mark=%s gift=%s thorns=%s rebirth=%s"):format(tostring(ns.markID), tostring(ns.giftID),
        tostring(ns.thornsID), tostring(ns.rebirthID)))
    Print(("needsReagents=%s economyBroken=%s rebirthUsable=%s"):format(tostring(ns.NeedsReagents()),
        tostring(ns.IsEconomyBroken()),
        tostring(ns.rebirthID and ns.Plain((C_Spell.IsSpellUsable(ns.rebirthID))))))
    Print(("food=%s rested=%s form=%s secretAuras=%s"):format((ns.BuffState("player", "food")),
        (ns.BuffState("player", "rested")), tostring(ns.Plain(GetShapeshiftFormID())),
        tostring(C_Secrets and C_Secrets.ShouldAurasBeSecret())))
    local restrictions, secrecy = ns.DescribeSecrecy()
    Print(restrictions)
    Print(secrecy)
    for _, unit in ipairs(ns.GroupUnits()) do
        Print(("%s: role=%s combat=%s mark=%s thorns=%s"):format(unit,
            tostring(ns.Plain(UnitGroupRolesAssigned(unit))), tostring(ns.Plain(UnitAffectingCombat(unit))),
            (ns.BuffState(unit, "mark")), (ns.BuffState(unit, "thorns"))))
    end
end

SLASH_DRUIDREADY1 = "/druidready"
SLASH_DRUIDREADY2 = "/dready"
SlashCmdList.DRUIDREADY = function(message)
    if not isDruid then return Print(L.NOT_DRUID) end
    if InCombatLockdown() then return Print(L.COMBAT) end
    local command = strtrim(message or ""):lower()
    if command == "show" then
        ToggleWindow()
    elseif command == "tank" then
        ToggleTank()
    elseif command == "reset" then
        ns.ResetPosition()
    elseif command == "status" then
        PrintStatus()
    elseif command == "" then
        Settings.OpenToCategory(category:GetID())
    else
        Print(L.HELP)
    end
end

local events = {}

function events.PLAYER_LOGIN()
    isDruid = select(2, UnitClass("player")) == "DRUID"
    if not isDruid then
        frame:UnregisterAllEvents()
        return
    end
    ns.UpdateSpells()
    RegisterOptions()
    -- Time left and range change without an event.
    C_Timer.NewTicker(1, ns.Refresh)
    QueueRefresh()
end

function events.PLAYER_REGEN_DISABLED()
    readyCheck, example = false, 0
    ns.StopMoving()
end

function events.PLAYER_REGEN_ENABLED()
    dismissed = false
    ns.InvalidateAuras()
    QueueRefresh()
end

-- The payload can be secret and is not needed. The window comes back even if it was dismissed.
function events.READY_CHECK()
    if InCombatLockdown() then return end
    readyCheck, dismissed, example = true, false, 0
    ns.InvalidateAuras()
    ns.Refresh()
    C_Timer.After(SOUND_DELAY, function()
        if readyCheck and ns.db.readySound and ns.Refresh() then
            PlaySound(SOUNDKIT.ALARM_CLOCK_WARNING_3)
        end
    end)
end

local function EndReadyCheck()
    readyCheck = false
    QueueRefresh()
end
events.READY_CHECK_FINISHED = EndReadyCheck
events.GROUP_LEFT = EndReadyCheck

function events.UNIT_AURA(unit)
    -- In combat nothing is shown, and everything is read again afterwards.
    if InCombatLockdown() then return end
    if ns.InvalidateAuras(ns.Plain(unit)) then QueueRefresh() end
end

function events.SPELLS_CHANGED()
    ns.UpdateSpells()
    QueueRefresh()
end

function events.BAG_UPDATE_DELAYED()
    ns.InvalidateBags()
    QueueRefresh()
end

local function InvalidateAll()
    ns.InvalidateAuras()
    QueueRefresh()
end
events.GROUP_ROSTER_UPDATE = InvalidateAll
events.PLAYER_ENTERING_WORLD = InvalidateAll
events.ADDON_RESTRICTION_STATE_CHANGED = InvalidateAll
events.UNIT_CONNECTION = InvalidateAll
events.PLAYER_UPDATE_RESTING = QueueRefresh

frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= addonName then return end
        frame:UnregisterEvent("ADDON_LOADED")
        DruidReadyDB = DruidReadyDB or {}
        ns.db = DruidReadyDB
        ns.db.mana = nil -- option of version 0.1.0
        for key, value in pairs(DEFAULTS) do
            if ns.db[key] == nil then ns.db[key] = value end
        end
        for name in pairs(events) do frame:RegisterEvent(name) end
        return
    end
    events[event](...)
end)

-- A small imitation of the game client, just large enough to run the addon outside of it.
-- It is strict on purpose: protected calls in combat, reads of secret values and unknown
-- widget methods raise an error, like they would fail in the game.

local wow = { NOW = 1000 }

local world -- what the current test says about the game
local timers, ticker, frames, namedFrames, settings, optionButtons, log, sounds

local function Fail(message)
    return function() error(message, 2) end
end

-- Stands in for a value that the game hides from addons.
wow.SECRET = setmetatable({}, {
    __index = Fail("secret value indexed"),
    __lt = Fail("secret value compared"),
    __le = Fail("secret value compared"),
    __add = Fail("secret value used in arithmetic"),
    __sub = Fail("secret value used in arithmetic"),
    __div = Fail("secret value used in arithmetic"),
    __concat = Fail("secret value used in a string"),
})

local SPELL_NAMES = {
    [1126] = "Mark of the Wild",
    [21849] = "Gift of the Wild",
    [21850] = "Gift of the Wild",
    [467] = "Thorns",
    [430] = "Drink",
    [19705] = "Well Fed",
}
local WATER = 159

-- Widgets

local PROTECTED = {
    Show = true, Hide = true, SetPoint = true, ClearAllPoints = true,
    SetHeight = true, SetSize = true, SetAttribute = true,
}

-- Methods the addon may call but whose effect no test looks at.
local IGNORED = {}
for name in ([[
    AddLine ClearAllPoints EnableMouse RegisterForClicks RegisterForDrag SetAllPoints SetBackdrop
    SetBackdropBorderColor SetClampedToScreen SetFrameStrata SetHighlightTexture SetJustifyH
    SetMovable SetOwner SetPoint SetSize SetTexCoord SetTextColor SetVertexColor
    SetWidth SetWordWrap StartMoving StopMovingOrSizing
]]):gmatch("%S+") do
    IGNORED[name] = function() end
end

local NewWidget
local METHODS = {
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
    SetText = function(self, text) self.text = text end,
    SetTexture = function(self, texture) self.texture = texture end,
    SetHeight = function(self, height) self.height = height end,
    SetAlpha = function(self, alpha) self.alpha = alpha end,
    SetAttribute = function(self, key, value) self.attributes[key] = value end,
    SetScript = function(self, name, handler) self.scripts[name] = handler end,
    SetBackdropColor = function(self, _, _, _, alpha) self.backgroundAlpha = alpha end,
    GetPoint = function() return "CENTER", nil, "CENTER", 1, 2 end,
    CreateTexture = function() return NewWidget() end,
    CreateFontString = function() return NewWidget() end,
    RegisterEvent = function(self, event) self.events[event] = true end,
    UnregisterEvent = function(self, event) self.events[event] = nil end,
    UnregisterAllEvents = function(self) self.events = {} end,
}

local WIDGET = {
    __index = function(_, name)
        -- Methods start with a capital letter, the fields of the addon do not.
        if not name:match("^%u") then return nil end
        local method = METHODS[name] or IGNORED[name] or error("unknown widget method " .. name, 2)
        return function(...)
            if PROTECTED[name] and world.combat then error("protected call in combat: " .. name, 2) end
            return method(...)
        end
    end,
}

function NewWidget()
    return setmetatable({ shown = true, attributes = {}, scripts = {}, events = {} }, WIDGET)
end

function CreateFrame(_, name, parent)
    local frame = NewWidget()
    frame.parent = parent
    frames[#frames + 1] = frame
    if name then namedFrames[name] = frame end
    return frame
end

function RegisterStateDriver(_, attribute, conditions)
    assert(attribute == "visibility" and conditions == "[combat] hide; show")
end

UIParent = NewWidget()
GameTooltip = NewWidget()

-- Lua additions of the client

function print(text) log[#log + 1] = text end
function wipe(t) for key in pairs(t) do t[key] = nil end return t end
function strtrim(text) return (text:gsub("^%s+", ""):gsub("%s+$", "")) end
function issecretvalue(value) return rawequal(value, wow.SECRET) end

-- Client state

function GetLocale() return world.locale or "enUS" end
function GetBuildInfo() return "1.60.1", "71619", "date", 16001 end
function GetTime() return wow.NOW end
function InCombatLockdown() return world.combat or false end
function IsInInstance() return world.instance or false, "party" end
function IsInRaid() return world.raid ~= nil end
function IsInGroup() return world.group or world.raid ~= nil end
function GetNumGroupMembers() return world.raid or 0 end
function IsMounted() return world.mounted or false end
function IsResting() return world.resting or false end
function UnitOnTaxi() return world.taxi or false end
function GetShapeshiftFormID() return world.form end
function GetPartyAssignment() return false end

-- Units

function UnitExists(unit) return world.units[unit] ~= nil end
function UnitName(unit) return world.units[unit] and world.units[unit].name end
function UnitClass(unit) return "class", world.units[unit].class or "MAGE", 0 end
function UnitIsConnected(unit) return not world.units[unit].offline end
function UnitIsDeadOrGhost(unit) return world.units[unit].dead or false end
function UnitIsVisible(unit) return not world.units[unit].far end
function UnitAffectingCombat() return wow.SECRET end
function UnitIsPlayer() return true end
function UnitLevel(unit) return world.units[unit].level or 30 end
function GetMaxLevelForPlayerExpansion() return 60 end
function UnitInParty(unit) return world.units[unit] ~= nil end
function UnitInRaid() return nil end
function UnitGroupRolesAssigned(unit) return world.units[unit].role or "NONE" end
-- The addon must not look at mana.
UnitPower = Fail("mana was read")
UnitPowerMax = Fail("mana was read")

C_UnitAuras = {
    GetAuraDataByIndex = function(unit, index)
        assert(not world.combat, "aura read in combat")
        return (world.units[unit].auras or {})[index]
    end,
}
C_Secrets = {
    ShouldAurasBeSecret = function() return world.secretAuras or false end,
    GetSpellAuraSecrecy = function(id) assert(id) return 2 end,
}
Enum = { AddOnRestrictionType = { Combat = 0, Encounter = 1, Map = 4 } }
C_RestrictedActions = {
    IsAddOnRestrictionActive = function(restriction)
        return world.secretAuras and restriction ~= Enum.AddOnRestrictionType.Encounter or false
    end,
}

-- Spells, items and sounds

C_Spell = {
    GetSpellName = function(id) return SPELL_NAMES[id] or "spell " .. id end,
    GetSpellTexture = function(id) return "spell icon " .. id, 1 end,
    IsSpellUsable = function(id)
        assert(id)
        return not (world.unusable or world.noMana), world.noMana or false
    end,
    IsSpellInRange = function(_, unit) return world.units[unit].range end,
}
C_SpellBook = { IsSpellKnown = function(id) return world.known[id] or false end }
C_Item = {
    GetItemCount = function(id) return world.items[id] or 0 end,
    GetItemIconByID = function(id) return "item icon " .. id end,
    GetItemNameByID = function() return nil end,
    GetItemSpell = function(id) if id == WATER then return SPELL_NAMES[430], 430 end end,
}
C_Container = {
    GetContainerNumSlots = function(bag) return bag == 0 and 1 or 0 end,
    GetItemCooldown = function(id)
        local left = (world.cooldowns or {})[id]
        if left then return wow.NOW - 10, left + 10, 1 end
        return 0, 0, 1
    end,
    GetContainerItemID = function() return world.items[WATER] and WATER or nil end,
}
SOUNDKIT = { ALARM_CLOCK_WARNING_3 = 12889 }
function PlaySound(id)
    assert(id == SOUNDKIT.ALARM_CLOCK_WARNING_3)
    sounds = sounds + 1
end
RAID_CLASS_COLORS = { DRUID = { r = 1, g = 0.49, b = 0.04 } }

-- Timers and options

C_Timer = {
    After = function(_, callback) timers[#timers + 1] = callback end,
    NewTicker = function(_, callback) ticker = callback end,
}
SlashCmdList = {}

MinimalSliderWithSteppersMixin = { Label = { Right = 2 } }
SettingsPanel = {
    GetLayout = function(_, category)
        assert(category)
        return { AddInitializer = function(_, initializer) optionButtons[#optionButtons + 1] = initializer end }
    end,
}
function CreateSettingsButtonInitializer(name, text, click, tooltip, addSearchTags)
    assert(name and text and tooltip and addSearchTags ~= nil)
    return { label = name, text = text, click = click }
end
Settings = {
    VarType = { Boolean = "boolean", Number = "number" },
    RegisterVerticalLayoutCategory = function() return { GetID = function() return 1 end } end,
    RegisterAddOnCategory = function() end,
    OpenToCategory = function() end,
    CreateCheckbox = function(_, setting, tooltip)
        assert(setting and tooltip)
        setting.tooltip = tooltip
    end,
    RegisterAddOnSetting = function(_, _, key, db, varType, label, default)
        assert(label and type(default) == varType)
        local setting = { default = default, label = label }
        function setting:SetValueChangedCallback(callback) self.callback = callback end
        function setting:Set(value)
            db[key] = value
            self:callback(value)
        end
        settings[key] = setting
        return setting
    end,
    CreateSliderOptions = function(min, max, step)
        local options = { min = min, max = max, step = step }
        function options:SetLabelFormatter(label, format)
            assert(label == MinimalSliderWithSteppersMixin.Label.Right)
            self.format = format
        end
        return options
    end,
    CreateSlider = function(_, setting, options, tooltip)
        assert(tooltip)
        setting.options = options
    end,
}

-- Starts the addon like a fresh login and returns handles to drive and inspect it.
-- The caller may keep changing the given world while the addon runs.
function wow.Start(addonPath, newWorld)
    world = newWorld
    world.known = world.known or { [1126] = true, [5232] = true, [467] = true, [20484] = true }
    world.items = world.items or {}
    timers, frames, namedFrames, settings, log, sounds = {}, {}, {}, {}, {}, 0
    ticker, optionButtons = nil, {}
    DruidReadyDB = world.saved

    local ns = {}
    for _, name in ipairs({ "Locale", "Logic", "UI", "Core" }) do
        assert(loadfile(addonPath .. "/" .. name .. ".lua"))("DruidReady", ns)
    end

    local game = { ns = ns, world = world, frames = namedFrames, settings = settings }

    -- Runs the timers that are due. Timers they start themselves wait for the next call.
    function game.Flush()
        local due = timers
        timers = {}
        for _, callback in ipairs(due) do callback() end
    end

    -- Fires an event without running the timers it starts.
    function game.Send(event, ...)
        for _, frame in ipairs(frames) do
            if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
        end
    end

    function game.Fire(event, ...)
        game.Send(event, ...)
        game.Flush()
    end

    function game.Tick() ticker() end

    -- Reads all buffs again and returns what the addon found.
    function game.Check()
        ns.InvalidateAuras()
        ticker()
        return ns.Evaluate(ns.db)
    end

    function game.Command(text) SlashCmdList.DRUIDREADY(text) end
    function game.LastMessage() return log[#log] end

    -- Returns how many sounds were played since the last call.
    function game.Sounds()
        local count = sounds
        sounds = 0
        return count
    end

    game.Send("ADDON_LOADED", "AnotherAddon")
    game.Send("ADDON_LOADED", "DruidReady")
    game.Fire("PLAYER_LOGIN")

    game.button, game.simulate = optionButtons[1], optionButtons[2]
    for _, frame in ipairs(frames) do
        if frame.title then game.window = frame end
    end
    return game
end

return wow

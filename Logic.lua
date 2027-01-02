local _, ns = ...
local L = ns.L

-- Spell ranks, lowest first.
local MARK = { 1126, 5232, 6756, 5234, 8907, 9884, 9885 }
local GIFT = { 21849, 21850 }
local THORNS = { 467, 782, 1075, 8914, 9756, 9910 }
-- Food buffs share this name, whatever bonus the food gives.
local WELL_FED = { 19705 }
local FOOD_ICON_SPELL = 1248406 -- its icon is the cheese
local SLEEPING_BAG, WELL_RESTED = 211527, 429959
local REBIRTH = { 20484, 20739, 20742, 20747, 20748 }

-- Position within the ranks. Both ranks of Gift are as strong as the two highest of Mark.
local STRENGTH = { [21849] = 6, [21850] = 7 }
for _, ranks in ipairs({ MARK, THORNS }) do
    for rank, id in ipairs(ranks) do STRENGTH[id] = rank end
end

local GIFT_REAGENT = { [21849] = 17021, [21850] = 17026 }
local REBIRTH_REAGENT = { [20484] = 17034, [20739] = 17035, [20742] = 17036, [20747] = 17037, [20748] = 17038 }

local REAGENT_ECONOMY = 1262636 -- Legacy talent, druid spells need no reagents
local BROKEN_AFTER = 3 -- seconds, a short stun or a loading screen is no reason for a hint

local MANA_POTIONS = { 2455, 3385, 3827, 6149, 13443, 13444 }
local DRINK_SPELLS = { 430, 431, 432, 1133, 1135, 1137, 22734 }

local MIN_DRINKS = 10
local MAX_BUFF_AURAS = 60

-- Cat, Bear, Dire Bear and the Moonkin forms. Travel forms are normal between pulls.
local COMBAT_FORMS = { [1] = true, [5] = true, [8] = true, [31] = true, [35] = true }

local auraCache = {}
local bagCache
ns.manualTanks = {}

-- Returns nil instead of a secret value. Comparing a secret raises an error.
local function Plain(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end
ns.Plain = Plain

local function HighestKnown(ranks)
    for i = #ranks, 1, -1 do
        if C_SpellBook.IsSpellKnown(ranks[i]) then return ranks[i] end
    end
end

function ns.UpdateSpells()
    ns.markID = HighestKnown(MARK)
    ns.giftID = HighestKnown(GIFT)
    ns.thornsID = HighestKnown(THORNS)
    ns.rebirthID = HighestKnown(REBIRTH)
end

function ns.NeedsReagents()
    return not C_SpellBook.IsSpellKnown(REAGENT_ECONOMY)
end

-- After a death the game can forget the effect of Reagent Economy until the next login.
-- Then the spells are not usable without their reagents, although the talent is known.
local unusableSince
local economyBroken = false
function ns.IsEconomyBroken()
    if ns.NeedsReagents() then
        unusableSince, economyBroken = nil, false
        return false
    end
    -- In a form, on a mount or without enough mana the spells are not usable either.
    -- That says nothing about the talent, so the last result stays.
    if IsMounted() or UnitIsDeadOrGhost("player") or GetShapeshiftFormID() ~= nil then
        unusableSince = nil
        return economyBroken
    end
    local unusable = false
    for _, id in pairs({ rebirth = ns.rebirthID, gift = ns.giftID }) do
        local usable, noMana = C_Spell.IsSpellUsable(id)
        usable, noMana = Plain(usable), Plain(noMana)
        if usable == nil or noMana ~= false then
            unusableSince = nil
            return economyBroken
        end
        if not usable then unusable = true end
    end
    if unusable then
        unusableSince = unusableSince or GetTime()
        if GetTime() - unusableSince >= BROKEN_AFTER then economyBroken = true end
    else
        unusableSince, economyBroken = nil, false
    end
    return economyBroken
end

-- Aura matching works by ID and by localized name, so ranks missing above still count.
local matcher
local function BuildMatcher()
    local ids, names = {}, {}
    local function Add(key, ranks)
        for _, id in ipairs(ranks) do
            ids[id] = key
            local name = C_Spell.GetSpellName(id)
            if name then names[name] = key end
        end
    end
    Add("mark", MARK)
    Add("mark", GIFT)
    Add("thorns", THORNS)
    Add("food", WELL_FED)
    ids[WELL_RESTED] = "rested" -- by ID only, a Legacy perk has the same name
    return { ids = ids, names = names }
end

-- Returns whether anything was cached. Without a unit, everything is dropped.
function ns.InvalidateAuras(unit)
    if not unit then
        wipe(auraCache)
        return true
    end
    local known = auraCache[unit] ~= nil
    auraCache[unit] = nil
    return known
end

function ns.InvalidateBags()
    bagCache = nil
end

local function AurasAreSecret()
    return C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret()
end

-- For the diagnostics: why buffs are hidden right now, and whether the game always (1), never (0)
-- or only sometimes (2) hides each of them.
function ns.DescribeSecrecy()
    local active, levels = {}, {}
    for name, restriction in pairs(Enum.AddOnRestrictionType) do
        if C_RestrictedActions.IsAddOnRestrictionActive(restriction) then active[#active + 1] = name end
    end
    table.sort(active)
    for _, spell in ipairs({ { "mark", ns.markID }, { "gift", GIFT[1] }, { "thorns", ns.thornsID },
        { "food", FOOD_ICON_SPELL }, { "rested", WELL_RESTED } }) do
        if spell[2] then
            levels[#levels + 1] = spell[1] .. "=" .. tostring(Plain(C_Secrets.GetSpellAuraSecrecy(spell[2])))
        end
    end
    return ("restrictions=%s"):format(#active > 0 and table.concat(active, ",") or "none"),
        "secrecy: " .. table.concat(levels, " ")
end

-- { known = bool, mark = { expires, duration }, thorns = { ... }, food = { ... } }
local function ScanAuras(unit)
    local cached = auraCache[unit]
    if cached then return cached end
    if AurasAreSecret() then return { known = false } end

    matcher = matcher or BuildMatcher()
    local result = { known = true }
    for index = 1, MAX_BUFF_AURAS do
        local aura = C_UnitAuras.GetAuraDataByIndex(unit, index, "HELPFUL")
        if not aura then break end
        local spellID, name = Plain(aura.spellId), Plain(aura.name)
        if not spellID then
            result.known = false
        else
            local key = matcher.ids[spellID] or (name and matcher.names[name])
            if key then
                result[key] = {
                    strength = STRENGTH[spellID],
                    expires = Plain(aura.expirationTime) or 0,
                    duration = Plain(aura.duration) or 0,
                }
            end
        end
    end
    if result.known then auraCache[unit] = result end
    return result
end

-- The game refuses to replace a buff with a weaker rank. Unknown ranks count as replaceable.
local function IsStrongerThanOwn(key, buff)
    if not buff.strength then return false end
    if key == "thorns" then return buff.strength > (STRENGTH[ns.thornsID] or 0) end
    return buff.strength > math.max(STRENGTH[ns.markID] or 0, STRENGTH[ns.giftID] or 0)
end

-- Returns "ok", "missing", "expiring" (plus seconds left) or "unknown".
local function BuffState(unit, key)
    local auras = ScanAuras(unit)
    local buff = auras[key]
    if not buff then return auras.known and "missing" or "unknown" end
    if buff.expires <= 0 then return "ok" end
    local left = buff.expires - GetTime()
    if left <= 0 then return "missing" end
    if left <= math.min(300, buff.duration * 0.2) and not IsStrongerThanOwn(key, buff) then
        return "expiring", left
    end
    return "ok"
end
ns.BuffState = BuffState

local function GroupUnits()
    local units = {}
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do units[#units + 1] = "raid" .. i end
    else
        units[1] = "player"
        if IsInGroup() then
            for i = 1, 4 do
                if UnitExists("party" .. i) then units[#units + 1] = "party" .. i end
            end
        end
    end
    return units
end
ns.GroupUnits = GroupUnits

local function Role(unit)
    return Plain(UnitGroupRolesAssigned(unit)) or "NONE"
end

local function IsTank(unit, name)
    return Role(unit) == "TANK"
        or (name and ns.manualTanks[name])
        or (GetPartyAssignment and Plain(GetPartyAssignment("MAINTANK", unit)))
        or false
end

local function ItemName(id)
    return C_Item.GetItemNameByID(id) or L.ITEM:format(id)
end

local function ScanBags()
    if bagCache then return bagCache end
    local drinkNames = {}
    for _, id in ipairs(DRINK_SPELLS) do
        local name = C_Spell.GetSpellName(id)
        if name then drinkNames[name] = true end
    end
    local drinkItems, drinks = {}, 0
    for bag = 0, 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local id = C_Container.GetContainerItemID(bag, slot)
            if id and not drinkItems[id] then
                local spellName = C_Item.GetItemSpell(id)
                if spellName and drinkNames[spellName] then
                    drinkItems[id] = true
                    drinks = drinks + C_Item.GetItemCount(id)
                end
            end
        end
    end
    local potions = 0
    for _, id in ipairs(MANA_POTIONS) do potions = potions + C_Item.GetItemCount(id) end
    bagCache = { drinks = drinks, potions = potions }
    return bagCache
end

-- The bag cannot be used in rested areas or while it is on cooldown, and its bonus is only experience.
local function NeedsSleepingBag(resting)
    if resting or C_Item.GetItemCount(SLEEPING_BAG) == 0 then return false end
    if UnitLevel("player") >= GetMaxLevelForPlayerExpansion() then return false end
    if BuffState("player", "rested") ~= "missing" then return false end
    local start, duration = C_Container.GetItemCooldown(SLEEPING_BAG)
    start, duration = Plain(start) or 0, Plain(duration) or 0
    return start + duration - GetTime() <= 2 -- ignores the global cooldown
end

-- A note has a text and maybe an icon. With an item, the icon is a button that uses it.
-- Shopping hints only help while a vendor is still in reach: in cities and inns, or in a
-- group on the way to the dungeon. Inside an instance it is too late.
local function BuildNotes(db, grouped, inInstance, resting, notesOnly)
    local notes = {}
    local function Add(text, icon, item)
        notes[#notes + 1] = { text = text, icon = icon, item = item }
    end
    if grouped and not resting and Role("player") == "HEALER" then
        local form = Plain(GetShapeshiftFormID())
        if form and COMBAT_FORMS[form] then Add(L.WRONG_FORM) end
    end
    if db.food and not notesOnly then
        local state, left = BuffState("player", "food")
        local icon = C_Spell.GetSpellTexture(FOOD_ICON_SPELL)
        if state == "missing" then
            Add(L.NO_FOOD, icon)
        elseif state == "expiring" then
            Add(L.FOOD_EXPIRING:format(math.floor(left / 60), math.floor(left % 60)), icon)
        end
    end
    if db.sleepingBag and not notesOnly and NeedsSleepingBag(resting) then
        Add(L.NO_RESTED, C_Item.GetItemIconByID(SLEEPING_BAG), SLEEPING_BAG)
    end
    -- Logging in again helps inside a dungeon, too.
    if db.reagents and (grouped or resting) and ns.IsEconomyBroken() then Add(L.ECONOMY_BROKEN) end
    if inInstance or not (grouped or resting) then return notes end

    if db.reagents and ns.NeedsReagents() then
        local seed = ns.rebirthID and REBIRTH_REAGENT[ns.rebirthID]
        if seed and C_Item.GetItemCount(seed) == 0 then
            Add(L.NO_SEED:format(ItemName(seed)))
        end
        local berry = ns.giftID and GIFT_REAGENT[ns.giftID]
        if berry and C_Item.GetItemCount(berry) == 0 then
            Add(L.NO_BERRY:format(ItemName(berry)))
        end
    end
    if db.consumables then
        local bags = ScanBags()
        if bags.drinks < MIN_DRINKS then Add(L.NO_WATER:format(bags.drinks)) end
        if grouped and bags.potions == 0 then Add(L.NO_POTION) end
    end
    return notes
end

local PRIORITY = { dead = 1, offline = 2, far = 3, buff = 4 }

local function CheckMember(db, unit, grouped)
    local name = Plain((UnitName(unit)))
    local row = { unit = unit, name = name or unit, class = Plain((select(2, UnitClass(unit)))) }

    if not UnitIsConnected(unit) then
        row.status, row.priority = L.OFFLINE, PRIORITY.offline
        return row
    elseif UnitIsDeadOrGhost(unit) then
        row.status, row.priority = L.DEAD, PRIORITY.dead
        return row
    elseif not UnitIsVisible(unit) then
        -- Buffs of invisible units cannot be read, so the cache would be wrong later.
        ns.InvalidateAuras(unit)
        row.status, row.priority = L.FAR, PRIORITY.far
        return row
    end

    if ns.markID then
        local state, left = BuffState(unit, "mark")
        if state == "missing" or state == "expiring" then row.mark, row.markLeft = state, left end
    end
    -- In a group Thorns belongs on the tank, solo on the player.
    if ns.thornsID and (not grouped or (db.thorns and IsTank(unit, name))) then
        local state, left = BuffState(unit, "thorns")
        if state == "missing" or state == "expiring" then row.thorns, row.thornsLeft = state, left end
    end
    if row.mark or row.thorns then
        row.priority = PRIORITY.buff
        local inRange = Plain(C_Spell.IsSpellInRange(ns.markID or ns.thornsID, unit))
        row.outOfRange = inRange == false
        return row
    end
end

-- Must only be called out of combat. With notesOnly, group members are not checked.
function ns.Evaluate(db, notesOnly)
    local grouped = IsInGroup()
    local inInstance = IsInInstance()
    local units = GroupUnits()
    local rows = {}

    if not notesOnly and (grouped or db.solo) then
        for _, unit in ipairs(units) do
            local row = CheckMember(db, unit, grouped)
            if row then rows[#rows + 1] = row end
        end
        for i, row in ipairs(rows) do row.order = i end
        table.sort(rows, function(a, b)
            if a.priority ~= b.priority then return a.priority < b.priority end
            return a.order < b.order
        end)
    end

    return {
        rows = rows,
        notes = BuildNotes(db, grouped, inInstance, IsResting(), notesOnly),
    }
end

-- Made-up results for the simulation in the options. They look like those of Evaluate, but
-- bring their own spells, so they also work before the druid has learned them.
function ns.Examples()
    local spells = { markID = ns.markID or MARK[1], giftID = ns.giftID or GIFT[1], thornsID = ns.thornsID or THORNS[1] }
    local food = C_Spell.GetSpellTexture(FOOD_ICON_SPELL)
    local examples = {
        { -- solo
            notes = {
                { text = L.NO_FOOD, icon = food },
                { text = L.NO_RESTED, icon = C_Item.GetItemIconByID(SLEEPING_BAG), item = SLEEPING_BAG },
            },
            rows = { { name = "Fennara", class = "DRUID", mark = "missing", thorns = "expiring", thornsLeft = 95 } },
        },
        { -- group in a dungeon
            notes = {
                { text = L.WRONG_FORM },
                { text = L.FOOD_EXPIRING:format(2, 30), icon = food },
            },
            rows = {
                { name = "Ellowyn", class = "PRIEST", status = L.DEAD },
                { name = "Quillon", class = "HUNTER", status = L.FAR },
                { name = "Brannok", class = "WARRIOR", mark = "expiring", markLeft = 260, thorns = "missing" },
                { name = "Tamsine", class = "MAGE", mark = "missing" },
            },
        },
        { -- shopping before the dungeon
            notes = {
                { text = L.NO_SEED:format(ItemName(REBIRTH_REAGENT[REBIRTH[#REBIRTH]])) },
                { text = L.NO_BERRY:format(ItemName(GIFT_REAGENT[GIFT[#GIFT]])) },
                { text = L.NO_WATER:format(3) },
                { text = L.NO_POTION },
            },
            rows = {},
        },
    }
    for _, example in ipairs(examples) do example.simulated, example.spells = true, spells end
    return examples
end

-- Runs all tests: lua tests/run.lua (Lua 5.1, the version the game uses)

local testPath = arg[0]:match("^(.*)[/\\]") or "."
local wow = dofile(testPath .. "/wow.lua")
local SECRET = wow.SECRET

local tests = {}
local function Test(name, run) tests[#tests + 1] = { name = name, run = run } end

local function Equal(actual, expected, what)
    if actual ~= expected then
        error(("%s: expected %s, got %s"):format(what or "value", tostring(expected), tostring(actual)), 2)
    end
end

local function Visible(game, expected, when)
    Equal(game.window.shown, expected, "window visible " .. (when or ""))
end

local function Says(game, text)
    local message = tostring(game.LastMessage())
    if not message:find(text, 1, true) then error(("expected the message %q, got %q"):format(text, message), 2) end
end

-- Fixtures

local function Buff(id, name, left, duration)
    return { spellId = id, name = name, expirationTime = wow.NOW + left, duration = duration }
end
local function Mark(left) return Buff(5232, "Mark of the Wild", left or 1500, 1800) end
local function Thorns(left) return Buff(467, "Thorns", left or 500, 600) end
local function Fed(left) return Buff(1248406, "Well Fed", left or 800, 900) end

local STOCKED = { [159] = 20, [17034] = 1, [13444] = 1 } -- water, seed, mana potion

-- Logs in a healing druid with these buffs. The world describes everything else.
local function Login(auras, world)
    world = world or {}
    world.units = world.units or {}
    world.units.player = { name = "Me", class = "DRUID", role = "HEALER", auras = auras }
    return wow.Start(testPath .. "/..", world), world, world.units.player
end

-- Buffs, solo

Test("solo: missing buffs are shown with the highest known rank", function()
    local game = Login({ Fed() })
    Visible(game, true)
    local mark, thorns = game.frames.DruidReadyMark1, game.frames.DruidReadyThorns1
    Equal(mark.shown, true)
    Equal(mark.attributes.unit, "player")
    Equal(mark.attributes.spell1, 5232)
    Equal(mark.attributes.type2, nil, "right click without Gift of the Wild")
    Equal(thorns.shown, true)
    Equal(thorns.attributes.unit, "player")
    Equal(thorns.attributes.spell1, 467)
    mark.scripts.OnEnter(mark)
end)

Test("solo: only the missing buff gets an icon", function()
    local game = Login({ Mark(), Fed() })
    Visible(game, true)
    Equal(game.frames.DruidReadyMark1.shown, false)
    Equal(game.frames.DruidReadyThorns1.shown, true)
end)

Test("solo: an expiring buff is shown with its time left", function()
    local game = Login({ Mark(), Thorns(60), Fed() })
    Visible(game, true)
    Equal(game.frames.DruidReadyThorns1.time.text, "1:00")
end)

Test("solo: the window follows buff changes", function()
    local game, _, player = Login({ Mark(), Thorns(), Fed() })
    Visible(game, false, "with all buffs")
    player.auras = { Fed() }
    game.Fire("UNIT_AURA", "player")
    Visible(game, true, "after losing buffs")
    player.auras = { Mark(), Thorns(), Fed() }
    game.Fire("UNIT_AURA", "player")
    Visible(game, false, "after buffing")
end)

Test("solo: the check can be turned off", function()
    local game = Login({ Fed() })
    game.ns.db.solo = false
    game.Check()
    Visible(game, false)
end)

Test("buffs that are not learned yet are ignored", function()
    local game = Login({ Fed() }, { known = {} })
    Visible(game, false)
end)

Test("an expiring buff is only reported if the own rank can replace it", function()
    local game, _, player = Login({}) -- knows Mark rank 2 and Thorns rank 1
    local function State(key, id, left)
        player.auras = { Buff(id, "any", left, 600) }
        game.ns.InvalidateAuras()
        return (game.ns.BuffState("player", key))
    end
    Equal(State("mark", 1126, 60), "expiring", "weaker Mark")
    Equal(State("mark", 5232, 60), "expiring", "same Mark")
    Equal(State("mark", 6756, 60), "ok", "stronger Mark")
    Equal(State("mark", 21849, 60), "ok", "stronger Gift")
    Equal(State("mark", 6756, 0), "missing", "stronger Mark after it ended")
    Equal(State("thorns", 467, 60), "expiring", "same Thorns")
    Equal(State("thorns", 782, 60), "ok", "stronger Thorns")
    game.world.known = { [9884] = true, [21849] = true }
    game.Fire("SPELLS_CHANGED")
    Equal(State("mark", 21849, 60), "expiring", "Gift as strong as the own one")
    Equal(State("mark", 9885, 60), "ok", "highest Mark")
    game.world.known = { [9884] = true, [21850] = true }
    game.Fire("SPELLS_CHANGED")
    Equal(State("mark", 9885, 60), "expiring", "own Gift is as strong")
end)

-- Food buff

Test("food: missing, expiring and present", function()
    local game, _, player = Login({ Mark(), Thorns() })
    Equal(game.ns.db.food, true, "on by default")
    Visible(game, true, "without food")
    local notes = game.Check().notes
    Equal(#notes, 1)
    Equal(notes[1].text, "Food buff missing")
    player.auras = { Mark(), Thorns(), Fed(150) }
    Equal(game.Check().notes[1].text, "Food buff ends in 2:30")
    player.auras = { Mark(), Thorns(), Fed() }
    game.Check()
    Visible(game, false, "with food")
end)

Test("food: not reported when turned off, in a city or mounted", function()
    local game, world = Login({ Mark(), Thorns() }, { items = STOCKED })
    game.ns.db.food = false
    game.Check()
    Visible(game, false, "when turned off")
    game.ns.db.food = true
    world.resting = true
    game.Check()
    Visible(game, false, "in a city")
    world.resting, world.mounted = false, true
    game.Check()
    Visible(game, false, "while mounted")
end)

Test("food: reported in a dungeon and on a ready check", function()
    local game = Login({ Mark() }, { group = true, instance = true })
    Equal(#game.Check().notes, 1)
    Visible(game, true)
    game.Fire("READY_CHECK")
    Equal(game.Sounds(), 1, "sounds")
end)

-- Sleeping bag

local BAG = 211527
local function Rested() return Buff(429959, "Well-Rested", 7000, 7200) end

Test("sleeping bag: reported if it is in the bags and the buff is missing", function()
    local game, world, player = Login({ Mark(), Thorns(), Fed() })
    Equal(game.ns.db.sleepingBag, true, "on by default")
    Visible(game, false, "without the bag")
    world.items[BAG] = 1
    game.Fire("BAG_UPDATE_DELAYED")
    Visible(game, true, "with the bag")
    Equal(game.Check().notes[1].text, "Well-Rested missing (sleeping bag)")
    player.auras = { Mark(), Thorns(), Fed(), Rested() }
    game.Fire("UNIT_AURA", "player")
    Visible(game, false, "with the buff")
    player.auras = { Mark(), Thorns(), Fed(), Buff(1, "Well-Rested", 0, 0) }
    Equal(#game.Check().notes, 1, "notes with a perk of the same name")
    local button = game.frames.DruidReadySleepingBag
    Equal(button.shown, true, "button")
    Equal(button.attributes.type1, "item")
    Equal(button.attributes.item1, "item:" .. BAG)
    Equal(button.icon.texture, "item icon " .. BAG)
    button.scripts.OnEnter(button)
    button.Hide = function() error("the button was hidden while in use") end
    game.Tick()
    button.Hide = nil
    game.ns.db.sleepingBag = false
    game.Check()
    Visible(game, false, "when turned off")
    game.Command("show")
    Equal(button.shown, false, "button when turned off")
end)

Test("notes: the icons follow their notes", function()
    local game, world, player = Login({ Mark(), Thorns() }, { items = { [BAG] = 1 } })
    local function Icons()
        local found = {}
        for i, note in ipairs(game.Check().notes) do found[i] = tostring(note.icon) end
        return table.concat(found, ", ")
    end
    Equal(Icons(), "spell icon 1248406, item icon " .. BAG)
    player.auras = { Mark(), Thorns(), Fed(150) }
    Equal(Icons(), "spell icon 1248406, item icon " .. BAG, "with food that is about to end")
    player.auras = { Mark(), Thorns(), Fed() }
    Equal(Icons(), "item icon " .. BAG, "with food")
    world.resting, world.items = true, { [159] = 3, [17034] = 1 }
    game.ns.db.hideResting = false
    Equal(Icons(), "nil", "for shopping hints")
    Equal(game.frames.DruidReadySleepingBag.shown, false, "button")
end)

Test("sleeping bag: silent when it cannot be used or has no benefit", function()
    local game, world, player = Login({ Mark(), Thorns(), Fed() }, { items = { [BAG] = 1 } })
    local function Notes(expected, when)
        game.Check()
        Visible(game, expected == 1, when)
    end
    Notes(1, "at first")
    world.cooldowns = { [BAG] = 600 }
    Notes(0, "on cooldown")
    world.cooldowns[BAG] = 1
    Notes(1, "on the global cooldown")
    world.cooldowns = nil
    world.instance = true
    Notes(1, "in a dungeon")
    world.instance = false
    player.level = 60
    Notes(0, "at the maximum level")
    player.level = 59
    world.resting, game.ns.db.hideResting = true, false
    world.items = { [BAG] = 1, [159] = 20, [17034] = 1 }
    Notes(0, "in an inn")
    world.resting, world.secretAuras = false, true
    Notes(0, "with hidden buffs")
end)

-- Group

Test("group: rows are sorted and Thorns go to the tank", function()
    local game, world = Login({ Mark(), Fed() }, {
        group = true,
        instance = true,
        known = { [9885] = true, [21850] = true, [9910] = true, [20748] = true },
        items = { [159] = 20, [13444] = 1 },
        form = 1,
        units = {
            party1 = { name = "Tank", role = "TANK", auras = { Mark(100) }, range = false },
            party2 = { name = "Dead", dead = true },
            party3 = { name = "Far", far = true },
            party4 = { name = "Offline", offline = true },
        },
    })
    local result = game.Check()
    local rows = result.rows
    Equal(#rows, 4, "rows")
    Equal(rows[1].name, "Dead")
    Equal(rows[2].name, "Offline")
    Equal(rows[3].name, "Far")
    Equal(rows[4].name, "Tank")
    Equal(rows[4].mark, "expiring")
    Equal(rows[4].thorns, "missing")
    Equal(rows[4].outOfRange, true)
    Equal(game.frames.DruidReadyMark4.attributes.spell2, 21850, "right click")
    Equal(#result.notes, 1, "notes in the dungeon")
    Equal(result.notes[1].text, "You are in a combat form")
    world.instance = false
    Equal(#game.Check().notes, 3, "notes before the dungeon")
end)

Test("group: a healer needs no Thorns", function()
    local game = Login({ Mark(), Fed() }, { group = true })
    Equal(#game.Check().rows, 0)
end)

Test("group: a tank can be marked by hand", function()
    local game = Login({ Mark(), Fed() }, {
        group = true,
        units = { party1 = { name = "Bob", auras = { Mark() } }, target = { name = "Bob" } },
    })
    Equal(#game.Check().rows, 0, "rows before")
    game.Command("tank")
    Equal(game.Check().rows[1].thorns, "missing")
    game.Command("tank")
    Equal(#game.Check().rows, 0, "rows after")
end)

Test("group: a raid of 40 overflows into one line", function()
    local units = {}
    for i = 1, 40 do units["raid" .. i] = { name = "Raider " .. i } end
    local game = Login({}, { raid = 40, units = units })
    Equal(#game.Check().rows, 40)
    Equal(game.window.more.shown, true)
    Equal(game.window.more.text, "+30 more")
end)

-- Supplies

Test("supplies: hints in the city until everything is bought", function()
    local game, world = Login({}, { resting = true, items = { [159] = 3 } })
    Visible(game, true)
    Equal(game.frames.DruidReadyMark1.parent.shown, false, "buff row in the city")
    local result = game.ns.Evaluate(game.ns.db, true)
    Equal(#result.rows, 0)
    Equal(#result.notes, 2, "seed and water")
    Equal(result.notes[2].text, "Little to drink: 3")
    world.items = STOCKED
    game.Fire("BAG_UPDATE_DELAYED")
    Visible(game, false, "after shopping")
end)

Test("supplies: no reagents needed with Reagent Economy", function()
    local game, world = Login({}, {
        resting = true,
        items = { [159] = 20 },
        known = { [5232] = true, [21850] = true, [467] = true, [20748] = true },
    })
    local function Notes() return #game.ns.Evaluate(game.ns.db, true).notes end
    Equal(Notes(), 2, "seed and berry")
    world.known[1262636] = true
    Equal(Notes(), 0, "hints with the talent")
    game.Tick()
    Visible(game, false, "with the talent")
    world.items = {}
    game.Fire("BAG_UPDATE_DELAYED")
    Equal(Notes(), 1, "water is still needed")
    world.known[1262636] = nil
    Equal(Notes(), 3, "after unlearning the talent")
end)

Test("supplies: reports when Reagent Economy has stopped working", function()
    local game, world, player = Login({ Mark(), Thorns(), Fed() }, {
        group = true,
        instance = true,
        known = { [5232] = true, [21850] = true, [467] = true, [20748] = true, [1262636] = true },
    })
    local start = wow.NOW
    local function Hint(expected, when)
        local found = false
        for _, note in ipairs(game.ns.Evaluate(game.ns.db).notes) do
            if note.text:find("Reagent Economy", 1, true) then found = true end
        end
        Equal(found, expected, "hint " .. when)
    end
    -- Checks at once and again some seconds later.
    local function Later(expected, when)
        game.ns.Evaluate(game.ns.db)
        wow.NOW = wow.NOW + 5
        Hint(expected, when)
    end
    Later(false, "while it works")
    world.noMana = true
    Later(false, "without mana")
    world.noMana, world.unusable = nil, true
    world.form = 3
    Later(false, "in travel form")
    world.form, world.mounted = nil, true
    Later(false, "on a mount")
    world.mounted, player.dead = nil, true
    Later(false, "while dead")
    player.dead = nil
    Hint(false, "right after the resurrection")
    Later(true, "after some seconds")
    world.form = 3
    Later(true, "after changing the form")
    world.form = nil
    game.ns.db.reagents = false
    Hint(false, "with the option turned off")
    game.ns.db.reagents = true
    world.group = false
    Hint(false, "solo")
    world.group, world.unusable = true, false
    Hint(false, "once it works again")
    world.unusable, world.known[1262636] = true, nil
    Later(false, "without the talent")
    wow.NOW = start
end)

Test("supplies: potions only matter in a group, nothing matters while questing solo", function()
    local game, world = Login({ Mark(), Fed() }, { items = { [17034] = 1 } })
    Equal(#game.Check().notes, 0, "solo")
    world.group = true
    Equal(#game.Check().notes, 2, "water and potion in a group")
    world.instance = true
    Equal(#game.Check().notes, 0, "in the dungeon")
end)

Test("all seven notes fit into the window", function()
    local game = Login({ Mark() }, {
        group = true,
        form = 1,
        known = { [5232] = true, [20484] = true, [21850] = true },
        items = { [BAG] = 1 },
    })
    Equal(#game.Check().notes, 7)
    Equal(game.frames.DruidReadyFrame.height, 28 + 5 * 16 + 2 * 24 + 8, "title, five lines, two with icons and padding")
end)

-- Secret values

Test("secret: hidden buffs are unknown, not missing", function()
    local game, world, player = Login({ { spellId = SECRET, name = SECRET } }, { instance = true, group = true })
    Equal(game.ns.BuffState("player", "mark"), "unknown")
    Equal(#game.Check().rows, 0)
    Equal(#game.Check().notes, 0)
    player.auras, world.secretAuras = {}, true
    game.ns.InvalidateAuras()
    Equal(game.ns.BuffState("player", "mark"), "unknown", "while auras are restricted")
    game.Fire("UNIT_AURA", SECRET)
end)

Test("buffs of unknown ranks are recognized by name", function()
    local game = Login({ { spellId = 999999, name = "Mark of the Wild", expirationTime = 0, duration = 0 } })
    Equal(game.ns.BuffState("player", "mark"), "ok")
end)

-- Window

Test("combat: nothing protected is touched, the window returns afterwards", function()
    local game, world = Login({})
    game.Fire("PLAYER_REGEN_DISABLED")
    world.combat = true
    game.Fire("UNIT_AURA", "player")
    game.Fire("GROUP_ROSTER_UPDATE")
    game.Tick()
    game.Command("show")
    Says(game, "Not possible in combat")
    game.ns.Dismiss()
    world.combat = false
    game.Fire("PLAYER_REGEN_ENABLED")
    Visible(game, true)
end)

Test("the X hides the window until after the next fight", function()
    local game = Login({})
    game.ns.Dismiss()
    game.Tick()
    Visible(game, false, "after the X")
    game.Fire("PLAYER_REGEN_ENABLED")
    Visible(game, true, "after the fight")
end)

Test("the window is hidden while mounted, flying or dead", function()
    local game, world, player = Login({})
    for _, state in ipairs({ "mounted", "taxi" }) do
        world[state] = true
        game.Tick()
        Visible(game, false, state)
        world[state] = false
        game.Tick()
        Visible(game, true, "after " .. state)
    end
    player.dead = true
    game.Tick()
    Visible(game, false, "dead")
end)

Test("commands run without errors", function()
    local game = Login({})
    for _, command in ipairs({ "", "status", "reset", "nonsense", "show", " SHOW " }) do game.Command(command) end
end)

Test("status: names the reasons for hidden buffs", function()
    local game = Login({}, { known = { [5232] = true } })
    Equal((game.ns.DescribeSecrecy()), "restrictions=none")
    game.world.secretAuras = true
    game.Fire("ADDON_RESTRICTION_STATE_CHANGED")
    local restrictions, secrecy = game.ns.DescribeSecrecy()
    Equal(restrictions, "restrictions=Combat,Map")
    Equal(secrecy, "secrecy: mark=2 gift=2 food=2 rested=2", "without Thorns")
    game.Command("status")
    Says(game, "player: role=HEALER combat=nil mark=unknown thorns=unknown")
end)

-- Ready check

local function PartyWithMissingMark(world)
    world = world or {}
    world.group, world.instance = true, true
    world.units = { party1 = { name = "Anna", auras = {} } }
    return Login({ Mark(), Fed() }, world)
end

Test("ready check: brings a dismissed window back with one sound", function()
    local game = PartyWithMissingMark()
    game.ns.Dismiss()
    game.Fire("READY_CHECK", SECRET, SECRET)
    Visible(game, true)
    game.Fire("READY_CHECK_FINISHED", false)
    Visible(game, true, "after the ready check")
    Equal(game.Sounds(), 1, "sounds")
end)

Test("ready check: the X still works and stops the sound", function()
    local game = PartyWithMissingMark()
    game.Send("READY_CHECK")
    game.ns.Dismiss()
    game.Flush()
    Visible(game, false)
    Equal(game.Sounds(), 0, "sounds")
end)

Test("ready check: no sound if it ends before the sound starts", function()
    local game = PartyWithMissingMark()
    game.Send("READY_CHECK")
    game.Send("READY_CHECK_FINISHED")
    game.Flush()
    Equal(game.Sounds(), 0, "sounds")
end)

Test("ready check: the sound can be turned off", function()
    local game = PartyWithMissingMark()
    game.ns.db.readySound = false
    game.Fire("READY_CHECK")
    Visible(game, true)
    Equal(game.Sounds(), 0, "sounds")
end)

Test("ready check: also works while mounted and in a city, but only until it ends", function()
    for _, case in ipairs({ { "mounted", "READY_CHECK_FINISHED" }, { "resting", "GROUP_LEFT" } }) do
        local state, ending = case[1], case[2]
        local game = PartyWithMissingMark({ [state] = true })
        Visible(game, false, state .. " before")
        game.Fire("READY_CHECK")
        Visible(game, true, state)
        Equal(game.frames.DruidReadyMark1.parent.shown, true, "buff row")
        Equal(game.Sounds(), 1, "sounds")
        game.Fire(ending)
        Visible(game, false, state .. " after")
    end
end)

Test("ready check: silent if nothing is missing", function()
    local game, world = PartyWithMissingMark()
    world.units.party1.auras = { Mark() }
    game.Fire("READY_CHECK")
    Visible(game, false)
    game.Command("show")
    game.Fire("READY_CHECK")
    Visible(game, true, "when forced")
    Equal(game.Sounds(), 0, "sounds")
end)

Test("ready check: silent in combat, on a pull and while dead", function()
    local game, world, player = PartyWithMissingMark()
    world.combat = true
    game.Fire("READY_CHECK")
    world.combat = false
    game.Send("READY_CHECK")
    game.Send("PLAYER_REGEN_DISABLED")
    world.combat = true
    game.Flush()
    world.combat = false
    player.dead = true
    game.Fire("READY_CHECK")
    Visible(game, false, "dead")
    Equal(game.Sounds(), 0, "sounds")
end)

-- Options

Test("options: background transparency", function()
    local game, world = Login({})
    local function Background(expected)
        Equal(("%.2f"):format(game.window.backgroundAlpha), expected, "background alpha")
    end
    local transparency = game.settings.transparency
    Equal(transparency.default, 15)
    Equal(transparency.options.min, 0)
    Equal(transparency.options.max, 100)
    Equal(transparency.options.step, 5)
    Equal(transparency.options.format(5), "5%")
    Background("0.85")
    transparency:Set(100)
    Background("0.00")
    Visible(game, true, "when transparent")
    transparency:Set(0)
    Background("1.00")
    world.combat = true
    transparency:Set(40)
    Background("0.60")
    Equal(game.ns.db.transparency, 40, "saved")
end)

Test("options: the button does the same as the show command", function()
    local game, world = Login({ Mark(), Thorns(), Fed() })
    Visible(game, false, "at first")
    game.button.click()
    Visible(game, true, "after the button")
    Says(game, "Window is forced on")
    game.Command("show")
    Visible(game, false, "after the command")
    game.button.click()
    game.ns.Dismiss()
    game.button.click()
    Visible(game, true, "one click after the X")
    game.button.click()
    world.combat = true
    game.button.click()
    Says(game, "Not possible in combat")
    world.combat = false
    game.Tick()
    Visible(game, false, "after a click in combat")
end)

Test("simulation: each click shows the next example, then the real state", function()
    -- Mounted and without any spells, so the real window would be empty and hidden.
    local game = Login({}, { known = {}, mounted = true })
    local mark, bag = game.frames.DruidReadyMark1, game.frames.DruidReadySleepingBag
    local function Click(message, visible)
        game.simulate.click()
        Says(game, message)
        game.Tick()
        Visible(game, visible, message)
    end
    Visible(game, false, "before")
    Click("Example 1 of 3", true)
    Equal(mark.shown, true, "Mark, solo")
    Equal(mark.attributes.type1, nil, "left click on Mark")
    Equal(mark.attributes.type2, nil, "right click on Mark")
    Equal(bag.shown, true, "sleeping bag")
    Equal(bag.attributes.type1, nil, "click on the sleeping bag")
    Click("Example 2 of 3", true)
    Equal(bag.shown, false, "sleeping bag in a group")
    Equal(game.frames.DruidReadyThorns3.shown, true, "Thorns on the tank")
    Click("Example 3 of 3", true)
    Equal(mark.parent.shown, false, "rows while shopping")
    Click("Simulation ended", false)
end)

Test("simulation: the icons work again afterwards", function()
    local game = Login({}, { items = { [BAG] = 1 } })
    local mark, bag = game.frames.DruidReadyMark1, game.frames.DruidReadySleepingBag
    game.simulate.click()
    Equal(mark.attributes.type1, nil, "Mark while simulated")
    game.Command("show")
    Equal(mark.attributes.type1, "spell", "Mark")
    Equal(mark.attributes.unit, "player")
    Equal(bag.attributes.type1, "item", "sleeping bag")
end)

Test("simulation: ends with the X, a fight and a ready check", function()
    local game, world = Login({ Mark(), Thorns(), Fed() }, { items = STOCKED })
    local function Simulated(when)
        game.simulate.click()
        Says(game, "Example 1 of 3")
        Visible(game, true, when)
    end
    Simulated("before the X")
    game.ns.Dismiss()
    game.Tick()
    Visible(game, false, "after the X")
    Simulated("before the fight")
    game.Fire("PLAYER_REGEN_DISABLED")
    world.combat = true
    game.simulate.click()
    Says(game, "Not possible in combat")
    world.combat = false
    game.Fire("PLAYER_REGEN_ENABLED")
    Visible(game, false, "after the fight")
    Simulated("before the ready check")
    game.Fire("READY_CHECK")
    Visible(game, false, "after the ready check")
    Equal(game.Sounds(), 0, "sounds")
end)

Test("options: names fit into the menu, checkboxes explain themselves", function()
    local MAX_LENGTH = 28 -- the menu cuts off after about 30 characters
    for _, locale in ipairs({ "enUS", "deDE" }) do
        local game = Login({}, { locale = locale })
        local function Fits(label)
            local _, length = label:gsub("[^\128-\191]", "") -- counts UTF-8 characters
            Equal(length <= MAX_LENGTH, true, ("%q (%s) fits"):format(label, locale))
        end
        Fits(game.button.label)
        Fits(game.simulate.label)
        for key, setting in pairs(game.settings) do
            Fits(setting.label)
            if key ~= "transparency" then
                Equal(setting.tooltip ~= setting.label, true, key .. " has its own tooltip")
            end
        end
    end
end)

Test("options: saved values are kept, old ones removed", function()
    local game = Login({}, { saved = { food = false, mana = true } })
    Equal(game.ns.db.food, false)
    Equal(game.ns.db.thorns, true, "default")
    Equal(game.ns.db.mana, nil)
end)

-- Other clients and characters

-- "%s: %d%%" becomes "%s %d".
local function Placeholders(text)
    local found = {}
    for placeholder in text:gsub("%%%%", ""):gmatch("%%%d*[ds]") do found[#found + 1] = placeholder end
    return table.concat(found, " ")
end

Test("translation: German texts are used and complete", function()
    local english = Login({}).ns.L
    local game = Login({}, { locale = "deDE" })
    local german = game.ns.L
    Equal(game.settings.transparency.options.format(15), "15 %")
    for key, text in pairs(english) do
        Equal(type(german[key]), "string", key)
        Equal(Placeholders(german[key]), Placeholders(text), "placeholders of " .. key)
    end
    for key in pairs(german) do Equal(type(english[key]), "string", key) end
end)

Test("other classes: the addon stays inactive", function()
    local game = wow.Start(testPath .. "/..", { units = { player = { name = "Me", class = "MAGE" } } })
    Equal(game.window, nil)
    game.Command("")
    Says(game, "not a druid")
end)

-- Runner

local failed = 0
for _, test in ipairs(tests) do
    local ok, message = xpcall(test.run, debug.traceback)
    if not ok then
        failed = failed + 1
        io.write("FAIL  ", test.name, "\n", message, "\n\n")
    end
end
io.write(("%d tests, %d failed\n"):format(#tests, failed))
os.exit(failed == 0 and 0 or 1)

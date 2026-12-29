local _, ns = ...

local L = {
    TITLE = "Druid ready check",
    READY = "Everything ready",
    DEAD = "dead",
    OFFLINE = "offline",
    FAR = "too far away",
    MORE = "+%d more",
    WRONG_FORM = "You are in a combat form",
    NO_SEED = "Missing for Rebirth: %s",
    NO_BERRY = "Missing for the group buff: %s",
    NO_WATER = "Little to drink: %d",
    NO_POTION = "No mana potion",
    NO_FOOD = "Food buff missing",
    FOOD_EXPIRING = "Food buff ends in %d:%02d",
    NO_RESTED = "Well-Rested missing (sleeping bag)",
    CLICK_CAST = "Click: cast on %s",
    CLICK_GROUP = "Right-click: %s",
    CLOSE = "Hide until after the next fight",
    ITEM = "item %d",

    -- The options menu cuts off long names, so the details are in the tooltips (_TIP).
    OPT_SOLO = "My own buffs when solo",
    OPT_SOLO_TIP = "Checks your own Mark and Thorns when you are not in a group.",
    OPT_RESTING = "Only shopping in cities",
    OPT_RESTING_TIP = "In cities and inns, the window only shows what you still need to buy. Missing buffs are not shown there, except on a ready check.",
    OPT_THORNS = "Thorns on tanks",
    OPT_THORNS_TIP = "Checks in a group whether the tanks have Thorns.",
    OPT_REAGENTS = "Reagents",
    OPT_REAGENTS_TIP = "Checks before the dungeon whether you have the reagents for Rebirth and Gift of the Wild.",
    OPT_FOOD = "My food buff",
    OPT_FOOD_TIP = "Shows when your own food buff is missing or about to end.",
    OPT_SLEEPINGBAG = "Sleeping bag buff",
    OPT_SLEEPINGBAG_TIP = "Shows when you carry the Cozy Sleeping Bag, can use it and Well-Rested is missing. Not in cities and inns or at the maximum level.",
    OPT_CONSUMABLES = "Water and mana potions",
    OPT_CONSUMABLES_TIP = "Checks before the dungeon whether you have enough to drink and, in a group, a mana potion.",
    OPT_READYSOUND = "Ready check sound",
    OPT_READYSOUND_TIP = "Plays a sound on a ready check if something is missing.",
    OPT_SHOW = "Always show the window",
    OPT_SHOW_BUTTON = "Turn on/off",
    OPT_SHOW_TIP = "Keeps the window on screen out of combat, even if nothing is missing. Click again to switch back. Same as /druidready show.",
    OPT_TRANSPARENCY = "Background transparency",
    OPT_TRANSPARENCY_TIP = "0% is solid, 100% is invisible. Text, icons and border stay visible. Use the button above to see the window while you adjust it.",
    PERCENT = "%d%%",

    HELP = "/druidready – options, show – force the window, tank – mark target as tank, reset – reset position, status – diagnostics",
    PREVIEW_ON = "Window is forced on.",
    PREVIEW_OFF = "Window is automatic again.",
    TANK_ON = "%s is now treated as tank.",
    TANK_OFF = "%s is no longer treated as tank.",
    TANK_NONE = "Target a member of your group first.",
    COMBAT = "Not possible in combat.",
    NOT_DRUID = "This character is not a druid.",
}

if GetLocale() == "deDE" then
    L.TITLE = "Druiden-Check"
    L.READY = "Alles bereit"
    L.DEAD = "tot"
    L.OFFLINE = "offline"
    L.FAR = "zu weit weg"
    L.MORE = "+%d weitere"
    L.WRONG_FORM = "Du bist in einer Kampfgestalt"
    L.NO_SEED = "Fehlt für Wiedergeburt: %s"
    L.NO_BERRY = "Fehlt für den Gruppenbuff: %s"
    L.NO_WATER = "Wenig zu trinken: %d"
    L.NO_POTION = "Kein Manatrank"
    L.NO_FOOD = "Nahrungsbuff fehlt"
    L.FOOD_EXPIRING = "Nahrungsbuff endet in %d:%02d"
    L.NO_RESTED = "Gut erholt fehlt (Schlafsack)"
    L.CLICK_CAST = "Klick: auf %s wirken"
    L.CLICK_GROUP = "Rechtsklick: %s"
    L.CLOSE = "Bis nach dem nächsten Kampf ausblenden"
    L.ITEM = "Gegenstand %d"

    L.OPT_SOLO = "Eigene Buffs auch solo"
    L.OPT_SOLO_TIP = "Prüft dein eigenes Mal und deine eigenen Dornen, wenn du nicht in einer Gruppe bist."
    L.OPT_RESTING = "In Städten nur Einkäufe"
    L.OPT_RESTING_TIP = "In Städten und Gasthäusern zeigt das Fenster nur, was du noch einkaufen musst. Fehlende Buffs erscheinen dort nicht, außer beim Bereitschaftscheck."
    L.OPT_THORNS = "Dornen auf Tanks"
    L.OPT_THORNS_TIP = "Prüft in der Gruppe, ob die Tanks Dornen haben."
    L.OPT_REAGENTS = "Reagenzien"
    L.OPT_REAGENTS_TIP = "Prüft vor dem Dungeon, ob du die Reagenzien für Wiedergeburt und Gabe der Wildnis dabeihast."
    L.OPT_FOOD = "Eigener Nahrungsbuff"
    L.OPT_FOOD_TIP = "Zeigt an, wenn dein eigener Nahrungsbuff fehlt oder bald endet."
    L.OPT_SLEEPINGBAG = "Schlafsack-Buff"
    L.OPT_SLEEPINGBAG_TIP = "Zeigt an, wenn du den Schlafsack dabeihast, ihn benutzen kannst und „Gut erholt“ fehlt. Nicht in Städten und Gasthäusern oder auf der Höchststufe."
    L.OPT_CONSUMABLES = "Wasser und Manatränke"
    L.OPT_CONSUMABLES_TIP = "Prüft vor dem Dungeon, ob du genug zu trinken und in der Gruppe einen Manatrank dabeihast."
    L.OPT_READYSOUND = "Ton beim Bereitschaftscheck"
    L.OPT_READYSOUND_TIP = "Spielt beim Bereitschaftscheck einen Ton ab, wenn etwas fehlt."
    L.OPT_SHOW = "Fenster immer anzeigen"
    L.OPT_SHOW_BUTTON = "Ein-/ausschalten"
    L.OPT_SHOW_TIP = "Zeigt das Fenster außerhalb des Kampfes dauerhaft, auch wenn nichts fehlt. Ein weiterer Klick schaltet zurück. Wie /druidready show."
    L.OPT_TRANSPARENCY = "Hintergrundtransparenz"
    L.OPT_TRANSPARENCY_TIP = "0 % ist deckend, 100 % unsichtbar. Schrift, Symbole und Rahmen bleiben sichtbar. Mit dem Knopf darüber siehst du das Fenster beim Einstellen."
    L.PERCENT = "%d %%"

    L.HELP = "/druidready – Optionen, show – Fenster erzwingen, tank – Ziel als Tank merken, reset – Position zurücksetzen, status – Diagnose"
    L.PREVIEW_ON = "Fenster wird immer angezeigt."
    L.PREVIEW_OFF = "Fenster ist wieder automatisch."
    L.TANK_ON = "%s gilt jetzt als Tank."
    L.TANK_OFF = "%s gilt nicht mehr als Tank."
    L.TANK_NONE = "Wähle zuerst ein Gruppenmitglied als Ziel."
    L.COMBAT = "Im Kampf nicht möglich."
    L.NOT_DRUID = "Dieser Charakter ist kein Druide."
end

ns.L = L

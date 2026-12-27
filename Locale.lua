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
    NO_FOOD = "Food buff missing (+5% experience)",
    FOOD_EXPIRING = "Food buff ends in %d:%02d",
    CLICK_CAST = "Click: cast on %s",
    CLICK_GROUP = "Right-click: %s",
    CLOSE = "Hide until after the next fight",
    ITEM = "item %d",

    OPT_SOLO = "Check my own Mark and Thorns when solo",
    OPT_RESTING = "In cities and inns, only show what to buy",
    OPT_THORNS = "Check Thorns on tanks in a group",
    OPT_REAGENTS = "Check reagents",
    OPT_FOOD = "Check my food buff (+5% experience)",
    OPT_CONSUMABLES = "Check water and mana potions before the dungeon",
    OPT_READYSOUND = "Play a sound on a ready check if something is missing",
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
    L.NO_FOOD = "Essensbuff fehlt (+5 % Erfahrung)"
    L.FOOD_EXPIRING = "Essensbuff endet in %d:%02d"
    L.CLICK_CAST = "Klick: auf %s wirken"
    L.CLICK_GROUP = "Rechtsklick: %s"
    L.CLOSE = "Bis nach dem nächsten Kampf ausblenden"
    L.ITEM = "Gegenstand %d"

    L.OPT_SOLO = "Eigenes Mal und eigene Dornen auch allein prüfen"
    L.OPT_RESTING = "In Städten und Gasthäusern nur Einkaufshinweise zeigen"
    L.OPT_THORNS = "In der Gruppe Dornen auf Tanks prüfen"
    L.OPT_REAGENTS = "Reagenzien prüfen"
    L.OPT_FOOD = "Eigenen Essensbuff prüfen (+5 % Erfahrung)"
    L.OPT_CONSUMABLES = "Wasser und Manatränke vor dem Dungeon prüfen"
    L.OPT_READYSOUND = "Ton beim Bereitschaftscheck, wenn etwas fehlt"
    L.OPT_SHOW = "Fenster immer anzeigen"
    L.OPT_SHOW_BUTTON = "Ein-/ausschalten"
    L.OPT_SHOW_TIP = "Zeigt das Fenster außerhalb des Kampfes dauerhaft, auch wenn nichts fehlt. Ein weiterer Klick schaltet zurück. Wie /druidready show."
    L.OPT_TRANSPARENCY = "Durchsichtigkeit des Hintergrunds"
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

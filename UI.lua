local _, ns = ...
local L = ns.L

local WIDTH, PADDING = 240, 8
local ROW_HEIGHT, NOTE_HEIGHT, ICON = 24, 16, 20
local MAX_ROWS, MAX_NOTES = 10, 7

local root, main
local rows, notes = {}, {}
local bagButton

local function ClassColor(class)
    local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if color then return color.r, color.g, color.b end
    return 1, 1, 1
end

local function ShowTooltip(button)
    if not button.spellName then return end
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(button.spellName)
    GameTooltip:AddLine(L.CLICK_CAST:format(button.targetName or ""), 1, 1, 1)
    if button.groupSpellName then
        GameTooltip:AddLine(L.CLICK_GROUP:format(button.groupSpellName), 1, 1, 1)
    end
    GameTooltip:Show()
end

local function ShowBagTooltip(button)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.CLICK_BAG)
    GameTooltip:Show()
end

local function CreateSecureButton(parent, name, showTooltip)
    local button = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
    button:SetSize(ICON, ICON)
    button:RegisterForClicks("AnyUp", "AnyDown")
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.time = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    button.time:SetPoint("BOTTOMRIGHT", 1, 0)
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    button:SetScript("OnEnter", showTooltip)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button:Hide()
    return button
end

local function CreateRow(index)
    local row = CreateFrame("Frame", nil, main)
    row:SetSize(WIDTH - 2 * PADDING, ROW_HEIGHT)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.name:SetPoint("LEFT")
    row.name:SetWidth(110)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.status = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.status:SetPoint("RIGHT")
    row.mark = CreateSecureButton(row, "DruidReadyMark" .. index, ShowTooltip)
    row.mark:SetPoint("RIGHT")
    row.thorns = CreateSecureButton(row, "DruidReadyThorns" .. index, ShowTooltip)
    row.thorns:SetPoint("RIGHT", -(ICON + 4), 0)
    row:Hide()
    return row
end

local function ApplyPosition()
    local position = ns.db.position
    root:ClearAllPoints()
    if position then
        root:SetPoint(position.point, UIParent, position.relativePoint, position.x, position.y)
    else
        root:SetPoint("CENTER", UIParent, "CENTER", 320, 60)
    end
end

function ns.ResetPosition()
    ns.db.position = nil
    if root then ApplyPosition() end
end

-- Only the background fades; text, icons and border stay readable.
function ns.ApplyTransparency()
    if main then main:SetBackdropColor(0.05, 0.07, 0.05, 1 - ns.db.transparency / 100) end
end

function ns.StopMoving()
    if not root or not root.moving then return end
    root.moving = false
    root:StopMovingOrSizing()
    local point, _, relativePoint, x, y = root:GetPoint(1)
    ns.db.position = { point = point, relativePoint = relativePoint, x = x, y = y }
end

-- The secure buttons make every parent protected, so nothing here can be shown, hidden or
-- resized in combat. The state driver on the root hides the whole window instead.
function ns.CreateUI()
    if root then return end
    root = CreateFrame("Frame", "DruidReadyFrame", UIParent, "SecureHandlerStateTemplate")
    root:SetSize(WIDTH, 60)
    root:SetMovable(true)
    root:SetClampedToScreen(true)
    root:SetFrameStrata("MEDIUM")
    ApplyPosition()
    RegisterStateDriver(root, "visibility", "[combat] hide; show")

    main = CreateFrame("Frame", nil, root, "BackdropTemplate")
    main:SetAllPoints()
    main:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    ns.ApplyTransparency()
    main:SetBackdropBorderColor(1, 0.49, 0.04, 0.8)
    main:EnableMouse(true)
    main:RegisterForDrag("LeftButton")
    main:SetScript("OnDragStart", function()
        if InCombatLockdown() then return end
        root.moving = true
        root:StartMoving()
    end)
    main:SetScript("OnDragStop", ns.StopMoving)

    main.title = main:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    main.title:SetPoint("TOPLEFT", PADDING, -PADDING)
    main.title:SetText(L.TITLE)

    local close = CreateFrame("Button", nil, main, "UIPanelCloseButton")
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", -2, -2)
    close:SetScript("OnClick", function() ns.Dismiss() end)
    close:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L.CLOSE)
        GameTooltip:Show()
    end)
    close:SetScript("OnLeave", function() GameTooltip:Hide() end)

    for i = 1, MAX_NOTES do
        notes[i] = main:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        notes[i]:SetJustifyH("LEFT")
        notes[i]:SetWordWrap(false)
        notes[i].icon = main:CreateTexture(nil, "ARTWORK")
        notes[i].icon:SetSize(ICON, ICON)
        notes[i].icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        notes[i].icon:Hide()
    end
    bagButton = CreateSecureButton(main, "DruidReadySleepingBag", ShowBagTooltip)
    for i = 1, MAX_ROWS do rows[i] = CreateRow(i) end
    main.more = main:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    main:Hide()
end

-- Simulated buttons look real, but do nothing when clicked.
local function SetBuffButton(button, state, left, spellID, groupSpellID, data, simulated)
    if not state or not spellID then
        button:Hide()
        return
    end
    button.spellName = C_Spell.GetSpellName(spellID)
    button.groupSpellName = groupSpellID and C_Spell.GetSpellName(groupSpellID) or nil
    button.targetName = data.name
    button.icon:SetTexture((C_Spell.GetSpellTexture(spellID)))
    button.icon:SetVertexColor(1, state == "missing" and 0.55 or 1, state == "missing" and 0.55 or 1)
    button.time:SetText(left and ("%d:%02d"):format(math.floor(left / 60), math.floor(left % 60)) or "")
    button:SetAlpha(data.outOfRange and 0.4 or 1)

    button:SetAttribute("unit", data.unit)
    button:SetAttribute("type1", not simulated and "spell" or nil)
    button:SetAttribute("spell1", spellID)
    button:SetAttribute("type2", groupSpellID and not simulated and "spell" or nil)
    button:SetAttribute("spell2", groupSpellID)
    button:Show()
end

local function Place(region, y)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", main, "TOPLEFT", PADDING, -y)
    region:Show()
end

local function PlaceIcon(region, y)
    region:ClearAllPoints()
    region:SetPoint("TOPRIGHT", main, "TOPRIGHT", -PADDING, -y - (ROW_HEIGHT - ICON) / 2)
    region:Show()
end

-- Returns the height of the note. Notes with an icon are as high as the rows of the members.
local function SetNote(note, data, y, simulated)
    local height = data.icon and ROW_HEIGHT or NOTE_HEIGHT
    note:SetText(data.text)
    note:SetHeight(height)
    note:SetWidth(WIDTH - 2 * PADDING - (data.icon and ICON + 4 or 0))
    Place(note, y)
    note.icon:Hide()
    if data.item then
        bagButton.icon:SetTexture(data.icon)
        bagButton:SetAttribute("type1", not simulated and "item" or nil)
        bagButton:SetAttribute("item1", "item:" .. data.item)
        PlaceIcon(bagButton, y)
    elseif data.icon then
        note.icon:SetTexture(data.icon)
        PlaceIcon(note.icon, y)
    end
    return height
end

function ns.HideUI()
    if main and not InCombatLockdown() then main:Hide() end
end

-- Returns whether something is missing, so not for the "everything ready" preview.
function ns.Render(result, forced)
    if not main or InCombatLockdown() then return end
    local empty = #result.rows == 0 and #result.notes == 0
    if empty and not forced then
        main:Hide()
        return
    end

    local simulated, spells = result.simulated, result.spells or ns
    local y = PADDING + 20
    -- Hiding a button for a moment would drop a click in progress, so only hide it if unused.
    local usesBag = false
    for i, note in ipairs(notes) do
        local data = result.notes[i]
        if data then
            y = y + SetNote(note, data, y, simulated)
            usesBag = usesBag or data.item ~= nil
        else
            note:Hide()
            note.icon:Hide()
        end
    end
    if not usesBag then bagButton:Hide() end

    for i, row in ipairs(rows) do
        local data = result.rows[i]
        if data then
            row.name:SetText(data.name)
            row.name:SetTextColor(ClassColor(data.class))
            row.status:SetText(data.status or "")
            SetBuffButton(row.mark, data.mark, data.markLeft, spells.markID, spells.giftID, data, simulated)
            SetBuffButton(row.thorns, data.thorns, data.thornsLeft, spells.thornsID, nil, data, simulated)
            Place(row, y)
            y = y + ROW_HEIGHT
        else
            row:Hide()
        end
    end

    if #result.rows > MAX_ROWS then
        main.more:SetText(L.MORE:format(#result.rows - MAX_ROWS))
        Place(main.more, y)
        y = y + NOTE_HEIGHT
    else
        main.more:Hide()
    end

    if empty then
        y = y + SetNote(notes[1], { text = L.READY }, y)
    end

    root:SetHeight(y + PADDING)
    main:Show()
    return not empty
end

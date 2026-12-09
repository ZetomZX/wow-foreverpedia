local root = ...
local function noOp() end
local frameMethods = {
    SetScript = function(self, event, callback) self.scripts[event] = callback end,
    GetScript = function(self, event) return self.scripts[event] end,
    SetShown = function(self, shown) self.shown = shown end,
    IsShown = function(self) return self.shown end,
    Hide = function(self) self.shown = false end,
    Show = function(self) self.shown = true end,
    SetText = function(self, value)
        self.text = value
        if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
    end,
    GetText = function(self) return self.text or "" end,
    SetPoint = function(self, ...)
        self.point = { ... }
        self.points = self.points or {}
        self.points[self.point[1]] = self.point
    end,
    SetTexture = function(self, texture) self.texture = texture end,
    SetTexCoord = function(self, ...) self.texCoords = { ... } end,
    SetRotation = function(self, radians) self.rotation = radians end,
    SetVertexColor = function(self, ...) self.vertexColor = { ... } end,
    SetSize = function(self, width, height) self.width, self.height = width, height end,
    SetHeight = function(self, height) self.height = height end,
    SetWidth = function(self, width) self.width = width end,
    GetHeight = function(self) return self.height or 345 end,
    GetWidth = function(self) return self.width or 320 end,
    GetStringHeight = function() return 16 end,
    GetVerticalScroll = function(self) return self.offset or 0 end,
    GetVerticalScrollRange = function() return 1000 end,
    SetVerticalScroll = function(self, offset) self.offset = offset end,
    SetFocus = function(self) self.hasFocus = true end,
    ClearFocus = function(self) self.hasFocus = false end,
    HasFocus = function(self) return self.hasFocus end,
    Enable = function(self) self.disabled = false end,
    Disable = function(self) self.disabled = true end,
    IsEnabled = function(self) return not self.disabled end,
    GetFrameLevel = function() return 1 end,
    GetCenter = function(self) return 100, -(self.fpCatalogIndex or 0) * 40 end,
    SetParent = function(self, parent) self.parent = parent end,
    GetParent = function(self) return self.parent end,
    SetClampedToScreen = function(self, clamped) self.clamped = clamped end,
    Click = function(self) self.scripts.OnClick(self) end,
    GetTop = function() return 200 end,
    GetBottom = function() return 100 end,
}
CreateFrame = function(_, _, parent)
    return setmetatable({ scripts = {}, parent = parent, shown = true }, {
        __index = function(_, key)
            return frameMethods[key] or (key:match("^[A-Z]") and noOp or nil)
        end,
    })
end
frameMethods.CreateTexture = function(self) return CreateFrame(nil, nil, self) end
frameMethods.CreateFontString = frameMethods.CreateTexture
UIDropDownMenu_SetWidth = noOp
GameTooltip = CreateFrame()
UIParent = CreateFrame()
local namespace = {}
local function load(module)
    assert(loadfile(root .. "/Foreverpedia/" .. module .. ".lua"))("Foreverpedia", namespace)
end
for _, module in ipairs({ "Config", "Util", "Localization", "Theme", "Storage", "Search" }) do load(module) end
load("Provider")
local realProvider = namespace.DataProvider
UnitGUID = function(unit) if unit == "player" then return "Player-1-00000001" end end
namespace.Settings = { CreateMinimapCheckButton = function() return CreateFrame() end }
local recipes = {}
for index = 1, 25 do
    recipes[index] = {
        recipeID = 200 + index, name = "Make cloth " .. index, outputItemID = 500 + index,
        outputName = "Ёлочное полотно " .. index, ingredients = { { itemID = 100, quantity = 2 } },
        professionName = "Tailoring", requiredProfessionID = 197, requiredSkillRank = index,
        acquisitionTypes = index == 14 and { trainer = true, recipe_item = true } or {},
    }
end
recipes[25].outputItemID = 0
recipes[25].outputName = nil
recipes[25].ingredients = {}
recipes[25].requiredSkillRank = nil
local recipeStatuses = {
    [201] = "learned",
    [202] = "unlearned",
    [203] = "unknown",
}
local learningSources = {
    [201] = {
        { kind = "trainer", name = "Classic Era Trainer", historical = true },
    },
    [202] = {
        { kind = "recipe_unknown", name = "Pattern only", recipeItemID = 902 },
    },
    [203] = {
        { kind = "recipe_vendor", name = "Vendor Mixed", recipeItemID = 903 },
        { kind = "recipe_drop", name = "World Mob", recipeItemID = 903,
            dropContexts = { drop_world = true } },
        { kind = "recipe_drop", name = "Dungeon Mob", recipeItemID = 903,
            dropContexts = { drop_dungeon = true } },
        { kind = "recipe_quest", name = "Quest Mixed", recipeItemID = 903 },
    },
    [204] = {
        { kind = "recipe_drop", name = "Unclassified Mob", recipeItemID = 904 },
    },
    [214] = {
        { kind = "trainer", name = "Trainer One", zone = "Trainer Zone" },
        { kind = "recipe_vendor", name = "Vendor One", zone = "Vendor Zone",
            recipeItemID = 914, recipeItemName = "Pattern 914" },
        { kind = "recipe_drop", name = "Mob Alpha", chance = "10%", provenance = "Fixture DB",
            recipeItemID = 914, recipeItemName = "Pattern 914",
            dropContexts = { drop_world = true }, locations = {
                { areaID = 12, zone = "Zone B", x = 20, y = 30 },
                { areaID = 11, zone = "Zone A", x = 40, y = 50 },
            } },
        { kind = "recipe_drop", name = "Mob Beta", historical = true,
            recipeItemID = 914, recipeItemName = "Pattern 914",
            dropContexts = { drop_dungeon = true }, locations = {
                { areaID = 11, zone = "Zone A", x = 60, y = 70 },
            } },
        { kind = "recipe_drop", name = "Mob Unknown",
            recipeItemID = 914, recipeItemName = "Pattern 914", locations = {} },
    },
}
namespace.DataProvider = {
    SummarizeCatalogRecipeSources = realProvider.SummarizeCatalogRecipeSources,
    GetProfessionCatalog = function()
        return {
            { professionID = 171, name = "Alchemy", recipes = {} },
            { professionID = 197, name = "Tailoring", owned = true, recipes = recipes },
        }
    end,
    GetCatalogRecipeLearningSources = function(_, recipeID)
        return learningSources[recipeID] or {}
    end,
    GetRecipeLearnedStatus = function(_, recipeID)
        return recipeStatuses[recipeID] or "unknown"
    end,
    GetCatalogRecipeOutputQuantity = function() return nil end,
    GetStatus = function() return { questieAvailable = true } end,
    Get = function() return { sources = {}, uses = {} } end,
    GetManifest = function() return { dataset = "fixture" } end,
}
if realProvider.ObserveRecipeLearnedStatus then
    realProvider:ObserveRecipeLearnedStatus(201, true)
    realProvider:ObserveRecipeLearnedStatus(202, false)
    namespace.DataProvider.GetRecipeLearnedStatus = function(_, recipeID)
        return realProvider:GetRecipeLearnedStatus(recipeID)
    end
end
namespace.Gamepad = { IsLayoutActive = function() return true end }
load("ProfessionCatalog")
load("UI")
load("GamepadNavigation")
local ui, catalog, pad = namespace.UI, namespace.ProfessionCatalog, namespace.Gamepad
local function menuOption(kind, value)
    for _, button in ipairs(catalog.filterMenu.buttons) do
        if button.filterKind == kind and button.filterValue == value then return button end
    end
end

local ordered = catalog:GetFilteredRecipes({ recipes = {
    { recipeID = 9, name = "Zulu" },
    { recipeID = 5, name = "Bravo", requiredSkillRank = 20 },
    { recipeID = 4, name = "Alpha", requiredSkillRank = 20 },
    { recipeID = 3, name = "Alpha", requiredSkillRank = 20 },
    { recipeID = 2, name = "Omega", requiredSkillRank = 10 },
} })
assert(ordered[1].recipeID == 2, "profession skill rank is the primary sort")
assert(ordered[2].recipeID == 3 and ordered[3].recipeID == 4 and ordered[4].recipeID == 5,
    "localized recipe name and recipe ID break equal-rank ties")
assert(ordered[5].recipeID == 9, "unknown profession rank sorts after known ranks")

local filterRecipes = {
    { recipeID = 201, name = "One", acquisitionTypes = { trainer = true } },
    { recipeID = 202, name = "Two", acquisitionTypes = { recipe_item = true } },
    { recipeID = 203, name = "Three", acquisitionTypes = { trainer = true, recipe_item = true } },
}
catalog.hideLearned, catalog.hideUnlearned, catalog.acquisitionFilter = true, false, "all"
local filtered = catalog:GetFilteredRecipes({ recipes = filterRecipes })
assert(#filtered == 2 and filtered[1].recipeID == 203 and filtered[2].recipeID == 202,
    "hide learned excludes only confirmed learned recipes")
catalog.hideUnlearned = true
filtered = catalog:GetFilteredRecipes({ recipes = filterRecipes })
assert(#filtered == 1 and filtered[1].recipeID == 203,
    "intersecting status filters retain unknown status")
catalog.acquisitionFilter = "trainer"
assert(#catalog:GetFilteredRecipes({ recipes = filterRecipes }) == 1,
    "mixed-source recipes match the trainer filter")
catalog.acquisitionFilter = "recipe_item"
assert(#catalog:GetFilteredRecipes({ recipes = filterRecipes }) == 1,
    "mixed-source recipes match the recipe-item filter")
local statusMethod = namespace.DataProvider.GetRecipeLearnedStatus
namespace.DataProvider.GetRecipeLearnedStatus = nil
catalog.acquisitionFilter = "all"
assert(#catalog:GetFilteredRecipes({ recipes = filterRecipes }) == 3,
    "an absent status provider keeps every recipe in the unknown state")
namespace.DataProvider.GetRecipeLearnedStatus = statusMethod
catalog.hideLearned, catalog.hideUnlearned, catalog.acquisitionFilter = false, false, "all"

local sourceFilterRecipes = {
    filterRecipes[1], filterRecipes[2], filterRecipes[3],
    { recipeID = 204, name = "Four", acquisitionTypes = { recipe_item = true } },
    { recipeID = 205, name = "Five" },
}
catalog.hideUnknownSource, catalog.actualSourceFilter = true, "all"
filtered = catalog:GetFilteredRecipes({ recipes = sourceFilterRecipes })
local knownIDs = {}
for _, recipe in ipairs(filtered) do knownIDs[recipe.recipeID] = true end
assert(knownIDs[201], "a Classic Era trainer alone keeps the recipe visible")
assert(not knownIDs[202], "a teaching-item placeholder alone is hidden")
assert(not knownIDs[205], "a recipe with an empty source list is hidden")
assert(#filtered == 3 and knownIDs[203] and knownIDs[204],
    "classified and unclassified concrete item sources both keep recipes visible")
for _, sourceFilter in ipairs({ "drop_world", "drop_dungeon", "recipe_vendor", "recipe_quest" }) do
    catalog.actualSourceFilter = sourceFilter
    filtered = catalog:GetFilteredRecipes({ recipes = sourceFilterRecipes })
    assert(#filtered == 1 and filtered[1].recipeID == 203,
        "a mixed-source recipe must match " .. sourceFilter)
end
catalog.actualSourceFilter = "drop_world"
assert(#catalog:GetFilteredRecipes({ recipes = { sourceFilterRecipes[4] } }) == 0,
    "an unclassified drop remains known but must not be guessed as open-world")
catalog.actualSourceFilter = "drop_dungeon"
assert(#catalog:GetFilteredRecipes({ recipes = { sourceFilterRecipes[4] } }) == 0,
    "an unclassified drop remains known but must not be guessed as dungeon")
catalog.hideUnknownSource, catalog.actualSourceFilter = false, "all"

catalog.minSkillText, catalog.maxSkillText = "10", "20"
assert(catalog:ValidateSkillRange())
local ranged = catalog:GetFilteredRecipes({ recipes = {
    { recipeID = 301, name = "Below", requiredSkillRank = 9 },
    { recipeID = 302, name = "Minimum", requiredSkillRank = 10 },
    { recipeID = 303, name = "Maximum", requiredSkillRank = 20 },
    { recipeID = 304, name = "Above", requiredSkillRank = 21 },
    { recipeID = 305, name = "Unknown" },
} })
assert(#ranged == 2 and ranged[1].recipeID == 302 and ranged[2].recipeID == 303,
    "skill bounds are inclusive and exclude unknown requirements")
catalog.minSkillText, catalog.maxSkillText = "21", "20"
assert(not catalog:ValidateSkillRange()
    and catalog.skillRangeErrorKey == "catalog_skill_range_order_error")
assert(#catalog:GetFilteredRecipes({ recipes = { { recipeID = 306, name = "Invalid", requiredSkillRank = 20 } } }) == 0,
    "an invalid range should be visible as an error instead of silently swapping bounds")
catalog.minSkillText, catalog.maxSkillText = "", ""
assert(catalog:ValidateSkillRange())

assert(catalog:GetRecipeFrameState(recipes[1]) == "learned")
assert(catalog:GetRecipeFrameState(recipes[2]) == nil,
    "confirmed unlearned recipes do not receive a status frame")
assert(catalog:GetRecipeFrameState(recipes[3]) == nil,
    "unknown learned status does not receive a status frame")

local otherSources, dropGroups = catalog:GroupRecipeItemSources(learningSources[214])
assert(#otherSources == 2, "trainer/vendor rows remain outside creature-drop zones")
assert(#dropGroups == 3 and dropGroups[1].zone == "Zone A"
    and dropGroups[2].zone == "Zone B" and dropGroups[3].unknown,
    "drops use actual multi-zone locations and a stable localized unknown group")
assert(#dropGroups[1].entries == 2 and #dropGroups[2].entries == 1,
    "a multi-zone creature is retained in every verified source zone")

ui:OpenItem("item:7", 7)
assert(ui.section == "items" and not catalog.root:IsShown())
local itemsTab = catalog.sectionButtons.items
local professionsTab = catalog.sectionButtons.professions
itemsTab.GetCenter = function() return 40, -66 end
professionsTab.GetCenter = function() return 40, -226 end
for _, tab in ipairs({ itemsTab, professionsTab }) do
    assert(tab.label.rotation == -math.pi / 2 and tab.icon.texture == tab.ribbon.texture,
        "bookmark labels rotate clockwise and the art comes from the shared texture")
    assert(tab:GetWidth() >= 48 and tab:GetHeight() >= 108, "bookmarks retain a full-size hit area")
end
assert(itemsTab.label:GetText() == "Items" and professionsTab.label:GetText() == "Professions")
assert(itemsTab.ribbon.texCoords[1] == 0.5 and professionsTab.ribbon.texCoords[1] == 0)
assert(itemsTab.point[2] == -2 and professionsTab.point[2] == 0
    and catalog.rail.point[4] == 12 and catalog.rail.point[4] + catalog.rail:GetWidth() == 62,
    "the selected tab pulls left and the resting click area ends at the shifted panel")
assert(catalog.root.points.TOPLEFT[4] == 62 and ui.frame.header.points.TOPLEFT[2] == 62,
    "the catalog and item panels start at the same left edge")
assert(ui.frame.tabBar.points.TOPLEFT[2] == ui.frame.header
    and ui.frame.listPanel.points.TOPLEFT[2] == ui.frame.tabBar,
    "the item tabs and list follow the shifted header")
assert(catalog.root.points.BOTTOMRIGHT[4] == -20 and ui.frame.header.points.TOPRIGHT[2] == -20,
    "the right edge of both panels stays fixed")
itemsTab:GetScript("OnEnter")(itemsTab)
assert(GameTooltip:IsShown() and GameTooltip:GetText() == "Items")
itemsTab:GetScript("OnLeave")(itemsTab)
assert(not GameTooltip:IsShown())
ui:SetTab("sources")
ui.frame.searchBox:SetText("previous item query")
ui.expandedGroups.example = true
catalog.sectionButtons.professions:Click()
assert(ui.section == "professions" and not ui.frame.searchBox:IsShown())
assert(professionsTab.ribbon.texCoords[1] == 0.5 and itemsTab.ribbon.texCoords[1] == 0
    and professionsTab.point[2] == -2 and itemsTab.point[2] == 0
    and professionsTab.icon.vertexColor[1] == namespace.Theme.colors.gold[1]
    and itemsTab.icon.vertexColor[1] == namespace.Theme.colors.muted[1],
    "switching sections moves the gold ribbon left and changes the icon tints")
assert(catalog.filter == "all" and #catalog.visibleProfessions == 2 and #catalog.visibleRecipes == 0)
local minimumLabel = catalog.minSkillBox.point[2]
local maximumLabel = catalog.maxSkillBox.point[2]
local skillLabel = minimumLabel.point[2]
assert(skillLabel:GetText() == "Skill" and minimumLabel:GetText() == "Min."
    and maximumLabel:GetText() == "Max.", "the skill heading precedes both numeric fields")
assert(maximumLabel.point[2] == catalog.minSkillBox
    and skillLabel.point[5] == catalog.filterButton.point[3] - catalog.filterButton:GetHeight() / 2,
    "the skill bounds and filter button share a compact row")
local savedDB = ForeverpediaDB
ForeverpediaDB = { language = "ruRU", languageMode = "manual" }
assert(namespace.L("catalog_skill") == "Навык" and namespace.L("catalog_skill_min") == "Мин."
    and namespace.L("catalog_skill_max") == "Макс." and namespace.L("catalog_filters") == "Фильтры")
assert(namespace.L("catalog_items_tab") == "Предметы"
    and namespace.L("catalog_professions_tab") == "Профессии")
assert(namespace.L("catalog_source_automatic") == "Изучается автоматически")
assert(namespace.L("catalog_skill_unknown_short") == "Навык неизвестен")
ForeverpediaDB = savedDB
catalog.recipePanel:SetHeight(465)
catalog:Layout()
catalog.mineButton:Click()
assert(#catalog.visibleProfessions == 1 and #catalog.visibleRecipes == 25)
assert(catalog.recipeRows[1].statusState == "learned"
    and catalog.recipeRows[1].statusBorder:IsShown(),
    "confirmed learned recipes receive the learned inner frame")
assert(catalog.recipeRows[2].statusState == nil
    and not catalog.recipeRows[2].statusBorder:IsShown(),
    "confirmed unlearned recipes receive no status frame")
assert(catalog.recipeRows[3].statusState == nil
    and not catalog.recipeRows[3].statusBorder:IsShown(),
    "unknown learned status receives no status frame")
recipes[1].outputQuantity = 2
catalog:RenderRecipeRows()
assert(catalog.recipeRows[1].quantity:GetText() == "×2")
recipes[1].outputQuantity = nil
catalog:RenderRecipeRows()
assert(catalog.recipeRows[1].quantity:GetText() == "",
    "a reused row clears a previously known output quantity")
catalog.minSkillBox.GetCenter = function() return 100, -35 end
catalog.maxSkillBox.GetCenter = function() return 170, -35 end
catalog.filterButton.GetCenter = function() return 250, -35 end
pad:FocusPane("list")
pad:FocusPane("filters")
assert(pad:GetFocusedControl() == catalog.minSkillBox)
pad:Activate()
pad:Move("right")
assert(catalog.minSkillBox:GetText() == "9", "gamepad edits the numeric field without a keyboard")
pad:Back()
assert(catalog.minSkillBox:GetText() == "", "gamepad Back restores the original bound")
pad:Activate()
pad:Move("up")
pad:Activate()
assert(catalog.minSkillBox:GetText() == "0", "gamepad A confirms the new bound")
catalog.minSkillBox:SetText("10")
assert(catalog.minimumSkill == 10 and catalog.skillRangeValid)
catalog.maxSkillBox:SetText("9")
assert(catalog.skillRangeError:IsShown()
    and catalog.skillRangeError:GetText() == "Min. cannot be greater than Max."
    and catalog.minSkillBox:GetText() == "10" and catalog.maxSkillBox:GetText() == "9")
catalog.maxSkillBox:SetText("")
catalog.minSkillBox:SetText("")
local arrowDown = "Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up"
local arrowUp = "Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up"
assert(catalog.filterArrow.texture == arrowDown)
catalog.filterButton:Click()
assert(catalog.filterMenu:IsShown() and catalog.filterArrow.texture == arrowUp)
assert(catalog.filterMenu.clamped, "the popup is clamped to the visible screen")
local menuAnchor
local setMenuPoint = catalog.filterMenu.SetPoint
catalog.filterMenu.SetPoint = function(_, point, _, relativePoint)
    menuAnchor = point .. ":" .. relativePoint
end
catalog.filterButton.GetBottom = function() return 50 end
catalog.filterButton.GetTop = function() return 100 end
UIParent.GetHeight = function() return 800 end
catalog:PositionFilterMenu()
assert(menuAnchor == "BOTTOMRIGHT:TOPRIGHT",
    "the popup opens upward when the window is near the lower screen edge")
catalog.filterButton.GetBottom = function() return 500 end
catalog:PositionFilterMenu()
assert(menuAnchor == "TOPRIGHT:BOTTOMRIGHT",
    "the popup opens downward when enough space remains below")
catalog.filterMenu.SetPoint = setMenuPoint
local hideSource = menuOption("toggle", "hideUnknownSource")
local hideLearned = menuOption("toggle", "hideLearned")
assert(hideSource.selectionMark.texture == "Interface\\Buttons\\UI-CheckBox-Check"
    and not hideSource.selectionMark:IsShown())
hideSource:Click()
hideLearned:Click()
assert(catalog.hideUnknownSource and hideSource.selectionMark:IsShown()
    and hideLearned.selectionMark:IsShown(), "mouse toggles show independent checkbox marks")
hideSource:Click()
assert(not hideSource.selectionMark:IsShown() and hideLearned.selectionMark:IsShown())
hideLearned:Click()
local actualAll = menuOption("actual_source", "all")
local worldDrop = menuOption("actual_source", "drop_world")
local acquisitionAll = menuOption("acquisition", "all")
local trainer = menuOption("acquisition", "trainer")
assert(worldDrop.selectionMark.texture == "Interface\\Buttons\\UI-RadioButton"
    and worldDrop.selectionMark.texCoords[1] == 0.25
    and actualAll.selectionMark:IsShown() and not worldDrop.selectionMark:IsShown())
worldDrop:Click()
trainer:Click()
assert(catalog.actualSourceFilter == "drop_world" and catalog.acquisitionFilter == "trainer")
assert(worldDrop.selectionMark:IsShown() and trainer.selectionMark:IsShown()
    and not actualAll.selectionMark:IsShown() and not acquisitionAll.selectionMark:IsShown(),
    "each radio group replaces its own selected mark")
acquisitionAll:Click()
catalog:SetActualSourceFilter("all")
catalog:CloseFilterMenu()
assert(catalog.filterArrow.texture == arrowDown)

pad:FocusPane("filters")
pad:Move("right")
pad:Move("right")
assert(pad:GetFocusedControl() == catalog.filterButton)
pad:Activate()
assert(catalog.filterMenu:IsShown()
    and pad:GetFocusedControl() == catalog.filterMenu.buttons[1],
    "gamepad opens the filter menu and moves focus into it")
for index = 2, #catalog.filterMenu.buttons do
    pad:Move("down")
    assert(pad:GetFocusedControl() == catalog.filterMenu.buttons[index],
        "D-pad reaches filter menu option " .. index)
end
for index = #catalog.filterMenu.buttons - 1, 2, -1 do
    pad:Move("up")
    assert(pad:GetFocusedControl() == catalog.filterMenu.buttons[index],
        "D-pad returns through filter menu option " .. index)
end
pad:Activate()
assert(catalog.hideUnlearned and menuOption("toggle", "hideUnlearned").selectionMark:IsShown(),
    "gamepad selection updates the checkbox mark")
pad:Back()
assert(not catalog.filterMenu:IsShown() and catalog.filterArrow.texture == arrowDown
    and pad:GetFocusedControl() == catalog.filterButton,
    "gamepad Back closes the menu and restores its anchor")
pad:Move("down")
assert(pad:GetFocusedControl().fpCatalogIndex == 1,
    "gamepad returns from the menu to the recipe list")
catalog:SetStatusFilter("unlearned")
catalog.searchBox:SetText("ЕЛОЧНОЕ")
assert(#catalog.visibleRecipes == 24, "Russian result search normalizes case and Ё")
catalog.searchBox:SetText("absent")
assert(#catalog.visibleRecipes == 0 and catalog.recipeEmpty:IsShown())
catalog.searchBox:SetText("cloth")
assert(#catalog.visibleRecipes == 25, "spell name search retains recipes without an output")
catalog.filterButton:Click()
assert(catalog.filterMenu:IsShown())
catalog.sectionButtons.items:Click()
assert(not catalog.filterMenu:IsShown(), "switching sections closes the filter menu")
assert(ui.currentItemID == 7 and ui.activeTab == "sources")
assert(ui.frame.searchBox:GetText() == "previous item query" and ui.expandedGroups.example)
catalog.sectionButtons.professions:Click()
assert(catalog.query == "cloth" and catalog.filter == "mine")

pad:FocusPane("list")
pad:ToggleTopPanel()
assert(pad:GetFocusedControl() == professionsTab)
pad:Move("up")
assert(pad:GetFocusedControl() == itemsTab)
pad:Activate()
assert(ui.section == "items" and ui.currentItemID == 7
    and ui.frame.searchBox:GetText() == "previous item query")
pad:Move("down")
assert(pad:GetFocusedControl() == professionsTab)
pad:Activate()
assert(ui.section == "professions" and catalog.query == "cloth" and catalog.filter == "mine",
    "the gamepad switches between bookmarks and restores both section states")

pad:ToggleTopPanel()
assert(pad:GetFocusedControl().fpCatalogIndex == 1)
for _ = 1, 13 do pad:Move("down") end
local focused = pad:GetFocusedControl()
assert(focused.fpCatalogIndex == 14 and catalog.recipeOffset > 0,
    "D-pad crosses the virtualized viewport")
assert(catalog.selectedRecipeID == 201, "moving focus leaves selection until A")
pad:Activate()
assert(catalog.selectedRecipeID == 214)
local offset = catalog.recipeOffset
pad:FocusPane("details")
assert(pad:GetFocusedControl().itemID == 514)
pad:Activate()
assert(ui.section == "items" and ui.currentItemID == 514)
pad:Back()
assert(ui.section == "professions" and catalog.selectedRecipeID == 214)
assert(catalog.filter == "mine" and catalog.query == "cloth" and catalog.recipeOffset == offset)
assert(pad:GetFocusedControl().recipe.recipeID == 214)

local openedLocation
ui.CanOpenMapAtLocation = function(_, location) return location.areaID ~= nil end
ui.OpenMapAtLocation = function(_, location) openedLocation = location return true end
catalog:RenderDetails(true)
local zoneButton
for _, button in ipairs(catalog.detailContent.sourceButtons) do
    if button:IsShown() and (button.label:GetText() or ""):find("Zone A", 1, true) then
        zoneButton = button
        break
    end
end
assert(zoneButton, "each creature-drop zone has an expandable mouse/gamepad control")
zoneButton:Click()
local expandedKey
for key, expanded in pairs(catalog.sourceZoneExpanded) do
    if expanded then expandedKey = key break end
end
assert(expandedKey and expandedKey:find("Zone A", 1, true), "zone expansion is tracked independently")
local expandedText = {}
for index = 1, catalog.detailContent.usedLines do
    expandedText[#expandedText + 1] = catalog.detailContent.lines[index]:GetText()
end
expandedText = table.concat(expandedText, "\n")
assert(expandedText:find("Mob Alpha", 1, true)
    and expandedText:find("Chance: 10%", 1, true)
    and expandedText:find("Fixture DB", 1, true),
    "expanded rows retain mobs, chance, and provenance")
catalog.detailScroll:SetVerticalScroll(123)
local coordinateButton
for _, button in ipairs(catalog.detailContent.sourceButtons) do
    if button:IsShown() and (button.label:GetText() or ""):find("Coordinates", 1, true) then
        coordinateButton = button
        break
    end
end
assert(coordinateButton, "verified source coordinates are clickable")
coordinateButton:Click()
assert(openedLocation and openedLocation.areaID == 11
    and catalog.selectedRecipeID == 214 and catalog.detailScroll:GetVerticalScroll() == 123,
    "opening a source map preserves active recipe and detail scroll")
catalog:SetAcquisitionFilter("recipe_item")
assert(catalog.selectedRecipeID == 214 and catalog.sourceZoneExpanded[expandedKey]
    and catalog.detailScroll:GetVerticalScroll() == 123,
    "filter changes preserve selection, expansion, and scroll when still eligible")
catalog:SetAcquisitionFilter("all")

catalog.filterButton:Click()
menuOption("toggle", "hideUnknownSource"):Click()
catalog:CloseFilterMenu()
catalog:SetActualSourceFilter("recipe_vendor")
catalog.minSkillBox:SetText("14")
catalog.maxSkillBox:SetText("14")
assert(catalog.selectedRecipeID == 214, "combined source and skill filters retain the matching recipe")
catalog.detailContent.buttons[2]:Click()
assert(ui.currentItemID == 100)
ui:GoBack()
assert(catalog.hideUnknownSource and catalog.actualSourceFilter == "recipe_vendor"
    and catalog.minSkillText == "14" and catalog.maxSkillText == "14",
    "returning from an item card preserves independent source and skill filters")
catalog.filterButton:Click()
menuOption("toggle", "hideUnknownSource"):Click()
catalog:CloseFilterMenu()
catalog:SetActualSourceFilter("all")
catalog.minSkillBox:SetText("")
catalog.maxSkillBox:SetText("")
ui:SetSection("items")
assert(ui.currentItemID == 7 and ui.frame.searchBox:GetText() == "previous item query")
assert(ui.expandedGroups.example and ui.activeTab == "sources")

ui:SetSection("professions")
catalog.filterButton:Click()
assert(catalog.filterMenu:IsShown())
ui.frame.scripts.OnHide()
assert(not catalog.filterMenu:IsShown(), "hiding for the world map closes the filter menu")
pad:FocusWindow("list")
catalog:SelectRecipe(225)
assert(catalog.detailContent.usedButtons == 0, "unknown result is not a clickable item")
local detailText = {}
for index = 1, catalog.detailContent.usedLines do
    detailText[#detailText + 1] = catalog.detailContent.lines[index]:GetText()
end
local combined = table.concat(detailText, "\n")
assert(combined:find("Unknown result", 1, true))
assert(combined:find("Skill unknown", 1, true))
assert(combined:find("The learning source is unknown.", 1, true))
assert(not combined:find("×?", 1, true),
    "unknown output quantity is omitted from details")
pad:FocusPane("details")
assert(pad:GetFocusedControl() == catalog.detailScroll, "text-only details remain reachable")
pad:Move("down")
pad:Move("down")
assert(catalog.detailScroll:GetVerticalScroll() >= 128, "D-pad can read beyond the last detail control")
ui:OpenSearch()
assert(ui.section == "items" and ui.frame.searchBox:HasFocus())

ui.currentItemID, ui.currentItemLink = nil, nil
ui:SetSection("professions")
catalog:SelectRecipe(201)
local learnedDetails = {}
for index = 1, catalog.detailContent.usedLines do
    learnedDetails[#learnedDetails + 1] = catalog.detailContent.lines[index]:GetText()
end
learnedDetails = table.concat(learnedDetails, "\n")
assert(learnedDetails:find("Learned", 1, true)
    and not learnedDetails:find("Learning status:", 1, true)
    and not learnedDetails:find("profession skill rank", 1, true),
    "details show only the localized learned state and the requirement itself")
assert(not catalog.detailContent.buttons[1].label:GetText():find("×?", 1, true)
    and not catalog.detailContent.buttons[1].label:GetText():find("×1", 1, true),
    "a known result with unknown quantity has no marker or fallback")
catalog:SelectRecipe(214)
catalog.detailContent.buttons[1]:Click()
ui:GoBack()
assert(ui.section == "professions" and not ui.currentItemID,
    "returning from the catalog's first linked item keeps the Items section empty")
assert(catalog.selectedRecipeID == 214 and catalog.query == "cloth")
assert(catalog.sourceZoneExpanded[expandedKey],
    "Back from a catalog item preserves source-zone expansion")

recipes[14].learningKind = "automatic"
recipes[14].acquisitionTypes.automatic = true
table.insert(learningSources[214], { kind = "automatic" })
recipes[14].catalogSourceFacts = nil
catalog.filterButton:Click()
local automaticOption = menuOption("acquisition", "automatic")
assert(automaticOption.label:GetText() == "Automatic")
automaticOption:Click()
menuOption("toggle", "hideUnknownSource"):Click()
catalog.filterButton:Click()
assert(catalog.acquisitionFilter == "automatic" and #catalog.visibleRecipes == 1
    and catalog.recipeRows[1].source:GetText() == "Learned automatically")
assert(catalog.recipeRows[1].statusState == nil, "automatic learning alone does not add a learned frame")
local automaticDetails = {}
for index = 1, catalog.detailContent.usedLines do
    automaticDetails[catalog.detailContent.lines[index]:GetText()] = true
end
assert(automaticDetails["Learned automatically"] and automaticDetails["Trainer: Trainer One  •  Trainer Zone"],
    "automatic learning and the exact trainer remain visible together")
catalog:SetActualSourceFilter("recipe_vendor")
assert(#catalog.visibleRecipes == 1 and catalog.selectedRecipeID == 214,
    "a mixed recipe also matches its actual item source")

print("Profession catalog state and gamepad spec: OK")

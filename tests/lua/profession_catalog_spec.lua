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
for _, module in ipairs({ "Config", "Util", "Localization", "Theme", "Search" }) do load(module) end
namespace.Settings = { CreateMinimapCheckButton = function() return CreateFrame() end }
local recipes = {}
for index = 1, 25 do
    recipes[index] = {
        recipeID = 200 + index, name = "Make cloth " .. index, outputItemID = 500 + index,
        outputName = "Ёлочное полотно " .. index, ingredients = { { itemID = 100, quantity = 2 } },
        professionName = "Tailoring", requiredSkillRank = index,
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
    [214] = {
        { kind = "trainer", name = "Trainer One", zone = "Trainer Zone" },
        { kind = "recipe_vendor", name = "Vendor One", zone = "Vendor Zone",
            recipeItemID = 914, recipeItemName = "Pattern 914" },
        { kind = "recipe_drop", name = "Mob Alpha", chance = "10%", provenance = "Fixture DB",
            recipeItemID = 914, recipeItemName = "Pattern 914", locations = {
                { areaID = 12, zone = "Zone B", x = 20, y = 30 },
                { areaID = 11, zone = "Zone A", x = 40, y = 50 },
            } },
        { kind = "recipe_drop", name = "Mob Beta", historical = true,
            recipeItemID = 914, recipeItemName = "Pattern 914", locations = {
                { areaID = 11, zone = "Zone A", x = 60, y = 70 },
            } },
        { kind = "recipe_drop", name = "Mob Unknown",
            recipeItemID = 914, recipeItemName = "Pattern 914", locations = {} },
    },
}
namespace.DataProvider = {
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
namespace.Gamepad = { IsLayoutActive = function() return true end }
load("ProfessionCatalog")
load("UI")
load("GamepadNavigation")
local ui, catalog, pad = namespace.UI, namespace.ProfessionCatalog, namespace.Gamepad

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

local otherSources, dropGroups = catalog:GroupRecipeItemSources(learningSources[214])
assert(#otherSources == 2, "trainer/vendor rows remain outside creature-drop zones")
assert(#dropGroups == 3 and dropGroups[1].zone == "Zone A"
    and dropGroups[2].zone == "Zone B" and dropGroups[3].unknown,
    "drops use actual multi-zone locations and a stable localized unknown group")
assert(#dropGroups[1].entries == 2 and #dropGroups[2].entries == 1,
    "a multi-zone creature is retained in every verified source zone")

ui:OpenItem("item:7", 7)
assert(ui.section == "items" and not catalog.root:IsShown())
ui:SetTab("sources")
ui.frame.searchBox:SetText("previous item query")
ui.expandedGroups.example = true
catalog.sectionButtons.professions:Click()
assert(ui.section == "professions" and not ui.frame.searchBox:IsShown())
assert(catalog.filter == "all" and #catalog.visibleProfessions == 2 and #catalog.visibleRecipes == 0)
catalog.mineButton:Click()
assert(#catalog.visibleProfessions == 1 and #catalog.visibleRecipes == 25)
catalog.searchBox:SetText("ЕЛОЧНОЕ")
assert(#catalog.visibleRecipes == 24, "Russian result search normalizes case and Ё")
catalog.searchBox:SetText("absent")
assert(#catalog.visibleRecipes == 0 and catalog.recipeEmpty:IsShown())
catalog.searchBox:SetText("cloth")
assert(#catalog.visibleRecipes == 25, "spell name search retains recipes without an output")
catalog.sectionButtons.items:Click()
assert(ui.currentItemID == 7 and ui.activeTab == "sources")
assert(ui.frame.searchBox:GetText() == "previous item query" and ui.expandedGroups.example)
catalog.sectionButtons.professions:Click()
assert(catalog.query == "cloth" and catalog.filter == "mine")

pad:FocusPane("list")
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

catalog.detailContent.buttons[2]:Click()
assert(ui.currentItemID == 100)
ui:GoBack()
ui:SetSection("items")
assert(ui.currentItemID == 7 and ui.frame.searchBox:GetText() == "previous item query")
assert(ui.expandedGroups.example and ui.activeTab == "sources")

ui:SetSection("professions")
catalog:SelectRecipe(225)
assert(catalog.detailContent.usedButtons == 0, "unknown result is not a clickable item")
local detailText = {}
for index = 1, catalog.detailContent.usedLines do
    detailText[#detailText + 1] = catalog.detailContent.lines[index]:GetText()
end
local combined = table.concat(detailText, "\n")
assert(combined:find("Unknown result", 1, true))
assert(combined:find("Required Tailoring skill is unknown", 1, true))
assert(combined:find("The learning source is unknown.", 1, true))
pad:FocusPane("details")
assert(pad:GetFocusedControl() == catalog.detailScroll, "text-only details remain reachable")
pad:Move("down")
pad:Move("down")
assert(catalog.detailScroll:GetVerticalScroll() >= 128, "D-pad can read beyond the last detail control")
ui:OpenSearch()
assert(ui.section == "items" and ui.frame.searchBox:HasFocus())

ui.currentItemID, ui.currentItemLink = nil, nil
ui:SetSection("professions")
catalog:SelectRecipe(214)
catalog.detailContent.buttons[1]:Click()
ui:GoBack()
assert(ui.section == "professions" and not ui.currentItemID,
    "returning from the catalog's first linked item keeps the Items section empty")
assert(catalog.selectedRecipeID == 214 and catalog.query == "cloth")
assert(catalog.sourceZoneExpanded[expandedKey],
    "Back from a catalog item preserves source-zone expansion")

print("Profession catalog state and gamepad spec: OK")

local _, ns = ...

local L = ns.L
local CreateFrame = ns.CreateDetachedFrame or CreateFrame
local COLORS = ns.Theme.colors
local setBackdrop = ns.Theme.SetBackdrop

local Catalog = {
    filter = "all",
    query = "",
    hideLearned = false,
    hideUnlearned = false,
    acquisitionFilter = "all",
    sourceZoneExpanded = {},
    professionOffset = 0,
    recipeOffset = 0,
}
ns.ProfessionCatalog = Catalog

local SOURCE_LABELS = {
    trainer = "catalog_source_trainer",
    recipe_vendor = "catalog_source_vendor",
    recipe_drop = "catalog_source_drop",
    recipe_object = "catalog_source_object",
    recipe_quest = "catalog_source_quest",
    recipe_item = "catalog_source_item",
    recipe_unknown = "catalog_source_unknown",
}

local RECIPE_STATUS_LABELS = {
    learned = "catalog_recipe_status_learned",
    unlearned = "catalog_recipe_status_unlearned",
    unknown = "catalog_recipe_status_unknown",
}

local function sourceLabel(source)
    return L(SOURCE_LABELS[source and source.kind] or "catalog_source_unknown")
end

local function copyFlags(source)
    local result = {}
    for key, value in pairs(source or {}) do
        if value == true then result[key] = true end
    end
    return result
end

local function localizedRecipeName(recipe)
    local name = recipe and (recipe.name or recipe.outputName) or ""
    return ns.Search:Normalize(name), name
end

function Catalog.RecipeBefore(left, right)
    local leftRank = tonumber(left and left.requiredSkillRank)
    local rightRank = tonumber(right and right.requiredSkillRank)
    if leftRank ~= nil or rightRank ~= nil then
        if leftRank == nil then return false end
        if rightRank == nil then return true end
        if leftRank ~= rightRank then return leftRank < rightRank end
    end
    local leftNormalized, leftName = localizedRecipeName(left)
    local rightNormalized, rightName = localizedRecipeName(right)
    if leftNormalized ~= rightNormalized then return leftNormalized < rightNormalized end
    if leftName ~= rightName then return leftName < rightName end
    return (left.recipeID or 0) < (right.recipeID or 0)
end

function Catalog:GetRecipeLearnedStatus(recipe)
    local provider = ns.DataProvider
    if provider and type(provider.GetRecipeLearnedStatus) == "function" then
        local ok, status = pcall(provider.GetRecipeLearnedStatus, provider,
            recipe and recipe.recipeID)
        if ok and (status == "learned" or status == "unlearned") then return status end
    end
    local status = recipe and recipe.learnedStatus
    if status == "learned" or status == "unlearned" then return status end
    return "unknown"
end

function Catalog:GetRecipeAcquisitionTypes(recipe)
    local types = recipe and recipe.acquisitionTypes or nil
    if type(types) == "table" then return types end
    local result = {}
    if recipe and recipe.learningKind == "trainer" then result.trainer = true end
    if recipe and recipe.learningKind == "recipe_item" then result.recipe_item = true end
    for _, source in ipairs(recipe and recipe.learningSources or {}) do
        if source.kind == "trainer" then result.trainer = true end
        if source.recipeItemID then result.recipe_item = true end
    end
    return result
end

function Catalog:RecipePassesFilters(recipe)
    local status = self:GetRecipeLearnedStatus(recipe)
    if self.hideLearned and status == "learned" then return false end
    if self.hideUnlearned and status == "unlearned" then return false end
    if self.acquisitionFilter ~= "all" then
        return self:GetRecipeAcquisitionTypes(recipe)[self.acquisitionFilter] == true
    end
    return true
end

local function itemIcon(itemID)
    if itemID and itemID > 0 and C_Item and C_Item.GetItemIconByID then
        return C_Item.GetItemIconByID(itemID)
    end
    return nil
end

local function createTextButton(parent, height)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetHeight(height)
    setBackdrop(button, { 0.045, 0.035, 0.025, 0.88 }, { 0.24, 0.19, 0.12, 0.80 })
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetPoint("TOPLEFT", 3, -3)
    highlight:SetPoint("BOTTOMRIGHT", -3, 3)
    highlight:SetColorTexture(1, 0.78, 0.25, 0.08)
    return button
end

local function createSlider(parent)
    local slider = CreateFrame("Slider", nil, parent, "BackdropTemplate")
    slider:SetOrientation("VERTICAL")
    slider:SetWidth(14)
    setBackdrop(slider, COLORS.background)
    local thumb = slider:CreateTexture(nil, "ARTWORK")
    thumb:SetSize(8, 24)
    thumb:SetColorTexture(unpack(COLORS.border))
    slider:SetThumbTexture(thumb)
    slider:SetMinMaxValues(0, 0)
    slider:SetValueStep(1)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    return slider
end

function Catalog:RefreshData()
    self.professions = ns.DataProvider:GetProfessionCatalog()
    self.professionsByID = {}
    for _, profession in ipairs(self.professions or {}) do
        self.professionsByID[profession.professionID] = profession
    end
end

function Catalog:GetFilteredProfessions()
    local result = {}
    for _, profession in ipairs(self.professions or {}) do
        if self.filter == "all" or profession.owned then
            result[#result + 1] = profession
        end
    end
    return result
end

function Catalog:GetFilteredRecipes(profession)
    local result = {}
    local query = ns.Search:Normalize(self.query)
    local numericID = tonumber(query)
    for _, recipe in ipairs(profession and profession.recipes or {}) do
        if self:RecipePassesFilters(recipe) and (query == ""
                or ns.Search:Normalize(recipe.name):find(query, 1, true)
                or ns.Search:Normalize(recipe.outputName):find(query, 1, true)
                or (numericID and (numericID == recipe.recipeID or numericID == recipe.outputItemID))) then
            result[#result + 1] = recipe
        end
    end
    table.sort(result, self.RecipeBefore)
    return result
end

function Catalog:EnsureSelection()
    local professions = self:GetFilteredProfessions()
    local selectedProfession = self.professionsByID
        and self.professionsByID[self.selectedProfessionID]
    local allowed = false
    for _, profession in ipairs(professions) do
        if profession == selectedProfession then allowed = true break end
    end
    if not allowed then
        selectedProfession = professions[1]
        self.selectedProfessionID = selectedProfession and selectedProfession.professionID or nil
        self.professionOffset = 0
        self.recipeOffset = 0
    end

    local recipes = self:GetFilteredRecipes(selectedProfession)
    local selectedRecipe
    for _, recipe in ipairs(recipes) do
        if recipe.recipeID == self.selectedRecipeID then
            selectedRecipe = recipe
            break
        end
    end
    if not selectedRecipe then
        selectedRecipe = recipes[1]
        self.selectedRecipeID = selectedRecipe and selectedRecipe.recipeID or nil
        self.recipeOffset = 0
    end
    self.visibleProfessions = professions
    self.visibleRecipes = recipes
    self.selectedProfession = selectedProfession
    self.selectedRecipe = selectedRecipe
end

function Catalog:SetFilter(filter)
    if filter ~= "all" and filter ~= "mine" then return end
    if filter == self.filter then return end
    self:RefreshData()
    self.filter = filter
    self.professionOffset = 0
    self.recipeOffset = 0
    self:RenderAll()
end

function Catalog:SetQuery(query)
    self.query = query or ""
    self.recipeOffset = 0
    self:RenderRecipes()
end

function Catalog:SetStatusFilter(kind)
    if kind == "learned" then
        self.hideLearned = not self.hideLearned
    elseif kind == "unlearned" then
        self.hideUnlearned = not self.hideUnlearned
    else
        return
    end
    self.recipeOffset = 0
    self:RenderRecipes(true)
end

function Catalog:SetAcquisitionFilter(filter)
    if filter ~= "all" and filter ~= "trainer" and filter ~= "recipe_item" then return end
    if self.acquisitionFilter == filter then return end
    self.acquisitionFilter = filter
    self.recipeOffset = 0
    self:RenderRecipes(true)
end

function Catalog:SelectProfession(professionID)
    if self.selectedProfessionID == professionID then return end
    self.selectedProfessionID = professionID
    self.selectedRecipeID = nil
    self.recipeOffset = 0
    self:RenderAll()
end

function Catalog:SelectRecipe(recipeID)
    self.selectedRecipeID = recipeID
    self:RenderRecipes()
end

function Catalog:CaptureState()
    return {
        filter = self.filter,
        query = self.query,
        hideLearned = self.hideLearned,
        hideUnlearned = self.hideUnlearned,
        acquisitionFilter = self.acquisitionFilter,
        sourceZoneExpanded = copyFlags(self.sourceZoneExpanded),
        selectedProfessionID = self.selectedProfessionID,
        selectedRecipeID = self.selectedRecipeID,
        professionOffset = self.professionOffset,
        recipeOffset = self.recipeOffset,
        detailScroll = self.detailScroll and self.detailScroll:GetVerticalScroll() or 0,
    }
end

function Catalog:RestoreState(state)
    state = state or {}
    self.filter = state.filter == "mine" and "mine" or "all"
    self.query = state.query or ""
    self.hideLearned = state.hideLearned == true
    self.hideUnlearned = state.hideUnlearned == true
    self.acquisitionFilter = (state.acquisitionFilter == "trainer"
        or state.acquisitionFilter == "recipe_item") and state.acquisitionFilter or "all"
    self.sourceZoneExpanded = copyFlags(state.sourceZoneExpanded)
    self.selectedProfessionID = state.selectedProfessionID
    self.selectedRecipeID = state.selectedRecipeID
    self.professionOffset = math.max(0, state.professionOffset or 0)
    self.recipeOffset = math.max(0, state.recipeOffset or 0)
    self.pendingDetailScroll = math.max(0, state.detailScroll or 0)
    if self.searchBox then
        self.suppressSearch = true
        self.searchBox:SetText(self.query)
        self.suppressSearch = false
    end
    self:RenderAll()
end

function Catalog:OpenItem(itemID)
    if not itemID or itemID <= 0 or not ns.UI then return end
    ns.UI:OpenItem("item:" .. itemID, itemID, {
        fromCatalog = true,
        catalogState = self:CaptureState(),
    })
end

function Catalog:UpdateSectionButtons(section)
    for key, button in pairs(self.sectionButtons or {}) do
        local active = key == section
        button:SetBackdropBorderColor(active and COLORS.gold[1] or 0.24,
            active and COLORS.gold[2] or 0.19,
            active and COLORS.gold[3] or 0.12,
            active and 1 or 0.80)
        button.label:SetTextColor(unpack(active and COLORS.gold or COLORS.muted))
        button:SetBackdropColor(unpack(active and COLORS.panel or COLORS.background))
        button.marker:SetShown(active)
    end
end

function Catalog:SetTopOffset(offset)
    if self.rail then
        self.rail:ClearAllPoints()
        self.rail:SetPoint("TOPLEFT", self.parent, "TOPLEFT", 8, offset)
    end
    if self.root then
        self.root:ClearAllPoints()
        self.root:SetPoint("TOPLEFT", self.parent, "TOPLEFT", 88, offset)
        self.root:SetPoint("BOTTOMRIGHT", self.parent, "BOTTOMRIGHT", -20, 42)
    end
end

function Catalog:Layout(skipRender)
    if not self.root then return end
    local width = self.parent:GetWidth()
    self.professionPanel:SetWidth(math.max(178, math.min(245, width * 0.19)))
    self.detailsPanel:SetWidth(math.max(275, math.min(445, width * 0.31)))
    self.detailContent:SetWidth(math.max(215, self.detailScroll:GetWidth() - 3))
    local professionRows = math.max(1, math.min(#self.professionRows,
        math.floor(((self.professionPanel:GetHeight() or 300) - 92) / 34)))
    local recipeRows = math.max(1, math.min(#self.recipeRows,
        math.floor(((self.recipePanel:GetHeight() or 300) - 98) / 54)))
    self.professionVisibleCount = professionRows
    self.recipeVisibleCount = recipeRows
    if not skipRender then self:RenderAll(true) end
end

function Catalog:RenderFilters()
    if not self.allButton then return end
    local function update(button, active)
        button:SetBackdropBorderColor(active and COLORS.gold[1] or 0.24,
            active and COLORS.gold[2] or 0.19,
            active and COLORS.gold[3] or 0.12,
            active and 1 or 0.80)
        button.label:SetTextColor(unpack(active and COLORS.gold or COLORS.muted))
    end
    update(self.allButton, self.filter == "all")
    update(self.mineButton, self.filter == "mine")
    update(self.hideLearnedButton, self.hideLearned)
    update(self.hideUnlearnedButton, self.hideUnlearned)
    update(self.acquisitionAllButton, self.acquisitionFilter == "all")
    update(self.acquisitionTrainerButton, self.acquisitionFilter == "trainer")
    update(self.acquisitionItemButton, self.acquisitionFilter == "recipe_item")
end

local function updateSlider(slider, offset, maximum)
    slider.updating = true
    slider:SetMinMaxValues(0, maximum)
    slider:SetValue(offset)
    slider:SetShown(maximum > 0)
    slider.updating = nil
end

function Catalog:RenderProfessions()
    if not self.professionRows then return end
    local count = self.professionVisibleCount or 8
    local maximum = math.max(0, #self.visibleProfessions - count)
    self.professionOffset = math.max(0, math.min(maximum, self.professionOffset or 0))
    updateSlider(self.professionSlider, self.professionOffset, maximum)

    for rowIndex, button in ipairs(self.professionRows) do
        local profession = rowIndex <= count
            and self.visibleProfessions[self.professionOffset + rowIndex] or nil
        button.profession = profession
        button.fpCatalogIndex = profession and (self.professionOffset + rowIndex) or nil
        if profession then
            button.icon:SetTexture(profession.icon or 134400)
            button.name:SetText(profession.name)
            button.owned:SetText(profession.owned and L("catalog_owned") or "")
            local active = profession.professionID == self.selectedProfessionID
            button:SetBackdropBorderColor(active and COLORS.gold[1] or 0.24,
                active and COLORS.gold[2] or 0.19,
                active and COLORS.gold[3] or 0.12,
                active and 1 or 0.80)
            button:Show()
        else
            button:Hide()
        end
    end
    self.professionEmpty:SetText(L(self.filter == "mine" and "catalog_no_owned_professions"
        or "catalog_no_professions"))
    self.professionEmpty:SetShown(#self.visibleProfessions == 0)
end

function Catalog:RenderRecipeRows()
    if not self.recipeRows then return end
    local count = self.recipeVisibleCount or 7
    local maximum = math.max(0, #self.visibleRecipes - count)
    self.recipeOffset = math.max(0, math.min(maximum, self.recipeOffset or 0))
    updateSlider(self.recipeSlider, self.recipeOffset, maximum)
    self.recipeTitle:SetText(self.selectedProfession and self.selectedProfession.name
        or L("catalog_no_professions"))

    for rowIndex, button in ipairs(self.recipeRows) do
        local absoluteIndex = self.recipeOffset + rowIndex
        local recipe = rowIndex <= count and self.visibleRecipes[absoluteIndex] or nil
        button.recipe = recipe
        button.fpCatalogIndex = recipe and absoluteIndex or nil
        if recipe then
            button.icon:SetTexture(itemIcon(recipe.outputItemID) or 134400)
            local amount = recipe == self.selectedRecipe and self.selectedOutputQuantity
                or recipe.outputQuantity
            local quantity = amount
                and L("catalog_quantity", amount)
                or L("catalog_quantity_unknown")
            button.name:SetText(recipe.name or recipe.outputName or L("recipe"))
            button.meta:SetText(recipe.requiredSkillRank
                and L("catalog_skill_short", recipe.requiredSkillRank)
                or L("catalog_skill_unknown_short"))
            button.source:SetText(L(SOURCE_LABELS[recipe.learningKind] or "catalog_source_unknown"))
            button.quantity:SetText(recipe.outputItemID > 0 and quantity or L("catalog_unknown_result"))
            local active = recipe.recipeID == self.selectedRecipeID
            button:SetBackdropBorderColor(active and COLORS.gold[1] or 0.24,
                active and COLORS.gold[2] or 0.19,
                active and COLORS.gold[3] or 0.12,
                active and 1 or 0.80)
            button:Show()
        else
            button:Hide()
        end
    end
    self.recipeEmpty:SetText(self.selectedProfession
        and L("catalog_no_recipes") or L("catalog_no_professions"))
    self.recipeEmpty:SetShown(#self.visibleRecipes == 0)
end

function Catalog:RenderRecipes(preserveScroll)
    if not self.recipeRows then return end
    self:EnsureSelection()
    self:RenderFilters()
    self:RenderDetails(preserveScroll)
    self:RenderRecipeRows()
end

function Catalog:ClearDetails()
    if not self.detailContent then return end
    for _, line in ipairs(self.detailContent.lines) do line:Hide() end
    for _, button in ipairs(self.detailContent.buttons) do button:Hide() end
    for _, button in ipairs(self.detailContent.sourceButtons or {}) do button:Hide() end
    self.detailContent.usedLines = 0
    self.detailContent.usedButtons = 0
    self.detailContent.usedSourceButtons = 0
    self.detailContent.gamepadControls = {}
    self.detailY = -4
end

function Catalog:DetailLine(text, fontObject, color, gap, indent)
    local content = self.detailContent
    content.usedLines = content.usedLines + 1
    local line = content.lines[content.usedLines]
    if not line then
        line = content:CreateFontString(nil, "OVERLAY", fontObject or "GameFontHighlightSmall")
        content.lines[content.usedLines] = line
    end
    line:ClearAllPoints()
    line:SetPoint("TOPLEFT", indent or 4, self.detailY - (gap or 4))
    line:SetPoint("RIGHT", -6, 0)
    line:SetFontObject(fontObject or "GameFontHighlightSmall")
    line:SetJustifyH("LEFT")
    line:SetJustifyV("TOP")
    line:SetWordWrap(true)
    line:SetText(text or "")
    line:SetTextColor(unpack(color or COLORS.normal))
    line:Show()
    local height = math.max(16, line:GetStringHeight() or 16)
    self.detailY = self.detailY - height - (gap or 4)
    return line
end

function Catalog:DetailHeading(text)
    return self:DetailLine(text, "GameFontNormal", COLORS.gold, 10, 4)
end

function Catalog:DetailItem(itemID, label, quantity)
    local content = self.detailContent
    content.usedButtons = content.usedButtons + 1
    local button = content.buttons[content.usedButtons]
    if not button then
        button = createTextButton(content, 38)
        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetSize(30, 30)
        icon:SetPoint("LEFT", 5, 0)
        icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        local text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("LEFT", icon, "RIGHT", 8, 0)
        text:SetPoint("RIGHT", -8, 0)
        text:SetJustifyH("LEFT")
        button.icon = icon
        button.label = text
        button:SetScript("OnClick", function(self) Catalog:OpenItem(self.itemID) end)
        button:SetScript("OnEnter", function(self)
            ns.UI:ShowItemTooltip(self, self.itemID, function()
                GameTooltip:AddLine(L("catalog_item_hint"), unpack(COLORS.gold))
            end)
        end)
        button:SetScript("OnLeave", function() ns.UI:HideItemTooltip() end)
        button.fpGamepadActivate = function(self) Catalog:OpenItem(self.itemID) end
        content.buttons[content.usedButtons] = button
    end
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", 4, self.detailY - 5)
    button:SetPoint("RIGHT", -6, 0)
    button.itemID = itemID
    button.icon:SetTexture(itemIcon(itemID) or 134400)
    button.label:SetText(quantity and (label .. "  " .. quantity) or label)
    button:Show()
    content.gamepadControls[#content.gamepadControls + 1] = button
    self.detailY = self.detailY - 47
    return button
end

function Catalog:DetailSourceButton(label, indent, height, activate, tooltip)
    local content = self.detailContent
    content.usedSourceButtons = content.usedSourceButtons + 1
    local button = content.sourceButtons[content.usedSourceButtons]
    if not button then
        button = createTextButton(content, height or 22)
        local text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("LEFT", 7, 0)
        text:SetPoint("RIGHT", -7, 0)
        text:SetJustifyH("LEFT")
        button.label = text
        button:SetScript("OnClick", function(self)
            if self.fpActivate then self:fpActivate() end
        end)
        button.fpGamepadActivate = function(self)
            if self.fpActivate then self:fpActivate() end
        end
        content.sourceButtons[content.usedSourceButtons] = button
    end
    indent = indent or 4
    height = height or 22
    button:SetHeight(height)
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", indent, self.detailY - 4)
    button:SetPoint("RIGHT", -6, 0)
    button.label:SetText(label or "")
    button.fpActivate = activate
    button:SetScript("OnEnter", tooltip and function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(tooltip)
        GameTooltip:Show()
    end or nil)
    button:SetScript("OnLeave", tooltip and function() GameTooltip:Hide() end or nil)
    button:Show()
    content.gamepadControls[#content.gamepadControls + 1] = button
    self.detailY = self.detailY - height - 6
    return button
end

function Catalog:DetailLocation(location, indent)
    local coordinates = type(location.x) == "number" and type(location.y) == "number"
    local label = coordinates and L("coordinates", location.x, location.y)
        or location.zone or L("unknown_location")
    local canOpen = ns.UI and ns.UI.CanOpenMapAtLocation
        and ns.UI:CanOpenMapAtLocation(location)
    if not canOpen then
        self:DetailLine(label, "GameFontHighlightSmall", COLORS.muted, 3, indent)
        return
    end
    self:DetailSourceButton("|cff55aaff" .. label .. "|r", indent, 20, function()
        ns.UI:OpenMapAtLocation(location)
    end, L("open_map"))
end

function Catalog:DetailLearningSource(source, indent, includeZone)
    if source.kind == "recipe_unknown" then
        self:DetailLine(L("catalog_recipe_source_unknown"), nil, COLORS.muted, 3, indent)
        return
    end
    local name = source.name or L("source_undefined")
    if includeZone and source.zone then name = L("catalog_source_place", name, source.zone) end
    local text = L("catalog_learning_source", sourceLabel(source), name)
    if source.chance then text = text .. "  •  " .. L("chance", source.chance) end
    if source.provenance then text = text .. "  •  " .. source.provenance end
    if source.historical then text = text .. " (" .. L("classic_data") .. ")" end
    if source.observed then text = text .. " (" .. L("catalog_observed") .. ")" end
    self:DetailLine(text, nil, source.historical and COLORS.muted or COLORS.normal, 3, indent)
    local locations = source.locations or {}
    local limit = math.min(#locations, ns.Config.detailCoordinateLimit or 5)
    for index = 1, limit do self:DetailLocation(locations[index], (indent or 4) + 10) end
    if #locations > limit then
        self:DetailLine(L("more_coordinates", #locations - limit),
            "GameFontHighlightSmall", COLORS.muted, 3, (indent or 4) + 10)
    end
end

local function shallowCopy(source)
    local result = {}
    for key, value in pairs(source or {}) do result[key] = value end
    return result
end

function Catalog:GroupRecipeItemSources(sources)
    local other, groupsByZone, groups = {}, {}, {}
    local unknownZone = L("catalog_unknown_zone")
    local function groupFor(zone)
        zone = zone and zone ~= "" and zone or unknownZone
        local group = groupsByZone[zone]
        if not group then
            group = { zone = zone, unknown = zone == unknownZone, entries = {} }
            groupsByZone[zone] = group
            groups[#groups + 1] = group
        end
        return group
    end
    for _, source in ipairs(sources or {}) do
        if source.kind ~= "recipe_drop" then
            other[#other + 1] = source
        else
            local locations = source.locations or {}
            if #locations == 0 then
                local view = shallowCopy(source)
                view.locations = {}
                local group = groupFor(source.zone)
                group.entries[#group.entries + 1] = view
            else
                local byZone, orderedZones = {}, {}
                for _, location in ipairs(locations) do
                    local zone = location.zone or source.zone
                    if (not zone or zone == "") and location.areaID then
                        zone = L("zone_number", location.areaID)
                    end
                    zone = zone and zone ~= "" and zone or unknownZone
                    if not byZone[zone] then
                        byZone[zone] = {}
                        orderedZones[#orderedZones + 1] = zone
                    end
                    byZone[zone][#byZone[zone] + 1] = location
                end
                table.sort(orderedZones)
                for _, zone in ipairs(orderedZones) do
                    local view = shallowCopy(source)
                    view.zone = zone
                    view.locations = byZone[zone]
                    local group = groupFor(zone)
                    group.entries[#group.entries + 1] = view
                end
            end
        end
    end
    local function sourceBefore(left, right)
        if left.kind ~= right.kind then return left.kind < right.kind end
        local leftName = ns.Search:Normalize(left.name or "")
        local rightName = ns.Search:Normalize(right.name or "")
        if leftName ~= rightName then return leftName < rightName end
        return (left.npcID or left.entityID or 0) < (right.npcID or right.entityID or 0)
    end
    table.sort(other, sourceBefore)
    for _, group in ipairs(groups) do table.sort(group.entries, sourceBefore) end
    table.sort(groups, function(left, right)
        if left.unknown ~= right.unknown then return not left.unknown end
        local leftName = ns.Search:Normalize(left.zone)
        local rightName = ns.Search:Normalize(right.zone)
        if leftName ~= rightName then return leftName < rightName end
        return left.zone < right.zone
    end)
    return other, groups
end

function Catalog:DetailDropZone(recipe, itemID, group)
    local key = table.concat({ recipe.recipeID or 0, itemID or 0, group.zone }, ":")
    local expanded = self.sourceZoneExpanded[key] == true
    self:DetailSourceButton(L("catalog_drop_zone", expanded and "[-]" or "[+]",
        group.zone, #group.entries), 14, 24, function()
        self.sourceZoneExpanded[key] = not expanded
        self:RenderDetails(true)
        if ns.Gamepad and ns.Gamepad.RefreshFocus then ns.Gamepad:RefreshFocus("details") end
    end)
    if expanded then
        for _, source in ipairs(group.entries) do
            self:DetailLearningSource(source, 24, false)
        end
    end
end

function Catalog:RenderDetails(preserveScroll)
    if not self.detailContent then return end
    local offset = self.pendingDetailScroll or (preserveScroll
        and self.detailScroll:GetVerticalScroll()) or 0
    self.pendingDetailScroll = nil
    self:ClearDetails()
    local recipe = self.selectedRecipe
    if not recipe then
        self:DetailLine(L("catalog_choose_recipe"), "GameFontHighlight", COLORS.muted, 8, 4)
        self.detailContent:SetHeight(math.max(1, -self.detailY + 10))
        self.detailScroll:SetVerticalScroll(0)
        return
    end

    self:DetailLine(recipe.name or L("recipe"), "GameFontNormalLarge", COLORS.gold, 4, 4)
    self:DetailLine(L("catalog_recipe_id", recipe.recipeID, recipe.professionName),
        "GameFontHighlightSmall", COLORS.muted, 2, 4)
    local learnedStatus = self:GetRecipeLearnedStatus(recipe)
    self:DetailLine(L("catalog_recipe_status", L(RECIPE_STATUS_LABELS[learnedStatus])),
        "GameFontHighlightSmall", learnedStatus == "unknown" and COLORS.muted or COLORS.normal, 2, 4)

    self:DetailHeading(L("catalog_result"))
    local quantity = ns.DataProvider:GetCatalogRecipeOutputQuantity(recipe)
    self.selectedOutputQuantity = quantity
    if recipe.outputItemID and recipe.outputItemID > 0 then
        self:DetailItem(recipe.outputItemID,
            recipe.outputName or ns.GetItemName(recipe.outputItemID),
            quantity and L("catalog_quantity", quantity)
                or L("catalog_quantity_unknown"))
    else
        self:DetailLine(L("catalog_unknown_result"), "GameFontHighlight", COLORS.muted, 4, 4)
    end

    self:DetailHeading(L("catalog_learning_requirement"))
    if recipe.requiredSkillRank then
        self:DetailLine(L("catalog_profession_skill",
            recipe.requiredProfessionName or recipe.professionName,
            recipe.requiredSkillRank), "GameFontHighlight", COLORS.normal, 3, 4)
    else
        self:DetailLine(L("catalog_profession_skill_unknown",
            recipe.requiredProfessionName or recipe.professionName),
            "GameFontHighlight", COLORS.muted, 3, 4)
    end
    self:DetailLine(L("catalog_not_character_level"),
        "GameFontHighlightSmall", COLORS.muted, 2, 4)

    self:DetailHeading(L("ingredients"))
    if #(recipe.ingredients or {}) == 0 then
        self:DetailLine(L("no_ingredients"), "GameFontHighlight", COLORS.muted, 4, 4)
    else
        for _, ingredient in ipairs(recipe.ingredients) do
            self:DetailItem(ingredient.itemID, ns.GetItemName(ingredient.itemID),
                ingredient.quantity and L("catalog_quantity", ingredient.quantity)
                    or L("catalog_quantity_unknown"))
        end
    end

    self:DetailHeading(L("catalog_how_to_learn"))
    if not recipe.learningSources then
        recipe.learningSources = ns.DataProvider:GetCatalogRecipeLearningSources(recipe.recipeID)
    end
    local hasKnownSource = false
    if #recipe.learningSources == 0 then
        self:DetailLine(L("catalog_recipe_source_unknown"),
            "GameFontHighlight", COLORS.muted, 4, 4)
    else
        local byItem, trainers, itemIDs = {}, {}, {}
        for _, source in ipairs(recipe.learningSources) do
            if source.kind ~= "recipe_unknown" then hasKnownSource = true end
            if source.recipeItemID then
                local itemID = source.recipeItemID
                if not byItem[itemID] then
                    byItem[itemID] = {}
                    itemIDs[#itemIDs + 1] = itemID
                end
                local sources = byItem[itemID]
                sources[#sources + 1] = source
            else
                trainers[#trainers + 1] = source
            end
        end
        for _, source in ipairs(trainers) do self:DetailLearningSource(source, 4, true) end
        table.sort(itemIDs)
        for _, itemID in ipairs(itemIDs) do
            local sources = byItem[itemID]
            local source = sources[1]
            self:DetailItem(itemID,
                L("catalog_recipe_item", source.recipeItemName or ns.GetItemName(itemID)))
            local otherSources, dropGroups = self:GroupRecipeItemSources(sources)
            for _, entry in ipairs(otherSources) do
                self:DetailLearningSource(entry, 14, true)
            end
            for _, group in ipairs(dropGroups) do
                self:DetailDropZone(recipe, itemID, group)
            end
        end
    end

    local unknowns = {}
    if not recipe.outputItemID or recipe.outputItemID == 0 then
        unknowns[#unknowns + 1] = L("catalog_unknown_result_short")
    end
    if not quantity and recipe.outputItemID > 0 then
        unknowns[#unknowns + 1] = L("catalog_unknown_quantity_short")
    end
    if not recipe.requiredSkillRank then
        unknowns[#unknowns + 1] = L("catalog_unknown_skill_short")
    end
    if not hasKnownSource then
        unknowns[#unknowns + 1] = L("catalog_unknown_source_short")
    end
    if #unknowns > 0 then
        self:DetailLine(L("catalog_unknown_summary", table.concat(unknowns, "  •  ")),
            "GameFontHighlightSmall", COLORS.muted, 10, 4)
    end

    self.detailContent:SetHeight(math.max(1, -self.detailY + 12))
    self.detailScroll:SetVerticalScroll(offset)
end

function Catalog:RenderAll(preserveScroll)
    if not self.root then return end
    self:EnsureSelection()
    self:RenderFilters()
    self:RenderProfessions()
    self:RenderDetails(preserveScroll)
    self:RenderRecipeRows()
end

function Catalog:MoveListFocus(zone, absoluteIndex, delta)
    local isRecipe = zone == "list"
    local items = isRecipe and self.visibleRecipes or self.visibleProfessions
    local rows = isRecipe and self.recipeRows or self.professionRows
    local offsetKey = isRecipe and "recipeOffset" or "professionOffset"
    local count = isRecipe and self.recipeVisibleCount or self.professionVisibleCount
    local target = absoluteIndex + delta
    if not items[target] then return end
    if target <= self[offsetKey] then
        self[offsetKey] = target - 1
    elseif target > self[offsetKey] + count then
        self[offsetKey] = target - count
    end
    if isRecipe then self:RenderRecipeRows() else self:RenderProfessions() end
    return rows[target - self[offsetKey]]
end

function Catalog:Show(state)
    if not self.root then return end
    state = state or self:CaptureState()
    self:RefreshData()
    self.root:Show()
    self:Layout(true)
    self:RestoreState(state)
end

function Catalog:Hide()
    if self.root then self.root:Hide() end
end

function Catalog:Attach(parent)
    if self.root then return end
    self.parent = parent

    local rail = CreateFrame("Frame", nil, parent)
    rail:SetWidth(72)
    rail:SetHeight(240)
    self.rail = rail
    self.sectionButtons = {}
    local definitions = {
        { key = "items", label = L("catalog_items_tab"), icon = 134941 },
        { key = "professions", label = L("catalog_professions_tab"), icon = 136241 },
    }
    for index, definition in ipairs(definitions) do
        local button = createTextButton(rail, 108)
        button:SetPoint("TOPLEFT", 0, -(index - 1) * 114)
        button:SetPoint("RIGHT", 0, 0)
        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetSize(36, 36)
        icon:SetPoint("TOP", 0, -12)
        icon:SetTexture(definition.icon)
        local label = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        label:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", -12, -9)
        label:SetPoint("TOPRIGHT", icon, "BOTTOMRIGHT", 12, -9)
        label:SetJustifyH("CENTER")
        label:SetWordWrap(true)
        label:SetText(definition.label)
        local marker = button:CreateTexture(nil, "OVERLAY")
        marker:SetPoint("TOPRIGHT", 3, -18)
        marker:SetPoint("BOTTOMRIGHT", 3, 18)
        marker:SetWidth(4)
        marker:SetColorTexture(unpack(COLORS.gold))
        marker:Hide()
        button.label = label
        button.marker = marker
        button:SetScript("OnClick", function() ns.UI:SetSection(definition.key) end)
        button.fpGamepadActivate = function() ns.UI:SetSection(definition.key) end
        self.sectionButtons[definition.key] = button
    end

    local root = CreateFrame("Frame", nil, parent)
    root:Hide()
    self.root = root

    local header = CreateFrame("Frame", nil, root, "BackdropTemplate")
    header:SetPoint("TOPLEFT")
    header:SetPoint("TOPRIGHT")
    header:SetHeight(82)
    setBackdrop(header, COLORS.panel)

    local headerIcon = CreateFrame("Frame", nil, header, "BackdropTemplate")
    headerIcon:SetSize(58, 58)
    headerIcon:SetPoint("LEFT", 12, 0)
    setBackdrop(headerIcon, { 0.02, 0.02, 0.02, 1 })
    local icon = headerIcon:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 5, -5)
    icon:SetPoint("BOTTOMRIGHT", -5, 5)
    icon:SetTexture(136241)

    local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", headerIcon, "TOPRIGHT", 12, -7)
    title:SetText(L("catalog_title"))
    local subtitle = header:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -7)
    subtitle:SetText(L("catalog_subtitle"))
    subtitle:SetTextColor(unpack(COLORS.muted))

    local tabBar = CreateFrame("Frame", nil, root)
    tabBar:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -4)
    tabBar:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 0, -4)
    tabBar:SetHeight(48)
    local tabTitle = tabBar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tabTitle:SetPoint("LEFT", 12, 0)
    tabTitle:SetText(L("catalog_recipes"))
    tabTitle:SetTextColor(unpack(COLORS.gold))
    local divider = tabBar:CreateTexture(nil, "ARTWORK")
    divider:SetPoint("BOTTOMLEFT")
    divider:SetPoint("BOTTOMRIGHT")
    divider:SetHeight(2)
    divider:SetColorTexture(unpack(COLORS.gold))

    local search = CreateFrame("EditBox", "ForeverpediaRecipeSearchBox", tabBar, "InputBoxTemplate")
    search:SetSize(300, 24)
    search:SetPoint("RIGHT", -4, 0)
    search:SetAutoFocus(false)
    search:SetMaxLetters(80)
    search:SetTextInsets(8, 8, 0, 0)
    local placeholder = search:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    placeholder:SetPoint("LEFT", 8, 0)
    placeholder:SetText(L("catalog_search_placeholder"))
    search.placeholder = placeholder
    search:SetScript("OnTextChanged", function(self)
        self.placeholder:SetShown(self:GetText() == "" and not self:HasFocus())
        if not Catalog.suppressSearch then Catalog:SetQuery(self:GetText()) end
    end)
    search:SetScript("OnEditFocusGained", function(self) self.placeholder:Hide() end)
    search:SetScript("OnEditFocusLost", function(self)
        self.placeholder:SetShown(self:GetText() == "")
    end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    self.searchBox = search

    local body = CreateFrame("Frame", nil, root)
    body:SetPoint("TOPLEFT", tabBar, "BOTTOMLEFT", 0, -8)
    body:SetPoint("BOTTOMRIGHT")

    local professions = CreateFrame("Frame", nil, body, "BackdropTemplate")
    professions:SetPoint("TOPLEFT")
    professions:SetPoint("BOTTOMLEFT")
    professions:SetWidth(245)
    setBackdrop(professions, COLORS.background)
    self.professionPanel = professions
    local professionTitle = professions:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    professionTitle:SetPoint("TOPLEFT", 12, -12)
    professionTitle:SetText(L("professions"))
    professionTitle:SetTextColor(unpack(COLORS.gold))

    local all = createTextButton(professions, 28)
    all:SetPoint("TOPLEFT", 12, -36)
    all:SetWidth(82)
    local allLabel = all:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    allLabel:SetPoint("CENTER")
    allLabel:SetText(L("catalog_all"))
    all.label = allLabel
    all:SetScript("OnClick", function() Catalog:SetFilter("all") end)
    local mine = createTextButton(professions, 28)
    mine:SetPoint("LEFT", all, "RIGHT", 8, 0)
    mine:SetWidth(82)
    local mineLabel = mine:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    mineLabel:SetPoint("CENTER")
    mineLabel:SetText(L("catalog_mine"))
    mine.label = mineLabel
    mine:SetScript("OnClick", function() Catalog:SetFilter("mine") end)
    self.allButton, self.mineButton = all, mine

    self.professionRows = {}
    for index = 1, 16 do
        local button = createTextButton(professions, 30)
        button:SetPoint("TOPLEFT", 8, -70 - (index - 1) * 34)
        button:SetPoint("RIGHT", -22, 0)
        local rowIcon = button:CreateTexture(nil, "ARTWORK")
        rowIcon:SetSize(24, 24)
        rowIcon:SetPoint("LEFT", 4, 0)
        rowIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        local name = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        name:SetPoint("LEFT", rowIcon, "RIGHT", 7, 0)
        name:SetPoint("RIGHT", -46, 0)
        name:SetJustifyH("LEFT")
        local owned = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        owned:SetPoint("RIGHT", -5, 0)
        owned:SetTextColor(0.32, 0.92, 0.18)
        button.icon, button.name, button.owned = rowIcon, name, owned
        button:SetScript("OnClick", function(self)
            if self.profession then Catalog:SelectProfession(self.profession.professionID) end
        end)
        self.professionRows[index] = button
    end
    local professionEmpty = professions:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    professionEmpty:SetPoint("TOPLEFT", 14, -82)
    professionEmpty:SetPoint("RIGHT", -14, 0)
    professionEmpty:SetText(L("catalog_no_owned_professions"))
    professionEmpty:SetTextColor(unpack(COLORS.muted))
    professionEmpty:Hide()
    self.professionEmpty = professionEmpty
    local professionSlider = createSlider(professions)
    professionSlider:SetPoint("TOPRIGHT", -4, -72)
    professionSlider:SetPoint("BOTTOMRIGHT", -4, 10)
    professionSlider:SetScript("OnValueChanged", function(self, value)
        if self.updating then return end
        local offset = math.floor(value + 0.5)
        if offset ~= Catalog.professionOffset then
            Catalog.professionOffset = offset
            Catalog:RenderProfessions()
        end
    end)
    professions:EnableMouseWheel(true)
    professions:SetScript("OnMouseWheel", function(_, delta)
        Catalog.professionOffset = math.max(0, (Catalog.professionOffset or 0) - delta)
        Catalog:RenderProfessions()
    end)
    self.professionSlider = professionSlider

    local details = CreateFrame("Frame", nil, body, "BackdropTemplate")
    details:SetPoint("TOPRIGHT")
    details:SetPoint("BOTTOMRIGHT")
    details:SetWidth(360)
    setBackdrop(details, COLORS.panel)
    self.detailsPanel = details
    local detailsTitle = details:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    detailsTitle:SetPoint("TOPLEFT", 12, -12)
    detailsTitle:SetText(L("details"))
    detailsTitle:SetTextColor(unpack(COLORS.gold))
    self.detailHint = details:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    self.detailHint:SetPoint("TOPRIGHT", -12, -12)
    self.detailHint:Hide()
    local detailScroll = CreateFrame("ScrollFrame", nil, details, "UIPanelScrollFrameTemplate")
    detailScroll:SetPoint("TOPLEFT", 10, -34)
    detailScroll:SetPoint("BOTTOMRIGHT", -28, 10)
    local detailContent = CreateFrame("Frame", nil, detailScroll)
    detailContent:SetSize(310, 1)
    detailContent.lines = {}
    detailContent.buttons = {}
    detailContent.sourceButtons = {}
    detailContent.gamepadControls = {}
    detailScroll:SetScrollChild(detailContent)
    self.detailScroll, self.detailContent = detailScroll, detailContent

    local recipes = CreateFrame("Frame", nil, body, "BackdropTemplate")
    recipes:SetPoint("TOPLEFT", professions, "TOPRIGHT", 10, 0)
    recipes:SetPoint("BOTTOMRIGHT", details, "BOTTOMLEFT", -10, 0)
    setBackdrop(recipes, COLORS.background)
    self.recipePanel = recipes
    local recipeTitle = recipes:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    recipeTitle:SetPoint("TOPLEFT", 12, -12)
    recipeTitle:SetPoint("RIGHT", -24, 0)
    recipeTitle:SetJustifyH("LEFT")
    recipeTitle:SetTextColor(unpack(COLORS.gold))
    self.recipeTitle = recipeTitle
    self.listHint = recipes:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    self.listHint:SetPoint("TOPRIGHT", -12, -12)
    self.listHint:Hide()

    local hideLearned = createTextButton(recipes, 24)
    hideLearned:SetPoint("TOPLEFT", 8, -32)
    hideLearned:SetWidth(116)
    local hideLearnedLabel = hideLearned:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hideLearnedLabel:SetPoint("CENTER")
    hideLearnedLabel:SetText(L("catalog_hide_learned"))
    hideLearned.label = hideLearnedLabel
    hideLearned:SetScript("OnClick", function() Catalog:SetStatusFilter("learned") end)
    hideLearned.fpGamepadActivate = function() Catalog:SetStatusFilter("learned") end

    local hideUnlearned = createTextButton(recipes, 24)
    hideUnlearned:SetPoint("LEFT", hideLearned, "RIGHT", 7, 0)
    hideUnlearned:SetWidth(126)
    local hideUnlearnedLabel = hideUnlearned:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hideUnlearnedLabel:SetPoint("CENTER")
    hideUnlearnedLabel:SetText(L("catalog_hide_unlearned"))
    hideUnlearned.label = hideUnlearnedLabel
    hideUnlearned:SetScript("OnClick", function() Catalog:SetStatusFilter("unlearned") end)
    hideUnlearned.fpGamepadActivate = function() Catalog:SetStatusFilter("unlearned") end

    local unknownStatusHint = recipes:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    unknownStatusHint:SetPoint("LEFT", hideUnlearned, "RIGHT", 8, 0)
    unknownStatusHint:SetPoint("RIGHT", -8, 0)
    unknownStatusHint:SetJustifyH("LEFT")
    unknownStatusHint:SetText(L("catalog_unknown_status_visible"))

    local acquisitionLabel = recipes:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    acquisitionLabel:SetPoint("TOPLEFT", 10, -66)
    acquisitionLabel:SetText(L("catalog_acquisition_filter"))
    acquisitionLabel:SetTextColor(unpack(COLORS.muted))
    local function acquisitionButton(anchor, width, label, filter)
        local button = createTextButton(recipes, 24)
        button:SetPoint("LEFT", anchor, "RIGHT", 7, 0)
        button:SetWidth(width)
        local text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("CENTER")
        text:SetText(label)
        button.label = text
        button:SetScript("OnClick", function() Catalog:SetAcquisitionFilter(filter) end)
        button.fpGamepadActivate = function() Catalog:SetAcquisitionFilter(filter) end
        return button
    end
    local acquisitionAll = acquisitionButton(acquisitionLabel, 48, L("catalog_all"), "all")
    local acquisitionTrainer = acquisitionButton(acquisitionAll, 72,
        L("catalog_source_trainer"), "trainer")
    local acquisitionItem = acquisitionButton(acquisitionTrainer, 104,
        L("catalog_source_item"), "recipe_item")
    self.hideLearnedButton, self.hideUnlearnedButton = hideLearned, hideUnlearned
    self.acquisitionAllButton = acquisitionAll
    self.acquisitionTrainerButton = acquisitionTrainer
    self.acquisitionItemButton = acquisitionItem
    self.recipeFilterControls = {
        hideLearned, hideUnlearned, acquisitionAll, acquisitionTrainer, acquisitionItem,
    }

    self.recipeRows = {}
    for index = 1, 20 do
        local button = createTextButton(recipes, 50)
        button:SetPoint("TOPLEFT", 8, -92 - (index - 1) * 54)
        button:SetPoint("RIGHT", -22, 0)
        local rowIcon = button:CreateTexture(nil, "ARTWORK")
        rowIcon:SetSize(38, 38)
        rowIcon:SetPoint("LEFT", 5, 0)
        rowIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        local name = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        name:SetPoint("TOPLEFT", rowIcon, "TOPRIGHT", 8, -3)
        name:SetJustifyH("LEFT")
        name:SetWordWrap(false)
        local meta = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        meta:SetPoint("BOTTOMLEFT", rowIcon, "BOTTOMRIGHT", 8, 3)
        meta:SetTextColor(unpack(COLORS.muted))
        local source = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        source:SetPoint("BOTTOMRIGHT", -7, 7)
        source:SetPoint("LEFT", meta, "RIGHT", 8, 0)
        source:SetJustifyH("RIGHT")
        source:SetWordWrap(false)
        source:SetTextColor(unpack(COLORS.muted))
        local quantity = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        quantity:SetPoint("TOPRIGHT", -7, -7)
        quantity:SetTextColor(unpack(COLORS.muted))
        name:SetPoint("RIGHT", quantity, "LEFT", -5, 0)
        button.icon, button.name, button.meta, button.source = rowIcon, name, meta, source
        button.quantity = quantity
        button:SetScript("OnClick", function(self)
            if self.recipe then Catalog:SelectRecipe(self.recipe.recipeID) end
        end)
        button.fpGamepadActivate = function(self)
            if self.recipe then Catalog:SelectRecipe(self.recipe.recipeID) end
        end
        self.recipeRows[index] = button
    end
    local recipeEmpty = recipes:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    recipeEmpty:SetPoint("TOPLEFT", 14, -106)
    recipeEmpty:SetPoint("RIGHT", -14, 0)
    recipeEmpty:SetTextColor(unpack(COLORS.muted))
    self.recipeEmpty = recipeEmpty
    local recipeSlider = createSlider(recipes)
    recipeSlider:SetPoint("TOPRIGHT", -4, -94)
    recipeSlider:SetPoint("BOTTOMRIGHT", -4, 10)
    recipeSlider:SetScript("OnValueChanged", function(self, value)
        if self.updating then return end
        local offset = math.floor(value + 0.5)
        if offset ~= Catalog.recipeOffset then
            Catalog.recipeOffset = offset
            Catalog:RenderRecipeRows()
        end
    end)
    recipes:EnableMouseWheel(true)
    recipes:SetScript("OnMouseWheel", function(_, delta)
        Catalog.recipeOffset = math.max(0, (Catalog.recipeOffset or 0) - delta)
        Catalog:RenderRecipeRows()
    end)
    self.recipeSlider = recipeSlider

    self:SetTopOffset(-54)
end

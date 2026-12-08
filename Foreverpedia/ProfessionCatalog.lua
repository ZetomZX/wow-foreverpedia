local _, ns = ...

local L = ns.L
local CreateFrame = ns.CreateDetachedFrame or CreateFrame
local COLORS = ns.Theme.colors
local setBackdrop = ns.Theme.SetBackdrop

local Catalog = {
    filter = "all",
    query = "",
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

local function sourceLabel(source)
    return L(SOURCE_LABELS[source and source.kind] or "catalog_source_unknown")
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
        if query == ""
                or ns.Search:Normalize(recipe.name):find(query, 1, true)
                or ns.Search:Normalize(recipe.outputName):find(query, 1, true)
                or (numericID and (numericID == recipe.recipeID or numericID == recipe.outputItemID)) then
            result[#result + 1] = recipe
        end
    end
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
        math.floor(((self.recipePanel:GetHeight() or 300) - 44) / 54)))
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

function Catalog:RenderRecipes()
    if not self.recipeRows then return end
    self:EnsureSelection()
    self:RenderDetails()
    self:RenderRecipeRows()
end

function Catalog:ClearDetails()
    if not self.detailContent then return end
    for _, line in ipairs(self.detailContent.lines) do line:Hide() end
    for _, button in ipairs(self.detailContent.buttons) do button:Hide() end
    self.detailContent.usedLines = 0
    self.detailContent.usedButtons = 0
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
    self.detailY = self.detailY - 47
    return button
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
        local function renderSource(source, indent)
            if source.kind == "recipe_unknown" then
                self:DetailLine(L("catalog_recipe_source_unknown"), nil, COLORS.muted, 3, indent)
                return
            end
            local name = source.name or L("source_undefined")
            local place = source.zone and L("catalog_source_place", name, source.zone) or name
            local text = L("catalog_learning_source", sourceLabel(source), place)
            if source.historical then text = text .. " (" .. L("classic_data") .. ")" end
            if source.observed then text = text .. " (" .. L("catalog_observed") .. ")" end
            self:DetailLine(text, nil, source.historical and COLORS.muted or COLORS.normal, 3, indent)
        end
        for _, source in ipairs(trainers) do renderSource(source, 4) end
        table.sort(itemIDs)
        for _, itemID in ipairs(itemIDs) do
            local sources = byItem[itemID]
            local source = sources[1]
            self:DetailItem(itemID,
                L("catalog_recipe_item", source.recipeItemName or ns.GetItemName(itemID)))
            for _, entry in ipairs(sources) do renderSource(entry, 14) end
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
    self.recipeRows = {}
    for index = 1, 20 do
        local button = createTextButton(recipes, 50)
        button:SetPoint("TOPLEFT", 8, -34 - (index - 1) * 54)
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
    recipeEmpty:SetPoint("TOPLEFT", 14, -50)
    recipeEmpty:SetPoint("RIGHT", -14, 0)
    recipeEmpty:SetTextColor(unpack(COLORS.muted))
    self.recipeEmpty = recipeEmpty
    local recipeSlider = createSlider(recipes)
    recipeSlider:SetPoint("TOPRIGHT", -4, -36)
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

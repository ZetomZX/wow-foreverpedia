local root = ...

C_Item = {
    GetItemIDForItemInfo = function(value)
        return tonumber(tostring(value):match("item:(%d+)"))
    end,
    GetItemNameByID = function(id)
        return "Item " .. id
    end,
}
C_AddOns = {
    GetAddOnMetadata = function(_, field)
        if field == "Version" then
            return "1.0.16"
        end
    end,
}
C_Map = {
    GetAreaInfo = function(id)
        return id == 12 and "Elwynn Forest" or nil
    end,
    GetMapInfo = function(id)
        return id == 1002 and { name = "Elwynn Forest", mapType = 3 } or nil
    end,
}
Enum = { UIMapType = { Zone = 3, Dungeon = 4 } }
C_Spell = {
    GetSpellInfo = function(id)
        return { name = "Spell " .. id }
    end,
}
GetLocale = function() return "ruRU" end

LibQuestieDB = {
    contractVersion = 4,
    Enum = { factionRaceMasks = { Alliance = 1, Horde = 2 } },
    RequireContract = function(required)
        return required == 1, required == 1 and nil or "bad contract"
    end,
    Support = {
        Get = function(key)
            assert(key == "ZoneDB")
            return { private = { areaIdToUiMapId = { [12] = 1002 } } }
        end,
    },
}
ItemDB = {
    Exists = function(id) return id == 100 or id == 103 or id == 109 end,
    npcDrops = function(id) return id == 100 and { 10 } or {} end,
    vendors = function(id) return id == 100 and { 11 } or {} end,
    objectDrops = function(id)
        return id == 103 and { 20, 21 } or id == 100 and { 20 } or {}
    end,
    itemDrops = function(id) return id == 100 and { 30 } or {} end,
    questRewards = function(id) return id == 100 and { 40 } or {} end,
    relatedQuests = function(id) return id == 100 and { 41 } or {} end,
    startQuest = function(id) return id == 100 and 42 or nil end,
    teachesSpell = function(id) return id == 100 and 43 or nil end,
    class = function() return 7 end,
    subClass = function() return 9 end,
    name = function(id) return "Item " .. id end,
}
NpcDB = {
    name = function(id) return "NPC " .. id end,
    minLevel = function() return 10 end,
    maxLevel = function() return 12 end,
    zoneID = function() return 12 end,
    spawns = function() return { [12] = { { 10.5, 20.5 } } } end,
}
QuestDB = {
    name = function(id) return "Quest " .. id end,
    startedBy = function() return { { 10 }, { 20 }, {} } end,
    questLevel = function() return 15 end,
    requiredRaces = function() return 1 end,
    zoneOrSort = function() return 12 end,
}
ObjectDB = {
    zoneID = function() return 12 end,
    name = function(id)
        if id == 180656 then return nil end
        return "Object " .. id
    end,
    spawns = function(id)
        if id == 20 then
            return { [12] = { { 30.5, 40.5 }, { 31.5, 41.5 } } }
        end
        return { [12] = { { 32.5, 42.5 } } }
    end,
}

ForeverpediaDB = {
    observations = {},
}

local namespace = {
    DataPackage = {
        manifest = { schema = 3, version = "0.9.3", clientBuild = "1.60.1.70959" },
    },
    ItemSearchData = {
        manifest = { source = "WoW client ItemSparse", version = "1.60.1.70959" },
    },
    RecipeData = {
        manifest = { source = "WoW client DB2", version = "1.60.1.70959" },
        professions = { [186] = "Mining", [197] = "Tailoring", [393] = "Skinning" },
        professionIcons = { [186] = 136248, [197] = 136249, [393] = 134366 },
        ingredients = { [200] = { { 100, 2 }, { 101, 1 } } },
        requirements = { [200] = { 197, 75, 1 } },
        outputs = { [300] = { { 200, 197 } } },
        reagents = { [100] = { { 200, 197, 300, 2 } } },
    },
    ClassAbilityData = {
        manifest = { source = "WoW client DB2", version = "1.60.1.70959" },
        uses = { [100] = { { 3561, 128, 237, 1 } } },
    },
    SourceData = {
        manifest = { source = "QuestieDB", version = "1.0.16" },
        drops = { [100] = { { 12, 25.5, 1, 1 } } },
        fishing = { [101] = { { 12, 18, 1, 1 } } },
        fishingPools = { [102] = { { 180656, 85, 1, 1 } } },
        fishingPoolNames = { [180656] = "Косяк шалфокуня" },
        gathering = { [103] = { { 186, { 20 } } } },
        objects = {
            [100] = { { 20, 40, 1, 2 }, { 22, 30, 1, 1 } },
            [104] = { { 22, 30, 1, 1 } },
        },
        objectNames = { [22] = "Historical Object 22" },
        containers = {
            [100] = { { 30, 50, 1, 1 } },
            [105] = { { 31, 25, 1, 2 } },
        },
        disenchant = {
            [11176] = { { 2, 46, 50, 404, 20, 75, 1, 2 } },
        },
        pickpocket = { [106] = { { 10, 12.5, 1, 1 } } },
        npcNames = { [10] = "Historical NPC 10" },
        spellLoot = { [107] = { { 43, 100, 1, 1 } } },
        mail = { [108] = { { 84, 100, 1, 1 }, { 85, 100, 1, 2 } } },
    },
    QuestieSnapshot = {
        manifest = { source = "QuestieDB", version = "1.0.16" },
        items = { [109] = { [7] = { 45 } } },
        npcs = {}, quests = {}, objects = {},
    },
}

assert(loadfile(root .. "/Foreverpedia/Config.lua"))("Foreverpedia", namespace)
assert(loadfile(root .. "/Foreverpedia/Util.lua"))("Foreverpedia", namespace)
assert(loadfile(root .. "/Foreverpedia/Localization.lua"))("Foreverpedia", namespace)
assert(loadfile(root .. "/Foreverpedia/Storage.lua"))("Foreverpedia", namespace)
local providerChunk = assert(loadfile(root .. "/Foreverpedia/Provider.lua"))
providerChunk("Foreverpedia", namespace)

local ok, message = namespace.DataProvider:Initialize()
assert(ok, message)
assert(namespace.DataProvider:GetItemID("item:100") == 100)

local result = namespace.DataProvider:Get(100)
assert(#result.sources == 7,
    "expected support-table mob, five Questie sources, and one unique historical object")
assert(#result.uses == 5,
    "expected quest, start quest, taught spell, profession, and class ability uses")
assert(result.sources[1].name == "NPC 12")
assert(result.sources[1].chance == "25.5%")
assert(result.sources[2].zone == "Elwynn Forest")
assert(result.sources[4].kind == "object")
local object20Count, liveObject, historicalObject = 0
for _, source in ipairs(result.sources) do
    if source.kind == "object" and source.entityID == 20 then
        object20Count = object20Count + 1
        liveObject = source
    elseif source.kind == "object" and source.entityID == 22 then
        historicalObject = source
    end
end
assert(object20Count == 1, "live and historical rows for Object 20 should merge")
assert(liveObject.provenance == "QuestieDB 1.0.16",
    "the richer live Questie relation should retain priority")
assert(liveObject.chance == "40%", "historical chance should enrich the live relation")
assert(liveObject.zone == "Elwynn Forest",
    "historical location should enrich a live relation without a direct zone")
assert(not liveObject.historical, "the merged relation should remain a live Questie source")
assert(historicalObject and historicalObject.provenance == "CMaNGOS Classic Era",
    "a genuinely different historical object source should remain visible")
assert(result.uses[4].kind == "profession")
assert(result.uses[4].professionName == "Tailoring")
assert(result.uses[4].professionIcon == 136249)
assert(result.uses[4].requiredProfessionName == "Tailoring")
assert(result.uses[4].requiredSkillRank == 75)
assert(#result.uses[4].ingredients == 2)
assert(result.uses[4].ingredients[1].itemID == 100)
assert(result.uses[4].ingredients[1].quantity == 2)
assert(result.uses[5].kind == "class_ability")
assert(result.uses[5].spellID == 3561)
assert(result.uses[5].classMask == 128)
assert(result.uses[5].className == "Маг")
assert(result.uses[5].quantity == 1)
local questReward
for _, source in ipairs(result.sources) do
    if source.kind == "quest_reward" then questReward = source end
end
assert(questReward and questReward.questLevel == 15)
assert(questReward.questFaction == "Альянс")
assert(#questReward.locations == 3,
    "quest reward should include one NPC starter and both object spawn locations")
assert(namespace.DataProvider:HasCraftRelations(100))
assert(namespace.DataProvider:HasCraftRelations(300))
assert(not namespace.DataProvider:HasCraftRelations(999))
local outputRecipes = namespace.DataProvider:GetCraftRecipesForOutput(300)
assert(#outputRecipes == 1)
assert(outputRecipes[1].professionName == "Tailoring")
assert(#outputRecipes[1].ingredients == 2)
assert(outputRecipes[1].learnedStatus == "unknown")
local originalUnitGUID = UnitGUID
local recipeCharacter = "Player-1-00000001"
UnitGUID = function() return recipeCharacter end
assert(namespace.DataProvider:GetRecipeLearnedStatus(200) == "unknown")
assert(namespace.DataProvider:ObserveRecipeLearnedStatus(200, true))
assert(not namespace.DataProvider:ObserveRecipeLearnedStatus(200, true))
namespace.RecipeData.ingredients[202] = { { 100, 1 } }
namespace.RecipeData.outputs[300][2] = { 202, 197 }
assert(namespace.DataProvider:ObserveRecipeLearnedStatus(202, false))
local sameOutputRecipes = namespace.DataProvider:GetCraftRecipesForOutput(300)
assert(#sameOutputRecipes == 2)
assert(sameOutputRecipes[1].recipeID == 200)
assert(sameOutputRecipes[1].learnedStatus == "learned")
assert(sameOutputRecipes[2].recipeID == 202)
assert(sameOutputRecipes[2].learnedStatus == "unlearned",
    "learned status must stay attached to the recipe ID, not the output item")
recipeCharacter = "Player-1-00000002"
assert(namespace.DataProvider:GetRecipeLearnedStatus(200) == "unknown")
assert(namespace.DataProvider:GetRecipeLearnedStatus(202) == "unknown")
recipeCharacter = "Player-1-00000001"
assert(namespace.DataProvider:GetRecipeLearnedStatus(200) == "learned")
assert(namespace.DataProvider:GetRecipeLearnedStatus(202) == "unlearned")
UnitGUID = originalUnitGUID
table.remove(namespace.RecipeData.outputs[300])
namespace.RecipeData.ingredients[202] = nil
local craftUses = namespace.DataProvider:GetCraftUses(100)
assert(#craftUses == 1)
assert(craftUses[1].outputItemID == 300)
assert(craftUses[1].quantity == 2)

namespace.Storage:SaveObservedRecipe(201, {
    professionID = 197,
    outputItemID = 301,
    outputQuantity = 1,
    ingredients = { { 100, 3 } },
    clientBuild = "70938",
})
local observedResult = namespace.DataProvider:Get(100)
assert(#observedResult.uses == 6)
local observedUse
for _, use in ipairs(observedResult.uses) do
    if use.recipeID == 201 then observedUse = use end
end
assert(observedUse and observedUse.quantity == 3)
assert(observedUse.observedRecipe)
assert(observedUse.provenance:find("70938", 1, true))
local observedOutputs = namespace.DataProvider:GetCraftRecipesForOutput(301)
assert(#observedOutputs == 1)
assert(observedOutputs[1].recipeID == 201)
assert(observedOutputs[1].ingredients[1].itemID == 100)

local openWater = namespace.DataProvider:Get(101)
assert(#openWater.sources == 1)
assert(openWater.sources[1].kind == "fishing")
assert(openWater.sources[1].name == "Открытая вода")
assert(openWater.sources[1].zone == "Elwynn Forest")
assert(openWater.sources[1].chance == "18%")

local pool = namespace.DataProvider:Get(102)
assert(#pool.sources == 1)
assert(pool.sources[1].kind == "fishing")
assert(pool.sources[1].name == "Косяк шалфокуня")
assert(pool.sources[1].entityID == 180656)
assert(pool.sources[1].chance == "85%")

namespace.Storage:Remember(103, "sources", {
    kind = "object", name = "Object 20", entityID = 20, zone = "Elwynn Forest",
})
local gathered = namespace.DataProvider:Get(103)
assert(#gathered.sources == 2, "profession node should be replaced, ordinary object retained")
local gatheredObject, gatheredProfession
for _, source in ipairs(gathered.sources) do
    if source.kind == "object" then gatheredObject = source end
    if source.kind == "gathering" then gatheredProfession = source end
end
assert(gatheredObject and gatheredObject.entityID == 21)
assert(gatheredProfession and gatheredProfession.professionID == 186)
assert(gatheredProfession.professionName == "Mining")
assert(gatheredProfession.sourceCount == 1)
assert(#gatheredProfession.sourceEntityIDs == 1)
assert(gatheredProfession.sourceEntityIDs[1] == 20)
assert(#gatheredProfession.locations == 2)
assert(gatheredProfession.zone == "Elwynn Forest")

local objectSource = namespace.DataProvider:Get(104).sources[1]
assert(objectSource.kind == "object")
assert(objectSource.entityID == 22)
assert(objectSource.chance == "30%")

local containerSource = namespace.DataProvider:Get(105).sources[1]
assert(containerSource.kind == "container")
assert(containerSource.containerItemID == 31)
assert(containerSource.maxQuantity == 2)

local disenchantSource = namespace.DataProvider:Get(11176).sources[1]
assert(disenchantSource.kind == "disenchant")
assert(disenchantSource.name == "Предметы необычного качества, ур. предмета 46–50")
assert(disenchantSource.chance == "20–75%")
assert(disenchantSource.sourceCount == 404)

local pickpocketSource = namespace.DataProvider:Get(106).sources[1]
assert(pickpocketSource.kind == "pickpocket")
assert(pickpocketSource.npcID == 10)
assert(pickpocketSource.chance == "12.5%")

local spellLootSource = namespace.DataProvider:Get(107).sources[1]
assert(spellLootSource.kind == "spell_loot")
assert(spellLootSource.spellID == 43)

local mailSource = namespace.DataProvider:Get(108).sources[1]
assert(mailSource.kind == "mail")
assert(mailSource.maxQuantity == 2)

local status = namespace.DataProvider:GetStatus()
assert(status.version == "1.0.16")
assert(status.contractVersion == 4)
assert(status.cachedItems == 2,
    "the main item and gathering fixture should both be cached")
assert(status.dropTableAvailable)

local fallbackQuestUse = namespace.DataProvider:Get(109)
assert(#fallbackQuestUse.uses == 1,
    "snapshot quest-objective relation should supplement live QuestieDB")
assert(fallbackQuestUse.uses[1].questID == 45)

assert(namespace.Util.VersionAtLeast("1.10.0", "1.9.9"))
assert(not namespace.Util.VersionAtLeast("1.9.9", "1.10.0"))

local data = namespace.RecipeData
data.reagents[100][2] = { 202, 197, 300, 1 }
data.reagents[100][3] = { 203, 197, 0, 1 }
data.reagents[100][4] = { 203, 186, 0, 1 }
data.ingredients[203] = { { 100, 1 } }
data.outputs[302] = { { 208, 197 } }
data.learning = { [200] = { trainers = { { 11, 42 } }, items = { { 100, 20, 1 } } } }
GetBuildInfo = function() return "1.60.1", "71139" end
GetProfessions = function() return nil, nil, nil, nil, nil, 9 end
GetProfessionInfo = function(index)
    assert(index == 9)
    return "Tailoring", nil, 150, 300, nil, nil, 197
end
namespace.Storage:SaveObservedRecipe(200, {
    professionID = 0, outputItemID = 0, outputQuantity = 1, clientBuild = "71139",
    ingredients = { { 100, 1 }, { 101, 1 } },
})
namespace.Storage:SaveObservedRecipe(204, {
    professionID = 197, outputItemID = 303, outputQuantity = 3, clientBuild = "71139",
    ingredients = { { 100, 2 } },
})
namespace.Storage:SaveObservedRecipe(205, {
    professionID = 197, outputItemID = 304, outputQuantity = 1, clientBuild = "70959",
    ingredients = {},
})

local provider = namespace.DataProvider
local professions = {}
for _, profession in ipairs(provider:GetProfessionCatalog()) do
    professions[profession.professionID] = profession
end
assert(professions[197].owned and not professions[186].owned)
assert(professions[197].skillRank == nil and professions[186].skillRank == nil,
    "the catalog does not retain the current character's profession rank")
assert(#professions[393].recipes == 0, "professions without recipes remain visible")
assert(#professions[186].recipes == 1, "shared spell keeps its other profession")
local recipes = {}
for _, recipe in ipairs(professions[197].recipes) do recipes[recipe.recipeID] = recipe end
assert(recipes[200].outputItemID == 300 and recipes[202].outputItemID == 300)
assert(recipes[200].requiredSkillRank == 75 and recipes[200].outputQuantity == nil)
assert(recipes[200].ingredients[1].quantity == nil and recipes[200].ingredients[2].quantity == 1)
assert(recipes[200].acquisitionTypes.trainer and recipes[200].acquisitionTypes.recipe_item,
    "catalog metadata preserves mixed trainer and teaching-item acquisition")
assert(recipes[200].learningKind == "trainer",
    "the compact primary source label remains deterministic for mixed acquisition")
assert(recipes[203].outputItemID == 0 and not recipes[203].outputName
    and not recipes[203].requiredSkillRank)
assert(recipes[204].outputQuantity == 3 and recipes[204].observedRecipe)
assert(not recipes[205] and recipes[208].outputItemID == 302)
assert(#provider:GetCatalogRecipeLearningSources(203) == 0)
local sources = {}
for _, source in ipairs(provider:GetCatalogRecipeLearningSources(200)) do sources[source.kind] = source end
assert(sources.trainer.historical and sources.recipe_vendor.recipeItemID == 100)
assert(sources.recipe_drop and sources.recipe_quest and sources.recipe_object)
assert(sources.recipe_drop.dropContexts and sources.recipe_drop.dropContexts.drop_world,
    "Questie AreaID mapping and client map type should confirm an open-world drop")
local sourceFacts = provider:SummarizeCatalogRecipeSources(provider:GetCatalogRecipeLearningSources(200))
assert(sourceFacts.known and sourceFacts.recipe_vendor and sourceFacts.recipe_quest
    and sourceFacts.drop_world and not sourceFacts.drop_dungeon,
    "mixed confirmed sources should expose every matching actual-source filter")
namespace.QuestieSnapshot.areaToUiMapID = { [12] = 1002 }
namespace.QuestieSnapshot.dungeonAreas = { [209] = true }
namespace.QuestieSnapshot.items[501] = { { 51, 52, 53 } }
namespace.QuestieSnapshot.items[502] = { { 53 } }
namespace.QuestieSnapshot.npcs[51] = { [1] = "World Mob", [5] = 12 }
namespace.QuestieSnapshot.npcs[52] = { [1] = "Dungeon Mob", [5] = 209 }
namespace.QuestieSnapshot.npcs[53] = { [1] = "Unknown Mob", [5] = 900 }
data.learning[501] = { items = { { 501 } } }
data.learning[502] = { items = { { 502 } } }
data.learning[503] = { items = { { 503 } } }
data.learning[504] = { trainers = { { 11, 42 } } }
data.learning[505] = { items = { { 505 } } }
data.learning[506] = { items = { { 506 } } }
data.learning[507] = { items = { { 507 } } }
namespace.QuestieSnapshot.items[505] = { [3] = { 30 } }
namespace.Storage:Remember(503, "sources", {
    kind = "quest_reward", questID = 404, name = "Observed quest",
})
namespace.Storage:Remember(506, "sources", {
    kind = "fishing", name = "Observed catch",
})
local function factsFor(recipeID)
    return provider:SummarizeCatalogRecipeSources(provider:GetCatalogRecipeLearningSources(recipeID))
end
assert(factsFor(503).known and factsFor(503).recipe_quest,
    "observed quest rewards are confirmed sources")
local classicTrainer = provider:GetCatalogRecipeLearningSources(504)
assert(#classicTrainer == 1 and classicTrainer[1].kind == "trainer" and classicTrainer[1].historical)
assert(factsFor(504).known, "a Classic Era trainer is a source even without a live observation")
data.automaticLearning = { [200] = true }
data.requirements[202] = { 197, 15, 3 }
data.requirements[203] = { 197, 1, 3 }
assert(namespace.Storage:SaveTrainer(200, 11, { recipeID = 200, requiredSkillRank = 25,
    requiredProfessionName = "Tailoring" }))
assert(namespace.Storage:SaveTrainer(202, 11, { recipeID = 202, requiredSkillRank = 35,
    requiredProfessionName = "Tailoring" }))
for _, profession in ipairs(provider:GetProfessionCatalog()) do
    if profession.professionID == 197 then
        for _, recipe in ipairs(profession.recipes) do recipes[recipe.recipeID] = recipe end
    end
end
assert(recipes[200].learningKind == "automatic" and recipes[200].acquisitionTypes.automatic
    and recipes[200].acquisitionTypes.trainer and recipes[200].acquisitionTypes.recipe_item)
assert(recipes[200].requiredSkillRank == 75, "a visit must not override an exact teaching-item requirement")
assert(recipes[202].requiredSkillRank == 35 and recipes[202].requirementSource == 4,
    "the exact observed trainer can replace an unqualified older DB2 requirement")
assert(not recipes[203].requiredSkillRank)
local mixed = {}
for _, source in ipairs(provider:GetCatalogRecipeLearningSources(200)) do mixed[source.kind] = source end
assert(mixed.automatic and mixed.recipe_vendor and mixed.trainer.observed
    and not mixed.trainer.historical and mixed.trainer.requiredSkillRank == 25)
assert(namespace.Storage:SaveTrainer(202, 11, { recipeID = 202, clientBuild = "71139",
    requiredSkillRank = 35, requiredProfessionName = "Tailoring" }))
data.trainerObservations = {
    dumps = { { build = "1.60.1.71346" } },
    recipes = { [202] = { { 11, 197, 50, 1 } }, [200] = { { 21, 197, 40, 1 } } },
}
local imported = provider:GetCatalogRecipeLearningSources(202)
assert(#imported == 1 and imported[1].npcID == 11 and imported[1].requiredSkillRank == 50
    and imported[1].observedBuild == "1.60.1.71346" and not imported[1].observed)
assert(namespace.Storage:SaveTrainer(202, 11, { recipeID = 202, clientBuild = "71346",
    requiredSkillRank = 45, requiredProfessionName = "Tailoring" }))
local sameBuild = provider:GetCatalogRecipeLearningSources(202)
assert(#sameBuild == 1 and sameBuild[1].observed and sameBuild[1].requiredSkillRank == 45)
local methods = {}
for _, source in ipairs(provider:GetCatalogRecipeLearningSources(200)) do
    methods[source.kind] = true
    if source.npcID == 21 and source.kind == "trainer" then
        assert(source.observedBuild == "1.60.1.71346" and source.requiredSkillRank == 40)
    end
end
assert(methods.automatic and methods.trainer and methods.recipe_vendor, "EG Link preserves other methods")
assert(not factsFor(203).known, "an empty source list is unknown")
local placeholder = provider:GetCatalogRecipeLearningSources(507)
assert(#placeholder == 1 and placeholder[1].kind == "recipe_unknown")
assert(not factsFor(507).known, "a teaching item with no acquisition method is unknown")
assert(factsFor(506).known, "an observed catch is a known source")
local liveQuestie = LibQuestieDB
LibQuestieDB = nil
assert(provider:Initialize())
local standaloneFacts = factsFor(501)
assert(standaloneFacts.known and standaloneFacts.drop_world and standaloneFacts.drop_dungeon,
    "the compact data can classify both world and dungeon coordinates without QuestieDB")
assert(factsFor(505).known, "a recipe item with a confirmed container is a known source")
local unclassified = factsFor(502)
assert(unclassified.known and not unclassified.drop_world and not unclassified.drop_dungeon,
    "a concrete source without a verified zone type remains known")
LibQuestieDB = liveQuestie
assert(provider:Initialize())
assert(not provider:GetCatalogRecipeOutputQuantity(recipes[200]))
C_TradeSkillUI = {
    GetRecipeOutputItemData = function() return { itemID = 300, quantity = 1 } end,
}
assert(provider:GetCatalogRecipeOutputQuantity(recipes[200]) == 1)
assert(not provider:GetCatalogRecipeOutputQuantity(recipes[208]), "different result is not evidence")

print("Provider runtime spec: OK")


import importlib.util
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location(
    "build_recipe_database", ROOT / "tools" / "build_recipe_database.py"
)
BUILD_RECIPES = importlib.util.module_from_spec(SPEC)
assert SPEC.loader is not None
SPEC.loader.exec_module(BUILD_RECIPES)


class BuildRecipeDatabaseTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.index, cls.professions = BUILD_RECIPES.build_index()
        cls.class_abilities = BUILD_RECIPES.build_class_ability_index()
        cls.spells = {recipe[0] for recipes in cls.index.values() for recipe in recipes}
        cls.requirements = BUILD_RECIPES.build_recipe_requirements(
            BUILD_RECIPES.SOURCE_DIR, BUILD_RECIPES.CMANGOS_PATH, cls.spells
        )

    def test_linen_has_complete_cross_profession_uses(self):
        recipes = self.index[2589]
        self.assertEqual(len(recipes), 14)
        self.assertIn((2963, 197, 2996, 2), recipes)
        self.assertIn((2737, 164, 2844, 2), recipes)
        self.assertIn((3275, 129, 1251, 1), recipes)
        self.assertIn((3919, 202, 4358, 1), recipes)
        self.assertIn((8339, 202, 6714, 1), recipes)
        self.assertIn((1266893, 202, 260784, 1), recipes)
        self.assertIn((1266906, 202, 260793, 1), recipes)
        self.assertNotIn((3115, 164, 3239, 1), recipes)

    def test_generated_manifest_is_pinned(self):
        lua = BUILD_RECIPES.build_lua(
            {2589: self.index[2589]}, self.professions, BUILD_RECIPES.client_manifest()
        )
        self.assertIn('version = "1.60.1.71346"', lua)
        self.assertIn('[197] = "Портняжное дело"', lua)
        self.assertIn('[197] = 136249', lua)
        self.assertIn('[3276] = {{2589,2}}', lua)

    def test_recipe_learning_sources_include_trainers_and_items(self):
        learning = BUILD_RECIPES.build_learning_sources(
            BUILD_RECIPES.SOURCE_DIR, BUILD_RECIPES.CMANGOS_PATH, self.spells
        )
        self.assertIn((2326, 100), learning[3276]["trainers"])
        self.assertEqual(learning[8339]["items"], [(6716, 800, 1)])

    def test_trainer_names_are_embedded_in_both_locales(self):
        _, _, names = BUILD_RECIPES.cmangos_trainer_data(
            BUILD_RECIPES.CMANGOS_PATH, self.spells
        )
        self.assertEqual(names[10276][0], "Rotgath Stonebeard")
        lua = BUILD_RECIPES.build_lua(
            {}, self.professions, BUILD_RECIPES.client_manifest(),
            trainer_names={10276: names[10276]},
        )
        self.assertIn("trainerNames = {", lua)
        self.assertIn(
            '[10276] = {"Rotgath Stonebeard","Rotgath Stonebeard"}', lua
        )

    def test_recipe_requirements_prioritize_teaching_items(self):
        self.assertEqual(self.requirements[27832], (164, 300, 1))
        lua = BUILD_RECIPES.build_lua(
            {}, self.professions, BUILD_RECIPES.client_manifest(),
            requirements={27832: self.requirements[27832]},
        )
        self.assertIn("requirementCount = 1", lua)
        self.assertIn("[27832] = {164,300,1}", lua)

    def test_automatic_learning_and_unconfirmed_rank_by_exact_spell(self):
        unknown = {1230564, 1249631, 1249630, 1249633, 2329, 1244645}
        automatic = {1245246, 1245250, 7183}
        for build in (BUILD_RECIPES.CLIENT_BUILD, "1.60.1.70959"):
            source = BUILD_RECIPES.SOURCE_DIR.parent / build
            with self.subTest(build=build):
                found = BUILD_RECIPES.automatic_skill_requirements(source, unknown | automatic | {4508})
                self.assertEqual(found, {spell: [(171, 1)] for spell in automatic})
        self.assertTrue(unknown.isdisjoint(self.requirements))
        self.assertEqual(self.requirements[4508], (171, 50, 1))
        self.assertEqual(self.requirements[3276], (129, 40, 2))
        for spell in automatic:
            self.assertEqual(self.requirements[spell], (171, 1, 3))

    def test_automatic_path_keeps_item_and_historical_trainer_evidence(self):
        source = BUILD_RECIPES.SOURCE_DIR
        trainers = {4508: [(123, 10)]}
        automatic = {4508: [(171, 1)], 3276: [(129, 1)]}
        learning = BUILD_RECIPES.build_learning_sources(source, BUILD_RECIPES.CMANGOS_PATH,
                                                       {4508}, trainers=trainers)
        requirements = BUILD_RECIPES.build_recipe_requirements(
            source, BUILD_RECIPES.CMANGOS_PATH, {4508, 3276},
            trainer_requirements={3276: [(129, 40, 2326)]}, automatic_requirements=automatic,
        )
        self.assertEqual(requirements, {4508: (171, 50, 1), 3276: (129, 1, 3)})
        lua = BUILD_RECIPES.build_lua({}, self.professions, BUILD_RECIPES.client_manifest(),
                                      learning=learning, automatic_learning=set(automatic))
        self.assertIn("[4508] = {trainers={{123,10}},items={{4597,1000,1}}}", lua)
        self.assertIn("[4508] = true", lua)

    def test_eg_link_merges_exact_pairs_with_independent_build_provenance(self):
        dumps = {
            "1.60.1.71139": {
                "10": {"services": {
                    "4508": {"spellId": 4508, "skill": "Alchemy", "skillRank": 25},
                    "1244645": {"spellId": 4508, "skill": "Alchemy", "skillRank": 25},
                }},
                "11": {"services": {
                    "4508": {"spellId": 4508, "skill": "Alchemy", "skillRank": 30},
                }},
            },
            "1.60.1.71346": {
                "10": {"name": "excluded NPC text", "services": {
                    "4508": {"spellId": 4508, "skill": "Alchemy", "skillRank": 50},
                    "1249630": {"spellId": 1249630, "skill": "Unknown test skill", "skillRank": 40,
                                "name": "excluded spell text", "costs": {"4": 123}},
                }},
            },
        }
        rows = BUILD_RECIPES.build_eg_link_trainers(
            BUILD_RECIPES.SOURCE_DIR, {4508, 1244645, 1249630}, dumps,
        )
        self.assertEqual(rows, {4508: [(10, 171, 50, 3), (11, 171, 30, 1)],
                                1249630: [(10, 0, 40, 3)]})
        lua = BUILD_RECIPES.build_lua({}, {}, {}, client_build="1.60.1.71346",
                                      eg_link_trainers=rows)
        self.assertIn('version = "1.60.1.71346"', lua)
        self.assertIn('build = "1.60.1.71139"', lua)
        self.assertIn(BUILD_RECIPES.EG_LINK_COMMIT, lua)
        self.assertIn("[4508] = {{10,171,50,3},{11,171,30,1}}", lua)
        self.assertNotIn("excluded", lua)
        self.assertNotIn("Unknown test skill", lua)
        self.assertNotIn("costs", lua)

    def test_pinned_eg_link_trainer_observations(self):
        vendor_dir = ROOT / "vendor"
        if not all((vendor_dir / f"EG-Link-WoW-Forever-{build}-trainers.json").is_file()
                   for build in BUILD_RECIPES.EG_LINK_BUILDS):
            self.skipTest("EG Link raw inputs are optional for offline tests; fetch with --fetch-trainers")
        rows = BUILD_RECIPES.build_eg_link_trainers(
            BUILD_RECIPES.SOURCE_DIR, self.spells, BUILD_RECIPES.read_eg_link_dumps(vendor_dir),
        )
        self.assertIn((2132, 171, 40, 3), rows[1249630])
        self.assertIn((3347, 171, 40, 1), rows[1249630])
        self.assertIn((3347, 171, 20, 1), rows[1230564])
        self.assertIn((3347, 171, 120, 1), rows[1249631])
        self.assertIn((3347, 171, 40, 1), rows[1249633])
        self.assertNotIn(4508, rows)
        self.assertNotIn(1244645, rows)

    def test_copper_axe_material_branches_are_not_crossed(self):
        self.assertIn((2657, 186, 2840, 1), self.index[2770])
        self.assertIn((2881, 165, 2318, 3), self.index[2934])
        self.assertIn((3293, 164, 3488, 12), self.index[2840])
        self.assertIn((3293, 164, 3488, 2), self.index[2318])

    def test_class_ability_reagents_are_joined_from_client_tables(self):
        self.assertEqual(len(self.class_abilities), 23)
        self.assertEqual(
            sum(map(len, self.class_abilities.values())), 76
        )
        self.assertIn((20608, 64, 374, 1), self.class_abilities[17030])
        self.assertIn((3561, 128, 237, 1), self.class_abilities[17031])
        self.assertIn((21562, 16, 613, 1), self.class_abilities[17028])
        self.assertIn((693, 256, 354, 1), self.class_abilities[6265])

    def test_generated_lua_contains_class_ability_index(self):
        lua = BUILD_RECIPES.build_lua(
            {}, self.professions, BUILD_RECIPES.client_manifest(),
            class_abilities={17030: self.class_abilities[17030]},
        )
        self.assertIn("Data.ClassAbilityData = {", lua)
        self.assertIn("itemCount = 1", lua)
        self.assertIn("relationCount = 2", lua)
        self.assertIn("[17030] = {{20608,64,374,1},{21169,64,374,1}}", lua)


if __name__ == "__main__":
    unittest.main()

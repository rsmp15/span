import unittest

from catalog import examples, REPO


class InstallationTests(unittest.TestCase):
    def test_all_pinned_consumers(self):
        for sdk, expected in (("swift", 4), ("kotlin", 11), ("flutter", 4)):
            groups = examples(sdk)
            self.assertEqual(len(groups), expected)
            self.assertEqual(sum(map(len, groups.values())), 133)
            for rev, batch in groups.items():
                for ex in batch:
                    with self.subTest(sdk=sdk, name=ex.id):
                        setup = ex.setup
                        self.assertEqual(setup["packageSource"], f"{REPO}/tree/{rev}/packages/{sdk}")
                        self.assertIn(setup["fileName"], setup["instruction"])
                        folder = "../span-" + rev[:12]
                        self.assertEqual(setup["steps"][0]["code"].splitlines(), [
                            f"git init {folder}",
                            f"git -C {folder} fetch --depth=1 {REPO}.git {rev}",
                            f"git -C {folder} checkout --detach {rev}",
                        ])
                        launch = setup["steps"][-1]["code"]
                        if sdk == "flutter":
                            deps = setup["steps"][1]["code"]
                            self.assertIn(f"path: {folder}/packages/flutter", deps)
                            self.assertEqual("file_selector:" in deps, ex.id == "chat-attachment")
                            self.assertEqual("initializeSpanGlass()" in launch, ex.family == "glass")
                            switches = [step["code"] for step in setup["steps"] if "--no-enable-impeller" in step["code"]]
                            self.assertEqual(switches, ["flutter run --no-enable-impeller"] if ex.family == "glass" else [])
                            self.assertIn("Builder(builder: example)" if ex.family == "core"
                                          else "Example()", launch)
                        else:
                            self.assertIn(setup["entryPoint"], launch)
                            if sdk == "swift":
                                self.assertIn(folder + "/packages/swift", setup["instruction"])
                            else:
                                self.assertIn(folder + "/packages/kotlin/span", setup["steps"][1]["code"])
                                self.assertIn("import androidx.activity.compose.setContent", launch)

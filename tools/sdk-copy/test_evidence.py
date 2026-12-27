import json
import unittest

from catalog import SNIPPETS
from evidence import JOBS, checkout_revision, copies, verify, verify_job


class EvidenceTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.example = next(ex for ex in copies("swift") if ex.id == "button")
        ex = cls.example
        cls.metadata = dict(id=42, run_id=3, status="completed", conclusion="success", name=JOBS["swift"][1])
        cls.result = (f"SDK-PASS swift button {ex.revision} {ex.digest} ios-simulator-layout {ex.setup_digest}\n"
                      f"UI-PASS swift button {ex.digest}\n")

    def test_job_must_match_platform_and_succeed(self):
        for change in (dict(conclusion="cancelled"), dict(name=JOBS["ios"][1]),
                       dict(status="in_progress"), dict(id=99)):
            with self.subTest(change=change), self.assertRaises(ValueError):
                verify_job("swift", 42, dict(self.metadata, **change), self.result, [self.example])

    def test_no_skips_duplicates_stale_files_or_unverified_taps(self):
        ex = self.example
        for bad in ("", self.result * 2, self.result.splitlines()[0],
                    self.result.replace(ex.revision, "wrong-revision"),
                    self.result.replace(ex.digest, "other-example"),
                    self.result.replace(ex.setup_digest, "other-setup"),
                    self.result.replace("UI-PASS swift button", "UI-PASS swift toast")):
            with self.subTest(log=bad), self.assertRaises(ValueError):
                verify_job("swift", 42, self.metadata, bad, [ex])

    def test_catalog_requires_every_native_file(self):
        for partial in ("sdk", "component"):
            data = json.loads(SNIPPETS.read_bytes())
            if partial == "sdk":
                del data["button"]["kotlin"]
            else:
                del data["button"]
            with self.subTest(missing=partial), self.assertRaisesRegex(ValueError, "all three SDKs"):
                verify(data)

    def test_unrecorded_changes_rejected(self):
        first = copies("swift")[0]
        for key in ("code", "source"):
            data = json.loads(SNIPPETS.read_bytes())
            data[first.id]["swift"][key] += " changed"
            with self.subTest(field=key), self.assertRaisesRegex(ValueError, "Stale source"):
                verify(data)

    def test_checkout_must_be_unambiguous(self):
        head = self.example.revision
        pair = "[command]/usr/bin/git log -1 --format=%H\n" + head + "\n"
        self.assertEqual(checkout_revision(pair), head)
        for bad in ("", head, pair * 2, pair.replace(head, "partial")):
            with self.subTest(log=bad), self.assertRaises(ValueError):
                checkout_revision(bad)

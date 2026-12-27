import json
import subprocess
import unittest
from unittest.mock import patch

from catalog import SNIPPETS
from evidence import JOBS, checkout_revision, copies, job_files, verify, verify_job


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

    @patch("evidence.subprocess.check_output", return_value=b'{"id":42}')
    def test_cli_log_styling_is_captured_and_not_printed(self, _):
        refusal = subprocess.CompletedProcess([], 1, b"", b"pass --allow-escape-sequences")
        success = subprocess.CompletedProcess([], 0, b"\xef\xbb\xbf\x1b[36mstep\x1b[0m\n")
        with patch("evidence.subprocess.run", side_effect=[refusal, success]) as fetch:
            with patch("builtins.print") as output:
                self.assertEqual(job_files(42, None), ({"id": 42}, "\x1b[36mstep\x1b[0m\n"))
                output.assert_not_called()
            self.assertEqual(fetch.call_args.args[0][-1], "--allow-escape-sequences")
            self.assertTrue(all(call.kwargs["capture_output"] for call in fetch.call_args_list))
        with patch("evidence.subprocess.run", return_value=subprocess.CompletedProcess([], 1, b"", b"HTTP 403")) as fetch:
            with self.assertRaises(subprocess.CalledProcessError):
                job_files(42, None)
            self.assertEqual(fetch.call_count, 1)

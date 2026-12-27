from dataclasses import replace
import unittest

from catalog import examples
from swift import check_results, check_source


class SwiftValidationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.button = next(ex for group in examples("swift").values() for ex in group
                          if ex.id == "button")

    def test_copy_requires_declared_entry_and_imports(self):
        lines = ["case .button:", 'SpanButton("Disabled") { count += 1 }.disabled(true)']
        self.assertEqual(check_source(self.button, lines), "ExampleView")
        for part in ["import SpanUI", "import SwiftUI", "ExampleView", "Interaction count:", 'SpanButton("Disabled")']:
            changed = replace(self.button, code=self.button.code.replace(part, "Missing"))
            with self.subTest(part=part), self.assertRaises(ValueError):
                check_source(changed, lines)

    def test_only_the_requested_case_can_pass(self):
        with self.assertRaises(ValueError):
            check_source(self.button, ["case .card:", "SpanCard()"])

    def test_xcresult_requires_each_copy_exactly_once(self):
        passed = {"nodeType": "Test Case", "name": "test_button()", "result": "Passed"}
        check_results({"testNodes": [{"children": [passed]}]}, [self.button])
        for bad in [[], [passed, passed], [dict(passed, result="Skipped")],
                    [dict(passed, result="Failed")], [dict(passed, name="test_close_button()")]]:
            with self.subTest(cases=bad), self.assertRaises(ValueError):
                check_results({"testNodes": [{"children": bad}]}, [self.button])

from dataclasses import replace
import unittest

from android import check_source
from catalog import examples


class AndroidValidationTests(unittest.TestCase):
    def setUp(self):
        self.stepper = next(ex for batch in examples("kotlin").values() for ex in batch
                            if ex.id == "number-stepper")
        self.lines = ['"number-stepper" -> {',
                      '    SpanNumberStepper(number, { number = it }, range = 0..5)',
                      '    Feedback("Quantity: $number")', '}']

    def test_case_requires_original_expression_and_launcher(self):
        check_source(self.stepper, self.lines)
        for old, new in (("0..5", "0..3"), ("Quantity: ", "Quantity:"),
                         ("number = it", "number = 2"), ("SpanTheme { AdvancedExample()", "SpanTheme { Missing()")):
            edited = replace(self.stepper, code=self.stepper.code.replace(old, new))
            with self.subTest(old=old), self.assertRaises(ValueError):
                check_source(edited, self.lines)

    def test_other_case_does_not_count(self):
        for lines in (self.lines[:-1], ['"progress-bar" -> {', *self.lines[1:]]):
            with self.assertRaises(ValueError):
                check_source(self.stepper, lines)

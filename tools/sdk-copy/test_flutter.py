from dataclasses import replace
import unittest

from catalog import examples
from flutter import check_source


class FlutterValidationTests(unittest.TestCase):
    def test_entire_control_callback_is_required(self):
        button = next(ex for group in examples("flutter").values() for ex in group
                      if ex.id == "glass-button")
        lines = ["    'button' => SpanGlassButton(",
                 "      backdrop: backdrop, tooltip: 'Glass action', onPressed: () => update('Pressed'),",
                 "      child: const Text('Continue'),", "    ),"]
        check_source(button, lines)
        with self.assertRaises(ValueError):
            check_source(replace(button, code=button.code.replace("update('Pressed')", "{}")), lines)
        with self.assertRaises(ValueError):
            check_source(button, [lines[0].replace("button", "toolbar"), *lines[1:]])

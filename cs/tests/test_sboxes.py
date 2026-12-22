import unittest
from sboxes import AES, DES, aes_from_the_rule, by_transform, des_rules, worst


class SBoxTests(unittest.TestCase):
    def test_the_printed_aes_table_follows_its_own_rule(self):
        self.assertEqual(AES, aes_from_the_rule())
        self.assertEqual(AES[0x53], 0xED)  # the worked example in FIPS 197
        self.assertFalse(any(x == y for x, y in enumerate(AES)))

    def test_the_worked_example_in_the_des_standard(self):
        self.assertEqual(DES[0][0b011011], 0b0101)

    def test_two_methods_agree_on_every_box(self):
        self.assertEqual(worst(AES), (4, 16))
        self.assertEqual(by_transform(AES), (4, 16))
        self.assertEqual([worst(b) for b in DES], [by_transform(b) for b in DES])
        self.assertEqual([worst(b) for b in DES], [(16, s) for s in (18, 16, 16, 16, 20, 14, 18, 16)])

    def test_the_des_boxes_keep_their_printed_design_rules(self):
        for box in DES:
            rules = list(des_rules(box).values())
            self.assertTrue(all(rules[1:5]))
            self.assertEqual(rules[5], 8)
        self.assertEqual([list(des_rules(b).values())[0] for b in DES], [14, 14, 14, 10, 14, 12, 18, 12])

    def test_a_damaged_table_is_caught(self):
        broken = DES[0][:]
        broken[0], broken[2] = broken[2], broken[0]
        rules = list(des_rules(broken).values())
        self.assertFalse(all(rules[1:5]) and rules[5] <= 8)
        self.assertEqual(worst(list(range(64))), (64, 32))  # no mixing at all scores the worst possible


if __name__ == "__main__":
    unittest.main()

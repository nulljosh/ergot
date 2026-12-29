"""Checks on the workbench page's source for screen readers, Safari and touch screens.

They read the files only. They do not replace trying the page on a real device."""
from html.parser import HTMLParser
import re
import unittest
from evidna import ROOT

LANDING = ROOT / 'landing'
VOID = {'br', 'img', 'link', 'meta'}


class Page(HTMLParser):
    def __init__(self, source):
        super().__init__()
        self.open, self.elements = [], []
        self.feed(source)
        self.close()

    def handle_starttag(self, tag, attrs):
        element = {'tag': tag, 'attrs': dict(attrs), 'text': '', 'parents': list(self.open)}
        self.elements.append(element)
        if tag not in VOID:
            self.open.append(element)

    def handle_endtag(self, tag):
        if tag in VOID:
            return
        if not self.open or self.open[-1]['tag'] != tag:
            raise ValueError(f'</{tag}> closes nothing, line {self.getpos()[0]}')
        self.open.pop()

    def handle_data(self, data):
        # A screen reader skips anything inside aria-hidden.
        if not any(e['attrs'].get('aria-hidden') == 'true' for e in self.open):
            for element in self.open:
                element['text'] += data

    def all(self, *tags):
        return [e for e in self.elements if e['tag'] in tags]


def luminance(colour):
    parts = [int(colour[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    red, green, blue = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in parts]
    return 0.2126 * red + 0.7152 * green + 0.0722 * blue


def contrast(one, two):
    dark, light = sorted((luminance(one), luminance(two)))
    return (light + 0.05) / (dark + 0.05)


class PageTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.page = Page((LANDING / 'index.html').read_text(encoding='utf-8'))
        cls.css = (LANDING / 'style.css').read_text(encoding='utf-8')
        cls.script = (LANDING / 'app.js').read_text(encoding='utf-8')
        cls.ids = [e['attrs']['id'] for e in cls.page.elements if 'id' in e['attrs']]

    def test_everything_has_a_name(self):
        self.assertEqual(self.page.open, [])
        self.assertEqual(self.page.all('html')[0]['attrs'].get('lang'), 'en')
        for image in self.page.all('img'):
            self.assertIn('alt', image['attrs'])
        for control in self.page.all('a', 'button'):
            self.assertTrue(control['text'].strip(), control['attrs'])
        labels = {e['attrs'].get('for') for e in self.page.all('label') if e['text'].strip()}
        for menu in self.page.all('select'):
            self.assertIn(menu['attrs']['id'], labels)

    def test_headings_never_skip_a_level(self):
        levels = [int(e['tag'][1]) for e in self.page.all('h1', 'h2', 'h3', 'h4', 'h5', 'h6')]
        self.assertEqual((levels[0], levels.count(1)), (1, 1))
        for before, after in zip(levels, levels[1:]):
            self.assertLessEqual(after, before + 1)

    def test_links_and_script_point_at_real_parts(self):
        self.assertEqual(len(self.ids), len(set(self.ids)))
        targets = {e['attrs']['href'][1:] for e in self.page.all('a') if e['attrs']['href'].startswith('#')}
        self.assertLessEqual(targets - {''}, set(self.ids))
        used = set(re.findall(r"querySelector\('#([\w-]+)'\)", self.script))
        self.assertIn('variant', used)
        self.assertLessEqual(used, set(self.ids))

    def test_a_new_result_is_read_aloud(self):
        for name in ('finding-title', 'finding'):
            element = next(e for e in self.page.elements if e['attrs'].get('id') == name)
            self.assertTrue(any(p['attrs'].get('aria-live') == 'polite' for p in element['parents']), name)

    def test_screen_reader_skips_only_decoration(self):
        for control in self.page.all('a', 'button', 'select'):
            for element in (control, *control['parents']):
                self.assertNotEqual(element['attrs'].get('aria-hidden'), 'true', control['attrs'])
            # An arrow left in a link's name is read aloud as part of it.
            self.assertNotRegex(control['text'], '[↗→↓]')

    def test_controls_are_big_enough_to_tap(self):
        # 44px is Apple's minimum touch target. Links inside a sentence are not counted.
        for selector in ('.brand', 'nav a', '.button', '.text-link', 'aside>a', 'select', '.download',
                         'footer>div a', '.findings-footer a'):
            height = re.search(r'[{}\n]' + re.escape(selector) + r'\{[^}]*min-height:(\d+)px', self.css)
            self.assertIsNotNone(height, selector)
            self.assertGreaterEqual(int(height[1]), 44, selector)

    def test_safari_has_time_to_start_a_download(self):
        self.assertRegex(self.script, r'setTimeout\(\(\) => URL\.revokeObjectURL\(url\), \d{4,}\)')

    def test_zoom_on_phones(self):
        viewport = next(e['attrs']['content'] for e in self.page.all('meta') if e['attrs'].get('name') == 'viewport')
        self.assertIn('width=device-width', viewport)
        self.assertNotRegex(viewport, 'user-scalable|maximum-scale')
        # iPhone Safari zooms in on a menu under 16px, so the last size set for touch must be 16px.
        self.assertIn('(pointer:coarse){select{font-size:16px}}', self.css)
        self.assertEqual(re.findall(r'[{}]select\{[^}]*font-size:(\d+)px', self.css)[-1], '16')

    def test_text_stands_out_from_the_page(self):
        colours = dict(re.findall(r'--(paper|ink|muted|accent):(#[0-9a-f]{6})', self.css))
        # #e4e7eb is the darkest of the light panels that hold text. 4.5 is the WCAG AA minimum.
        self.assertIn('background:#e4e7eb', self.css)
        for name in ('ink', 'muted', 'accent'):
            for behind in (colours['paper'], '#e4e7eb'):
                self.assertGreaterEqual(contrast(colours[name], behind), 4.5, (name, behind))

    def test_menu_edge_stands_out(self):
        edge = re.search(r'[{}]select\{[^}]*border:1px solid (#[0-9a-f]{6})', self.css)[1]
        # The menu is white on the #f0f2f4 side panel. 3 is the WCAG AA minimum for the edge of a control.
        self.assertIn('.workbench aside{background:#f0f2f4', self.css)
        for beside in ('#ffffff', '#f0f2f4'):
            self.assertGreaterEqual(contrast(edge, beside), 3, beside)


if __name__ == '__main__':
    unittest.main()

"""Render every PNG the brand kit needs from its SVGs, headless: app icons, touch icon, favicon, brand icon, share image.

    uv run --no-project --with playwright python scripts/brand-png.py            # icons
    uv run --no-project --with playwright python scripts/brand-png.py <site dir> # icons and landing/og.png

Uses the installed Chrome. <site dir> is a built copy of the site (dist/ after deploy.sh has assembled it).
"""
import functools, http.server, os, sys, threading
from playwright.sync_api import sync_playwright

os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SET = 'macos/Ergot/Assets.xcassets/AppIcon.appiconset/'
JOBS = [('macos/icon-ios.svg', SET + 'icon_ios_1024.png', 1024), ('brand/icon.svg', 'brand/icon-1024.png', 1024),
        ('macos/icon-ios.svg', 'landing/apple-touch-icon.png', 180), ('brand/icon-small.svg', 'landing/favicon-32.png', 32)]
for lab in ('math', 'biology'):
    JOBS += [('macos/icon-ios.svg', lab + '/landing/apple-touch-icon.png', 180), ('brand/icon-small.svg', lab + '/landing/favicon-32.png', 32)]
for n in (16, 32, 128, 256, 512):
    for k in (1, 2):
        JOBS.append(('macos/icon.svg', SET + 'icon_%dx%d@%dx.png' % (n, n, k), n * k))

with sync_playwright() as p:
    browser = p.chromium.launch(channel='chrome')
    for src, out, px in JOBS:
        page = browser.new_page(viewport={'width': px, 'height': px})
        page.set_content('<style>*{margin:0}svg{display:block;width:%dpx;height:%dpx}</style>%s' % (px, px, open(src).read()))
        page.screenshot(path=out, omit_background='ios' not in src)
        page.close()
    if len(sys.argv) > 1:
        handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=sys.argv[1])
        server = http.server.ThreadingHTTPServer(('127.0.0.1', 8931), handler)
        threading.Thread(target=server.serve_forever, daemon=True).start()
        page = browser.new_page(viewport={'width': 1200, 'height': 630}, color_scheme='light')
        page.goto('http://127.0.0.1:8931/')
        page.wait_for_timeout(3000)
        page.screenshot(path='landing/og.png')
    browser.close()

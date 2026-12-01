"""Print the accessibility labels from a uiautomator dump.

usage: python labels.py ui.xml

One line per node with a label: "TAP" when it has a tap action, the widget
class, its bounds, and the label (newlines shown as " | "). This is what a
screen reader announces; it is not TalkBack itself.
"""
import html
import re
import sys

sys.stdout.reconfigure(encoding='utf-8')
xml = open(sys.argv[1], encoding='utf-8', errors='replace').read()
for m in re.finditer(r'<node [^>]*>', xml):
    node = m.group(0)
    desc = re.search(r'content-desc="([^"]*)"', node).group(1)
    if not desc:
        continue
    tap = re.search(r'clickable="(\w+)"', node).group(1) == 'true'
    cls = re.search(r'class="([^"]*)"', node).group(1).split('.')[-1]
    bounds = re.search(r'bounds="([^"]*)"', node).group(1)
    text = html.unescape(desc).replace('\n', ' | ')
    print('TAP ' if tap else '    ', cls, bounds, text[:160])

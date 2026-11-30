#!/usr/bin/env python3
"""Read an Android uiautomator XML dump without issuing device commands."""
import re
import sys
import xml.etree.ElementTree as ET

if len(sys.argv) != 4 or sys.argv[1] not in {'bounds', 'checked'}:
    raise SystemExit('usage: rel100-ui.py bounds|checked UI_XML TEXT_OR_DESCRIPTION')
mode, path, needle = sys.argv[1:]
root = ET.parse(path).getroot()
for node in root.iter('node'):
    label = node.get('content-desc', '') + ' ' + node.get('text', '')
    if needle not in label:
        continue
    if mode == 'checked':
        print(node.get('checked', 'false'))
        raise SystemExit(0)
    match = re.fullmatch(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', node.get('bounds', ''))
    if match:
        x0, y0, x1, y1 = map(int, match.groups())
        print((x0 + x1) // 2, (y0 + y1) // 2)
        raise SystemExit(0)
raise SystemExit(f'UI element not found: {needle}')

#!/usr/bin/env python3
"""Render the editable SVG icon masters. Requires librsvg and macOS iconutil."""
from pathlib import Path
import hashlib
import json
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
ICONS = ROOT / 'assets/icon'
SOURCE = ICONS / 'source/calendar-icon.svg'

def render(source, destination, size):
    subprocess.run(['rsvg-convert', '-w', str(size), '-h', str(size), '-o', str(destination), str(source)], check=True)

for command in ['rsvg-convert', 'iconutil']:
    if not shutil.which(command):
        raise SystemExit(f'Required tool missing: {command}')
render(SOURCE, ICONS / 'source/calendar-icon-1024.png', 1024)
for size in [16, 32, 64, 128, 256, 512]:
    render(SOURCE, ICONS / f'calendar-icon-{size}.png', size)
render(SOURCE, ICONS / 'calendar-github-avatar-400.png', 400)
render(ICONS / 'source/calendar-menubar.svg', ICONS / 'MenuBarIconTemplate.png', 20)
render(ICONS / 'source/calendar-menubar.svg', ICONS / 'MenuBarIconTemplate@2x.png', 40)

with tempfile.TemporaryDirectory(prefix='calendar-icons-') as temporary:
    work = Path(temporary)
    # iOS applies its own app-icon mask and requires an opaque, full-bleed background.
    svg = SOURCE.read_text()
    svg = svg.replace('  <defs>', '  <rect width="1024" height="1024" fill="#1D292D"/>\n  <defs>', 1)
    ios = work / 'ios.svg'
    ios.write_text(svg)
    # Keep the approved light master independent of the dark icon palette.
    light_source = ICONS / 'source/calendar-icon-light.svg'
    light_svg = light_source.read_text()
    for size in [128, 256, 512, 1024]:
        render(light_source, ICONS / f'calendar-icon-light-{size}.png', size)
    light_ios = work / 'light-ios.svg'
    light_ios.write_text(light_svg.replace('  <defs>', '  <rect width="1024" height="1024" fill="#F7FBF8"/>\n  <defs>', 1))
    render(light_ios, ROOT / 'iOS/Assets.xcassets/AppIcon.appiconset/AppIcon.png', 1024)
    # Retain AppIconLight as an alias for installations that already selected it.
    for name, source in [('AppIconLight', light_ios), ('AppIconDark', ios), ('IconPreviewLight', light_ios), ('IconPreviewDark', ios)]:
        app_icon = name in ['AppIconLight', 'AppIconDark']
        folder = ROOT / 'iOS/Assets.xcassets' / (name + ('.appiconset' if app_icon else '.imageset'))
        folder.mkdir(exist_ok=True)
        render(source, folder / 'Icon.png', 1024 if app_icon else 128)
        image = {'filename': 'Icon.png', 'idiom': 'universal'}
        if app_icon: image.update(platform='ios', size='1024x1024')
        (folder / 'Contents.json').write_text(json.dumps({'images': [image], 'info': {'author': 'xcode', 'version': 1}}, indent=2) + '\n')

    social = work / 'social.svg'
    master = ET.fromstring(SOURCE.read_text())
    inner = ''.join(ET.tostring(child, encoding='unicode') for child in master if not child.tag.endswith('title'))
    social.write_text('<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="640" viewBox="0 0 1280 640"><rect width="1280" height="640" fill="#1D292D"/><g transform="translate(320 0) scale(.625)">' + inner + '</g></svg>')
    subprocess.run(['rsvg-convert', '-o', str(ICONS / 'calendar-social-preview-1280x640.png'), str(social)], check=True)
    iconset = work / 'Calendar.iconset'
    iconset.mkdir()
    for base in [16, 32, 128, 256, 512]:
        for scale in [1, 2]:
            suffix = '@2x' if scale == 2 else ''
            render(SOURCE, iconset / f'icon_{base}x{base}{suffix}.png', base * scale)
    subprocess.run(['iconutil', '-c', 'icns', str(iconset), '-o', str(ICONS / 'Calendar.icns')], check=True)

manifest = json.loads((ICONS / 'manifest.json').read_text())
manifest['source'] = 'source/calendar-icon.svg'
manifest['layout_revision'] = '0.0.24: matching 30pt outlines and 40pt bindings for light and dark'
for entry in manifest['assets']:
    entry['sha256'] = hashlib.sha256((ICONS / entry['path']).read_bytes()).hexdigest()
manifest['ios_icon'] = {
    'path': 'iOS/Assets.xcassets/AppIcon.appiconset/AppIcon.png',
    'sha256': hashlib.sha256((ROOT / 'iOS/Assets.xcassets/AppIcon.appiconset/AppIcon.png').read_bytes()).hexdigest()
}
manifest['light_icon'] = {
    'source': 'source/calendar-icon-light.svg',
    'ios_path': 'iOS/Assets.xcassets/AppIconLight.appiconset/Icon.png',
    'sha256': hashlib.sha256((ROOT / 'iOS/Assets.xcassets/AppIconLight.appiconset/Icon.png').read_bytes()).hexdigest()
}
(ICONS / 'manifest.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + '\n')
print('Rendered App, menu bar, iOS and preview icons; refreshed manifest.')

#!/usr/bin/env python3
"""Turns the upstream Fluxer iOS app into the Horizont app. Safe to run again after an upstream merge."""
import glob, json, os, re, subprocess
from PIL import Image

NAME, BUNDLE, HOST = 'Horizont', 'eu.horizontmc.chat', 'chat.horizontmc.eu'
ROOT = subprocess.check_output(['git', 'rev-parse', '--show-toplevel'], text=True).strip()
os.chdir(ROOT)
HERE = 'tool/horizont'


def edit(path, *subs):
    s = o = open(path, encoding='utf-8').read()
    for pat, rep in subs:
        s = re.sub(pat, rep, s)
    if s != o:
        open(path, 'w', encoding='utf-8').write(s)


# --- bundle ids, app group, keychain -------------------------------------------------
ids = [(r'group\.com\.fluxer\b', f'group.{BUNDLE}'),
       (r'(PRODUCT_BUNDLE_IDENTIFIER = )com\.fluxer\b', rf'\g<1>{BUNDLE}'),
       (r'(\$\(AppIdentifierPrefix\))com\.fluxer\b', rf'\g<1>{BUNDLE}'),
       (r'com\.fluxer\.receive_sharing_intent', f'{BUNDLE}.receive_sharing_intent')]
for p in ['ios/Runner/Info.plist', 'ios/BroadcastExtension/SampleHandler.swift',
          'ios/Shared/PushNotificationPayload.swift', *glob.glob('ios/*/*.entitlements')]:
    edit(p, *ids)
edit('ios/Runner.xcodeproj/project.pbxproj', *ids,
     (r'DEVELOPMENT_TEAM = 3G5837T29K;', 'DEVELOPMENT_TEAM = "";'),
     (r'"Fluxer( [A-Z][^"]*)"', rf'"{NAME}\g<1>"'), (r'"Share to Fluxer"', f'"Share to {NAME}"'),
     (r'(CFBundleDisplayName = )Fluxer;', rf'\g<1>{NAME};'),
     (r'\t*ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES = [^;]*;\n', ''),
     (r'\t*[^\n]*AppIcon(?:Starfield|Sweden|Greyscale|GreyscaleBrutalist|Rainbow|Waves|ChromaticAberration'
      r'|DefaultBrutalist|CanaryBrutalist)\.icon in Resources \*/[^\n]*\n', ''))
# Links, passkeys, App Attest and age range need files or approvals only Fluxer has.
edit('ios/Runner/Runner.entitlements',
     (r'\t<key>com\.apple\.developer\.associated-domains</key>\n\t<array>.*?</array>\n'.replace('.*?', r'[\s\S]*?'), ''),
     (r'\t<key>com\.apple\.developer\.declared-age-range</key>\n\t<true/>\n', ''),
     (r'\t<key>com\.apple\.developer\.devicecheck\.app-attest-opt-in</key>\n\t<array>[\s\S]*?</array>\n', ''),
     (r'\t<key>com\.apple\.developer\.devicecheck\.appattest-environment</key>\n\t<string>[^<]*</string>\n', ''))
edit('ios/Runner/Info.plist',
     (r'\t<key>CFBundleIcons(?:~ipad)?</key>\n\t<dict>[\s\S]*?\n\t</dict>\n', ''),
     (r'(<key>CFBundleName</key>\s*<string>)fluxer', rf'\g<1>{NAME}'))

# --- texts ----------------------------------------------------------------------------
word = (r'(?<![A-Za-z_])Fluxer(?![A-Za-z_])(?! (?:Labs|Platform)\b)', NAME)
for p in ['ios/Runner/Info.plist', 'ios/Runner/InfoPlist.xcstrings', 'ios/Runner/Localizable.xcstrings', *glob.glob('ios/*Extension/InfoPlist.xcstrings'),
          *glob.glob('ios/Runner/*.lproj/*.strings'), *glob.glob('ios/*/Info.plist')]:
    if os.path.exists(p):
        edit(p, word)
KEEP = re.compile(r'^(premiumPageAbout|operatorPass|userSettingsJoinFluxerLabs)')
for p in glob.glob('lib/l10n/*.arb'):
    raw = open(p, encoding='utf-8').read()
    out = []
    for line in raw.split('\n'):
        m = re.match(r'(\s*"([^"@][^"]*)"\s*:\s*)(".*)$', line)
        if m and not KEEP.match(m[2]):
            v = re.sub(r'(?<![A-Za-z_])Plutonium(?![A-Za-z_])', 'Premium', re.sub(*word, m[3])).replace(f'{NAME} Premium', 'Premium')
            if m[2] in ('instanceUrlPlaceholder', 'instanceUrlHelper'):
                v = v.replace('fluxer.com', HOST)
            line = m[1] + v
        out.append(line)
    new = '\n'.join(out)
    json.loads(new)
    if new != raw:
        open(p, 'w', encoding='utf-8').write(new)
edit('lib/features/voice/utils/callkit/callkit_params.dart', (r"appName: 'Fluxer'", f"appName: '{NAME}'"))
edit('lib/core/push/web_push/web_push_envelope.dart', (r"= 'Fluxer';", f"= '{NAME}';"))
edit('lib/features/shell/utils/splash_quotes.dart', word)

# --- default server -------------------------------------------------------------------
edit('lib/core/instance/instance_constants.dart',
     (r"(defaultApiBaseUrl = )'[^']*'", rf"\g<1>'https://{HOST}/api'"),
     (r"(defaultGatewayUrl = )'[^']*'", rf"\g<1>'wss://{HOST}/gateway'"),
     (r"(defaultInstanceInputUrl = )'[^']*'", rf"\g<1>'{HOST}'"),
     (r"(defaultTermsUrl = )'[^']*'", rf"\g<1>'https://{HOST}/terms'"),
     (r"(defaultPrivacyUrl = )'[^']*'", rf"\g<1>'https://{HOST}/privacy'"),
     (r"(defaultProductName = )'[^']*'", rf"\g<1>'{NAME}'"),
     (r"(defaultPremiumProductName = )'[^']*'", r"\g<1>'Premium'"),
     (r"(officialInstanceHosts = <String>\{)[^}]*\}", rf"\g<1>'{HOST}'}}"))
edit('lib/core/instance/instance_endpoints.dart',
     (r"(defaultMedia = )'[^']*'", rf"\g<1>'https://{HOST}/media'"),
     (r"(defaultStaticCdn = )'[^']*'", rf"\g<1>'https://{HOST}'"),
     (r"(defaultInvite = )'[^']*'", rf"\g<1>'https://{HOST}/invite'"),
     (r"(defaultGift = )'[^']*'", rf"\g<1>'https://{HOST}/gift'"),
     (r"(defaultWebApp = )'[^']*'", rf"\g<1>'https://{HOST}'"),
     (r'selfHosted = false', 'selfHosted = true'))
edit('lib/core/instance/runtime_config.dart',
     (r'(defaults = InstanceRuntimeConfig\(\s*productName: [^,]*,\s*selfHosted: )false(,\s*stripeEnabled: )true',
      r'\g<1>true\g<2>false'))
# Passkeys on iOS need an associated domain, which this build does not have.
edit('lib/core/instance/endpoint_normalizer.dart',
     (r"return defaultTargetPlatform != TargetPlatform\.iOS \|\|\s*const InstanceEndpointNormalizer\(\)"
      r"\.isOfficialInstanceInput\(apiBaseUrl\);", 'return defaultTargetPlatform != TargetPlatform.iOS;'))
# The host only marks our own pushes: the chat server sends them straight to Apple.
edit('lib/core/push/web_push/web_push_relay.dart', (r"(kPushRelayOrigin = )'[^']*'", rf"\g<1>'https://{HOST}'"))
edit('lib/core/platform/alternate_app_icon_settings.dart',
     (r'TargetPlatform\.iOS => true', 'TargetPlatform.iOS => false'))

# --- pictures -------------------------------------------------------------------------
import potrace

icon = Image.open(f'{HERE}/icon.png').convert('RGB')
symbol = Image.open(f'{HERE}/symbol.png').convert('RGBA')
word_img = Image.open(f'{HERE}/wordmark.png').convert('RGBA')


def trace(img, box_w, box_h, fit):
    a = img.getchannel('A')
    a = a.crop(a.getbbox())
    a = a.resize((a.width * 3, a.height * 3), Image.LANCZOS)
    pad = Image.new('L', (a.width + 20, a.height + 20))
    pad.paste(a, (10, 10))
    curves = potrace.Bitmap(pad.point(lambda v: 255 * (v < 128)).convert('1')).trace()
    k = min(box_w * fit / a.width, box_h * fit / a.height)
    ox, oy = (box_w - pad.width * k) / 2, (box_h - pad.height * k) / 2
    f = lambda p: f'{p.x * k + ox:.2f} {p.y * k + oy:.2f}'
    d = ''
    for c in curves:
        d += 'M' + f(c.start_point)
        for s in c.segments:
            d += f'L{f(s.c)}L{f(s.end_point)}' if s.is_corner else f'C{f(s.c1)} {f(s.c2)} {f(s.end_point)}'
        d += 'Z'
    return d


def svg(path, w, h, d, fill):
    open(path, 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 {w} {h}">'
                          f'<path fill="{fill}" fill-rule="evenodd" d="{d}"/></svg>\n')


svg('assets/images/fluxer-symbol.svg', 512, 512, trace(symbol, 512, 512, .56), '#fff')
svg('assets/images/fluxer-logo-monochrome.svg', 512, 512, trace(symbol, 512, 512, .92), 'currentColor')
svg('assets/images/fluxer-logo-text.svg', 1374, 366, trace(word_img, 1374, 366, .98), 'currentColor')
svg('assets/images/fluxer-logo-wordmark-monochrome.svg', 1959, 512, trace(word_img, 1959, 512, .98), 'currentColor')
icon.save('assets/images/app_icon.png')
icon.resize((256, 256), Image.LANCZOS).save('assets/images/app_icon_previews/ios/default.png')

# app icon: gradient without the mark + white mark as its own layer
W = icon.width
corner = [icon.getpixel(p) for p in ((2, 2), (W - 3, 2), (2, W - 3), (W - 3, W - 3))]
small = Image.new('RGB', (2, 2))
small.putdata(corner)
grad = Image.new('RGB', (W, W))
px = grad.load()
for y in range(W):
    for x in range(W):
        u, v = x / (W - 1), y / (W - 1)
        px[x, y] = tuple(round(corner[0][i] * (1 - u) * (1 - v) + corner[1][i] * u * (1 - v)
                               + corner[2][i] * (1 - u) * v + corner[3][i] * u * v) for i in range(3))
a = symbol.getchannel('A')
a = a.crop(a.getbbox())
k = W * .52 / max(a.size)
a = a.resize((round(a.width * k), round(a.height * k)), Image.LANCZOS)
mark = Image.new('RGBA', (W, W), (255, 255, 255, 0))
white = Image.new('RGBA', a.size, (255, 255, 255, 255))
white.putalpha(a)
mark.paste(white, ((W - a.width) // 2, (W - a.height) // 2))
for d in ('AppIcon', 'CanaryAppIcon'):
    base = f'ios/Runner/{d}.icon'
    for f in glob.glob(base + '/Assets/*'):
        os.remove(f)
    grad.save(f'{base}/Assets/Background.png')
    mark.save(f'{base}/Assets/Mark.png')
    json.dump({'fill': {'solid': 'display-p3:0.40000,0.36000,1.00000,1.00000'},
               'groups': [{'layers': [{'image-name': 'Mark.png', 'name': 'Mark'},
                                      {'image-name': 'Background.png', 'name': 'Background'}],
                           'shadow': {'kind': 'neutral', 'opacity': 0.5},
                           'translucency': {'enabled': False, 'value': 0.5}}],
               'supported-platforms': {'circles': ['watchOS'], 'squares': 'shared'}},
              open(f'{base}/icon.json', 'w'), indent=2)
for p in glob.glob('ios/Runner/Assets.xcassets/LaunchImage.imageset/*.png') \
        + glob.glob('ios/Runner/Assets.xcassets/CallKitLogo.imageset/*.png'):
    n = Image.open(p).width
    m = mark.crop(mark.getchannel('A').getbbox())
    m.thumbnail((n, n), Image.LANCZOS)
    c = Image.new('RGBA', (n, n), (255, 255, 255, 0))
    c.paste(m, ((n - m.width) // 2, (n - m.height) // 2))
    c.save(p)
print('ok')

#!/usr/bin/env python3
"""Generates the OweMe redesign canvas (round 3): canvas.json + every .dc.html artboard.

Run:  python3 docs/design/gerador/gen_canvas.py
Python 3.9 compatible. Writes into build/design/canvas/project/ at the repo root (git-ignored)
and removes artboards that no longer exist.
"""
import json
import os

REPO_ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')
OUT = os.path.normpath(os.path.join(REPO_ROOT, 'build', 'design', 'canvas', 'project'))

# ---------------------------------------------------------------- tokens

LIGHT = dict(
    name='light',
    bg='#F6F4EF', surface='#FFFFFF', surface2='#EFECE5', line='#E3DFD6',
    outline='#8C867C', outline_soft='#CBC5BA',
    ink='#1D1B18', ink2='#625D55',
    accent='#2563EB', accent_text='#2563EB', on_accent='#FFFFFF', accent_tint='#EFF6FF',
    pos='#15803D', pos_tint='#EAF6EE',
    neg='#C2410C', neg_tint='#FFF1E8',   # option C: vivid orange = money against you
    danger='#D32F2F', danger_tint='#FCEDED', on_danger='#FFFFFF',   # red stays for error and delete
    scrim='rgba(20,19,18,0.48)', handle='#CFC9BE',
    snack='#2B2925', snack_text='#F3F0EA', snack_action='#93C5FD',
    fab_shadow='0 6px 18px rgba(37,99,235,0.32)',
    placeholder='#625D55',
    **dict(display="Inter, system-ui, sans-serif", display_w=700, display_track='-0.025em', display_opsz='32',
           display_rs=0.5, display_rs_w=500,
           mark_w=700, size_home=48, size_person=52, size_summary=48, size_input=48),
)

DARK = dict(
    name='dark',
    bg='#141312', surface='#1E1C1A', surface2='#2A2724', line='#36322E',
    outline='#7D776E', outline_soft='#4A4540',
    ink='#F3F0EA', ink2='#ADA79D',
    accent='#2563EB', accent_text='#93C5FD', on_accent='#FFFFFF', accent_tint='#1B2A47',
    pos='#6BCB8B', pos_tint='#17301F',
    neg='#FB923C', neg_tint='#3A2416',
    danger='#F87171', danger_tint='#3A1C1C', on_danger='#2A0A0A',
    scrim='rgba(0,0,0,0.60)', handle='#4A4540',
    snack='#F3F0EA', snack_text='#1D1B18', snack_action='#1D4ED8',
    fab_shadow='0 6px 18px rgba(0,0,0,0.50)',
    placeholder='#ADA79D',
    **dict(display="Inter, system-ui, sans-serif", display_w=700, display_track='-0.025em', display_opsz='32',
           display_rs=0.5, display_rs_w=500,
           mark_w=700, size_home=48, size_person=52, size_summary=48, size_input=48),
)

# Money-colour variants compared on the decision board (only these keys differ).
VARIANTS = [
    dict(key='A', title='A · Atual: verde + terracota', light=dict(pos='#0B6B45', pos_tint='#E3F2EA', neg='#A8430C', neg_tint='#FAEBE1'),
         dark=dict(pos='#5BD09A', pos_tint='#16352A', neg='#FF9F70', neg_tint='#3D2418')),
    dict(key='B', title='B · Verde + vermelho', light=dict(pos='#15803D', pos_tint='#EAF6EE', neg='#D32F2F', neg_tint='#FCEDED'),
         dark=dict(pos='#6BCB8B', pos_tint='#17301F', neg='#F87171', neg_tint='#3A1C1C')),
    dict(key='C', title='C · Verde + laranja vivo', light=dict(pos='#15803D', pos_tint='#EAF6EE', neg='#C2410C', neg_tint='#FFF1E8'),
         dark=dict(pos='#6BCB8B', pos_tint='#17301F', neg='#FB923C', neg_tint='#3A2416')),
]
RECOMMENDED = 'C'   # Jan's decision (round 3)

SANS = "Inter, system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif"
# Inter with its optical-size axis (opsz 14..32): at 32 it uses the tighter "display" drawing for big numbers.
FONTS = 'https://fonts.googleapis.com/css2?family=Inter:opsz,wght@14..32,400..800&display=swap'
FONTS_ALL = ('https://fonts.googleapis.com/css2?family=Inter:opsz,wght@14..32,400..800'
             '&family=Manrope:wght@700;800&family=Space+Grotesk:wght@700&display=swap')

# Display-font candidates for the big numbers (round 3: Fraunces is out). Jan chose A (Inter) at weight 700
# (800 read too heavy, 600 too light): display optical size, -0.025em tracking, +4 px on every big number,
# "R$" at 50% and weight 500. The "OweMe" mark stays at 700, the same weight as the numbers.
# B and C stay as they were compared.
_AS_COMPARED = dict(w=700, track='-0.5px', opsz=None, rs=0.58, rs_w=700, mark_w=700,
                    size_home=44, size_person=48, size_summary=44, size_input=44)
FONT_OPTIONS = [
    dict(key='A', name='Inter', stack="Inter, system-ui, sans-serif", w=700, track='-0.025em', opsz='32', rs=0.5, rs_w=500,
         mark_w=700, size_home=48, size_person=52, size_summary=48, size_input=48),
    dict(_AS_COMPARED, key='B', name='Manrope', stack="Manrope, Inter, system-ui, sans-serif", mark_w=800),
    dict(_AS_COMPARED, key='C', name='Space Grotesk', stack="'Space Grotesk', Inter, system-ui, sans-serif"),
]
FONT_CHOSEN = 'A'

# ---------------------------------------------------------------- colour maths


def _lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _unlin(v):
    v = max(0.0, min(1.0, v))
    return 12.92 * v if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055


def _rgb(h):
    h = h.lstrip('#')
    return [int(h[i:i + 2], 16) for i in (0, 2, 4)]


def lum(h):
    r, g, b = [_lin(c) for c in _rgb(h)]
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = sorted([lum(a), lum(b)], reverse=True)
    return (la + 0.05) / (lb + 0.05)


DEUTAN = [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]]


def deutan(h):
    """Machado et al. (2009) deuteranopia simulation, severity 1.0, in linear RGB."""
    rgb = [_lin(c) for c in _rgb(h)]
    out = [sum(DEUTAN[r][c] * rgb[c] for c in range(3)) for r in range(3)]
    return '#%02X%02X%02X' % tuple(int(round(_unlin(v) * 255)) for v in out)


def ratio_txt(x):
    return ('%.1f' % x).replace('.', ',') + ':1'


# ---------------------------------------------------------------- primitives

ICONS = {
    'plus': '<path d="M12 5v14M5 12h14"/>',
    'back': '<path d="M19 12H5M11 18l-6-6 6-6"/>',
    'x': '<path d="M18 6 6 18M6 6l12 12"/>',
    'check': '<path d="M20 6 9 17l-5-5"/>',
    'chev_right': '<path d="m9 6 6 6-6 6"/>',
    'chev_down': '<path d="m6 9 6 6 6-6"/>',
    'arrow_right': '<path d="M5 12h14M13 6l6 6-6 6"/>',
    'star': '<path d="M12 3.6l2.6 5.2 5.7.8-4.1 4 1 5.7L12 16.6l-5.2 2.7 1-5.7-4.1-4 5.7-.8z"/>',
    'calendar': '<rect x="3.5" y="5" width="17" height="15.5" rx="2.5"/><path d="M8 3v4M16 3v4M3.5 10h17"/>',
    'up_right': '<path d="M7 17 17 7M8 7h9v9"/>',
    'down_left': '<path d="M17 7 7 17M16 17H7V8"/>',
    'check_circle': '<circle cx="12" cy="12" r="9"/><path d="m8.2 12.4 2.6 2.6 5-5.2"/>',
    'trash': '<path d="M4 7h16M10 11v6M14 11v6M6 7l1 12.2A2 2 0 0 0 9 21h6a2 2 0 0 0 2-1.8L18 7M9 7V4h6v3"/>',
    'pen': '<path d="M4 20h4L18.6 9.4a2.8 2.8 0 0 0-4-4L4 16v4z"/><path d="m13.5 6.5 4 4"/>',
    'user_plus': '<circle cx="9.5" cy="8" r="3.5"/><path d="M3 20a6.5 6.5 0 0 1 13 0M19 8v6M16 11h6"/>',
    'alert': '<circle cx="12" cy="12" r="9"/><path d="M12 7.5v5.5M12 16.5h.01"/>',
    'refresh': '<path d="M20 12a8 8 0 1 1-2.34-5.66L20 8.5"/><path d="M20 3.5v5h-5"/>',
    'notebook': '<rect x="5" y="3" width="14" height="18" rx="2"/><path d="M9 3v18M12.5 8h3M12.5 12h3"/>',
    'search': '<circle cx="11" cy="11" r="6.5"/><path d="m20 20-4.2-4.2"/>',
    'copy': '<rect x="9" y="9" width="11" height="11" rx="2.5"/><path d="M15 9V6.5A2.5 2.5 0 0 0 12.5 4h-6A2.5 2.5 0 0 0 4 6.5v6A2.5 2.5 0 0 0 6.5 15H9"/>',
    'repeat': '<path d="m17 3 3 3-3 3"/><path d="M4 11V9.5A3.5 3.5 0 0 1 7.5 6H20"/><path d="m7 21-3-3 3-3"/><path d="M20 13v1.5a3.5 3.5 0 0 1-3.5 3.5H4"/>',
    'minus': '<path d="M5 12h14"/>',
}


def icon(name, size=24, sw=2, filled=False):
    fill = 'currentColor' if filled else 'none'
    return ('<svg aria-hidden="true" width="%d" height="%d" viewBox="0 0 24 24" fill="%s" '
            'stroke="currentColor" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round" '
            'style="display:block;flex-shrink:0">%s</svg>') % (size, size, fill, sw, ICONS[name])


def act(inner, style, href=None, aria=None, pressed=None, attrs=''):
    """A link (when href) or a real button, styled as the control itself."""
    a = (' aria-label="%s"' % aria if aria else '') + attrs
    if href:
        return ('<a href="%s"%s style="text-decoration:none;box-sizing:border-box;%s">%s</a>'
                % (href, a, style, inner))
    p = ''
    if pressed is not None:
        p = ' aria-pressed="%s"' % ('true' if pressed else 'false')
    return ('<button type="button"%s%s style="border:0;margin:0;cursor:pointer;font-family:inherit;'
            'box-sizing:border-box;background:transparent;text-align:left;%s">%s</button>'
            % (a, p, style, inner))


TOP = '<div style="height:48px;flex-shrink:0"></div>'


def icon_btn(t, name, aria, href=None, color=None, size=24, filled=False):
    c = color or t['ink']
    st = ('width:48px;height:48px;padding:0;border-radius:999px;display:flex;align-items:center;'
          'justify-content:center;flex-shrink:0;color:%s' % c)
    return act(icon(name, size, filled=filled), st, href, aria)


def display_style(t, size):
    """CSS for a big number: display font, heavy weight, tight tracking, tabular digits, display optical size."""
    opsz = ("font-variation-settings:'opsz' %s;" % t['display_opsz']) if t.get('display_opsz') else ''
    return ('font-family:%s;font-size:%dpx;line-height:%dpx;font-weight:%d;letter-spacing:%s;%s'
            'font-variant-numeric:lining-nums tabular-nums' % (t['display'], size, size + 4, t['display_w'], t['display_track'], opsz))


def display_amount(t, value, color, size=None, rs=None):
    """The big number (balance, total, amount being typed). "R$" is smaller and lighter so the digits lead."""
    size = size or t['size_home']
    rs = rs or int(round(size * t['display_rs']))
    return ('<span style="%s;color:%s;white-space:nowrap;display:flex;align-items:baseline;gap:6px">'
            '<span style="font-size:%dpx;font-weight:%d;letter-spacing:0">R$</span><span>%s</span></span>') % (
        display_style(t, size), color, rs, t['display_rs_w'], value)


def avatar(t, initials, size=40, fs=14):
    return ('<span style="width:%dpx;height:%dpx;border-radius:999px;background:%s;color:%s;display:flex;align-items:center;'
            'justify-content:center;font-size:%dpx;line-height:1;font-weight:600;flex-shrink:0">%s</span>'
            % (size, size, t['surface2'], t['ink'], fs, initials))


def primary(t, label, href=None, ico=None, grow='full', danger=False):
    bg = t['danger'] if danger else t['accent']
    fg = t['on_danger'] if danger else t['on_accent']
    size = {'full': 'width:100%;', 'flex': 'flex:1;', 'auto': ''}[grow]
    inner = (icon(ico, 20) if ico else '') + '<span>%s</span>' % label
    st = ('%sheight:52px;padding:0 24px;border-radius:999px;background:%s;color:%s;display:flex;align-items:center;'
          'justify-content:center;gap:8px;font-size:16px;line-height:20px;font-weight:600;white-space:nowrap' % (size, bg, fg))
    return act(inner, st, href)


def outlined(t, label, href=None, ico=None, grow='full'):
    size = {'full': 'width:100%;', 'flex': 'flex:1;', 'auto': ''}[grow]
    inner = (icon(ico, 20) if ico else '') + '<span>%s</span>' % label
    st = ('%sheight:52px;padding:0 20px;border-radius:999px;background:%s;border:1.5px solid %s;color:%s;display:flex;'
          'align-items:center;justify-content:center;gap:8px;font-size:16px;line-height:20px;font-weight:600;white-space:nowrap'
          % (size, t['surface'], t['outline'], t['ink']))
    return act(inner, st, href)


def text_btn(t, label, color, href=None, ico=None):
    inner = (icon(ico, 20) if ico else '') + '<span>%s</span>' % label
    st = ('height:48px;padding:0 12px;border-radius:999px;color:%s;display:flex;align-items:center;justify-content:center;gap:8px;'
          'font-size:15px;line-height:20px;font-weight:600;white-space:nowrap;flex-shrink:0' % color)
    return act(inner, st, href)


def strong(color, text):
    return '<strong style="color:%s;font-weight:600;white-space:nowrap">%s</strong>' % (color, text)


def scrim(t):
    return '<div aria-hidden="true" style="position:absolute;left:0;top:0;right:0;bottom:0;background:%s"></div>' % t['scrim']


def handle(t):
    return ('<div style="display:flex;justify-content:center;padding:8px 0 4px;flex-shrink:0">'
            '<span style="width:32px;height:4px;border-radius:2px;background:%s"></span></div>' % t['handle'])


def snackbar(t, text, href=None, bottom=50, action='Desfazer'):
    btn = ''
    if action:
        btn = act(action, 'height:48px;padding:0 12px;border-radius:8px;color:%s;font-size:14px;line-height:20px;font-weight:600;'
                  'display:flex;align-items:center;flex-shrink:0' % t['snack_action'], href)
    return ('<div role="status" style="position:absolute;left:16px;right:16px;bottom:%dpx;min-height:52px;padding:2px 4px 2px 16px;'
            'border-radius:12px;background:%s;display:flex;align-items:center;gap:8px;box-shadow:0 4px 14px rgba(0,0,0,0.18)">'
            '<span style="flex:1;min-width:0;font-size:14px;line-height:20px;color:%s">%s</span>%s</div>'
            % (bottom, t['snack'], t['snack_text'], text, btn))


def fab(t, href=None, bottom=50):
    inner = icon('pen', 22) + '<span>Anotar</span>'
    st = ('position:absolute;right:20px;bottom:%dpx;height:56px;padding:0 24px 0 18px;border-radius:18px;background:%s;'
          'color:%s;display:flex;align-items:center;gap:10px;font-size:16px;line-height:20px;font-weight:600;box-shadow:%s'
          % (bottom, t['accent'], t['on_accent'], t['fab_shadow']))
    return act(inner, st, href)


# ---------------------------------------------------------------- lists and cards

def section_header(t, text, action=''):
    return ('<div style="display:flex;align-items:center;justify-content:space-between;min-height:48px;padding:0 8px 0 20px">'
            '<h2 style="margin:0;font-size:17px;line-height:24px;font-weight:600;color:%s">%s</h2>%s</div>' % (t['ink'], text, action))


def date_label(t, text):
    return ('<h3 style="margin:0;padding:0 20px;font-size:13px;line-height:18px;font-weight:600;color:%s">%s</h3>'
            % (t['ink2'], text))


def group(t, items, inset=68, margin=20):
    sep = '<div style="height:1px;background:%s;margin-left:%dpx"></div>' % (t['line'], inset)
    return ('<div style="margin:0 %dpx;background:%s;border:1px solid %s;border-radius:16px;overflow:hidden;'
            'display:flex;flex-direction:column">%s</div>') % (margin, t['surface'], t['line'], sep.join(items))


def hero_home(t, receive, rnote, owe, onote):
    return (
        '<section aria-label="Resumo" style="margin:0 20px;padding:20px;min-height:208px;box-sizing:border-box;background:%(surface)s;'
        'border:1px solid %(line)s;border-radius:20px;display:flex;flex-direction:column;gap:16px">'
        '<div style="display:flex;flex-direction:column;gap:2px">'
        '<span style="font-size:14px;line-height:20px;font-weight:600;color:%(ink2)s">Te devem</span>'
        '%(big)s'
        '<span style="font-size:13px;line-height:18px;color:%(ink2)s">%(rnote)s</span></div>'
        '<div style="height:1px;background:%(line)s"></div>'
        '<div style="display:flex;align-items:center;justify-content:space-between;gap:12px">'
        '<span style="display:flex;flex-direction:column"><span style="font-size:15px;line-height:20px;font-weight:600;color:%(ink)s">Você deve</span>'
        '<span style="font-size:13px;line-height:18px;color:%(ink2)s">%(onote)s</span></span>'
        '<span style="font-size:20px;line-height:28px;font-weight:600;color:%(neg)s;font-variant-numeric:tabular-nums;white-space:nowrap">R$ %(owe)s</span>'
        '</div></section>'
    ) % dict(t, big=display_amount(t, receive, t['pos'], t['size_home']), rnote=rnote, onote=onote, owe=owe)


def copy_icon(t, amount, state='idle', href=None):
    """Copy the balance: a 20 px icon inside a 48 x 48 touch target, right after the number. Turns into a check for ~2 s."""
    st = ('width:48px;height:48px;padding:0;border-radius:999px;display:flex;align-items:center;justify-content:center;flex-shrink:0;'
          'margin-right:-12px;color:%s')
    if state == 'done':
        return act(icon('check', 20, 2.5), st % t['accent_text'], href, 'Valor copiado: R$ %s' % amount)
    return act(icon('copy', 20), st % t['ink2'], href, 'Copiar valor: R$ %s' % amount)


def hero_person(t, kind, sentence, amount=None, copy=None, copy_href=None):
    """copy: None (no icon), 'idle' or 'done'."""
    bg = {'pos': t['pos_tint'], 'neg': t['neg_tint'], 'zero': t['surface2']}[kind]
    col = {'pos': t['pos'], 'neg': t['neg'], 'zero': t['ink']}[kind]
    head = '<span style="font-size:15px;line-height:20px;font-weight:600;color:%s">%s</span>' % (t['ink'], sentence)
    if amount:
        big = display_amount(t, amount, col, t['size_person'])
        if copy:
            big = ('<div style="display:flex;align-items:center;gap:4px"><div style="min-width:0">%s</div>%s</div>'
                   % (big, copy_icon(t, amount, copy, copy_href)))
    else:
        big = '<span style="%s;color:%s">Quites</span>' % (display_style(t, t['size_home']), t['ink'])
    return ('<section aria-label="Saldo" style="margin:0 20px;padding:16px 20px;height:116px;box-sizing:border-box;border-radius:20px;'
            'background:%s;display:flex;flex-direction:column;justify-content:center;gap:2px">%s%s</section>' % (bg, head, big))


def person_row(t, initials, name, kind, amount, href=None, highlight=False):
    status = {'pos': 'te deve', 'neg': 'você deve', 'zero': 'quites'}[kind]
    col = {'pos': t['pos'], 'neg': t['neg'], 'zero': t['ink2']}[kind]
    bg = t['accent_tint'] if highlight else 'transparent'
    inner = (
        avatar(t, initials) +
        '<span style="flex:1;min-width:0;display:flex;flex-direction:column">'
        '<span style="font-size:16px;line-height:22px;font-weight:500;color:%s;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">%s</span>'
        '<span style="font-size:13px;line-height:18px;color:%s">%s</span></span>'
        '<span style="font-size:16px;line-height:22px;font-weight:600;color:%s;font-variant-numeric:tabular-nums;white-space:nowrap">R$ %s</span>'
    ) % (t['ink'], name, t['ink2'], status, col, amount)
    st = ('display:flex;align-items:center;gap:12px;width:100%%;min-height:68px;padding:12px 16px;background:%s;color:%s'
          % (bg, t['ink']))
    return act(inner, st, href)


KIND = {
    'deve': dict(icon='up_right', label='Me deve', sign='+', sub='emprestei ou paguei algo'),
    'devo': dict(icon='down_left', label='Eu devo', sign='−', sub='pagou algo por mim'),
    'pagou': dict(icon='check_circle', label='Me pagou', sign='−', sub='recebi de volta'),
    'paguei': dict(icon='check_circle', label='Eu paguei', sign='+', sub='devolvi o que eu devia'),
}


def kind_colors(t, kind):
    chip_bg = {'deve': t['pos_tint'], 'devo': t['neg_tint']}.get(kind, t['surface2'])
    ic = {'deve': t['pos'], 'devo': t['neg']}.get(kind, t['ink2'])
    amt = {'deve': t['pos'], 'devo': t['neg']}.get(kind, t['ink'])
    return chip_bg, ic, amt


def kind_badge(t, kind, size=40, isz=20):
    chip_bg, ic, _ = kind_colors(t, kind)
    return ('<span style="width:%dpx;height:%dpx;border-radius:999px;background:%s;color:%s;display:flex;align-items:center;'
            'justify-content:center;flex-shrink:0">%s</span>' % (size, size, chip_bg, ic, icon(KIND[kind]['icon'], isz)))


def record_row(t, kind, title, sub, amount, href=None, repeat=None, muted=False):
    """sub: date and type/method. repeat: text shown after the repeat icon (e.g. 'todo mês', '2 de 2')."""
    k = KIND[kind]
    _, _, amt = kind_colors(t, kind)
    if muted:
        amt = t['ink2']
    rep_html = ''
    if repeat:
        rep_html = ('<span aria-hidden="true">·</span><span style="display:flex;align-items:center;gap:3px">'
                    '<span style="display:flex">%s</span><span>%s</span></span>' % (icon('repeat', 14), repeat))
    inner = (
        kind_badge(t, kind) +
        '<span style="flex:1;min-width:0;display:flex;flex-direction:column">'
        '<span style="font-size:16px;line-height:22px;font-weight:500;color:%s;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">%s</span>'
        '<span style="display:flex;align-items:center;gap:4px;font-size:13px;line-height:18px;color:%s;white-space:nowrap">'
        '<span>%s</span>%s</span></span>'
        '<span style="font-size:16px;line-height:22px;font-weight:600;color:%s;font-variant-numeric:tabular-nums;white-space:nowrap">%sR$ %s</span>'
    ) % (t['ink'], title, t['ink2'], sub, rep_html, amt, k['sign'], amount)
    st = 'display:flex;align-items:center;gap:12px;width:100%%;min-height:64px;padding:10px 16px;color:%s' % t['ink']
    return act(inner, st, href)


# ---------------------------------------------------------------- form pieces

def label_el(t, text, lid=None, error=False):
    col = t['danger'] if error else t['ink2']
    st = 'font-size:14px;line-height:20px;font-weight:600;color:%s' % col
    if lid:
        return '<label for="%s" style="%s">%s</label>' % (lid, st, text)
    return '<span style="%s">%s</span>' % (st, text)


def error_line(t, text):
    return ('<span role="alert" style="display:flex;align-items:center;gap:6px;font-size:13px;line-height:18px;color:%s">%s<span>%s</span></span>'
            % (t['danger'], icon('alert', 16), text))


def fsec(t, label, body, error=None, lid=None, after=''):
    return ('<div style="display:flex;flex-direction:column;gap:6px">%s%s%s%s</div>'
            % (label_el(t, label, lid, bool(error)) if label else '', body, error_line(t, error) if error else '', after))


def chip(t, label, selected=False, lead='', href=None, dashed=False):
    if selected:
        st_b = 'border:1.5px solid %s;background:%s' % (t['accent_text'], t['accent_tint'])
        lead = '<span style="color:%s;display:flex">%s</span>' % (t['accent_text'], icon('check', 18))
    else:
        st_b = 'border:1px %s %s;background:%s' % ('dashed' if dashed else 'solid', t['outline_soft'], t['surface'])
    pl = 8 if lead else 14
    st = ('height:44px;max-width:100%%;padding:0 14px 0 %dpx;border-radius:999px;%s;color:%s;display:flex;align-items:center;gap:6px;'
          'font-size:14px;line-height:20px;font-weight:500;white-space:nowrap;flex-shrink:0' % (pl, st_b, t['ink']))
    return act(lead + '<span style="overflow:hidden;text-overflow:ellipsis">%s</span>' % label, st, href,
               pressed=(selected if not href and not dashed else None))


def person_chip(t, initials, name, selected=False, href=None):
    return chip(t, name, selected, avatar(t, initials, 28, 11), href)


def new_person_chip(t, href=None):
    lead = '<span style="color:%s;display:flex;padding-left:4px">%s</span>' % (t['accent_text'], icon('plus', 18))
    return chip(t, 'Nova pessoa', False, lead, href, dashed=True)


def chip_row(chips, scroll=True):
    if scroll:
        return ('<div style="display:flex;gap:8px;overflow:hidden;margin-right:-20px;padding-right:20px">%s</div>'
                % ''.join(chips))
    return '<div style="display:flex;gap:8px;flex-wrap:wrap">%s</div>' % ''.join(chips)


def amount_input(t, value, lid, state='focus'):
    line = {'focus': t['accent_text'], 'error': t['danger'], 'idle': t['outline']}[state]
    w = 1 if state == 'idle' else 2
    col = t['ink2'] if value == '0,00' else t['ink']
    return (
        '<div style="flex:1;min-width:0;display:flex;align-items:baseline;gap:8px;padding-bottom:%dpx;border-bottom:%dpx solid %s">'
        '<span style="font-family:%s;font-size:%dpx;line-height:34px;font-weight:%d;color:%s">R$</span>'
        '<input id="%s" type="text" inputmode="numeric" value="%s" style="flex:1;min-width:0;border:0;outline:none;'
        'background:transparent;padding:0;margin:0;%s;color:%s" /></div>'
    ) % (6 if w == 2 else 7, w, line, t['display'], int(round(t['size_input'] * t['display_rs'])), t['display_rs_w'], t['ink2'], lid, value,
         display_style(t, t['size_input']), col)


def text_input(t, lid, value='', placeholder='', state='idle', suffix='', prefix=''):
    bc = {'focus': t['accent_text'], 'error': t['danger'], 'idle': t['outline']}[state]
    bw = 1 if state == 'idle' else 2
    pad = 15 if state == 'idle' else 14
    pr = (3 if bw == 1 else 2) if suffix else pad
    return (
        '<div style="height:52px;border-radius:12px;border:%dpx solid %s;background:%s;display:flex;align-items:center;gap:10px;'
        'padding:0 %dpx 0 %dpx;box-sizing:border-box">%s'
        '<input id="%s" type="text" value="%s" placeholder="%s" style="flex:1;min-width:0;height:100%%;border:0;outline:none;'
        'background:transparent;padding:0;margin:0;font-family:%s;font-size:16px;color:%s" />%s</div>'
    ) % (bw, bc, t['surface'], pr, pad, prefix, lid, value, placeholder, SANS, t['ink'], suffix)


def segmented(t, opts, sel, aria):
    parts = []
    for i, o in enumerate(opts):
        s = (o == sel)
        st = ('flex:1;height:44px;display:flex;align-items:center;justify-content:center;gap:6px;font-size:14px;line-height:20px;'
              'font-weight:600;color:%s;background:%s' % (t['ink'], t['accent_tint'] if s else t['surface']))
        if i > 0:
            st += ';border-left:1px solid %s' % t['outline']
        lead = ('<span style="color:%s;display:flex">%s</span>' % (t['accent_text'], icon('check', 18))) if s else ''
        parts.append(act(lead + '<span>%s</span>' % o, st, None, pressed=s))
    return ('<div role="group" aria-label="%s" style="display:flex;border:1px solid %s;border-radius:999px;overflow:hidden">%s</div>'
            % (aria, t['outline'], ''.join(parts)))


def date_chips(t, sel='Hoje', other='Outra data'):
    cal = '<span style="color:%s;display:flex;padding-left:4px">%s</span>' % (t['ink2'], icon('calendar', 18))
    return chip_row([chip(t, 'Hoje', sel == 'Hoje'), chip(t, 'Ontem', sel == 'Ontem'),
                     chip(t, other, sel == 'Outra', cal)], scroll=False)


# ---------------------------------------------------------------- screens: home and person

PEOPLE = [
    ('TC', 'Tio Carlos', 'pos', '1.200,00'),
    ('AP', 'Ana Paula', 'pos', '95,00'),
    ('M', 'Marcos', 'neg', '80,00'),
    ('B', 'Bia', 'zero', '0,00'),
]
HOME_LINKS = {'Ana Paula': 'Pessoa.dc.html', 'Marcos': 'PessoaNegativo.dc.html', 'Bia': 'PessoaQuites.dc.html'}


def app_bar_home(t):
    return ('<header style="height:56px;flex-shrink:0;display:flex;align-items:center;padding:0 20px">'
            '<span style="font-family:%s;font-size:26px;line-height:32px;font-weight:%d;letter-spacing:-0.5px;color:%s">OweMe</span>'
            '</header>') % (t['display'], t['mark_w'], t['ink'])


def app_bar_person(t, name, back_href=None, edit_href=None):
    return ('<header style="height:56px;flex-shrink:0;display:flex;align-items:center;gap:4px;padding:0 8px 0 4px">'
            '%s<h1 style="margin:0;flex:1;min-width:0;font-size:20px;line-height:28px;font-weight:600;color:%s;'
            'white-space:nowrap;overflow:hidden;text-overflow:ellipsis">%s</h1>%s</header>') % (
        icon_btn(t, 'back', 'Voltar', back_href), t['ink'], name, icon_btn(t, 'pen', 'Editar pessoa', edit_href))


def home_body(t, people=PEOPLE, receive='1.295,00', rnote='2 pessoas', owe='80,00', onote='1 pessoa',
              links=HOME_LINKS, highlight=None, fab_href='AnotarValor.dc.html', fab_bottom=50,
              add_href='NovaPessoa.dc.html', extra=''):
    rows = [person_row(t, i, n, k, a, links.get(n), highlight == n) for (i, n, k, a) in people]
    add = icon_btn(t, 'user_plus', 'Adicionar pessoa', add_href, t['accent_text'])
    return (TOP + app_bar_home(t) +
            '<main style="display:flex;flex-direction:column;gap:16px;padding-top:8px">' +
            hero_home(t, receive, rnote, owe, onote) +
            '<div style="display:flex;flex-direction:column;gap:6px">%s%s</div>' % (section_header(t, 'Pessoas', add), group(t, rows)) +
            '</main>' + fab(t, fab_href, fab_bottom) + extra)


def month_header(t, month, count, subtotal, caption='anotado no mês'):
    return ('<div style="display:flex;align-items:flex-end;justify-content:space-between;gap:12px;padding:0 20px">'
            '<span style="display:flex;flex-direction:column"><h3 style="margin:0;font-size:17px;line-height:24px;font-weight:600;color:%s">%s</h3>'
            '<span style="font-size:13px;line-height:18px;color:%s">%s</span></span>'
            '<span style="display:flex;flex-direction:column;align-items:flex-end">'
            '<span style="font-size:16px;line-height:22px;font-weight:600;color:%s;font-variant-numeric:tabular-nums;white-space:nowrap">%s</span>'
            '<span style="font-size:13px;line-height:18px;color:%s">%s</span></span></div>'
            % (t['ink'], month, t['ink2'], count, t['ink'], subtotal, t['ink2'], caption))


def month_collapsed(t, month, count, subtotal, href=None):
    inner = ('<span style="flex:1;min-width:0;display:flex;flex-direction:column">'
             '<span style="font-size:17px;line-height:24px;font-weight:600;color:%s">%s</span>'
             '<span style="font-size:13px;line-height:18px;color:%s">%s</span></span>'
             '<span style="display:flex;flex-direction:column;align-items:flex-end">'
             '<span style="font-size:16px;line-height:22px;font-weight:600;color:%s;font-variant-numeric:tabular-nums;white-space:nowrap">%s</span>'
             '<span style="font-size:13px;line-height:18px;color:%s">anotado no mês</span></span>'
             '<span style="color:%s;display:flex">%s</span>'
             % (t['ink'], month, t['ink2'], count, t['ink'], subtotal, t['ink2'], t['ink2'], icon('chev_down', 22)))
    st = ('margin:0 20px;display:flex;align-items:center;gap:12px;min-height:72px;padding:12px 12px 12px 16px;border:1px solid %s;'
          'border-radius:16px;background:%s;color:%s' % (t['line'], t['surface'], t['ink']))
    return act(inner, st, href, 'Mostrar %s de %s' % (count, month.lower()), attrs=' aria-expanded="false"')


def month_block(t, header, items):
    return '<div style="display:flex;flex-direction:column;gap:8px">%s%s</div>' % (header, group(t, items))


def ana_history(t, *, with_cinema=True, cinema_href='EditarRegistro.dc.html', stream_href='EditarOcorrencia.dc.html',
                months=('dez',), oct_href=None):
    """Ana Paula: Oct-Dec 2026. She settles each month; today is Sat 12 Dec. Balance 95,00 (50,00 without Cinema)."""
    blocks = []
    dec = []
    if with_cinema:
        dec.append(record_row(t, 'deve', 'Cinema', 'Hoje · Me deve', '45,00', cinema_href))
    dec += [record_row(t, 'deve', 'Streaming', 'Qui, 10', '15,00', stream_href, repeat='todo mês'),
            record_row(t, 'deve', 'Almoço', 'Qua, 9 · Me deve', '32,00'),
            record_row(t, 'devo', 'Uber da volta', 'Ter, 8 · Eu devo', '20,00'),
            record_row(t, 'deve', 'Padaria', 'Seg, 7 · Me deve', '23,00'),
            record_row(t, 'pagou', 'Me pagou', 'Sáb, 5 · Pix', '300,00')]
    dec_hdr = month_header(t, 'Dezembro', '%d anotações' % (6 if with_cinema else 5), '+R$ 95,00' if with_cinema else '+R$ 50,00')
    blocks.append(month_block(t, dec_hdr, dec))
    if 'nov' in months:
        nov = [record_row(t, 'deve', 'Açaí', 'Sáb, 28 · Me deve', '13,00'),
               record_row(t, 'deve', 'Pizza de sexta', 'Sex, 20 · Me deve', '150,00'),
               record_row(t, 'deve', 'Ingresso do show', 'Dom, 15', '90,00', repeat='2 de 2'),
               record_row(t, 'deve', 'Streaming', 'Ter, 10', '15,00', repeat='todo mês'),
               record_row(t, 'deve', 'Almoço', 'Sex, 6 · Me deve', '32,00'),
               record_row(t, 'pagou', 'Me pagou', 'Ter, 3 · Pix', '180,00')]
        blocks.append(month_block(t, month_header(t, 'Novembro', '6 anotações', '+R$ 300,00'), nov))
    if 'out' in months:
        blocks.append(month_collapsed(t, 'Outubro', '4 anotações', '+R$ 180,00', oct_href))
    return ''.join(blocks)


def person_body(t, name, hero, history, back_href=None, edit_href=None, fab_href=None, fab_bottom=50, extra='', hist_action=''):
    top = hero
    return (TOP + app_bar_person(t, name, back_href, edit_href) +
            '<main style="display:flex;flex-direction:column;gap:16px;padding-top:8px">%s'
            '<div style="display:flex;flex-direction:column;gap:12px">%s'
            '<div style="display:flex;flex-direction:column;gap:20px">%s</div></div></main>'
            % (top, section_header(t, 'Histórico', hist_action), history) + fab(t, fab_href, fab_bottom) + extra)


def ana_hero(t, amount='95,00', copy='idle', copy_href=None):
    return hero_person(t, 'pos', 'Ana Paula te deve', amount, copy, copy_href)


def ana_page(t, *, back='Main.dc.html', edit='EditarPessoa.dc.html', fab_href='AnotarValor.dc.html', fab_bottom=50, extra='',
             amount='95,00', copy='idle', copy_href='PessoaCopiado.dc.html', reps_href='PessoaRepeticoes.dc.html', **hist):
    return person_body(
        t, 'Ana Paula', ana_hero(t, amount, copy, copy_href), ana_history(t, **hist), back, edit, fab_href, fab_bottom, extra,
        hist_action=text_btn(t, 'Repetições', t['accent_text'], reps_href, 'repeat'))


# ---------------------------------------------------------------- screens: record flow

STEP_NAMES = {3: ['Valor', 'Descrição', 'Confira'], 2: ['Valor', 'Confira']}
STEP_STYLE = 'named'   # applied after the comparison board (PassosComparacao): A, steps with names


def stepper_named(t, step, total):
    """A: the three steps by name, numbered circles joined by short lines. Done = check, current = filled blue."""
    items = []
    for i, name in enumerate(STEP_NAMES[total], 1):
        if i < step:
            bg, fg, inner, border, lc, lw = t['accent_tint'], t['accent_text'], icon('check', 12, 3), 'none', t['ink2'], 500
        elif i == step:
            bg, fg, inner, border, lc, lw = t['accent'], t['on_accent'], str(i), 'none', t['ink'], 600
        else:
            bg, fg, inner, border, lc, lw = 'transparent', t['ink2'], str(i), '1.5px solid %s' % t['outline'], t['ink2'], 500
        conn = ''
        if i > 1:
            conn = ('<span aria-hidden="true" style="width:16px;height:2px;border-radius:1px;background:%s"></span>'
                    % (t['accent_text'] if i <= step else t['outline_soft']))
        items.append(
            '<li%s style="display:flex;align-items:center;gap:6px">%s'
            '<span aria-hidden="true" style="width:20px;height:20px;box-sizing:border-box;border-radius:999px;background:%s;border:%s;color:%s;'
            'display:flex;align-items:center;justify-content:center;font-size:11px;line-height:1;font-weight:700">%s</span>'
            '<span style="font-size:13px;line-height:18px;font-weight:%d;color:%s;white-space:nowrap">%s</span></li>'
            % (' aria-current="step"' if i == step else '', conn, bg, border, fg, inner, lw, lc, name))
    return ('<ol aria-label="Passo %d de %d" style="list-style:none;margin:0;padding:0;display:flex;align-items:center;gap:8px">%s</ol>'
            % (step, total, ''.join(items)))


def stepper_ring(t, step, total):
    """B: a small progress ring with "1/3" inside, at the right of the header."""
    circ = 94.25
    return ('<span role="img" aria-label="Passo %d de %d" style="position:relative;width:48px;height:48px;flex-shrink:0;display:flex;'
            'align-items:center;justify-content:center"><svg aria-hidden="true" width="40" height="40" viewBox="0 0 36 36" style="display:block">'
            '<circle cx="18" cy="18" r="15" fill="none" stroke="%s" stroke-width="3"/>'
            '<circle cx="18" cy="18" r="15" fill="none" stroke="%s" stroke-width="3" stroke-linecap="round" stroke-dasharray="%.2f %.2f" '
            'transform="rotate(-90 18 18)"/></svg><span aria-hidden="true" style="position:absolute;font-size:11px;line-height:1;font-weight:700;'
            'color:%s;font-variant-numeric:tabular-nums">%d/%d</span></span>'
            % (step, total, t['outline_soft'], t['accent_text'], circ * step / total, circ, t['ink'], step, total))


def stepper_line(t, step, total):
    """C: one thin continuous line across the screen, under the header (no segments)."""
    return ('<div role="progressbar" aria-label="Passo %d de %d" aria-valuemin="1" aria-valuemax="%d" aria-valuenow="%d" '
            'style="height:3px;flex-shrink:0;background:%s"><div style="width:%.1f%%;height:3px;border-radius:0 2px 2px 0;background:%s"></div></div>'
            % (step, total, total, step, t['line'], 100.0 * step / total, t['accent_text']))


def step_header(t, title, nav='back', nav_href=None, right='', step=None, total=None, sub='', style=None):
    style = style or STEP_STYLE
    aria = 'Fechar' if nav == 'x' else 'Voltar'
    h1 = '<h1 style="margin:0;font-size:20px;line-height:28px;font-weight:600;color:%s">%s</h1>'
    small = '<span style="font-size:13px;line-height:18px;color:%s">%s</span>'
    after = ''
    if step and style == 'named':
        col = h1 % (t['ink'], title) + stepper_named(t, step, total)
    elif step and style == 'ring':
        col = small % (t['ink2'], title) + h1 % (t['ink'], STEP_NAMES[total][step - 1])
        right = stepper_ring(t, step, total) + right
    elif step and style == 'line':
        col = h1 % (t['ink'], title)
        right = ('<span style="padding-right:12px;font-size:14px;line-height:20px;font-weight:600;color:%s;white-space:nowrap">%s · %d de %d</span>'
                 % (t['ink2'], STEP_NAMES[total][step - 1], step, total)) + right
        after = stepper_line(t, step, total)
    else:
        col = h1 % (t['ink'], title) + ((small % (t['ink2'], sub)) if sub else '')
    return ('<header style="min-height:64px;flex-shrink:0;box-sizing:border-box;display:flex;align-items:center;gap:4px;padding:6px 8px 6px 4px">%s'
            '<div style="flex:1;min-width:0;display:flex;flex-direction:column;gap:4px">%s</div>%s</header>%s'
            % (icon_btn(t, nav, aria, nav_href), col, right, after))


def page_footer(t, inner):
    """Fixed action strip: 16 px around the button (OweMeBottomActionArea) plus the ~34 px bottom safe area."""
    return ('<div style="flex-shrink:0;border-top:1px solid %s;padding:16px 20px 50px;display:flex;flex-direction:column;gap:10px;'
            'background:%s">%s</div>' % (t['line'], t['surface'], inner))


def step_page(t, title, step, total, nav, nav_href, content, footer='', right='', sub=''):
    return (TOP + step_header(t, title, nav, nav_href, right, step, total, sub) +
            '<div style="flex:1;min-height:0;overflow:hidden;box-sizing:border-box;padding:12px 20px 16px;display:flex;'
            'flex-direction:column;gap:20px">%s</div>%s' % (content, footer))


TILE_ORDER3 = ['deve', 'devo', 'pagou']            # reading order; Me deve comes selected, so it rarely needs a tap
TILE_ORDER4 = ['deve', 'devo', 'pagou', 'paguei']  # if "Eu paguei" is approved: debts left, payments right


def type_tiles(t, sel='deve', order=TILE_ORDER3, hrefs=None, labelledby='tipo-rotulo'):
    hrefs = hrefs or {}
    fs = 14 if len(order) == 3 else 13
    tiles = []
    for kind in order:
        k = KIND[kind]
        _, ic, _ = kind_colors(t, kind)
        on = (kind == sel)
        badge = ''
        if on:
            badge = ('<span aria-hidden="true" style="position:absolute;top:6px;right:6px;width:18px;height:18px;border-radius:999px;'
                     'background:%s;color:%s;display:flex;align-items:center;justify-content:center">%s</span>'
                     % (t['accent_text'], t['bg'], icon('check', 12, 3)))
        inner = ('%s<span style="color:%s;display:flex">%s</span><span style="font-size:%dpx;line-height:18px;font-weight:%d;'
                 'white-space:nowrap">%s</span>' % (badge, ic, icon(k['icon'], 24), fs, 600 if on else 500, k['label']))
        border = ('2px solid %s' % t['accent_text']) if on else ('1px solid %s' % t['outline_soft'])
        st = ('position:relative;flex:1;min-width:0;min-height:76px;padding:10px 4px;border-radius:16px;border:%s;background:%s;'
              'color:%s;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:6px;text-align:center'
              % (border, t['accent_tint'] if on else t['surface'], t['ink']))
        href = None if on else hrefs.get(kind)
        tiles.append(act(inner, st, href, attrs=' role="radio" aria-checked="%s"' % ('true' if on else 'false')))
    lab = ('aria-labelledby="%s"' % labelledby) if labelledby else 'aria-label="Tipo"'
    return ('<div role="radiogroup" %s style="display:flex;gap:8px">%s</div>' % (lab, ''.join(tiles)))


WHO_LABEL = {'deve': 'Quem te deve?', 'devo': 'Para quem você deve?', 'pagou': 'Quem te pagou?', 'paguei': 'Para quem você pagou?'}


def people_chips(t, sel='Ana Paula', order=None, hrefs=None):
    order = order or [('AP', 'Ana Paula'), ('TC', 'Tio Carlos'), ('M', 'Marcos'), ('B', 'Bia')]
    hrefs = hrefs or {}
    return chip_row([person_chip(t, i, n, n == sel, hrefs.get(n)) for i, n in order] + [new_person_chip(t)])


def step_value(t, *, kind='deve', amount='32,00', amount_state='focus', amount_error=None, amount_after='', side='', who=None,
               who_error=None, who_after='', type_hrefs=None, order=TILE_ORDER3):
    """Step 1 content: Tipo (tiles) -> Valor -> person. The person label is a question that follows the type."""
    tipo = ('<div style="display:flex;flex-direction:column;gap:6px"><span id="tipo-rotulo" style="font-size:14px;line-height:20px;'
            'font-weight:600;color:%s">Tipo</span>%s</div>' % (t['ink2'], type_tiles(t, kind, order, type_hrefs)))
    amount_row = '<div style="display:flex;align-items:flex-end;gap:12px">%s%s</div>' % (amount_input(t, amount, 'valor', amount_state), side)
    return (tipo + fsec(t, 'Valor', amount_row, amount_error, 'valor', amount_after) +
            fsec(t, WHO_LABEL[kind], who if who is not None else people_chips(t), who_error, after=who_after))


def context_line(t, initials, text):
    return ('<div style="display:flex;align-items:center;gap:8px;min-height:28px">%s'
            '<span style="font-size:14px;line-height:20px;color:%s">%s</span></div>' % (avatar(t, initials, 28, 11), t['ink2'], text))


def fav_chip(t, label, href=None, selected=False):
    lead = '<span style="color:%s;display:flex;padding-left:4px">%s</span>' % (t['ink2'], icon('star', 16, filled=True))
    return chip(t, label, selected, lead, href)


def fav_chip_edit(t, label):
    btn = act(icon('x', 18), 'width:44px;height:44px;padding:0;border-radius:999px;display:flex;align-items:center;justify-content:center;'
              'color:%s;flex-shrink:0' % t['danger'], None, 'Tirar %s das favoritas' % label)
    return ('<span style="height:44px;max-width:100%%;padding:0 0 0 14px;border-radius:999px;border:1px solid %s;background:%s;color:%s;'
            'display:flex;align-items:center;gap:2px;font-size:14px;line-height:20px;font-weight:500;white-space:nowrap;flex-shrink:0;'
            'box-sizing:border-box"><span style="overflow:hidden;text-overflow:ellipsis">%s</span>%s</span>'
            % (t['outline_soft'], t['surface'], t['ink'], label, btn))


def fav_header(t, count_txt, action=''):
    return ('<div style="display:flex;align-items:center;justify-content:space-between;gap:8px;min-height:48px">'
            '<span style="display:flex;flex-direction:column"><span style="font-size:16px;line-height:22px;font-weight:600;color:%s">%s</span>'
            '<span style="font-size:12px;line-height:16px;color:%s">Mais usadas primeiro</span></span>%s</div>'
            % (t['ink'], count_txt, t['ink2'], action))


def star_toggle(t, star):
    """star: 'off' (empty field), 'idle' (typed, not a favourite) or 'on' (typed text is a favourite)."""
    if star == 'on':
        return act(icon('star', 24, filled=True), 'width:48px;height:48px;padding:0;border-radius:999px;display:flex;align-items:center;'
                   'justify-content:center;flex-shrink:0;color:%s' % t['accent_text'], None, 'Tirar das favoritas', pressed=True)
    if star == 'idle':
        return act(icon('star', 24), 'width:48px;height:48px;padding:0;border-radius:999px;display:flex;align-items:center;'
                   'justify-content:center;flex-shrink:0;color:%s' % t['ink2'], None, 'Salvar como favorita', pressed=False)
    return ('<button type="button" disabled aria-label="Salvar como favorita" style="border:0;margin:0;background:transparent;'
            'width:48px;height:48px;padding:0;border-radius:999px;display:flex;align-items:center;justify-content:center;flex-shrink:0;'
            'color:%s;font-family:inherit">%s</button>' % (t['outline_soft'], icon('star', 24)))


def desc_field(t, value='', state='idle', star='off'):
    pre = '<span style="color:%s;display:flex">%s</span>' % (t['ink2'], icon('search', 20))
    row = ('<div style="display:flex;align-items:center;gap:4px;margin-right:-8px"><div style="flex:1;min-width:0">%s</div>%s</div>'
           % (text_input(t, 'descricao', value, 'Escreva ou escolha uma favorita', state, '', pre), star_toggle(t, star)))
    return fsec(t, 'Descrição (opcional)', row, None, 'descricao')


FAVS3 = ['Almoço', 'Pizza de sexta', 'Cinema']
FAVS30 = ['Almoço', 'Pizza de sexta', 'Uber', 'Mercado', 'Cinema', 'Café da manhã', 'Delivery', 'Açaí', 'Ingresso do show',
          'Gasolina', 'Estacionamento', 'Bar de quinta', 'Padaria', 'Rodízio', 'Farmácia', 'Sorvete', 'Pipoca',
          'Presente da Bia', 'Passagem de ônibus', 'Lavanderia', 'Churrasco', 'Hambúrguer', 'Táxi do aeroporto', 'Livro',
          'Conta de luz', 'Internet', 'Uber da balada', 'Vaquinha do presente', 'Stand-up', 'Feira']


def summary_card(t, *, initials, name, kind, amount, top_href=None, amount_note='', desc=None, desc_href=None,
                 starred=False, method=None, date='Hoje', date_other='Outra data', repeat=None, repeat_href=None, quiet=False):
    _, _, amt_col = kind_colors(t, kind)
    k = KIND[kind]
    _, ic, _ = kind_colors(t, kind)
    top_inner = (
        '<span style="display:flex;align-items:center;gap:12px">%s'
        '<span style="flex:1;min-width:0;display:flex;flex-direction:column">'
        '<span style="font-size:16px;line-height:22px;font-weight:600;color:%s">%s</span>'
        '<span style="display:flex;align-items:center;gap:4px;font-size:13px;line-height:18px;color:%s"><span style="color:%s;display:flex">%s</span>%s</span></span>'
        '<span style="color:%s;display:flex">%s</span></span>'
        '<span style="display:flex;flex-direction:column;gap:2px">%s%s</span>'
    ) % (avatar(t, initials), t['ink'], name, t['ink2'], ic, icon(k['icon'], 16), k['label'], t['ink2'], icon('chev_right', 20),
         display_amount(t, amount, amt_col, t['size_summary']),
         ('<span style="font-size:13px;line-height:18px;color:%s">%s</span>' % (t['ink2'], amount_note)) if amount_note else '')
    top = act(top_inner, 'display:flex;flex-direction:column;gap:12px;padding:16px 16px 16px 20px;color:%s' % t['ink'], top_href,
              'Alterar pessoa, tipo ou valor')
    sep = '<div style="height:1px;background:%s;margin-left:20px"></div>' % t['line']
    rows = [top]
    if desc is not None:
        value_col = t['ink'] if desc else t['ink2']
        link = act('<span style="flex:1;min-width:0;display:flex;flex-direction:column">'
                   '<span style="font-size:13px;line-height:18px;color:%s">Descrição</span>'
                   '<span style="font-size:16px;line-height:22px;color:%s;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">%s</span></span>'
                   '<span style="color:%s;display:flex">%s</span>'
                   % (t['ink2'], value_col, desc or 'Sem descrição', t['ink2'], icon('chev_right', 20)),
                   'flex:1;min-width:0;display:flex;align-items:center;gap:8px;padding:12px 4px 12px 20px;color:%s' % t['ink'],
                   desc_href, 'Alterar descrição')
        if starred:
            star = icon_btn(t, 'star', 'Tirar das favoritas', None, t['accent_text'], 22, filled=True)
        else:
            star = icon_btn(t, 'star', 'Salvar como favorita', None, t['ink2'], 22)
        rows.append('<div style="display:flex;align-items:center;padding-right:8px">%s%s</div>' % (link, star))
    if method is not None:
        rows.append('<div style="display:flex;flex-direction:column;gap:8px;padding:12px 20px 14px">'
                    '<span style="font-size:13px;line-height:18px;color:%s">Como</span>%s</div>'
                    % (t['ink2'], segmented(t, ['Pix', 'Dinheiro'], method, 'Como foi pago')))
    rows.append('<div style="display:flex;flex-direction:column;gap:8px;padding:12px 20px 14px">'
                '<span style="font-size:13px;line-height:18px;color:%s">Quando</span>%s</div>' % (t['ink2'], date_chips(t, date, date_other)))
    if repeat is not None:
        on = repeat != 'Não repete'
        val_col = t['ink'] if on else t['ink2']
        lead = '<span style="color:%s;display:flex">%s</span>' % (t['accent_text'] if on else t['ink2'], icon('repeat', 20))
        rows.append(act(lead + '<span style="flex:1;min-width:0;display:flex;flex-direction:column">'
                        '<span style="font-size:13px;line-height:18px;color:%s">Repetir</span>'
                        '<span style="font-size:16px;line-height:22px;color:%s">%s</span></span>'
                        '<span style="color:%s;display:flex">%s</span>' % (t['ink2'], val_col, repeat, t['ink2'], icon('chev_right', 20)),
                        'display:flex;align-items:center;gap:12px;min-height:64px;padding:10px 16px 10px 20px;color:%s' % t['ink'],
                        None if quiet else repeat_href, 'Repetir: %s' % repeat))
    return ('<section aria-label="Resumo da anotação" style="background:%s;border:1px solid %s;border-radius:20px;overflow:hidden;'
            'display:flex;flex-direction:column">%s</section>' % (t['surface'], t['line'], sep.join(rows)))


def balance_preview(t, name, before, after, note=''):
    """before/after: (kind, amount or None). kind in pos/neg/zero."""
    def col(state):
        kind, amount = state
        word = {'pos': 'te deve', 'neg': 'você deve', 'zero': 'ninguém deve nada'}[kind]
        c = {'pos': t['pos'], 'neg': t['neg'], 'zero': t['ink']}[kind]
        big = ('R$ %s' % amount) if amount else 'Quites'
        return big, word, c
    b_big, b_word, b_col = col(before)
    a_big, a_word, a_col = col(after)
    return (
        '<section aria-label="Saldo depois de anotar" style="background:%(surface)s;border:1px solid %(line)s;border-radius:16px;'
        'padding:14px 16px;display:flex;flex-direction:column;gap:8px">'
        '<span style="font-size:13px;line-height:18px;font-weight:600;color:%(ink2)s">Saldo com %(name)s</span>'
        '<div style="display:flex;align-items:center;gap:12px">'
        '<span style="flex:1;display:flex;flex-direction:column"><span style="font-size:12px;line-height:16px;color:%(ink2)s">Agora</span>'
        '<span style="font-size:17px;line-height:24px;font-weight:600;color:%(bcol)s;white-space:nowrap">%(bbig)s</span>'
        '<span style="font-size:12px;line-height:16px;color:%(ink2)s">%(bword)s</span></span>'
        '<span style="color:%(ink2)s;display:flex">%(arrow)s</span>'
        '<span style="flex:1;display:flex;flex-direction:column"><span style="font-size:12px;line-height:16px;color:%(ink2)s">Depois</span>'
        '<span style="font-size:20px;line-height:26px;font-weight:700;color:%(acol)s;white-space:nowrap">%(abig)s</span>'
        '<span style="font-size:12px;line-height:16px;color:%(ink2)s">%(aword)s</span></span></div>%(note)s</section>'
    ) % dict(t, name=name, bcol=b_col, bbig=b_big, bword=b_word, acol=a_col, abig=a_big, aword=a_word, arrow=icon('arrow_right', 20),
             note=('<div style="display:flex;align-items:flex-start;gap:8px;padding-top:10px;border-top:1px solid %s;font-size:13px;'
                   'line-height:18px;color:%s"><span style="color:%s;display:flex;padding-top:1px">%s</span><span>%s</span></div>'
                   % (t['line'], t['ink2'], t['accent_text'], icon('repeat', 16), note)) if note else '')


def bottom_sheet(t, title, close_href, inner, sub=''):
    subtitle = ('<p style="margin:0;font-size:14px;line-height:20px;color:%s">%s</p>' % (t['ink2'], sub)) if sub else ''
    return (
        '<div role="dialog" aria-modal="true" aria-label="%s" style="position:absolute;left:0;right:0;bottom:0;background:%s;'
        'border-radius:28px 28px 0 0;padding:0 20px 40px;display:flex;flex-direction:column;gap:16px">%s'
        '<div style="display:flex;flex-direction:column;gap:2px"><div style="display:flex;align-items:center;justify-content:space-between;min-height:48px">'
        '<h1 style="margin:0;font-size:20px;line-height:28px;font-weight:600;color:%s">%s</h1>%s</div>%s</div>%s</div>'
    ) % (title, t['surface'], handle(t), t['ink'], title, icon_btn(t, 'x', 'Fechar', close_href), subtitle, inner)


def nickname_field(t, value, state, helper_left, count, lid='apelido'):
    if state == 'error':
        below = ('<div style="display:flex;align-items:flex-start;justify-content:space-between;gap:12px">%s'
                 '<span style="font-size:12px;line-height:18px;color:%s;flex-shrink:0">%s</span></div>'
                 % (error_line(t, helper_left), t['ink2'], count))
    else:
        below = ('<div style="display:flex;justify-content:space-between;gap:12px;font-size:12px;line-height:16px;color:%s">'
                 '<span>%s</span><span>%s</span></div>' % (t['ink2'], helper_left, count))
    return ('<div style="display:flex;flex-direction:column;gap:6px">%s%s%s</div>'
            % (label_el(t, 'Apelido', lid, state == 'error'), text_input(t, lid, value, 'Ex.: Ana, Tio Carlos', state), below))


def centered_state(t, circle_bg, circle_fg, ico, title, text, actions):
    return (
        '<main style="flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:20px;'
        'padding:0 32px 120px;text-align:center">'
        '<span style="width:96px;height:96px;border-radius:999px;background:%s;color:%s;display:flex;align-items:center;justify-content:center">%s</span>'
        '<div style="display:flex;flex-direction:column;gap:8px">'
        '<h1 style="margin:0;font-size:22px;line-height:28px;font-weight:600;color:%s;text-wrap:balance">%s</h1>'
        '<p style="margin:0;font-size:15px;line-height:22px;color:%s;text-wrap:pretty">%s</p></div>'
        '<div style="display:flex;flex-direction:column;align-items:center;gap:4px">%s</div></main>'
    ) % (circle_bg, circle_fg, icon(ico, 44, 1.75), t['ink'], title, t['ink2'], text, actions)


def radio_row(t, title, sub='', on=False, href=None):
    dot = ('<span aria-hidden="true" style="width:22px;height:22px;border-radius:999px;box-sizing:border-box;border:2px solid %s;'
           'display:flex;align-items:center;justify-content:center;flex-shrink:0">%s</span>'
           % (t['accent_text'] if on else t['outline'],
              ('<span style="width:10px;height:10px;border-radius:999px;background:%s"></span>' % t['accent_text']) if on else ''))
    inner = (dot + '<span style="flex:1;min-width:0;display:flex;flex-direction:column">'
             '<span style="font-size:16px;line-height:22px;font-weight:%d;color:%s">%s</span>%s</span>'
             % (600 if on else 500, t['ink'], title,
                ('<span style="font-size:13px;line-height:18px;color:%s">%s</span>' % (t['ink2'], sub)) if sub else ''))
    st = ('display:flex;align-items:center;gap:14px;width:100%%;min-height:60px;padding:10px 16px;background:%s;color:%s'
          % (t['accent_tint'] if on else 'transparent', t['ink']))
    return act(inner, st, href, attrs=' role="radio" aria-checked="%s"' % ('true' if on else 'false'))


def stepper(t, value_txt, aria):
    b = ('width:48px;height:48px;padding:0;border-radius:999px;border:1.5px solid %s;background:%s;color:%s;display:flex;'
         'align-items:center;justify-content:center;flex-shrink:0' % (t['outline'], t['surface'], t['ink']))
    return ('<div role="group" aria-label="%s" style="display:flex;align-items:center;gap:12px">%s'
            '<span aria-live="polite" style="min-width:96px;text-align:center;font-size:18px;line-height:24px;font-weight:600;color:%s;'
            'font-variant-numeric:tabular-nums">%s</span>%s</div>'
            % (aria, act(icon('minus', 22), b, None, 'Menos um mês'), t['ink'], value_txt, act(icon('plus', 22), b, None, 'Mais um mês')))


def info_box(t, ico, text, action=''):
    return ('<div role="note" style="display:flex;flex-direction:column;gap:4px;padding:14px 16px 8px;border-radius:16px;background:%s">'
            '<div style="display:flex;align-items:flex-start;gap:10px"><span style="color:%s;display:flex;padding-top:1px">%s</span>'
            '<span style="font-size:14px;line-height:20px;color:%s">%s</span></div>%s</div>'
            % (t['accent_tint'], t['accent_text'], icon(ico, 20), t['ink'], text,
               ('<div style="display:flex;margin-left:18px">%s</div>' % action) if action else ''))


# ---------------------------------------------------------------- page wrapper

def page(title, t, body, h=844, w=390, root_bg=None, fonts=None):
    return '''<!doctype html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<title>%(title)s</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link href="%(fonts)s" rel="stylesheet">
<style>
body{margin:0}
input::placeholder{color:%(ph)s;opacity:1}
</style>
</helmet>
<div style="position:relative;width:%(w)dpx;height:%(h)dpx;box-sizing:border-box;overflow:hidden;font-family:%(sans)s;background:%(bg)s;color:%(ink)s;display:flex;flex-direction:column;-webkit-font-smoothing:antialiased">
%(body)s
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":%(w)d,"height":%(h)d}}'>
class Component extends DCLogic {
renderVals() { return {}; }
}
</script>
</body>
</html>
''' % dict(title=title, fonts=fonts or FONTS, ph=t['placeholder'], h=h, w=w, sans=SANS, bg=root_bg or t['bg'], ink=t['ink'], body=body)


# ---------------------------------------------------------------- colour decision board

def variant_theme(base, over):
    th = dict(base)
    th.update(over)
    return th


def mini_hero(t, kind, sentence, amount):
    bg = t['pos_tint'] if kind == 'pos' else t['neg_tint']
    col = t['pos'] if kind == 'pos' else t['neg']
    return ('<div style="flex:1;min-width:0;padding:14px;border-radius:16px;background:%s;display:flex;flex-direction:column;gap:2px">'
            '<span style="font-size:13px;line-height:18px;font-weight:600;color:%s">%s</span>%s</div>'
            % (bg, t['ink'], sentence, display_amount(t, amount, col, 30, 18)))


def swatch(color, label_color, text):
    return ('<span style="display:flex;align-items:center;gap:6px"><span style="width:20px;height:20px;border-radius:999px;background:%s;'
            'flex-shrink:0"></span><span style="font-size:12px;line-height:16px;color:%s">%s</span></span>' % (color, label_color, text))


def variant_panel(t, mode):
    pos_txt = contrast(t['pos'], t['surface'])
    neg_txt = contrast(t['neg'], t['surface'])
    pos_big = contrast(t['pos'], t['pos_tint'])
    neg_big = contrast(t['neg'], t['neg_tint'])
    dp, dn = deutan(t['pos']), deutan(t['neg'])
    cvd = contrast(dp, dn)
    rows = [record_row(t, 'deve', 'Pizza de sexta', 'Me deve', '150,00'),
            record_row(t, 'deve', 'Cinema', 'Me deve', '45,00'),
            record_row(t, 'devo', 'Eu devo', 'Sem descrição', '20,00'),
            record_row(t, 'pagou', 'Me pagou', 'Pix', '50,00')]
    notes = (
        '<div style="margin:0 20px;display:flex;flex-direction:column;gap:8px;font-size:13px;line-height:18px;color:%(ink2)s">'
        '<span><strong style="color:%(ink)s">Texto pequeno</strong> sobre a superfície: verde %(pt)s · %(nlabel)s %(nt)s <span style="white-space:nowrap">(mínimo 4,5:1)</span></span>'
        '<span><strong style="color:%(ink)s">Número grande</strong> sobre o fundo tingido: %(pb)s e %(nb)s <span style="white-space:nowrap">(mínimo 3:1)</span></span>'
        '<span style="display:flex;flex-direction:column;gap:6px"><span><strong style="color:%(ink)s">Deuteranopia</strong> (tipo mais comum de daltonismo vermelho-verde): as duas cores viram</span>'
        '<span style="display:flex;align-items:center;gap:14px">%(s1)s%(s2)s</span>'
        '<span>diferença de claridade entre elas: %(cvd)s. Só a palavra e o sinal separam.</span></span></div>'
    ) % dict(t, pt=ratio_txt(pos_txt), nt=ratio_txt(neg_txt), pb=ratio_txt(pos_big), nb=ratio_txt(neg_big),
             nlabel=t['neg_label'], s1=swatch(dp, t['ink2'], 'verde'), s2=swatch(dn, t['ink2'], t['neg_label']), cvd=ratio_txt(cvd))
    return ('<div style="width:390px;flex-shrink:0;background:%s;border-radius:24px;padding:20px 0;display:flex;flex-direction:column;gap:16px;'
            'box-sizing:border-box;border:1px solid %s">'
            '<div style="margin:0 20px;display:flex;gap:10px">%s%s</div>%s%s</div>'
            % (t['bg'], t['line'], mini_hero(t, 'pos', 'Ana Paula te deve', '95,00'),
               mini_hero(t, 'neg', 'Você deve para Marcos', '80,00'), group(t, rows), notes))


def color_board():
    W, H = 1346, 1960
    L = LIGHT
    heads = []
    for v in VARIANTS:
        rec = ''
        if v['key'] == RECOMMENDED:
            rec = ('<span style="align-self:flex-start;padding:4px 12px;border-radius:999px;background:%s;color:%s;font-size:13px;'
                   'line-height:18px;font-weight:600">Escolhida e aplicada</span>' % (L['accent'], L['on_accent']))
        codes = '%s + %s' % (v['light']['pos'], v['light']['neg'])
        heads.append('<div style="width:390px;flex-shrink:0;display:flex;flex-direction:column;gap:6px">%s'
                     '<span style="font-size:20px;line-height:28px;font-weight:600;color:%s">%s</span>'
                     '<span style="font-size:13px;line-height:18px;color:%s;font-family:ui-monospace,Menlo,monospace">%s</span></div>'
                     % (rec, L['ink'], v['title'], L['ink2'], codes))

    def row(mode):
        panels = []
        for v in VARIANTS:
            base = LIGHT if mode == 'light' else DARK
            th = variant_theme(base, v[mode])
            th['neg_label'] = 'vermelho' if v['key'] == 'B' else ('terracota' if v['key'] == 'A' else 'laranja')
            panels.append(variant_panel(th, mode))
        return '<div style="display:flex;gap:40px">%s</div>' % ''.join(panels)

    label = lambda txt: ('<h2 style="margin:0;font-size:22px;line-height:28px;font-weight:600;color:%s">%s</h2>' % (L['ink'], txt))
    body = (
        '<div style="padding:48px;display:flex;flex-direction:column;gap:24px">'
        '<div style="display:flex;flex-direction:column;gap:8px;max-width:1000px">'
        '<h1 style="margin:0;font-size:34px;line-height:42px;font-weight:700;color:%(ink)s">Cores do dinheiro: decidido C, verde + laranja vivo</h1>'
        '<p style="margin:0;font-size:16px;line-height:24px;color:%(ink2)s">Cada coluna é um par de cores. Em cima, modo claro; embaixo, modo escuro. '
        'Os números são razões de contraste (1:1 é invisível, 21:1 é preto no branco). Texto pequeno precisa de pelo menos 4,5:1; '
        'número grande (24 px ou mais), de 3:1.</p></div>'
        '<div style="display:flex;gap:40px">%(heads)s</div>'
        '%(lab1)s%(light)s%(lab2)s%(dark)s'
        '<p style="margin:0;max-width:1180px;font-size:15px;line-height:22px;color:%(ink2)s">'
        '<strong style="color:#1D1B18">Por que A parece apagada:</strong> para texto pequeno passar de 4,5:1 sobre branco, a cor precisa ser escura. '
        'Na rodada 1 eu escureci além do necessário (6,6:1 e 6,0:1) e puxei para tons terrosos, combinando com a ideia de caderneta. '
        'B e C usam cores mais puras, paradas perto do mínimo seguro (5,0:1), e por isso parecem mais vivas. '
        'Nenhuma das três separa as cores para quem tem daltonismo (diferença de claridade de 1,0:1 a 1,3:1): quem faz esse trabalho '
        'é a palavra (te deve / você deve) e o sinal (+ / −). Eu tinha recomendado B. <strong style="color:#1D1B18">Decisão do Jan: C, verde + laranja vivo.</strong> '
        'O laranja fica só para dinheiro contra você. Erro e excluir continuam no vermelho #D32F2F (no escuro, #F87171), sempre com ícone: '
        'assim “você deve para Marcos” não é lido como erro.</p></div>'
    ) % dict(L, heads=''.join(heads), lab1=label('Modo claro'), light=row('light'), lab2=label('Modo escuro'), dark=row('dark'))
    return page('Comparação de cores', L, body, h=H, w=W, root_bg='#E9E6E0')


# ---------------------------------------------------------------- font decision board

def font_panel(base, opt):
    th = dict(base)
    th.update(display=opt['stack'], display_w=opt['w'], display_track=opt['track'], display_opsz=opt['opsz'], mark_w=opt['mark_w'],
              display_rs=opt['rs'], display_rs_w=opt['rs_w'],
              size_home=opt['size_home'], size_person=opt['size_person'], size_summary=opt['size_summary'], size_input=opt['size_input'])
    mark = ('<span style="font-family:%s;font-size:26px;line-height:32px;font-weight:%d;letter-spacing:-0.5px;color:%s">OweMe</span>'
            % (opt['stack'], opt['mark_w'], th['ink']))
    digits = '<span style="%s;color:%s">0123456789</span>' % (display_style(th, 30), th['ink'])
    return ('<div style="width:390px;flex-shrink:0;background:%s;border-radius:24px;padding:20px 0;display:flex;flex-direction:column;gap:16px;'
            'box-sizing:border-box;border:1px solid %s"><div style="margin:0 20px;display:flex;align-items:center;justify-content:space-between">'
            '%s<span style="font-size:12px;line-height:16px;color:%s">marca</span></div>%s%s'
            '<div style="margin:0 20px;display:flex;flex-direction:column;gap:2px">%s<span style="font-size:12px;line-height:16px;color:%s">'
            'algarismos</span></div></div>'
            % (th['bg'], th['line'], mark, th['ink2'], hero_home(th, '1.295,00', '2 pessoas', '80,00', '1 pessoa'), ana_hero(th),
               digits, th['ink2']))


def font_board():
    W, H = 1346, 2240
    L = LIGHT
    notes = {
        'A': 'A mesma fonte do resto do app, sem arquivo a mais. Aplicada com ajuste para o número liderar: peso 700, desenho de '
             'tamanho grande (opsz 32), letras 2,5% mais juntas, algarismos de largura fixa, 4 px a mais (52 no saldo, 48 no total) '
             'e “R$” na metade do tamanho, em peso 500.',
        'B': 'Geométrica, de formas redondas e abertas. Dá ao número uma voz própria sem estranhar. 1 arquivo de fonte a mais.',
        'C': 'Derivada de uma fonte de programação (Space Mono). Muita personalidade, cara de ferramenta técnica. 1 arquivo a mais.',
    }
    heads = []
    for o in FONT_OPTIONS:
        rec = ''
        if o['key'] == FONT_CHOSEN:
            rec = ('<span style="align-self:flex-start;padding:4px 12px;border-radius:999px;background:%s;color:%s;font-size:13px;'
                   'line-height:18px;font-weight:600">Escolhida e aplicada</span>' % (L['accent'], L['on_accent']))
        heads.append('<div style="width:390px;flex-shrink:0;display:flex;flex-direction:column;gap:6px">%s'
                     '<span style="font-size:20px;line-height:28px;font-weight:600;color:%s">%s · %s</span>'
                     '<span style="font-size:14px;line-height:20px;color:%s">%s</span></div>'
                     % (rec, L['ink'], o['key'], o['name'], L['ink2'], notes[o['key']]))

    def row(base):
        return '<div style="display:flex;gap:40px">%s</div>' % ''.join(font_panel(base, o) for o in FONT_OPTIONS)

    label = lambda txt: ('<h2 style="margin:0;font-size:22px;line-height:28px;font-weight:600;color:%s">%s</h2>' % (L['ink'], txt))

    def weight_row(base):
        cards = []
        for w in (500, 600, 700, 800):
            th = dict(base)
            th['display_w'] = w
            on = (w == LIGHT['display_w'])
            tag = ('<span style="padding:2px 10px;border-radius:999px;background:%s;color:%s;font-size:12px;line-height:16px;font-weight:600">'
                   'Aplicado</span>' % (th['accent'], th['on_accent'])) if on else ''
            border = ('2px solid %s' % th['accent_text']) if on else ('1px solid %s' % th['line'])
            cards.append(
                '<div style="flex:1;min-width:0;box-sizing:border-box;padding:16px 20px;border-radius:16px;background:%s;border:%s;'
                'display:flex;flex-direction:column;gap:6px"><div style="display:flex;align-items:center;justify-content:space-between;gap:8px;min-height:20px">'
                '<span style="font-size:14px;line-height:20px;font-weight:600;color:%s">Peso %d</span>%s</div>'
                '<span style="font-size:14px;line-height:20px;font-weight:600;color:%s">Te devem</span>%s</div>'
                % (th['surface'], border, th['ink2'], w, tag, th['ink2'], display_amount(th, '1.295,00', th['pos'], th['size_home'])))
        return ('<div style="padding:20px;border-radius:24px;background:%s;border:1px solid %s;display:flex;gap:16px">%s</div>'
                % (base['bg'], base['line'], ''.join(cards)))

    weights = (
        '<div style="display:flex;flex-direction:column;gap:8px;max-width:1180px">%s'
        '<p style="margin:0;font-size:15px;line-height:22px;color:%s">O mesmo total da Home, em Inter 48 px, mudando só o peso. '
        'Tamanho, espaçamento e “R$” iguais aos aplicados. Em cima, claro; embaixo, escuro.</p></div>%s%s'
        % (label('Peso do número na Inter: 500, 600, 700 e 800'), L['ink2'], weight_row(LIGHT), weight_row(DARK)))
    body = (
        '<div style="padding:48px;display:flex;flex-direction:column;gap:24px">'
        '<div style="display:flex;flex-direction:column;gap:8px;max-width:1000px">'
        '<h1 style="margin:0;font-size:34px;line-height:42px;font-weight:700;color:%(ink)s">Fonte dos números grandes: decidido Inter (A)</h1>'
        '<p style="margin:0;font-size:16px;line-height:24px;color:%(ink2)s">O Fraunces (com serifa) saiu. As três candidatas eram sem serifa, '
        'como o resto do app, e só mudavam os números grandes (saldo, total, valor digitado) e a marca. O Jan escolheu A: o app inteiro fica '
        'numa fonte só. A coluna A mostra a Inter como ficou nas telas; B e C ficam como foram comparadas. Em cima, modo claro; embaixo, modo escuro.</p></div>'
        '<div style="display:flex;gap:40px">%(heads)s</div>'
        '%(lab1)s%(light)s%(lab2)s%(dark)s'
        '<p style="margin:0;max-width:1180px;font-size:15px;line-height:22px;color:%(ink2)s">'
        '<strong style="color:#1D1B18">Decisão: A, Inter, peso 700.</strong> O 800 ficou pesado demais e o 600, leve demais; o Jan escolheu 700, '
        'um degrau acima dos títulos (600). O destaque vem do peso, do tamanho (52 px no saldo, 3,5 vezes a frase de 15 px acima dele), da cor e do desenho '
        'de tamanho grande da fonte (eixo opsz em 32). As letras ficaram 2,5%% mais juntas, e o “R$” ficou na metade do número, em peso 500, dois degraus '
        'abaixo dos dígitos. A marca “OweMe” fica em 700, o mesmo peso. A faixa abaixo mostra os 4 pesos lado a lado; trocar é uma constante.</p>'
        '%(weights)s</div>'
    ) % dict(L, heads=''.join(heads), lab1=label('Modo claro'), light=row(LIGHT), lab2=label('Modo escuro'), dark=row(DARK),
             weights=weights)
    return page('Comparação de fontes', L, body, h=H, w=W, root_bg='#E9E6E0', fonts=FONTS_ALL)


# ---------------------------------------------------------------- step-indicator decision board

STEP_OPTIONS = [
    ('named', 'A', 'Passos com nome', 'Os 3 passos pelo nome, com um círculo numerado; o feito vira ✓ e o atual fica azul. '
     'Diz o que vem depois, inclusive o Confira.'),
    ('ring', 'B', 'Anel de progresso', 'Um anel pequeno com “1/3” à direita, e o título vira o nome do passo. '
     'Compacto, mas não diz o que vem depois.'),
    ('line', 'C', 'Linha contínua', 'Uma linha fina e inteira, de ponta a ponta, sem pedaços, com “Valor · 1 de 3” à direita. '
     'É a barra, refinada.'),
]


def stepper_crop(t, style, step=1, total=3, h=300):
    head = step_header(t, 'Nova anotação', 'x' if step == 1 else 'back', None, '', step, total, style=style)
    if step == 1:
        body = ('<div style="padding:12px 20px 0;display:flex;flex-direction:column;gap:6px">'
                '<span style="font-size:14px;line-height:20px;font-weight:600;color:%s">Tipo</span>%s</div>'
                '<div style="padding:20px 20px 0;display:flex;flex-direction:column;gap:6px">'
                '<span style="font-size:14px;line-height:20px;font-weight:600;color:%s">Valor</span>'
                '<div style="padding-bottom:6px;border-bottom:2px solid %s">%s</div></div>'
                % (t['ink2'], type_tiles(t, 'deve', TILE_ORDER3, None, None), t['ink2'], t['accent_text'],
                   display_amount(t, '32,00', t['ink'], t['size_input'])))
    else:
        body = '<div style="padding:12px 20px 0">%s</div>' % context_line(t, 'AP', 'Ana Paula · Me deve · ' + strong(t['ink'], 'R$ 32,00'))
    return ('<div style="width:390px;height:%dpx;flex-shrink:0;box-sizing:border-box;overflow:hidden;border-radius:24px;background:%s;'
            'border:1px solid %s;display:flex;flex-direction:column;padding-top:16px">%s%s</div>' % (h, t['bg'], t['line'], head, body))


def steps_board():
    W, H = 1346, 1520
    L = LIGHT
    heads = []
    for style, key, name, note in STEP_OPTIONS:
        rec = ''
        if style == STEP_STYLE:
            rec = ('<span style="align-self:flex-start;padding:4px 12px;border-radius:999px;background:%s;color:%s;font-size:13px;'
                   'line-height:18px;font-weight:600">Recomendada e aplicada</span>' % (L['accent'], L['on_accent']))
        heads.append('<div style="width:390px;flex-shrink:0;display:flex;flex-direction:column;gap:6px">%s'
                     '<span style="font-size:20px;line-height:28px;font-weight:600;color:%s">%s · %s</span>'
                     '<span style="font-size:14px;line-height:20px;color:%s">%s</span></div>' % (rec, L['ink'], key, name, L['ink2'], note))
    label = lambda txt: ('<h2 style="margin:0;font-size:22px;line-height:28px;font-weight:600;color:%s">%s</h2>' % (L['ink'], txt))
    row = lambda th: '<div style="display:flex;gap:40px">%s</div>' % ''.join(stepper_crop(th, o[0]) for o in STEP_OPTIONS)
    strip = '<div style="display:flex;gap:40px">%s</div>' % ''.join(stepper_crop(L, 'named', i, 3, 150) for i in (1, 2, 3))
    body = (
        '<div style="padding:48px;display:flex;flex-direction:column;gap:24px">'
        '<div style="display:flex;flex-direction:column;gap:8px;max-width:1000px">'
        '<h1 style="margin:0;font-size:34px;line-height:42px;font-weight:700;color:%(ink)s">Indicador de passos: três propostas</h1>'
        '<p style="margin:0;font-size:16px;line-height:24px;color:%(ink2)s">Saíram a barra em pedaços (rodada 2) e o “Passo 1 de 3” com pontinhos '
        '(rodada 3). Cada proposta aparece no cabeçalho do passo 1, com o começo da tela embaixo. O fluxo tem só 3 passos: Valor, Descrição e Confira.</p></div>'
        '<div style="display:flex;gap:40px">%(heads)s</div>'
        '%(lab1)s%(light)s%(lab2)s%(dark)s%(lab3)s%(strip)s'
        '<p style="margin:0;max-width:1180px;font-size:15px;line-height:22px;color:%(ink2)s">'
        '<strong style="color:#1D1B18">Recomendo A, e ela já está aplicada.</strong> É a única que diz o nome dos passos: no Valor, já se vê que '
        'depois vêm Descrição e Confira. Com 3 passos, os nomes cabem numa linha (cerca de 300 dos 326 px livres no cabeçalho), e o cabeçalho continua '
        'com 64 px de altura. É o desenho de “stepper” que o Material já usa. B é bonito, mas um anel pequeno lembra o “carregando” e só diz “1/3”. '
        'C é a barra feita direito, inteira e fina, mas é da mesma família da barra da rodada 2.</p></div>'
    ) % dict(L, heads=''.join(heads), lab1=label('Modo claro'), light=row(LIGHT), lab2=label('Modo escuro'), dark=row(DARK),
             lab3=label('A nos 3 passos (modo claro)'), strip=strip)
    return page('Comparação de indicadores de passo', L, body, h=H, w=W, root_bg='#E9E6E0')


# ---------------------------------------------------------------- artboards

def build():
    L, D = LIGHT, DARK
    files = {}

    # Decisions
    files['CoresComparacao'] = color_board()
    files['FontesComparacao'] = font_board()
    files['PassosComparacao'] = steps_board()

    # Navigation
    files['Main'] = page('Home', L, home_body(L))
    files['Pessoa'] = page('Ana Paula', L, ana_page(L))
    files['PessoaNegativo'] = page('Marcos', L, person_body(
        L, 'Marcos', hero_person(L, 'neg', 'Você deve para Marcos', '80,00', 'idle'),
        month_block(L, month_header(L, 'Dezembro', '1 anotação', '−R$ 80,00'),
                    [record_row(L, 'devo', 'Uber do aeroporto', 'Hoje · Eu devo', '80,00')]),
        'Main.dc.html', None, 'AnotarValor.dc.html'))
    bia_empty = (
        '<div style="margin:0 20px;padding:32px 24px;border:1px dashed %s;border-radius:16px;display:flex;flex-direction:column;'
        'align-items:center;gap:12px;text-align:center">'
        '<span style="width:56px;height:56px;border-radius:999px;background:%s;color:%s;display:flex;align-items:center;justify-content:center">%s</span>'
        '<div style="display:flex;flex-direction:column;gap:4px">'
        '<span style="font-size:16px;line-height:22px;font-weight:600;color:%s">Nada anotado com Bia</span>'
        '<span style="font-size:14px;line-height:20px;color:%s">Quando comprar algo para Bia, toque em Anotar.</span></div></div>'
    ) % (L['outline_soft'], L['surface2'], L['ink2'], icon('notebook', 28, 1.75), L['ink'], L['ink2'])
    files['PessoaQuites'] = page('Bia', L, person_body(
        L, 'Bia', hero_person(L, 'zero', 'Você e Bia estão'), bia_empty, 'Main.dc.html', None, 'AnotarValor.dc.html'))

    # History by month and copy balance
    files['PessoaHistorico'] = page('Ana Paula: histórico de 3 meses', L, ana_page(L, months=('dez', 'nov', 'out')), h=1500)
    files['PessoaCopiado'] = page('Ana Paula: valor copiado', L, ana_page(
        L, copy='done', copy_href='Pessoa.dc.html', fab_bottom=114, extra=snackbar(L, 'Valor copiado', action=None)))

    # The 99% case, "Me deve" in three steps
    def value_page(t, *, x_href, next_href, type_hrefs, title='Nova anotação', **kw):
        return step_page(t, title, 1, 2 if kw.get('kind') in ('pagou', 'paguei') else 3, 'x', x_href,
                         step_value(t, type_hrefs=type_hrefs, **kw), page_footer(t, primary(t, 'Continuar', next_href)))

    files['AnotarValor'] = page('Nova anotação: valor', L, value_page(
        L, x_href='Main.dc.html', next_href='AnotarDescricao.dc.html', type_hrefs={'pagou': 'AnotarValorPagou.dc.html'}))

    def desc_page(t, title_suffix, favs, *, field_value='', field_state='idle', star='off', header=None, chips_html=None,
                  extra='', fav_link=None, hint='', sel=None, back='AnotarValor.dc.html', nxt='AnotarResumo.dc.html', edit_href=None):
        ctx = context_line(t, 'AP', 'Ana Paula · Me deve · ' + strong(t['ink'], 'R$ 32,00'))
        if chips_html is None:
            chips_html = chip_row([fav_chip(t, f, fav_link if f == 'Almoço' else None, f == sel) for f in favs], scroll=False)
        hdr = header if header is not None else fav_header(t, 'Favoritas · %d' % len(favs), text_btn(t, 'Editar', t['accent_text'], edit_href))
        content = (ctx + desc_field(t, field_value, field_state, star) +
                   '<div style="display:flex;flex-direction:column;gap:4px">%s%s</div>%s' % (hdr, chips_html, hint))
        body = step_page(t, 'Nova anotação', 2, 3, 'back', back, content, page_footer(t, primary(t, 'Continuar', nxt)))
        return page('Nova anotação: descrição' + title_suffix, t, body + extra)

    def hint3(t):
        return ('<p style="margin:0;font-size:13px;line-height:18px;color:%s">Para guardar uma descrição nova, escreva acima e toque na estrela.</p>'
                % t['ink2'])

    files['AnotarDescricao'] = desc_page(L, '', FAVS3, fav_link='AnotarResumo.dc.html', hint=hint3(L))

    files['AnotarResumo'] = page('Nova anotação: resumo', L, step_page(
        L, 'Nova anotação', 3, 3, 'back', 'AnotarDescricao.dc.html',
        summary_card(L, initials='AP', name='Ana Paula', kind='deve', amount='32,00', top_href='AnotarValor.dc.html',
                     desc='Almoço', desc_href='AnotarDescricao.dc.html', starred=True, repeat='Não repete') +
        balance_preview(L, 'Ana Paula', ('pos', '95,00'), ('pos', '127,00')),
        page_footer(L, primary(L, 'Anotar', 'HomeConfirmado.dc.html', 'check'))))

    people_after = [('TC', 'Tio Carlos', 'pos', '1.200,00'), ('AP', 'Ana Paula', 'pos', '127,00'),
                    ('M', 'Marcos', 'neg', '80,00'), ('B', 'Bia', 'zero', '0,00')]
    files['HomeConfirmado'] = page('Home depois de anotar', L, home_body(
        L, people_after, receive='1.327,00', highlight='Ana Paula', fab_bottom=114,
        extra=snackbar(L, 'Anotado: Almoço, R$ 32,00 para Ana Paula', 'Main.dc.html')))

    # Favourites from 0 to 30, and the star
    empty_favs = (
        '<div style="padding:28px 20px;border:1px dashed %s;border-radius:16px;display:flex;flex-direction:column;align-items:center;gap:10px;text-align:center">'
        '<span style="width:52px;height:52px;border-radius:999px;background:%s;color:%s;display:flex;align-items:center;justify-content:center">%s</span>'
        '<span style="font-size:16px;line-height:22px;font-weight:600;color:%s">Nenhuma favorita ainda</span>'
        '<span style="font-size:14px;line-height:20px;color:%s">Escreva a descrição acima e toque na estrela ao lado do campo. '
        'Da próxima vez ela aparece aqui, pronta para um toque.</span></div>'
    ) % (L['outline_soft'], L['surface2'], L['ink2'], icon('star', 26, 1.75), L['ink'], L['ink2'])
    files['AnotarDescricaoVazia'] = desc_page(L, ' (sem favoritas)', [], header='', chips_html=empty_favs)
    files['AnotarDescricaoMuitas'] = desc_page(L, ' (30 favoritas)', FAVS30, fav_link='AnotarResumo.dc.html',
                                               edit_href='AnotarDescricaoEditar.dc.html')
    found = ['Presente da Bia', 'Vaquinha do presente']
    files['AnotarDescricaoBusca'] = desc_page(
        L, ' (busca)', found, field_value='presente', star='idle',
        header=fav_header(L, '2 favoritas com “presente”'),
        chips_html=chip_row([fav_chip(L, f) for f in found], scroll=False))
    files['AnotarDescricaoEstrela'] = desc_page(
        L, ' (nova favorita)', ['Presente de Natal'], field_value='Presente de Natal', star='on', sel='Presente de Natal',
        header=fav_header(L, '1 favorita com “Presente de Natal”'),
        extra=snackbar(L, '“Presente de Natal” salva nas favoritas', None, bottom=126))
    edit_header = fav_header(L, 'Editando favoritas · 29', text_btn(L, 'Concluir', L['accent_text'], 'AnotarDescricaoMuitas.dc.html'))
    edit_chips = chip_row([fav_chip_edit(L, f) for f in FAVS30 if f != 'Gasolina'], scroll=False)
    edit_hint = ('<p style="margin:0;font-size:13px;line-height:18px;color:%s">Toque no ✕ para tirar dos favoritos. '
                 'As anotações antigas não mudam.</p>' % L['ink2'])
    files['AnotarDescricaoEditar'] = page('Editar favoritas', L, step_page(
        L, 'Nova anotação', 2, 3, 'back', 'AnotarDescricaoMuitas.dc.html',
        context_line(L, 'AP', 'Ana Paula · Me deve · ' + strong(L['ink'], 'R$ 32,00')) +
        '<div style="display:flex;flex-direction:column;gap:4px">%s%s</div>%s' % (edit_header, edit_hint, edit_chips)) +
        snackbar(L, '“Gasolina” saiu das favoritas', 'AnotarDescricaoMuitas.dc.html'))

    # Monthly payment and rare types
    tudo_hint = ('<span style="font-size:13px;line-height:18px;color:%s">Escolha quem te pagou: aparece o “Tudo”, que preenche o saldo inteiro.</span>'
                 % L['ink2'])
    files['AnotarPagouSemPessoa'] = page('Me pagou, vindo da Home', L, value_page(
        L, x_href='Main.dc.html', next_href=None, type_hrefs={'deve': 'AnotarValor.dc.html'},
        kind='pagou', amount='0,00', amount_after=tudo_hint, who=people_chips(L, None, hrefs={'Ana Paula': 'AnotarValorPagou.dc.html'})))
    files['AnotarValorPagou'] = page('Me pagou: valor', L, value_page(
        L, x_href='Pessoa.dc.html', next_href='AnotarResumoPagou.dc.html', type_hrefs={'deve': 'AnotarValor.dc.html'},
        kind='pagou', amount='0,00', side=chip(L, 'Tudo: R$ 95,00')))
    files['AnotarResumoPagou'] = page('Me pagou: resumo', L, step_page(
        L, 'Nova anotação', 2, 2, 'back', 'AnotarValorPagou.dc.html',
        summary_card(L, initials='AP', name='Ana Paula', kind='pagou', amount='95,00', top_href='AnotarValorPagou.dc.html',
                     amount_note='Saldo inteiro', method='Pix') +
        balance_preview(L, 'Ana Paula', ('pos', '95,00'), ('zero', None)),
        page_footer(L, primary(L, 'Anotar', 'Pessoa.dc.html', 'check'))))
    marcos_chips = people_chips(L, 'Marcos', [('M', 'Marcos'), ('AP', 'Ana Paula'), ('TC', 'Tio Carlos'), ('B', 'Bia')])
    files['AnotarValorPaguei'] = page('Eu paguei: valor', L, value_page(
        L, x_href='PessoaNegativo.dc.html', next_href='AnotarResumoPaguei.dc.html', type_hrefs={}, order=TILE_ORDER4,
        kind='paguei', amount='0,00', side=chip(L, 'Tudo: R$ 80,00'), who=marcos_chips))
    files['AnotarResumoPaguei'] = page('Eu paguei: resumo', L, step_page(
        L, 'Nova anotação', 2, 2, 'back', 'AnotarValorPaguei.dc.html',
        summary_card(L, initials='M', name='Marcos', kind='paguei', amount='80,00', top_href='AnotarValorPaguei.dc.html',
                     amount_note='Saldo inteiro', method='Pix') +
        balance_preview(L, 'Marcos', ('neg', '80,00'), ('zero', None)),
        page_footer(L, primary(L, 'Anotar', 'PessoaNegativo.dc.html', 'check'))))

    # Repeat every month
    def tio_review(repeat, quiet, note=''):
        return step_page(
            L, 'Nova anotação', 3, 3, 'back', None,
            summary_card(L, initials='TC', name='Tio Carlos', kind='deve', amount='289,90', desc='Geladeira', starred=False,
                         repeat=repeat, repeat_href='AnotarRepeticao.dc.html', quiet=quiet) +
            balance_preview(L, 'Tio Carlos', ('pos', '1.200,00'), ('pos', '1.489,90'), note),
            page_footer(L, primary(L, 'Anotar', None, 'check')))

    rep_inner = (
        group(L, [radio_row(L, 'Não repetir'),
                  radio_row(L, 'Todo mês, sem data para acabar', 'Ex.: streaming, mensalidade'),
                  radio_row(L, 'Todo mês, por um número de meses', 'Ex.: compra parcelada no seu cartão', on=True)], 52, 0) +
        '<div style="display:flex;flex-direction:column;align-items:center;gap:6px">%s'
        '<span style="font-size:13px;line-height:18px;color:%s">Última: 12 de setembro de 2027 · total R$ 2.899,00</span></div>'
        % (stepper(L, '10 meses', 'Quantos meses'), L['ink2']) +
        primary(L, 'Pronto', 'AnotarResumoRepete.dc.html'))
    files['AnotarRepeticao'] = page('Repetir todo mês', L, tio_review('Não repete', True) + scrim(L) + bottom_sheet(
        L, 'Repetir todo dia 12', None, rep_inner,
        'A cada mês, no dia 12, o app cria esta anotação de novo. Ela aparece quando você abrir o app.'))
    files['AnotarResumoRepete'] = page('Confira com repetição', L, tio_review(
        'Todo dia 12 · por 10 meses', False,
        'Depois, mais R$ 289,90 todo dia 12, até 12 de setembro de 2027 (10 de 10).'))

    def rule_row(t, kind, title, line1, line2, amount, href=None, ended=False):
        _, _, amt = kind_colors(t, kind)
        if ended:
            amt = t['ink2']
        inner = (kind_badge(t, kind) +
                 '<span style="flex:1;min-width:0;display:flex;flex-direction:column">'
                 '<span style="display:flex;align-items:baseline;justify-content:space-between;gap:8px">'
                 '<span style="font-size:16px;line-height:22px;font-weight:600;color:%s;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">%s</span>'
                 '<span style="font-size:16px;line-height:22px;font-weight:600;color:%s;font-variant-numeric:tabular-nums;white-space:nowrap">+R$ %s</span></span>'
                 '<span style="font-size:13px;line-height:18px;color:%s">%s</span>'
                 '<span style="font-size:13px;line-height:18px;color:%s">%s</span></span>'
                 '<span style="color:%s;display:flex">%s</span>'
                 % (t['ink'], title, amt, amount, t['ink2'], line1, t['ink2'], line2, t['ink2'], icon('chev_right', 20)))
        return act(inner, 'display:flex;align-items:center;gap:12px;width:100%%;min-height:84px;padding:12px 8px 12px 16px;color:%s' % t['ink'], href)

    def sub_label(t, text):
        return '<h2 style="margin:0;font-size:15px;line-height:20px;font-weight:600;color:%s">%s</h2>' % (t['ink2'], text)

    reps = (
        '<div style="display:flex;flex-direction:column;gap:8px">%s%s</div>' % (
            sub_label(L, 'Ativa · 1'),
            group(L, [rule_row(L, 'deve', 'Streaming', 'Todo dia 10 · sem data para acabar', 'Próxima: 10 de janeiro · 3 anotadas',
                               '15,00', 'EditarRepeticao.dc.html')], 68, 0)) +
        '<div style="display:flex;flex-direction:column;gap:8px">%s%s</div>' % (
            sub_label(L, 'Encerrada · 1'),
            group(L, [rule_row(L, 'deve', 'Ingresso do show', 'Todo dia 15 · 2 de 2', 'Terminou em 15 de novembro', '90,00', ended=True)], 68, 0)) +
        '<p style="margin:0;font-size:14px;line-height:20px;color:%s">Para criar uma repetição, anote normalmente e, no Confira, toque em Repetir.</p>'
        % L['ink2'])
    files['PessoaRepeticoes'] = page('Repetições de Ana Paula', L, step_page(
        L, 'Repetições', None, None, 'back', 'Pessoa.dc.html', reps, sub='Ana Paula'))

    dia_prefix = '<span style="font-size:16px;color:%s;white-space:nowrap">Todo dia</span>' % L['ink2']
    rep_form = (
        fsec(L, 'Valor', amount_input(L, '18,00', 'rep-valor', 'idle'), None, 'rep-valor',
             '<span style="font-size:13px;line-height:18px;color:%s">Antes: R$ 15,00</span>' % L['ink2']) +
        fsec(L, 'Descrição', text_input(L, 'rep-desc', 'Streaming'), None, 'rep-desc') +
        '<div style="display:flex;gap:12px"><div style="width:150px;flex-shrink:0">%s</div><div style="flex:1;min-width:0">%s</div></div>' % (
            fsec(L, 'Dia do mês', text_input(L, 'rep-dia', '10', '', 'idle', '', dia_prefix), None, 'rep-dia'),
            fsec(L, 'Até quando', segmented(L, ['Sem fim', 'Por meses'], 'Sem fim', 'Até quando'))) +
        info_box(L, 'repeat', 'Vale a partir da próxima, em 10 de janeiro. As 3 já anotadas (outubro a dezembro) continuam com R$ 15,00.'))
    files['EditarRepeticao'] = page('Editar repetição', L, step_page(
        L, 'Editar repetição', None, None, 'back', 'PessoaRepeticoes.dc.html', rep_form,
        page_footer(L, '<div style="display:flex;align-items:center;gap:8px">%s%s</div>' % (
            text_btn(L, 'Encerrar', L['danger'], 'PessoaRepeticoes.dc.html', 'x'),
            primary(L, 'Salvar', 'PessoaRepeticoes.dc.html', grow='flex'))),
        sub='Ana Paula · Me deve'))

    def edit_footer(href_del, href_save):
        return page_footer(L, '<div style="display:flex;align-items:center;gap:8px">%s%s</div>' % (
            text_btn(L, 'Excluir', L['danger'], href_del, 'trash'), primary(L, 'Salvar alterações', href_save, grow='flex')))

    files['EditarOcorrencia'] = page('Editar uma anotação repetida', L, step_page(
        L, 'Editar anotação', None, None, 'back', 'Pessoa.dc.html',
        info_box(L, 'repeat', 'Esta anotação veio da repetição <strong style="font-weight:600">Streaming</strong> (todo dia 10). '
                 'Mudar aqui vale só para ela.', text_btn(L, 'Editar a repetição', L['accent_text'], 'EditarRepeticao.dc.html')) +
        summary_card(L, initials='AP', name='Ana Paula', kind='deve', amount='15,00', desc='Streaming', starred=False,
                     date='Outra', date_other='Qui, 10 de dez.'),
        edit_footer(None, 'Pessoa.dc.html'), sub='Ana Paula'))

    # Correct and manage
    files['EditarRegistro'] = page('Editar anotação', L, step_page(
        L, 'Editar anotação', None, None, 'back', 'Pessoa.dc.html',
        summary_card(L, initials='AP', name='Ana Paula', kind='deve', amount='54,00', amount_note='Antes: R$ 45,00',
                     desc='Cinema', starred=True) +
        balance_preview(L, 'Ana Paula', ('pos', '95,00'), ('pos', '104,00')),
        edit_footer('RegistroExcluido.dc.html', 'Pessoa.dc.html'), sub='Ana Paula'))

    files['RegistroExcluido'] = page('Anotação excluída', L, ana_page(
        L, amount='50,00', with_cinema=False, fab_bottom=114,
        extra=snackbar(L, 'Anotação excluída: Cinema, R$ 45,00', 'Pessoa.dc.html')))

    quiet_home = home_body(L, links={}, fab_href=None, add_href=None)
    inner = nickname_field(L, 'Júlia', 'focus', 'Como você chama essa pessoa no dia a dia', '5/50') + primary(L, 'Adicionar', 'Main.dc.html')
    files['NovaPessoa'] = page('Nova pessoa', L, quiet_home + scrim(L) + bottom_sheet(L, 'Nova pessoa', 'Main.dc.html', inner))

    quiet_ana = ana_page(L, back=None, edit=None, fab_href=None, copy_href=None, reps_href=None,
                         cinema_href=None, stream_href=None)
    inner = (nickname_field(L, 'Ana Paula', 'focus', '', '9/50') + primary(L, 'Salvar', 'Pessoa.dc.html') +
             '<div style="height:1px;background:%s"></div>' % L['line'] +
             '<div style="display:flex;flex-direction:column;align-items:flex-start">%s'
             '<span style="padding:0 12px;font-size:13px;line-height:18px;color:%s">Apaga também as 16 anotações, as repetições e o saldo.</span></div>'
             % (text_btn(L, 'Excluir Ana Paula', L['danger'], 'ExcluirPessoa.dc.html', 'trash'), L['ink2']))
    files['EditarPessoa'] = page('Editar pessoa', L, quiet_ana + scrim(L) + bottom_sheet(L, 'Editar pessoa', 'Pessoa.dc.html', inner))

    dialog = (
        '<div role="alertdialog" aria-modal="true" aria-labelledby="dlg-titulo" style="position:absolute;left:24px;right:24px;top:236px;'
        'background:%(surface)s;border-radius:28px;padding:24px;display:flex;flex-direction:column;gap:16px">'
        '<span style="align-self:center;width:48px;height:48px;border-radius:999px;background:%(danger_tint)s;color:%(danger)s;display:flex;align-items:center;justify-content:center">%(trash)s</span>'
        '<div style="display:flex;flex-direction:column;gap:8px;text-align:center">'
        '<h1 id="dlg-titulo" style="margin:0;font-size:22px;line-height:28px;font-weight:600;color:%(ink)s">Excluir Ana Paula?</h1>'
        '<p style="margin:0;font-size:14px;line-height:20px;color:%(ink2)s;text-wrap:pretty">Também serão apagadas as 16 anotações, as 2 repetições '
        'e o saldo de R$ 95,00 a receber. Não dá para desfazer.</p></div>'
        '<div style="display:flex;justify-content:flex-end;align-items:center;gap:8px">%(cancel)s%(ok)s</div></div>'
    ) % dict(L, trash=icon('trash', 24), cancel=text_btn(L, 'Cancelar', L['accent_text'], 'EditarPessoa.dc.html'),
             ok=primary(L, 'Excluir', None, None, 'auto', danger=True))
    files['ExcluirPessoa'] = page('Excluir pessoa', L, quiet_ana + scrim(L) + dialog)

    # States
    files['HomeVazia'] = page('Home vazia', L, TOP + app_bar_home(L) + centered_state(
        L, L['surface2'], L['ink2'], 'notebook', 'Sua caderneta está em branco',
        'Anote o que você comprou para alguém. Se a pessoa ainda não está aqui, ela é criada na mesma tela.',
        primary(L, 'Fazer a primeira anotação', 'PrimeiraAnotacao.dc.html', 'pen', 'auto') +
        text_btn(L, 'Só adicionar uma pessoa', L['accent_text'], 'NovaPessoa.dc.html')))

    who_new = text_input(L, 'nome', 'Ana Paula', 'Nome da pessoa', 'idle')
    who_hint = ('<span style="display:flex;align-items:center;gap:6px;font-size:13px;line-height:18px;color:%s">'
                '<span style="color:%s;display:flex">%s</span><span>Pessoa nova: entra na sua lista quando você anotar.</span></span>'
                % (L['ink2'], L['accent_text'], icon('user_plus', 16)))
    files['PrimeiraAnotacao'] = page('Primeira anotação', L, value_page(
        L, title='Primeira anotação', x_href='HomeVazia.dc.html', next_href=None, type_hrefs={},
        amount='150,00', amount_state='idle', who=who_new, who_after=who_hint))

    err_chips = people_chips(L, None, [('AP', 'Ana Paula'), ('TC', 'Tio Carlos'), ('M', 'Marcos'), ('B', 'Bia')])
    files['AnotarErro'] = page('Anotar com erro', L, value_page(
        L, x_href='Main.dc.html', next_href=None, type_hrefs={},
        amount='0,00', amount_state='error', amount_error='Digite um valor maior que zero.', who=err_chips, who_error='Escolha uma pessoa.'))

    inner = (nickname_field(L, 'ana paula', 'error', 'Você já tem uma pessoa chamada Ana Paula.', '9/50') +
             '<div style="display:flex;flex-direction:column;gap:8px">%s%s</div>' % (
                 primary(L, 'Abrir Ana Paula', 'Pessoa.dc.html'), text_btn(L, 'Usar outro apelido', L['accent_text'])))
    files['NovaPessoaErro'] = page('Apelido repetido', L, quiet_home + scrim(L) + bottom_sheet(L, 'Nova pessoa', 'Main.dc.html', inner))

    files['HomeErro'] = page('Erro ao carregar', L, TOP + app_bar_home(L) + centered_state(
        L, L['danger_tint'], L['danger'], 'alert', 'Não deu para abrir sua caderneta',
        'Seus dados continuam salvos neste aparelho. Tente de novo; se não resolver, feche e abra o app.',
        primary(L, 'Tentar de novo', 'Main.dc.html', 'refresh', 'auto')))

    # Dark
    files['HomeEscuro'] = page('Home, modo escuro', D, home_body(
        D, links={'Ana Paula': 'PessoaEscuro.dc.html'}, fab_href='AnotarValorEscuro.dc.html', add_href=None))
    files['PessoaEscuro'] = page('Ana Paula, modo escuro', D, ana_page(
        D, back='HomeEscuro.dc.html', edit=None, fab_href='AnotarValorEscuro.dc.html', copy_href=None, reps_href=None,
        cinema_href=None, stream_href=None))
    files['AnotarValorEscuro'] = page('Nova anotação: valor, modo escuro', D, value_page(
        D, x_href='HomeEscuro.dc.html', next_href='AnotarDescricaoEscuro.dc.html', type_hrefs={}))
    files['AnotarDescricaoEscuro'] = desc_page(D, ', modo escuro', FAVS3, hint=hint3(D), back='AnotarValorEscuro.dc.html', nxt=None)

    return files


# ---------------------------------------------------------------- canvas layout

ROWS = [
    ('rowCores', 'Decisão de cor', [('CoresComparacao', 'Cor: decidido verde + laranja vivo (C)', 1346, 1960, False)]),
    ('rowFontes', 'Decisão de fonte', [('FontesComparacao', 'Fonte: decidido Inter (A), peso 700', 1346, 2240, False)]),
    ('rowPassos', 'Decisão do indicador de passos', [('PassosComparacao', 'Indicador de passos: 3 propostas (aplicada: A)', 1346, 1520, False)]),
    ('rowNav', 'Navegação principal', [
        ('Main', 'Home', 390, 844, True), ('Pessoa', 'Pessoa · te deve', 390, 844, True),
        ('PessoaNegativo', 'Pessoa · você deve', 390, 844, True), ('PessoaQuites', 'Pessoa · quites, sem anotações', 390, 844, True)]),
    ('rowHist', 'Histórico por mês e copiar saldo', [
        ('PessoaHistorico', 'Pessoa · 3 meses de histórico (tela rolada)', 390, 1500, True),
        ('PessoaCopiado', 'Pessoa · valor copiado', 390, 844, True)]),
    ('rowDeve', 'Anotar "Me deve" (o caso de 99%)', [
        ('AnotarValor', '1 · Tipo, valor e pessoa', 390, 844, True), ('AnotarDescricao', '2 · Descrição (3 favoritas)', 390, 844, True),
        ('AnotarResumo', '3 · Confira', 390, 844, True), ('HomeConfirmado', 'Home depois de anotar', 390, 844, True)]),
    ('rowFav', 'Favoritas: de 0 a 30, e a estrela', [
        ('AnotarDescricaoVazia', 'Sem favoritas (primeiro uso)', 390, 844, True), ('AnotarDescricaoMuitas', '30 favoritas', 390, 844, True),
        ('AnotarDescricaoBusca', 'Escrever filtra', 390, 844, True), ('AnotarDescricaoEstrela', 'Estrela: nova favorita', 390, 844, True),
        ('AnotarDescricaoEditar', 'Editar favoritas', 390, 844, True)]),
    ('rowPag', 'Pagamento do mês e tipos raros', [
        ('AnotarPagouSemPessoa', 'Me pagou vindo da Home · sem pessoa, sem “Tudo”', 390, 844, True),
        ('AnotarValorPagou', 'Me pagou · valor vazio, com “Tudo”', 390, 844, True), ('AnotarResumoPagou', 'Me pagou · confira', 390, 844, True),
        ('AnotarValorPaguei', 'Eu paguei · valor (4 tipos, se aprovado)', 390, 844, True),
        ('AnotarResumoPaguei', 'Eu paguei · confira', 390, 844, True)]),
    ('rowRepete', 'Repetir todo mês', [
        ('AnotarRepeticao', 'Configurar a repetição', 390, 844, True), ('AnotarResumoRepete', 'Confira com repetição', 390, 844, True),
        ('PessoaRepeticoes', 'Repetições da pessoa', 390, 844, True), ('EditarRepeticao', 'Editar a repetição (vale para as próximas)', 390, 844, True),
        ('EditarOcorrencia', 'Editar uma anotação repetida (só ela)', 390, 844, True)]),
    ('rowCorrigir', 'Corrigir e gerenciar', [
        ('EditarRegistro', 'Editar anotação', 390, 844, True), ('RegistroExcluido', 'Anotação excluída · desfazer', 390, 844, True),
        ('NovaPessoa', 'Nova pessoa', 390, 844, True), ('EditarPessoa', 'Editar pessoa', 390, 844, True),
        ('ExcluirPessoa', 'Excluir pessoa · confirmação', 390, 844, True)]),
    ('rowEstados', 'Estados', [
        ('HomeVazia', 'Home vazia', 390, 844, True), ('PrimeiraAnotacao', 'Primeira anotação · pessoa nova', 390, 844, True),
        ('AnotarErro', 'Anotar · erro de validação', 390, 844, True), ('NovaPessoaErro', 'Nova pessoa · apelido repetido', 390, 844, True),
        ('HomeErro', 'Home · erro ao carregar', 390, 844, True)]),
    ('rowEscuro', 'Modo escuro', [
        ('HomeEscuro', 'Home · modo escuro', 390, 844, True), ('PessoaEscuro', 'Pessoa · modo escuro', 390, 844, True),
        ('AnotarValorEscuro', '1 · Tipo, valor e pessoa · escuro', 390, 844, True),
        ('AnotarDescricaoEscuro', '2 · Descrição · escuro', 390, 844, True)]),
]

STICKIES = {
    'rowDeve': ('blue', 'Tipo, valor e pessoa na mesma tela. “Me deve” já vem marcado e fica à esquerda, onde a leitura começa; “Me pagou”, '
                'o tipo mais tocado, fica à direita, sob o polegar. O rótulo da pessoa acompanha o tipo (“Quem te deve?”). As telas estão com o teclado fechado. Com ele aberto (cerca de 300 px), o botão Continuar sobe e fica logo acima do teclado, '
                'que é o que o OweMeBottomActionArea já faz.'),
    'rowHist': ('green', 'Os meses viram separadores, com o total anotado no mês. '
                'Meses antigos ficam recolhidos numa linha. O ícone ao lado do saldo copia “R$ 95,00”, pronto para colar no WhatsApp.'),
    'rowRepete': ('orange', 'Repetir existe só para Me deve e Eu devo. Cada mês vira uma anotação de verdade, criada quando o app abre (sem servidor, '
                  'sem notificação). Editar uma anotação muda só ela; editar a repetição muda só as próximas. Dia 31 cai no último dia dos meses curtos.'),
}


def canvas_json(at='2026-11-22T18:00:00Z'):
    boards, order, notes = {}, [], {}
    y = 0
    for key, title, items in ROWS:
        x = 0
        hmax = 0
        width = 0
        for name, btitle, w, h, inter in items:
            entry = {'x': x, 'y': y, 'w': w, 'h': h, 'title': btitle}
            if inter:
                entry['is_interactive'] = True
            boards[name + '.dc.html'] = entry
            order.append(name + '.dc.html')
            width = x + w
            x += w + 80
            hmax = max(hmax, h)
        notes[key] = {'x': 0, 'y': y - 260, 'text': title, 'kind': 'title1', 'maxW': max(width, 860)}
        if key in STICKIES:
            fill, text = STICKIES[key]
            notes[key + 'Nota'] = {'x': width + 80, 'y': y, 'w': 340, 'fill': fill, 'text': text}
        y += hmax + 380
    order.remove('Main.dc.html')
    order.insert(0, 'Main.dc.html')
    return {'v': 3, 'createdOnFiles': {'v': 1, 'at': at}, 'title': 'OweMe Redesign', 'launch': {'view': 'canvas'},
            'pages': [], 'boards': boards, 'order': order, 'notes': notes, 'designSystems': []}


def main():
    os.makedirs(OUT, exist_ok=True)
    cj = canvas_json()
    with open(os.path.join(OUT, 'canvas.json'), 'w', encoding='utf-8') as f:
        json.dump(cj, f, ensure_ascii=False, indent=2)
    files = build()
    assert set(n + '.dc.html' for n in files) == set(cj['boards']), 'canvas.json and artboards differ'
    for name, html in files.items():
        with open(os.path.join(OUT, name + '.dc.html'), 'w', encoding='utf-8') as f:
            f.write(html)
    removed = []
    for fn in os.listdir(OUT):
        if fn.endswith('.dc.html') and fn not in cj['boards']:
            os.remove(os.path.join(OUT, fn))
            removed.append(fn)
    print('wrote canvas.json +', len(files), 'artboards; removed:', ', '.join(sorted(removed)) or 'none')


if __name__ == '__main__':
    main()

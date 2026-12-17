#!/usr/bin/env python3
"""Cross-module checker for grief-wars (what luau-compile cannot see)."""
import re, os, sys, collections
ROOT = sys.argv[1] if len(sys.argv) > 1 else '/home/user/Antrophic-claude-code/grief-wars'
SRC = os.path.join(ROOT, 'src')
files = {}
for d, _, fs in os.walk(SRC):
    for f in fs:
        if f.endswith('.luau'):
            p = os.path.join(d, f)
            files[os.path.relpath(p, SRC)] = open(p).read()

def strip_comments(s):
    s = re.sub(r'--\[\[.*?\]\]', lambda m: '\n' * m.group(0).count('\n'), s, flags=re.S)
    out = []
    for line in s.split('\n'):
        # naive: cut at -- not inside a string
        i = 0; q = None; cut = len(line)
        while i < len(line):
            c = line[i]
            if q:
                if c == '\\': i += 1
                elif c == q: q = None
            elif c in '"\'': q = c
            elif c == '-' and line[i:i+2] == '--': cut = i; break
            i += 1
        out.append(line[:cut])
    return '\n'.join(out)

code = {k: strip_comments(v) for k, v in files.items()}
side = lambda rel: rel.split('/')[0]
modname = lambda rel: os.path.basename(rel).replace('.client.luau', '').replace('.server.luau', '').replace('.luau', '')
is_script = lambda rel: rel.endswith('.client.luau') or rel.endswith('.server.luau')
bymod = {(side(r), modname(r)): r for r in files}
problems = collections.defaultdict(list)
def bad(cat, msg): problems[cat].append(msg)
def lineno(text, pos): return text.count('\n', 0, pos) + 1

# ---------- 1. requires ----------
deps = collections.defaultdict(set)
reqvars = collections.defaultdict(dict)  # rel -> var -> target rel
for rel, text in code.items():
    for m in re.finditer(r'(?:local\s+(\w+)\s*=\s*)?require\(([^()]*(?:\([^()]*\)[^()]*)*)\)', text):
        var, expr = m.group(1), m.group(2).strip()
        ln = lineno(text, m.start())
        tgt = None
        mm = re.fullmatch(r'script\.Parent\.(\w+)', expr)
        if mm: tgt = (side(rel), mm.group(1))
        mm = mm or re.fullmatch(r'ReplicatedStorage\.Shared\.(\w+)', expr)
        if tgt is None and mm: tgt = ('shared', mm.group(1))
        if tgt is None:
            mm = re.search(r'WaitForChild\("Shared"\):WaitForChild\("(\w+)"\)', expr)
            if mm: tgt = ('shared', mm.group(1))
        if tgt is None:
            continue  # dynamic (pcall require of a found module): handled by string scan below
        if tgt not in bymod:
            bad('require', f'{rel}:{ln} require {expr}: no such module'); continue
        t = bymod[tgt]
        if is_script(t): bad('require', f'{rel}:{ln} require {expr}: target is a Script, not a ModuleScript')
        if side(rel) == 'shared' and tgt[0] != 'shared': bad('require', f'{rel}:{ln} shared module requires {tgt}')
        if side(rel) != tgt[0] and tgt[0] != 'shared': bad('require', f'{rel}:{ln} crosses client/server')
        deps[rel].add(t)
        # only top-level (load-time) requires count for cycles: indentation 0
        if var and m.group(0).endswith(')') and text[m.end():m.end()+1] in ('\n', '', ' '):
            reqvars[rel][var] = t
# dynamic loads by name: load("X"), Kit.shared("X"), WaitForChild("X") near require
for rel, text in code.items():
    for m in re.finditer(r'(?:\bload|\.shared|loadShared|sharedModule)\("(\w+)"\)', text):
        if ('shared', m.group(1)) not in bymod:
            bad('require', f'{rel}:{lineno(text, m.start())} dynamic shared load "{m.group(1)}": no such module')
    for m in re.finditer(r'(?:script\.Parent|folder|scriptFolder)\s*:\s*(?:FindFirstChild|WaitForChild)\("(\w+)"', text):
        n = m.group(1)
        if (side(rel), n) not in bymod:
            (n != 'Request') and bad('require', f'{rel}:{lineno(text, m.start())} looks up sibling "{n}": no such file')
        elif is_script(bymod[(side(rel), n)]):
            bad('require', f'{rel}:{lineno(text, m.start())} looks up sibling "{n}" which is a Script')

# cycles
def find_cycles():
    seen, stack, out = {}, [], []
    def dfs(n):
        seen[n] = 1; stack.append(n)
        for d in sorted(deps[n]):
            if seen.get(d) == 1:
                out.append(stack[stack.index(d):] + [d])
            elif d not in seen: dfs(d)
        stack.pop(); seen[n] = 2
    for n in sorted(files):
        if n not in seen: dfs(n)
    return out
for c in find_cycles(): bad('cycle', ' -> '.join(c))

# ---------- 2. exports ----------
def table_keys(text, start):
    """keys at depth 1 of the table literal starting at text[start] == '{'"""
    keys, depth, i, n = set(), 0, start, len(text)
    q = None
    while i < n:
        c = text[i]
        if q:
            if c == '\\': i += 1
            elif c == q: q = None
        elif c in '"\'': q = c
        elif c in '{(': depth += 1
        elif c in '})':
            depth -= 1
            if depth == 0: break
        elif depth == 1:
            m = re.compile(r'(\w+)\s*=(?!=)').match(text, i)
            if m and (text[i-1] in ' \t\n,{;'):
                keys.add(m.group(1)); i = m.end(); continue
            m = re.compile(r'\["(\w+)"\]\s*=').match(text, i)
            if m: keys.add(m.group(1)); i = m.end(); continue
        i += 1
    return keys, i

exports = {}; subtables = {}
for rel, text in code.items():
    if is_script(rel): continue
    m = None
    for m in re.finditer(r'^return\s+(.+)$', text, flags=re.M): pass
    if not m: bad('export', f'{rel}: no top-level return'); continue
    ret = m.group(1).strip()
    keys = set(); subs = {}
    def collect(var, into, subs_into):
        for mm in re.finditer(r'\bfunction\s+' + re.escape(var) + r'[.:](\w+)', text): into.add(mm.group(1))
        for mm in re.finditer(r'(?<![\w.])' + re.escape(var) + r'\.(\w+)\s*(?::[^=\n]*)?=(?!=)', text): into.add(mm.group(1))
        for mm in re.finditer(r'^\s*((?:' + re.escape(var) + r'\.\w+\s*,\s*)+' + re.escape(var) + r'\.\w+)\s*=(?!=)', text, flags=re.M):
            for nm in re.findall(r'\.(\w+)', mm.group(1)): into.add(nm)
        for mm in re.finditer(r'(?<![\w.])' + re.escape(var) + r'\.(\w+)\s*=\s*\{', text):
            k, _ = table_keys(text, mm.end() - 1); subs_into[mm.group(1)] = k
        mm = re.search(r'^local\s+' + re.escape(var) + r'\b[^=\n]*=\s*\{', text, flags=re.M)
        if mm:
            k, _ = table_keys(text, mm.end() - 1); into.update(k)
            # nested literal subtables
            body_start = mm.end()
            for kk in k:
                m2 = re.search(r'\b' + kk + r'\s*=\s*\{', text[body_start:])
                if m2:
                    k2, _ = table_keys(text, body_start + m2.end() - 1); subs_into.setdefault(kk, k2)
    if ret.startswith('{'):
        k, _ = table_keys(text, m.start(1)); keys |= k
        for kk in k:
            mm = re.search(r'\b' + kk + r'\s*=\s*(\w+)\b', text[m.start(1):])
            if mm:
                s = set(); collect(mm.group(1), s, {}); subs[kk] = s
    elif re.fullmatch(r'\w+', ret):
        collect(ret, keys, subs)
    else:
        mm = re.match(r'(\w+)', ret)
        if mm: collect(mm.group(1), keys, subs)
    for mm in re.finditer(r'^export type (\w+)', text, flags=re.M): keys.add(mm.group(1))
    exports[rel] = keys; subtables[rel] = subs

# setup(X)-style injection: "function M.setup(Ui)" bodies assign Ui.foo = / Kit.foo =
injected = collections.defaultdict(set)
for rel, text in code.items():
    for m in re.finditer(r'require\(script\.Parent\.(\w+)\)\.setup\((\w+)\)', text):
        t = bymod.get((side(rel), m.group(1)))
        if not t: continue
        tt = code[t]
        mm = re.search(r'function\s+\w+\.setup\((\w+)', tt)
        if mm:
            for a in re.finditer(r'(?<![\w.])' + mm.group(1) + r'\.(\w+)\s*=(?!=)', tt): injected[rel].add(a.group(1))
            for a in re.finditer(r'function\s+' + mm.group(1) + r'[.:](\w+)', tt): injected[rel].add(a.group(1))
for rel, s in injected.items(): exports[rel] |= s

# ---------- 3. member access on required modules ----------
LUA_DYNAMIC = set()
for rel, text in code.items():
    for var, t in reqvars[rel].items():
        if t not in exports: continue
        ex = exports[t]
        for m in re.finditer(r'(?<![\w.:])' + re.escape(var) + r'([.:])(\w+)((?:\.\w+)?)', text):
            name = m.group(2)
            # skip the definition file's own assignments
            if name not in ex:
                bad('member', f'{rel}:{lineno(text, m.start())} {var}.{name} is not defined by {t}')
            elif m.group(3) and name in subtables[t] and subtables[t][name]:
                sub = m.group(3)[1:]
                if sub not in subtables[t][name]:
                    bad('member', f'{rel}:{lineno(text, m.start())} {var}.{name}.{sub}: {t} has no {name}.{sub}')

# ---------- 3b. Theme / Layers tokens through aliases ----------
theme_rel = bymod[('client', 'UiTheme')]
tm = re.search(r'local Theme = \{', code[theme_rel]); theme_keys, _ = table_keys(code[theme_rel], tm.end() - 1)
theme_sub = {}
for k in theme_keys:
    m2 = re.search(r'\b' + k + r'\s*=\s*\{', code[theme_rel])
    if m2: theme_sub[k], _ = table_keys(code[theme_rel], m2.end() - 1)
lm = re.search(r'local Layers = \{', code[theme_rel]); layer_keys, _ = table_keys(code[theme_rel], lm.end() - 1)
for rel, text in code.items():
    if side(rel) != 'client' or rel == theme_rel: continue
    aliases = {}  # var -> ('theme'|'layers'|('sub', key))
    for m in re.finditer(r'local\s+(\w+)\s*=\s*(?:Ui|ThemeModule|require\(script\.Parent\.UiTheme\)|\w+)\.(Theme|Layers)\s*$', text, flags=re.M):
        aliases[m.group(1)] = 'theme' if m.group(2) == 'Theme' else 'layers'
    changed = True
    while changed:
        changed = False
        for m in re.finditer(r'local\s+(\w+)\s*=\s*(\w+)\.(\w+)\s*$', text, flags=re.M):
            if aliases.get(m.group(2)) == 'theme' and m.group(3) in theme_sub and m.group(1) not in aliases:
                aliases[m.group(1)] = ('sub', m.group(3)); changed = True
    def chk(prefix_re, kind):
        for m in re.finditer(prefix_re + r'\.(\w+)((?:\.\w+)?)', text):
            name, sub = m.group(1), m.group(2)[1:]
            ln = lineno(text, m.start())
            if kind == 'theme':
                if name not in theme_keys: bad('theme', f'{rel}:{ln} Theme.{name} does not exist')
                elif sub and name in theme_sub and sub not in theme_sub[name]: bad('theme', f'{rel}:{ln} Theme.{name}.{sub} does not exist')
            elif kind == 'layers':
                if name not in layer_keys: bad('theme', f'{rel}:{ln} Layers.{name} does not exist')
            else:
                if name not in theme_sub[kind[1]]: bad('theme', f'{rel}:{ln} Theme.{kind[1]}.{name} does not exist')
    chk(r'(?<![\w.])\w+\.Theme', 'theme'); chk(r'(?<![\w.])\w+\.Layers', 'layers')
    for var, kind in aliases.items():
        chk(r'(?<![\w.:])' + re.escape(var), kind)

# ---------- 3c. Kit (MenuKit handed to screens as a parameter) and Ui passed as parameter ----------
def check_param_module(param_names, target_mod):
    t = bymod.get(('client', target_mod))
    if not t: return
    ex = exports[t]
    for rel, text in code.items():
        if side(rel) != 'client' or rel == t: continue
        for var in param_names:
            if var in reqvars[rel]: continue
            # only if the file never declares it as a plain local table
            if re.search(r'local\s+' + var + r'\s*=\s*\{', text): continue
            if not re.search(r'(?<![\w.])' + var + r'[.:]\w', text): continue
            for m in re.finditer(r'(?<![\w.:])' + var + r'([.:])(\w+)', text):
                if m.group(2) not in ex:
                    bad('member', f'{rel}:{lineno(text, m.start())} {var}.{m.group(2)} is not defined by {t} (passed in as a parameter)')
check_param_module(['Kit'], 'MenuKit')
check_param_module(['Ui'], 'Ui')

# ---------- 4. Sfx cues ----------
sfx_rel = bymod[('client', 'Sfx')]
im = re.search(r'Sfx\.Ids = \{', code[sfx_rel]); ids, _ = table_keys(code[sfx_rel], im.end() - 1)
bases = {re.sub(r'_\d+$', '', i) for i in ids if re.search(r'_\d+$', i)}
used_cues = set(); dyn_cues = []
for rel, text in code.items():
    if rel == sfx_rel: continue
    for m in re.finditer(r'\bSfx\.(play|vary|loop|tier|music)\(\s*([^,)]*)', text):
        fn, arg = m.group(1), m.group(2).strip()
        ln = lineno(text, m.start())
        s = re.fullmatch(r'"([\w]+)"', arg)
        tern = re.fullmatch(r'if .+ then "(\w+)" else "(\w+)"', arg)
        if tern:
            for name in tern.groups():
                if name not in bases and name not in ids: bad('sfx', f'{rel}:{ln} Sfx.{fn}(... "{name}"): no such cue')
                used_cues.add(re.sub(r'_\d+$', '', name))
            continue
        if not s:
            mm = re.match(r'"(\w+)"\s*\.\.', arg)
            if mm:
                pre = mm.group(1)
                if not any(i.startswith(pre) for i in ids): bad('sfx', f'{rel}:{ln} Sfx.{fn} prefix "{pre}" matches no cue')
                for i in ids:
                    if i.startswith(pre): used_cues.add(re.sub(r'_\d+$', '', i))
            if fn == 'tier':
                for i in ids:
                    if i.startswith('tier_'): used_cues.add(i)
            dyn_cues.append(f'{rel}:{ln} Sfx.{fn}({arg})')
            continue
        name = s.group(1)
        if fn == 'tier': continue
        if fn == 'vary':
            if name not in bases and name not in ids: bad('sfx', f'{rel}:{ln} Sfx.vary("{name}"): no such cue')
            used_cues.add(name)
        else:
            if name not in ids:
                hint = ' (it is a base with variations: use Sfx.vary)' if name in bases else ''
                bad('sfx', f'{rel}:{ln} Sfx.{fn}("{name}"): no such exact cue{hint}')
            used_cues.add(re.sub(r'_\d+$', '', name))
for rel, text in code.items():
    if rel == sfx_rel: continue
    for m in re.finditer(r'Sfx\.(?:vary|play)\s*,\s*"(\w+)"\s*\.\.', text):
        pre = m.group(1)
        if not any(i.startswith(pre) for i in ids): bad('sfx', f'{rel}:{lineno(text, m.start())} deferred Sfx prefix "{pre}" matches no cue')
        for i in ids:
            if i.startswith(pre) and re.fullmatch(re.escape(pre) + r'[a-z]+', i): used_cues.add(i)
    # table-driven cues and music names: a string literal that is a cue, in a file that uses Sfx
    if 'Sfx.' in text:
        for m in re.finditer(r'"((?:garden|music|purchase|claim|error|toggle|rank)\w*)"', text):
            name = m.group(1)
            if name in bases or name in ids: used_cues.add(re.sub(r'_\d+$', '', name))
            elif re.match(r'(garden_|music_)', name): bad('sfx', f'{rel}:{lineno(text, m.start())} "{name}" looks like a cue but Sfx.luau has none')
    for m in re.finditer(r'Sfx\.(?:vary|play)\s*,\s*"(\w+)"(?!\s*\.\.)', text):
        name = m.group(1)
        if name not in bases and name not in ids: bad('sfx', f'{rel}:{lineno(text, m.start())} deferred Sfx call "{name}": no such cue')
        used_cues.add(re.sub(r'_\d+$', '', name))
all_bases = {re.sub(r'_\d+$', '', i) for i in ids}
# layers fired inside Sfx itself
for m in re.finditer(r'layers = \{ \{ "(\w+)"', code[sfx_rel]): used_cues.add(m.group(1))
unwired = sorted(all_bases - used_cues)

# ---------- 5. workspace child names ----------
created = collections.defaultdict(set)
for rel, text in code.items():
    if side(rel) != 'server': continue
    for m in re.finditer(r'\.Name\s*=\s*"([\w ]+)"', text): created[m.group(1)].add(rel)
    for m in re.finditer(r'\bName\s*=\s*"([\w ]+)"', text): created[m.group(1)].add(rel)
    for m in re.finditer(r'(?:part|make\w*|new\w*|block|slab|cyl\w*|ball|wedge|greyPart)\(\s*"([\w ]+)"', text): created[m.group(1)].add(rel)
    for m in re.finditer(r'\b(?:prop|disc)\([^\n]*?,\s*"(\w+)"\)', text): created[m.group(1)].add(rel)
    for m in re.finditer(r'local name = if \w+ then "(\w+)" else "(\w+)"', text): created[m.group(1)].add(rel); created[m.group(2)].add(rel)
ROBLOX_NAMES = {'HumanoidRootPart', 'Humanoid', 'Head', 'Shared', 'Remotes', 'Request', 'TouchGui', 'TouchControlFrame', 'JumpButton',
                'PlayerModule', 'PlayerGui', 'PlayerScripts', 'Animator', 'UpperTorso', 'LowerTorso', 'Torso', 'RightHand', 'LeftHand',
                'RightFoot', 'LeftFoot', 'RootRigAttachment', 'ControlModule', 'Animate'}
client_created = set()
for rel, text in code.items():
    if side(rel) != 'client': continue
    for m in re.finditer(r'\.Name\s*=\s*"([\w ]+)"', text): client_created.add(m.group(1))
    for m in re.finditer(r'\bName\s*=\s*"([\w ]+)"', text): client_created.add(m.group(1))
    for m in re.finditer(r'(?:part|make\w*|new\w*|block|ball|frame|sticker|screenGui)\(\s*"([\w ]+)"', text): client_created.add(m.group(1))
lookups = []
for rel, text in code.items():
    if side(rel) != 'client': continue
    for m in re.finditer(r'(?:FindFirstChild|WaitForChild)\("([\w ]+)"', text):
        n = m.group(1)
        if n in ROBLOX_NAMES or n in client_created or ('shared', n) in bymod or ('client', n) in bymod: continue
        lookups.append((rel, lineno(text, m.start()), n, 'child'))
    for m in re.finditer(r'\.Name\s*[=~]=\s*"([\w ]+)"', text):
        n = m.group(1)
        if n in ROBLOX_NAMES: continue
        lookups.append((rel, lineno(text, m.start()), n, 'name=='))
    for m in re.finditer(r'\[\s*"(Tile|PermanentTile|Coin|Goo|Trap|Roamer|Pickup|Mark|CoinMark|GooTop)"\s*\]', text):
        lookups.append((rel, lineno(text, m.start()), m.group(1), 'key'))
for rel, ln, n, kind in lookups:
    if n not in created and n not in client_created:
        bad('workspace', f'{rel}:{ln} client looks for "{n}" ({kind}) but no server code names anything "{n}"')

# ---------- 6. attributes ----------
set_attrs = set(); set_prefix = set(); read_attrs = collections.defaultdict(list)
for rel, text in code.items():
    for m in re.finditer(r'SetAttribute\(\s*"([\w]+)"(\s*\.\.)?', text):
        (set_prefix if m.group(2) else set_attrs).add(m.group(1))
    # helper setters like setAttr(player, "X", ...) / attr tables
    for m in re.finditer(r'\b(?:set\w*|mark\w*)\([^()\n]*?"(GW_\w+)"(\s*\.\.)?', text):
        (set_prefix if m.group(2) else set_attrs).add(m.group(1))
for rel, text in code.items():
    for m in re.finditer(r'(?:GetAttribute|GetAttributeChangedSignal|secondsLeft|\battr|watch\w*|onAttr\w*)\(\s*"([\w]+)"(\s*\.\.)?', text):
        read_attrs[(m.group(1), bool(m.group(2)))].append(f'{rel}:{lineno(text, m.start())}')
all_gw_literals = collections.defaultdict(set)
for rel, text in code.items():
    for m in re.finditer(r'"(GW_\w+)"', text): all_gw_literals[m.group(1)].add(side(rel))
for (name, is_prefix), where in sorted(read_attrs.items()):
    ok = (name in set_attrs) or any(name.startswith(p) for p in set_prefix) or (is_prefix and (name in set_prefix or any(s.startswith(name) for s in set_attrs)))
    if name == 'GW_Measure': continue  # set by hand on the Workspace in Studio (a test switch), see Measure.server.luau
    if not ok:
        bad('attribute', f'attribute "{name}" is read ({where[0]}{" +%d" % (len(where)-1) if len(where) > 1 else ""}) but never set')
for name, sides in sorted(all_gw_literals.items()):
    if sides == {'client'} and name not in set_attrs and not any(name.startswith(p) for p in set_prefix) and not name.startswith('GW_') is False:
        pass

# ---------- 7. remotes ----------
rm = re.search(r'local NAMES = \{', code['shared/Remotes.luau']); 
remote_names = set(re.findall(r'"(\w+)"', code['shared/Remotes.luau'][rm.end():code['shared/Remotes.luau'].index('}', rm.end())])) | {'Request'}
for rel, text in code.items():
    for m in re.finditer(r'(?:\.onRemote|\.fire|Remotes\.get|\bremote|\bonRemote|\bfire)\(\s*"(\w+)"', text):
        if m.group(1) not in remote_names: bad('remote', f'{rel}:{lineno(text, m.start())} remote "{m.group(1)}" is not in Remotes.luau')
handlers = collections.defaultdict(list)
for rel, text in code.items():
    if side(rel) != 'client': continue
    for m in re.finditer(r'(?:\.onRemote|\bonRemote)\(\s*"(\w+)"', text): handlers[m.group(1)].append(f'{rel}:{lineno(text, m.start())}')

# ---------- 8. actions ----------
registered = set()
for rel, text in code.items():
    for m in re.finditer(r'(?:Actions\.register|\bregister)\(\s*"([\w.]+)"', text): registered.add(m.group(1))
for rel, text in code.items():
    if side(rel) != 'client': continue
    for m in re.finditer(r'(?:\.request|InvokeServer|\brequest|\bask|\bcall|\.act|\.ask)\(\s*"([\w]+\.[\w]+)"', text):
        if m.group(1) not in registered: bad('action', f'{rel}:{lineno(text, m.start())} action "{m.group(1)}" is not registered on the server')
    for m in re.finditer(r'"((?:garden|daily|shop|store|capsule|cosmetic|shards|lobby|mode|server|board|pass|settings)\.\w+)"', text):
        if m.group(1) not in registered: bad('action', f'{rel}:{lineno(text, m.start())} string "{m.group(1)}" looks like an action but is not registered')

# ---------- 9. ownership ----------
guis = collections.defaultdict(list); cas = collections.defaultdict(list); cams = []
for rel, text in code.items():
    if side(rel) != 'client': continue
    for m in re.finditer(r'(?:screenGui|ScreenGui)\w*\(\s*"(GW_\w+)"', text): guis[m.group(1)].append(f'{rel}:{lineno(text, m.start())}')
    for m in re.finditer(r'\.Name\s*=\s*"(GW_\w+)"', text): guis[m.group(1)].append(f'{rel}:{lineno(text, m.start())}')
    for m in re.finditer(r'(?:BindAction|BindActionAtPriority|BindCoreAction)\(\s*"?([\w]+)"?', text): cas[m.group(1)].append(f'{rel}:{lineno(text, m.start())}')
    for m in re.finditer(r'(\w*[cC]amera\w*)\.(CFrame|CameraType|FieldOfView|CameraSubject)\s*[-+*]?=(?!=)', text): cams.append(f'{rel}:{lineno(text, m.start())} {m.group(1)}.{m.group(2)}')
    for m in re.finditer(r'BindToRenderStep\(\s*"(\w+)"', text): cas['renderstep:' + m.group(1)].append(f'{rel}:{lineno(text, m.start())}')
for n, w in guis.items():
    if len(w) > 1: bad('ownership', f'ScreenGui/instance name {n} created in {len(w)} places: {", ".join(w)}')
for n, w in cas.items():
    if len(w) > 1 and len({x.split(":")[0] for x in w}) > 1: bad('ownership', f'ContextAction/RenderStep "{n}" bound in several files: {", ".join(w)}')
for n, w in handlers.items():
    if len(w) > 1: problems['info-multi-handlers'].append(f'remote {n}: {", ".join(w)}')
cam_files = sorted({c.split(':')[0] for c in cams})

# ---------- report ----------
order = ['require', 'cycle', 'export', 'member', 'theme', 'sfx', 'workspace', 'attribute', 'remote', 'action', 'ownership']
total = 0
for cat in order:
    lst = problems.get(cat, [])
    total += len(lst)
    print(f'== {cat}: {len(lst)}')
    for x in lst: print('   ', x)
print('== info: remotes with more than one client handler')
for x in problems.get('info-multi-handlers', []): print('   ', x)
print('== info: camera writers:', ', '.join(cam_files) or 'none')
for c in cams: print('   ', c)
print(f'== info: dynamic Sfx names ({len(dyn_cues)})')
for c in dyn_cues: print('   ', c)
print(f'== info: cue bases with no call site ({len(unwired)} of {len(all_bases)}):')
print('   ', ', '.join(unwired))
print(f'SUMMARY: {len(files)} files, {total} mismatches; cues wired {len(all_bases) - len(unwired)}/{len(all_bases)}')

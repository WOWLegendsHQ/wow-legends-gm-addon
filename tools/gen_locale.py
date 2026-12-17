#!/usr/bin/env python3
"""Write Locales/enUS.lua from the code, and check the translations.

    python tools/gen_locale.py            # rewrite enUS.lua, then check all languages
    python tools/gen_locale.py --check    # change nothing; fails if enUS.lua is out of date

enUS.lua is the file translators copy, so it must hold every text the addon
shows: the harness builds the whole window and reports each text that passes
through WLGM.T(), and the code is searched for T("...") calls it did not reach.

A translation may be incomplete (the rest shows in English). It fails only on
things that break: Lua errors, or %s / %d that do not match the English text.

    pip install lupa luaparser
"""
import glob, os, re, sys
from lupa import LuaRuntime
from luaparser import ast, astnodes as N

HERE = os.path.dirname(os.path.abspath(__file__))
ADDON = os.path.abspath(os.path.join(HERE, "..", "WoWLegends_GM"))
LOCALES = os.path.join(ADDON, "Locales")
PROJECT = "the WoW Legends GM addon"


def harness():
    lua = LuaRuntime(unpack_returned_tuples=True)
    g = lua.globals()
    g.BASE, g.LOCALE, g.COLLECT = ADDON.replace("\\", "/"), "enUS", True
    lua.execute(open(os.path.join(HERE, "harness.lua"), encoding="utf-8").read())
    if len(g.RESULT["errors"]):
        sys.exit("the addon has errors, run tools/run_harness.py first")
    texts = [(t[1], t[2]) for t in g.TEXTS.values()]
    # map names of the Teleport list ("Map 30" = no name known)
    maps = sorted({t["m"] for t in g.WLGM_TEST.Teleports.values() if not re.match(r"Map \d", t["m"])})
    # talent specs of all classes (the harness only has a warrior), and words
    # that reach T() through a variable
    specs = [s for c in sorted(g.WLGM_TEST.BotSpecs) for row in g.WLGM_TEST.BotSpecs[c].values() for s in row.values()]
    specs = [s for s in specs if not re.search(r" pv[ep]$", s)]
    texts = [t for t in texts if not re.match(r"Map \d+$", t[1])]
    return texts + [("bots", s) for s in specs] + [("teleport", m) for m in maps] + [("shared", s) for s in ("select", "Horde")]


def fold(n):
    """Value of a string literal or of literals joined with .. , else None."""
    if isinstance(n, N.String):
        return lua_unescape(n)
    if isinstance(n, N.Concat):
        a, b = fold(n.left), fold(n.right)
        return a + b if a is not None and b is not None else None


_lua = LuaRuntime()


def lua_unescape(n):
    raw = n.raw if isinstance(n.raw, str) else n.raw.decode("utf-8")
    d = n.delimiter
    if str(d).endswith("SINGLE_QUOTE"): return _lua.eval("'" + raw + "'")
    if str(d).endswith("DOUBLE_QUOTE"): return _lua.eval('"' + raw + '"')
    return raw


def from_code():
    for path in sorted(glob.glob(os.path.join(ADDON, "**", "*.lua"), recursive=True)):
        if os.sep + "Locales" + os.sep in path or os.sep + "Data" + os.sep in path:
            continue
        for n in ast.walk(ast.parse(open(path, encoding="utf-8").read())):
            if isinstance(n, N.Call) and n.args:
                name = n.func.idx.id if isinstance(n.func, N.Index) else getattr(n.func, "id", "")
                if name in ("T", "TF"):
                    s = fold(n.args[0])
                    if s: yield ("shared", s)


def quote(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def render(texts):
    out = ["-- English texts of %s. Written by tools/gen_locale.py: do not edit." % PROJECT,
           "-- To translate the addon, COPY this file. How: see README.txt in this folder.",
           "", "local _, WLGM = ...", 'WLGM.AddLocale("enUS", "English", {']
    order, groups = [], {}
    for ctx, s in texts:
        if ctx not in groups: groups[ctx] = []; order.append(ctx)
        groups[ctx].append(s)
    for ctx in order:
        out += ["", "-- ===== %s =====" % ("Window, messages and shared words" if ctx == "shared" else "Tab: " + ctx)]
        out += ["[%s] =\n %s," % (quote(s), quote(s)) if len(s) > 60 else "[%s] = %s," % (quote(s), quote(s))
                for s in groups[ctx]]
    return "\n".join(out + ["", "})", ""])


def load(path):
    """(code, {english: translated}) of a language file."""
    lua = LuaRuntime(unpack_returned_tuples=True)
    got = []
    ns = lua.table_from({"AddLocale": lambda c, n, s: got.append((c, dict(s.items())))})
    lua.eval("function(src, ns) local f, e = load(src); if not f then error(e, 0) end f('addon', ns) end")(
        open(path, encoding="utf-8-sig").read(), ns)
    if len(got) != 1: raise ValueError("needs exactly one WLGM.AddLocale(...)")
    return got[0]


def marks(s):
    return re.findall(r"%[sd%]", s)


def main():
    check = "--check" in sys.argv
    seen, texts = set(), []
    for ctx, s in list(harness()) + list(from_code()):
        if s not in seen and s.strip() and re.search("[A-Za-z]", s):
            seen.add(s); texts.append((ctx, s))
    new = render(texts)
    path = os.path.join(LOCALES, "enUS.lua")
    old = open(path, encoding="utf-8").read() if os.path.exists(path) else ""
    bad = 0
    if check:
        if old != new: bad += 1; print("enUS.lua is OUT OF DATE: run tools/gen_locale.py")
    else:
        open(path, "w", encoding="utf-8", newline="\n").write(new)
    print("enUS: %d texts, %d words" % (len(texts), sum(len(s.split()) for _, s in texts)))

    formats = {s for _, s in from_code() if "%" in s}
    for p in sorted(glob.glob(os.path.join(LOCALES, "*.lua"))):
        code = os.path.splitext(os.path.basename(p))[0]
        if code == "enUS": continue
        try:
            got, tr = load(p)
        except Exception as e:
            bad += 1; print("%s: BROKEN - %s" % (code, e)); continue
        if got != code: bad += 1; print("%s: the code inside the file is %s" % (code, got))
        for k, v in tr.items():
            if k in formats and marks(k) != marks(v):
                bad += 1; print("%s: %%s / %%d differ: %s" % (code, v[:70]))
        missing = [s for _, s in texts if not tr.get(s)]
        stale = [k for k in tr if k not in seen]
        print("%s: %d of %d translated, %d no longer used" % (code, len(texts) - len(missing), len(texts), len(stale)))
        if "-v" in sys.argv:
            for s in missing: print("   missing: " + quote(s))
            for s in stale: print("   unused:  " + quote(s))
    print("RESULT:", "FAIL" if bad else "PASS")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()

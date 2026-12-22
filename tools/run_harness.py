#!/usr/bin/env python3
"""Headless smoke test: run harness.lua (a stub WoW API) against the addon.

Loads every file in TOC order, fires PLAYER_LOGIN (which builds every tab over
every command def), dry-runs BuildLine on each command, and fuzz-clicks every
control. Prints PASS/FAIL. Catches runtime errors a syntax check can't.

    pip install lupa
    python tools/run_harness.py            # English client
    python tools/run_harness.py deDE       # as a German client
    python tools/run_harness.py enUS ruRU  # English client, Russian chosen in the addon
"""
import os, sys
from lupa import LuaRuntime

HERE = os.path.dirname(os.path.abspath(__file__))
BASE = os.path.abspath(os.path.join(HERE, "..", "WoWLegends_GM")).replace("\\", "/")

def tolist(t):
    out = []
    if t is None:
        return out
    try:
        for i in range(1, len(t) + 1):
            if t[i] is not None:
                out.append(t[i])
    except Exception:
        pass
    return out


def run(was_shown):
    print("\n######## window %s before the reload ########" % ("open" if was_shown else "closed"))
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.globals().BASE = BASE
    lua.globals().WAS_SHOWN = was_shown
    lua.globals().LOCALE = sys.argv[1] if len(sys.argv) > 1 else "enUS"
    if len(sys.argv) > 2: lua.globals().CHOICE = sys.argv[2]
    lua.execute(open(os.path.join(HERE, "harness.lua"), "r", encoding="utf-8").read())
    R = lua.globals().RESULT
    print("language        :", R["locale"])
    print("tabs registered :", R["tabs"])
    print("catalog entries :", R["catalog"])
    print("teleports       :", R["teleports"])

    errors = tolist(R["errors"])
    fmt = tolist(R["fmt_errors"])
    clicks = tolist(R["click_errors"])
    chat = tolist(R["chat"])

    print("\n=== load/run/event ERRORS (%d) ===" % len(errors))
    for e in errors:
        print("  " + str(e))
    print("\n=== BuildLine format errors (%d) ===" % len(fmt))
    for e in fmt:
        print("  " + str(e))
    print("\n=== click-path errors (%d) ===" % len(clicks))
    for e in clicks[:20]:
        print("  " + str(e))

    bad = [c for c in chat if any(k in str(c) for k in ("error", "ERROR", "MISSING", "Error"))]
    print("\n=== addon chat error lines (%d) ===" % len(bad))
    for c in bad:
        print("  " + str(c))
    return not errors and not fmt and not clicks and not bad


ok = all([run(False), run(True)])
print("\nRESULT:", "PASS" if ok else "FAIL")
raise SystemExit(0 if ok else 1)

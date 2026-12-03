#!/bin/bash
# The Village Shop over a Misty Village VICTORY is seen by its red X when its title can't be read (mmanimals
# 2 Dec, 3.2.182: the shop's glow pulses behind "Village Shop!", the title wasn't read and the macro sat on the
# VICTORY under the shop for 13 minutes). Red X at 566-598 x 196-224: in all 255 recorded frames with the
# shop, at most 0.12 red in 387 other results frames. Lib\Engine.ahk VillageShopUp, ShopXShown. The screen is
# faked (Premium tests it on the recorded pictures). Ray 3 Dec (3.2.184): the shop over a VICTORY with the green
# Next still showing under it: the round's end was seen by that Next and the main loop never looked for the shop.
# In Misty Tower the main loop looks for it too (MistyShopTick in Tick). Wine
cd "$(dirname "$0")/../.."
AHK=/tmp/claude-0/-home-claude/cf9d9217-0cd8-5fd7-b7c3-bca236a851f1/scratchpad/ahkbin/AutoHotkey64.exe
T=$(mktemp -d)
python3 - "$T/t.ahk" "$(pwd)" <<'P'
import re, sys
root = sys.argv[2]
src = open(f"{root}/Lib/Engine.ahk", encoding="utf-8-sig").read()
missing = []
def fn(n):
    m = re.search(r"^" + n + r"\([^)\n]*\) \{.*?^\}", src, re.S | re.M) or re.search(r"^" + n + r"\([^)\n]*\) =>.*?(?=\n[;A-Za-z])", src, re.S | re.M)
    if m:
        return m.group(0)
    missing.append(n)
    return n + '(p*) => false'
parts = [fn("VillageShopUp"), fn("ShopXShown"), fn("MistyShopTick")]
tick = re.search(r"^Tick\(\) \{.*?^\}", src, re.S | re.M)
tick = tick.group(0) if tick else ""
a, b = tick.find("MistyShopTick()"), tick.find('Det("EndScreen")')
TICK_OK = "true" if a > 0 and b > 0 and a < b and tick.find("EndButtonsSeen(true)") > a else "false"
body = r'''#Requires AutoHotkey v2.0
#Warn VarUnset, StdOut
OnError((e, m) => (FileAppend("ERROR " e.Message " (line " e.Line ")`n", "*"), ExitApp(3)))
global fails := 0, look := Map(), title := false, xp := true, mode := "Misty Tower", shopOver := true
Check(name, ok, got := "") {
    global fails
    FileAppend((ok ? "PASS " : "FAIL ") name (ok ? "" : " (got " got ")") "`n", "*", "UTF-8")
    fails += !ok
}
ColorShare(x1, y1, x2, y2, test) => look.Get(x1 "," y1, 0)
XpPanelUp() => xp
TowerMode() => mode = "Misty Tower"
VillageShopOver() => shopOver
OcrFindWord(x, y, w, h, re, &cx, &cy) => title
Up(red, white, endScreen := false) {
    global look := Map("566,196", red, "574,203", white)
    return VillageShopUp(endScreen)
}
'''
body += "\n".join(parts) + "\n"
body += r'''
Check("the shop, its title unread (red 0.40, white X): seen", Up(0.40, 0.33), "not seen")
Check("results without the shop (red at most 0.12): not seen", !Up(0.12, 0.5), "seen")
Check("red but no white cross: not seen", !Up(0.40, 0.0), "seen")
xp := false
Check("not on the results (no XP panel): only by its title, as before", !Up(0.40, 0.33), "seen")
; Ray 3 Dec: the shop over the Replay / Next Floor end screen (no XP panel): looked for there as the end screen's
Check("the end screen (no XP panel), its red X: seen", Up(0.40, 0.33, true), "not seen")
Check("  without the red X: not seen", !Up(0.05, 0.33, true), "seen")
title := true
Check("  its title read: seen, as before", Up(0, 0), "not seen")
Check("Misty Tower: the main loop closes the shop over the results", MistyShopTick(), "not looked for")
mode := "Dungeon"
Check("  not in other modes", !MistyShopTick(), "looked for")
Check("the main loop looks for the shop before the end screens (Tick)", TICK_OK)
FileAppend(fails ? "FAILED " fails "`n" : "ALL PASSED`n", "*", "UTF-8")
ExitApp fails ? 1 : 0
'''
body = body.replace("TICK_OK", TICK_OK)
open(sys.argv[1], "w", encoding="utf-8-sig").write(body.replace("global fails := 0,", f"global fails := {len(missing)},", 1))
P
WINEDEBUG=-all timeout 90 xvfb-run -a wine "$AHK" /ErrorStdOut "Z:${T//\//\\}\\t.ahk" 2>&1 | grep -v "^X conn" | tr -d '\r'; [ "${PIPESTATUS[0]}" = 124 ] && echo "FAILED (timed out)"
rm -rf "$T"

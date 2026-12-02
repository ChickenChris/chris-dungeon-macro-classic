#!/bin/bash
# A unit's menu is seen when the unit has a power line under UPG (Henrik 2 Dec, Sky Island: his 3rd Snow Reaper
# was placed, its menu ("+ Gale of the Moon") came 1.3 s late and wasn't recognised, so the macro kept trying a
# 4th at spot after spot: "it places 3 rukias but keeps trying to place more"). The menu's black body is the
# tell, and a power line (+ Gale of the Moon, Demonic Stomp, Sweeping Coil...) leaves less of it: 0.49-0.56 of
# the box in 62 recorded frames of 4 players, 0.6+ for menus without one. With the gold UPG bar, the red X and
# its white cross all there, 0.45 is enough. Lib\Engine.ahk NewMenu. The screen is faked. Wine
cd "$(dirname "$0")/../.."
AHK=/tmp/claude-0/-home-claude/cf9d9217-0cd8-5fd7-b7c3-bca236a851f1/scratchpad/ahkbin/AutoHotkey64.exe
T=$(mktemp -d)
python3 - "$T/t.ahk" "$(pwd)" <<'P'
import re, sys
root = sys.argv[2]
src = open(f"{root}/Lib/Engine.ahk", encoding="utf-8-sig").read()
m = re.search(r"^NewMenu\(\) \{.*?^\}", src, re.S | re.M) or re.search(r"^NewMenu\(\) =>.*?(?=\n[;A-Za-z])", src, re.S | re.M)
part = m.group(0) if m else "NewMenu() => false"
body = r'''#Requires AutoHotkey v2.0
#Warn VarUnset, StdOut
OnError((e, m) => (FileAppend("ERROR " e.Message " (line " e.Line ")`n", "*"), ExitApp(3)))
global fails := 0, look := Map()
Check(name, ok, got := "") {
    global fails
    FileAppend((ok ? "PASS " : "FAIL ") name (ok ? "" : " (got " got ")") "`n", "*", "UTF-8")
    fails += !ok
}
; the share of each box that matches (what the screen shows), by the box's top-left corner
ColorShare(x1, y1, x2, y2, test) => look[x1 "," y1]
MenuXWhite() => look["x"]
Shown(bodyBlack, goldBar, redX, xWhite) {
    global look := Map("150,262", bodyBlack, "150,234", goldBar, "268,217", redX, "x", xWhite)
    return NewMenu()
}
'''
body += part + "\n"
body += r'''
; measured on players' recordings (Henrik's, Alphonse's, RNG's, derAffe's)
Check("Snow Reaper's menu (+ Gale of the Moon): seen", Shown(0.55, 0.33, 0.67, 0.25), "not seen")
Check("Lovey's (Sweeping Coil), the least black: seen", Shown(0.49, 0.29, 0.67, 0.19), "not seen")
Check("a menu without a power line (Fishi): seen as before", Shown(0.63, 0.36, 0.67, 0.23), "not seen")
Check("a menu with the X dimmer (0.14 white): seen by its gold bar, as before", Shown(0.65, 0.31, 0.50, 0.14), "not seen")
Check("black and the red X, no gold bar (as before): seen", Shown(0.70, 0.0, 0.67, 0.25), "not seen")
Check("less black and no gold bar: not a menu", !Shown(0.55, 0.05, 0.67, 0.25), "seen")
Check("less black and no red X: not a menu", !Shown(0.55, 0.33, 0.10, 0.25), "seen")
Check("less black and the X not white: not a menu", !Shown(0.55, 0.33, 0.67, 0.05), "seen")
Check("too little black (0.40): not a menu", !Shown(0.40, 0.33, 0.67, 0.25), "seen")
Check("a dark map, nothing else: not a menu", !Shown(0.90, 0.0, 0.0, 0.0), "seen")
FileAppend(fails ? "FAILED " fails "`n" : "ALL PASSED`n", "*", "UTF-8")
ExitApp fails ? 1 : 0
'''
open(sys.argv[1], "w", encoding="utf-8-sig").write(body)
P
WINEDEBUG=-all timeout 90 xvfb-run -a wine "$AHK" /ErrorStdOut "Z:${T//\//\\}\\t.ahk" 2>&1 | grep -v "^X conn" | tr -d '\r'; [ "${PIPESTATUS[0]}" = 124 ] && echo "FAILED (timed out)"
rm -rf "$T"

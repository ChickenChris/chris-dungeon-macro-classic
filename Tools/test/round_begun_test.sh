#!/bin/bash
# Teleport to Spawn waits for the round to begin (Henrik 1 Dec, Sky Island: a round there starts you off
# spawn, and the macro clicked Teleport back to Spawn 1-2 s after the map showed, before the round had begun
# (its big blue map name came a second later): the game ignored the click, every round, and the walk went
# from the wrong place. His own click a few seconds later teleported him).
# At a round's start: the blue map name (then 1 s) or the Start vote, up to 6 s; not when the blue name was
# read already, in Summer Hunt (its countdown comes first, the name after it) or with Teleport to spawn off.
# Lib\Engine.ahk RoundBegunWait, SetupCamera. Wine
cd "$(dirname "$0")/../.."
AHK=/tmp/claude-0/-home-claude/cf9d9217-0cd8-5fd7-b7c3-bca236a851f1/scratchpad/ahkbin/AutoHotkey64.exe
T=$(mktemp -d)
python3 - "$T/t.ahk" "$(pwd)" <<'P'
import re, sys
root = sys.argv[2]
src = open(f"{root}/Lib/Engine.ahk", encoding="utf-8-sig").read()
missing = []
def fn(n):
    m = re.search(r"^" + n + r"\([^)\n]*\) \{.*?^\}", src, re.S | re.M) or re.search(r"^" + n + r"\([^)\n]*\) =>.*$", src, re.M)
    if m:
        return m.group(0)
    missing.append(n)
    return n + '(p*) => 0'
parts = [fn("RoundBegunWait")]
sc = fn("SetupCamera")
sf = 0
ok = "RoundBegunWait()" in sc and sc.find("RoundBegunWait()") < sc.find("GoToSpot(curMap)")
print(("PASS" if ok else "FAIL") + " a round's start: it waits, then the teleport (GoToSpot)")
sf += not ok
if missing:
    print("FAIL not defined: " + ", ".join(missing))
body = r'''#Requires AutoHotkey v2.0
#Warn VarUnset, StdOut
OnError((e, m) => (FileAppend("ERROR " e.Message " (line " e.Line ")`n", "*"), ExitApp(3)))
global fails := 0, now := 0, voteAt := -1, bannerAt := -1, mapHow := "loading screen text", steps := ""
global cfg := Map("tpSpawn", 1, "mode", "Portal")
Check(name, ok, got := "") {
    global fails
    FileAppend((ok ? "PASS " : "FAIL ") name (ok ? "" : " (got " got ")") "`n", "*", "UTF-8")
    fails += !ok
}
TickNow() => now
Wait(ms) {
    global now
    now += ms
}
Det(name, p*) => name = "VoteStart" && voteAt >= 0 && now >= voteAt
MapFromBanner() {
    global now
    now += 150                                  ; an OCR takes a moment
    return bannerAt >= 0 && now >= bannerAt ? "Sky Island" : ""
}
FoolMode() => cfg["mode"] = "Fool's Hunt"
Step(t) {
    global steps
    steps .= t "|"
}
Go(vote, banner) {
    global now := 0, voteAt := vote, bannerAt := banner
    RoundBegunWait()
    return now
}
'''
body += "\n".join(parts) + "\n"
body += r'''
t := Go(-1, 3000)
Check("the blue map name at 3 s: teleport a second after it", t >= 4000 && t <= 4600, t)
Check("  the step says so", InStr(steps, "round to begin"), steps)
t := Go(2500, -1)
Check("the Start vote at 2.5 s: teleport then", t >= 2500 && t <= 3000, t)
t := Go(-1, -1)
Check("neither comes: teleports anyway after 6 s", t >= 6000 && t <= 6600, t)
t := Go(0, 0)
Check("the round had begun already: no wait", t <= 1200, t)
mapHow := "map banner"
t := Go(-1, -1)
Check("the blue name was read already (it's how the map was found): no wait", t = 0, t)
mapHow := "loading screen text", cfg["mode"] := "Fool's Hunt"
t := Go(-1, -1)
Check("Summer Hunt (countdown first): no wait", t = 0, t)
cfg["mode"] := "Portal", cfg["tpSpawn"] := 0
t := Go(-1, -1)
Check("Teleport to spawn off: no wait", t = 0, t)
FileAppend(fails ? "FAILED " fails "`n" : "ALL PASSED`n", "*", "UTF-8")
ExitApp fails ? 1 : 0
'''
open(sys.argv[1], "w", encoding="utf-8-sig").write(body.replace("global fails := 0,", f"global fails := {sf + len(missing)},", 1))
P
WINEDEBUG=-all timeout 90 xvfb-run -a wine "$AHK" /ErrorStdOut "Z:${T//\//\\}\\t.ahk" 2>&1 | grep -v "^X conn" | tr -d '\r'; [ "${PIPESTATUS[0]}" = 124 ] && echo "FAILED (timed out)"
rm -rf "$T"

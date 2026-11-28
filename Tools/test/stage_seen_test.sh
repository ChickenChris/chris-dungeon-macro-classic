#!/bin/bash
# The next Misty Tower floor seen as started. mmanimals 27-28 Nov (3.0.179 Classic): after a floor cleared and Next
# Floor, the next floor sometimes wasn't seen ("Still waiting for the stage after 30s" after 96 s, then "The map took
# over 2 minutes to load"): no units placed, the floor lost, the lobby and Roblox opened again, over and over. The
# map is known from the room panel and double-checked on the loading screen; its first look landed on the black
# between the results and the loading screen (no text), so the scenery pictures were searched over the whole game
# (seconds each, a scenery match doesn't even count for the double check): about 90 s, the vote and its Units button
# came and went meanwhile, and the round's other signs (yen, wave bar) moved in UPD 21.5. Now the double check is
# the loading screen's text and name pictures only, and stops once the stage shows. Lib\Engine.ahk LoadStage,
# MatchLoadingScreen. Wine
cd "$(dirname "$0")/../.."
AHK=/tmp/claude-0/-home-claude/cf9d9217-0cd8-5fd7-b7c3-bca236a851f1/scratchpad/ahkbin/AutoHotkey64.exe
R=""
T=$(mktemp -d)
python3 - "$T/t.ahk" "$(pwd)" <<'P'
import re, sys
root = sys.argv[2]
src = open(f"{root}/Lib/Engine.ahk", encoding="utf-8-sig").read()
missing = []
def fn(n):
    m = re.search(r"^" + n + r"\([^)\n]*\) \{.*?^\}", src, re.S | re.M)
    if not m:
        missing.append(n)
        return n + "(p*) => 0"
    return m.group(0)
body = r'''#Requires AutoHotkey v2.0
OnError((e, m) => (FileAppend("ERROR " e.Message " (line " e.Line ")`n", "*"), ExitApp(3)))
global fails := 0, logs := [], stageActive := false, cfg := Map("mode", "Misty Tower", "useBuild", 1, "build", [])
global curMap := "", curDepth := "", mapHow := "", prevDepth := "", lastMapRaw := "", played := false, wdRoundAt := 0
global pass := 0, shownFrom := 3, mapChecks := 0, mapChecksShown := 0, sceneryLooks := 0, lastResult := "", connDrop := false
WdNow() => A_TickCount
Check(name, ok, got := "") {
    global fails
    FileAppend((ok ? "PASS " : "FAIL ") name (ok ? "" : " (got " got ")") "`n", "*", "UTF-8")
    fails += !ok
}
FoolMode() => false
ICMode() => false
AddLog(t) => logs.Push(t)
Step(t) => 0
Snap() {                                ; one pass of the wait
    global pass
    pass++
}
Wait(ms) => 0
UpdateMapLabel() => 0
SaneDepth(d) => d
MatchLoadingScreen(scenery := true) {   ; the loading screen's text and name pictures, then scenery pictures (seconds)
    global mapChecks, mapChecksShown, sceneryLooks
    mapChecks++, mapChecksShown += pass >= shownFrom, sceneryLooks += scenery
    return ""
}
MapFromBanner() => ""
CheckConnection() => connDrop
SaveDebugShot(p*) => 0
BuildSteps() => 0
IsLoaded() => pass >= shownFrom
InStageWorld() => false
Det(k) => false
ScanRooms() => []
SpecialScreen() => false
PlayStage() {
    global played := true
}
''' + "\n".join(fn(n) for n in ["LoadStage"]) + r'''

; Misty Tower's next floor: the map known from the room panel, the loading screen's text not read
pass := 0, shownFrom := 3, mapChecks := 0, mapChecksShown := 0, sceneryLooks := 0, played := false
LoadStage("Misty Village")
Check("the next floor shows on the 3rd look: played there", played && pass = 3, "played " played ", pass " pass)
Check("  the map known: its double check never searches scenery pictures (90 s: the vote was missed)", sceneryLooks = 0, sceneryLooks)
Check("  and isn't run once the stage shows", mapChecksShown = 0, mapChecksShown " of " mapChecks)
Check("  run while the loading screen was up", mapChecks = 2, mapChecks)
pass := 0, shownFrom := 3, mapChecks := 0, sceneryLooks := 0, played := false
LoadStage("")
Check("the map not known: the loading screen and scenery looked at until the stage shows, as before", played && mapChecks >= 2 && sceneryLooks = mapChecks, mapChecks " / " sceneryLooks)
; the floor before was won; this one never seen (2 minutes, or Roblox dropped): its results mustn't count as that
; win (mmanimals 27 Nov: "Floor 34 cleared, up to Floor 35" for a floor lost with nothing placed, no Next Floor
; there, the lobby, 4 minutes of nothing and Roblox opened again)
pass := 0, shownFrom := 99, lastResult := "win", connDrop := true, played := false
LoadStage("Misty Village")
Check("a new floor loading: the last floor's win is over (its results are read afresh)", !played && lastResult = "", lastResult)
connDrop := false
FileAppend(fails ? "FAILED " fails "`n" : "ALL PASSED`n", "*", "UTF-8")
ExitApp fails ? 1 : 0
'''
if missing:
    body = body.replace("ExitApp fails ? 1 : 0", 'FileAppend("FAIL not defined: ' + ", ".join(missing) + '`n", "*")\nExitApp 1')
open(sys.argv[1], "w", encoding="utf-8-sig").write(body)
P
OUT=$(WINEDEBUG=-all timeout 90 xvfb-run -a wine "$AHK" /ErrorStdOut "Z:${T//\//\\}\\t.ahk" 2>&1 | grep -v "^X conn" | tr -d '\r')
rm -rf "$T"
if echo "$R" | grep -q "^FAIL"; then echo "$OUT" | grep -v "ALL PASSED"; echo "FAILED (static)"; else echo "$OUT"; fi

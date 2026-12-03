#!/bin/bash
# Your private server link is always opened as you wrote it (in the browser, which signs Roblox in with your
# browser's account). 3.2.182 also opened its Roblox app link (roblox://navigation/share_links...) and the
# Roblox app signs in on its own: kisurri 3 Dec, after a lost connection it opened on Roblox's sign-in page
# (2.5 minutes stuck) and once as another account (level 1) in a public server; Ray 3 Dec: it did nothing.
# If the browser asks "Open Roblox?", the log says to tick Always allow once (the macro can't click the browser).
# Lib\Engine.ahk Launch. Wine
cd "$(dirname "$0")/../.."
AHK=/tmp/claude-0/-home-claude/cf9d9217-0cd8-5fd7-b7c3-bca236a851f1/scratchpad/ahkbin/AutoHotkey64.exe
T=$(mktemp -d)
python3 - "$T" "$(pwd)" <<'P'
import re, sys
T, root = sys.argv[1], sys.argv[2]
eng = open(f"{root}/Lib/Engine.ahk", encoding="utf-8-sig").read()
gone = "PsDeepLink" not in eng
def fn(name, dflt):
    m = re.search(r"^" + name + r"\(.*?\) \{.*?^\}", eng, re.S | re.M) or re.search(r"^" + name + r"\(.*?\) =>.*$", eng, re.M)
    return m.group(0) if m else dflt
body = r'''#Requires AutoHotkey v2.0
#Warn VarUnset, StdOut
OnError((e, m) => (FileAppend("ERROR " e.Message " (line " e.Line ")`n", "*"), ExitApp(3)))
global fails := 0, lg := "", ran := "", cfg := Map("psLink", ""), AA_PLACE_ID := 8304191830
Check(name, ok, got := "") {
    global fails
    FileAppend((ok ? "PASS " : "FAIL ") name (ok ? "" : " (got " got ")") "`n", "*", "UTF-8")
    fails += !ok
}
AddLog(t) {
    global lg
    lg .= t "|"
}
Run(target, p*) {
    global ran
    ran := target
}
''' + fn("Launch", "Launch(p*) => 0") + r'''

share := "https://www.roblox.com/share?code=abc123def456&type=Server"
cfg["psLink"] := " " share " "
Launch(1)
Check("1st try: the link as you wrote it", ran = share, ran)
lg := ""
Launch(2)
Check("2nd try: the link as you wrote it again, not a Roblox app link", ran = share, ran)
Check("  the log tells you to let your browser open Roblox (Always allow)", InStr(lg, "Always allow"), lg)
Check("  nothing about opening it without the browser", !InStr(lg, "without the browser"), lg)
Launch(3), Launch(4), Launch(5)
Check("every try after: the link as you wrote it", ran = share, ran)
old := "https://www.roblox.com/games/8304191830/Anime-Adventures?privateServerLinkCode=12345678901234567890123456789012"
cfg["psLink"] := old
Launch(2)
Check("an old privateServerLinkCode link: opened as it is", ran = old, ran)
cfg["psLink"] := "roblox://placeId=8304191830"
Launch(1)
Check("a roblox:// link of your own: opened as it is", ran = "roblox://placeId=8304191830", ran)

cfg["psLink"] := ""
Launch(1)
Check("no link: a public server", ran = "roblox://experiences/start?placeId=8304191830", ran)
Launch(2)
Check("no link, 2nd try: the other format", ran = "roblox://placeId=8304191830", ran)
Check("the Roblox app link maker is gone from the macro", GONE)
FileAppend(fails ? "FAILED " fails "`n" : "ALL PASSED`n", "*")
ExitApp(fails ? 1 : 0)
'''
body = body.replace("GONE", "true" if gone else "false")
open(T + "/t.ahk", "w", encoding="utf-8-sig").write(body)
P
WINEDEBUG=-all timeout 90 xvfb-run -a wine "$AHK" /ErrorStdOut "Z:${T//\//\\}\\t.ahk" 2>&1 | grep -v "^X conn" | tr -d '\r'; [ "${PIPESTATUS[0]}" = 124 ] && echo "FAILED (timed out)"
rm -rf "$T"

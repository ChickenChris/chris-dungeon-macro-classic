#!/bin/bash
# Your private server link opens Roblox itself, without the browser (kazuya 30 Nov: after a disconnect in
# Misty Village the macro reopened his private server link and it never got back: a web link opens the
# browser first, which can ask "Open Roblox?" and wait there). A private server web link has a Roblox app
# link that does the same: roblox.com/share?code=X&type=Server is roblox://navigation/share_links?code=X&type=Server,
# and the older roblox.com/games/ID/..?privateServerLinkCode=X is roblox://experiences/start?placeId=ID&linkCode=X.
# The first try opens the link as it's written (Ray 3 Dec: the app link did nothing on his PC), the next the
# app link, and so on.
# Lib\Engine.ahk PsDeepLink, Launch. Wine
cd "$(dirname "$0")/../.."
AHK=/tmp/claude-0/-home-claude/cf9d9217-0cd8-5fd7-b7c3-bca236a851f1/scratchpad/ahkbin/AutoHotkey64.exe
T=$(mktemp -d)
python3 - "$T" "$(pwd)" <<'P'
import re, sys
T, root = sys.argv[1], sys.argv[2]
eng = open(f"{root}/Lib/Engine.ahk", encoding="utf-8-sig").read()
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
''' + fn("PsDeepLink", "PsDeepLink(p*) => \"missing\"") + "\n" + fn("Launch", "Launch(p*) => 0") + r'''

share := "https://www.roblox.com/share?code=ce65b2c80e8dae48866fe2f919966557&type=Server"
app := "roblox://navigation/share_links?code=ce65b2c80e8dae48866fe2f919966557&type=Server"
Check("a share link: its Roblox app link", PsDeepLink(share) = app, PsDeepLink(share))
Check("type before code", PsDeepLink("https://www.roblox.com/share?type=Server&code=abc123") = "roblox://navigation/share_links?code=abc123&type=Server", PsDeepLink("https://www.roblox.com/share?type=Server&code=abc123"))
Check("pasted without https://www.", PsDeepLink("roblox.com/share?code=abc123&type=Server") = "roblox://navigation/share_links?code=abc123&type=Server", PsDeepLink("roblox.com/share?code=abc123&type=Server"))
old := "https://www.roblox.com/games/8304191830/Anime-Adventures?privateServerLinkCode=12345678901234567890123456789012"
Check("an old privateServerLinkCode link", PsDeepLink(old) = "roblox://experiences/start?placeId=8304191830&linkCode=12345678901234567890123456789012", PsDeepLink(old))
Check("already a roblox:// link: left alone", PsDeepLink("roblox://navigation/share_links?code=abc&type=Server") = "", PsDeepLink("roblox://navigation/share_links?code=abc&type=Server"))
Check("a friend invite share link: left alone", PsDeepLink("https://www.roblox.com/share?code=abc&type=ExperienceInvite") = "", PsDeepLink("https://www.roblox.com/share?code=abc&type=ExperienceInvite"))
Check("not a link: left alone", PsDeepLink("my server") = "", PsDeepLink("my server"))
Check("someone else's site: left alone", PsDeepLink("https://evil.example/share?code=abc&type=Server") = "", PsDeepLink("https://evil.example/share?code=abc&type=Server"))

cfg["psLink"] := " " share " "
; Ray 3 Dec (3.2.183): the app link did nothing on his PC ("Nothing happened"), 2 minutes lost until he paused.
; The link as you wrote it first, as before; the app link on the next try
Launch(1)
Check("1st try: the link as you wrote it (as before)", ran = share, ran)
Check("the log says the browser", InStr(lg, "browser"), lg)
lg := ""
Launch(2)
Check("2nd try: the Roblox app link, no browser", ran = app, ran)
Check("the log says so", InStr(lg, "without the browser"), lg)
Launch(3)
Check("3rd try: the link as you wrote it again", ran = share, ran)

cfg["psLink"] := "roblox://placeId=8304191830"
Launch(1)
Check("a roblox:// link of your own: opened as it is", ran = "roblox://placeId=8304191830", ran)

cfg["psLink"] := ""
Launch(1)
Check("no link: a public server", ran = "roblox://experiences/start?placeId=8304191830", ran)
Launch(2)
Check("no link, 2nd try: the other format", ran = "roblox://placeId=8304191830", ran)
FileAppend(fails ? "FAILED " fails "`n" : "ALL PASSED`n", "*")
ExitApp(fails ? 1 : 0)
'''
open(T + "/t.ahk", "w", encoding="utf-8-sig").write(body)
P
WINEDEBUG=-all timeout 90 xvfb-run -a wine "$AHK" /ErrorStdOut "Z:${T//\//\\}\\t.ahk" 2>&1 | grep -v "^X conn" | tr -d '\r'; [ "${PIPESTATUS[0]}" = 124 ] && echo "FAILED (timed out)"
rm -rf "$T"

#!/bin/bash
# A unit that takes more room, like a farm (Chris 30 Nov: "farms like bulma are placed a bit further away as
# she takes more space?"). Its slot's "More room" switch on the Units page: the macro keeps the other units
# 40 px from it (22 px between two normal units), and doesn't put it within 40 px of any unit either.
# The spots are in a row 30 px apart. Lib\Engine.ahk NextToUnit, FarmSlot, PlaceSlot. The game is faked. Wine
cd "$(dirname "$0")/../.."
AHK=/tmp/claude-0/-home-claude/cf9d9217-0cd8-5fd7-b7c3-bca236a851f1/scratchpad/ahkbin/AutoHotkey64.exe
T=$(mktemp -d)
python3 - "$T/t.ahk" "$(pwd)" <<'P'
import re, sys
root = sys.argv[2]
src = open(f"{root}/Lib/Engine.ahk", encoding="utf-8-sig").read()
missing = []
def fn(n):
    m = re.search(r"^" + n + r"\([^)\n]*\) \{.*?^\}", src, re.S | re.M) or re.search(r"^" + n + r"\([^)\n]*\) => .*$", src, re.M)
    if m:
        return m.group(0)
    missing.append(n)
    return n + '(p*) => 0'
parts = [fn(n) for n in ["PlaceSlot", "PlaceSlotAt", "NextToUnit", "FarmSlot"]]
# the switch is saved with the slot (Settings\config.ini [SlotN] Farm=1), in teams and copies too, and the
# window's click is taken
src = open(f"{root}/Chris's Dungeon Macro.ahk", encoding="utf-8-sig").read()
parts += [fn(n) for n in ["CopySlots", "ReadSlots", "WriteSlots", "ClampInt"]]
sf = 0
def static(name, ok):
    global sf
    print(("PASS " if ok else "FAIL ") + name)
    sf += not ok
m = re.search(r'case "slot":.*?IndexOf\((\[[^\]]*\]), prop\)', src, re.S)
static("the window's slot click takes farm", bool(m) and '"farm"' in m.group(1))
m = re.search(r'"slots", \[(.*?)\]', src, re.S)
static("new slots start with farm 0", bool(m) and m.group(1).count("farm: 0") == 6)
if missing:
    print("FAIL not defined: " + ", ".join(missing))
body = r'''#Requires AutoHotkey v2.0
#Warn VarUnset, StdOut
OnError((e, m) => (FileAppend("ERROR " e.Message " (line " e.Line ")`n", "*"), ExitApp(3)))
global fails := 0, now := 0, placedUnits := [], goodSpots := Map(), slotStops := Map(), slotCap := Map()
global walkedHere := false, curMap := "Test", logs := []
global cfg := Map("slots", [{on: 1, count: 2, hill: 0, farm: 0}, {on: 1, count: 2, hill: 0, farm: 0}])
HillSlot(n) => false
HillPoints(n) => []
TickNow() => now
Check(name, ok, got := "") {
    global fails
    FileAppend((ok ? "PASS " : "FAIL ") name (ok ? "" : " (got " got ")") "`n", "*", "UTF-8")
    fails += !ok
}
SlotRoom(n, need) => need
SlotReady(n) => true
EnoughYen(n) => true
SlotCost(n) => 100
ReadYen() => 100000
CountPlaced(n) => 0
CapKey(n) => n
StageOver() => false
Step(t) => 0
AddLog(t) => logs.Push(t)
LearnSpot(n, p) => 0
TakeUnseen(n) => []
UpgradePass(p*) => 0
GoToSpot(p*) => 0
BuffTick() => 0
Wait(ms) {
    global now
    now += ms
}
TryPlace(x, y, n) => true
'''
body += "\n".join(parts) + "\n"
body += r'''
pts := []
loop 10
    pts.Push({x: 10 + A_Index * 30, y: 300})
Xs() {
    s := ""
    for u in placedUnits
        s .= (s = "" ? "" : ",") u.x
    return s
}
Run2(farm1, farm2) {
    global placedUnits
    placedUnits := []
    cfg["slots"][1].farm := farm1, cfg["slots"][2].farm := farm2
    ctx := {lv: [6, 3, 6], pts: pts, used: Map(), fails: Map(), cursor: 1, build: false, over: false}
    PlaceSlot(ctx, 1, 2)
    PlaceSlot(ctx, 2, 2)
    return Xs()
}
Check("no farm: side by side, 30 px apart", Run2(0, 0) = "40,70,100,130", Xs())
Check("slot 1 a farm: 60 px from it, slot 2 too", Run2(1, 0) = "40,100,160,190", Xs())
Check("slot 2 a farm: not next to slot 1, nor to each other", Run2(0, 1) = "40,70,130,190", Xs())
cfg["slots"][1].DeleteProp("farm")
Check("a slot saved before the switch: a normal unit", FarmSlot(1) = false && FarmSlot(0) = false && FarmSlot(7) = false, FarmSlot(1))
placedUnits := [{x: 100, y: 100, slot: 2}]
cfg["slots"][2].farm := 1
Check("39 px from a farm: too close", NextToUnit(139, 100, 1), "free")
Check("41 px from a farm: fine", !NextToUnit(141, 100, 1), "too close")
Check("a farm placed: kept clear even with no slot given", NextToUnit(125, 100), "free")
placedUnits := [{x: 100, y: 100, slot: 1}]
Check("two normal units: 22 px, as before", !NextToUnit(125, 100, 1) && NextToUnit(120, 100, 1) && !NextToUnit(125, 100), "wrong")
global iniData := Map(), cfgFile := "config.ini"
IniRead(file, sec, key, dflt := "") => iniData.Has(sec "|" key) ? iniData[sec "|" key] : dflt
class FakeIni {
    Set(sec, key, v) => iniData[sec "|" key] := v
}
six := []
loop 6
    six.Push({on: 1, count: 2, prio: A_Index, up: 1, limit: 0, hill: 0, farm: A_Index = 3 ? 1 : 0})
Check("a copy keeps the switch", CopySlots(six)[3].farm = 1 && CopySlots(six)[1].farm = 0, CopySlots(six)[3].farm)
old := CopySlots(six)
for s in old
    s.DeleteProp("farm")
Check("a slot from before the switch: off", CopySlots(old)[3].HasOwnProp("farm") && CopySlots(old)[3].farm = 0, "no farm")
WriteSlots(FakeIni(), "Slot", six)
Check("saved: [Slot3] Farm=1", iniData.Get("Slot3|Farm", "") = 1 && iniData.Get("Slot1|Farm", "") = 0, iniData.Get("Slot3|Farm", "none"))
back := ReadSlots("Slot", old, 6)
Check("read back: slot 3 a farm", back[3].farm = 1 && back[1].farm = 0, back[3].farm)
iniData["Slot2|Farm"] := "x"
Check("a bad value: off", ReadSlots("Slot", old, 6)[2].farm = 0, ReadSlots("Slot", old, 6)[2].farm)
FileAppend(fails ? "FAILED " fails "`n" : "ALL PASSED`n", "*", "UTF-8")
ExitApp fails ? 1 : 0
'''
open(sys.argv[1], "w", encoding="utf-8-sig").write(body.replace("global fails := 0,", f"global fails := {sf + len(missing)},", 1))
P
WINEDEBUG=-all timeout 90 xvfb-run -a wine "$AHK" /ErrorStdOut "Z:${T//\//\\}\\t.ahk" 2>&1 | grep -v "^X conn" | tr -d '\r'; [ "${PIPESTATUS[0]}" = 124 ] && echo "FAILED (timed out)"
rm -rf "$T"

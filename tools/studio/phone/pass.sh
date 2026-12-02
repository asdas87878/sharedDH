#!/bin/sh
# pass.sh <W> <H> <SL> <SR> <SB> <scale> <tag>: from Edit, play, sweep the states, stop, reset
ID=${STUDIO_ID:?set STUDIO_ID (list_roblox_studios)}
M="python tools/studio/phone/mcp.py $ID"
T=$7; O=work/phone/$T; mkdir -p $O
sed -e "s/__W__/$1/;s/__H__/$2/;s/__SL__/$3/;s/__SR__/$4/;s/__SB__/$5/;s/__SCALE__/$6/g" tools/studio/phone/sim.luau > $O/sim.luau
$M play; sleep 14
$M lua tools/studio/phone/ride_install.luau Server; $M lua tools/studio/phone/ui_install.luau
shot() { $M lua $O/sim.luau >/dev/null; sleep 1; echo "=== $1" >> $O/report.txt; $M lua tools/studio/phone/measure.luau >> $O/report.txt; $M capture $O/$1.png >/dev/null; }
: > $O/report.txt
shot dock
for p in ${PAGES:-Shop Index Sell Auras Sub Fuse Deposit}; do
  printf 'workspace:SetAttribute("ZZUi", "page|%s") task.wait(1.5) return "ok"' $p > $O/open.luau; $M lua $O/open.luau >/dev/null
  shot page_$p
  printf 'workspace:SetAttribute("ZZUi", "page|none") task.wait(1) return "ok"' > $O/open.luau; $M lua $O/open.luau >/dev/null
done
$M lua tools/studio/phone/ride_go.luau Server; sleep 2
shot ride
$M lua tools/studio/phone/home.luau Server; sleep 1
shot home
$M stop; sleep 4; $M reset

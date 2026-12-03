#!/bin/sh
# news_dock.sh TAG: the Secret news line measured on the dock, on an 844x390 phone in layouts 0-3 (Play running,
# secret_check.py's scripts in; the catch card and its dim hidden). Reports: work/secret/TAG_L<n>_spawn|tamed.txt
M="python tools/studio/phone/mcp.py $STUDIO_ID"; O=work/secret; mkdir -p $O; T=$1
SPAWN='<font color="#FFD650">SECRET!</font> A Phantom Whale swims in BONE GRAVEYARD'
TAMED='Abcdefghijklmnopqrst tamed the <font color="#FFD650">Secret</font> Phantom Whale!'
for L in ${LAYOUTS:-0 1 2 3}; do
  S=1; if [ $L = 1 ] || [ $L = 3 ]; then S=0.8; fi
  printf 'workspace:SetAttribute("PhoneLayout", %s) return "L"' $L > $O/setL.luau; $M lua $O/setL.luau Server >/dev/null
  sleep 1
  sed -e "s/__W__/844/;s/__H__/390/;s/__SL__/47/;s/__SR__/47/;s/__SB__/21/;s/__SCALE__/$S/g" tools/studio/phone/sim.luau > $O/sim.luau
  $M lua $O/sim.luau >/dev/null; $M lua tools/studio/phone/hide_windows.luau >/dev/null
  for K in spawn tamed; do
    if [ $K = spawn ]; then X=$SPAWN; else X=$TAMED; fi
    python tools/studio/secret_check.py do show "$X~16" >/dev/null
    { echo "=== $T L$L $K"; python tools/studio/secret_check.py do rect; $M lua tools/studio/phone/measure.luau; } > $O/${T}_L${L}_$K.txt
    sleep 6
  done
done

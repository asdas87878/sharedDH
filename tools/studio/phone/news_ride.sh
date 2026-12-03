#!/bin/sh
# news_ride.sh TAG ID: the Secret news line measured mid-ride on an 844x390 phone (Play running, secret_check.py's
# scripts and ride_install.luau in). Per layout a fresh ride on fish ID, then ONE client call: wait for Riding, the
# phone view, the line shown, measured 0.8 s later, the State before, then and after (a report not Riding throughout
# is no good: a ride that ends brings up windows that hold the line). Reports: work/secret/TAG_L<n>.txt
M="python tools/studio/phone/mcp.py $STUDIO_ID"; O=work/secret; mkdir -p $O; T=$1; F=${2:-Clownfish}
TEXT='<font color=\"#FFD650\">SECRET!</font> A Phantom Whale swims in BONE GRAVEYARD'
for L in ${LAYOUTS:-0 1 2 3}; do
  S=1; if [ $L = 1 ] || [ $L = 3 ]; then S=0.8; fi
  printf 'workspace:SetAttribute("PhoneLayout", %s) local RS = game:GetService("ReplicatedStorage") RS:SetAttribute("ZZRide", nil) task.wait() RS:SetAttribute("ZZRide", "%s") return "go"' $L "$F" > $O/go.luau
  {
    echo 'local P = game.Players.LocalPlayer'
    echo 'for _ = 1, 40 do if P:GetAttribute("State") == "Riding" then break end task.wait(0.1) end'
    echo 'local before = tostring(P:GetAttribute("State"))'
    echo 'task.wait(0.3)'
    echo 'local simR = (function()'
    sed -e "s/__W__/844/;s/__H__/390/;s/__SL__/47/;s/__SR__/47/;s/__SB__/21/;s/__SCALE__/$S/g" tools/studio/phone/sim.luau
    echo 'end)()'
    printf 'workspace:SetAttribute("SCDo", "show|%s~16|" .. os.clock())\n' "$TEXT"
    echo 'task.wait(0.8)'
    echo 'local mid = tostring(P:GetAttribute("State"))'
    echo 'local measR = (function()'
    cat tools/studio/phone/measure.luau
    echo 'end)()'
    echo 'return "state " .. before .. " / " .. mid .. " / " .. tostring(P:GetAttribute("State")) .. "\n" .. measR'
  } > $O/ridem.luau
  $M lua $O/go.luau Server >/dev/null
  { echo "=== $T L$L $F"; $M lua $O/ridem.luau; } > $O/${T}_L$L.txt
  sleep 3
done

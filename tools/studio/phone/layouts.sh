#!/bin/sh
# layouts.sh: one pass per phone layout (Config.Phone.Layout 0-3, set through workspace PhoneLayout in Edit)
ID=${STUDIO_ID:?set STUDIO_ID (list_roblox_studios)}
M="python tools/studio/phone/mcp.py $ID"; mkdir -p work/phone
for L in ${LAYOUTS:-0 1 2 3}; do
  S=1; if [ $L = 1 ] || [ $L = 3 ]; then S=0.8; fi
  printf 'workspace:SetAttribute("PhoneLayout", %s) return workspace:GetAttribute("PhoneLayout")' $L > work/phone/setL.luau
  $M lua work/phone/setL.luau Edit
  rm -rf work/phone/L$L
  PAGES="Shop Index Sell" sh tools/studio/phone/pass.sh 844 390 47 47 21 $S L$L
  sleep 3
done
printf 'workspace:SetAttribute("PhoneLayout", nil) workspace:SetAttribute("HudTouch", nil) workspace:SetAttribute("PanelPhone", nil) workspace:SetAttribute("PhoneSafe", nil) return "cleared"' > work/phone/setL.luau
$M lua work/phone/setL.luau Edit

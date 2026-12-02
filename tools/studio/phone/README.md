# Phone check (docs/design/phone-layout.md)

Draws a phone inside Studio's window and measures our screens on it. Run from the repo root, Studio in Edit, with
`STUDIO_ID` set (the connector's `list_roblox_studios`). Results go to `work/phone/<tag>/` (report.txt and one PNG per
shot). Each pass plays, then stops and resets the mouse and camera; it never saves the place.

- `sh tools/studio/phone/pass.sh W H SL SR SB SCALE TAG`: one pass at a W x H phone with side and bottom safe margins
  (SL, SR, SB) and the HUD scale it would have; shoots the dock, each dock window (`PAGES="Shop Index"` for fewer) and a ride.
- `sh tools/studio/phone/layouts.sh`: one 844 x 390 pass per `Config.Phone.Layout` (set through the workspace attribute
  `PhoneLayout`; `LAYOUTS="1 3"` for some), then clears the test attributes.
- `python tools/studio/phone/compare.py out.png dock,page_Shop work/phone/L0:0 work/phone/L1:1 ...`: a sheet, one row
  per pass, cropped to the phone's outline.
- `sim.luau` (the phone box, stand-ins for Roblox's top bar, jump button and thumbstick), `measure.luau` (boxes, overlaps,
  words over words), `ride_install.luau` / `ui_install.luau` (Play-time helpers: ride a fish, open a window by attribute),
  `hopcheck.luau` (the tags against HOP while riding), `mcp.py` (talks to Studio's MCP directly).

Limits: tags and rings follow the fish on Studio's whole window, so their place on the phone is not a real phone's.

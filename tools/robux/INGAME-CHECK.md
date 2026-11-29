# In-game purchase check (Boss, 2026-11-26, by reading code; no Studio playtest, Hugo tests)

- Shop buy button: `src/client/UI/ShopScreen.luau:300-327` picks `PromptGamePassPurchase` for Kind "Pass", `PromptProductPurchase` for products, `PromptOnce` through the server for Once offers (Great White Pack); nothing is prompted while `Products.onSale` is false (Id 0 or Hidden).
- One `ProcessReceipt`: `src/server/Services/PurchaseService.luau:311` (the only assignment in `src/`); failed grants or saves return `NotProcessedYet` (`:83`, `:240`).
- Passes: owned on join through `UserOwnsGamePassAsync` with pcall and 4 tries (`:246-268`), live through `PromptGamePassPurchaseFinished` (`:291`); both call `PackService.pass`, which sets `PassDoubleOxygen`, read by `PackService.oxygenMult` (x2).
- Claim x3: `OfflineService.OpenTriple` -> `openPrompt` with a saved reservation (`PurchaseService.Init`); its button shows once `Products.Triple.Id` is real.
- Double Luck and Exclusive stay hidden and are not created (no buyer benefit defined).
- Icons: `tools/robux/icons/sheet.png` (15 icons, 512x512, looked at).

## Robux upgrades (paid-upgrade, 2026-11-29, by code and offline checks; not played in Studio)

- The purple block on your own seahorse and tank signs: `src/client/UI/UpgradeSign.luau` `pressRobux` sends Purchase "PromptUpgrade", kind (SOON locally while that level's product Id is 0); "..." while the ask or its prompt is open (`PackPendingUpgrade<kind>`); the server's no for a moment (SOON, MAX, WAIT).
- Server: `PurchaseService` `promptUpgrade` picks `Products.upgrade(kind, level + 1)` from the server's level, reserves a hold (`PackService.reserve` with the product Id and `Config.PaidUpgrade.Hold`), then the same `openPrompt` as the Great White Pack. Cancel ends the hold (`PromptProductPurchaseFinished`).
- Receipt: `GIVES.Seahorse` / `GIVES.Plot` -> `giveUpgrade`: one level up (`TrainService.paidUp`, `AquariumService.paidStage`, the same level-up code as cash), or at the top the level's cash price as coins; the hold ends only for its own product. Parts needed on: Trainer/Tank and Packs.
- Cash race: `TrainService` upgrade and `AquariumService` upgrade refuse with "Buying" while `PackService.upgradeHeld`.
- Offline: `lune run tools/robux/upgrade_test.luau <place>`: 36 passed (purchase, cash race, second ask, duplicate receipt, cancel, rejoin before and after the prompt opened, hold expiry and late receipt, receipt with no hold, top level, off sale, no Id, tank). `pending_test.luau` 29 and `tools/offline/offline_test.luau` 131 still pass.

# Set up the Ride a Fish Robux catalog

Run from the checkout that will be published. Python 3.10+ on Linux is enough. The tool uses the standard library HTTP client.

```sh
python3 tools/robux/setup.py --dry-run
```

Dry run prints the offer, price, icon, and the conditions for creating or reusing it. It makes zero HTTP requests and writes no files. With no universe file it prints the URL template. It cannot tell which offers already exist in Roblox without reading the live catalog. A plain invocation also defaults to dry run.

## Only the Robux upgrades

The seahorse levels (11 products, `UpSeahorse2` to `UpSeahorse12`) and the tank stages (5, `UpTank1` to `UpTank5`) are
`Products.Upgrades`. `--only` limits any mode to them and leaves every other offer, and Claim x3's retired IDs, alone:

```sh
python3 tools/robux/setup.py --dry-run --only upgrades   # or --only seahorse / --only tank
python3 tools/robux/setup.py --apply --only upgrades     # stage the 16 off sale, write their IDs into Products.luau
# publish the game with those IDs, then
python3 tools/robux/setup.py --activate --only upgrades  # put only those 16 on sale
```

Their prices are `Config.Train.Robux` and `Config.PlotUpgrades.Robux`, written into each offer (`test_setup.py` checks
they agree). Icons: `tools/robux/icons/Up*.png`, drawn by `python3 tools/robux/upgrade_icons.py` (sheet:
`icons/upgrade-sheet.png`). An unscoped `--activate` now also needs the 16 staged, since it checks every offer.

Staged off sale 2026-11-29, IDs in `Products.luau`. One leftover: product **3737503775** ("Upgrade Tank: Stage 1") was
half-made by an HTTP 500 on create: no price, and Roblox refuses every update to it (`UnsupportedDeveloperProductUpdate`),
including a rename. It stays off sale and nothing in the game points to it. Never use it. Because it holds that name, the
five tank products are named "Upgrade Tank: Stage N of 5".

## Only the new packs

The pack lineup after the live Great White Pack (Hugo, 2026-11-29): `Xiphactinus` 79, `Kraken` 149, `Devourer` 199 Robux.
`--only packs` picks exactly these three by Key, so the live Great White Pack (3736313285) and every other offer are left
alone. Their Ids are 0 until staged, and while 0 the Shop does not show them.

```sh
python3 tools/robux/setup.py --dry-run --only packs    # the plan, kept in tools/robux/dry-run-packs.txt
python3 tools/robux/setup.py --apply --only packs      # create the 3 off sale, write their IDs into Products.luau
# publish the game with those IDs, then
python3 tools/robux/setup.py --activate --only packs   # put only those 3 on sale
```

Icons: `tools/robux/icons/{Xiphactinus,Kraken,Devourer}.png`, drawn by `python3 tools/robux/pack_icons.py` (sheet:
`icons/pack-sheet.png`). Keep them **unlisted** in Creator Hub's Shop, as the Great White Pack. An unscoped `--activate`
now also needs these three staged.

Done 2026-11-29: created new (no name matched), Xiphactinus **3737614150**, Kraken **3737614156**, Devourer **3737614169**;
published 18:26:43 UTC, then put on sale. The catalog is now 34 developer products, 33 on sale (3737503775 stays off).

## Stage, publish, then activate

1. In Creator Hub, create an API key under the account that manages Ride a Fish. Restrict it to the published Ride a Fish experience and grant `developer-product:read`, `developer-product:write`, `game-pass:read`, and `game-pass:write`. [API key setup](https://create.roblox.com/docs/cloud/auth/api-keys) · [Scopes](https://create.roblox.com/docs/cloud/reference/scopes)
2. Save just the API key in `~/.config/ride-a-fish/roblox-key` with mode `600`. Save the experience's numeric **universe ID** in `~/.config/ride-a-fish/universe-id`. Creator Hub's experience menu has **Copy Universe ID**. [Find an experience ID](https://create.roblox.com/docs/cloud/guides/instance)
3. Run `python3 tools/robux/setup.py --apply` to set up the offers **off sale**. This also turns matched offers off if they are already on sale. Review the IDs with `git diff -- src/shared/Products.luau`.
4. Keep Great White Pack and Claim x3 **unlisted** in Creator Hub → Monetization → Shop. Publish the game with the populated IDs and the purchase handlers from this branch. Confirm the updated build is in service before enabling sales.
5. Run `python3 tools/robux/setup.py --activate` to enable sales. This checks all local IDs and staged offer settings before issuing any sale changes. Publishing is a separate step that the tool relies on the operator to verify.

Staging creates or reuses 14 developer products and one pass. It includes Claim x3 from the Welcome Back window. Double Luck is deferred pending a defined buyer benefit, a price, and the required odds disclosures and eligibility checks. [Paid random items policy](https://create.roblox.com/docs/production/monetization/paid-random-items)

Staging matches existing offers by ID and name, or by a unique case-insensitive name within the same universe and offer type. It sets base prices, disables managed pricing, and uploads the matching 512×512 PNG for each new offer and each reused offer that has no icon. Use `--apply --replace-icons` to replace icons on reused offers. Activation changes sale status only. Creator Hub controls external storefront listing separately. [Developer product sales](https://create.roblox.com/docs/production/monetization/developer-products#enable-external-sales)

Staging sets any earlier Roblox product named `Claim x3` off sale and saves its ID under `Products.TripleRetiredIds`. It stages the replacement under the Roblox title `Claim x3 (Welcome Back)` at 29 Robux so an earlier receipt cannot redeem a new reservation. If an older product was renamed, add its ID to `Products.TripleRetiredIds` before staging. Retired IDs still accept valid receipts.

Great White Pack and Claim x3 save a reservation before the prompt. A player who leaves before it opens can retry on rejoin. An opened prompt stays pending until a cancellation or receipt arrives. Claim x3 still allows the free reward after the hold timer. A late receipt for a matching reservation then pays the reserved bonus. A valid receipt without a matching reservation saves a prepaid x3 claim, redeemable using **Claim x3 (prepaid)** in the Welcome Back window.

Staging records Roblox IDs in `Products.luau` once the full run succeeds. If staging or activation stops after an API write, check Creator Hub and rerun the same command from the same checkout. Reconciliation reads every page before issuing any write and refuses ambiguous name matches or a configured ID that belongs to another offer. To resolve a duplicate name, fill in the intended ID from Creator Hub before rerunning.

## Open Cloud contract

The base URL is `https://apis.roblox.com` and the key goes in the `x-api-key` header.

| Offer type | Base path |
| --- | --- |
| Developer product | `/developer-products/v2/universes/{universeId}/developer-products` |
| Game pass | `/game-passes/v1/universes/{universeId}/game-passes` |

List with `GET {base}/creator` and follow `nextPageToken` using the `pageToken` query parameter. Create with `POST {base}` and update with `PATCH {base}/{id}`. POST returns `productId` or `gamePassId`. PATCH succeeds with HTTP 204. Writes use separate `multipart/form-data` fields `name`, `description`, `price`, `isForSale`, `isManagedPricingEnabled` and, for an icon upload, the binary `imageFile` part. [Developer Products API](https://create.roblox.com/docs/cloud/reference/features/developer-products.md) · [Game Passes API](https://create.roblox.com/docs/cloud/reference/features/game-passes.md)

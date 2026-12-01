"""Offline staging and activation regression checks."""

from contextlib import redirect_stdout
from io import StringIO
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import setup


class FakeCloud:
    universe = "123"

    def __init__(self):
        self.items = {kind: {} for kind in setup.API}
        self.writes = []

    def catalog(self, kind):
        return list(self.items[kind].values())

    def request(self, method, path, fields, icon=None):
        self.writes.append((method, fields.copy(), icon))
        kind = next(kind for kind in setup.API if path.startswith(setup.endpoint(kind, self.universe)))
        _, _, id_field, icon_field = setup.API[kind]
        items = self.items[kind]
        if method == "POST":
            offer_id = len(items) + 101
            items[offer_id] = {id_field: offer_id}
        else:
            offer_id = int(path.rsplit("/", 1)[1])
        offer = items[offer_id]
        for field, value in fields.items():
            if field == "price":
                offer["priceInformation"] = {"defaultPriceInRobux": int(value)}
            elif field in {"isForSale", "isManagedPricingEnabled"}:
                offer[field] = value == "true"
            else:
                offer[field] = value
        if icon is not None:
            offer[icon_field] = 999
        return offer if method == "POST" else {}


def unstaged():
    """Products.luau as before any staging: every offer's Id 0 (the file has the live IDs since 2026-11-26)."""
    source = setup.PRODUCTS.read_text(encoding="utf-8")
    offers, _ = setup.load_offers(source)
    for offer in sorted(offers, key=lambda offer: offer.id_span[0], reverse=True):
        start, end = offer.id_span
        source = source[:start] + "0" + source[end:]
    return source


class CatalogTest(unittest.TestCase):
    def test_stage_publish_activate(self):
        source = unstaged()
        offers, _ = setup.load_offers(source)
        cloud = FakeCloud()
        starter = offers[0]
        route = setup.endpoint(starter.kind, cloud.universe)
        cloud.request("POST", route, {"name": starter.name, "isForSale": "true"}, starter.icon)
        cloud.writes.clear()
        known_retired, _ = setup.retired_config(source)
        plan, retired = setup.reconcile(offers, cloud, known_retired, staging=True)
        with redirect_stdout(StringIO()):
            ids = setup.stage(cloud, plan, retired, replace_icons=False)
        self.assertEqual(len(ids), len(offers))
        self.assertEqual(cloud.writes[0], (
            "PATCH",
            {
                "description": starter.description,
                "price": "49",
                "isForSale": "false",
                "isManagedPricingEnabled": "false",
            },
            None,
        ))
        self.assertTrue(all(fields.get("isForSale") == "false" for _, fields, _ in cloud.writes))
        self.assertTrue(all(not item["isForSale"] for kind in setup.API for item in cloud.catalog(kind)))

        with tempfile.TemporaryDirectory() as scratch:
            checkout = Path(scratch) / "Products.luau"
            checkout.write_text(source, encoding="utf-8")
            with patch.object(setup, "PRODUCTS", checkout):
                setup.write_ids(source, offers, ids, retired)
            configured, _ = setup.load_offers(checkout.read_text(encoding="utf-8"))

        cloud.writes.clear()
        plan, retired = setup.reconcile(offers, cloud, known_retired)
        with self.assertRaisesRegex(setup.SetupError, "publish"):
            setup.activate(cloud, plan, retired, known_retired)
        self.assertFalse(cloud.writes)
        plan, retired = setup.reconcile(configured, cloud, known_retired)
        last_offer, last_remote = plan[-1]
        last_remote["priceInformation"]["defaultPriceInRobux"] += 1
        with self.assertRaisesRegex(setup.SetupError, "differs from staging"):
            setup.activate(cloud, plan, retired, known_retired)
        self.assertFalse(cloud.writes)

        last_remote["priceInformation"]["defaultPriceInRobux"] = last_offer.price
        with redirect_stdout(StringIO()):
            setup.activate(cloud, plan, retired, known_retired)
            setup.activate(cloud, plan, retired, known_retired)
        self.assertEqual(cloud.writes, [("PATCH", {"isForSale": "true"}, None)] * len(offers))
        self.assertTrue(all(item["isForSale"] for kind in setup.API for item in cloud.catalog(kind)))

    def test_retire_previously_live_claim_x3(self):
        source = unstaged()
        cloud = FakeCloud()
        route = setup.endpoint("Product", cloud.universe)
        old = cloud.request("POST", route, {"name": "Claim x3", "isForSale": "true"})["productId"]
        original, _ = setup.load_offers(source)
        triple = next(offer for offer in original if offer.key == "OfflineTriple")
        start, end = triple.id_span
        source = source[:start] + str(old) + source[end:]
        offers, _ = setup.load_offers(source)

        cloud.writes.clear()
        plan, retired = setup.reconcile(offers, cloud, set(), staging=True)
        with redirect_stdout(StringIO()):
            ids = setup.stage(cloud, plan, retired, replace_icons=False)
            # An interrupted staging run can rediscover the new ID even with the old one still configured.
            again, retired_again = setup.reconcile(offers, cloud, set(), staging=True)
            self.assertEqual(ids, setup.stage(cloud, again, retired_again, replace_icons=False))
        self.assertEqual(cloud.writes[0], ("PATCH", {"isForSale": "false"}, None))
        self.assertNotEqual(ids["OfflineTriple"], old)
        self.assertFalse(cloud.items["Product"][old]["isForSale"])

        with tempfile.TemporaryDirectory() as scratch:
            checkout = Path(scratch) / "Products.luau"
            checkout.write_text(source, encoding="utf-8")
            with patch.object(setup, "PRODUCTS", checkout):
                setup.write_ids(source, offers, ids, retired)
            configured_source = checkout.read_text(encoding="utf-8")
        configured, _ = setup.load_offers(configured_source)
        known, _ = setup.retired_config(configured_source)
        self.assertEqual(known, {old})
        plan, retired = setup.reconcile(configured, cloud, known)
        with self.assertRaisesRegex(setup.SetupError, "retired Claim x3"):
            setup.activate(cloud, plan, retired, set())
        with redirect_stdout(StringIO()):
            setup.activate(cloud, plan, retired, known)
        self.assertFalse(cloud.items["Product"][old]["isForSale"])
        self.assertTrue(cloud.items["Product"][ids["OfflineTriple"]]["isForSale"])

    def test_only_upgrades(self):
        """--only upgrades stages and activates the 16 upgrade products and never writes another offer."""
        source = unstaged()
        everything, _ = setup.load_offers(source)
        offers = setup.scoped(everything, "upgrades")
        self.assertEqual(len(offers), 16)
        self.assertEqual({offer.gives for offer in offers}, {"Seahorse", "Plot"})
        self.assertEqual(len(setup.scoped(everything, "seahorse")), 11)
        self.assertEqual(len(setup.scoped(everything, "tank")), 5)
        cloud = FakeCloud()
        route = setup.endpoint("Product", cloud.universe)
        # a live Claim x3 and a live pack are there already: a scoped run must not touch either
        old = cloud.request("POST", route, {"name": "Claim x3", "isForSale": "true"})["productId"]
        pack = cloud.request("POST", route, {"name": "Great White Pack", "isForSale": "true"})["productId"]
        cloud.writes.clear()
        plan, retired = setup.reconcile(offers, cloud, set(), staging=True)
        with redirect_stdout(StringIO()):
            ids = setup.stage(cloud, plan, retired, replace_icons=False)
        self.assertEqual(set(ids), {offer.key for offer in offers})
        self.assertTrue(all(method == "POST" for method, _, _ in cloud.writes))
        self.assertTrue(cloud.items["Product"][old]["isForSale"])
        self.assertTrue(cloud.items["Product"][pack]["isForSale"])

        with tempfile.TemporaryDirectory() as scratch:
            checkout = Path(scratch) / "Products.luau"
            checkout.write_text(source, encoding="utf-8")
            with patch.object(setup, "PRODUCTS", checkout):
                setup.write_ids(source, offers, ids, retired)
            written = checkout.read_text(encoding="utf-8")
        configured = setup.scoped(setup.load_offers(written)[0], "upgrades")
        self.assertEqual({offer.key: offer.id for offer in configured}, ids)
        self.assertEqual(setup.retired_config(written)[0], set())  # (Claim x3's retired IDs untouched)
        others = {offer.key: offer.id for offer in setup.load_offers(written)[0] if offer.gives not in {"Seahorse", "Plot"}}
        self.assertEqual(others, {offer.key: offer.id for offer in everything if offer.gives not in {"Seahorse", "Plot"}})

        cloud.writes.clear()
        plan, retired = setup.reconcile(configured, cloud, set())
        with redirect_stdout(StringIO()):
            setup.activate(cloud, plan, retired, set())
        self.assertEqual(cloud.writes, [("PATCH", {"isForSale": "true"}, None)] * 16)
        self.assertTrue(all(cloud.items["Product"][offer_id]["isForSale"] for offer_id in ids.values()))

    def test_pack_lineup(self):
        """Hugo's order and prices (2026-11-29); the live Great White's product ID kept."""
        offers, _ = setup.load_offers(setup.PRODUCTS.read_text(encoding="utf-8"))
        packs = [(offer.key, offer.price, offer.id) for offer in offers if offer.gives == "Pack"]
        self.assertEqual(packs, [
            ("Starter", 49, 3736313285),
            ("Xiphactinus", 79, 3737614150),
            ("Kraken", 149, 3737614156),
            ("Devourer", 299, 3737614169),
        ])

    def test_only_packs(self):
        """--only packs stages and activates the three new packs and never writes the live Great White or another offer."""
        source = setup.PRODUCTS.read_text(encoding="utf-8")
        everything, _ = setup.load_offers(source)
        pack_rows = setup.scoped(everything, "packs")
        for offer in sorted(pack_rows, key=lambda row: row.id_span[0], reverse=True):
            start, end = offer.id_span
            source = source[:start] + "0" + source[end:]
        everything, _ = setup.load_offers(source)
        offers = setup.scoped(everything, "packs")
        self.assertEqual([offer.key for offer in offers], ["Xiphactinus", "Kraken", "Devourer"])
        cloud = FakeCloud()
        route = setup.endpoint("Product", cloud.universe)
        live = cloud.request("POST", route, {"name": "Great White Pack", "isForSale": "true"})["productId"]
        old = cloud.request("POST", route, {"name": "Claim x3", "isForSale": "true"})["productId"]
        cloud.writes.clear()
        known_retired, _ = setup.retired_config(source)
        plan, retired = setup.reconcile(offers, cloud, known_retired, staging=True)
        with redirect_stdout(StringIO()):
            ids = setup.stage(cloud, plan, retired, replace_icons=False)
        self.assertEqual(set(ids), {"Xiphactinus", "Kraken", "Devourer"})
        self.assertEqual([method for method, _, _ in cloud.writes], ["POST"] * 3)
        self.assertTrue(all(fields["isForSale"] == "false" and icon is not None for _, fields, icon in cloud.writes))
        self.assertTrue(cloud.items["Product"][live]["isForSale"])
        self.assertTrue(cloud.items["Product"][old]["isForSale"])

        with tempfile.TemporaryDirectory() as scratch:
            checkout = Path(scratch) / "Products.luau"
            checkout.write_text(source, encoding="utf-8")
            with patch.object(setup, "PRODUCTS", checkout):
                setup.write_ids(source, offers, ids, retired)
            written = checkout.read_text(encoding="utf-8")
        after, _ = setup.load_offers(written)
        self.assertEqual({o.key: o.id for o in setup.scoped(after, "packs")}, ids)
        self.assertEqual(
            {o.key: o.id for o in after if o.key not in ids},
            {o.key: o.id for o in everything if o.key not in ids},
        )
        self.assertEqual(setup.retired_config(written)[0], known_retired)

        cloud.writes.clear()
        plan, retired = setup.reconcile(setup.scoped(after, "packs"), cloud, known_retired)
        with redirect_stdout(StringIO()):
            setup.activate(cloud, plan, retired, known_retired)
        self.assertEqual(cloud.writes, [("PATCH", {"isForSale": "true"}, None)] * 3)
        self.assertTrue(cloud.items["Product"][live]["isForSale"])

    def test_upgrade_prices_match_config(self):
        """Products' upgrade prices are Config's Robux prices, level by level."""
        import re
        config = (setup.ROOT / "src/shared/Config.luau").read_text(encoding="utf-8")
        lists = re.findall(r"^\tRobux = \{([^}]*)\} :: \{ number \},", config, re.MULTILINE)
        self.assertEqual(len(lists), 2)
        train, plot = ([int(v) for v in found.split(",")] for found in lists)
        offers = setup.scoped(setup.load_offers(setup.PRODUCTS.read_text(encoding="utf-8"))[0], "upgrades")
        seahorse = {int(o.key.removeprefix("UpSeahorse")): o.price for o in offers if o.gives == "Seahorse"}
        tank = {int(o.key.removeprefix("UpTank")): o.price for o in offers if o.gives == "Plot"}
        self.assertEqual(seahorse, {level: train[level - 1] for level in range(2, len(train) + 1)})
        self.assertEqual(tank, {stage: plot[stage - 1] for stage in range(1, len(plot) + 1)})


if __name__ == "__main__":
    unittest.main()

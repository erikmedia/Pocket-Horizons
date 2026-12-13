#!/usr/bin/env python3
"""Validate Pocket Horizons launch CSVs, content packs, economy progression, and release notes."""

from __future__ import annotations

import csv
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "game" / "data"
ASSETS_DIR = ROOT / "game" / "assets"
CONTENT_DIR = ROOT / "game" / "content"
RELEASE_NOTES_DIR = ROOT / "release" / "notes"


def read_csv(path: Path) -> list[dict[str, str]]:
    with path.open("r", encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f))


def check_goods(errors: list[str]) -> dict[str, dict[str, str]]:
    rows = read_csv(DATA_DIR / "goods.csv")
    goods_by_id: dict[str, dict[str, str]] = {}

    if len(rows) != 50:
        errors.append(f"goods.csv: expected 50 rows, found {len(rows)}")

    for idx, row in enumerate(rows, start=2):
        gid = (row.get("id") or "").strip()
        if not gid:
            errors.append(f"goods.csv:{idx}: empty id")
            continue
        if gid in goods_by_id:
            errors.append(f"goods.csv:{idx}: duplicate id '{gid}'")
            continue
        goods_by_id[gid] = row

        raw_price = (row.get("base_price") or "").strip()
        try:
            price = int(raw_price)
            if price <= 0:
                errors.append(f"goods.csv:{idx}: base_price must be > 0, got {price}")
        except ValueError:
            errors.append(f"goods.csv:{idx}: invalid integer base_price '{raw_price}'")

        icon_path = ASSETS_DIR / "icons" / "goods" / f"goods_{gid}.png"
        if not icon_path.is_file():
            errors.append(f"goods.csv:{idx}: missing icon {icon_path.relative_to(ROOT)}")

    return goods_by_id


def check_ports(errors: list[str]) -> dict[str, dict[str, str]]:
    rows = read_csv(DATA_DIR / "ports.csv")
    ports_by_id: dict[str, dict[str, str]] = {}
    trade_count = 0
    waystation_count = 0

    if len(rows) != 29:
        errors.append(f"ports.csv: expected 29 rows, found {len(rows)}")

    for idx, row in enumerate(rows, start=2):
        pid = (row.get("id") or "").strip()
        if not pid:
            errors.append(f"ports.csv:{idx}: empty id")
            continue
        if pid in ports_by_id:
            errors.append(f"ports.csv:{idx}: duplicate id '{pid}'")
            continue
        ports_by_id[pid] = row

        ptype = (row.get("port_type") or "").strip()
        if ptype == "trade":
            trade_count += 1
        elif ptype == "waystation":
            waystation_count += 1
        else:
            errors.append(f"ports.csv:{idx}: unexpected port_type '{ptype}'")

        try:
            lat = float((row.get("lat") or "").strip())
            lon = float((row.get("lon") or "").strip())
            if not (-90.0 <= lat <= 90.0):
                errors.append(f"ports.csv:{idx}: lat out of range ({lat})")
            if not (-180.0 <= lon <= 180.0):
                errors.append(f"ports.csv:{idx}: lon out of range ({lon})")
        except ValueError:
            errors.append(f"ports.csv:{idx}: invalid lat/lon ('{row.get('lat')}', '{row.get('lon')}')")

        harbor_style = (row.get("harbor_style") or "").strip()
        model_path = ASSETS_DIR / "models" / "world" / f"{harbor_style}.glb"
        if not harbor_style or not model_path.is_file():
            errors.append(f"ports.csv:{idx}: missing harbor model {model_path.relative_to(ROOT)}")

    if trade_count != 25 or waystation_count != 4:
        errors.append(
            f"ports.csv: expected 25 trade + 4 waystation ports, found {trade_count} trade + {waystation_count} waystation"
        )

    return ports_by_id


def check_ships(errors: list[str]) -> list[dict[str, str]]:
    rows = read_csv(DATA_DIR / "ships.csv")
    ship_ids: set[str] = set()
    base_count = 0
    collector_count = 0

    if len(rows) != 16:
        errors.append(f"ships.csv: expected 16 rows, found {len(rows)}")

    for idx, row in enumerate(rows, start=2):
        sid = (row.get("id") or "").strip()
        if not sid:
            errors.append(f"ships.csv:{idx}: empty id")
            continue
        if sid in ship_ids:
            errors.append(f"ships.csv:{idx}: duplicate id '{sid}'")
            continue
        ship_ids.add(sid)

        propulsion = (row.get("propulsion") or "").strip()
        if propulsion not in {"sail", "oar"}:
            errors.append(f"ships.csv:{idx}: invalid propulsion '{propulsion}' (expected sail or oar)")

        if sid.startswith("ship_collector_"):
            collector_count += 1
            model_path = ASSETS_DIR / "models" / "ships" / "collector" / f"{sid}.glb"
        else:
            base_count += 1
            model_path = ASSETS_DIR / "models" / "ships" / "base" / f"{sid}.glb"

        if not model_path.is_file():
            errors.append(f"ships.csv:{idx}: missing ship model {model_path.relative_to(ROOT)}")

    if base_count != 12 or collector_count != 4:
        errors.append(
            f"ships.csv: expected 12 base + 4 collector ships, found {base_count} base + {collector_count} collector"
        )

    return rows


def check_contracts(
    errors: list[str], goods_by_id: dict[str, dict[str, str]], ports_by_id: dict[str, dict[str, str]]
) -> None:
    rows = read_csv(DATA_DIR / "contracts.csv")
    seen_ids: set[str] = set()

    for idx, row in enumerate(rows, start=2):
        cid = (row.get("id") or "").strip()
        if not cid:
            errors.append(f"contracts.csv:{idx}: empty id")
        elif cid in seen_ids:
            errors.append(f"contracts.csv:{idx}: duplicate id '{cid}'")
        seen_ids.add(cid)

        gid = (row.get("good_id") or "").strip()
        if gid not in goods_by_id:
            errors.append(f"contracts.csv:{idx}: unknown good_id '{gid}'")

        pid = (row.get("dest_port_id") or "").strip()
        if pid not in ports_by_id:
            errors.append(f"contracts.csv:{idx}: unknown dest_port_id '{pid}'")


def check_taboos(errors: list[str], goods_by_id: dict[str, dict[str, str]]) -> None:
    rows = read_csv(DATA_DIR / "taboos.csv")
    for idx, row in enumerate(rows, start=2):
        gid = (row.get("good_id") or "").strip()
        if gid not in goods_by_id:
            errors.append(f"taboos.csv:{idx}: unknown good_id '{gid}'")


def check_content_packs(errors: list[str]) -> int:
    registry_path = CONTENT_DIR / "_registry.json"
    if not registry_path.is_file():
        errors.append("game/content/_registry.json: missing file")
        return 0

    try:
        registry = json.loads(registry_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        errors.append(f"game/content/_registry.json: invalid JSON ({exc})")
        return 0

    if not isinstance(registry, dict) or not isinstance(registry.get("packs"), list):
        errors.append("game/content/_registry.json: expected object with 'packs' list")
        return 0

    for pack_id in registry["packs"]:
        if not (CONTENT_DIR / str(pack_id)).is_dir():
            errors.append(f"game/content/_registry.json: listed pack '{pack_id}' directory missing")

    pack_dirs = sorted(p for p in CONTENT_DIR.iterdir() if p.is_dir())
    for pack_dir in pack_dirs:
        pack_json = pack_dir / "pack.json"
        if not pack_json.is_file():
            errors.append(f"content/{pack_dir.name}: missing pack.json")
            continue
        try:
            meta = json.loads(pack_json.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            errors.append(f"content/{pack_dir.name}/pack.json: invalid JSON ({exc})")
            continue

        if not isinstance(meta, dict) or not str(meta.get("id") or "").strip():
            errors.append(f"content/{pack_dir.name}/pack.json: missing non-empty 'id'")
        if not str(meta.get("version") or "").strip():
            errors.append(f"content/{pack_dir.name}/pack.json: missing non-empty 'version'")

        for csv_name in ("ports.csv", "goods.csv"):
            csv_path = pack_dir / "data" / csv_name
            if not csv_path.is_file():
                continue
            seen: set[str] = set()
            for idx, row in enumerate(read_csv(csv_path), start=2):
                rid = (row.get("id") or "").strip()
                if not rid:
                    errors.append(f"content/{pack_dir.name}/data/{csv_name}:{idx}: empty id")
                elif rid in seen:
                    errors.append(f"content/{pack_dir.name}/data/{csv_name}:{idx}: duplicate id '{rid}'")
                seen.add(rid)

    return len(pack_dirs)


def simulate_voyage_profit(base_price: int, cargo_capacity: int, buy_mult: float, sell_mult: float) -> float:
    """Simulate a cross-region voyage with GDD §6 0.97/10-crate sell decay (40% floor)."""
    buy_total = cargo_capacity * base_price * buy_mult
    sell_total = 0.0
    remaining = cargo_capacity
    batch = 0
    while remaining > 0:
        lot = min(10, remaining)
        market_index = 0.97 ** batch
        unit_sell = max(base_price * 0.40, base_price * sell_mult * market_index)
        sell_total += lot * unit_sell
        remaining -= lot
        batch += 1
    return sell_total - buy_total


def check_economy_progression(
    errors: list[str], goods_by_id: dict[str, dict[str, str]], ships: list[dict[str, str]]
) -> list[str]:
    base_ships = [s for s in ships if not s["id"].startswith("ship_collector_")]
    by_tier: dict[int, list[dict[str, str]]] = {}
    for s in base_ships:
        by_tier.setdefault(int(s["tier"]), []).append(s)

    # Representative cross-region goods per tier from goods.csv (GDD §6: home ~0.8x, cross-region ~1.5-2.1x)
    rep_configs = [
        (1, "ship_hansa_cog", "wheat", 0.85, 1.45),
        (2, "ship_caravela_latina", "olive_oil", 0.80, 1.60),
        (3, "ship_brigantine", "frankincense", 0.80, 1.80),
        (4, "ship_carrack", "black_pepper", 0.80, 2.10),
    ]

    summary_lines: list[str] = []
    prev_profit: float | None = None

    for tier, ship_id, good_id, buy_mult, sell_mult in rep_configs:
        ship = next((s for s in by_tier.get(tier, []) if s["id"] == ship_id), None)
        good = goods_by_id.get(good_id)
        if not ship or not good:
            errors.append(f"economy: missing representative ship '{ship_id}' or good '{good_id}'")
            continue

        cap = int(ship["cargo_capacity"])
        cost = int(ship["cost"])
        base_price = int(good["base_price"])
        profit = simulate_voyage_profit(base_price, cap, buy_mult, sell_mult)

        if prev_profit is not None:
            ratio = cost / prev_profit if prev_profit > 0 else 0.0
            summary_lines.append(
                f"  T{tier} {ship['name']} (cap={cap}, cost={cost}g) | "
                f"good={good_id} ({base_price}g) -> profit={profit:.0f}g | "
                f"cost / prev_T{tier-1}_profit = {ratio:.2f}x"
            )
            if not (5.0 <= ratio <= 15.0):
                errors.append(
                    f"economy: T{tier} cost/prev_profit ratio {ratio:.2f}x outside expected 5.0x-15.0x range"
                )
        else:
            summary_lines.append(
                f"  T{tier} {ship['name']} (cap={cap}, cost={cost}g) | "
                f"good={good_id} ({base_price}g) -> profit={profit:.0f}g"
            )

        prev_profit = profit

    return summary_lines


def check_release_notes(errors: list[str]) -> int:
    if not RELEASE_NOTES_DIR.is_dir():
        return 0
    checked = 0
    for md_path in sorted(RELEASE_NOTES_DIR.glob("*.md")):
        if md_path.name == "CHANGELOG.md":
            continue
        checked += 1
        length = len(md_path.read_text(encoding="utf-8"))
        if length > 500:
            errors.append(f"{md_path.relative_to(ROOT)}: {length} chars exceeds 500-char limit")
    return checked


def main() -> int:
    errors: list[str] = []

    goods_by_id = check_goods(errors)
    ports_by_id = check_ports(errors)
    ships = check_ships(errors)
    check_contracts(errors, goods_by_id, ports_by_id)
    check_taboos(errors, goods_by_id)
    pack_count = check_content_packs(errors)
    economy_summary = check_economy_progression(errors, goods_by_id, ships)
    notes_count = check_release_notes(errors)

    print("Pocket Horizons Data Validation")
    print(f"- Launch CSVs: {len(goods_by_id)} goods, {len(ports_by_id)} ports, {len(ships)} ships")
    print(f"- Content Packs: {pack_count} pack directories checked")
    print("- Economy Progression (GDD §6):")
    for line in economy_summary:
        print(line)
    print(f"- Release Notes: {notes_count} note file(s) checked (<=500 chars)")

    if errors:
        print("\nFAIL:")
        for err in errors:
            print(f"  - {err}")
        return 1

    print("\nPASS: All validation checks succeeded.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

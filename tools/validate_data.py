#!/usr/bin/env python3
"""Standalone project data validator for MYANMAR OPEN WORLD.

Runs without Godot (used by CI validation and pre-build checks).
Checks JSON syntax, duplicate IDs, broken references, missing fields and
mission content requirements. Exits non-zero on any error.
"""
import json
import os
import sys
from collections import Counter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

REQUIRED_FILES = [
    "data/items/items.json",
    "data/recipes/recipes.json",
    "data/missions/missions.json",
    "data/npc/npcs.json",
    "data/animals/animals.json",
    "data/vehicles/vehicles.json",
    "data/regions/regions.json",
]

VALID_OBJECTIVE_TYPES = {
    "talk_npc", "collect_item", "deliver_item", "visit_location", "catch_fish",
    "plant_crop", "water_crop", "harvest_crop", "craft_item", "sell_item",
    "buy_item", "enter_vehicle", "observe_animal", "place_building", "earn_money",
}

errors = []
warnings = []
stats = {}


def err(msg):
    errors.append(msg)


def warn(msg):
    warnings.append(msg)


def load(rel):
    path = os.path.join(ROOT, rel)
    if not os.path.isfile(path):
        err(f"Missing required file: {rel}")
        return {}
    try:
        with open(path, "r", encoding="utf-8") as f:
            return json.load(f)
    except Exception as e:
        err(f"Invalid JSON in {rel}: {e}")
        return {}


def index_entries(entries, kind, required_fields):
    out = {}
    for entry in entries:
        if not isinstance(entry, dict):
            err(f"{kind}: entry is not an object")
            continue
        eid = entry.get("id")
        if not eid:
            err(f"{kind}: entry missing id")
            continue
        if eid in out:
            err(f"Duplicate {kind} id: {eid}")
        out[eid] = entry
        for field in required_fields:
            if field not in entry or entry[field] in ("", None):
                err(f"{kind} '{eid}' missing required field '{field}'")
    return out


def main():
    for rel in REQUIRED_FILES:
        if not os.path.isfile(os.path.join(ROOT, rel)):
            err(f"Missing required file: {rel}")

    items_data = load("data/items/items.json")
    recipes_data = load("data/recipes/recipes.json")
    missions_data = load("data/missions/missions.json")
    npcs_data = load("data/npc/npcs.json")
    animals_data = load("data/animals/animals.json")
    vehicles_data = load("data/vehicles/vehicles.json")
    regions_data = load("data/regions/regions.json")

    items = index_entries(items_data.get("items", []), "item", ["name", "category", "stack_size", "base_price"])
    recipes = index_entries(recipes_data.get("recipes", []), "recipe", ["name", "category", "inputs", "outputs"])
    missions = index_entries(missions_data.get("missions", []), "mission", ["title", "description", "category", "objectives", "rewards"])
    npcs = index_entries(npcs_data.get("npcs", []), "npc", ["name", "role", "home", "schedule", "dialogue"])
    animals = index_entries(animals_data.get("animals", []), "animal", ["name", "category", "habitats", "count", "speed"])
    vehicles = index_entries(vehicles_data.get("vehicles", []), "vehicle", ["name", "category", "max_speed", "spawn"])
    regions = index_entries(regions_data.get("regions", []), "region", ["name", "center", "radius", "locations"])

    stats["items"] = len(items)
    stats["recipes"] = len(recipes)
    stats["missions"] = len(missions)
    stats["npcs"] = len(npcs)
    stats["animals"] = len(animals)
    stats["vehicles"] = len(vehicles)
    stats["regions"] = len(regions)

    # Locations index.
    locations = {}
    for rid, reg in regions.items():
        for loc in reg.get("locations", []):
            lid = loc.get("id")
            if not lid:
                err(f"Region '{rid}' has a location without id")
                continue
            if lid in locations:
                err(f"Duplicate location id: {lid}")
            locations[lid] = loc
            for field in ("name", "type", "x", "z"):
                if field not in loc:
                    err(f"Location '{lid}' missing field '{field}'")
    stats["locations"] = len(locations)

    # Items.
    for iid, it in items.items():
        if int(it.get("stack_size", 0)) < 1:
            err(f"Item '{iid}' stack_size must be >= 1")
        if "seed_crop" in it and it["seed_crop"] not in ("rice", "vegetable", "tea"):
            err(f"Item '{iid}' has unknown seed_crop '{it['seed_crop']}'")

    # Recipes.
    for rid, r in recipes.items():
        if not r.get("inputs"):
            err(f"Recipe '{rid}' has no inputs")
        if not r.get("outputs"):
            err(f"Recipe '{rid}' has no outputs")
        for inp in r.get("inputs", []):
            if inp.get("item") not in items:
                err(f"Recipe '{rid}' input unknown item '{inp.get('item')}'")
            if int(inp.get("count", 0)) < 1:
                err(f"Recipe '{rid}' input count must be >= 1")
        for outp in r.get("outputs", []):
            if outp.get("item") not in items:
                err(f"Recipe '{rid}' output unknown item '{outp.get('item')}'")
            if int(outp.get("count", 0)) < 1:
                err(f"Recipe '{rid}' output count must be >= 1")

    # Missions.
    category_counts = Counter()
    for mid, m in missions.items():
        category_counts[m.get("category", "?")] += 1
        if not isinstance(m.get("objectives"), list) or len(m["objectives"]) == 0:
            err(f"Mission '{mid}' has no objectives")
        if not isinstance(m.get("rewards"), dict):
            err(f"Mission '{mid}' rewards must be an object")
        giver = m.get("giver")
        if giver is not None and giver not in npcs:
            err(f"Mission '{mid}' giver '{giver}' not found")
        for pre in m.get("prerequisites", []):
            if pre not in missions:
                err(f"Mission '{mid}' prerequisite '{pre}' not found")
            if pre == mid:
                err(f"Mission '{mid}' depends on itself")
        for stone in m.get("start_items", []):
            if stone.get("item") not in items:
                err(f"Mission '{mid}' start item '{stone.get('item')}' not found")
        for ritem in m.get("rewards", {}).get("items", []):
            if ritem.get("item") not in items:
                err(f"Mission '{mid}' reward item '{ritem.get('item')}' not found")
        for npc_id in m.get("rewards", {}).get("relationship", {}):
            if npc_id not in npcs:
                err(f"Mission '{mid}' relationship reward unknown NPC '{npc_id}'")
        loc = m.get("location", {})
        if not isinstance(loc, dict) or "x" not in loc or "z" not in loc:
            warn(f"Mission '{mid}' has no map location")
        all_objs = list(m.get("objectives", [])) + list(m.get("optional_objectives", []))
        seen_obj_ids = set()
        for obj in all_objs:
            if not isinstance(obj, dict):
                err(f"Mission '{mid}' has non-object objective")
                continue
            oid = obj.get("id")
            if not oid:
                err(f"Mission '{mid}' objective missing id")
            elif oid in seen_obj_ids:
                err(f"Mission '{mid}' duplicate objective id '{oid}'")
            seen_obj_ids.add(oid)
            otype = obj.get("type")
            target = obj.get("target")
            if otype not in VALID_OBJECTIVE_TYPES:
                err(f"Mission '{mid}' objective '{oid}' unknown type '{otype}'")
            if int(obj.get("count", 1)) < 1:
                err(f"Mission '{mid}' objective '{oid}' count must be >= 1")
            if not obj.get("description"):
                warn(f"Mission '{mid}' objective '{oid}' has no description")
            if otype in ("talk_npc", "deliver_item") and target not in npcs:
                err(f"Mission '{mid}' objective '{oid}' unknown NPC '{target}'")
            elif otype == "visit_location" and target not in locations:
                err(f"Mission '{mid}' objective '{oid}' unknown location '{target}'")
            elif otype == "observe_animal" and target not in animals:
                err(f"Mission '{mid}' objective '{oid}' unknown animal '{target}'")
            elif otype in ("collect_item", "craft_item") and target not in items:
                err(f"Mission '{mid}' objective '{oid}' unknown item '{target}'")
            elif otype == "place_building" and target not in items:
                err(f"Mission '{mid}' objective '{oid}' unknown building item '{target}'")
            elif otype == "enter_vehicle" and target != "any" and target not in vehicles:
                err(f"Mission '{mid}' objective '{oid}' unknown vehicle '{target}'")
            elif otype == "deliver_item" and obj.get("item") not in items:
                err(f"Mission '{mid}' deliver objective '{oid}' unknown item '{obj.get('item')}'")
            elif otype in ("sell_item", "buy_item") and target != "any" and target not in items:
                err(f"Mission '{mid}' objective '{oid}' unknown item '{target}'")
            elif otype in ("plant_crop", "water_crop", "harvest_crop") and target not in ("rice", "vegetable", "tea"):
                err(f"Mission '{mid}' objective '{oid}' unknown crop '{target}'")
            elif otype == "catch_fish" and target not in items and target != "any":
                err(f"Mission '{mid}' objective '{oid}' unknown fish '{target}'")

    # NPCs.
    for nid, n in npcs.items():
        for q in n.get("quests", []):
            if q not in missions:
                err(f"NPC '{nid}' references unknown mission '{q}'")
        shop = n.get("shop")
        if shop is not None:
            if not isinstance(shop, dict) or not shop.get("id"):
                err(f"NPC '{nid}' shop missing id")
            else:
                for s in shop.get("items", []):
                    if s.get("item") not in items:
                        err(f"NPC '{nid}' shop sells unknown item '{s.get('item')}'")
                    if int(s.get("price", 0)) < 1:
                        err(f"NPC '{nid}' shop item '{s.get('item')}' price must be >= 1")
        schedule = n.get("schedule", [])
        if not schedule:
            err(f"NPC '{nid}' has empty schedule")
        home = n.get("home", {})
        if "x" not in home or "z" not in home:
            err(f"NPC '{nid}' home missing x/z")
        for slot in schedule:
            for f in ("from", "to", "x", "z"):
                if f not in slot:
                    err(f"NPC '{nid}' schedule entry missing '{f}'")

    # Animals.
    for aid, a in animals.items():
        if not a.get("habitats"):
            err(f"Animal '{aid}' has no habitats")
        for h in a.get("habitats", []):
            if h.get("region") not in regions:
                err(f"Animal '{aid}' habitat unknown region '{h.get('region')}'")
            for f in ("x", "z", "radius"):
                if f not in h:
                    err(f"Animal '{aid}' habitat missing '{f}'")
        if int(a.get("count", 0)) < 1:
            err(f"Animal '{aid}' count must be >= 1")

    # Vehicles.
    for vid, v in vehicles.items():
        spawn = v.get("spawn", {})
        if "x" not in spawn or "z" not in spawn:
            err(f"Vehicle '{vid}' spawn missing x/z")
        if v.get("region") and v["region"] not in regions:
            err(f"Vehicle '{vid}' unknown region '{v['region']}'")

    # World / locations sanity.
    for required_loc in ("kyauktan_village", "player_farm", "valley_market", "goat_meadow", "echo_cave",
                         "fishing_camp", "misty_village", "silver_waterfall", "golden_trail_end", "river_dock"):
        if required_loc not in locations:
            err(f"Required location missing: {required_loc}")
    if "spawn" not in regions_data:
        err("regions.json missing spawn point")
    if len(regions) < 8:
        err(f"Expected 8 regions, found {len(regions)}")

    # Content quantity requirements.
    if len(missions) < 5:
        err(f"At least 5 playable missions required, found {len(missions)}")
    if len(category_counts) < 4:
        err(f"Missions should cover at least 4 categories, found {dict(category_counts)}")
    if len(items) < 30:
        err(f"Expected 30+ items, found {len(items)}")
    if len(npcs) < 8:
        err(f"Expected 8+ NPCs, found {len(npcs)}")
    if len(animals) < 10:
        err(f"Expected 10+ animals, found {len(animals)}")
    if len(vehicles) < 8:
        err(f"Expected 8+ vehicles, found {len(vehicles)}")

    stats["mission_categories"] = dict(category_counts)

    report_lines = []
    report_lines.append("MYANMAR OPEN WORLD - DATA VALIDATION REPORT")
    report_lines.append("=" * 48)
    for k in sorted(stats.keys()):
        report_lines.append(f"{k}: {stats[k]}")
    report_lines.append(f"warnings: {len(warnings)}")
    for w in warnings:
        report_lines.append(f"WARN: {w}")
    report_lines.append(f"errors: {len(errors)}")
    for e in errors:
        report_lines.append(f"ERROR: {e}")
    report = "\n".join(report_lines)
    print(report)

    out_dir = os.environ.get("BUILD_DIR", os.path.join(ROOT, "build"))
    try:
        os.makedirs(out_dir, exist_ok=True)
        with open(os.path.join(out_dir, "data_validation_report.txt"), "w", encoding="utf-8") as f:
            f.write(report + "\n")
    except Exception as e:
        print(f"Note: could not write report: {e}")

    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())

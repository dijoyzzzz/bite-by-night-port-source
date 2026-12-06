#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Bite by Night full port - Phase 0 source audit.

Static-only scanner for the decompiled Roblox source tree.

It reads (never modifies):
  manifest.csv
  scripts/**/*.lua
  models/**/*.rbxmx
  models/**/*.rbxm
  addon/bite_by_night_proto/            (legacy prototype, read-only reference)

It writes to generated/:
  source_inventory.json
  characters.csv
  maps.csv
  abilities.csv
  animations.csv
  assets.csv
  missing_assets.csv

The scanner does NOT resolve Roblox asset IDs to real files and does NOT
claim an asset exists locally. Every rbxassetid reference is reported as an
external asset that requires a manual export/replacement stage.
"""

from __future__ import annotations

import argparse
import csv
import json
import os
import re
import sys
import xml.etree.ElementTree as ET
from collections import Counter, defaultdict
from datetime import datetime, timezone
from pathlib import Path

try:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    sys.stderr.reconfigure(encoding="utf-8", errors="replace")
except Exception:
    pass

# ---------------------------------------------------------------------------
# Asset classification
# ---------------------------------------------------------------------------

CONTENT_KIND = {
    "MeshContent": "MeshId",
    "TextureContent": "TextureId",
    "AudioContent": "SoundId",
    "AnimationContent": "AnimationId",
    "ImageContent": "ImageId",
    "SoundId": "SoundId",
    "AnimationId": "AnimationId",
    "TextureId": "TextureId",
    "MeshId": "MeshId",
    # Roblox PBR / SurfaceAppearance maps.
    "ColorMapContent": "TextureId",
    "EmissiveMaskContent": "TextureId",
    "MetalnessMapContent": "TextureId",
    "NormalMapContent": "TextureId",
    "RoughnessMapContent": "TextureId",
    "TexturePackContent": "TextureId",
    # ParticleEmitter texture slots.
    "DetailContent": "ParticleTexture",
    "WarpContent": "ParticleTexture",
    # Legacy decal / clothing slots.
    "BaseTextureContent": "TextureId",
    "OverlayTextureContent": "TextureId",
    "ShirtTemplateContent": "TextureId",
    "PantsTemplateContent": "TextureId",
    # UI image slots.
    "HoverImageContent": "ImageId",
    "PressedImageContent": "ImageId",
    "BottomImageContent": "ImageId",
    "MidImageContent": "ImageId",
    "TopImageContent": "ImageId",
}

# Item classes that decorate a TextureContent with a more specific role.
ITEM_TEXTURE_KIND = {
    "Decal": "DecalTexture",
    "Texture": "TextureId",
    "ParticleEmitter": "ParticleTexture",
    "Beam": "BeamTexture",
    "Trail": "TrailTexture",
    "ImageLabel": "ImageId",
    "ImageButton": "ImageId",
    "SurfaceAppearance": "SurfaceAppearanceTexture",
}

ROBLOX_ID_RE = re.compile(
    r"(?:rbxassetid://|roblox\.com/asset/?\?id=|roblox\.com/asset/\?id=)(\d+)",
    re.IGNORECASE,
)

REQUIRED_MANUAL_STAGE = {
    "MeshId": "Roblox Studio: export mesh (OBJ/FBX) -> Blender cleanup/scale -> GMod MDL compile",
    "TextureId": "Roblox Studio / asset download: export PNG -> VTF + VMT",
    "DecalTexture": "Roblox Studio / asset download: export PNG -> VTF + VMT + GMod decal material",
    "ParticleTexture": "Roblox Studio / asset download: export PNG -> VTF; rebuild effect with GMod particles",
    "BeamTexture": "Roblox Studio / asset download: export PNG -> VTF; rebuild beam with GMod render beams",
    "TrailTexture": "Roblox Studio / asset download: export PNG -> VTF; rebuild trail with GMod trail effects",
    "SurfaceAppearanceTexture": "Roblox Studio / asset download: export PNG set -> VTF/VMT (PBR unsupported by default)",
    "SoundId": "Roblox asset download: convert audio to OGG/WAV -> add to sound/",
    "AnimationId": "Roblox Studio: export rig/anim -> Blender retarget -> GMod animation or keyframe rebuild",
    "ImageId": "Roblox Studio / asset download: export PNG -> VTF/VMT -> GMod UI material",
    "LuaAssetRef": "Manual classification: inspect Lua usage, then export via Roblox Studio or asset download",
    "Unknown": "Manual classification required",
}


def is_probably_text(path: Path) -> bool:
    return path.suffix.lower() in {".lua"}


# ---------------------------------------------------------------------------
# Lua helpers
# ---------------------------------------------------------------------------

LUA_REQUIRE_RE = re.compile(r"""require\s*\(\s*['"]([^'"]+)['"]\s*\)""")
LUA_ANIM_RE = re.compile(r"""AnimationId\s*=\s*['"]([^'"]+)['"]""")
LUA_ASSET_RE = re.compile(r"rbxassetid://(\d+)", re.IGNORECASE)
LUA_NET_START_RE = re.compile(r"""net\.Start\s*\(\s*['"]([^'"]+)['"]""")
LUA_NET_STRING_RE = re.compile(r"""util\.AddNetworkString\s*\(\s*['"]([^'"]+)['"]""")
LUA_HOOK_RE = re.compile(
    r"""hook\.(?:Add|AddPost|Remove)\s*\(\s*['"]([^'"]+)['"]\s*,\s*['"]([^'"]+)['"]"""
)
LUA_INCLUDE_RE = re.compile(
    r"""(?:include|AddCSLuaFile|dofile)\s*\(\s*['"]([^'"]+)['"]"""
)
LUA_CONFIG_KEY_RE = re.compile(
    r"""\[\s*"([^"]+)"\s*\]\s*=\s*(-?\d+(?:\.\d+)?)"""
)
LUA_CONFIG_BOOL_RE = re.compile(
    r"""\[\s*"([^"]+)"\s*\]\s*=\s*(true|false)"""
)


def read_text(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def first_comment(text: str) -> str:
    for line in text.splitlines():
        s = line.strip()
        if not s:
            continue
        if s.startswith("--[["):
            return s[2:].strip()
        if s.startswith("--"):
            return s[2:].strip()
        break
    return ""


def extract_braced_block(text: str, key: str) -> str:
    """Return the contents of `["key"] = { ... }` using brace matching."""
    needle = re.search(r"""\[\s*"%s"\s*\]\s*=\s*\{""" % re.escape(key), text)
    if not needle:
        return ""
    start = needle.end()
    depth = 1
    i = start
    n = len(text)
    while i < n and depth > 0:
        ch = text[i]
        if ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
        i += 1
    return text[start : i - 1]


def parse_number_map(block: str) -> dict:
    out = {}
    for m in re.finditer(r"""\[\s*"([^"]+)"\s*\]\s*=\s*(-?\d+(?:\.\d+)?)""", block):
        out[m.group(1)] = float(m.group(2))
    return out


def parse_character_config(path: Path) -> dict:
    text = read_text(path)
    values = {}
    for m in LUA_CONFIG_KEY_RE.finditer(text):
        key, raw = m.group(1), m.group(2)
        try:
            values[key] = float(raw)
        except ValueError:
            values[key] = raw
    for m in LUA_CONFIG_BOOL_RE.finditer(text):
        values[m.group(1)] = m.group(2) == "true"

    damage = parse_number_map(extract_braced_block(text, "Damage"))
    hitbox_block = extract_braced_block(text, "Hitbox")
    hitbox = parse_number_map(hitbox_block)
    extra_vectors = {}
    for m in re.finditer(
        r"""\[\s*"([^"]+)"\s*\]\s*=\s*Vector3\.new\(\s*([-\d.]+)\s*,\s*([-\d.]+)\s*,\s*([-\d.]+)\s*\)""",
        text,
    ):
        extra_vectors[m.group(1)] = [
            float(m.group(2)),
            float(m.group(3)),
            float(m.group(4)),
        ]

    def pick(*keys):
        for key in keys:
            if key in values:
                return values[key]
        return ""

    cooldown_keys = (
        "Dodges",
        "Regen",
        "SwingSpeed",
        "SwingStun",
        "ParryStun",
        "MaxTraps",
        "AxeDuration",
        "HitAxeDuration",
        "BeartrapStun",
        "SlowStop",
        "Heal",
        "Rate",
        "SelfHeal",
        "SelfHealRate",
        "HealPercentage",
        "StaminaRemove",
        "DefaultRunSpeed",
        "AxelessRunSpeed",
    )
    cooldowns = {k: values[k] for k in cooldown_keys if k in values}

    return {
        "values": values,
        "speed": pick("Speed"),
        "run_speed": pick("RunSpeed"),
        "health": pick("Health"),
        "stamina": pick("Stamina"),
        "regen": pick("Regen"),
        "dodges": pick("Dodges"),
        "slow_stop": values.get("SlowStop", ""),
        "damage": damage,
        "hitbox": hitbox,
        "vectors": extra_vectors,
        "cooldowns": cooldowns,
    }


# ---------------------------------------------------------------------------
# rbxmx parser
# ---------------------------------------------------------------------------

def scan_rbxmx(path: Path, rel: str) -> tuple[list[dict], Counter, str | None]:
    """Return (asset_refs, item_class_counter, error)."""
    refs: list[dict] = []
    classes: Counter = Counter()
    stack: list[str] = []
    try:
        for event, elem in ET.iterparse(path, events=("start", "end")):
            if event == "start":
                if elem.tag == "Item":
                    cls = elem.get("class") or "Unknown"
                    stack.append(cls)
                    classes[cls] += 1
                continue

            # end events
            if elem.tag == "Item":
                if stack:
                    stack.pop()
                elem.clear()
                continue

            if elem.tag != "Content":
                continue

            prop = elem.get("name") or ""
            uri = ""
            for child in elem:
                if child.tag in ("uri", "url") and child.text:
                    uri = child.text.strip()
                    break
            if not uri:
                for child in elem:
                    if child.text and child.text.strip().startswith("rbxasset"):
                        uri = child.text.strip()
                        break

            item_class = stack[-1] if stack else "Unknown"
            kind = CONTENT_KIND.get(prop)
            if kind is None:
                kind = "Unknown"
            elif kind == "TextureId" and item_class in ITEM_TEXTURE_KIND:
                kind = ITEM_TEXTURE_KIND[item_class]

            # Empty / null Content slots are optional properties, not assets.
            if not uri:
                elem.clear()
                continue

            m = ROBLOX_ID_RE.search(uri)
            asset_id = m.group(1) if m else ""
            if asset_id == "0":
                status = "missing"
                note = "Roblox asset id is 0 (placeholder)"
            elif asset_id:
                status = "external_id"
                note = "External Roblox asset; not present in repository"
            elif uri.startswith("rbxasset://"):
                status = "unknown"
                note = "Roblox built-in rbxasset path; not exported"
            else:
                status = "unknown"
                note = "Unrecognized content uri"

            refs.append(
                {
                    "asset_type": kind,
                    "asset_id": asset_id,
                    "uri": uri,
                    "status": status,
                    "source_kind": "rbxmx",
                    "source_file": rel,
                    "item_class": item_class,
                    "property": prop,
                    "context": f"{item_class}/{prop}",
                    "note": note,
                }
            )
            elem.clear()
    except ET.ParseError as exc:
        return refs, classes, str(exc)
    except OSError as exc:
        return refs, classes, str(exc)
    return refs, classes, None


# ---------------------------------------------------------------------------
# Discovery
# ---------------------------------------------------------------------------

def rel_posix(path: Path, root: Path) -> str:
    return path.relative_to(root).as_posix()


def discover(root: Path) -> dict:
    scripts_root = root / "scripts"
    models_root = root / "models"
    addon_root = root / "addon"

    lua_files = sorted(scripts_root.rglob("*.lua")) if scripts_root.exists() else []
    rbxmx_files = (
        sorted(list(models_root.rglob("*.rbxmx")) + list(models_root.rglob("*.rbxm")))
        if models_root.exists()
        else []
    )
    legacy_lua = (
        sorted((addon_root / "bite_by_night_proto").rglob("*.lua"))
        if (addon_root / "bite_by_night_proto").exists()
        else []
    )
    return {
        "scripts_root": scripts_root,
        "models_root": models_root,
        "lua_files": lua_files,
        "rbxmx_files": rbxmx_files,
        "legacy_lua": legacy_lua,
    }


# ---------------------------------------------------------------------------
# Main audit
# ---------------------------------------------------------------------------

def run_audit(root: Path, out_dir: Path) -> dict:
    disc = discover(root)
    scripts_root = disc["scripts_root"]
    models_root = disc["models_root"]
    lua_files = disc["lua_files"]
    rbxmx_files = disc["rbxmx_files"]

    out_dir.mkdir(parents=True, exist_ok=True)

    notes: list[str] = []
    parse_errors: list[dict] = []

    lua_entries: list[dict] = []
    require_edges: list[dict] = []
    lua_net_start: list[dict] = []
    lua_net_strings: list[dict] = []
    lua_hooks: list[dict] = []
    lua_includes: list[dict] = []
    lua_asset_refs: list[dict] = []

    for path in lua_files:
        rel = rel_posix(path, root)
        text = read_text(path)
        entry = {
            "path": rel,
            "bytes": len(text.encode("utf-8", errors="replace")),
            "lines": text.count("\n") + 1,
            "first_comment": first_comment(text),
        }
        lua_entries.append(entry)

        for m in LUA_REQUIRE_RE.finditer(text):
            require_edges.append({"from": rel, "specifier": m.group(1), "line": text.count("\n", 0, m.start()) + 1})
        for m in LUA_NET_START_RE.finditer(text):
            lua_net_start.append({"file": rel, "name": m.group(1), "line": text.count("\n", 0, m.start()) + 1})
        for m in LUA_NET_STRING_RE.finditer(text):
            lua_net_strings.append({"file": rel, "name": m.group(1), "line": text.count("\n", 0, m.start()) + 1})
        for m in LUA_HOOK_RE.finditer(text):
            lua_hooks.append(
                {
                    "file": rel,
                    "event": m.group(1),
                    "id": m.group(2),
                    "line": text.count("\n", 0, m.start()) + 1,
                }
            )
        for m in LUA_INCLUDE_RE.finditer(text):
            lua_includes.append({"file": rel, "target": m.group(1), "line": text.count("\n", 0, m.start()) + 1})

        # Asset references directly inside Lua.
        for m in LUA_ASSET_RE.finditer(text):
            line_start = text.rfind("\n", 0, m.start()) + 1
            line_end = text.find("\n", m.end())
            line = text[line_start : line_end if line_end != -1 else len(text)]
            lowered = line.lower()
            if "animation" in lowered:
                kind = "AnimationId"
            elif "sound" in lowered or "music" in lowered or "audio" in lowered:
                kind = "SoundId"
            elif "image" in lowered or "icon" in lowered:
                kind = "ImageId"
            elif "texture" in lowered:
                kind = "TextureId"
            else:
                kind = "LuaAssetRef"
            asset_id = m.group(1)
            lua_asset_refs.append(
                {
                    "asset_type": kind,
                    "asset_id": asset_id,
                    "uri": "rbxassetid://" + asset_id,
                    "status": "missing" if asset_id == "0" else "external_id",
                    "source_kind": "lua",
                    "source_file": rel,
                    "item_class": "Lua",
                    "property": "rbxassetid",
                    "context": line.strip()[:180],
                    "note": "External Roblox asset referenced from Lua",
                }
            )

    # ------------------------------------------------------------------
    # Model scan
    # ------------------------------------------------------------------
    model_assets: list[dict] = []
    model_classes: Counter = Counter()
    model_errors: list[dict] = []
    model_entries: list[dict] = []

    for path in rbxmx_files:
        rel = rel_posix(path, root)
        refs, classes, err = scan_rbxmx(path, rel)
        model_classes.update(classes)
        model_entries.append(
            {
                "path": rel,
                "bytes": path.stat().st_size,
                "item_count": sum(classes.values()),
                "top_classes": dict(classes.most_common(8)),
                "parse_error": err or "",
            }
        )
        if err:
            model_errors.append({"path": rel, "error": err})
        model_assets.extend(refs)

    all_assets = model_assets + lua_asset_refs

    # Duplicate detection by (asset_type, asset_id) for real IDs.
    pair_counts: Counter = Counter()
    for a in all_assets:
        if a["asset_id"]:
            pair_counts[(a["asset_type"], a["asset_id"])] += 1

    for a in all_assets:
        pair = (a["asset_type"], a["asset_id"])
        a["occurrences"] = pair_counts.get(pair, 0) if a["asset_id"] else 0
        flags = []
        if a["asset_id"] and a["occurrences"] > 1:
            flags.append("duplicate")
        if a["status"] == "external_id":
            flags.append("requires_manual_export")
        if a["status"] == "missing":
            flags.append("missing")
        if a["status"] == "unknown":
            flags.append("unknown")
        a["flags"] = ";".join(flags)

    # ------------------------------------------------------------------
    # Characters
    # ------------------------------------------------------------------
    characters_root = scripts_root / "ReplicatedStorage" / "Characters"
    char_configs: list[Path] = (
        sorted(characters_root.rglob("*Configuration*.lua")) if characters_root.exists() else []
    )
    model_char_root = models_root / "ReplicatedStorage" / "Characters"

    char_rows: list[dict] = []
    config_by_dir: dict[str, dict] = {}
    for cfg in char_configs:
        rel_cfg = rel_posix(cfg, root)
        rel_dir = cfg.parent.relative_to(characters_root).as_posix()
        parts = rel_dir.split("/") if rel_dir else []
        parsed = parse_character_config(cfg)
        config_by_dir[rel_dir] = {"path": rel_cfg, "parsed": parsed}
        if not parts:
            continue
        if parts[0] == "Survivor":
            kind = "survivor"
            character = parts[1] if len(parts) > 1 else "Survivor"
            variant = "/".join(parts[2:]) if len(parts) > 2 else "Normal"
        else:
            kind = "killer"
            character = parts[0]
            variant = "/".join(parts[1:]) if len(parts) > 1 else "Normal"
        char_rows.append(
            {
                "kind": kind,
                "character": character,
                "variant": variant,
                "config_path": rel_cfg,
                "model_path": "",
                "speed": parsed["speed"],
                "run_speed": parsed["run_speed"],
                "health": parsed["health"],
                "stamina": parsed["stamina"],
                "regen": parsed["regen"],
                "dodges": parsed["dodges"],
                "slow_stop": parsed["slow_stop"],
                "damage_json": json.dumps(parsed["damage"], ensure_ascii=False, sort_keys=True),
                "hitbox_json": json.dumps(parsed["hitbox"], ensure_ascii=False, sort_keys=True),
                "extra_json": json.dumps(
                    {"cooldowns": parsed["cooldowns"], "vectors": parsed["vectors"]},
                    ensure_ascii=False,
                    sort_keys=True,
                ),
                "notes": "configuration module"
                + (
                    "; internal non-playable class"
                    if character in {"Corpse", "Lobby"}
                    else "; test variant"
                    if variant == "TestDummy"
                    else ""
                ),
            }
        )

    # Model variants (StarterCharacter.rbxmx) without a matching config are still listed.
    if model_char_root.exists():
        known_dirs = set(config_by_dir.keys())
        for sc in sorted(model_char_root.rglob("StarterCharacter.rbxmx")):
            rel_dir = sc.parent.relative_to(model_char_root).as_posix()
            rel_model = rel_posix(sc, root)
            parts = rel_dir.split("/") if rel_dir else []
            if not parts:
                continue
            if parts[0] == "Survivor":
                kind = "survivor"
                character = parts[1] if len(parts) > 1 else "Survivor"
                variant = "/".join(parts[2:]) if len(parts) > 2 else "Normal"
            else:
                kind = "killer"
                character = parts[0]
                variant = "/".join(parts[1:]) if len(parts) > 1 else "Normal"
            if rel_dir in known_dirs:
                for row in char_rows:
                    if row["config_path"].startswith("scripts/ReplicatedStorage/Characters/" + rel_dir + "/"):
                        row["model_path"] = rel_model
            else:
                char_rows.append(
                    {
                        "kind": kind,
                        "character": character,
                        "variant": variant,
                        "config_path": "",
                        "model_path": rel_model,
                        "speed": "",
                        "run_speed": "",
                        "health": "",
                        "stamina": "",
                        "regen": "",
                        "dodges": "",
                        "slow_stop": "",
                        "damage_json": "",
                        "hitbox_json": "",
                        "extra_json": "",
                        "notes": "model variant; no Configuration.module.lua detected in same folder",
                    }
                )

    # Unique skins (cosmetic hats / effects).
    skin_root = models_root / "ReplicatedStorage" / "UniqueSkins"
    script_skin_root = scripts_root / "ReplicatedStorage" / "UniqueSkins"
    skin_names = set()
    for base in (skin_root, script_skin_root):
        if base.exists():
            for d in sorted(p for p in base.iterdir() if p.is_dir()):
                skin_names.add(d.name)
    for name in sorted(skin_names):
        model_dir = ""
        if (skin_root / name).exists():
            model_dir = rel_posix(skin_root / name, root)
        script_dir = ""
        if (script_skin_root / name).exists():
            script_dir = rel_posix(script_skin_root / name, root)
        char_rows.append(
            {
                "kind": "skin",
                "character": "UniqueSkin",
                "variant": name,
                "config_path": "",
                "model_path": model_dir,
                "speed": "",
                "run_speed": "",
                "health": "",
                "stamina": "",
                "regen": "",
                "dodges": "",
                "slow_stop": "",
                "damage_json": "",
                "hitbox_json": "",
                "extra_json": json.dumps({"scripts": script_dir}, ensure_ascii=False),
                "notes": "unique cosmetic skin folder",
            }
        )

    # ------------------------------------------------------------------
    # Maps / tasks / cutscenes / emotes / abilities
    # ------------------------------------------------------------------
    map_root = models_root / "ServerStorage" / "Assets" / "Maps"
    map_rows: list[dict] = []
    if map_root.exists():
        for d in sorted(p for p in map_root.iterdir() if p.is_dir()):
            files = list(d.rglob("*.rbxmx"))
            subdirs = sorted(p.name for p in d.iterdir() if p.is_dir())
            doors = len(list(d.rglob("Doors/*.rbxmx"))) if (d / "Doors").exists() else 0
            cameras = len(list((d / "Cameras").rglob("*.rbxmx"))) if (d / "Cameras").exists() else 0
            map_rows.append(
                {
                    "map_name": d.name,
                    "kind": "gameplay",
                    "source_path": rel_posix(d, root),
                    "model_files": len(files),
                    "top_folders": ", ".join(subdirs),
                    "doors": doors,
                    "cameras": cameras,
                    "tasks": "",
                    "notes": "Roblox map folder; requires BSP rebuild in Hammer++",
                }
            )

    cutscene_map_root = models_root / "ReplicatedStorage" / "Modules" / "CutscenesFolder" / "CutsceneMaps"
    if cutscene_map_root.exists():
        for d in sorted(p for p in cutscene_map_root.iterdir() if p.is_dir()):
            map_rows.append(
                {
                    "map_name": d.name,
                    "kind": "cutscene",
                    "source_path": rel_posix(d, root),
                    "model_files": len(list(d.rglob("*.rbxmx"))),
                    "top_folders": "",
                    "doors": 0,
                    "cameras": 0,
                    "tasks": "",
                    "notes": "Cutscene-only map; rebuild in Hammer++ or replace with camera sequence",
                }
            )

    task_root_scripts = scripts_root / "ReplicatedStorage" / "Tasks"
    task_root_models = models_root / "ReplicatedStorage" / "Tasks"
    task_entries: list[dict] = []
    seen_tasks = set()
    if task_root_scripts.exists():
        for p in sorted(task_root_scripts.rglob("*")):
            if p.is_file():
                rel_parts = p.relative_to(task_root_scripts).parts
                top = rel_parts[0]
                if len(rel_parts) == 1:
                    top = p.name.replace(".module.lua", "").replace(".lua", "")
                seen_tasks.add(top)
                task_entries.append(
                    {
                        "task": top,
                        "file": rel_posix(p, root),
                        "kind": "script",
                    }
                )
    if task_root_models.exists():
        for p in sorted(task_root_models.rglob("*.rbxmx")):
            rel_parts = p.relative_to(task_root_models).parts
            top = rel_parts[0]
            if len(rel_parts) == 1:
                top = p.stem
            seen_tasks.add(top)
            task_entries.append(
                {
                    "task": top,
                    "file": rel_posix(p, root),
                    "kind": "model",
                }
            )

    cutscene_root = scripts_root / "ReplicatedStorage" / "Modules" / "Cutscenes"
    cutscene_entries: list[dict] = []
    if cutscene_root.exists():
        for p in sorted(cutscene_root.rglob("*.lua")):
            cutscene_entries.append(
                {
                    "name": p.stem.replace(".module", ""),
                    "path": rel_posix(p, root),
                    "group": p.parent.name,
                }
            )

    cutscene_model_root = models_root / "ReplicatedStorage" / "Modules" / "CutscenesFolder"
    cutscene_model_groups: dict[str, list[str]] = defaultdict(list)
    if cutscene_model_root.exists():
        for p in sorted(cutscene_model_root.rglob("*.rbxmx")):
            rel = p.relative_to(cutscene_model_root)
            if len(rel.parts) >= 2:
                cutscene_model_groups[rel.parts[0]].append(rel.as_posix())

    emote_root = scripts_root / "ReplicatedStorage" / "Modules" / "Emotes"
    emote_entries: list[dict] = []
    if emote_root.exists():
        for p in sorted(emote_root.rglob("*.lua")):
            name = p.name.replace(".module.lua", "").replace(".lua", "")
            direct = p.parent == emote_root
            emote_entries.append(
                {
                    "name": name,
                    "path": rel_posix(p, root),
                    "kind": "emote" if direct and name not in {"EmoteClass", "ModuleScript"} else "helper",
                }
            )

    ability_root = scripts_root / "ServerStorage" / "Modules" / "Abilities"
    ability_entries: list[dict] = []
    shared_abilities = {"Ability", "AbilityUtil", "Universal"}
    if ability_root.exists():
        for p in sorted(ability_root.rglob("*.lua")):
            rel = p.relative_to(ability_root)
            parts = rel.parts
            name = p.name.replace(".module.lua", "").replace(".lua", "")
            if len(parts) == 1:
                character = "Shared" if name in shared_abilities else name
                ability = "container" if name not in shared_abilities else name
                kind = "shared" if name in shared_abilities else "container"
            else:
                character = parts[0]
                ability = name
                kind = "helper" if name == "Shared" else "ability"
            ability_entries.append(
                {
                    "character": character,
                    "ability": ability,
                    "kind": kind,
                    "source_path": rel_posix(p, root),
                    "notes": first_comment(read_text(p))[:200],
                }
            )

    # ------------------------------------------------------------------
    # Managers / services / systems
    # ------------------------------------------------------------------
    manager_re = re.compile(r"(Manager|Service|Controller|Handler|Startup)", re.IGNORECASE)
    manager_entries = []
    for path in lua_files:
        if manager_re.search(path.name):
            manager_entries.append(
                {
                    "name": path.name,
                    "path": rel_posix(path, root),
                    "area": path.relative_to(scripts_root).parts[0],
                }
            )

    interest_re = {
        "shop": re.compile(r"(Shop|Store|Purchase|Price|Cost|COST)", re.I),
        "currency": re.compile(r"(Coin|Currency|Cash|FazCoin|Wallet)", re.I),
        "inventory": re.compile(r"(Inventory|Backpack|ItemData)", re.I),
        "daily_rewards": re.compile(r"(Daily|Reward|Login|Streak)", re.I),
        "persistence": re.compile(r"(ProfileStore|PlayerData|DataStore|Save|Template)", re.I),
    }
    systems_files: dict[str, list[str]] = {k: [] for k in interest_re}
    for path in lua_files:
        rel = rel_posix(path, root)
        hay = rel.replace("\\", "/")
        text = read_text(path)
        for key, rx in interest_re.items():
            if rx.search(hay) or rx.search(text):
                systems_files[key].append(rel)

    # ------------------------------------------------------------------
    # Module dependency resolution
    # ------------------------------------------------------------------
    lua_path_set = {rel_posix(p, root): p for p in lua_files}
    by_stem: dict[str, list[str]] = defaultdict(list)
    for rel in lua_path_set:
        stem = rel.rsplit("/", 1)[-1]
        for suffix in (".module.lua", ".server.lua", ".client.lua", ".lua"):
            if stem.endswith(suffix):
                stem = stem[: -len(suffix)]
                break
        by_stem[stem].append(rel)

    def resolve_require(source_rel: str, spec: str) -> str:
        src_dir = source_rel.rsplit("/", 1)[0] if "/" in source_rel else ""
        src_stem_path = source_rel
        for suffix in (".module.lua", ".server.lua", ".client.lua", ".lua"):
            if src_stem_path.endswith(suffix):
                src_stem_path = src_stem_path[: -len(suffix)]
                break
        if spec.startswith("@self/"):
            # Roblox alias: sibling of the module, or a child of the module itself.
            bases = [src_dir + "/" + spec[len("@self/") :], src_stem_path + "/" + spec[len("@self/") :]]
        elif spec.startswith("@game/"):
            bases = ["scripts/" + spec[len("@game/") :]]
        elif spec.startswith("./"):
            bases = [src_dir + "/" + spec[2:]]
        elif spec.startswith("../"):
            parts = (src_dir + "/" + spec).split("/")
            out = []
            for part in parts:
                if part == "..":
                    if out:
                        out.pop()
                elif part and part != ".":
                    out.append(part)
            bases = ["/".join(out)]
        else:
            bases = [spec]

        for base in bases:
            base = base.replace("//", "/")
            candidates = []
            for suffix in (".module.lua", ".server.lua", ".client.lua", ".lua"):
                candidates.append(base + suffix)
            candidates.append(base + "/init.module.lua")
            candidates.append(base + "/init.lua")
            for cand in candidates:
                if cand in lua_path_set:
                    return cand
        # Fall back to unique stem match inside scripts/.
        stem = bases[0].rsplit("/", 1)[-1]
        matches = by_stem.get(stem, [])
        if len(matches) == 1:
            return matches[0]
        return ""

    for edge in require_edges:
        edge["resolved"] = resolve_require(edge["from"], edge["specifier"])

    # ------------------------------------------------------------------
    # Summary
    # ------------------------------------------------------------------
    asset_type_counts = Counter(a["asset_type"] for a in all_assets)
    unique_by_type = defaultdict(set)
    for a in all_assets:
        if a["asset_id"]:
            unique_by_type[a["asset_type"]].add(a["asset_id"])
    status_counts = Counter(a["status"] for a in all_assets)
    flagged = Counter()
    for a in all_assets:
        for flag in a["flags"].split(";"):
            if flag:
                flagged[flag] += 1

    character_names = sorted({r["character"] for r in char_rows if r["kind"] in ("killer", "survivor")})
    killer_names = sorted({r["character"] for r in char_rows if r["kind"] == "killer"})
    survivor_names = sorted({r["character"] for r in char_rows if r["kind"] == "survivor"})
    skin_list = sorted({r["variant"] for r in char_rows if r["kind"] == "skin"})
    variant_list = sorted(
        {f'{r["character"]} / {r["variant"]}' for r in char_rows if r["kind"] in ("killer", "survivor")}
    )

    def counter_to_dict(c: Counter) -> dict:
        return {k: int(v) for k, v in sorted(c.items(), key=lambda kv: (-kv[1], kv[0]))}

    inventory = {
        "schema": "bbn.source_inventory.v1",
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "static_only": True,
        "disclaimer": (
            "Static audit only. No Roblox asset was resolved, downloaded, converted or validated. "
            "Assets marked external_id still require export/replacement."
        ),
        "counts": {
            "lua_files": len(lua_files),
            "rbxmx_models": len(rbxmx_files),
            "legacy_prototype_lua_files": len(disc["legacy_lua"]),
            "manifest_rows": 0,
            "characters": len(character_names),
            "killers": len(killer_names),
            "survivors": len(survivor_names),
            "character_variants": len(variant_list),
            "unique_skins": len(skin_list),
            "maps": len([m for m in map_rows if m["kind"] == "gameplay"]),
            "cutscene_maps": len([m for m in map_rows if m["kind"] == "cutscene"]),
            "abilities": len([a for a in ability_entries if a["kind"] == "ability"]),
            "tasks": len(seen_tasks),
            "cutscenes": len(cutscene_entries),
            "emotes": len([e for e in emote_entries if e["kind"] == "emote"]),
            "managers_services": len(manager_entries),
            "module_dependencies": len(require_edges),
        },
        "characters": char_rows,
        "maps": map_rows,
        "abilities": ability_entries,
        "tasks": task_entries,
        "cutscenes": cutscene_entries,
        "cutscene_models": {k: v for k, v in sorted(cutscene_model_groups.items())},
        "emotes": emote_entries,
        "unique_skins": skin_list,
        "managers_services": manager_entries,
        "systems": systems_files,
        "module_dependencies": require_edges,
        "lua_files": lua_entries,
        "rbxmx_models": model_entries,
        "asset_summary": {
            "total_refs": len(all_assets),
            "by_type": counter_to_dict(asset_type_counts),
            "unique_by_type": {k: len(v) for k, v in sorted(unique_by_type.items())},
            "status": counter_to_dict(status_counts),
            "flags": counter_to_dict(flagged),
        },
        "model_item_classes": counter_to_dict(model_classes),
        "net_messages": {
            "net_Start": lua_net_start,
            "util_AddNetworkString": lua_net_strings,
        },
        "hooks": lua_hooks,
        "includes": lua_includes,
        "parse_errors": model_errors,
        "notes": notes,
    }

    manifest_path = root / "manifest.csv"
    if manifest_path.exists():
        try:
            with manifest_path.open("r", encoding="utf-8-sig", newline="") as fh:
                inventory["counts"]["manifest_rows"] = max(0, sum(1 for _ in fh) - 1)
        except OSError:
            pass

    # ------------------------------------------------------------------
    # CSV writers
    # ------------------------------------------------------------------
    def write_csv(name: str, fieldnames: list[str], rows: list[dict]) -> None:
        with (out_dir / name).open("w", encoding="utf-8-sig", newline="") as fh:
            writer = csv.DictWriter(fh, fieldnames=fieldnames, extrasaction="ignore")
            writer.writeheader()
            for row in rows:
                writer.writerow(row)

    write_csv(
        "characters.csv",
        [
            "kind",
            "character",
            "variant",
            "config_path",
            "model_path",
            "speed",
            "run_speed",
            "health",
            "stamina",
            "regen",
            "dodges",
            "slow_stop",
            "damage_json",
            "hitbox_json",
            "extra_json",
            "notes",
        ],
        char_rows,
    )

    write_csv(
        "maps.csv",
        [
            "map_name",
            "kind",
            "source_path",
            "model_files",
            "top_folders",
            "doors",
            "cameras",
            "tasks",
            "notes",
        ],
        map_rows,
    )

    write_csv(
        "abilities.csv",
        ["character", "ability", "kind", "source_path", "notes"],
        ability_entries,
    )

    animation_rows = [a for a in all_assets if a["asset_type"] == "AnimationId"]
    write_csv(
        "animations.csv",
        [
            "asset_id",
            "status",
            "flags",
            "occurrences",
            "source_kind",
            "source_file",
            "item_class",
            "property",
            "context",
            "uri",
            "note",
        ],
        animation_rows,
    )

    write_csv(
        "assets.csv",
        [
            "asset_type",
            "asset_id",
            "status",
            "flags",
            "occurrences",
            "source_kind",
            "source_file",
            "item_class",
            "property",
            "context",
            "uri",
            "note",
        ],
        all_assets,
    )

    # missing_assets.csv = one row per unique asset reference that cannot be used
    # directly by Garry's Mod without an export/conversion stage.
    missing_rows = []
    seen_pairs = set()
    for a in all_assets:
        asset_type = a["asset_type"]
        asset_id = a["asset_id"]
        key = (asset_type, asset_id, a["uri"])
        if key in seen_pairs:
            continue
        seen_pairs.add(key)
        if a["status"] == "external_id":
            reason = "external Roblox asset id; file is not in the repository"
        elif a["status"] == "missing":
            reason = "asset reference is empty or id=0"
        elif a["status"] == "unknown":
            reason = "unresolved content uri; cannot verify local availability"
        else:
            reason = "embedded reference"
        missing_rows.append(
            {
                "asset_type": asset_type,
                "asset_id": asset_id,
                "status": a["status"],
                "flags": a["flags"],
                "occurrences": a["occurrences"],
                "reason": reason,
                "required_stage": REQUIRED_MANUAL_STAGE.get(asset_type, REQUIRED_MANUAL_STAGE["Unknown"]),
                "first_source": a["source_file"],
                "uri": a["uri"],
            }
        )

    write_csv(
        "missing_assets.csv",
        [
            "asset_type",
            "asset_id",
            "status",
            "flags",
            "occurrences",
            "reason",
            "required_stage",
            "first_source",
            "uri",
        ],
        missing_rows,
    )

    with (out_dir / "source_inventory.json").open("w", encoding="utf-8") as fh:
        json.dump(inventory, fh, ensure_ascii=False, indent=2)

    return inventory


def main() -> int:
    parser = argparse.ArgumentParser(description="Static audit of Bite by Night Roblox source")
    parser.add_argument("--root", default=None, help="repository root (default: parent of tools/)")
    parser.add_argument("--out", default=None, help="output directory (default: <root>/generated)")
    args = parser.parse_args()

    if args.root:
        root = Path(args.root).resolve()
    else:
        root = Path(__file__).resolve().parent.parent
    out_dir = Path(args.out).resolve() if args.out else root / "generated"

    if not (root / "scripts").exists() or not (root / "models").exists():
        print(f"ERROR: scripts/ or models/ not found under {root}", file=sys.stderr)
        return 2

    inv = run_audit(root, out_dir)
    c = inv["counts"]
    a = inv["asset_summary"]
    print("=== Bite by Night static source audit ===")
    print(f"Lua files:           {c['lua_files']}")
    print(f"RBXMX models:        {c['rbxmx_models']}")
    print(f"Characters:          {c['characters']} (killers {c['killers']}, survivors {c['survivors']})")
    print(f"Character variants:  {c['character_variants']}")
    print(f"Unique skins:        {c['unique_skins']}")
    print(f"Maps:                {c['maps']} gameplay + {c['cutscene_maps']} cutscene")
    print(f"Abilities:           {c['abilities']}")
    print(f"Tasks:               {c['tasks']}")
    print(f"Cutscenes:           {c['cutscenes']}")
    print(f"Emotes:              {c['emotes']}")
    print(f"Managers/services:   {c['managers_services']}")
    print(f"Asset refs:          {a['total_refs']} total")
    for k, v in a["by_type"].items():
        print(f"  {k:<22} {v:>7} refs / {a['unique_by_type'].get(k, 0)} unique")
    print(f"Asset status:        {a['status']}")
    print(f"Asset flags:         {a['flags']}")
    if inv["parse_errors"]:
        print(f"Parse errors:        {len(inv['parse_errors'])}")
        for e in inv["parse_errors"][:10]:
            print(f"  {e['path']}: {e['error']}")
    print(f"Output:              {out_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

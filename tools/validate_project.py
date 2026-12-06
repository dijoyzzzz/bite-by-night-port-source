#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Bite by Night full port - static project validation.

This is intentionally a STATIC check. It does not execute Lua, does not load
Garry's Mod and cannot prove runtime correctness. It only verifies structure,
path references, obvious duplicates and forbidden patterns.

Exit code:
  0 = no errors (warnings may exist)
  1 = validation errors
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

try:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    sys.stderr.reconfigure(encoding="utf-8", errors="replace")
except Exception:
    pass

ADDON_REL = Path("addon") / "bite_by_night"
GAMEMODE_REL = ADDON_REL / "gamemodes" / "bitebynight" / "gamemode"

REQUIRED_FILES = [
    ADDON_REL / "addon.json",
    ADDON_REL / "gamemodes" / "bitebynight" / "bitebynight.txt",
    GAMEMODE_REL / "shared.lua",
    GAMEMODE_REL / "init.lua",
    GAMEMODE_REL / "cl_init.lua",
    GAMEMODE_REL / "core" / "sh_enums.lua",
    GAMEMODE_REL / "core" / "sh_config.lua",
    GAMEMODE_REL / "core" / "sh_loader.lua",
    GAMEMODE_REL / "round" / "sv_state.lua",
    GAMEMODE_REL / "ui" / "cl_boot.lua",
]

INCLUDE_RE = re.compile(r"""(?:include|AddCSLuaFile|dofile)\s*\(\s*['"]([^'"]+)['"]\s*\)""")
NET_STRING_RE = re.compile(r"""util\.AddNetworkString\s*\(\s*([^)]+?)\s*\)""")
NET_START_RE = re.compile(r"""net\.Start\s*\(\s*([^)]+?)\s*\)""")
HOOK_ADD_RE = re.compile(r"""hook\.(?:Add|AddPost)\s*\(\s*['"][^'"]+['"]\s*,\s*['"]([^'"]+)['"]""")
REQUIRE_RE = re.compile(r"""\brequire\s*\(""")
ABS_PATH_RE = re.compile(r"""(?<![A-Za-z])[A-Za-z]:[\\/]|/Users/|/home/|[\\/]Users[\\/]""")
ROBLOX_SOURCE_SUFFIXES = {".rbxmx", ".rbxm", ".rbxl", ".rbxlx", ".rbxs", ".rbxmk"}
ROBLOX_API_RE = re.compile(r"""\bgame\s*:\s*GetService\s*\(|\bInstance\.new\s*\(""")
LUA_STRING_OR_COMMENT_RE = re.compile(
    r"""--\[\[.*?\]\]|--[^\n]*|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'""",
    re.DOTALL,
)


class Report:
    def __init__(self) -> None:
        self.errors: list[str] = []
        self.warnings: list[str] = []

    def error(self, msg: str) -> None:
        self.errors.append(msg)

    def warn(self, msg: str) -> None:
        self.warnings.append(msg)

    def ok(self, msg: str) -> None:
        print(f"[OK]    {msg}")

    def print_summary(self) -> int:
        print("")
        for msg in self.errors:
            print(f"[ERROR] {msg}")
        for msg in self.warnings:
            print(f"[WARN]  {msg}")
        print("")
        print("STATIC VALIDATION ONLY - Lua was not executed and Garry's Mod APIs were not loaded.")
        print(f"Errors: {len(self.errors)}  Warnings: {len(self.warnings)}")
        return 1 if self.errors else 0


def read_text(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def strip_lua_strings_and_comments(text: str) -> str:
    """Replace comments and string literals with spaces, preserving newlines."""
    def repl(match: re.Match) -> str:
        chunk = match.group(0)
        return "".join("\n" if ch == "\n" else " " for ch in chunk)

    return LUA_STRING_OR_COMMENT_RE.sub(repl, text)


def balance_issues(text: str) -> list[str]:
    clean = strip_lua_strings_and_comments(text)
    pairs = {"{": "}", "(": ")", "[": "]"}
    closing = {v: k for k, v in pairs.items()}
    stack: list[tuple[str, int]] = []
    line = 1
    issues: list[str] = []
    for ch in clean:
        if ch == "\n":
            line += 1
        elif ch in pairs:
            stack.append((ch, line))
        elif ch in closing:
            if not stack:
                issues.append(f"unexpected '{ch}' at line {line}")
            else:
                opener, opened_line = stack.pop()
                if opener != closing[ch]:
                    issues.append(f"mismatched '{opener}' at line {opened_at} with '{ch}' at line {line}")
    for opener, opened_line in stack:
        issues.append(f"unclosed '{opener}' opened at line {opened_line}")
    return issues


def normalize_net_expr(expr: str) -> str:
    expr = expr.strip()
    if (expr.startswith('"') and expr.endswith('"')) or (expr.startswith("'") and expr.endswith("'")):
        return expr[1:-1]
    return re.sub(r"\s+", "", expr)


def main() -> int:
    parser = argparse.ArgumentParser(description="Static validation for the Bite by Night full port")
    parser.add_argument("--root", default=None, help="repository root (default: parent of tools/)")
    args = parser.parse_args()

    root = Path(args.root).resolve() if args.root else Path(__file__).resolve().parent.parent
    report = Report()

    print("=== Bite by Night static project validation ===")
    print(f"Root: {root}")
    print("")

    # 1. Required files -----------------------------------------------------
    missing = [rel for rel in REQUIRED_FILES if not (root / rel).is_file()]
    if missing:
        for rel in missing:
            report.error(f"required file missing: {rel.as_posix()}")
    else:
        report.ok("all required scaffold files exist")

    addon_dir = root / ADDON_REL
    gm_dir = root / GAMEMODE_REL

    # 2. addon.json ---------------------------------------------------------
    addon_json = root / ADDON_REL / "addon.json"
    if addon_json.is_file():
        try:
            data = json.loads(read_text(addon_json))
            if not isinstance(data, dict) or not data.get("title"):
                report.error("addon.json must be a JSON object with a title")
            else:
                report.ok("addon.json is valid JSON")
        except json.JSONDecodeError as exc:
            report.error(f"addon.json is not valid JSON: {exc}")

    # 3. gamemode txt -------------------------------------------------------
    gm_txt = root / ADDON_REL / "gamemodes" / "bitebynight" / "bitebynight.txt"
    if gm_txt.is_file():
        txt = read_text(gm_txt)
        if '"bitebynight"' not in txt or '"name"' not in txt:
            report.error("bitebynight.txt must declare the gamemode name and a name field")
        else:
            report.ok("bitebynight.txt declares the gamemode")

    # 4. Roblox source files inside addon ----------------------------------
    if addon_dir.exists():
        bad_sources = [
            p for p in addon_dir.rglob("*") if p.is_file() and p.suffix.lower() in ROBLOX_SOURCE_SUFFIXES
        ]
        if bad_sources:
            for p in bad_sources:
                report.error(f"Roblox source file copied into addon: {p.relative_to(root).as_posix()}")
        else:
            report.ok("no .rbxmx/.rbxm/.rbxl files inside addon/bite_by_night")

    # 5. Lua structural checks ---------------------------------------------
    lua_files = sorted(addon_dir.rglob("*.lua")) if addon_dir.exists() else []
    if not lua_files:
        report.error("no Lua files found inside addon/bite_by_night")
        return report.print_summary()

    include_targets: list[tuple[str, str]] = []
    net_registered: list[tuple[str, str]] = []
    net_started: list[tuple[str, str]] = []
    hook_ids: list[tuple[str, str]] = []

    for path in lua_files:
        rel = path.relative_to(root).as_posix()
        text = read_text(path)

        if REQUIRE_RE.search(text):
            report.error(f"external require() forbidden in {rel}")

        if ROBLOX_API_RE.search(text):
            report.error(f"Roblox API (game:GetService / Instance.new) found in {rel}")

        for m in INCLUDE_RE.finditer(text):
            include_targets.append((rel, m.group(1)))

        for m in NET_STRING_RE.finditer(text):
            net_registered.append((rel, normalize_net_expr(m.group(1))))
        for m in NET_START_RE.finditer(text):
            net_started.append((rel, normalize_net_expr(m.group(1))))
        for m in HOOK_ADD_RE.finditer(text):
            hook_ids.append((rel, m.group(1)))

        # Config-like files must have balanced tables.
        if "config" in path.name.lower() or path.name in {"sh_enums.lua"}:
            issues = balance_issues(text)
            if issues:
                for issue in issues:
                    report.error(f"unbalanced Lua structure in {rel}: {issue}")

    report.ok(f"scanned {len(lua_files)} Lua files (static only)")

    # 6. include / AddCSLuaFile targets ------------------------------------
    bad_includes = 0
    for source, target in include_targets:
        if target.startswith("@") or "://" in target:
            report.error(f"{source}: unsupported include target '{target}'")
            bad_includes += 1
            continue
        candidates = [
            gm_dir / target,
            addon_dir / target,
            addon_dir / "lua" / target,
            (root / "addon") / target,
        ]
        if not target.endswith(".lua"):
            candidates += [c.with_suffix(c.suffix + ".lua") for c in list(candidates)]
        if not any(c.is_file() for c in candidates):
            report.error(f"{source}: include/AddCSLuaFile target does not exist: {target}")
            bad_includes += 1
    if bad_includes == 0:
        report.ok(f"all {len(include_targets)} include/AddCSLuaFile targets resolve to files")

    # 7. Network message duplicates ----------------------------------------
    reg_counts: dict[str, int] = {}
    for _rel, name in net_registered:
        reg_counts[name] = reg_counts.get(name, 0) + 1
    duplicate_net = [name for name, count in reg_counts.items() if count > 1]
    if duplicate_net:
        for name in duplicate_net:
            report.error(f"duplicate util.AddNetworkString: {name}")
    else:
        report.ok(f"no duplicate network registrations ({len(net_registered)} total)")

    registered_names = set(reg_counts)
    for rel, name in net_started:
        # Only literal registrations can be checked; expressions are trusted to the module.
        if name and '"' not in name and "'" not in name and name not in registered_names:
            if re.match(r"^[A-Za-z0-9_]+$", name):
                report.warn(f"{rel}: net.Start('{name}') has no matching literal util.AddNetworkString")

    # 8. Hook ID duplicates ------------------------------------------------
    hook_counts: dict[str, int] = {}
    for _rel, hook_id in hook_ids:
        hook_counts[hook_id] = hook_counts.get(hook_id, 0) + 1
    duplicate_hooks = [hook_id for hook_id, count in hook_counts.items() if count > 1]
    if duplicate_hooks:
        for hook_id in duplicate_hooks:
            report.error(f"duplicate hook ID: {hook_id}")
    else:
        report.ok(f"no duplicate hook IDs ({len(hook_ids)} total)")

    # 9. Absolute local paths ----------------------------------------------
    abs_hits = 0
    for path in lua_files + [addon_json] if addon_json.is_file() else lua_files:
        rel = path.relative_to(root).as_posix()
        for m in ABS_PATH_RE.finditer(read_text(path)):
            line = read_text(path).count("\n", 0, m.start()) + 1
            report.error(f"absolute local path in {rel}:{line}")
            abs_hits += 1
    if abs_hits == 0:
        report.ok("no absolute local paths inside the addon")

    # 10. Legacy isolation --------------------------------------------------
    legacy_loader = root / "addon" / "bite_by_night_proto" / "lua" / "autorun" / "bbn_loader.lua"
    if legacy_loader.is_file():
        legacy_text = read_text(legacy_loader)
        if 'ActiveGamemode() == "bitebynight"' in legacy_text:
            report.ok("legacy prototype loader is guarded against the full port gamemode")
        else:
            report.warn("legacy prototype loader has no bitebynight guard")

    return report.print_summary()


if __name__ == "__main__":
    raise SystemExit(main())

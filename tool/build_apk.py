#!/usr/bin/env python3
"""Build a starter Flutter APK and place it in the sibling local-output folder."""

import argparse
import re
import shutil
import subprocess
import tempfile
from pathlib import Path


UPLOAD_ROOT = Path(__file__).resolve().parents[1]
TEMPLATE_ROOT = UPLOAD_ROOT.parent
APP_ROOT = UPLOAD_ROOT / "App Code"
OUTPUT_ROOT = TEMPLATE_ROOT / "Not Uploaded to Github" / "APK's (Test,Uploaded and To be Uploaded)"

parser = argparse.ArgumentParser(description="Build an APK from App Code")
parser.add_argument("mode", choices=("test", "production"))
parser.add_argument(
    "--app-slug",
    default="new-app",
    help="Output filename prefix, for example my-app",
)
args = parser.parse_args()

if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", args.app_slug):
    parser.error("--app-slug must use lowercase letters, numbers, and hyphens")
if not (APP_ROOT / "pubspec.yaml").is_file():
    raise SystemExit(f"Flutter project not found: {APP_ROOT}")

version_text = (APP_ROOT / "pubspec.yaml").read_text(encoding="utf-8")
version_match = re.search(
    r"(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+)(?:\+[0-9]+)?\s*$",
    version_text,
)
if not version_match:
    raise SystemExit(f"Could not read app version from {APP_ROOT / 'pubspec.yaml'}")
app_version = version_match.group(1)

build_type = "debug" if args.mode == "test" else "release"
output_folder = "Test" if args.mode == "test" else "To be Uploaded"
with tempfile.TemporaryDirectory(prefix="xeta-app-manager-") as temp_dir:
    staged_app = Path(temp_dir) / "AppCode"
    shutil.copytree(
        APP_ROOT,
        staged_app,
        ignore=shutil.ignore_patterns(
            ".dart_tool",
            ".flutter-plugins-dependencies",
            ".pub",
            "build",
            ".gradle",
        ),
    )
    key_dir = TEMPLATE_ROOT.parent.parent / "Xeta App Manager" / "keys"
    key_files = sorted(key_dir.glob("*.json"))
    if not key_files:
        raise SystemExit(f"Google service account key not found in {key_dir}")
    staged_key = staged_app / "assets" / "service_account.json"
    staged_key.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(key_files[0], staged_key)
    subprocess.run(
        ["flutter", "build", "apk", f"--{build_type}"],
        cwd=staged_app,
        check=True,
    )

    source = (
        staged_app
        / "build"
        / "app"
        / "outputs"
        / "flutter-apk"
        / f"app-{build_type}.apk"
    )
    target_dir = OUTPUT_ROOT / output_folder
    target_dir.mkdir(parents=True, exist_ok=True)
    base_name = f"{args.app_slug}-{args.mode}-v{app_version}"
    target = target_dir / f"{base_name}.apk"
    copy_index = 2
    while target.exists():
        target = target_dir / f"{base_name}-{copy_index}.apk"
        copy_index += 1
    shutil.copy2(source, target)
print(target)

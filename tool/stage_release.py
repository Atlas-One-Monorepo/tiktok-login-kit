"""Export only committed package sources. Never publish from this script."""

import argparse
import subprocess
import tempfile
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PACKAGES = (
    "tiktok_login_platform_interface",
    "tiktok_login_android",
    "tiktok_login_ios",
    "tiktok_login",
)


def run(*args, cwd=ROOT):
    subprocess.run(args, cwd=cwd, check=True)


def export(stage):
    archive = subprocess.check_output(["git", "archive", "HEAD:packages"], cwd=ROOT)
    subprocess.run(["tar", "-xf", "-"], input=archive, cwd=stage, check=True)
    for name in (*PACKAGES, "tiktok_login/example"):
        manifest = stage / name / "pubspec.yaml"
        content = manifest.read_text()
        setting = "\nresolution: workspace\n"
        if content.count(setting) != 1:
            raise RuntimeError(f"Unexpected workspace settings in {manifest}")
        manifest.write_text(content.replace(setting, ""))


def check(stage):
    # The hosted versions may not exist yet. Keep the overrides outside the
    # shipping directories by using this disposable export only for checks.
    for name in PACKAGES:
        package = stage / name
        if name != PACKAGES[0]:
            deps = PACKAGES[:3] if name == "tiktok_login" else PACKAGES[:1]
            (package / "pubspec_overrides.yaml").write_text(
                "dependency_overrides:\n"
                + "".join(f"  {dep}:\n    path: ../{dep}\n" for dep in deps)
            )
        run("dart", "pub", "publish", "--dry-run", cwd=package)
    example = stage / "tiktok_login/example"
    (example / "pubspec_overrides.yaml").write_text(
        "dependency_overrides:\n"
        + "".join(f"  {dep}:\n    path: ../../{dep}\n" for dep in PACKAGES[:3])
    )
    run("flutter", "pub", "get", cwd=example)
    run("flutter", "test", "--no-pub", cwd=example)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if subprocess.check_output(["git", "status", "--porcelain"], cwd=ROOT):
        parser.error("Commit or set aside pending changes before export")
    if args.check:
        with tempfile.TemporaryDirectory(prefix="login-check-") as path:
            export(Path(path))
            check(Path(path))
    else:
        destination = Path(tempfile.mkdtemp(prefix="login-release-"))
        export(destination)
        print(destination)

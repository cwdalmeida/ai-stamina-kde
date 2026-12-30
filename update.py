#!/usr/bin/env python3
"""Update AI Stamina for KDE.

Switches to main, pulls, reinstalls, restarts Plasma, and checks the result.

Usage: python3 update.py [--no-restart]
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

PROJECT = Path(__file__).resolve().parent
BRANCH = "main"
WIDGET_ID = "io.github.cwdalmeida.aistamina"


def step(message: str) -> None:
    print(f"\n==> {message}", flush=True)


def git(*args: str) -> str:
    return subprocess.run(
        ["git", "-C", str(PROJECT), *args],
        check=True, capture_output=True, text=True,
    ).stdout.strip()


def widget_version(package: Path) -> str | None:
    try:
        metadata = json.loads((package / "metadata.json").read_text(encoding="utf-8"))
        return metadata["KPlugin"]["Version"]
    except (OSError, ValueError, KeyError):
        return None


def helper_version() -> str | None:
    # The same python3 that install.sh installs the helper with.
    result = subprocess.run(
        ["python3", "-m", "ai_stamina_kde", "--version"],
        cwd=Path.home(), capture_output=True, text=True,
    )
    return result.stdout.strip() if result.returncode == 0 else None


def check_requirements() -> None:
    if os.geteuid() == 0:
        sys.exit("Run this as your own user, without sudo.")
    missing = [name for name in ("git", "python3", "kpackagetool6") if not shutil.which(name)]
    if missing:
        sys.exit(f"Required commands not found: {', '.join(missing)}")
    if subprocess.run(["python3", "-m", "pip", "--version"], capture_output=True).returncode != 0:
        sys.exit("pip is not available for python3. Install it with your distribution's packages.")
    if not (PROJECT / ".git").exists():
        sys.exit(f"{PROJECT} is not a Git clone, so it cannot be updated with git pull.")


def pull() -> None:
    branch = git("branch", "--show-current")
    if branch != BRANCH:
        print(f"Switching from '{branch or 'no branch'}' to '{BRANCH}'.", flush=True)
        # Commits on the other branch stay there. Git refuses to switch when
        # that would overwrite uncommitted changes.
        result = subprocess.run(["git", "-C", str(PROJECT), "switch", BRANCH])
        if result.returncode != 0:
            sys.exit(f"Could not switch to '{BRANCH}' (see above). Nothing was installed.")
    if changes := git("status", "--short", "--untracked-files=no"):
        print(f"Local changes are kept and will be installed too:\n{changes}", flush=True)
    before = git("rev-parse", "HEAD")
    # Fast-forward only: never creates a merge or touches local commits.
    result = subprocess.run(
        ["git", "-C", str(PROJECT), "pull", "--ff-only", "origin", BRANCH]
    )
    if result.returncode != 0:
        sys.exit("git pull failed (see above). Nothing was installed.")
    after = git("rev-parse", "HEAD")
    if before != after:
        print("New commits:\n" + git("log", "--oneline", f"{before}..{after}"), flush=True)


def install(restart: bool) -> None:
    # Run through sh: synced folders may drop the executable permission.
    command = ["sh", str(PROJECT / "scripts" / "install.sh")]
    if restart:
        command.append("--restart-plasma")
    if subprocess.run(command).returncode != 0:
        sys.exit("The installation failed (see above).")


def verify(restarted: bool) -> None:
    expected = widget_version(PROJECT / "plasmoid")
    data_home = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local" / "share")
    widget = widget_version(data_home / "plasma" / "plasmoids" / WIDGET_ID)
    helper = helper_version()
    print(f"Project: {expected}\nWidget:  {widget}\nHelper:  {helper}")
    if expected is None or widget != expected or helper != expected:
        sys.exit("The installed versions do not match the project.")
    print(f"\nAI Stamina for KDE {expected} is up to date.")
    if not restarted:
        print("Restart Plasma or log in again to load it.")


def main() -> None:
    parser = argparse.ArgumentParser(description="Update AI Stamina for KDE.")
    parser.add_argument(
        "--no-restart", action="store_true",
        help="do not restart Plasma after installing",
    )
    restart = not parser.parse_args().no_restart

    step("Checking requirements")
    check_requirements()
    step("Getting the latest version")
    pull()
    step("Installing" + (" and restarting Plasma" if restart else ""))
    install(restart)
    step("Checking the installed versions")
    verify(restart)


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        sys.exit(f"{' '.join(error.cmd)} failed: {error.stderr.strip()}")
    except KeyboardInterrupt:
        sys.exit("\nCancelled.")

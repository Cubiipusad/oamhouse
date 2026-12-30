"""Exercise both exported projects in isolated Godot processes on loopback.

The editor executable supplies the test runner. Each process reads game
code and assets straight from one release executable via --main-pack.
"""
from pathlib import Path
import argparse
import contextlib
import os
import shutil
import socket
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parent.parent
args = argparse.ArgumentParser(description=__doc__)
args.add_argument("--engine", default=os.environ.get("GODOT_BIN", "godot"))
args.add_argument("--host", type=Path, default=ROOT / "Windows/OAM House 6.exe")
args.add_argument("--guest", type=Path, default=ROOT / "Linux/OAM House 6.x86_64")
opt = args.parse_args()
engine = shutil.which(opt.engine)
if not engine:
    raise SystemExit("Set GODOT_BIN or --engine to a Godot 4.7.2 editor executable.")


def run(directory):
    # The review folder is explicitly excluded from both exports.
    for name in ("walkthrough", "experience", "workstations", "shared_work"):
        src = (ROOT / f"review/{name}.gd").read_text(encoding="utf-8")
        src = src.replace('extends "res://review/', f'extends "{directory.as_posix()}/')
        src = src.replace('ProjectSettings.globalize_path("res://art/land_2.jpg")',
                          'dir.path_join("example.jpg")')
        (directory / f"{name}.gd").write_text(src, encoding="utf-8")
    shutil.copyfile(ROOT / "art/land_2.jpg", directory / "example.jpg")
    with socket.socket() as probe:
        probe.bind(("127.0.0.1", 0))
        port = probe.getsockname()[1]
    jobs = {}
    with contextlib.ExitStack() as logs:
        try:
            for role, app in (("host", opt.host), ("guest", opt.guest)):
                home = directory / role
                home.mkdir()
                env = dict(os.environ)
                for key in ("APPDATA", "LOCALAPPDATA", "HOME", "XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME"):
                    env[key] = str(home)
                stream = logs.enter_context((home / "stdout").open("wb"))
                cmd = [engine, "--headless", "--audio-driver", "Dummy", "--max-fps", "60",
                       "--quit-after", "9200", "--log-file", str(home / "godot.log"),
                       "--main-pack", str(app.resolve(strict=True)), "--script",
                       str(directory / "shared_work.gd"), "--", str(directory), role, str(port)]
                jobs[role] = subprocess.Popen(
                    cmd, env=env, cwd=home, stdout=stream, stderr=subprocess.STDOUT,
                    creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
            for job in jobs.values():
                job.wait(timeout=180)
        finally:
            for job in jobs.values():
                if job.poll() is None:
                    job.kill()
                    job.wait()
    ok = True
    for role, job in jobs.items():
        text = (directory / role / "stdout").read_text(encoding="utf-8", errors="replace")
        checks = [s for s in text.splitlines() if s.startswith(f"Shared work {role}")]
        if job.returncode or len(checks) != 1 or not checks[0].endswith("failures 0") or "SCRIPT ERROR" in text:
            print(role, "failed", job.returncode, text[-2400:])
            ok = False
        else:
            print(checks[0])
    return 0 if ok else 1


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="OAM-visit-") as tmp:
        raise SystemExit(run(Path(tmp).resolve()))

"""Package the two embedded Godot releases without any player or test data.

Run after exporting both presets. Pass --verify-to DIR to keep extracted
binaries for isolated checks. Write only the four listed files per player.
"""
import argparse
import gzip
import hashlib
from pathlib import Path
import stat
import tarfile
import zipfile
import shutil

ROOT = Path(__file__).resolve().parent.parent
DEFAULT = ROOT.parent / "OAM House releases" / "Edition 06"
WIN = ROOT / "Windows/OAM House 6.exe"
LINUX = ROOT / "Linux/OAM House 6.x86_64"
DOCS = {"Start here.txt": ROOT / "tools/Play.txt", "Work systems.md": ROOT / "Work systems.md",
        "Notices.txt": ROOT / "Windows/Notices.txt"}
STAMP = 1798502400


def sha(source):
    return hashlib.file_digest(source, "sha256").hexdigest()


def digest(file):
    with file.open("rb") as reader:
        return sha(reader)


def contents(binary):
    paths = {binary.name: binary, **DOCS}
    return {f"OAM House/{name}": path for name, path in paths.items()}


def check(exe, header):
    with exe.open("rb") as source:
        if source.read(len(header)) != header:
            raise ValueError(f"Missing executable header in {exe}")
        source.seek(-4, 2)
        if source.read() != b"GDPC":
            raise ValueError(f"Missing embedded project in {exe}")


def windows(target):
    with zipfile.ZipFile(target, "w") as package:
        for name, path in contents(WIN).items():
            item = zipfile.ZipInfo(name, (2026, 12, 29, 0, 0, 0))
            item.compress_type = zipfile.ZIP_DEFLATED
            item.external_attr = (stat.S_IFREG | (0o755 if path == WIN else 0o644)) << 16
            with path.open("rb") as src, package.open(item, "w") as dst:
                shutil.copyfileobj(src, dst, 1024 * 1024)


def linux(target):
    with target.open("wb") as raw, gzip.GzipFile(filename="", mode="wb", fileobj=raw, mtime=0, compresslevel=6) as gz:
        with tarfile.open(fileobj=gz, mode="w|", format=tarfile.USTAR_FORMAT) as package:
            for name, path in contents(LINUX).items():
                item = tarfile.TarInfo(name)
                item.size = path.stat().st_size
                item.mtime = STAMP
                item.mode = 0o755 if path == LINUX else 0o644
                with path.open("rb") as source:
                    package.addfile(item, source)


def verify(path, binary, destination):
    expected = contents(binary)
    win = binary == WIN
    with (zipfile.ZipFile(path) if win else tarfile.open(path, "r|gz")) as package:
        members = package.infolist() if win else package
        seen = set()
        for item in members:
            key = item.filename if win else item.name
            if key in seen or key not in expected:
                raise ValueError(f"Unexpected entry {key}")
            seen.add(key)
            original = expected[key]
            if not win and (not item.isfile() or item.mode != (0o755 if original == binary else 0o644)):
                raise ValueError(f"Invalid tar mode {key}")
            with (package.open(item) if win else package.extractfile(item)) as src:
                if destination:
                    out = destination / ("Windows" if win else "Linux") / key
                    out.parent.mkdir(parents=True, exist_ok=True)
                    with out.open("wb") as dst:
                        shutil.copyfileobj(src, dst, 1024 * 1024)
                    out.chmod(0o755 if original == binary else 0o644)
                    got = digest(out)
                else:
                    h = hashlib.sha256()
                    for block in iter(lambda: src.read(1024 * 1024), b""):
                        h.update(block)
                    got = h.hexdigest()
            if got != digest(original):
                raise ValueError(f"Hash mismatch for {key}")
        if set(expected) != seen:
            raise ValueError("Missing release files")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=DEFAULT)
    parser.add_argument("--verify-to", type=Path)
    parser.add_argument("--check", action="store_true", help="Verify existing release packages only")
    args = parser.parse_args()
    check(WIN, b"MZ")
    check(LINUX, b"\x7fELF\x02\x01")
    args.out.mkdir(parents=True, exist_ok=True)
    sums = []
    for binary, build, extension in ((WIN, windows, "Windows.zip"), (LINUX, linux, "Linux.tar.gz")):
        archive = args.out / f"OAM House 6 - {extension}"
        if not args.check:
            stage = archive.with_suffix(archive.suffix + ".pending")
            build(stage)
            verify(stage, binary, args.verify_to)
            stage.replace(archive)
        else:
            verify(archive, binary, args.verify_to)
        sums.append(f"{digest(archive)}  {archive.name}\n")
        print(f"Verified {archive}  {archive.stat().st_size:,} bytes")
    expected = "".join(sums)
    checksum = args.out / "SHA256SUMS.txt"
    if args.check:
        if checksum.read_text(encoding="ascii") != expected:
            raise ValueError("Archive checksums do not match")
    else:
        checksum.write_text(expected, encoding="ascii", newline="\n")


if __name__ == "__main__":
    main()

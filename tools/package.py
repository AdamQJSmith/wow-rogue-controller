"""Build and test the exact folder a player will extract."""
from hashlib import sha256
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT/"AdamController"
MODULES = ["Layout.lua", "Rotation.lua", "Review.lua", "Advisor.lua"]
FILES = ["AdamController.toc", *MODULES, "START-HERE.txt"]


def main():
    manifest = (ADDON/FILES[0]).read_text(encoding="utf-8-sig").splitlines()
    if [s.strip() for s in manifest if s.strip() and not s.startswith("#")] != MODULES:
        raise SystemExit("Check the module list and load order before packaging.")
    subprocess.run([sys.executable, str(ROOT/"tools"/"maps.py"), "--check"], check=True)
    dest = ROOT/"dist"/"AdamController.zip"
    dest.parent.mkdir(exist_ok=True)
    with TemporaryDirectory(dir=dest.parent) as tmp:
        archive = Path(tmp)/dest.name
        with ZipFile(archive, "w") as output:
            for name in FILES:
                item = ZipInfo("AdamController/"+name, (2020, 1, 1, 0, 0, 0))
                item.create_system = 3
                item.external_attr = 0o100644 << 16
                output.writestr(item, (ADDON/name).read_bytes(), ZIP_DEFLATED, compresslevel=9)
        with ZipFile(archive) as z:
            if z.testzip() or z.namelist() != ["AdamController/"+n for n in FILES]:
                raise SystemExit("Invalid ZIP contents.")
            z.extractall(tmp)
        subprocess.run([sys.executable, str(ROOT/"Tests"/"check.py"), "--installed",
                        str(Path(tmp)/"AdamController")], check=True)
        archive.replace(dest)
    print(sha256(dest.read_bytes()).hexdigest(), dest.name)


if __name__ == "__main__":
    main()

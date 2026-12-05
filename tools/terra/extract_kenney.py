"""Copy only the named CC0 sci-fi audio variations used by the NOVA sound pass."""
import sys
import zipfile
from pathlib import Path, PurePosixPath

with zipfile.ZipFile(sys.argv[1]) as archive:
    files = {PurePosixPath(name).name.casefold(): name for name in archive.namelist() if not name.endswith("/")}
    notice = archive.read(files["license.txt"])
    assert b"CC0" in notice or b"Creative Commons Zero" in notice
    dest = Path(sys.argv[2])
    dest.mkdir(parents=True, exist_ok=True)
    (dest / "LICENSE.txt").write_bytes(notice)
    for family in (
        "laserSmall", "laserRetro", "laserLarge", "impactMetal",
        "explosionCrunch", "forceField", "thrusterFire",
    ):
        for variation in range(3):
            filename = f"{family}_{variation:03d}.ogg"
            content = archive.read(files[filename.casefold()])
            assert content.startswith(b"OggS"), filename
            (dest / filename).write_bytes(content)

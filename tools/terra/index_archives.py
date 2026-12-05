"""Read release archives without installing or executing their contents."""
from collections import Counter
import hashlib
import io
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import zipfile

def archive_index(zf, depth=0):
    entries = [i for i in zf.infolist() if not i.is_dir()]
    extensions = Counter(Path(i.filename).suffix.lower() for i in entries)
    result = {"count": len(entries), "extensions": dict(extensions), "files": []}
    for entry in entries:
        p = Path(entry.filename)
        item = {"path": entry.filename, "bytes": entry.file_size}
        if any(word in p.name.lower() for word in ("license", "licence", "copying", "readme")) and entry.file_size < 100000 and p.suffix.lower() in ("", ".md", ".txt"):
            item["notice"] = zf.read(entry).decode("utf-8", "replace")[:12000]
        if p.suffix.lower() == ".zip" and depth == 0 and entry.file_size < 512 * 1024**2:
            with zipfile.ZipFile(io.BytesIO(zf.read(entry))) as nested:
                item["archive"] = archive_index(nested, depth + 1)
        result["files"].append(item)
    return result

def main():
    repo, output = sys.argv[1:]
    prefix = "repos/" + repo
    assets = json.loads(subprocess.check_output(["gh", "api", prefix + "/releases/461264983/assets?per_page=100"]))
    report = {}
    for asset in assets:
        name = asset["name"]
        with tempfile.NamedTemporaryFile() as handle:
            subprocess.run(["gh", "api", "-H", "Accept: application/octet-stream", prefix + "/releases/assets/" + str(asset["id"])], stdout=handle, check=True)
            handle.flush()
            handle.seek(0)
            record = {"bytes": asset["size"], "sha256": hashlib.file_digest(handle, "sha256").hexdigest()}
            if name.lower().endswith(".zip"):
                with zipfile.ZipFile(handle) as archive:
                    record.update(archive_index(archive))
            report[name] = record
    Path(output).write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")

if __name__ == "__main__":
    main()

"""Download licensed official 1K Tree Small 02 inputs into a chosen build directory."""
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import sys
from urllib.parse import urlsplit
from urllib.request import Request, urlopen

API = "https://api.polyhaven.com/files/tree_small_02"
SOURCE_MD5 = "d602d9e4df77457454ac427fd37d0b53"
AGENT = "Project NOVA Earth asset build (Tree Small 02 CC0)"
dest = Path(sys.argv[1]).resolve()
(dest / "textures").mkdir(parents=True, exist_ok=True)
with urlopen(Request(API, headers={"User-Agent": AGENT}), timeout=25) as request:
    source = json.load(request)["blend"]["1k"]["blend"]
assert source["md5"] == SOURCE_MD5, "Official source changed; review before replacing"
assert len(source["include"]) == 10


def import_file(entry):
    filename, spec = entry
    output = (dest / filename).resolve()
    assert output.is_relative_to(dest)
    if output.exists():
        if hashlib.md5(output.read_bytes()).hexdigest() == spec["md5"]:
            return
    remote = urlsplit(spec["url"])
    assert remote.scheme == "https" and remote.hostname == "dl.polyhaven.org"
    req = Request(spec["url"], headers={"User-Agent": AGENT})
    with urlopen(req, timeout=100) as response:
        data = response.read(spec["size"] + 1)
    assert len(data) == spec["size"] and hashlib.md5(data).hexdigest() == spec["md5"], filename
    output.write_bytes(data)
    print(filename, "verified", flush=True)


with ThreadPoolExecutor(max_workers=5) as pool:
    list(pool.map(import_file, [("tree_small_02_1k.blend", source), *source["include"].items()]))


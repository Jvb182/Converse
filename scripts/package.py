"""Build a minimal, versioned ZIP; verify every shipped byte and TOC entry."""
from pathlib import Path
import re
import zipfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]

def shipping_files():
    toc = (ROOT / "Converse.toc").read_text(encoding="utf-8-sig")
    version = re.search(r"^## Version:\s*(\S+)", toc, re.M).group(1)
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+(?:-[A-Za-z0-9.]+)?", version):
        raise ValueError("Unsafe or missing release version")
    files = {"Converse.toc", "Bindings.xml", "README.md", "Media/Circle.tga", "Media/CornerEdges.tga",
             "docs/DESIGN.md", "docs/PRODUCT.md", "docs/VERIFICATION.md"}
    def add_file(name):
        name = name.replace("\\", "/")
        path = (ROOT / name).resolve()
        if not path.is_relative_to(ROOT) or not path.is_file():
            raise ValueError(f"Invalid manifest dependency: {name}")
        if name in files:
            return
        files.add(name)
        if path.suffix.lower() == ".xml":
            for element in ET.parse(path).iter():
                dependency = element.get("file")
                if dependency:
                    add_file(dependency)
    for line in toc.splitlines():
        line = line.strip()
        if line and not line.startswith("#"):
            add_file(line)
    return version, sorted(files)

if __name__ == "__main__":
    version, files = shipping_files()
    target = ROOT / "releases" / f"Converse-{version}.zip"
    target.parent.mkdir(exist_ok=True)
    with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as archive:
        for name in files:
            archive.write(ROOT / name, f"Converse/{name}")
    with zipfile.ZipFile(target) as archive:
        assert archive.testzip() is None
        assert set(archive.namelist()) == {f"Converse/{name}" for name in files}
        for name in files:
            assert archive.read(f"Converse/{name}") == (ROOT / name).read_bytes()
    print(f"Verified {len(files)} files: {target}")

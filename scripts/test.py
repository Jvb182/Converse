"""Run the actual add-on under Lua 5.1, then validate its shipping manifest."""
from pathlib import Path
import os
import struct
import xml.etree.ElementTree as ET
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
os.chdir(ROOT)
for suite in ("tests/run.lua", "tests/ui.lua", "tests/product.lua", "tests/professions.lua", "tests/appearance.lua", "tests/whispers.lua", "tests/composer.lua", "tests/history.lua", "tests/conversations.lua"):
    print(f"Running {suite} (Lua 5.1)", flush=True)
    LuaRuntime(unpack_returned_tuples=True).execute(f'dofile("{suite}")')

toc = (ROOT / "Converse.toc").read_text(encoding="utf-8-sig")
assert "## Interface: 16001" in toc
assert "## SavedVariables: ConverseDB" in toc
assert "## SavedVariablesPerCharacter: ConverseHistoryDB" in toc
assert "## Title: Converse" in toc
for line in toc.splitlines():
    line = line.strip()
    if line and not line.startswith("#"):
        assert (ROOT / line.replace("\\", "/")).is_file(), line
bindings = ET.parse(ROOT / "Bindings.xml").getroot()
assert bindings.tag == "Bindings"
assert "Bindings.xml" not in toc.splitlines(), "Forever loads keybindings implicitly"
for name in ("CONVERSE_INBOX", "CONVERSE_DISMISS"):
    binding = bindings.find(f"Binding[@name='{name}']")
    assert binding is not None and binding.get("category") == "BINDING_HEADER_CONVERSE"
print("PASS: manifest and keybinding XML")
from package import shipping_files
_, files = shipping_files()
for name, width, height in (("Media/Circle.tga", 64, 64), ("Media/CornerEdges.tga", 512, 32)):
    assert name in files, "Shape texture missing from shipping package"
    data = (ROOT / name).read_bytes()
    assert data[2] == 2 and data[16:18] == bytes((32, 0x28)), "RGBA TGA required"
    assert struct.unpack_from("<HH", data, 12) == (width, height)
    assert len(data) == 18 + width * height * 4
    assert 0 in data[21::4] and 255 in data[21::4], "Shape mask must contain transparent and filled pixels"
print("PASS: native shape masks and package dependencies")

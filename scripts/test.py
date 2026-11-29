"""Run the actual add-on under Lua 5.1, then validate its shipping manifest."""
from pathlib import Path
import os
import xml.etree.ElementTree as ET
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
os.chdir(ROOT)
for suite in ("tests/run.lua", "tests/ui.lua", "tests/product.lua", "tests/professions.lua", "tests/appearance.lua", "tests/whispers.lua", "tests/composer.lua", "tests/history.lua"):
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

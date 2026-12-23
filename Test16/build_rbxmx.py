#!/usr/bin/env python3
"""Собирает Test16.rbxmx (локальный плагин Roblox Studio) из Test16Executor.lua.

Запуск:
    python build_rbxmx.py

Файл Test16.rbxmx — это XML-модель Roblox с одним Script внутри.
Её можно положить в папку плагинов Roblox Studio или открыть в Studio
и сохранить как локальный плагин (Save as Local Plugin).
"""

from pathlib import Path
from xml.sax.saxutils import escape

HERE = Path(__file__).resolve().parent
SOURCE = HERE / "Test16Executor.lua"
OUTPUT = HERE / "Test16.rbxmx"

TEMPLATE = """<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
\t<Item class="Script" referent="RBX0">
\t\t<Properties>
\t\t\t<string name="Name">Test16</string>
\t\t\t<bool name="Disabled">false</bool>
\t\t\t<token name="RunContext">0</token>
\t\t\t<ProtectedString name="Source">{source}</ProtectedString>
\t\t</Properties>
\t</Item>
</roblox>
"""


def main() -> None:
    source = SOURCE.read_text(encoding="utf-8")
    xml = TEMPLATE.replace("{source}", escape(source))
    OUTPUT.write_text(xml, encoding="utf-8", newline="\n")
    print(f"OK: {OUTPUT} ({OUTPUT.stat().st_size} bytes, source {len(source.splitlines())} lines)")


if __name__ == "__main__":
    main()

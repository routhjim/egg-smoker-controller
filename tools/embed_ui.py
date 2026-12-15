#!/usr/bin/env python3
"""Turn firmware/web/index.html into firmware/egg_controller/web_ui.h.
Run this after editing the page:  python3 tools/embed_ui.py"""
import pathlib
root = pathlib.Path(__file__).resolve().parent.parent
html = (root / "firmware/web/index.html").read_text(encoding="utf-8")
delim = "EGGUI"
assert f"){delim}\"" not in html
out = ("// Generated from firmware/web/index.html by tools/embed_ui.py. Edit the HTML, not this file.\n"
       "#pragma once\n#include <Arduino.h>\n\n"
       f"static const char INDEX_HTML[] PROGMEM = R\"{delim}({html}){delim}\";\n")
(root / "firmware/egg_controller/web_ui.h").write_text(out, encoding="utf-8")
print(f"web_ui.h written, {len(html)} bytes of HTML")

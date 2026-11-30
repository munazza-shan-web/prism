"""Build standalone HTML from the same editable in-app policy text."""
from html import escape
from pathlib import Path
import re

root = Path(__file__).resolve().parents[1]
settings = (root / "lib/core/platform.dart").read_text()
details = {key: re.search(rf"const {dart_key} = '([^']+)';", settings)[1]
           for key, dart_key in [("publisher", "publisher"), ("support", "supportEmail")]}
for slug, title in [("privacy", "Privacy Policy"), ("terms", "Terms and Conditions")]:
    src = (root / "assets/legal" / (slug + ".txt")).read_text()
    for key, value in details.items():
        src = src.replace("{{" + key + "}}", value)
    content = []
    for line in src.splitlines():
        if line:
            tag, text = ("h2", line[2:]) if line.startswith("# ") else ("p", line)
            content.append(f"<{tag}>{escape(text)}</{tag}>")
    head = ('<!doctype html><html lang="en"><meta charset="utf-8">'
            '<meta name="viewport" content="width=device-width, initial-scale=1">'
            f'<title>{title} | Prism Breaker</title>'
            '<style>body{margin:0;background:#101629;color:#eef5ff;font:1rem/1.6 system-ui}'
            'main{max-width:44rem;margin:auto;padding:2rem}h1,h2{color:#57f5da}</style>'
            f'<main><h1>{title}</h1>')
    (root / "legal" / (slug + ".html")).write_text(head + "\n".join(content) +
                                                  "</main></html>\n", encoding="utf-8")

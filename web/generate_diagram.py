"""Regenerate the schema diagram with Graphviz (dot) from the DDL catalog."""
from pathlib import Path
import subprocess
from html import escape
try:
    from .schema_catalog import build_catalog
except ImportError:
    from schema_catalog import build_catalog
root=Path(__file__).resolve().parents[1]
tables=build_catalog(root)['tables']
lines=['digraph Schema {','graph [rankdir=LR, bgcolor="transparent", pad=0.25, nodesep=0.28, ranksep=0.8, splines=polyline, fontname="Arial"];','node [shape=plain, fontname="Arial"];','edge [color="#8097ab", arrowsize=0.65, arrowhead=vee];']
for t in tables:
    cells=[]
    for c in t['columns']:
        if c['primary'] or c['reference']:
            marker=' / '.join(x for x,ok in [('PK',c['primary']),('FK',c['reference'])] if ok)
            cells.append(f'<TR><TD PORT="{c["name"]}" ALIGN="LEFT"><FONT POINT-SIZE="10">{escape(c["name"])}  ·  {marker}</FONT></TD></TR>')
    lines.append(f'{t["name"]} [label=<<TABLE BORDER="1" CELLBORDER="0" CELLSPACING="0" CELLPADDING="6" COLOR="#a7b9cb" BGCOLOR="#ffffff"><TR><TD BGCOLOR="#234c70"><FONT COLOR="white"><B>{t["name"]}</B></FONT></TD></TR>{"".join(cells)}</TABLE>>];')
for t in tables:
    for r in t['relations']:
        lines.append(f'{r["table"]}:{r["target"]} -> {t["name"]}:{r["column"]};')
lines.append('}')
subprocess.run(['dot','-Tsvg','-o',str(root/'web/static/schema.svg')],input='\n'.join(lines),text=True,check=True)

#!/usr/bin/env python3
"""Filter a lakos DOT graph to the dependency cone around a focus subtree.

Reads a full-project lakos DOT (flat, produced with `--no-tree`) and emits a DOT
containing only:
  - focus nodes (ids under FOCUS),
  - downstream nodes reachable from focus via out-edges (WANT_DOWN),
  - upstream nodes that reach focus via in-edges (WANT_UP),
plus the edges among the kept set.

Lakos's preamble (graph/node/edge default styles) is preserved, and directory
boxes are rebuilt as nested `cluster_*` subgraphs around the kept nodes (we run
lakos with --no-tree for a flat, easy-to-filter graph, then re-cluster here).
Focus nodes get a thick orange border.

Env: FOCUS (root-relative prefix, '' = whole graph), WANT_DOWN, WANT_UP (0/1).
Argv: <input.dot> <output.dot>
"""
import os
import re
import sys

NODE_RE = re.compile(r'^\s*"([^"]+)"\s*\[')
EDGE_RE = re.compile(r'^\s*"([^"]+)"\s*->\s*"([^"]+)"')

focus = os.environ.get("FOCUS", "")
want_down = os.environ.get("WANT_DOWN", "1") == "1"
want_up = os.environ.get("WANT_UP", "1") == "1"
depth = int(os.environ.get("DEPTH", "0"))  # 0 = unlimited hops from focus
src, dst = sys.argv[1], sys.argv[2]

preamble = []         # lakos header up to the first node/edge (digraph + defaults)
node_line = {}        # id -> original declaration line
out_adj = {}          # id -> set of imported ids (downstream)
in_adj = {}           # id -> set of importing ids (upstream)
edges = []            # (from, to, original_line)
seen_body = False

with open(src) as f:
    for raw in f:
        line = raw.rstrip("\n")
        m = EDGE_RE.match(line)
        if m:
            seen_body = True
            a, b = m.group(1), m.group(2)
            edges.append((a, b, line))
            out_adj.setdefault(a, set()).add(b)
            in_adj.setdefault(b, set()).add(a)
            continue
        m = NODE_RE.match(line)
        if m:
            seen_body = True
            node_line[m.group(1)] = line
            continue
        if not seen_body:
            preamble.append(line)  # digraph "" {, graph [...], node [...], edge [...]


def under_focus(node_id):
    return focus == "" or node_id == focus or node_id.startswith(focus + "/")


seed = {n for n in node_line if under_focus(n)}
if not seed:
    sys.stderr.write(f"deps_cone: no nodes under focus '{focus}'.\n")


def walk(adj, start):
    """BFS by levels; stop after `depth` hops (depth == 0 -> unlimited)."""
    seen = set(start)
    frontier = set(start)
    hops = 0
    while frontier and (depth == 0 or hops < depth):
        nxt = set()
        for node in frontier:
            for adj_node in adj.get(node, ()):
                if adj_node not in seen:
                    seen.add(adj_node)
                    nxt.add(adj_node)
        frontier = nxt
        hops += 1
    return seen


keep = set(seed)
if want_down:
    keep |= walk(out_adj, seed)
if want_up:
    keep |= walk(in_adj, seed)

# Group kept nodes into a directory tree to rebuild cluster boxes.
root = {"sub": {}, "files": []}
for nid in keep:
    if nid not in node_line:
        continue
    cur = root
    for seg in (s for s in os.path.dirname(nid).split("/") if s):
        cur = cur["sub"].setdefault(seg, {"sub": {}, "files": []})
    cur["files"].append(nid)

_cluster = [0]


def render_decl(nid):
    line = node_line[nid]
    if focus and nid in seed:
        line = re.sub(r"\];\s*$", ', penwidth=3, color="#e8590c"];', line)
    return line


def emit(out, node, label, depth):
    pad = "  " * depth
    if label is not None:
        cid = f"cluster_{_cluster[0]}"
        _cluster[0] += 1
        out.write(f'{pad}subgraph "{cid}" {{\n')
        out.write(f'{pad}  label="{label}";\n')
        depth += 1
        pad = "  " * depth
    for nid in sorted(node["files"]):
        out.write(pad + render_decl(nid).lstrip() + "\n")
    for seg in sorted(node["sub"]):
        emit(out, node["sub"][seg], seg, depth)
    if label is not None:
        out.write("  " * (depth - 1) + "}\n")


with open(dst, "w") as out:
    for line in preamble:
        out.write(line + "\n")
    if not preamble:
        out.write('digraph "" {\n')
    emit(out, root, None, 1)
    for a, b, line in edges:
        if a in keep and b in keep:
            out.write(line + "\n")
    out.write("}\n")

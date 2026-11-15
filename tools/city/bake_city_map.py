#!/usr/bin/env python3
# Bakes godot/assets/city/city_map.json from city.glb: the REAL building footprints and roof heights.
# (city_data.json "colliders" came from a different run of 7.2's random city than city.glb did, so about half of its
# footprints are wrong; CityMap reads this file instead.) Pure Python, no packages:
#     python3 tools/city/bake_city_map.py
# Run it again whenever city.glb is re-exported. A building = a flat rectangular top (a box's roof, or a house's
# eave) at least 6 m on its short side and 3 m up, that is not terrain, the bridge, or see-through.
import json, struct, array, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "godot/assets/city/city.glb")
OUT = os.path.join(ROOT, "godot/assets/city/city_map.json")
CT = {5120: 'b', 5121: 'B', 5122: 'h', 5123: 'H', 5125: 'I', 5126: 'f'}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}

def load(path):
    d = open(path, 'rb').read()
    l = struct.unpack('<I', d[12:16])[0]
    j = json.loads(d[20:20 + l])
    bl = struct.unpack('<I', d[20 + l:24 + l])[0]
    return j, d[28 + l:28 + l + bl]

def acc(j, b, i):
    a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]
    off = bv.get('byteOffset', 0) + a.get('byteOffset', 0); n = NC[a['type']]; c = CT[a['componentType']]
    sz = struct.calcsize(c); stride = bv.get('byteStride', 0) or sz * n
    if stride == sz * n:
        arr = array.array(c); arr.frombytes(b[off:off + a['count'] * n * sz])
        return [tuple(arr[k * n:k * n + n]) for k in range(a['count'])] if n > 1 else list(arr)
    return [struct.unpack_from('<' + c * n, b, off + k * stride) for k in range(a['count'])]

def flat_tops(j, b):
    out = []
    for node in j['nodes']:
        if 'mesh' not in node: continue
        assert 'rotation' not in node and 'scale' not in node, node
        t = node.get('translation', [0, 0, 0])
        for p in j['meshes'][node['mesh']]['primitives']:
            if j['materials'][p['material']].get('alphaMode') == 'BLEND': continue     # light pools, glass, signs
            v = acc(j, b, p['attributes']['POSITION'])
            if any(t): v = [(x + t[0], y + t[1], z + t[2]) for x, y, z in v]
            idx = acc(j, b, p['indices']) if 'indices' in p else list(range(len(v)))
            tris = []
            for k in range(0, len(idx), 3):
                A, B, C = v[idx[k]], v[idx[k + 1]], v[idx[k + 2]]
                if A[1] < 2.5 or abs(A[1] - B[1]) > 1e-3 or abs(A[1] - C[1]) > 1e-3: continue
                up = (B[2] - A[2]) * (C[0] - A[0]) - (B[0] - A[0]) * (C[2] - A[2])
                if up > 0: tris.append((A, B, C, up / 2))
            par = list(range(len(tris)))
            def find(x):
                while par[x] != x: par[x] = par[par[x]]; x = par[x]
                return x
            seen = {}
            for i, tr in enumerate(tris):                 # triangles that share a corner are one top
                for q in tr[:3]:
                    key = (round(q[0], 2), round(q[1], 2), round(q[2], 2))
                    if key in seen: par[find(i)] = find(seen[key])
                    else: seen[key] = i
            groups = {}
            for i, tr in enumerate(tris): groups.setdefault(find(i), []).append(tr)
            for g in groups.values():
                xs = [q[0] for tr in g for q in tr[:3]]; zs = [q[2] for tr in g for q in tr[:3]]
                w = max(xs) - min(xs); d = max(zs) - min(zs)
                out.append({"x": (max(xs) + min(xs)) / 2, "z": (max(zs) + min(zs)) / 2, "hw": w / 2, "hd": d / 2,
                    "h": g[0][0][1], "fill": sum(tr[3] for tr in g) / max(w * d, 1e-6), "n": len(g)})
    return out

def main():
    j, b = load(SRC)
    tops = [q for q in flat_tops(j, b) if min(q["hw"], q["hd"]) >= 3.0 and q["h"] >= 3.0 and q["fill"] >= .75 and q["n"] <= 8]
    tops = [q for q in tops if not (-252 < q["x"] < -176 and abs(q["z"]) < 9)]          # Tower Bridge: deck and towers
    tops.sort(key=lambda q: -(q["hw"] * q["hd"]))
    keep = []
    for q in tops:                                        # a house's body top sits inside its eave: one building
        dup = None
        for k in keep:
            if abs(q["x"] - k["x"]) < k["hw"] and abs(q["z"] - k["z"]) < k["hd"]: dup = k; break
        if dup is None: keep.append(q)
        elif abs(q["hw"] - dup["hw"]) < 1.0 and abs(q["hd"] - dup["hd"]) < 1.0: dup["h"] = max(dup["h"], q["h"])
    keep.sort(key=lambda q: (round(q["x"], 1), round(q["z"], 1)))
    data = {"about": "baked from city.glb by tools/city/bake_city_map.py: [x, z, half width (x), half depth (z), roof height]",
        "buildings": [[round(q["x"], 2), round(q["z"], 2), round(q["hw"], 2), round(q["hd"], 2), round(q["h"], 2)] for q in keep]}
    with open(OUT, "w") as f:
        f.write(json.dumps(data, separators=(",", ":")).replace("],[", "],\n[") + "\n")
    print("buildings:", len(keep), "->", OUT)

if __name__ == "__main__": main()

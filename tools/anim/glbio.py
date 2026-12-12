"""Tiny pure-python GLB reader/writer + quaternion helpers (used by rig_extra.py and bake_ual.py)."""
import struct, json, math
FMT = {5120:('b',1),5121:('B',1),5122:('h',2),5123:('H',2),5125:('I',4),5126:('f',4)}
NUM = {'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
class Glb:
    def __init__(s, path):
        b = open(path,'rb').read(); n = struct.unpack('<I', b[12:16])[0]
        s.j = json.loads(b[20:20+n]); o = 20+n
        s.bin = bytearray(b[o+8:o+8+struct.unpack('<I', b[o:o+4])[0]]) if o < len(b) else bytearray()
    def read(s, i):
        a = s.j['accessors'][i]; v = s.j['bufferViews'][a['bufferView']]; c, sz = FMT[a['componentType']]; k = NUM[a['type']]
        o = v.get('byteOffset',0)+a.get('byteOffset',0); st = v.get('byteStride', sz*k)
        out = [struct.unpack_from('<%d%s'%(k,c), s.bin, o+st*e) for e in range(a['count'])]
        if a.get('normalized'):
            d = {5121:255.,5123:65535.,5120:127.,5122:32767.}[a['componentType']]; out = [tuple(x/d for x in r) for r in out]
        return out
    def add(s, rows, ct, ty, target=None):
        while len(s.bin)%4: s.bin.append(0)
        o = len(s.bin); c = FMT[ct][0]
        for r in rows: s.bin += struct.pack('<%d%s'%(len(r),c), *r)
        v = {'buffer':0,'byteOffset':o,'byteLength':len(s.bin)-o}
        if target: v['target'] = target
        s.j['bufferViews'].append(v); s.j['accessors'].append({'bufferView':len(s.j['bufferViews'])-1,'componentType':ct,'count':len(rows),'type':ty})
        return len(s.j['accessors'])-1
    def save(s, path):
        while len(s.bin)%4: s.bin.append(0)
        s.j['buffers'][0]['byteLength'] = len(s.bin); t = json.dumps(s.j, separators=(',',':')).encode(); t += b' '*(-len(t)%4)
        open(path,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(t)+len(s.bin))+struct.pack('<I4s',len(t),b'JSON')+t+struct.pack('<I4s',len(s.bin),b'BIN\0')+s.bin)
# quaternions (x,y,z,w)
def qm(a,b):
    ax,ay,az,aw=a; bx,by,bz,bw=b
    return (aw*bx+ax*bw+ay*bz-az*by, aw*by-ax*bz+ay*bw+az*bx, aw*bz+ax*by-ay*bx+az*bw, aw*bw-ax*bx-ay*by-az*bz)
def qi(a): return (-a[0],-a[1],-a[2],a[3])
def qr(q,v):
    r=qm(qm(q,(v[0],v[1],v[2],0)),qi(q)); return r[:3]
def qn(q):
    l=math.sqrt(sum(x*x for x in q)) or 1; return tuple(x/l for x in q)
def slerp(a,b,t):
    d=sum(x*y for x,y in zip(a,b))
    if d<0: b=tuple(-x for x in b); d=-d
    if d>.9995: return qn(tuple(x+(y-x)*t for x,y in zip(a,b)))
    th=math.acos(d); s=math.sin(th); return tuple((math.sin((1-t)*th)*x+math.sin(t*th)*y)/s for x,y in zip(a,b))
def add(a,b): return tuple(x+y for x,y in zip(a,b))
def sub(a,b): return tuple(x-y for x,y in zip(a,b))

import json,struct,sys
f,png=sys.argv[1],sys.argv[2]
b=open(f,'rb').read(); jl=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+jl])
bo=20+jl; bl=struct.unpack('<I',b[bo:bo+4])[0]; bin_=bytearray(b[bo+8:bo+8+bl])
new=open(png,'rb').read(); ib=j['images'][0]['bufferView']; v=j['bufferViews'][ib]
old_off,old_len=v.get('byteOffset',0),v['byteLength']
pad=lambda n:(n+3)&~3
delta=pad(len(new))-pad(old_len)
bin_=bin_[:old_off]+new+b'\0'*(pad(len(new))-len(new))+bin_[old_off+pad(old_len):]
v['byteLength']=len(new)
for k,w in enumerate(j['bufferViews']):
    if k!=ib and w.get('byteOffset',0)>old_off: w['byteOffset']+=delta
j['buffers'][0]['byteLength']=len(bin_)
while len(bin_)%4: bin_+=b'\0'
js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*((4-len(js)%4)%4)
out=b'glTF'+struct.pack('<II',2,12+8+len(js)+8+len(bin_))+struct.pack('<I',len(js))+b'JSON'+js+struct.pack('<I',len(bin_))+b'BIN\0'+bin_
open(f,'wb').write(out); print('patched',f.split('/')[-1],delta)

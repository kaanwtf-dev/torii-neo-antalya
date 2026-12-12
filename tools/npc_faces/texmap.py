# rasterize the mesh UVs: per texel -> world pos + normal (saved as npz)
import bpy, sys, numpy as np
a=sys.argv[sys.argv.index('--')+1:]; glb,out,S=a; S=int(S)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
ob=[o for o in bpy.data.objects if o.type=='MESH' and not o.name.startswith('Ico')][0]; me=ob.data; me.calc_loop_triangles()
uv=me.uv_layers.active.data
P=np.full((S,S,3),np.nan,np.float32); N=np.zeros((S,S,3),np.float32)
mw=ob.matrix_world
for t in me.loop_triangles:
    vs=[mw@me.vertices[v].co for v in t.vertices]; n=(mw.to_3x3()@t.normal).normalized()
    us=np.array([[uv[l].uv[0]*S, (1-uv[l].uv[1])*S] for l in t.loops])
    x0,y0=np.floor(us.min(0)).astype(int); x1,y1=np.ceil(us.max(0)).astype(int)
    xs,ys=np.meshgrid(np.arange(max(x0,0),min(x1,S)),np.arange(max(y0,0),min(y1,S)))
    px=xs+.5; py=ys+.5
    (ax,ay),(bx,by),(cx,cy)=us
    d=(by-cy)*(ax-cx)+(cx-bx)*(ay-cy)
    if abs(d)<1e-9: continue
    l1=((by-cy)*(px-cx)+(cx-bx)*(py-cy))/d; l2=((cy-ay)*(px-cx)+(ax-cx)*(py-cy))/d; l3=1-l1-l2
    m=(l1>=-.02)&(l2>=-.02)&(l3>=-.02)
    V=np.array([list(v) for v in vs])
    pos=l1[...,None]*V[0]+l2[...,None]*V[1]+l3[...,None]*V[2]
    P[ys[m],xs[m]]=pos[m]; N[ys[m],xs[m]]=list(n)
np.savez(out,P=P,N=N)
print("done")

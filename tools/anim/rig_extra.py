"""9.0: gives Torii's and the NPC bases' 10-bone rigs three more bones, so motion clips can twist the waist and roll
the feet: `pel` (child of body, pivot at the waist; the hips' skin) and `ft_m` / `ft_p` (children of the knees, pivot
at the ankle; the shoes). At rest they do nothing: an old pose that ignores them looks exactly as before.
  python3 tools/anim/rig_extra.py godot/assets/torii/torii.glb godot/assets/npc/npc_male.glb godot/assets/npc/npc_female.glb
Safe to run twice (skips a rig that already has them)."""
import sys
from glbio import *
WAIST, BAND, ANK = 1.10, .09, .10
def ss(a,b,x):
    t=min(1,max(0,(x-a)/(b-a))); return t*t*(3-2*t)
for f in sys.argv[1:]:
    g=Glb(f); j=g.j; nd=j['nodes']; skin=j['skins'][0]; name={nd[i]['name']:i for i in skin['joints']}
    if 'pel' in name: print('has it',f); continue
    par={c:i for i,x in enumerate(nd) for c in x.get('children',[])}
    def glob(i):
        p=(0,0,0)
        while i in name.values(): p=add(p,nd[i].get('translation',(0,0,0))); i=par.get(i)
        return p
    ibm=[list(x) for x in g.read(skin['inverseBindMatrices'])]
    def joint(nm,parent,at):
        pi=name[parent]; off=sub(at,glob(pi)); nd.append({'name':nm,'translation':list(off)}); ni=len(nd)-1
        nd[pi].setdefault('children',[]).append(ni); m=list(ibm[skin['joints'].index(pi)])
        for k in range(3): m[12+k]-=off[k]
        skin['joints'].append(ni); ibm.append(m); return len(skin['joints'])-1
    jp=joint('pel','body',(0,WAIST,0)); jb=skin['joints'].index(name['body']); fj={}
    for s in 'mp':
        k=glob(name['kn_'+s]); fj[skin['joints'].index(name['kn_'+s])]=joint('ft_'+s,'kn_'+s,(k[0]*1.03,ANK,k[2]-.005))
    skin['inverseBindMatrices']=g.add(ibm,5126,'MAT4'); cnt=[0,0]
    for m in j['meshes']:
        for p in m['primitives']:
            A=p['attributes']; P=g.read(A['POSITION']); J=g.read(A['JOINTS_0']); W=g.read(A['WEIGHTS_0']); NJ=[]; NW=[]
            for v,jj,ww in zip(P,J,W):
                d={}
                for a,b in zip(jj,ww):
                    if b>0: d[a]=d.get(a,0)+b
                e={}
                for a,b in d.items():
                    if a==jb: k=1-ss(WAIST-BAND,WAIST+BAND,v[1]); t=jp
                    elif a in fj: k=1-ss(ANK-.01,ANK+.05,v[1]); t=fj[a]
                    else: k=0; t=a
                    if k>0: e[t]=e.get(t,0)+b*k; cnt[t!=jp]+=1
                    if k<1: e[a]=e.get(a,0)+b*(1-k)
                r=sorted(e.items(),key=lambda x:-x[1])[:4]; tot=sum(x[1] for x in r) or 1
                r+= [(0,0)]*(4-len(r)); NJ.append(tuple(x[0] for x in r)); NW.append(tuple(x[1]/tot for x in r))
            A['JOINTS_0']=g.add(NJ,5121,'VEC4',34962); A['WEIGHTS_0']=g.add(NW,5126,'VEC4',34962)
    g.save(f); print('ok',f,'pel/foot verts',cnt)

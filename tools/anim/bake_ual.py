"""Bakes clips of Quaternius' Universal Animation Library 1+2 Standard (CC0) into godot/assets/anim/ual.json.
15 poses a second (the PS1 step), no mesh, no fingers: per frame the GLOBAL turn of 14 body parts away from the
library's T-pose (so any of our rigs can wear it: scripts/anim_lib.gd lines its own rest pose up) + the hip offset.
  python3 tools/anim/bake_ual.py        (sources: assets/models/packs/quaternius_ual/, not in git, see PACKS.md)"""
import os, base64, struct, json, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glbio import *
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'); SRC=ROOT+'/assets/models/packs/quaternius_ual/'
FPS=15
# our part -> source bone (m = her -x side = the library's _r, p = +x = _l)
PARTS=[('body','spine_03'),('pel','pelvis'),('head','Head'),('arm_m','upperarm_r'),('arm_p','upperarm_l'),('elb_m','lowerarm_r'),('elb_p','lowerarm_l'),
       ('leg_m','thigh_r'),('leg_p','thigh_l'),('kn_m','calf_r'),('kn_p','calf_l'),('ft_m','foot_r'),('ft_p','foot_l'),('hand','hand_l')]
MIR={3:4,4:3,5:6,6:5,7:8,8:7,9:10,10:9,11:12,12:11}
# our name: (library, clip, loop, mirrored, from s, to s). Her weapon arm is the LEFT (+x) one: the library's
# right-handed strikes are mirrored.
CLIPS={
 'idle':(1,'Idle_Loop',1,0),'walk':(1,'Walk_Loop',1,0),'walkf':(1,'Walk_Formal_Loop',1,0),'jog':(1,'Jog_Fwd_Loop',1,0),'sprint':(1,'Sprint_Loop',1,0),
 'jump':(1,'Jump_Start',0,0),'fall':(1,'Jump_Loop',1,0),'land':(1,'Jump_Land',0,0),'roll':(1,'Roll',0,0),
 'talk':(1,'Idle_Talking_Loop',1,0),'phone':(2,'Idle_TalkingPhone_Loop',1,1),'fold':(2,'Idle_FoldArms_Loop',1,0),'no':(2,'Idle_No_Loop',1,0),'yes':(2,'Yes',1,0),
 'rail':(2,'Idle_Rail_Loop',1,0),'call':(2,'Idle_Rail_Call',1,1),'stretch':(2,'Chest_Open',0,0),'interact':(1,'Interact',0,1),
 'sit':(1,'Sitting_Idle_Loop',1,0),'sittalk':(1,'Sitting_Talking_Loop',1,0),'dance':(1,'Dance_Loop',1,0),
 'hit':(1,'Hit_Chest',0,0),'hithead':(1,'Hit_Head',0,0),'knock':(2,'Hit_Knockback',0,0),'death':(1,'Death01',0,0),'getup':(2,'LayToIdle',0,0),
 'guard':(2,'Sword_Block',0,1),'sa':(2,'Sword_Regular_A',0,1),'sar':(2,'Sword_Regular_A_Rec',0,1),'sb':(2,'Sword_Regular_B',0,1),'sbr':(2,'Sword_Regular_B_Rec',0,1),
 'sc':(2,'Sword_Regular_C',0,1),'heavy':(1,'Sword_Attack',0,1),'sdash':(2,'Sword_Dash',0,1),'jab':(1,'Punch_Jab',0,1),'cross':(1,'Punch_Cross',0,1),'hook':(2,'Melee_Hook',0,1),
 'cast':(1,'Spell_Simple_Shoot',0,1),'casti':(1,'Spell_Simple_Idle_Loop',1,1),'throw':(2,'OverhandThrow',0,1),'eat':(2,'Consume',0,1),
 'zidle':(2,'Zombie_Idle_Loop',1,0),'zwalk':(2,'Zombie_Walk_Fwd_Loop',1,0),'zscratch':(2,'Zombie_Scratch',0,0),'carry':(2,'Walk_Carry_Loop',1,0)}
class Lib:
    def __init__(s,f):
        s.g=Glb(SRC+f); s.nd=s.g.j['nodes']; s.par={c:i for i,x in enumerate(s.nd) for c in x.get('children',[])}
        s.id={s.nd[i]['name']:i for i in s.g.j['skins'][0]['joints']}; s.an={a['name']:a for a in s.g.j['animations']}; s.cache={}
    def ch(s,n):
        if n not in s.cache:
            a=s.an[n]; d={}
            for c in a['channels']:
                sm=a['samplers'][c['sampler']]; d[(c['target']['node'],c['target']['path'])]=([x[0] for x in s.g.read(sm['input'])],s.g.read(sm['output']),sm.get('interpolation'))
            s.cache[n]=d
        return s.cache[n]
    def val(s,c,i,p,t):
        x=s.nd[i]
        if (i,p) not in c: return tuple(x.get(p,(0,0,0,1) if p=='rotation' else (0,0,0)))
        T,V,m=c[(i,p)]
        assert m!='CUBICSPLINE'
        if t<=T[0]: return V[0]
        if t>=T[-1]: return V[-1]
        k=next(k for k in range(1,len(T)) if T[k]>=t); f=(t-T[k-1])/(T[k]-T[k-1])
        return slerp(V[k-1],V[k],f) if p=='rotation' else tuple(a+(b-a)*f for a,b in zip(V[k-1],V[k]))
    def pose(s,n,t):
        c=s.ch(n); G={}
        def gl(i):
            if i in G: return G[i]
            q=qn(s.val(c,i,'rotation',t)); p=s.val(c,i,'translation',t)
            if i in s.par: Q,P=gl(s.par[i]); r=(qm(Q,q),add(P,qr(Q,p)))
            else: r=(q,p)
            G[i]=r; return r
        return {n:gl(i) for n,i in s.id.items()}
L={1:Lib('UAL1_Standard.glb'),2:Lib('UAL2_Standard.glb')}
REF={k:l.pose('A_TPose',0) for k,l in L.items()}
R=REF[1]; leg=sum(abs(x) for x in (R['thigh_l'][1][1]-R['foot_l'][1][1],))
seg=lambda a,b:[round(x,4) for x in qn(sub(R[b][1],R[a][1]))]
out={'fps':FPS,'parts':[p[0] for p in PARTS],'dirs':{'arm':seg('upperarm_l','lowerarm_l'),'elb':seg('lowerarm_l','hand_l'),'leg':seg('thigh_l','calf_l'),'kn':seg('calf_l','foot_l')},'clips':{}}
print('ref dirs',out['dirs'],'foot',seg('foot_l','ball_l'),'leg',round(leg,3),'spine',seg('spine_01','spine_03'))
for nm,(lib,cl,loop,mir) in CLIPS.items():
    l=L[lib]; ref=REF[lib]; dur=max(x[0][-1] for x in l.ch(cl).values()); n=max(2,round(dur*FPS)+(0 if loop else 1)); data=[]; foot=[]
    for f in range(n):
        po=l.pose(cl,f*dur/(n if loop else n-1)); D=[qm(po[b][0],qi(ref[b][0])) for _,b in PARTS]; hip=[x/leg for x in sub(po['pelvis'][1],ref['pelvis'][1])]
        foot.append([(po['foot_'+s][1],po['ball_'+s][1]) for s in 'lr'])
        if mir:
            m=lambda q:(q[0],-q[1],-q[2],q[3]); h=m(qm(po['hand_r'][0],qi(ref['hand_r'][0]))); D=[m(D[MIR.get(i,i)]) for i in range(13)]+[h]; hip[0]=-hip[0]
        for q in D:
            q=qn(q); q=q if q[3]>=0 else tuple(-x for x in q); data+=[max(-32767,min(32767,round(x*32767))) for x in q]
        data+=[max(-32767,min(32767,round(x*8192))) for x in hip]
    # how fast the planted foot slides back under the body = the ground speed this loop was made for (leg lengths / s)
    sp=0
    if loop:
        v=[]
        for s in (0,1):
            for f in range(n):
                a=foot[f][s][1]; b=foot[(f+1)%n][s][1]
                lo=min(x[s][1][1] for x in foot)
                if a[1]<lo+.03 and b[1]<lo+.03: v.append((a[2]-b[2])*n/dur)
        sp=sorted(v)[len(v)//2]/leg if v else 0
    out['clips'][nm]={'n':n,'d':round(dur,3),'l':loop,'sp':round(sp,3),'q':base64.b64encode(struct.pack('<%dh'%len(data),*data)).decode()}
    print(nm,n,round(dur,2),'sp %.2f'%(sp*leg), end=' | ')
os.makedirs(ROOT+'/godot/assets/anim',exist_ok=True); json.dump(out,open(ROOT+'/godot/assets/anim/ual.json','w'),separators=(',',':'))
print('\n',os.path.getsize(ROOT+'/godot/assets/anim/ual.json')//1024,'KB')

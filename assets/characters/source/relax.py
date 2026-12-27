"""Relaxes tops that cling to the body. Usage: python3 relax.py in.glb out.glb [fine] (needs numpy).
fine: only takes out small detail and keeps the shape of the chest; for her tops since build 18."""
import sys,json,struct,numpy as np
TOPS={"Techwear jacket","Tank top","Football shirt","Peplum top","Open racing jacket","Lace top"}
def run(src,dst,fine):
    b=bytearray(open(src,'rb').read()); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); base=20+n+8
    A=j['accessors']; V=j['bufferViews']; out=[]
    def view(i):
        a=A[i]; v=V[a['bufferView']]; c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        t={5123:'<u2',5125:'<u4',5126:'<f4',5121:'u1'}[a['componentType']]; sz=np.dtype(t).itemsize
        o=base+v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',c*sz)
        assert st==c*sz and 'sparse' not in a,(a,v)
        return np.frombuffer(b,t,a['count']*c,o).reshape(-1,c)
    for m in j['meshes']:
        for p in m['primitives']:
            if j['materials'][p['material']]['name'] not in TOPS: continue
            P=view(p['attributes']['POSITION']); N=view(p['attributes']['NORMAL']); F=view(p['indices']).reshape(-1,3).astype(int)
            q,inv=np.unique(np.round(P,5),axis=0,return_inverse=True); inv=inv.ravel(); f=inv[F]
            e=np.vstack([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); key=np.sort(e,1); u,cnt=np.unique(key,axis=0,return_counts=True)
            border=np.zeros(len(q),bool); border[u[cnt==1].ravel()]=True
            lo,hi=q[:,1].min(),q[:,1].max(); top=P[:,1].max(); W=np.abs(q[:,0])
            # chest and belly only, fading out towards collar, hem and arms
            y=(q[:,1]-lo)/(hi-lo); w=np.clip((y-.08)/.12,0,1)*np.clip((.88-y)/.12,0,1)*np.clip((.2-W)/.05,0,1)*np.clip((q[:,2]+.0)/.03,0,1); w[border]=0
            X=q.astype(float).copy(); s=np.vstack([u,u[:,::-1]]); deg=np.bincount(s[:,0],minlength=len(q)); w[deg==0]=0; deg=np.maximum(deg,1)
            # average the front of the cloth over a fixed width, weighted by area so dense mesh does not count more
            ar=np.linalg.norm(np.cross(X[f[:,1]]-X[f[:,0]],X[f[:,2]]-X[f[:,0]]),axis=1); av=np.zeros(len(q))
            for k in range(3): np.add.at(av,f[:,k],ar)
            on0=np.zeros_like(X); np.add.at(on0,inv,N.astype(float)); on0/=np.linalg.norm(on0,axis=1,keepdims=True)+1e-12
            front=(on0[:,2]>.15)&(X[:,2]>0); w=w*np.clip((on0[:,2]-.15)/.35,0,1)
            idx=np.where((w>0)&front)[0]; src_=np.where(front&(deg>0))[0]
            for width in ((.025,.017) if fine else (.035,.02)):
                d2=((X[idx,None,:2]-X[None,src_,:2])**2).sum(2); g=np.exp(-d2/(2*width**2))*av[src_]
                X[idx,2]+=((g@X[src_,2])/g.sum(1)-X[idx,2])*w[idx]
            for _ in range(15):
                S=np.stack([np.bincount(s[:,0],X[s[:,1],k],len(q)) for k in range(3)],1)/deg[:,None]; X+=(S-X)*(w*.5)[:,None]
            fn=np.cross(X[f[:,1]]-X[f[:,0]],X[f[:,2]]-X[f[:,0]]); vn=np.zeros_like(X)
            for k in range(3): np.add.at(vn,f[:,k],fn)
            vn/=np.linalg.norm(vn,axis=1,keepdims=True)+1e-12
            on=np.zeros_like(X); np.add.at(on,inv,N.astype(float)); on/=np.linalg.norm(on,axis=1,keepdims=True)+1e-12
            if (vn*on).sum(1).mean()<0: vn=-vn
            X+=vn*(w*.006)[:,None]
            nn=on*(1-w[:,None])+vn*w[:,None]; nn/=(np.linalg.norm(nn,axis=1,keepdims=True)+1e-12)
            P[:]=X[inv]; mv=w[inv]>0; N[mv]=nn[inv][mv]
            print(dst,j['materials'][p['material']]['name'],'moved',int((w>0).sum()),'max mm',round(float(np.abs(X-q).max()*1000),1))
    # the edge of the lace top comes up to the skin, or a slit is left open between them
    lace=[(m,p) for m in j['meshes'] for p in m['primitives'] if j['materials'][p['material']]['name']=='Lace top']
    if lace and fine:
        P=view(lace[0][1]['attributes']['POSITION']); u=np.unique(np.concatenate([view(p['indices']).ravel() for _,p in lace])).astype(int)
        u=u[(np.abs(P[u,0])<.15)&(P[u,2]>0)]; top=P[u,1].max()
        P[u,1]+=.018*np.clip((P[u,1]-top+.05)/.05,0,1)
    open(dst,'wb').write(b)
run(sys.argv[1],sys.argv[2],"fine" in sys.argv)

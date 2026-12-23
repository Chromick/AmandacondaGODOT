import numpy as np, sys
p = sys.argv[1] if len(sys.argv) > 1 else 'mesh.txt'
verts=[]; idx=[]
for line in open(p):
    t=line.split()
    if t[0]=='V': verts.append([float(x) for x in t[1:4]])
    elif t[0]=='I': idx.append(int(t[1]))
V=np.array(verts); I=np.array(idx)
print('min',np.round(V.min(0),3),'max',np.round(V.max(0),3))

def occ(axes, W=110, H=50):
    u,v,d=axes
    pts=V[:,[u,v,d]]
    u0,u1=V[:,u].min(),V[:,u].max(); v0,v1=V[:,v].min(),V[:,v].max()
    def px(x): return int(np.clip((x-u0)/(u1-u0+1e-9)*(W-1),0,W-1))
    def py(y): return int(np.clip((1-(y-v0)/(v1-v0+1e-9))*(H-1),0,H-1))
    img=np.zeros((H,W),bool)
    for t in range(0,len(I)-2,3):
        a,b,c=I[t],I[t+1],I[t+2]
        T=np.array([[px(V[a,u]),py(V[a,v])],[px(V[b,u]),py(V[b,v])],[px(V[c,u]),py(V[c,v])]],float)
        x0,x1=int(max(0,np.floor(T[:,0].min()))),int(min(W-1,np.ceil(T[:,0].max())))
        y0,y1=int(max(0,np.floor(T[:,1].min()))),int(min(H-1,np.ceil(T[:,1].max())))
        den=(T[1,1]-T[2,1])*(T[0,0]-T[2,0])+(T[2,0]-T[1,0])*(T[0,1]-T[2,1])
        if abs(den)<1e-12: continue
        for y in range(y0,y1+1):
            for x in range(x0,x1+1):
                X=np.array([x,y],float)
                l1=((T[1,1]-T[2,1])*(X[0]-T[2,0])+(T[2,0]-T[1,0])*(X[1]-T[2,1]))/den
                l2=((T[2,1]-T[0,1])*(X[0]-T[2,0])+(T[0,0]-T[2,0])*(X[1]-T[2,1]))/den
                l3=1-l1-l2
                if l1>=-0.02 and l2>=-0.02 and l3>=-0.02:
                    img[y,x]=True
    return img

for name,axes in [('FRONT Xh Yv depthZ',(0,2,1)),('SIDE Zh Yv depthX',(2,0,1)),('TOP Xh Zv depthY',(0,1,2))]:
    img=occ(axes)
    print('\n---',name,'---')
    for row in img:
        print(''.join('#' if v else ' ' for v in row))
import numpy as np, sys
p = sys.argv[1] if len(sys.argv) > 1 else 'mesh.txt'
verts=[]; idx=[]
for line in open(p):
    t=line.split()
    if t[0]=='V': verts.append([float(x) for x in t[1:4]])
    elif t[0]=='I': idx.append(int(t[1]))
V=np.array(verts); I=np.array(idx)
print(V.shape, I.shape, 'min', V.min(0), 'max', V.max(0), 'center', (V.min(0)+V.max(0))/2)

def render(axes, W=100, H=44):
    u,v,d=axes
    pts=V[:,[u,v,d]]
    zmin=pts[:,2].min(); zmax=pts[:,2].max()
    z=(pts[:,2]-zmin)/(zmax-zmin+1e-9)
    u0,u1=V[:,u].min(),V[:,u].max(); v0,v1=V[:,v].min(),V[:,v].max()
    def px(x): return int((x-u0)/(u1-u0+1e-9)*(W-1))
    def py(y): return int((1-(y-v0)/(v1-v0+1e-9))*(H-1))
    zbuf=np.full((H,W), 2.0)
    img=[[' ']*W for _ in range(H)]
    for t in range(0,len(I)-2,3):
        a,b,c=I[t],I[t+1],I[t+2]
        tri=pts[[a,b,c]]; zu=z[[a,b,c]]
        x0=max(0,min(px(tri[:,0].min()),px(tri[:,0].max()))); x1=min(W-1,max(px(tri[:,0].min()),px(tri[:,0].max())))
        y0=max(0,min(py(tri[:,1].min()),py(tri[:,1].max()))); y1=min(H-1,max(py(tri[:,1].min()),py(tri[:,1].max())))
        T=np.array([[px(tri[0,0]),py(tri[0,1])],[px(tri[1,0]),py(tri[1,1])],[px(tri[2,0]),py(tri[2,1])]],float)
        den=(T[1,1]-T[2,1])*(T[0,0]-T[2,0])+(T[2,0]-T[1,0])*(T[0,1]-T[2,1])
        if abs(den)<1e-12: continue
        for y in range(y0,y1+1):
            for x in range(x0,x1+1):
                X=np.array([x,y],float)
                l1=((T[1,1]-T[2,1])*(X[0]-T[2,0])+(T[2,0]-T[1,0])*(X[1]-T[2,1]))/den
                l2=((T[2,1]-T[0,1])*(X[0]-T[2,0])+(T[0,0]-T[2,0])*(X[1]-T[2,1]))/den
                l3=1-l1-l2
                if l1>=-0.01 and l2>=-0.01 and l3>=-0.01:
                    zz=l1*zu[0]+l2*zu[1]+l3*zu[2]
                    if zz<zbuf[y,x]:
                        zbuf[y,x]=zz
                        img[y][x]='#' if zz<0.33 else ('+' if zz<0.66 else '.')
    return '\n'.join(''.join(r) for r in img)

print('\n--- FRONT (X horizontal, Y vertical, depth Z) ---')
print(render((0,2,1)))
print('\n--- SIDE (Z horizontal, Y vertical, depth X) ---')
print(render((2,0,1)))
print('\n--- TOP (X horizontal, Z vertical, depth Y) ---')
print(render((0,1,2)))
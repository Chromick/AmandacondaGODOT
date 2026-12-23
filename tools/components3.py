import numpy as np, sys
from collections import defaultdict
p = sys.argv[1] if len(sys.argv) > 1 else 'mesh.txt'
verts=[]; idx=[]
for line in open(p):
    t=line.split()
    if t[0]=='V': verts.append([float(x) for x in t[1:4]])
    elif t[0]=='I': idx.append(int(t[1]))
V=np.array(verts); I=np.array(idx)
parent=list(range(len(V)))
def find(a):
    while parent[a]!=a:
        parent[a]=parent[parent[a]]; a=parent[a]
    return a
def union(a,b):
    ra,rb=find(a),find(b)
    if ra!=rb: parent[rb]=ra
for t in range(0,len(I)-2,3):
    union(I[t],I[t+1]); union(I[t],I[t+2])
groups=defaultdict(list)
for i in range(len(V)): groups[find(i)].append(i)
comps=[]
for root,vi in groups.items():
    vi=np.array(vi); lo=V[vi].min(0); hi=V[vi].max(0)
    comps.append((len(vi), lo, hi))
print('components spanning X gap (-0.27..0.16):')
for n,lo,hi in comps:
    if lo[0] < -0.2 and hi[0] > 0.16:
        print(' n=%d min=%s max=%s size=%s' % (n, np.round(lo,3), np.round(hi,3), np.round(hi-lo,3)))
print('components with Y extent > 0.25:')
for n,lo,hi in comps:
    if hi[1]-lo[1] > 0.25:
        print(' n=%d min=%s max=%s size=%s' % (n, np.round(lo,3), np.round(hi,3), np.round(hi-lo,3)))
import numpy as np, sys
from collections import defaultdict
p = sys.argv[1] if len(sys.argv) > 1 else 'mesh.txt'
verts=[]; idx=[]
for line in open(p):
    t=line.split()
    if t[0]=='V': verts.append([float(x) for x in t[1:4]])
    elif t[0]=='I': idx.append(int(t[1]))
V=np.array(verts); I=np.array(idx)
print('verts',V.shape,'idx',I.shape,'min',np.round(V.min(0),3),'max',np.round(V.max(0),3))
# component by vertex position proximity: union triangles sharing a vertex index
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
    vi=np.array(vi)
    comps.append((len(vi), V[vi].min(0), V[vi].max(0), vi))
comps.sort(key=lambda c:-c[0])
print('components:',len(comps))
for n,lo,hi,vi in comps[:15]:
    print('  verts=%5d min=%s max=%s size=%s' % (n, np.round(lo,3), np.round(hi,3), np.round(hi-lo,3)))
print('top3 verts:', sum(c[0] for c in comps[:3]), 'of', len(V))
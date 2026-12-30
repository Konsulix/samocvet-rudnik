"""Blender -b -t 2 -P contacts.py -- <directory from audit.gd> [topology]"""
from pathlib import Path
import struct
import sys
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def uint(f):
    return struct.unpack("<I", f.read(4))[0]


def array(f, n, width, dtype="<f4"):
    return np.frombuffer(f.read(n*width*4),dtype=dtype).reshape(n,width)


def topology(points, ix):
    # Duplicate vertices are intended on cell and cube boundaries.
    # Weld only bit-identical positions, then compare both directions.
    key=(points+np.float32(0)).view("V12").ravel()
    _, remap=np.unique(key,return_inverse=True)
    t = remap[ix]
    a,b=t.ravel(),np.roll(t,-1,axis=1).ravel()
    mask=a!=b
    uv = (a[mask]<<32) | b[mask]
    vu = (b[mask]<<32) | a[mask]
    return np.count_nonzero(np.sort(uv) != np.sort(vu))


def review(file, meshcheck):
    parts={}
    with file.open('rb') as f:
        for _ in range(uint(f)):
            label=('rock', 'glass', 'pitch', 'druzy')[uint(f)]
            vc, ic=uint(f),uint(f)
            points=array(f,vc,3)
            cells=array(f,vc,2)[:,0].round().astype(int)
            ix=array(f,ic//3,3,"<i4")
            assert 0<=ix.min()<=ix.max()<len(points)
            faces=cells[ix]
            assert np.all(faces==faces[:,:1]),file
            if meshcheck:
                bad=topology(points,ix)
                if bad: print("WELD",file.stem,label,bad)
            for cell in np.unique(cells):
                ids=np.flatnonzero(cells==cell)
                assert len(ids)==(ids[-1]-ids[0]+1)
                tri=ix[faces[:,0]==cell]-ids[0]
                v=points[ids]
                tree=BVHTree.FromPolygons(v.tolist(),tri.tolist(),all_triangles=True)
                parts[label+str(cell)]=(tree,v.min(0),v.max(0))
        pins={}
        for i in range(uint(f)):
            name=f.read(uint(f)).decode()
            pins[name]=array(f,2,3)
    # Every visible component must be connected by actual surface
    # intersections. Merely touching bounding boxes will not suffice.
    reached={next(iter(parts))}
    while len(reached)<len(parts):
        found=set()
        for src in reached:
            a,low,high=parts[src]
            for other in parts.keys()-reached-found:
                b,lo,hi=parts[other]
                if (lo>high).any() or (low>hi).any(): continue
                if a.overlap(b): found.add(other)
        if not found: break
        reached|=found
    missing=parts.keys()-reached
    if missing: print("SEPARATE",file.stem,sorted(missing))
    direction=Vector((0.06,0.12,1)).normalized()
    covered=set()
    for name,(pt,normal) in pins.items():
        p=Vector(pt)+Vector(normal)*0.0004
        surface={'druzy':'druzy','sprout':'rock'}.get(name,'glass')
        err=min(info[0].find_nearest(Vector(pt))[3] for k,info in parts.items() if k.startswith(surface))
        # A sprout socket is a TriangleMesh ray hit on the rock. Godot
        # snaps that query's vertices to a 0.0001 grid. Other anchors
        # come directly from the unsnapped mesh.
        limit=0.0001 if name=="sprout" else 0.00001
        assert err<limit,(file,name,err)
        v=p+direction*0.004
        for tree,*_ in parts.values():
            if tree.ray_cast(v,direction)[0] is not None:
                covered.add(name)
    if covered: print("COVERED",file.stem,sorted(covered))
    return bool(missing),bool(covered),len(parts)


if __name__=="__main__":
    args=sys.argv[sys.argv.index('--')+1:]
    paths=sorted(Path(args[0]).glob("*.bin"),key=lambda path:int(path.stem))
    results=[review(p,"topology" in args) for p in paths]
    print("BODIES",len(paths),np.sum(results,axis=0).tolist())

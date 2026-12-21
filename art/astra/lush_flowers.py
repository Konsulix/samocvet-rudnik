"""Reduce only the two 30k-triangle scans. Preserve UV seams and face winding."""
from pathlib import Path
import struct
import bpy
import bmesh

directory = Path(__file__).parent / "lush_tmp"


def block(stream, fmt):
    n, = struct.unpack("<I", stream.read(4))
    return list(struct.iter_unpack(fmt, stream.read(n)))


for key in ("rose", "daisy_0"):
    with (directory / (key + ".bin")).open("rb") as stream:
        vertices = block(stream, "<3f")
        uv = block(stream, "<2f")
        triangles = block(stream, "<3I")
    mesh = bpy.data.meshes.new(key)
    mesh.from_pydata(vertices, [], [t[::-1] for t in triangles])
    layer = mesh.uv_layers.new()
    for loop in mesh.loops:
        layer.data[loop.index].uv = uv[loop.vertex_index]
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=0.000002)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(key, mesh)
    bpy.context.collection.objects.link(obj)
    decimate = obj.modifiers.new("Card", "DECIMATE")
    decimate.ratio = 0.145
    decimate.use_collapse_triangulate = True
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    reduced = evaluated.to_mesh()
    with (directory / (key + ".lod")).open("wb") as stream:
        for tri in reduced.loop_triangles:
            for loop in reversed(tri.loops):
                vert = reduced.vertices[reduced.loops[loop].vertex_index]
                tex = reduced.uv_layers.active.data[loop].uv
                stream.write(struct.pack("<8f", *vert.co, *vert.normal, *tex))
    evaluated.to_mesh_clear()

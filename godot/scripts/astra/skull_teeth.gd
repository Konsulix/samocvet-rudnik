## (24.12, owner) "Too perfect": a full row of white teeth on every skull. Most rows now miss a few — one or two, now
## and then many, a full row is rare; in a run or here and there, upper and lower apart. A lost tooth is either gone
## (the gum bone shows) or worn down to its root; one may lean in its socket. Own stream: nothing else moves.
extends RefCounted

const Scan := preload("res://scripts/astra/skull_scan.gd")

static func thin(sd: int, parts: Dictionary, light: Dictionary, full := false) -> void:
    var r := RandomNumberGenerator.new()
    r.seed = sd ^ 0x2b7ee1
    for key: String in ["teeth_up", "teeth_low"]:
        if not parts.has(key): continue
        var roll := r.randf()   # (drawn even on a full row: the lower row's chances stay its own)
        var many := 0 if roll < 0.12 else (r.randi_range(1, 2) if roll < 0.55 else (r.randi_range(3, 5) if roll < 0.86 else r.randi_range(6, 9)))
        if full: continue
        _row(parts[key], light, key, key == "teeth_up", many, r)

static func _row(part: Scan, light: Dictionary, key: String, upper: bool, many: int, r: RandomNumberGenerator) -> void:
    # each tooth is its own island of faces
    var n := part.verts.size()
    var par := PackedInt32Array()
    par.resize(n)
    for i in n: par[i] = i
    var top := func(x: int) -> int:
        while par[x] != x:
            par[x] = par[par[x]]
            x = par[x]
        return x
    for i in range(0, part.faces.size(), 3):
        var a: int = top.call(part.faces[i])
        par[a] = top.call(part.faces[i + 2])
        var b: int = top.call(part.faces[i + 1])
        par[b] = top.call(part.faces[i + 2])
    var islands := {}
    for i in n:
        var t: int = top.call(i)
        if not islands.has(t): islands[t] = PackedInt32Array()
        islands[t].append(i)
    var teeth: Array = islands.values()
    # round the arch: from one end to the other, so a run of lost teeth is a gap of neighbours
    var mid := Vector3.ZERO
    for v in part.verts: mid += v
    mid /= maxf(1, n)
    var centre := func(t: PackedInt32Array) -> Vector3:
        var c := Vector3.ZERO
        for i in t: c += part.verts[i]
        return c / t.size()
    teeth.sort_custom(func(a: PackedInt32Array, b: PackedInt32Array) -> bool:
        var ca: Vector3 = centre.call(a)
        var cb: Vector3 = centre.call(b)
        return atan2(ca.x - mid.x, ca.z - mid.z + 0.5) < atan2(cb.x - mid.x, cb.z - mid.z + 0.5))
    var count := teeth.size()
    var lost := {}
    many = mini(many, count - 2)
    if many > 0:
        if r.randf() < 0.4:
            var from := r.randi_range(0, count - many)
            for k in many: lost[from + k] = true
        else:
            while lost.size() < many: lost[r.randi_range(0, count - 1)] = true
    var leans := r.randi_range(0, count - 1) if r.randf() < 0.3 else -1
    var gone := {}
    for t in count:
        var idx: PackedInt32Array = teeth[t]
        var lo := INF
        var hi := -INF
        var root := Vector3.ZERO
        for i in idx:
            lo = minf(lo, part.verts[i].y)
            hi = maxf(hi, part.verts[i].y)
        # the gum end: up for the upper row, down for the lower
        var gum := hi if upper else lo
        for i in idx: root += Vector3(part.verts[i].x, gum, part.verts[i].z)
        root /= idx.size()
        if lost.has(t):
            if r.randf() < 0.55:
                gone[t] = true
                continue
            # worn to the root: everything past a quarter of its height pressed back to that line
            var keep := (hi - lo) * r.randf_range(0.18, 0.34)
            for i in idx:
                var v := part.verts[i]
                if upper and v.y < gum - keep: v.y = gum - keep + (v.y - (gum - keep)) * 0.08
                elif not upper and v.y > gum + keep: v.y = gum + keep + (v.y - (gum + keep)) * 0.08
                part.verts[i] = v
        elif t == leans:
            var turn := Basis(Vector3(r.randf_range(-1, 1), 0, r.randf_range(-1, 1)).normalized(), r.randf_range(0.10, 0.22))
            for i in idx: part.verts[i] = root + turn * (part.verts[i] - root)
    part.recompute()
    if gone.is_empty(): return
    # drop the fallen teeth from the mesh and from the baked light alike
    var dead := PackedByteArray()
    dead.resize(n)
    for t: int in gone:
        for i: int in teeth[t]: dead[i] = 1
    var remap := PackedInt32Array()
    remap.resize(n)
    var verts := PackedVector3Array()
    var normals := PackedVector3Array()
    var field := PackedByteArray()
    var old: PackedByteArray = light[key]
    for i in n:
        if dead[i] == 1:
            remap[i] = -1
            continue
        remap[i] = verts.size()
        verts.append(part.verts[i])
        normals.append(part.normals[i])
        field.append(old[2 * i])
        field.append(old[2 * i + 1])
    var faces := PackedInt32Array()
    for i in part.faces.size():
        if remap[part.faces[i]] >= 0: faces.append(remap[part.faces[i]])
    part.verts = verts
    part.normals = normals
    part.faces = faces
    light[key] = field

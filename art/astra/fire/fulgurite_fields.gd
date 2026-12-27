## Data textures, generated once outside the game. Run as
## godot --headless --script <this .gd> from the worktree root.
extends SceneTree

const SIZE := 512
const CELLS := 67
const BASE := "godot/assets/astra/fulgurite_"

func noise(sd: int, octaves: int, gain: float) -> FastNoiseLite:
    var n := FastNoiseLite.new()
    n.seed = sd
    n.frequency = 1.0
    n.fractal_octaves = octaves
    n.fractal_gain = gain
    n.fractal_lacunarity = 2.08
    return n

func field(n: FastNoiseLite, uv: Vector2, f: float) -> float:
    var q := uv*f
    var x := smoothstep(0.0,1.0,uv.x)
    var y := smoothstep(0.0,1.0,uv.y)
    var a := lerpf(n.get_noise_2dv(q),n.get_noise_2dv(q-Vector2(f,0)),x)
    var b := lerpf(n.get_noise_2dv(q-Vector2(0,f)),n.get_noise_2dv(q-Vector2(f,f)),x)
    return lerpf(a,b,y)

func _init() -> void:
    var wind := noise(671439,5,0.55)
    var silt := noise(44171,6,0.64)
    var smoke := noise(243135,4,0.45)
    var rng := RandomNumberGenerator.new()
    rng.seed = 932137
    var cells := PackedVector4Array()
    for i in CELLS*CELLS:
        cells.append(Vector4(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
    var sand := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
    var flow := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
    var h := PackedFloat32Array()
    var colors := PackedVector2Array()
    for y in SIZE:
        for x in SIZE:
            var uv := Vector2(x,y)/SIZE
            var drift := field(wind,uv,5.25)
            var tiny := field(silt,uv,81.0)
            var haze := field(smoke,uv,9.3)
            var grit := field(silt,uv,16.0)
            # Independent frequencies for optical depth, flow and inclusions.
            var bend := uv+Vector2(haze,drift)*0.065
            var wave := field(smoke,bend,5.6)
            var foil := field(wind,bend,18.3)
            flow.set_pixel(x,y,Color(0.5+drift*0.68,0.5+grit,0.5+wave*0.79,0.5+foil*0.72).clamp())
            var p := uv*CELLS+Vector2(grit,tiny)*0.21
            var lo := Vector2i(p.floor())
            var first := 100.0
            var second := 100.0
            var fleck := Vector4()
            var delta := Vector2()
            for iy in range(lo.y-1,lo.y+2):
                for ix in range(lo.x-1,lo.x+2):
                    var c := cells[posmod(iy,CELLS)*CELLS+posmod(ix,CELLS)]
                    var d := p-(Vector2(ix,iy)+Vector2(c.x,c.y))
                    var metric := d.length_squared()
                    if metric<first:
                        second = first
                        first = metric
                        delta = d
                        fleck = c
                    elif metric<second:
                        second = metric
            var grain := smoothstep(0.0,0.25,second-first)
            var slope := delta.dot(Vector2(fleck.w,fracture(fleck.z))-Vector2(0.5,0.5))*0.45
            h.append(0.38*grain+slope-0.18*first+0.29*fleck.z+0.25*tiny+0.25*grit)
            var value := 0.19+0.41*fleck.z+0.092*fleck.w+0.27*tiny+0.11*grit
            colors.append(Vector2(value*(0.62+0.57*grain),fleck.w))
    for y in SIZE:
        for x in SIZE:
            var dx := h[y*SIZE+posmod(x-1,SIZE)]-h[y*SIZE+posmod(x+1,SIZE)]
            var dy := h[posmod(y-1,SIZE)*SIZE+x]-h[posmod(y+1,SIZE)*SIZE+x]
            var tint := colors[y*SIZE+x]
            sand.set_pixel(x,y,Color(0.5+0.69*dx,0.5+0.69*dy,tint.x,tint.y).clamp())
    print("GRAINS ",error_string(sand.save_png(BASE+"grit.png")))
    print("FLOW ",error_string(flow.save_png(BASE+"flow.png")))
    quit()

func fracture(x: float) -> float:
    return fposmod(x*12.39+0.17,1.0)

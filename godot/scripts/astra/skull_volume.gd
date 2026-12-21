## Small local volume around the cleft. The refracted rays can encounter
## the actual broken surface without sampling a viewport or the screen.
extends RefCounted

const SIDE := 64
const STEP := 0.020
const AREA := SIDE*SIDE
const TONES := {
    "gold":Vector3(1,.57,.13),"copper":Vector3(.88,.34,.14),
    "silver":Vector3(.71,.81,1),"nacre":Vector3(.76,.87,1),
    "agate":Vector3(.08,.33,.41),"glass":Vector3(.11,.41,.62),
    "geode":Vector3(.22,.15,.25),"pyrite":Vector3(.56,.39,.19),
    "opal":Vector3(.19,.35,.47),"kintsugi":Vector3(.11,.18,.28)
}

static func bind(mat: ShaderMaterial, origin: Vector3, skin: String,
        xyz: PackedVector3Array, normals: PackedVector3Array, tint: PackedColorArray) -> void:
    var pixels := PackedByteArray()
    pixels.resize(AREA*SIDE*2)
    var taps := PackedInt32Array()
    for z in range(-1,2):
        for y in range(-1,2):
            for x in range(-1,2):
                if x*x+y*y+z*z<=2: taps.append(2*(x+y*SIDE+z*AREA))
    var half := Vector3.ONE*((SIDE-1)*0.5)
    for i in xyz.size():
        var p := ((xyz[i]-origin)/STEP+half).round()
        var d := (p-half).abs()
        if d[d.max_axis_index()]>SIDE*0.5-1: continue
        var offset := 2*int(p.x+p.y*SIDE+p.z*AREA)
        var ao := tint[i].r
        var key := maxf(0,normals[i].dot(Vector3(-0.49,0.73,0.47)))
        var light := (0.32+0.69*key)*ao*ao*(1.0-0.91*tint[i].b)
        var value := clampi(int(light*255),2,255)
        for t in taps:
            var j := offset+t
            pixels[j] = 255
            pixels[j+1] = maxi(pixels[j+1],value)
    var slices: Array[Image] = []
    for z in SIDE:
        var bytes := pixels.slice(2*z*AREA,2*(z+1)*AREA)
        slices.append(Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RG8,bytes))
    var tex := ImageTexture3D.new()
    tex.create(Image.FORMAT_RG8,SIDE,SIDE,SIDE,false,slices)
    mat.set_shader_parameter("bone_field",tex)
    mat.set_shader_parameter("bone_origin",Vector4(origin.x,origin.y,origin.z,1.0/(SIDE*STEP)))
    mat.set_shader_parameter("bone_colour",TONES.get(skin,Vector3(.92,.78,.62)))

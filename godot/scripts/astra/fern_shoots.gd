## (24.12, owner: "the young ferns, the rolled ones" — real scans, never bigger than the fern itself) A fern's young shoots:
## the royal fern's croziers and young bracken (ffish.asia / floraZia.com, CC0), lightened with their own textures by
## prototype/tools/ferns/fern_prep.py. In the frame of the grown blades (life_plants.gd FERN_PACK): foot at the origin,
## one unit along +Z (the scans stand along +Y, their roll flat to +-Z: UPRIGHT lays them so).
extends RefCounted

const DIR := "res://assets/astra/life/shoots/"
const UPRIGHT := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
const MESHES := {
    curl_a=preload("res://assets/astra/life/shoots/curl_a.obj"),
    curl_b=preload("res://assets/astra/life/shoots/curl_b.obj"),
    bracken_a=preload("res://assets/astra/life/shoots/bracken_a.obj"),
    bracken_b=preload("res://assets/astra/life/shoots/bracken_b.obj"),
    bracken_c=preload("res://assets/astra/life/shoots/bracken_c.obj"),
}
# points on each one's skin, in the blades' frame: a scan is not read back from the video chip on a building thread
const SHOOTS := [
    {name="curl_a", tris=2600, at=[Vector3(0.033,-0.009,0.003),Vector3(-0.052,-0.008,0.161),Vector3(-0.024,-0.043,0.145),Vector3(0.001,0.041,0.001),Vector3(0.026,0.021,0.211),Vector3(-0.084,-0.008,0.331),Vector3(-0.031,-0.050,0.333),Vector3(-0.013,0.034,0.173),Vector3(-0.019,0.025,0.349),Vector3(-0.143,-0.020,0.489),Vector3(-0.102,-0.050,0.351),Vector3(-0.072,0.048,0.478),Vector3(-0.003,0.020,0.666),Vector3(-0.213,0.006,0.659),Vector3(-0.083,-0.044,0.538),Vector3(-0.115,0.079,0.653),Vector3(0.062,0.053,0.805),Vector3(-0.242,0.054,0.773),Vector3(-0.082,-0.053,0.746),Vector3(-0.067,0.156,0.821),Vector3(0.065,0.045,0.835),Vector3(-0.252,0.038,0.863),Vector3(-0.079,-0.024,0.840),Vector3(-0.072,0.151,0.848)]},
    {name="curl_b", tris=2600, at=[Vector3(0.065,0.009,0.151),Vector3(-0.040,-0.019,0.001),Vector3(0.021,-0.040,0.144),Vector3(0.013,0.050,0.090),Vector3(0.097,-0.005,0.327),Vector3(0.003,0.012,0.169),Vector3(0.031,-0.047,0.172),Vector3(0.037,0.047,0.192),Vector3(0.134,0.007,0.462),Vector3(0.021,0.020,0.346),Vector3(0.107,-0.051,0.491),Vector3(0.084,0.051,0.455),Vector3(0.185,-0.001,0.661),Vector3(-0.127,-0.031,0.667),Vector3(-0.068,-0.096,0.666),Vector3(0.003,0.096,0.664),Vector3(0.247,0.008,0.706),Vector3(-0.194,0.036,0.718),Vector3(0.074,-0.099,0.697),Vector3(0.003,0.141,0.795),Vector3(0.214,0.044,0.876),Vector3(-0.163,0.060,0.840),Vector3(0.005,-0.068,0.834),Vector3(-0.024,0.128,0.833)]},
    {name="bracken_a", tris=3400, at=[Vector3(0.026,-0.000,0.002),Vector3(-0.036,-0.012,0.167),Vector3(-0.004,-0.024,0.030),Vector3(0.001,0.029,0.140),Vector3(0.068,0.007,0.316),Vector3(-0.101,-0.029,0.314),Vector3(-0.088,-0.039,0.312),Vector3(-0.040,0.098,0.323),Vector3(0.086,0.014,0.466),Vector3(-0.191,-0.047,0.484),Vector3(-0.178,-0.057,0.480),Vector3(-0.186,0.188,0.499),Vector3(0.089,0.041,0.550),Vector3(-0.407,0.232,0.664),Vector3(-0.193,-0.096,0.657),Vector3(-0.380,0.272,0.664),Vector3(0.119,0.115,0.827),Vector3(-0.453,0.236,0.741),Vector3(-0.200,-0.125,0.740),Vector3(-0.325,0.337,0.767),Vector3(0.122,0.128,0.848),Vector3(-0.355,0.035,0.843),Vector3(-0.296,0.005,0.840),Vector3(0.004,0.380,0.966)]},
    {name="bracken_b", tris=2199, at=[Vector3(0.030,-0.007,0.005),Vector3(-0.036,0.007,0.097),Vector3(-0.006,-0.034,0.001),Vector3(-0.003,0.037,0.160),Vector3(0.028,0.006,0.326),Vector3(-0.034,0.009,0.195),Vector3(-0.005,-0.018,0.176),Vector3(-0.010,0.039,0.181),Vector3(0.037,0.016,0.482),Vector3(-0.029,0.018,0.343),Vector3(0.007,-0.017,0.336),Vector3(0.004,0.044,0.487),Vector3(0.098,0.015,0.664),Vector3(-0.016,0.019,0.500),Vector3(0.020,-0.002,0.501),Vector3(0.061,0.063,0.662),Vector3(0.179,0.017,0.828),Vector3(-0.042,0.006,0.821),Vector3(0.001,-0.047,0.824),Vector3(0.132,0.093,0.832),Vector3(0.195,0.041,0.895),Vector3(-0.065,0.040,0.901),Vector3(0.028,-0.063,0.873),Vector3(0.113,0.114,0.852)]},
    {name="bracken_c", tris=2200, at=[Vector3(0.074,0.003,0.153),Vector3(-0.049,-0.002,0.001),Vector3(0.008,-0.043,0.082),Vector3(-0.014,0.045,0.003),Vector3(0.112,-0.012,0.318),Vector3(-0.002,-0.018,0.168),Vector3(0.075,-0.047,0.328),Vector3(0.048,0.039,0.187),Vector3(0.140,-0.009,0.490),Vector3(0.045,0.003,0.342),Vector3(0.084,-0.055,0.468),Vector3(0.095,0.028,0.374),Vector3(0.139,-0.015,0.509),Vector3(0.024,-0.030,0.661),Vector3(0.085,-0.055,0.524),Vector3(0.084,0.022,0.624),Vector3(0.094,-0.027,0.669),Vector3(-0.258,0.041,0.823),Vector3(-0.217,-0.135,0.826),Vector3(-0.165,0.117,0.825),Vector3(-0.020,-0.007,0.845),Vector3(-0.315,-0.051,0.944),Vector3(-0.223,-0.146,0.859),Vector3(-0.196,0.129,0.881)]},
]
static var _all := []
static var _lock := Mutex.new()

static func all() -> Array:
    _lock.lock()
    if _all.is_empty():
        for s: Dictionary in SHOOTS:
            var m := ShaderMaterial.new()
            m.shader=SpecFungi.SHADER
            m.set_shader_parameter("tex_d",load(DIR+s.name+"_d.png"))
            var curl: bool = s.name.begins_with("curl")
            m.set_shader_parameter("tint",Vector3(0.76,1.0,0.50) if curl else Vector3(0.72,1.0,0.46))   # (the studio lamps are warm: a dry brown without it)
            m.set_shader_parameter("gain",1.08 if curl else 1.75)
            m.set_shader_parameter("sat",1.35 if curl else 1.25)
            m.set_shader_parameter("rough",0.75)
            m.set_shader_parameter("sway",0.02)
            m.set_shader_parameter("back_k",0.1)
            _all.append({mesh=MESHES[s.name],points=PackedVector3Array(s.at),reach=1.0,tris=s.tris,mat=m})
    var out := _all
    _lock.unlock()
    return out

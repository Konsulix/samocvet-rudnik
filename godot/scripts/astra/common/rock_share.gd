extends RefCounted

# Shares (19.12, the owner): compact 20 %, medium 35 %, wide 45 % — big plants (ferns) fit only on wide slabs.
# Independent of the layout, palette and gene streams. The three estimates
# are for the exposed top after growth, before any game decorations.
static func roll(stream_seed: int, expected: Vector3) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = stream_seed
    var chance := rng.randf()
    if chance < 0.20: return {"kind":"compact", "open":expected.x}
    if chance < 0.55: return {"kind":"medium", "open":expected.y}
    return {"kind":"wide", "open":expected.z}

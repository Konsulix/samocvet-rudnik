extends RefCounted

# Independent of the layout, palette and gene streams.
static func roll(stream_seed: int) -> String:
    var rng := RandomNumberGenerator.new()
    rng.seed = stream_seed
    var chance := rng.randf()
    if chance < 0.35: return "compact"
    if chance < 0.80: return "medium"
    return "wide"

## Compare the relief used by the glass with a direct vertical ray per texel.
## --headless --path godot --script <absolute path> -- 256
extends SceneTree
const C := preload("res://scripts/astra/quartz_cluster.gd")
const Q := preload("res://scripts/astra/quartz.gd")
const Rock := preload("res://scripts/astra/quartz_crag.gd")
const SIZE := Rock.PIXELS

func _init() -> void:
    test.call_deferred()

func test() -> void:
    var args := OS.get_cmdline_user_args()
    var total := int(args[0]) if args.size() else 24
    var ray_time := 0
    var scan_time := 0
    var changed := 0
    var biggest := 0
    var misses := 0
    var bad := 0
    for sd in range(1,total+1):
        var c := C.new()
        c._grow(sd,Q.rock_share(sd))
        var crag := c.crag
        var zoom := Vector2(SIZE,SIZE)/(2.52*crag.extent)
        var offset := Vector2.ONE*(0.5*SIZE-0.5)
        var data := PackedByteArray()
        data.resize(SIZE*SIZE*2)
        var tick := Time.get_ticks_usec()
        crag._rasterize(data,zoom,offset)
        scan_time += Time.get_ticks_usec()-tick
        var test_grid := PackedByteArray()
        test_grid.resize(SIZE*SIZE*2)
        tick = Time.get_ticks_usec()
        for y in SIZE:
            for x in SIZE:
                var q := (Vector2(x,y)-offset)/zoom
                var p := crag.pin(q)
                if p.is_finite():
                    var value := (p.y-crag.dip.dot(q))*1.75+0.5
                    test_grid[2*(y*SIZE+x)] = clampi(roundi(value*255.0),1,255)
        ray_time += Time.get_ticks_usec()-tick
        for i in range(0,data.size(),2):
            var delta := absi(test_grid[i]-data[i])
            if not delta: continue
            changed += 1
            if test_grid[i]==0 or data[i]==0: misses += 1
            biggest = maxi(biggest,delta)
            if delta>1:
                if bad<8: print("DELTA ",sd," index ",i," ",test_grid[i]," vs ",data[i])
                bad += 1
    print("PROFILE ",total," seeds  samples ",total*SIZE*SIZE," changed ",changed," max ",biggest,
        " >1 ",bad," outline ",misses," ray ms ",ray_time/(1000.0*total)," scan ms ",scan_time/(1000.0*total))
    quit(1 if bad>0 else 0)

## Compare the final card regions byte for byte with the game captures.
## Arguments are the ordered card job keys, then the six old keys.
extends SceneTree

func _init() -> void:
    var folder: String = get_script().resource_path.get_base_dir()
    var art := folder.get_base_dir().get_base_dir()
    var dir := folder.path_join("tmp")
    var jobs := OS.get_cmdline_user_args()
    var comparison := jobs.slice(42)
    assert(jobs.size()==48)
    var checked := 0
    var failures := 0
    for before in [false,true]:
        var page := Image.load_from_file(art.path_join("iter2_fern_before.png" if before else "iter2_fern.png"))
        var old := Image.load_from_file(art.path_join("final_fern.png"))
        for i in (12 if before else 42):
            var key := comparison[i%6] if before else jobs[i]
            var card := old if before and i<6 else Image.load_from_file(dir.path_join("cards_"+key+".png"))
            var offset := 390*(i%6) if before and i<6 else 0
            var original := card.get_region(Rect2i(10+offset,98,370,648))
            var cell := page.get_region(Rect2i(30+i%6*380,170+i/6*716,370,648))
            original.convert(Image.FORMAT_RGB8)
            cell.convert(Image.FORMAT_RGB8)
            if original.get_data()!=cell.get_data():
                print("DIFF ",key," in ",page.get_size())
                failures += 1
            checked += 1
    print("SHEETS ",checked," cards, ",failures," differences")
    quit(1 if failures else 0)

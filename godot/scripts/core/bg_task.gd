## (13.12) Work on a worker thread for a card's layer (the candles' altar, the trilobites on the silt), awaited by a
## function that belongs to no card: closed before the work is done, the card's own coroutine is dropped with it,
## but this one still waits the task out (a task never waited for crashed the game as it quit) and frees what was made
## for the card that is gone. `orphans`: what the task makes, off the tree — Nodes, or Dictionaries with a `node`.
## True if `owner` is still there to take it.
class_name BgTask

static func run(task: Callable, owner: Object, orphans: Array) -> bool:
	var id := WorkerThreadPool.add_task(task, true, "card layer")
	var tree := Engine.get_main_loop() as SceneTree
	var wr: WeakRef = weakref(owner)
	while not WorkerThreadPool.is_task_completed(id):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(id)
	if wr.get_ref() != null and is_instance_valid(wr.get_ref()): return true
	for o in orphans:
		var n: Node = (o as Dictionary).get("node") if o is Dictionary else o as Node
		if is_instance_valid(n) and not n.is_inside_tree(): n.free()
	return false

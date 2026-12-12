extends Node
class_name StandIns
## G4, step one (plan: use Godot's own tools, 11 Dec 2026). Every thing in the world (house, tree, crop,
## fence...) is drawn once by its own code into a SubViewport, and the picture is kept on a shared page
## (a 2048 px texture). From then on the thing draws one textured rectangle from that page, so Godot
## batches whole runs of things into a single draw call, instead of 7 to 18 calls each for the shapes
## and images of the code drawing (G0: 280 to 1,157 draw calls a frame, almost all from things).
## These are stand-ins: when Art-Assets images arrive, a kind's picture comes from them instead.
##
## A thing's look depends only on its data (some kinds vary with position), so the picture is keyed by
## data.hash(). Pictures are made at the camera's zoom, so they stay sharp; a new zoom starts over.
## Until its picture is ready a thing draws itself the old way, so nothing ever goes missing.
## No renderer (headless tests): nothing is baked and everything draws the old way.

const PAGE := 2048          # page and work-area size, pixels
const PAD := 2              # pixels between pictures on a page
const MARGIN := 40.0        # extra room round a thing's estimated box (leaves, roofs, rings)
const MAX_PAGES := 8        # past this, start over (Bud's farm at close zoom needs 5)

static var current: StandIns  # the one in use (Thing reads it)
signal cleared  # every picture is gone: things drawn from them must draw again

var scale := 1.0
var vp: SubViewport
var stage: Node2D
var pages: Array[ImageTexture] = []
var page_images: Array[Image] = []
var shelf := Vector3i.ZERO  # x, y, height of the current shelf on the last page
var entries := {}           # look key -> {page, region (page px), rect (thing-local px at zoom 1)} or {skip}
var waiting: Array = []     # things asking for a picture
var busy := false
var material := CanvasItemMaterial.new()  # the pages hold premultiplied colour (drawn on transparent)
var baked := 0
var skipped := 0


func _ready() -> void:
	current = self
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	vp = SubViewport.new()
	vp.size = Vector2i(PAGE, PAGE)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	stage = Node2D.new()
	vp.add_child(stage)
	add_child(vp)


## Can this renderer make pictures at all? (The headless dummy renderer cannot.)
static func works() -> bool:
	return DisplayServer.get_name() != "headless"


func picture(key: int) -> Dictionary:
	return entries.get(key, {})


func ask(t: Node2D) -> void:
	if not waiting.has(t):
		waiting.append(t)


## Start over at a new zoom: pictures are made at the size they are shown.
func set_zoom(z: float) -> void:
	if is_equal_approx(z, scale):
		return
	scale = z
	clear()


func clear() -> void:
	entries.clear()
	dirty.clear()
	pages.clear()
	page_images.clear()
	shelf = Vector3i.ZERO
	cleared.emit()


func _process(_delta: float) -> void:
	if busy or waiting.is_empty() or not works():
		return
	_bake()


## Lay out as many waiting things as fit in the work area, render it once, cut out each picture.
func _bake() -> void:
	busy = true
	var batch: Array = []   # [thing copy, key, cell in work-area px, local box]
	var row := Vector3i.ZERO  # x, y, height of the work area's current row
	var keep: Array = []
	for t in waiting:
		if not is_instance_valid(t) or not t.is_inside_tree():
			continue
		var key: int = t.look_key()
		if entries.has(key) or batch.any(func(b): return b[1] == key):
			t.queue_redraw()
			continue
		var box: Rect2 = t.local_box().grow(MARGIN)
		var sz := Vector2i(ceili(box.size.x * scale), ceili(box.size.y * scale))
		if sz.x > PAGE or sz.y > PAGE:
			entries[key] = {"skip": true}
			skipped += 1
			continue
		if row.x + sz.x > PAGE:
			row = Vector3i(0, row.y + row.z, 0)
		if row.y + sz.y > PAGE:
			keep.append(t)  # next time
			continue
		var cell := Rect2i(row.x, row.y, sz.x, sz.y)
		row.x += sz.x
		row.z = maxi(row.z, sz.y)
		var copy := Thing.new()
		copy.no_picture = true
		copy.setup(t.data.duplicate(true))
		# A thing draws at its place in the world, measured from its own position, so it can't be moved;
		# a holder moves it instead, putting its box on the cell.
		var holder := Node2D.new()
		holder.position = Vector2(cell.position) / scale - (copy.position + box.position)
		holder.add_child(copy)
		stage.add_child(holder)
		batch.append([holder, key, cell, box, t])
	waiting = keep
	if batch.is_empty():
		busy = false
		return
	stage.scale = Vector2(scale, scale)  # copies are placed in zoom-1 px; the stage makes them full size
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	for b in batch:
		var cell: Rect2i = b[2]
		var part := img.get_region(cell)
		var used := part.get_used_rect()
		var key: int = b[1]
		if used.size.x == 0:  # draws nothing: nothing to keep
			entries[key] = {"skip": true}
		elif used.position.x == 0 or used.position.y == 0 or used.end.x >= cell.size.x or used.end.y >= cell.size.y:
			entries[key] = {"skip": true}  # ran past its box: keep drawing it the old way
			skipped += 1
		else:
			_keep(key, part.get_region(used), b[3].position + Vector2(used.position) / scale, Vector2(used.size) / scale)
		b[0].queue_free()
		if is_instance_valid(b[4]):
			b[4].queue_redraw()
	_upload()
	busy = false


var dirty := {}  # pages changed since the last upload


func _keep(key: int, pic: Image, at: Vector2, size: Vector2) -> void:
	var w := pic.get_width()
	var h := pic.get_height()
	if not page_images.is_empty() and shelf.x + w > PAGE:  # next shelf
		shelf = Vector3i(0, shelf.y + shelf.z + PAD, 0)
	if page_images.is_empty() or shelf.y + h > PAGE:  # next page
		if page_images.size() >= MAX_PAGES:
			clear()  # start over; the things in view ask again
		page_images.append(Image.create_empty(PAGE, PAGE, false, Image.FORMAT_RGBA8))
		pages.append(null)
		shelf = Vector3i.ZERO
	var p := page_images.size() - 1
	dirty[p] = true
	if pic.get_format() != Image.FORMAT_RGBA8:
		pic.convert(Image.FORMAT_RGBA8)
	page_images[p].blit_rect(pic, Rect2i(0, 0, w, h), Vector2i(shelf.x, shelf.y))
	entries[key] = {"page": p, "region": Rect2(shelf.x, shelf.y, w, h), "rect": Rect2(at, size)}
	shelf.x += w + PAD
	shelf.z = maxi(shelf.z, h)
	baked += 1


func _upload() -> void:
	for p in dirty:
		if p >= page_images.size():
			continue
		if pages[p] == null:
			pages[p] = ImageTexture.create_from_image(page_images[p])
		else:
			pages[p].update(page_images[p])
	dirty.clear()

extends RefCounted
# Five-column original sign alphabet, low bit at the cap line.
const KEYS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .,:!+/-'<>?()%#*="
const GLYPHS := [
	[126,9,9,9,126],[127,73,73,73,54],[62,65,65,65,34],[127,65,65,34,28],[127,73,73,73,65],
	[127,9,9,9,1],[62,65,73,73,122],[127,8,8,8,127],[65,65,127,65,65],[32,64,64,64,63],
	[127,8,20,34,65],[127,64,64,64,64],[127,2,12,2,127],[127,4,8,16,127],[62,65,65,65,62],
	[127,9,9,9,6],[62,65,81,33,94],[127,9,25,41,70],[38,73,73,73,50],[1,1,127,1,1],
	[63,64,64,64,63],[31,32,64,32,31],[127,32,24,32,127],[99,20,8,20,99],[7,8,120,8,7],[97,81,73,69,67],
	[62,81,73,69,62],[0,66,127,64,0],[98,81,73,73,70],[34,65,73,73,54],[24,20,18,127,16],
	[47,73,73,73,49],[62,73,73,73,50],[1,1,113,9,7],[54,73,73,73,54],[38,73,73,73,62],
	[0,0,0,0,0],[0,96,96,0,0],[0,64,48,0,0],[0,54,54,0,0],[0,0,95,0,0],[8,8,62,8,8],[96,16,8,4,3],
	[8,8,8,8,8],[0,1,3,0,0],[8,20,34,65,0],[0,65,34,20,8],[2,1,81,9,6],[0,28,34,65,0],[0,65,34,28,0],
	[67,35,8,98,97],[20,127,20,127,20],[20,8,62,8,20],[20,20,20,20,20]]
var atlas: ImageTexture

func _init() -> void:
	var sheet := Image.create(KEYS.length()*9,16,false,Image.FORMAT_RGBA8)
	sheet.fill(Color.TRANSPARENT)
	for i in KEYS.length():
		for x in 5:
			for y in 7:
				if GLYPHS[i][x] & (1<<y):
					sheet.set_pixel(i*9+x,y,Color.WHITE)
					var tilt := (7-y)>>2
					sheet.set_pixel(i*9+x+tilt,8+y,Color.WHITE)
					sheet.set_pixel(i*9+x+tilt+1,8+y,Color.WHITE)
	atlas = ImageTexture.create_from_image(sheet)

func stamp(c: CanvasItem, x: int, y: int, s: String, col: Color, k:=1, skew:=false) -> void:
	for ch in s:
		var i := KEYS.find(ch)
		if i >= 0 and ch != " ":
			c.draw_texture_rect_region(atlas,Rect2(x,y,8*k,7*k),Rect2(i*9,8 if skew else 0,8,7),col)
		x += (7 if skew else 6)*k

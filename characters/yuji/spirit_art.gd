extends RefCounted

# Pixel patterns for the respawn effect. Each character is one palette index.
const COLORS := {
	"#": Color("191b31"), "s": Color("383c59"), "m": Color("555f7c"),
	"g": Color("808ca3"), "l": Color("adbaca"), "h": Color("c9d5de"),
	"v": Color("355448"), "b": Color("598553"), "y": Color("9cb965"),
	"r": Color("8a2933"), "R": Color("d54b3e"), "o": Color("f78a4b"),
	"p": Color("f2c97a"), "d": Color("a2683a"),
	"t": Color("185277"), "a": Color("2396af"), "c": Color("52dcdb"),
	"i": Color("a0f3e8"), "w": Color("d1fff0")
}

const STONE := [
	".............##########.............",
	"...........##hllllllllg##...........",
	"..........#hllggggggggglm#..........",
	".........#hlgggmmmmmmggglm#.........",
	".........#lggms######smggm#.........",
	"........#hlgms#ggggggms#gms#........",
	"........#lggs#glgggggmm#gms#........",
	"........#lgms#gggggggmm#gms#........",
	"........#lgms#gggmmgggm#gms#........",
	"........#lgms#gggmmgmgm#gms#........",
	"........#ggms#ggmgmmggm#gms#........",
	".......#rrgms#gggmmgggm#gmr#........",
	".......#Rorrr#gggggggg#rrRo#........",
	"........#rrRoRrrddddrrRoRrr#........",
	"........#lgrrrrdppppdrrrrms#........",
	"........#lgms#gdprrpdgm#gms#........",
	"........#lgms#gdprrpdgm#gms#........",
	"........#lgms#gdpRrpdgm#gms#........",
	"........#lgms#gdprppdgm#gms#........",
	"........#ggms#gdprrpdgm#gms#........",
	"........#ggms#mdppppdmm#mms#........",
	"........#mgms#msddddssm#mms#........",
	"......v.#mgmss########ssmms#..v.....",
	".....vyv#mmmmmssssssssmmmss#.vbv....",
	"..rr.vbv####################vbyv....",
	".rRor#bvlhllllllllllllllgggvbyv.rr..",
	".rRRr#vbbbbggggggggggggmmmbbv##rRor.",
	"..rv##svvvvmmmmmmmmmmmmmmvvvss#rRRr.",
	".vbv#sssssssssssssssssssssssss##rv..",
	"vbyv############################vbv.",
	".vv#llggggggggggggggggggggggmmmsvvv.",
	"..#ggggmmggggggmmggggggggmmmmmsms#..",
	"..#mmmmmmmmmmmmmmmmmmmmmmmmssssss#..",
	"...##############################..."
]

const SPIRIT := [
	"..........ttttttt..........",
	"........ttiwwwwwitt........",
	".......tiwwwwwwwwiit.......",
	".....ttiwiiwwwwwwiiitt.....",
	"....tiwwiciiwwwwiiciiit....",
	"...tiwiicaciwwwiicaaciit...",
	"..tiwiccttaciiictattaciit..",
	"..tiict.tcaaciicct..taciit.",
	"..tcct..ticiaciict...tacct.",
	"...at...tiwicaicct....taa..",
	"........tiwwiciict.........",
	"........atiwwiiict.........",
	".........tiwwiiicct........",
	".........atiwwiiiict.......",
	"..........atiiiiicct.......",
	"...........tciiiccct.......",
	"....a......tciiccct........",
	"....ta...atciiccct.........",
	"....tcattciicccta..........",
	".....tciiccccta............",
	"......ttccctta.............",
	"........aaa................"
]

const FLAME := [
	"....a....",
	"...ac....",
	"...aci...",
	"..acit...",
	"..acict.a",
	".aciwicat",
	"tciwwwict",
	"tciwwiict",
	".tciiict.",
	"..taaat.."
]

static func texture(rows: Array) -> ImageTexture:
	var image := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var pixel: String = rows[y][x]
			if pixel != ".":
				image.set_pixel(x, y, COLORS[pixel])
	return ImageTexture.create_from_image(image)

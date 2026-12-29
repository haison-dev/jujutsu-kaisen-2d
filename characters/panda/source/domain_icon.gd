extends SceneTree

# Three flame-shaped cores turning around the same paw.
func _initialize() -> void:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256">'
	svg += '<defs><radialGradient id="dusk"><stop stop-color="#994624"/><stop offset=".7" stop-color="#41203a"/><stop offset="1" stop-color="#0d1221"/></radialGradient></defs>'
	svg += '<rect width="256" height="256" fill="url(#dusk)"/><g stroke-linecap="round" stroke-linejoin="round">'
	svg += '<circle cx="128" cy="128" r="111" fill="none" stroke="#f68e47" stroke-width="3"/>'
	for i in 3:
		var color: String = ["#3edffa", "#ff6b39", "#ffcb3c"][i]
		svg += '<g transform="rotate(%d 128 128)">' % (i * 120)
		svg += '<path d="M23 146Q21 51 103 28L86 19Q171 2 176 50C178 84 131 100 104 81Q62 76 34 159L39 115Z" fill="%s" stroke="#211927" stroke-width="7"/>' % color
		svg += '<path d="M32 122Q57 10 151 29Q53 29 32 122Z" fill="#fff5bb"/>'
		svg += '<circle cx="132" cy="52" r="23" fill="#311d39" stroke="#fffbd8" stroke-width="4"/>'
		svg += '<path d="M132 34L146 52L132 70L118 52Z" fill="%s"/><path d="M132 34L132 52L118 52Z" fill="#fffce3"/>' % color
		svg += '<path d="M31 97L38 78L43 93L35 107Z" fill="#fff"/>'
		svg += '</g>'
	svg += '<circle cx="128" cy="128" r="49" fill="#21162c" stroke="#fca242" stroke-width="6"/>'
	svg += '<path d="M96 148Q92 138 112 127Q127 111 141 125Q168 142 158 153Q151 163 134 156L124 156Q102 165 96 148Z" fill="#fff3b4"/>'
	for at in [Vector3(98,120,-32), Vector3(116,106,-12), Vector3(140,106,12), Vector3(158,120,32)]:
		svg += '<ellipse rx="8" ry="11" transform="translate(%d %d) rotate(%d)" fill="#fff4c8"/>' % [at.x, at.y, at.z]
	var image := Image.new()
	if image.load_svg_from_string(svg + '</g></svg>', 3.0) != OK:
		quit(1)
		return
	image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	quit(image.save_png("res://characters/panda/domain_icon.png"))

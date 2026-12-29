extends SceneTree

# A single still layer for the station. Only the light moves in combat.
func _initialize() -> void:
	var svg := """<svg xmlns="http://www.w3.org/2000/svg" width="892" height="632">
	<defs>
		<linearGradient id="stone" x2="0" y2="1">
			<stop stop-color="#a5a8b0"/><stop offset=".5" stop-color="#b9b4af"/><stop offset="1" stop-color="#97929c"/>
		</linearGradient>
		<linearGradient id="air" x2="0" y2="1">
			<stop stop-color="#a7b1be"/><stop offset="1" stop-color="#d8c7b9"/>
		</linearGradient>
		<linearGradient id="wood" x2="0" y2="1">
			<stop stop-color="#8a8794"/><stop offset="1" stop-color="#716e80"/>
		</linearGradient>
	</defs>
	<path d="M0 0H892V632H0Z" fill="url(#air)"/>
	<path d="M0 117L167 58L235 75L267 67L380 83L439 43L469 50L505 33L559 61L592 70L623 58L775 101V145H0Z" fill="#9da5ac"/>
	<path d="M0 97L153 76L253 94L331 83L371 97L420 87L502 99L576 86L650 109L751 77L815 111V158H0Z" fill="#8e9a9e"/>
	<path d="M0 120H892V130H0Z" fill="#b8b4b1"/>
	<path d="M0 130H892V211H0Z" fill="url(#wood)"/>"""
	for i in 36:
		var x := i * 26
		svg += '<path transform="translate(%d 0)" d="M0 132H12L19 187H6Z" fill="#7e7881"/>' % x
	svg += """<path d="M0 141H892V147H0ZM0 165H892V175H0Z" fill="#676879"/>
	<path d="M0 141H892V143H0ZM0 165H892V168H0Z" fill="#b9babe"/>
	<path d="M0 181H892V632H0Z" fill="url(#stone)"/>
	<path d="M0 181H892V187H0Z" fill="#cecbc5"/>
	<path d="M0 191H892V206H0Z" fill="#d2b58e"/>
	<path d="M0 205H892V210H0Z" fill="#978e8c"/>"""
	for i in 50:
		svg += '<path transform="translate(%d 191)" d="M0 0H4V14H0ZM7 0H11V14H7Z" fill="#ddc49d"/>' % (i * 18)
	for row in 8:
		var y := 211 + row * 59
		svg += '<rect y="%d" width="892" height="2" fill="#88848d" opacity=".24"/>' % y
		for i in 9:
			svg += '<rect y="%d" x="%d" width="2" height="59" fill="#88848d" opacity=".24"/>' % [y, i * 118 - (row % 2) * 59]
	svg += """<path d="M160 211H304L812 632H673ZM634 211H716L890 451V576Z" fill="#fff2d5" opacity=".075"/>
	<path d="M296 75H306V245H296ZM427 75H437V245H427Z" fill="#696b7d"/>
	<path d="M288 242H314V248H288ZM417 242H444V248H417Z" fill="#83818b"/>
	<path d="M283 68H450V112H283Z" fill="#d7d3c6"/>
	<path d="M283 104H450V118H283Z" fill="#61847f"/>
	<path d="M423 107H437L442 111L437 115H423Z" fill="#b5beb6"/>
	<path d="M300 244L363 269H385L309 244ZM429 244L495 269H521L438 244Z" fill="#656475" opacity=".22"/>
	<path d="M506 249H638L685 275H543Z" fill="#656475" opacity=".26"/>
	<path d="M502 182H515V254H502ZM619 182H632V254H619Z" fill="#737381"/>
	<path d="M489 180H638V191H489ZM489 194H638V206H489ZM489 209H638V221H489Z" fill="#9a7976"/>
	<path d="M489 221H638L646 235H497Z" fill="#ac8c80"/>
	<path d="M497 235H646V241H497Z" fill="#83676a"/>
	<path d="M511 236H522V259H511ZM625 236H636V259H625Z" fill="#6d6978"/>
	<path d="M687 102H695V228H687Z" fill="#727282"/>
	<path d="M679 220H703V237H679Z" fill="#83818b"/>
	<path d="M646 102H695V111H646Z" fill="#686677"/>
	<path d="M647 108H673V115H647Z" fill="#efe0bd"/>
	</svg>"""
	var image := Image.new()
	if image.load_svg_from_string(svg, 2.0) != OK:
		quit(1)
		return
	image.resize(892, 632, Image.INTERPOLATE_LANCZOS)
	image.convert(Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var v := (Vector2(x, y) - Vector2(446, 316)) / Vector2(420, 297)
			var edge := v.length() + 0.012 * sin(v.x * 27 + v.y * 57) * sin(v.y * 23)
			var color := image.get_pixel(x, y)
			color.a = 0.97 * (1.0 - smoothstep(0.87, 1.035, edge))
			image.set_pixel(x, y, color)
	quit(image.save_png("res://characters/yuji/station.png"))

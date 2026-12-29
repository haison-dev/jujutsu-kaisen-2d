extends SceneTree

# The hanging straw effigy is the centre of the seal. Three silver nails hold its red binding.
const OUT := "res://characters/nobara/domain_icon.png"

func _initialize() -> void:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256">'
	svg += '<defs><radialGradient id="back"><stop stop-color="#e22c70"/><stop offset=".65" stop-color="#751047"/><stop offset="1" stop-color="#140f29"/></radialGradient></defs>'
	svg += '<rect width="256" height="256" fill="url(#back)"/><g stroke-linejoin="round" stroke-linecap="round">'
	svg += '<circle cx="128" cy="128" r="112" fill="none" stroke="#ff548f" stroke-width="3"/>'
	for i in 3:
		svg += '<g transform="rotate(%d 128 128)">' % (i * 120)
		svg += '<path d="M18 141Q0 60 89 24L71 49L94 40Q41 83 36 144L22 107Z" fill="#fb2868"/>'
		svg += '<path d="M22 110Q24 63 76 36Q43 64 22 110" fill="#ffdccc"/>'
		svg += '<path d="M38 85L54 55L51 78L73 70L42 108Z" fill="#4cfaff"/>'
		svg += '</g>'
	svg += '<g transform="rotate(-12 128 128)" stroke="#340f2a" stroke-width="8">'
	svg += '<path d="M106 89L94 45Q127 26 162 45L150 89L202 71L213 116L150 122L151 146L189 197L152 215L128 171L104 215L68 197L105 146L106 122L43 116L54 71Z" fill="#e59943"/>'
	svg += '<path d="M106 52L116 89L55 82M119 47L123 91M136 46L131 89M151 51L142 91L198 83M55 101L111 107L116 149L82 195M201 101L144 107L140 149L176 195M127 96V150L104 194M128 150L151 194" stroke="#ffdf88" stroke-width="6" fill="none"/>'
	svg += '<path d="M105 84H151M60 79L54 114M196 78L203 113M81 182L106 195M149 194L174 181" stroke-width="8" fill="none"/>'
	svg += '<path d="M101 126L152 139L151 155L103 143Z" fill="#f8254f"/><path d="M100 139L151 122L155 139L102 156Z" fill="#ff4256" stroke-width="5"/>'
	svg += '</g>'
	for angle in [55, 176, 300]:
		svg += '<g transform="rotate(%d 128 128)" stroke="#15152e" stroke-width="6">' % angle
		svg += '<path d="M119 34H137L134 97L128 116L122 97Z" fill="#6cbdec"/><path d="M108 25H148V42H108Z" fill="#c9edff"/>'
		svg += '<path d="M113 30H142M125 47L127 88" stroke="#fff" stroke-width="5"/>'
		svg += '</g>'
	svg += '<path d="M128 94L136 120L162 128L136 136L128 162L120 136L94 128L120 120Z" stroke="#ef104f" stroke-width="6" fill="#fff8d8"/>'
	var image := Image.new()
	if image.load_svg_from_string(svg + '</g></svg>', 3.0) != OK:
		quit(1)
		return
	image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	quit(image.save_png(OUT))

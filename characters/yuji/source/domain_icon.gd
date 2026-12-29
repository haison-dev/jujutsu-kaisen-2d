extends SceneTree

# Last train at dusk. Render at 3x before downsampling for the small round HUD.
func _initialize() -> void:
	var svg := """<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256">
	<defs>
		<radialGradient id="dusk" cy=".52" r=".57">
			<stop stop-color="#ffefb5"/><stop offset=".22" stop-color="#ff7355"/>
			<stop offset=".5" stop-color="#9f214e"/><stop offset=".8" stop-color="#351638"/><stop offset="1" stop-color="#0b1226"/>
		</radialGradient>
		<linearGradient id="silver" x2="0" y2="1">
			<stop stop-color="#edfdfd"/><stop offset=".6" stop-color="#62e9ff"/><stop offset="1" stop-color="#0780ed"/>
		</linearGradient>
	</defs>
	<rect width="256" height="256" fill="url(#dusk)"/>
	<path d="M0 159L88 147H165L256 158V256H0Z" fill="#11122c"/>
	<path d="M0 210L128 144L256 210L128 168Z" fill="#d92e3e"/>"""
	for sign_x: int in [-1, 1]:
		svg += '<g transform="translate(128 0) scale(%d 1)">' % sign_x
		svg += """<path d="M145 6L54 104L87 96L50 133L26 133L75 79L35 98Z" fill="#231436"/>
		<path d="M126 38L70 93L107 82L35 136L120 94L90 100Z" fill="#ff3343"/>
		<path d="M93 83L67 102L81 98L42 128L97 94L78 98Z" fill="#fff5a1"/>
		<path d="M138 133L24 148L140 113Z" fill="#ffbb68"/>
		<path d="M8 143L99 236L57 234L3 146Z" fill="url(#silver)"/>
		<path d="M5 145L64 242L43 244Z" fill="#412973"/>
		<path d="M-2 144L136 169L100 174Z" fill="#fff3a6"/>
		<path d="M14 82L73 20L64 43L97 28L46 57L52 45Z" fill="#fc5552"/>
		<path d="M62 94L70 84L70 96L61 108Z" fill="#8ffffb"/>
		<path d="M71 131L89 116L86 129Z" fill="#fff3a6"/></g>"""
	svg += """<path d="M117 212H139L157 236H99ZM121 177H135L144 193H112ZM124 158H132L136 166H120Z" fill="#5ce2f7"/>
	<circle cx="128" cy="89" r="61" fill="#150f27"/>
	<circle cx="128" cy="89" r="55" fill="url(#silver)"/>
	<circle cx="128" cy="89" r="48" fill="#1b1737"/>
	<circle cx="128" cy="89" r="41" fill="#332747"/>"""
	for i in 12:
		svg += '<path transform="rotate(%d 128 89)" d="M125 45H131V%dH125Z" fill="#ffedb4"/>' % [i * 30, 56 if i % 3 == 0 else 50]
	svg += """<path d="M128 58V89L149 77" stroke="#fff1bd" stroke-linecap="round" stroke-linejoin="round" stroke-width="10" fill="none"/>
	<circle cx="128" cy="89" r="7" fill="#ff8b5f"/>
	<path d="M69 173L126 150L108 138L175 124L157 137L190 138L123 166L137 152Z" fill="#ff324a"/>
	<path d="M92 164L132 150L121 141L163 131L146 143L162 141Z" fill="white"/>
	<path d="M168 34L170 59L194 66L170 68L164 91L162 69L140 62L163 59Z" fill="white"/>
	</svg>"""
	var image := Image.new()
	if image.load_svg_from_string(svg, 3.0) != OK:
		quit(1)
		return
	image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	quit(image.save_png("res://characters/yuji/domain_icon.png"))

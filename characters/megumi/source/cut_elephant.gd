extends "res://tools/figure/cutter.gd"

# One drawing with its covered joints painted through. Export each layer on its original canvas.
const EDGE := "#17132c"
const DEEP := "#392c59"
const SKIN := "#957dae"
const LIGHT := "#cfb4ce"
const GILT := "#ffcf79"
const JADE := "#51ffe0"

func path(d: String, color: String, width := 0.0, edge := EDGE) -> String:
	return '<path d="%s" fill="%s" stroke="%s" stroke-width="%s"/>' % [d, color, edge if width else "none", width]

func stroke(d: String, width: float, color := EDGE) -> String:
	return path(d, "none", width, color)

func _init() -> void:
	var dir := folder.path_join("art/elephant")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var pieces := {"hind_far": leg(210, true, true), "fore_far": leg(412, false, true), "body": back(),
		"hind": leg(133, true, false), "fore": leg(322, false, false), "head": face(), "ear": ear(),
		"trunk": trunk(), "ivory": ivory()}
	var full := ""
	for piece: String in pieces:
		var art: String = pieces[piece]
		save_svg(dir.path_join(piece + ".png"), art)
		full += art
	save_svg(folder.path_join("elephant.png"), full)
	quit()

func save_svg(file: String, art: String) -> void:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="680" height="480" viewBox="0 0 680 480">'
	svg += '<g stroke-linecap="round" stroke-linejoin="round">' + art + '</g></svg>'
	var image := Image.new()
	assert(image.load_svg_from_string(svg, 2.0) == OK)
	assert(image.save_png(file) == OK)

func leg(x: int, rear: bool, far: bool) -> String:
	var base := "#635282" if far else SKIN
	var light := "#9382ad" if far else LIGHT
	var art := '<g transform="translate(%d 0)">' % x
	if rear:
		art += path("M-54 198Q-69 230 -57 268L-55 303L-64 352L-60 414Q-76 427 -65 445Q-32 455 23 448Q33 433 10 415L14 366L43 313Q72 266 53 223Q34 185 0 182",base,6)
		art += path("M-58 256L-39 290L-51 286Q-32 310 -42 336L-29 328L-40 368L-36 417L-56 432L-56 383L-61 356L-51 303Z",DEEP)
		art += path("M43 265L18 301L30 295Q9 328 -7 334L11 321L6 338Q39 317 47 284Z",light)
		art += stroke("M-46 367L-20 373L0 367M-10 349L3 345M-41 383L-26 385",3,DEEP)
	else:
		art += path("M-36 227Q-49 266 -51 293L-40 330L-35 409Q-52 433 -41 447Q-1 457 48 446Q60 431 36 411L42 350L50 295Q54 250 30 224Q4 210 -36 227Z",base,6)
		art += path("M-42 279L-23 309L-32 290L-5 322L-14 318L-7 346L-18 375L-11 395L-29 417L-33 348L-46 302Z",DEEP)
		art += path("M41 295L27 324L40 320L25 349L32 346L18 395L35 391Z",light)
		art += stroke("M-23 346L-7 350L23 344M-8 362L11 360M25 334L35 331",3,DEEP)
	var cuff := -27 if rear else 0
	art += '<g transform="translate(%d 0)">' % cuff
	art += path("M-37 395Q-1 405 40 393L39 410Q0 422 -37 411Z",GILT,4)
	art += path("M-18 404L9 404L30 400L11 411Z",DEEP)
	art += path("M4 410L14 396L29 403L19 417Z",JADE,3)
	art += path("M-20 448Q-21 427 -9 429Q-2 429 1 448Q2 425 13 427L22 447Q23 424 34 428L43 445Q23 453 -20 448Z","#f3e2d7",3,DEEP)
	art += '</g></g>'
	return art

func back() -> String:
	var art := stroke("M124 153C30 168 85 294 31 335",15,EDGE)
	art += stroke("M124 153C30 168 85 294 31 335",7,SKIN)
	art += path("M35 326Q10 342 27 365L29 352L37 361L39 329",DEEP,4)
	art += path("M71 243Q58 162 132 122Q179 88 277 106L366 118Q450 130 447 254Q441 325 326 329L211 331Q84 330 71 243Z",SKIN,7)
	art += path("M74 232Q82 259 131 280L164 249Q199 287 249 269L329 242L417 214L412 284Q349 343 202 326Q93 324 74 232Z",DEEP)
	art += path("M83 190Q129 85 299 116L199 128Q119 151 83 190Z",LIGHT)
	art += path("M134 126Q184 80 324 110L308 216L242 279L168 240L155 165Z","#152440",6)
	art += path("M146 126Q208 97 310 119L300 205L239 263L177 232L160 162Z","#166975",5,GILT)
	art += path("M169 135Q239 106 302 130L284 175L242 140L213 195L192 184Z","#1fa197")
	art += path("M238 137L281 195L238 245L190 197Z",DEEP,5,GILT)
	art += path("M236 155Q243 179 260 193Q268 218 237 226Q194 212 226 182L226 194Z",JADE,3)
	art += path("M238 183L250 209L232 217Z","white")
	return art

func face() -> String:
	var art := path("M438 210Q505 277 596 222Q554 285 454 271Z","#ceb3b7",5)
	art += path("M319 152Q320 78 393 61Q403 45 442 58Q478 57 492 81Q534 93 527 167L548 202L540 234L502 254Q455 280 408 268L392 254L353 250Q300 229 319 152",SKIN,7)
	art += path("M327 113L372 117Q355 179 402 203L428 187L423 201Q454 229 490 197L510 222L468 243L494 242L479 259L419 266L376 239L336 203Z",DEEP)
	art += path("M395 68L422 61L447 67L471 63Q508 79 514 140L491 112L478 125L456 110L461 93L437 84L404 89Z",LIGHT)
	art += path("M412 155Q442 164 467 154L460 174L426 172L423 164Z",EDGE,2)
	art += path("M428 161L459 158Q456 176 436 168Z",JADE)
	art += path("M449 161L453 161L454 171L446 169Z",EDGE)
	art += stroke("M421 153L455 151L481 142M418 176L430 181L451 177M478 164L485 160",3,DEEP)
	art += path("M353 90Q425 123 488 86L513 107L491 146L474 114Q423 130 356 105Z",GILT,5)
	art += path("M483 106L495 90L505 107L493 131Z",JADE,3)
	art += stroke("M495 161L508 162M504 171L520 171M403 190L415 195",3,DEEP)
	return art

func ear() -> String:
	var art := path("M387 127Q358 63 268 74Q200 84 233 145Q228 161 257 196L268 191L264 204L312 255Q347 290 365 239L380 219L371 177",SKIN,7)
	art += path("M371 135Q332 75 250 103Q242 126 260 160L294 183L280 182Q316 199 341 243L364 199L337 138Z","#744e82")
	art += path("M251 110L287 149L326 139L318 166L341 197L336 180L357 202L344 234L300 185L280 165L259 159Z","#cd839c")
	art += path("M365 114Q301 63 239 92Q298 73 328 108L314 94Z",LIGHT)
	art += stroke("M355 132L325 125L303 136M304 220L327 235M367 161L355 185",3,DEEP)
	art += path("M335 248L347 234L358 246L347 268Z",GILT,4)
	return art

func trunk() -> String:
	var art := path("M477 188Q512 173 538 191Q560 207 557 263Q560 356 599 314Q613 298 607 277Q624 252 650 275C669 384 563 424 510 346Q482 302 490 250L474 224",SKIN,7)
	art += path("M493 232Q498 353 563 350Q625 360 630 290L617 339Q569 406 513 345Q489 305 493 232Z",DEEP)
	art += path("M511 188Q555 196 551 254Q544 268 534 263L540 259L530 223L541 230Z",LIGHT)
	art += path("M608 277Q618 251 648 274Q640 298 608 277Z",DEEP,4)
	art += stroke("M617 276L630 273L639 278",6,JADE)
	art += stroke("M507 208L527 206M502 222L522 217M523 236L542 234M497 255L519 252M522 272L551 270M505 288L523 282M511 306L530 299M534 334L549 321M563 349L561 362M598 343L601 359M624 321L643 335M634 311L650 306",3,DEEP)
	return art

func ivory() -> String:
	var art := path("M404 229Q416 196 446 211C478 277 555 314 628 224C591 347 454 323 404 229Z","#fff6d8",6)
	art += path("M419 234Q533 333 609 259Q533 350 419 234Z","#cf9e97")
	art += path("M400 232Q410 197 442 200L455 225L421 254Z",GILT,4)
	art += stroke("M417 239L439 218",5,DEEP)
	return art

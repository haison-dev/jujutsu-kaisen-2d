extends RefCounted

const INK := "#161225"
const NIGHT := "#292845"
const NAVY := "#4a5175"
const GOLD := "#f7bc54"
const PEARL := "#fff0be"
const STEEL := "#879bb4"
const MINT := "#7efff1"
const RED := "#e3384a"

func path(d: String, fill: String, width := 0.0, edge := INK) -> String:
	return '<path d="%s" fill="%s" stroke="%s" stroke-width="%s"/>' % [d, fill, edge if width else "none", width]

func line(d: String, color: String, width: float) -> String:
	return path(d, "none", width, color)

func oval(x: float, y: float, rx: float, ry: float, fill: String, width := 0.0, edge := INK) -> String:
	return '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="%s" stroke="%s" stroke-width="%s"/>' % [x,y,rx,ry,fill,edge,width]

func place(art: String, x: float, y: float, angle := 0.0, sx := 1.0, sy := 1.0) -> String:
	return '<g transform="translate(%s %s) rotate(%s) scale(%s %s)">%s</g>' % [x,y,angle,sx,sy,art]

func gem(at: Vector2, scale := 1.0, color := MINT) -> String:
	var art := path("M-12 0L0 -16L12 0L0 16Z",GOLD,2.4)
	art += path("M-7 0L0 -11L7 0L0 11Z",color,1.5)
	art += path("M-6 0L0 -9L0 1Z","#ffffff")
	return place(art,at.x,at.y,0,scale,scale)

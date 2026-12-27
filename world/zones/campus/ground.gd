extends RefCounted

const HOUSE_SCALE := 0.62

static func draw(layer: CanvasItem, tex: Texture2D, rect: Rect2) -> void:
	var size := tex.get_size()
	var deck := 326.0
	var top := rect.size.y*deck/size.y*HOUSE_SCALE
	var width := rect.size.x*HOUSE_SCALE
	var margin := (rect.size.x-width)*0.5
	var column := 55.0
	var inset := column*width/size.x
	var wing := margin/width*size.x
	var origin := rect.position
	# Continue the side bays to the edges at the same scale as the central hall.
	layer.draw_texture_rect_region(tex,Rect2(origin,Vector2(-margin-inset,top)),Rect2(column,0,wing,deck))
	layer.draw_texture_rect_region(tex,Rect2(origin+Vector2(margin+inset,0),Vector2(width-inset,top)),Rect2(column,0,size.x-column,deck))
	layer.draw_texture_rect_region(tex,Rect2(origin+Vector2(margin+width,0),Vector2(-margin,top)),Rect2(size.x-wing,0,wing,deck))
	var bank := 700.0
	var shore := rect.size.y*bank/size.y
	layer.draw_texture_rect_region(tex,Rect2(origin+Vector2(0,top),Vector2(rect.size.x,shore-top)),Rect2(0,deck,size.x,bank-deck))
	layer.draw_texture_rect_region(tex,Rect2(origin+Vector2(0,shore),Vector2(rect.size.x,rect.size.y-shore)),Rect2(0,bank,size.x,size.y-bank))

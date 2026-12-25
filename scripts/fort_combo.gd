class_name FortCombo
extends Control
## Fort 57: blows in a row, at the left edge under the siege panel. It counts raiders struck, names
## the move that struck them, and is gone a moment after the fighting stops.
const HOLD:=2.5
const FADE:=.45
const FROM:=2 # one blow is not a combo
const STEPS:=[[50,Color("#ff6a4d")],[25,Color("#ff9d42")],[10,Color("#ffce83")],[0,Color("#f5eddb")]]
const NAMES:={"sweep":"SWEEP","launch":"LAUNCH","smash":"SMASH"}
const PLACE:=Rect2(24,262,250,104)
var world:FortWorld
var count:=0
var best:=0
var left:=0.
var punch:=0.
var title:=""
var title_left:=0.
var step:=0

## The counter lives in the HUD and is made the first time anyone needs it.
static func of(w:FortWorld)->FortCombo:
	var made:Variant=w.get_meta("combo") if w.has_meta("combo") else null
	if is_instance_valid(made):return made
	if not is_instance_valid(w.hud):return null
	var combo:=FortCombo.new();combo.name="Combo";combo.world=w
	combo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	combo.position=PLACE.position;combo.size=PLACE.size;combo.pivot_offset=Vector2(0,PLACE.size.y*.5)
	combo.hide();w.set_meta("combo",combo)
	w.hud.add_child(combo);w.hud.move_child(combo,0) # behind every panel and menu
	return combo

static func color_for(hits:int)->Color:
	for row in STEPS:
		if hits>=int(row[0]):return row[1]
	return STEPS[-1][1]

static func landed(w:FortWorld,p:FortPlayer,move:String,struck:Array,charge:float)->void:
	if struck.is_empty():return
	var combo:=of(w)
	if combo:combo.add(struck.size(),name_of(p,move,charge))

static func name_of(p:FortPlayer,move:String,charge:float)->String:
	if move=="signature":return FortMoves.SIGNATURES[p.role_id]
	if move=="smash" and charge>=.99:return "FULL SMASH"
	return NAMES.get(move,"")

func add(hits:int,move_name:String)->void:
	if left<=0.:count=0
	var before:=color_for(count)
	count+=hits;best=maxi(best,count);left=HOLD;punch=1.
	if color_for(count)!=before and count>FROM:punch=1.7
	if move_name!="":title=move_name;title_left=1.5
	queue_redraw()

## Only the first call does anything; the counter runs itself after that.
static func attend(w:FortWorld)->void:
	if not w.has_meta("combo"):of(w)

func wanted()->bool:
	var p:=world.local_player()
	return left>-FADE and count>=FROM and p!=null and p.health>0 and not world.menu_open and not world.local_build_mode and not world.ended

func _process(delta:float)->void:
	if left<=-FADE:
		if visible:hide()
		if count>0:count=0;title="";title_left=0.
		return
	left-=delta;title_left-=delta;punch=move_toward(punch,0.,delta*5.5)
	visible=wanted()
	if not visible:return
	modulate.a=clampf(1.+left/FADE,0.,1.)
	var lively:=FortGraphics.shake
	var swell:=punch*punch*(.10 if lively else .04)
	scale=Vector2.ONE*(1.+swell)
	position=PLACE.position+(Vector2(sin(world.clock*83.),cos(world.clock*67.))*punch*1.8 if lively else Vector2.ZERO)
	queue_redraw()

func _draw()->void:
	var font:=FortInterface.face();var plain:=ThemeDB.fallback_font
	var tone:=color_for(count)
	var dark:=Color(.03,.06,.09,.88)
	var points:=mini(54,40+count/3)
	var digits:=str(count)
	var wide:=font.get_string_size(digits,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
	draw_string_outline(font,Vector2(0,52),digits,HORIZONTAL_ALIGNMENT_LEFT,-1,points,10,dark)
	draw_string(font,Vector2(0,52),digits,HORIZONTAL_ALIGNMENT_LEFT,-1,points,tone.lerp(Color.WHITE,clampf(punch,0.,1.)*.55))
	draw_string_outline(plain,Vector2(wide+9,51),"HITS",HORIZONTAL_ALIGNMENT_LEFT,-1,14,6,dark)
	draw_string(plain,Vector2(wide+9,51),"HITS",HORIZONTAL_ALIGNMENT_LEFT,-1,14,FortInterface.MUTED)
	# A brass thread that runs out with the time left to land the next blow.
	var span:=118.
	draw_rect(Rect2(0,61,span+2,5),dark)
	draw_rect(Rect2(1,62,span*clampf(left/HOLD,0.,1.),3),tone)
	FortInterface.diamond(self,Vector2(span+7,63.5),4.,tone)
	if title!="" and title_left>0.:
		var ink:=FortInterface.GOLD;ink.a=clampf(title_left/.35,0.,1.)
		var shade:=dark;shade.a*=ink.a
		draw_string_outline(font,Vector2(0,88),title,HORIZONTAL_ALIGNMENT_LEFT,-1,19,8,shade)
		draw_string(font,Vector2(0,88),title,HORIZONTAL_ALIGNMENT_LEFT,-1,19,ink)

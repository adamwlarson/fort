extends RefCounted
## Hearth & Home. Each expedition has one shared pantry and three family pens.
## Only the host consumes supplies or grants items. Crops ripen on the world
## clock, with no per-plot timers or background income while a save is closed.

const Art:=preload("res://scripts/fort_homestead_art.gd")
const CROPS:=[
	{"name":"Carrots","key":"carrots","time":42.0},
	{"name":"Barley","key":"barley","time":55.0},
	{"name":"Berries","key":"berries","time":65.0},
]
const FISH:=[
	{"name":"Reed perch","max":32,"bait":"carrots","lure":"Carrot"},
	{"name":"Copper trout","max":53,"bait":"barley","lure":"Barley"},
	{"name":"Star char","max":76,"bait":"berries","lure":"Berry"},
	{"name":"Moon pike","max":112,"bait":"ale","lure":"Golden ale"}
]
const RECIPES:=[
	{"name":"Hearth pie","key":"pie","cost":{"carrots":2,"barley":1},"serves":3,"buff":"hearty","effect":"+2 HP per second","heal":35.0},
	{"name":"Lake chowder","key":"chowder","cost":{"fish":1,"carrots":1},"serves":3,"buff":"thick","effect":"25% less damage","heal":55.0},
	{"name":"Smoked fish","key":"smoked","cost":{"fish":2},"serves":2,"buff":"bountiful","effect":"Faster, richer gathering","heal":40.0},
	{"name":"Golden ale","key":"ale","cost":{"barley":2},"serves":4,"buff":"fleet","effect":"+15% movement speed","heal":10.0},
	{"name":"Bramble fizz","key":"fizz","cost":{"berries":2},"serves":4,"buff":"glowing","effect":"Glow and +4 HP per second","heal":15.0},
	{"name":"Root cordial","key":"cordial","cost":{"carrots":2,"berries":1},"serves":4,"buff":"bountiful","effect":"Faster, richer gathering","heal":10.0}
]
const FIRST_BREW:=3
const BREW_TIME:=28.0
const BITE_WINDOW:=2.65
const NURSERY_TIME:=90.0
const PET_COST:=[{"carrots":2},{"barley":2},{"berries":2}]
const LITTER_COST:={"carrots":1,"barley":1,"berries":1}
const PET_NAMES:=[["Bram","Toffee","Pebble"],["Twig","Copper","Pip"],["Lumen","Wisp","Halo"]]
const STOCK:=["carrots","barley","berries","fish","pie","chowder","smoked","ale","fizz","cordial"]
const LEAF:=Color("#bfe87a")
const AMBER:=Color("#f5b45f")
const LAKE:=Color("#75eace")
var w:FortWorld
var art:Art
var pantry:Dictionary={}
var crops:Dictionary={}
var brews:Dictionary={}
var families:Dictionary={}
var records:Dictionary={}
var casts:Dictionary={}
var landing:Dictionary={}
var cheers:=0
var offset:=0.0
var lake_hint:=Vector3.INF
var hint_origin:=Vector3.INF
var hint_revision:=-1

func _init(world:FortWorld)->void:
	w=world
	art=Art.new(w)

func now()->float:return w.clock+offset

func save()->Dictionary:
	return {"pantry":pantry,"crops":crops,"brews":brews,"families":families,"records":records}.duplicate(true)

func state()->Dictionary:
	var packet:=save()
	packet["casts"]=casts.duplicate(true)
	packet["clock"]=w.clock
	if not landing.is_empty():packet["landing"]=landing.duplicate()
	if cheers>0:packet["cheers"]=cheers
	return packet

static func _time(value:Variant)->bool:
	return (value is float or value is int) and is_finite(value) and value>=0

static func valid(data:Variant,items:Variant=null)->bool:
	if not data is Dictionary:return false
	if data.is_empty():return true
	for k in ["pantry","crops","brews","families","records"]:
		if not data.get(k) is Dictionary:return false
	for k in data.pantry:
		if k not in STOCK or not data.pantry[k] is int or data.pantry[k]<0:return false
	if data.crops.size()+data.brews.size()>2048:return false
	for list in [data.crops,data.brews]:
		for fid in list:
			var entry:Variant=list[fid]
			if not fid is int or fid<=0 or not entry is Dictionary or not _time(entry.get("done")) or not entry.get("kind") is int:return false
			var station:String=items.get(fid,{}).get("kind","") if items is Dictionary else ""
			if data.crops.has(fid):
				if data.brews.has(fid) or entry.kind<0 or entry.kind>=CROPS.size() or not entry.get("watered") is bool:return false
				if items!=null and station!="Planter":return false
			elif entry.kind<FIRST_BREW or entry.kind>=RECIPES.size() or (items!=null and station not in ["Bar","Keg"]):return false
	var seen:Dictionary={}
	for species in data.families:
		var family:Variant=data.families[species]
		if not species is int or species<0 or species>=FortPets.SPECS.size() or not family is Dictionary:return false
		if not family.get("fid") is int or family.fid<0 or not family.get("count") is int or family.count<0 or family.count>3:return false
		if not _time(family.get("done")) or not family.get("bond") is int or family.bond<0 or family.bond>255:return false
		if family.fid>0:
			if seen.has(family.fid) or (items!=null and items.get(family.fid,{}).get("kind")!="Stable"):return false
			seen[family.fid]=true
	for species in data.records:
		var best:Variant=data.records[species]
		if not species is int or species<0 or species>=FISH.size() or not best is Dictionary:return false
		if not best.get("count") is int or best.count<1 or not best.get("cm") is int or best.cm<1 or best.cm>FISH[species].max:return false
		if not best.get("slot") is int or best.slot<0 or best.slot>=GameData.MAX_PLAYERS:return false
	return true

func receive(data:Dictionary,restoring:=false)->void:
	pantry=data.get("pantry",{}).duplicate(true)
	crops=data.get("crops",{}).duplicate(true)
	brews=data.get("brews",{}).duplicate(true)
	families=data.get("families",{}).duplicate(true)
	records=data.get("records",{}).duplicate(true)
	# A character's live cast uses a network peer ID. Don't restore it into a new party.
	casts={} if restoring else data.get("casts",{}).duplicate(true)
	offset=0.0 if restoring else float(data.get("clock",w.clock))-w.clock
	if not restoring and data.has("landing"):
		art.catch_fish(data.landing.id,data.landing.kind,data.landing.cm)
	if not restoring and data.has("cheers"):art.toast(data.cheers)
	art.dirty=true

func can_remove(fid:int)->bool:return not crops.has(fid) and not brews.has(fid)

func removed(fid:int)->void:
	# Losing a supporting building puts the herd back in reserve. Stalls don't
	# manufacture duplicate animals and no player has to be online to save one.
	for family in families.values():
		if family.fid==fid:family.fid=0
	if crops.has(fid):
		var row:Dictionary=crops[fid]
		if row.done<=now():_give(CROPS[row.kind].key,4 if row.watered else 3)
		crops.erase(fid)
	if brews.has(fid):
		var recipe:Dictionary=RECIPES[brews[fid].kind]
		if brews[fid].done<=now():_give(recipe.key,recipe.serves)
		else:
			for k in recipe.cost:_give(k,recipe.cost[k])
		brews.erase(fid)
	art.dirty=true

func _give(key:String,n:int)->void:pantry[key]=int(pantry.get(key,0))+n

func _afford(cost:Dictionary)->bool:
	for k in cost:
		if int(pantry.get(k,0))<cost[k]:return false
	return true

func _take(cost:Dictionary)->void:
	for k in cost:_give(k,-cost[k])

func _feedback(id:int,at:Vector3,tint:Color,word:String,cue:String,xp:=0)->void:
	w.broadcast("recv_fx",[at,tint,word,cue])
	if xp>0:FortStats.award(w,id,xp)

func _changed()->void:
	art.dirty=true
	w.home.changed()

func action(id:int,fid:int,cmd:String,arg:int)->void:
	if not w.multiplayer.is_server() or not w.players.has(id) or w.ended:return
	var p:FortPlayer=w.players[id]
	if p.health<=0.0 or p.mounted_ballista>=0 or not w._allow(id,"homestead",.23):return
	if fid==0:
		if cmd=="cast":_cast(id,p,arg)
		elif cmd=="reel":_reel(id,p)
		return
	var item:Dictionary=w.home.items.get(fid,{})
	if item.is_empty() or p.position.distance_to(item.pos)>3.6:return
	var at:Vector3=item.pos+Vector3.UP*1.25
	match item.kind:
		"Planter":_garden(id,fid,at,cmd,arg)
		"Keg","Bar","Table","Fireplace":_kitchen(id,fid,at,item.kind,cmd,arg)
		"Stable":_stable(id,fid,at,cmd,arg)

func _garden(id:int,fid:int,at:Vector3,cmd:String,arg:int)->void:
	if arg<0 or arg>=CROPS.size():return
	var row:Dictionary=crops.get(fid,{})
	var crop:Dictionary=CROPS[arg]
	if cmd=="sow" and row.is_empty():
		crops[fid]={"kind":arg,"done":now()+float(crop.time),"watered":false}
		_feedback(id,at,LEAF,"SOWN","step_grass")
	elif row.get("kind")!=arg:return
	elif cmd=="water" and not row.watered and row.done>now():
		row.watered=true
		row.done=now()+(row.done-now())*.7
		_feedback(id,at,LAKE,"WATERED","splash_step")
	elif cmd=="harvest" and row.done<=now():
		var amount:=4 if row.watered else 3
		_give(crop.key,amount)
		crops.erase(fid)
		_feedback(id,at,LEAF,"+%d %s"%[amount,crop.name.to_upper()],"deposit",8)
	else:return
	_changed()

func _kitchen(id:int,fid:int,at:Vector3,station:String,cmd:String,arg:int)->void:
	if arg<0 or arg>=RECIPES.size():return
	var drink:=arg>=FIRST_BREW
	if drink!=(station in ["Keg","Bar"]):return
	var recipe:Dictionary=RECIPES[arg]
	var p:FortPlayer=w.players[id]
	if cmd=="brew" and drink and not brews.has(fid) and _afford(recipe.cost):
		_take(recipe.cost)
		brews[fid]={"kind":arg,"done":now()+BREW_TIME}
		_feedback(id,at,AMBER,"BREWING","splash_step")
	elif cmd=="collect" and drink and brews.has(fid) and brews[fid].kind==arg and brews[fid].done<=now():
		brews.erase(fid)
		_give(recipe.key,recipe.serves)
		_feedback(id,at,AMBER,"+%d %s"%[recipe.serves,recipe.name.to_upper()],"deposit",10)
	elif cmd=="cook" and station=="Fireplace" and _afford(recipe.cost):
		_take(recipe.cost)
		_give(recipe.key,recipe.serves)
		_feedback(id,at,AMBER,"+%d %s"%[recipe.serves,recipe.name.to_upper()],"cook",8)
	elif cmd==("serve" if drink else "eat") and int(pantry.get(recipe.key,0))>0 and w._allow(id,"eat",1.2):
		_give(recipe.key,-1)
		w._set_health(id,minf(p.max_health,p.health+float(recipe.heal)))
		p.buffs[recipe.buff]=maxf(150.0,float(p.buffs.get(recipe.buff,0.0)))
		_feedback(id,p.position+Vector3.UP*1.2,AMBER,recipe.name.to_upper(),"eat")
		if drink:
			w.home.social.action(id,0,"toast",0)
			if station=="Bar":
				cheers=fid
				art.toast(fid)
		w.personal(id,"%s    ·    %s for 150 seconds"%[recipe.name,recipe.effect])
	else:return
	_changed()
	cheers=0

func _selected(fid:int)->int:
	for kind in families:
		if families[kind].fid==fid:return int(kind)
	return -1

func _stable(id:int,fid:int,at:Vector3,cmd:String,arg:int)->void:
	if arg<0 or arg>=FortPets.SPECS.size():return
	var spec:Dictionary=FortPets.SPECS[arg]
	if w.hearth_level<int(spec.tier):return
	var here:=_selected(fid)
	if cmd=="select_pet" and here!=arg:
		if not families.has(arg):families[arg]={"fid":0,"count":0,"done":0.0,"bond":0}
		if here>=0:families[here].fid=families[arg].fid
		families[arg].fid=fid
		_changed()
		return
	if here!=arg:return
	var family:Dictionary=families[arg]
	if cmd=="adopt" and family.count<2 and _afford(PET_COST[arg]):
		_take(PET_COST[arg])
		family.count+=1
		_feedback(id,at,LEAF,"WELCOME, "+PET_NAMES[arg][family.count-1].to_upper(),"chest")
	elif cmd=="breed" and family.count==2 and _afford(LITTER_COST):
		_take(LITTER_COST)
		family.count=3
		family.done=now()+NURSERY_TIME
		family.bond=0
		_feedback(id,at,LEAF,"A NEW ARRIVAL","ability",20)
	elif cmd=="pet" and family.count==3 and family.done>now():
		var bit:=1<<int(w.players[id].class_id)
		if family.bond&bit:return
		family.bond|=bit
		family.done=maxf(now(),family.done-10.0)
		_feedback(id,at,LEAF,"A HAPPY LITTLE ONE","heal",4)
	elif cmd=="train" and family.count==3 and family.done<=now() and w.pets.pets.size()<3:
		# Keep the breeding pair. The newly grown animal joins the same three
		# workers and follows the same save, recall and assignment rules.
		family.count=2
		family.done=0.0
		family.bond=0
		w.pets._create(w.pets.next_id,arg,w.players[id].position+Vector3.UP*.2)
		w.pets.next_id+=1
		w.pets.revision+=1
		_feedback(id,at,AMBER,"GATHERER TRAINED","chest",12)
		w.personal(id,"Your %s gathers wood. Change its assignment at the workshop."%spec.name)
	else:return
	_changed()

func fishing(id:int)->bool:return casts.has(id)

func _water(p:FortPlayer)->Vector3:
	if p.position.y>FortGround.WATER+4.5:return Vector3.INF
	var ward:=w.frontier_radius()
	var face:=p.visual_root.rotation.y
	for distance in [5.8,8.5,3.2]:
		for i in 16:
			var angle:=face+ceilf(float(i)*.5)*TAU/16.0*(1.0 if i%2==0 else -1.0)
			var spot:=p.position+Vector3(sin(angle),0,cos(angle))*float(distance)
			if Vector2(spot.x,spot.z).length()<=ward and FortGround.wet(spot.x,spot.z):
				spot.y=FortGround.WATER
				return spot
	return Vector3.INF

func _cast(id:int,p:FortPlayer,arg:int)->void:
	if casts.has(id) or p.travel_mode!=0 or arg<0 or arg>FISH.size():return
	var spot:=_water(p)
	if not spot.is_finite():
		w.personal(id,"Walk to the edge of a lake to cast.")
		return
	if arg>0:
		var bait:String=FISH[arg-1].bait
		if int(pantry.get(bait,0))<1:return
		_give(bait,-1)
	w.home.social.action(id,0,"stop",0)
	casts[id]={"start":p.position,"spot":spot,"bite":now()+randf_range(2.6,6.8),"signal":false,"target":arg-1}
	_feedback(id,spot,LAKE,"","splash_step")
	_changed()

func _kept_line(id:int,c:Dictionary)->bool:
	if not w.players.has(id):return false
	var p:FortPlayer=w.players[id]
	return p.health>0.0 and p.travel_mode==0 and p.mounted_ballista<0 and p.position.distance_to(c.start)<1.65 and FortGround.wet(c.spot.x,c.spot.z)

func _reel(id:int,p:FortPlayer)->void:
	if not casts.has(id):return
	var c:Dictionary=casts[id]
	casts.erase(id)
	var delay:=now()-float(c.bite)
	if not _kept_line(id,c) or delay<0.0 or delay>BITE_WINDOW:
		w.personal(id,"Too soon! Wait for the splash." if delay<0.0 else "The fish got away.")
		_changed()
		return
	var quick:=delay<=.9
	var roll:=randf()+(.12 if quick else 0.0)+(.06 if w.is_night else 0.0)
	var kind:=3 if roll>=.99 else (2 if roll>=.8 else (1 if roll>=.48 else 0))
	if c.target>=0 and (quick or randf()<.7):kind=c.target
	var fish:Dictionary=FISH[kind]
	var cm:=randi_range(roundi(fish.max*.45),fish.max)
	var entry:Dictionary=records.get(kind,{"count":0,"cm":0,"slot":p.class_id})
	var best:bool=cm>entry.cm
	if best:
		entry.cm=cm
		entry.slot=p.class_id
	entry.count+=1
	records[kind]=entry
	_give("fish",2 if kind>=2 else 1)
	_feedback(id,c.spot+Vector3.UP*.4,AMBER if best else LAKE,"%s   %d cm"%[fish.name.to_upper(),cm],"splash_big",5+kind*3)
	var msg:="%s   ·   %d cm%s"%[fish.name,cm,"   ·   Crew record!" if best else ""]
	if best and kind>=2:w.broadcast("recv_notice",[p.display_name+" caught a "+msg])
	else:w.personal(id,msg)
	landing={"id":id,"kind":kind,"cm":cm}
	art.catch_fish(id,kind,cm)
	_changed()
	landing.clear()

func tick(_delta:float)->void:
	if casts.is_empty():return
	var changed:=false
	for id in casts.keys():
		var c:Dictionary=casts[id]
		if now()>c.bite+BITE_WINDOW or not _kept_line(id,c):
			casts.erase(id)
			changed=true
			if w.players.has(id):w.personal(id,"The line went slack. Cast again.")
		elif now()>=c.bite and not c.signal:
			c.signal=true
			_feedback(id,c.spot+Vector3.UP*.3,LAKE,"BITE!","splash_big")
	if changed:_changed()

func animate(delta:float)->void:
	art.animate(self,delta)

## The menu is a view on replicated state. Durations tick locally between
## packets, and every command is checked again against the live host record.
func _button(label:String,cmd:String,arg:int,hint:String,enabled:=true)->Dictionary:
	return {"label":label,"cmd":cmd,"arg":arg,"hint":hint,"disabled":not enabled}

func _price(cost:Dictionary)->String:
	var parts:=PackedStringArray()
	for k in cost:parts.append("%d %s"%[cost[k],k])
	return " + ".join(parts)

func _pantry()->String:
	return "%d carrots   ·   %d barley   ·   %d berries   ·   %d fish"%[pantry.get("carrots",0),pantry.get("barley",0),pantry.get("berries",0),pantry.get("fish",0)]

func menu(id:int,fid:int)->Dictionary:
	if fid==0:return _fishing_menu(id)
	var station:String=w.home.items.get(fid,{}).get("kind","")
	match station:
		"Planter":return _garden_menu(fid)
		"Stable":return _stable_menu(id,fid)
		"Table","Fireplace","Keg","Bar":return _kitchen_menu(fid,station)
	return {}

func _garden_menu(fid:int)->Dictionary:
	var row:Dictionary=crops.get(fid,{})
	var buttons:Array=[]
	var title:="Kitchen garden"
	var body:="Plant a crop for the crew. Seeds are free.\nWater once to grow 30% faster and harvest one extra."
	if row.is_empty():
		for i in CROPS.size():
			buttons.append(_button("Sow "+CROPS[i].key,"sow",i,"3 per harvest   ·   %ds"%CROPS[i].time))
	else:
		var remaining:=ceili(row.done-now())
		var qty:=4 if row.watered else 3
		title=CROPS[row.kind].name
		if remaining>0:
			body="%ds to harvest   ·   %d %s"%[remaining,qty,title.to_lower()]
			body+="\nWatered. Any dwarf can harvest." if row.watered else "\nWater now to hasten growth and gain an extra crop."
			buttons.append(_button("Watered" if row.watered else "Water plants","water",row.kind,"One watering per crop",not row.watered))
		else:
			body="Ready to pick. Take the harvest to the pantry."
			buttons.append(_button("Harvest","harvest",row.kind,"+%d %s for the crew"%[qty,title.to_lower()]))
	return {"title":title,"body":body+"\n"+_pantry(),"buttons":buttons}

func _kitchen_menu(fid:int,station:String)->Dictionary:
	var drinks:=station in ["Keg","Bar"]
	var buttons:Array=[]
	var titles:={"Bar":"The taproom","Keg":"Brewer’s cask","Table":"The feast table","Fireplace":"Hearth kitchen"}
	var body:=_pantry()+"\n"
	if drinks and brews.has(fid):
		var brew:Dictionary=brews[fid]
		var remaining:=ceili(brew.done-now())
		var recipe:Dictionary=RECIPES[brew.kind]
		body+=recipe.name+("   ·   Ready to pour" if remaining<=0 else "   ·   Brewing for %ds"%remaining)
		buttons.append(_button("Fill four mugs","collect",brew.kind,"Share at any cask or bar",remaining<=0))
	elif station=="Table":body+="Cook meals at a fireplace, then share them here."
	else:
		body+="Each batch fills four mugs in %ds."%BREW_TIME if drinks else "Cook a meal for the crew or help yourself."
		for i in range(FIRST_BREW if drinks else 0,RECIPES.size() if drinks else FIRST_BREW):
			var recipe:Dictionary=RECIPES[i]
			var label:=("Brew " if drinks else "Cook ")+str(recipe.name).to_lower()
			buttons.append(_button(label,"brew" if drinks else "cook",i,_price(recipe.cost),_afford(recipe.cost)))
	body+="\nBoosts last 150s. Servings are shared."
	for i in range(FIRST_BREW if drinks else 0,RECIPES.size() if drinks else FIRST_BREW):
		var recipe:Dictionary=RECIPES[i]
		var qty:int=pantry.get(recipe.key,0)
		var label:=("Sip " if drinks else "Eat ")+str(recipe.name).to_lower()+" ×%d"%qty
		buttons.append(_button(label,"serve" if drinks else "eat",i,recipe.effect,qty>0))
	return {"title":titles[station],"body":body,"buttons":buttons}

func _stable_menu(id:int,fid:int)->Dictionary:
	var here:=_selected(fid)
	var buttons:Array=[]
	for i in FortPets.SPECS.size():
		var spec:Dictionary=FortPets.SPECS[i]
		var locked:bool=w.hearth_level<spec.tier
		var count:int=families.get(i,{}).get("count",0)
		var hint:="Hearth %d"%spec.tier if locked else "%d of 3   ·   %s"%[count,"Here" if here==i else "Bring here"]
		buttons.append(_button(spec.name,"select_pet",i,hint,not locked and here!=i))
	var title:="The stables"
	var body:="Choose a family, adopt a pair and raise a little one.\nThe crew keeps every family, even after moving."
	if here>=0:
		var family:Dictionary=families[here]
		title=FortPets.SPECS[here].name
		var names:Array=PET_NAMES[here]
		body="Adopt a pair to raise your first little one." if family.count==0 else "   ·   ".join(names.slice(0,family.count))
		if family.count<2:
			buttons.append(_button("Adopt "+names[family.count],"adopt",here,_price(PET_COST[here]),_afford(PET_COST[here])))
			body+="\nGrow fresh feed in kitchen gardens."
		elif family.count==2:
			body+="\nFeed the pair with one of each crop."
			buttons.append(_button("Breed pair","breed",here,"1 carrot + 1 barley + 1 berry",_afford(LITTER_COST)))
		elif now()<family.done:
			var bonded:bool=(int(family.bond)&(1<<int(w.players[id].class_id)))!=0
			body+="\n%d seconds to grow. Each dwarf can pet once."%ceili(family.done-now())
			buttons.append(_button("Pet "+names[2],"pet",here,"Bonded" if bonded else "Grow 10 seconds sooner",not bonded))
		else:
			body+="\nFree a slot at the workshop first." if w.pets.pets.size()>=3 else "\nTrain a gatherer. Its parents stay in the pen."
			buttons.append(_button("Train "+names[2],"train",here,"%d of 3 gathering pets"%w.pets.pets.size(),w.pets.pets.size()<3))
	return {"title":title,"body":body+"\n"+_pantry(),"buttons":buttons}

func _lake_direction(pos:Vector3)->String:
	# Search only when opening the fishing page or moving to a new area.
	# Sample real, accessible terrain. Avoid sending players to the wrong
	# side of the invisible boundary if their seed has a dry first ring.
	if hint_revision!=FortGround.revision or hint_origin.distance_to(pos)>14.0:
		hint_revision=FortGround.revision
		hint_origin=pos
		lake_hint=Vector3.INF
		var ward:=w.frontier_radius()
		for step in range(1,65):
			var radius:=float(step)*6.0
			if radius>ward+Vector2(pos.x,pos.z).length():break
			for i in 56:
				var angle:=TAU*i/56.0+step*.14
				var spot:=pos+Vector3(cos(angle),0,sin(angle))*radius
				if Vector2(spot.x,spot.z).length()<=ward and FortGround.wet(spot.x,spot.z):
					lake_hint=Vector3(spot.x,FortGround.WATER,spot.z)
					break
			if lake_hint.is_finite():break
	if lake_hint.is_finite():return "Lake shore   ·   "+FortWorld.Roads.bearing(pos,lake_hint)+"   ·   Cast within 8 m"
	return "Find a lake beyond the meadows. Expand if needed."

func _fishing_menu(id:int)->Dictionary:
	var p:FortPlayer=w.players[id]
	var buttons:Array=[]
	var msg:=""
	var ready:=false
	if casts.has(id):
		var left:=float(casts[id].bite)-now()
		msg="Wait for a splash. Watch the float."
		if left<=0.0:msg="BITE!   ·   Reel now!   ·   %.1fs left"%maxf(0.0,left+BITE_WINDOW)
		var reel:=_button("Reel in","reel",0,"Space   ·   A quick strike helps")
		reel.chosen=left<=0.0
		buttons.append(reel)
	else:
		ready=p.travel_mode==0 and _water(p).is_finite()
		msg="Dismount before casting." if p.travel_mode!=0 else ("At the water   ·   Press Space to cast" if ready else _lake_direction(p.position))
		buttons.append(_button("Cast line","cast",0,"Free   ·   Wait for a splash",ready))
	var best:="Land the first fish for your crew"
	var count:=0
	var length:=0
	for kind in FISH.size():
		var species:Dictionary=FISH[kind]
		var record:Dictionary=records.get(kind,{"count":0,"cm":0})
		var caught:="No catches" if not record.count else "%d caught  ·  %d cm"%[record.count,record.cm]
		var hint:="1 %s  ·  %s"%[species.lure,caught]
		buttons.append(_button("Lure "+species.name.to_lower(),"cast",kind+1,hint,ready and int(pantry.get(species.bait,0))>0))
		count+=record.count
		if record.cm>length:
			length=record.cm
			best="%s  ·  %d cm  ·  %s"%[species.name,length,GameData.class_data(record.slot).name]
	var body:="%s\n%s   ·   %d ale\n%d caught   ·   %s"%[msg,_pantry(),pantry.get("ale",0),count,best]
	body+="\nLures use one bait. Reel within 0.9s to secure that fish."
	return {"title":"Fishing & pantry","body":body,"buttons":buttons}

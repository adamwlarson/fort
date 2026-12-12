extends RefCounted
## The visual kit is separate from the lattice and the authoritative collision.
## Each assembled piece has one body mesh, plus a swinging leaf, flag or flame.

static func make(kind:String,variant:String,lookout:bool,solid:bool)->Node3D:
	var suffix:=kind.to_lower()+("" if variant=="" else "_"+variant)
	var art:=FortArt.asset("kiln_roof" if kind=="ThatchCap" and lookout else "kiln_wright_"+suffix)
	if not art:return FortArt.asset("piece_"+suffix)
	if kind=="BannerPole":
		FortCastleArt.Crown.put(art,"pennon",Vector3(0,4.247,.211),0.,Vector3(1.203,.922,1.))
	if kind=="Brazier" and solid:
		var flame:=Node3D.new()
		flame.name="CoalLight"
		art.add_child(flame)
		flame.position.y=.922
		flame.scale=Vector3.ONE*.427
		FortCampfire.flame_core(flame)
	return art

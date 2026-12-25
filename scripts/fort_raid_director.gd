class_name FortRaidDirector
extends RefCounted

var world:FortWorld
var rng:=RandomNumberGenerator.new()
var active:=false
var night:=0
var crew:=1
var hearth:=1
var duration:=0.0
var cutoff:=0.0
var pulses:=3
var pulse:=-1
var lane_base:=0
var elapsed:=0.0
var total:=0
var spent:=0
var allowance:=0
var pulse_spent:=0
var next_spawn:=0.0
var sequence:=0
var pending_kind:=""
var warning_pulse:=-1
var revision:=0
## Fort 31: raid multiplier from the size of the fort, fixed at dusk.
var power:=1.0
var fort_strength:=0.0
## Fort 56: smaller on the night Kilnmaw walks in with it. Fort 57: and on another try at a lost night.
var share:=1.0
var metrics:Dictionary={}
var opening:=false
var last_damage:=-100.0
var summary:Dictionary={}
var fronts:=[0,0,0,0]
var closest:=INF
var next_scan:=0.0
var next_crew:=0
var first_reach:=-1
var runners:=0
var reports:Array[Dictionary]=[]

func _init(w:FortWorld)->void:
	world=w
	if world.expedition:forecast()
	else:rng.randomize()

# Deterministic across day saves, rematches and late joins. Only change at dawn.
func forecast()->void:
	var seed_value:=world.expedition.seed_value
	lane_base=posmod(seed_value+world.wave*3,4)
	rng.seed=seed_value+world.wave*7919
	crew=clampi(world.players.size(),1,GameData.MAX_PLAYERS)
	revision+=1

func mass()->float:return FortBalance.mass(night,crew,power) if active else 1.0
func price(kind:String)->int:return roundi(int(FortBalance.COST[kind])*mass())

func planned_budget()->int:
	return roundi(FortBalance.budget(night,hearth,crew)*power*share)

func packet(index:int)->int:
	var budget:=planned_budget()
	if opening:
		var lead:=roundi(budget*.15)
		var middle:=roundi(budget*.37)
		return [lead,middle,budget-lead-middle][index]
	return int(budget/pulses)+(budget%pulses if index==pulses-1 else 0)

func start()->void:
	active=true;night=world.wave;crew=clampi(world.players.size(),1,GameData.MAX_PLAYERS);hearth=world.hearth_level
	fort_strength=FortBalance.strength(world);power=FortBalance.pressure(fort_strength,hearth)
	share=(world.expedition.maw.share(night) if world.expedition else 1.0)*world.retry.mercy()
	opening=night==1 and hearth==1
	first_reach=-1;runners=0;last_damage=-100;next_scan=0;next_crew=0
	duration=world.phase_time;elapsed=0;total=planned_budget();spent=0
	if power>1.045:world.broadcast("recv_notice",["THE HORDE ANSWERS YOUR WALLS / fort strength %d / raid +%d%%"%[roundi(fort_strength),roundi((power-1.0)*100.0)]])
	pulses=3 if night<=3 else 4;pulse=-1;warning_pulse=-1;sequence=0
	# Leave even a slow Brute time to reach the central fort, plus a cleanup window.
	var travel:float=(maxf(52,world.build_radius()+15)-8)/1.8+4
	cutoff=63.0 if opening else maxf(25,duration-travel-8)
	next_spawn=0;allowance=0;pulse_spent=0;pending_kind="";revision+=1
	metrics={"night":night,"starting_crew":crew,"hearth":hearth,"planned_threat":total,"spent_threat":0,"spawned":0,"killed":0,"peak_active":0,"downs":0,"fast_rescues":0,"fort_damage":0.0,"building_damage":0.0,"repair_wood":0,"mender_healing":0.0,"player_damage":0.0,"tower_damage":0.0,"field_turret_damage":0.0,"fort_strength":roundi(fort_strength),"power":snappedf(power,.01),"elites":0}

func span()->float:return (cutoff-3)/(pulses-.3)
func pulse_start(index:int)->float:
	if opening:return [3.0,31.0,50.0][index]
	return 3+index*span()

func pulse_end(index:int)->float:
	if opening:return [8.5,41.5,62.0][index]
	return pulse_start(index)+span()*.7

func lane_count()->int:
	if active:return FortBalance.fronts(night,crew)
	return FortBalance.fronts(world.wave+1,world.players.size())

func announced()->Array[int]:
	if next_crew==0:return lanes()
	var result:Array[int]=[]
	for i in FortBalance.fronts(night,next_crew):result.append((lane_base+i)%4)
	return result
func lanes()->Array[int]:
	var result:Array[int]=[]
	# Keep one defended side throughout an early solo night; rotate next night.
	for i in lane_count():result.append((lane_base+i)%4)
	return result

func heading(upcoming:=false)->String:
	var names:=PackedStringArray()
	for lane in (announced() if upcoming else lanes()):names.append(FortBalance.FRONT_NAMES[lane])
	return " / ".join(names)

func tick(delta:float)->void:
	if not active:start()
	elapsed+=delta
	if world.is_inside_tree() and elapsed>=next_scan:
		scan()
		next_scan=elapsed+.1
	var next_index:=pulse+1
	var lead:=8.0 if next_index>0 and world.expedition and world.expedition.bell==FortExpedition.Bell.RESTORED else 3.0
	if next_index<pulses and elapsed>=pulse_start(next_index)-lead and warning_pulse<next_index:
		warning_pulse=next_index
		next_crew=clampi(world.players.size(),1,GameData.MAX_PLAYERS)
		world.broadcast("recv_warning",[next_index+1,pulses,heading(true),lane_base,int(lead)])
	if next_index<pulses and elapsed>=pulse_start(next_index):
		# Joining/leaving changes only future assaults. Downed players still count.
		crew=next_crew if next_crew>0 else clampi(world.players.size(),1,GameData.MAX_PLAYERS)
		next_crew=0
		world.broadcast("recv_notice",["Defend "+heading()+"   ·   "+("Solo" if crew==1 else "%d dwarves"%crew)])
		pulse=next_index;pulse_spent=0;next_spawn=elapsed;pending_kind=""
		allowance=packet(pulse)
		if int(metrics.get("budget_crew",metrics.starting_crew))!=crew:
			total=spent
			for index in range(pulse,pulses):total+=packet(index)
			metrics.budget_crew=crew
			metrics.planned_threat=total
		revision+=1
	if pulse<0 or elapsed>pulse_end(pulse) or elapsed>=cutoff:return
	if elapsed<next_spawn:return
	var counts:=population()
	metrics.peak_active=maxi(int(metrics.peak_active),int(counts.all))
	next_spawn=elapsed+.1
	# Bound work per frame and spread each finite packet over its release window.
	var due:=mini(allowance,int(allowance*clampf((elapsed-pulse_start(pulse)+.35)/(pulse_end(pulse)-pulse_start(pulse)),0,1)))
	if world.encounters and world.encounters.legion.packet(self,counts,due):return
	# A handful each tenth of a second, so a big pulse never lands on one frame.
	for i in 4:
		if counts.all>=world.raid_cap() or pulse_spent+10>due:break
		if not pending_kind.is_empty() and int(counts.get(FortBalance.category(pending_kind),0))>=FortBalance.special_cap(pending_kind,night,crew):pending_kind=""
		if pending_kind.is_empty():
			var candidates:Array[String]=[]
			for kind in FortBalance.pool(night):
				if opening and kind=="EmberRunner" and (pulse==0 or (pulse==1 and elapsed<pulse_start(1)+5.5)):continue
				if price(kind)>allowance-pulse_spent:continue
				if int(counts.get(FortBalance.category(kind),0))>=FortBalance.special_cap(kind,night,crew):continue
				candidates.append(kind)
			if candidates.is_empty():break
			pending_kind=candidates[rng.randi_range(0,candidates.size()-1)]
		# Save threat for the chosen specialist rather than spending every trickle on Raiders.
		if price(pending_kind)>due-pulse_spent:break
		var kind:=pending_kind
		# A champion instead of a common raider, when the night is late enough and the budget allows.
		var elite:=""
		if kind in FortElites.HOSTS and int(counts.get("elite",0))<FortElites.cap(night,crew) and FortElites.cost(kind)<=due-pulse_spent and rng.randf()<FortElites.chance(night,power):elite=FortElites.pick(rng)
		var lane:int=lanes()[sequence%lane_count()];sequence+=1
		var angle:=lane*PI/2+rng.randf_range(-.76,.76)
		if not world._spawn_enemy(kind,angle,elite):break
		pending_kind=""
		var paid:=FortElites.cost(kind) if elite!="" else price(kind)
		pulse_spent+=paid;spent+=paid
		if elite!="":counts["elite"]=int(counts.get("elite",0))+1;metrics.elites=int(metrics.get("elites",0))+1
		counts.all+=1;var category:=FortBalance.category(kind);counts[category]=int(counts.get(category,0))+1
		metrics.spent_threat=spent;metrics.spawned+=1;metrics.peak_active=maxi(int(metrics.peak_active),int(counts.all))

static func is_raider(e:Dictionary)->bool:
	var camp:=int(e.get("camp",-1))
	return camp<0 and not FortEncounters.is_wild(camp) and not e.get("fauna",false) and float(e.get("hp",1))>0

func scan()->void:
	fronts=[0,0,0,0];closest=INF
	for e in world.enemies.values():
		if not is_raider(e) or not e.has("node"):continue
		var pos:Vector3=e.node.position
		fronts[FortSiegeIndicators.sector(pos)]+=1
		closest=minf(closest,Vector2(pos.x,pos.z).length())

func count()->int:
	return fronts[0]+fronts[1]+fronts[2]+fronts[3]

func reach(e:Dictionary)->void:
	if not active or e.get("at_fire",false):return
	e.at_fire=true
	if first_reach<0:first_reach=FortSiegeIndicators.sector(e.node.position)
	if e.kind=="EmberRunner":runners+=1

func report()->Dictionary:
	return {"side":first_reach,"runners":runners,"walls":roundi(metrics.get("building_damage",0)),
		"kills":int(metrics.get("killed",0)),"wood":int(metrics.get("repair_wood",0)),"downs":int(metrics.get("downs",0))}

func population()->Dictionary:
	var result:Dictionary={"all":0}
	for e in world.enemies.values():
		if not is_raider(e):continue
		result.all+=1;var category:=FortBalance.category(e.kind);result[category]=int(result.get(category,0))+1
		if e.get("elite","")!="":result["elite"]=int(result.get("elite",0))+1
	return result

func record(key:String,amount:float)->void:
	if key=="fort_damage" and amount>0:last_damage=elapsed
	if active and world.is_night:metrics[key]=float(metrics.get(key,0))+amount

func finish()->void:
	if not active:return
	metrics["ending_crew"]=world.players.size();metrics["hearth_remaining"]=world.fort_health;metrics["seconds"]=elapsed
	summary=report()
	metrics.merge(summary)
	reports.append(metrics.duplicate(true));print("FORT_BALANCE ",JSON.stringify(metrics))
	active=false;revision+=1

func state(full:=true)->Dictionary:
	var result:={"opening":opening,"fronts":fronts.duplicate(),"distance":closest,"last_damage":last_damage,"next_crew":next_crew,"active":active,"night":night,"crew":crew,"pulse":pulse,"pulses":pulses,"elapsed":elapsed,"cutoff":cutoff,"duration":duration,"lane_base":lane_base,"total":total,"spent":spent,"revision":revision,"power":power,"fort_strength":fort_strength}

	# Report goes with saves, reliable world sync and defeat, never every frame.
	if full:result["summary"]=summary
	return result

func receive(data:Dictionary)->void:
	if data.is_empty() or int(data.get("revision",0))<revision:return
	if int(data.get("revision",0))==revision and float(data.get("elapsed",0))<elapsed:return
	opening=data.get("opening",false);next_crew=int(data.get("next_crew",0))
	fronts=data.get("fronts",[0,0,0,0]);closest=float(data.get("distance",INF))
	last_damage=float(data.get("last_damage",-100));summary=data.get("summary",summary)
	active=data.active;night=data.night;crew=data.crew;pulse=data.pulse;pulses=data.pulses;elapsed=data.elapsed
	cutoff=data.cutoff;duration=data.duration;lane_base=data.lane_base;total=data.total;spent=data.spent;revision=data.revision
	power=float(data.get("power",1.0));fort_strength=float(data.get("fort_strength",0.0))

func status()->String:
	if not active:return ""
	if elapsed>=cutoff:return "LAST STAND  ·  Hold until dawn"
	if closest<=9 or elapsed-last_damage<3:return "CONTACT  ·  Protect the hearth"
	if next_crew>0 or pulse<0:return "INCOMING  ·  "+heading(true)
	# Do not announce a break while the very first line is travelling in.
	var between_groups:=elapsed>pulse_end(pulse) and (not opening or pulse>0 or elapsed>=21 or count()==0)
	var next_line_far:=opening and pulse>0 and elapsed<pulse_start(pulse)+9
	if closest>27 and (between_groups or next_line_far):return "BREATHER  ·  Regroup and repair"
	return "ASSAULT %d / %d  ·  %s"%[pulse+1,pulses,heading()]+(" / +%d%%"%roundi((power-1.0)*100.0) if power>1.045 else "")

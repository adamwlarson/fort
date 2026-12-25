class_name FortArcFX
extends RefCounted

static func lightning(world:Node3D,start:Vector3,end:Vector3,color:Color)->void:
	FortBurst.lightning(world,start,end,color)

## A ball of packed frost on a high arc. It bursts into a ring of ice.
const FLIGHT:=.6
const RADIUS:=4.8
static var ball:SphereMesh
static func frost_ball()->SphereMesh:
	if not ball:
		ball=SphereMesh.new();ball.radius=.26;ball.height=.52;ball.radial_segments=8;ball.rings=4
		var frost:=StandardMaterial3D.new()
		frost.albedo_color=Color(.72,.92,1.);frost.emission_enabled=true;frost.emission=Color(.36,.70,1.);frost.emission_energy_multiplier=1.4
		ball.material=frost
	return ball

static func shell(world:Node3D,start:Vector3,end:Vector3,color:Color)->void:
	if FortBurst.quiet():return
	var node:=MeshInstance3D.new();node.mesh=frost_ball();node.position=start;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(node)
	var arc:=func(t:float)->Vector3:return start.lerp(end,t)+Vector3.UP*sin(t*PI)*5.
	var path:Array=[]
	for i in 19:path.append(arc.call(i/18.))
	FortBurst.ribbon(world,[[path,1.]],Color(.60,.88,1.),.16,FLIGHT+.18,.30)
	var tween:=node.create_tween()
	tween.tween_method(func(t:float):node.position=arc.call(t),0.,1.,FLIGHT)
	tween.tween_callback(func():
		FortBurst.ice(world,end,RADIUS)
		node.queue_free())

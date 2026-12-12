extends Node
# Stamps the time when the node-processing phase reaches it (see perf34_probe.gd).
var stamp:=0
var physics_stamp:=0
var physics_steps:=0
func _process(_delta:float)->void:stamp=Time.get_ticks_usec()
func _physics_process(_delta:float)->void:physics_stamp=Time.get_ticks_usec();physics_steps+=1

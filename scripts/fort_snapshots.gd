class_name FortSnapshots
extends RefCounted
## The compressed stockpile, inventory and castle can exceed a datagram.
## Never show a partial state or hold newer states behind a missing fragment.
const PAYLOAD:=1120
const WINDOW:=3
var applied:=0
var newest:=0
var pending:Dictionary={}

func advance(sequence:int)->void:
	applied=maxi(sequence,applied)
	for id in pending.keys():
		if id<=applied or id<=newest-WINDOW:pending.erase(id)

func collect(sequence:int,index:int,total:int,chunk:PackedByteArray)->PackedByteArray:
	if sequence<=applied or sequence<=newest-WINDOW:return PackedByteArray()
	if total<1 or total>256 or index<0 or index>=total or chunk.is_empty() or chunk.size()>PAYLOAD:return PackedByteArray()
	if sequence>newest:
		newest=sequence
		advance(applied)
	if total==1:
		advance(sequence)
		return chunk
	if not pending.has(sequence):pending[sequence]={"total":total,"pieces":{}}
	var record:Dictionary=pending[sequence]
	if record.total!=total:return PackedByteArray()
	var pieces:Dictionary=record.pieces
	pieces[index]=chunk
	if pieces.size()!=total:return PackedByteArray()
	var packet:=PackedByteArray()
	for i in total:packet.append_array(pieces[i])
	advance(sequence)
	return packet

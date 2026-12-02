extends CharacterBody2D
class_name Player

@export var paint_selector: PaintSelector
@export var paint_bucket_storage : PaintBucketStorage

enum State{
	NONE,
	BRUSH_SWING,
	RANGED_ATTACK,
	SLAM,
	PARRY,
	UPPERCUT,
	DASH_SLASH,
	HEALING,
	DAMAGED,
	DEAD
}	

var state : State = State.NONE:
	set(val):
		if state != State.NONE and val == State.DAMAGED:
			match state:
				State.BRUSH_SWING:
					pass
				State.SLAM:
					pass
				State.UPPERCUT:
					pass
				State.DASH_SLASH:
					pass
				State.HEALING:
					paint_bucket_storage._exit_heal()
		state = val
		

func in_state(states : Array[State]) -> bool:
	return states.has(state) 

extends RefCounted

const Target := preload("res://world/combat/combat_target.gd")
const Motion := preload("res://characters/megumi/summon_motion.gd")
const Life := preload("res://characters/megumi/summon_life.gd")
const SPEED := 1150.0
var limit: Callable
var motion: Motion
var prey: Target
var at := Vector2.ZERO
var side := 1.0
var strikes := 0
var bite_in := 0.0
var period := 2.55
var white: bool
var totality := false

func _init(view: Motion, secondary: bool) -> void:
	motion = view
	white = secondary

func start(origin: Vector2, facing: float, evolved := false) -> void:
	prey = null
	at = origin+Vector2(-facing*218,-54 if white else 48)
	side = facing
	totality = evolved
	motion.evolved = evolved
	motion.run_phase = 0.5 if white else 0.0
	strikes = 0
	period = Motion.BITE_PERIOD if evolved else 2.55
	bite_in = 1.38 if white else 0.4

func stop() -> void:
	prey = null
	motion.dog_frame = -1
	motion.dog_running = false
	motion.queue_redraw()

func follow(next: Target, flank := 0.0) -> void:
	if next == prey and (flank == 0 or flank == side):
		return
	prey = next
	if prey:
		side = flank if flank != 0 else (1.0 if prey.position.x >= at.x else -1.0)
		bite_in = maxf(bite_in,0.28)

func advance(dt: float, age: float, owner: Vector2, facing: float, combo: float, strike: Callable) -> void:
	if not prey: side = facing
	var goal := owner+Vector2(-side*148,-48 if white else 52)
	if prey:
		goal = prey.position+Vector2(-side*(182 if totality else 159),16 if white else 32)
	if limit.is_valid():
		goal = limit.call(goal)
		at = limit.call(at)
	var speed := SPEED*(1.08 if white else 1.0)
	var distance := at.distance_to(goal)
	if distance > minf(20,dt*speed+1):
		bite_in = maxf(bite_in,distance/speed+0.22)
	var previous := at
	at = at.move_toward(goal,dt*speed) if prey else Life.follow_step(at,goal,dt,speed)
	var travel := at - previous
	var approaching := prey != null and at.distance_to(goal) > 1
	if prey:
		bite_in -= dt
	if prey and bite_in <= 0.000001 and not approaching and not is_finite(combo):
		motion.bite(prey.position,side,false)
		var base := 4 if white else 5
		if totality:
			base = 6 if prey.boss else (5 if strikes%2 == 0 else 4)
		strike.call(prey, base, 1)
		strikes += 1
		bite_in = period
	var contact := bite_in if bite_in < 0.28 else bite_in-period
	if not prey:
		contact = INF
	var chasing := is_finite(combo)
	if chasing:
		contact = combo
	motion.animate_dog(at,side,age,travel,approaching,contact,chasing)

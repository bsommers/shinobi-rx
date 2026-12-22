extends RefCounted
## Camera zoom rules (pure): the follow distance steps by a fixed ratio per notch, clamped between a close
## over-the-shoulder view and a wide tactical view that shows the guards' cones around the player.
## mission_scene.gd owns the input and writes the result into the camera rig's follow distance, so the
## factory-shared camera rig and camera core stay untouched.

const DEFAULT_M := 4.5
const MIN_M := 2.0
const MAX_M := 16.0
const RATIO := 1.25
## Seconds-ish lag for easing the live distance toward the chosen one.
const LAG_S := 0.12


## Next target distance after `notches` wheel/key steps (positive = zoom out, negative = zoom in).
static func step(target_m: float, notches: int) -> float:
	return clampf(target_m * pow(RATIO, notches), MIN_M, MAX_M)


## Eases the live distance toward the target; frame-rate independent.
static func ease_to(current_m: float, target_m: float, dt: float) -> float:
	if dt <= 0.0:
		return target_m
	var k: float = 1.0 - exp(-dt / LAG_S)
	var d: float = current_m + (target_m - current_m) * k
	return target_m if absf(d - target_m) < 0.001 else d

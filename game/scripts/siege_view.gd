class_name SiegeView
extends RefCounted
## What the player sees of the plan: the waves on offer, the one that is coming, the prices.
var siege
var game
func setup(s) -> void: siege = s; game = s.game
func clear() -> void: pass
func next(_p: Dictionary) -> void: pass
func fork(_s: Array) -> void: pass
func done(_w: int) -> void: pass
func boss(_on: bool) -> void: pass
func boss_hp(_k: float) -> void: pass
func dress(_it: Dictionary, _w: Dictionary) -> void: pass

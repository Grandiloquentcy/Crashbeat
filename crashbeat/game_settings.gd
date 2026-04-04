extends Node2D

const HIT_WINDOW: float = 200.0 # hit window for beat within which it is registered as "successful hit" by user
const HALF_HIT_WINDOW: float = 75.0 # hit window for half beat within which it is registered as "successful hit" by user. stricter than full beat detection for combos
const COMBO_BEAT_INTERVAL: float = 0.5 # fraction of beat that you need to press combo attacks at

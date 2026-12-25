extends Node

const MOD_DIR := "gareth-seismic_hazards_mod"
const LOG_NAME := "gareth-seismic_hazards_mod:Main"


func _init() -> void:
	ModLoaderLog.info("Initialized (zero-overhead idle mode).", LOG_NAME)


func _ready() -> void:
	ModLoaderLog.info("Ready.", LOG_NAME)

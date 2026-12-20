class_name Main 
extends Node

# Main game logic for the dice-rolling application

# Reference to all dice in the scene
@export var dice: Array = []

# Handle die settled event
func on_die_settled(die: Die) -> void:
    # Add any logic needed when a die settles
    pass
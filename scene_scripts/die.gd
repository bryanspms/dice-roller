extends RigidBody3D

signal die_settled(velocity: Vector3)

@export var die_type: String = "d6"
var face_value = 1

# Physics Stability Settings
@export var bounce: float = 0.2
@export var friction: float = 0.8

func _ready():
    # Enable Continuous Collision Detection
    self.continuous_cd = true
    
    # Apply physics material
    var material = PhysicsMaterial.new()
    material.bounce = bounce
    material.friction = friction
    self.collision_layer = 1
    self.collision_mask = 1
    self.physics_material_override = material
    
    # Initialize settle detection timer
    var timer = Timer.new()
    timer.timeout.connect(check_settled)
    add_child(timer)
    timer.start(0.1)

func check_settled():
    # Check if die has settled (velocity below threshold)
    if not freeze and linear_velocity.length() < 0.01 and angular_velocity.length() < 0.01:
        # Freeze physics simulation
        self.freeze = true
        # Signal to audio manager with current velocity
        emit_signal("die_settled", linear_velocity)
extends VehicleBody3D
## Trục +Z nhìn về đầu xe theo quy ước VehicleBody3D, bánh đặt trong editor.
@export var door: Marker3D
@export var boom: SpringArm3D
@export var front_left: VehicleWheel3D
@export var front_right: VehicleWheel3D
@export var rear_left: VehicleWheel3D
@export var rear_right: VehicleWheel3D
var driver: CharacterBody3D
var throttle:=0.
var turn:=0.
var braking:=false
var handbrake:=false

func _ready():
    add_to_group("cars")
    mass=1280.
    center_of_mass_mode=RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
    center_of_mass=Vector3(0,.25,0)
    for wheel in [front_left,front_right,rear_left,rear_right]:
        wheel.wheel_radius=.335
        wheel.wheel_rest_length=.19
        wheel.suspension_travel=.16
        wheel.suspension_stiffness=38.
        wheel.suspension_max_force=8500.
        wheel.damping_compression=2.8
        wheel.damping_relaxation=3.9
        wheel.wheel_roll_influence=.15
        wheel.wheel_friction_slip=3.8
        wheel.use_as_steering=wheel==front_left or wheel==front_right
        wheel.use_as_traction=!wheel.use_as_steering
    boom.add_excluded_object(get_rid())
    contact_monitor=true
    max_contacts_reported=6
    body_entered.connect(_contact)

func _contact(other:Node):
    if other.has_method("vehicle_hit"):other.vehicle_hit(linear_velocity)

func _physics_process(dt):
    var occupied:=is_instance_valid(driver)
    var speed:=linear_velocity.length()
    var steer_limit:=lerpf(.53,.18,smoothstep(4.,30.,speed))
    steering=lerpf(steering,-turn*steer_limit if occupied else 0.,1.-exp(-9.*dt))
    var along:=linear_velocity.dot(global_basis.z)
    var oppose:=along*throttle<-.7
    var target:=0.
    if occupied and !braking and !oppose and !handbrake:
        target=throttle*(3650. if throttle>0. else 2100.)*(1.-smoothstep(25.,37.,speed))
    engine_force=0. if braking or handbrake or oppose else move_toward(engine_force,target,dt*15500.)
    brake=32. if !occupied or braking or oppose else 1.15 if absf(throttle)<.05 else 0.
    for wheel in [rear_left,rear_right]:
        wheel.wheel_friction_slip=lerpf(wheel.wheel_friction_slip,1.48 if occupied and handbrake else 3.8,1.-exp(-7.*dt))
        wheel.brake=46. if occupied and handbrake else brake

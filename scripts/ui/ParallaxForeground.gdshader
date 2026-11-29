shader_type canvas_item;

uniform vec2 actor_center = vec2(-1000.0);
varying vec2 canvas_position;

void vertex() {
	canvas_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 distance_from_actor = (canvas_position - actor_center) / vec2(130.0, 150.0);
	float edge = smoothstep(0.58, 1.0, length(distance_from_actor));
	COLOR.a *= mix(0.43, 1.0, edge);
}

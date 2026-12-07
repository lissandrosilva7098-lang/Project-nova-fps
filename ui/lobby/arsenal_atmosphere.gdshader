shader_type canvas_item;
render_mode unshaded;
// The preview viewport is still lit separately. Its menu canvas is OLED black.
uniform vec3 terminal_tint = vec3(0.0);
void fragment() {
	COLOR = vec4(0.0, 0.0, 0.0, 1.0);
}

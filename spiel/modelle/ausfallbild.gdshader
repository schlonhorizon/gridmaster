shader_type canvas_item;
#include "versorgung.gdshaderinc"

void fragment() {
	COLOR.rgb = pow(versorgungsfarbe(pow(COLOR.rgb, vec3(2.2)), 0.0, 0.0), vec3(1.0 / 2.2));
}

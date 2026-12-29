shader_type spatial;
// Un couvercle que l'on ne voit pas, pose au ras du bord d'une coque : il est dessine avant l'eau et marque sa place dans la
// profondeur. La mer, derriere lui, ne se dessine donc pas au fond du bateau.
render_mode unshaded, depth_draw_always, cull_disabled, shadows_disabled;

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}

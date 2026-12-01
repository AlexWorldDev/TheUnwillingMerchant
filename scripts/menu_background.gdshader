shader_type canvas_item;
render_mode unshaded;
void fragment() {
 vec4 shop = texture(TEXTURE, UV);
 float shade = clamp((235.0 - SCREEN_UV.x * 192.0) / 255.0, 0.0, 1.0);
 COLOR = vec4(mix(shop.rgb, vec3(8.0, 12.0, 15.0) / 255.0, shade), 1.0);
}

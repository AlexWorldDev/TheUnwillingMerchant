shader_type canvas_item;
render_mode unshaded;
uniform float pitch = 2.0;
void fragment() {
 vec2 pixel = TEXTURE_PIXEL_SIZE * pitch;
 vec2 sample_uv = (floor(UV / pixel) + vec2(0.5)) * pixel;
 COLOR = texture(TEXTURE, sample_uv);
}

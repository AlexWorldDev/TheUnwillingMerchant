shader_type canvas_item;
uniform bool highlighted = false;
void fragment() {
 vec4 base = texture(TEXTURE, UV);
 if (highlighted) {
  vec2 d = TEXTURE_PIXEL_SIZE;
  float outer = 0.0;
  for(int x=-1;x<=1;x++) {
   for(int y=-1;y<=1;y++) {
    outer = max(outer,step(0.15,texture(TEXTURE,UV+vec2(float(x),float(y))*d).a));
   }
  }
  float edge = outer*(1.0-step(0.15,base.a));
  base = mix(base,vec4(1.0,0.79,0.34,0.65),edge);
 }
 COLOR = base;
}

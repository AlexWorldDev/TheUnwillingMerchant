shader_type canvas_item;
render_mode unshaded;
void fragment() {
 vec2 p=UV*vec2(960.0,540.0);
 float left=exp(-dot((p-vec2(290.0,235.0))/vec2(300.0,220.0),(p-vec2(290.0,235.0))/vec2(300.0,220.0)));
 float right=exp(-dot((p-vec2(680.0,235.0))/vec2(260.0,220.0),(p-vec2(680.0,235.0))/vec2(260.0,220.0)));
 COLOR=vec4((vec3(12.0,18.0,22.0)+left*vec3(14.0,10.0,3.0)+right*vec3(0.0,15.0,15.0))/255.0,1.0);
}

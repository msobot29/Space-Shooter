shader_type canvas_item;
render_mode unshaded;
uniform float glow = .55;
uniform float pulse = 0.0;
void fragment() {
    vec4 tex = textureGrad(TEXTURE,clamp(UV,TEXTURE_PIXEL_SIZE*.5,vec2(1)-TEXTURE_PIXEL_SIZE*.5),dFdx(UV)*.6,dFdy(UV)*.6);
    if (tex.a < .02) { discard; }
    float glass = smoothstep(.04,.20,tex.g-tex.r);
    vec3 color = tex.rgb*1.18+vec3(.025,.12,.13)*glass*glow*(.8+.2*sin(pulse));
    COLOR = vec4(color,tex.a);
}

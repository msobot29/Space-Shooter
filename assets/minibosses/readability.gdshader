shader_type canvas_item;
render_mode unshaded;
uniform vec4 primary : source_color = vec4(1.0);
uniform vec4 secondary : source_color = vec4(.42,.88,.85,1);
uniform vec4 rim_color : source_color = vec4(.77,.97,1,1);
uniform vec4 armor_color : source_color = vec4(.66,.42,.19,1);
uniform float rim_intensity = .65;
uniform float glow_intensity = .7;
uniform float damage = 0.0;
uniform float charge = 0.0;
uniform float hit = 0.0;
uniform float breath = 0.0;
uniform float animation_amount = 1.0;
uniform float idle_strength = 1.0;
uniform float fin_speed = 1.5;
uniform float fin_strength = 1.0;
uniform float jaw_speed = 1.1;
uniform float jaw_strength = 1.0;
uniform vec2 jaw_center = vec2(.5,.78);
uniform vec2 jaw_extent = vec2(.12,.12);
void fragment() {
    vec2 uv = UV;
    float time = breath;
    float side = sign(UV.x-.5);
    float edges = smoothstep(0.0,.06,UV.x)*smoothstep(0.0,.06,1.0-UV.x)
        *smoothstep(0.0,.06,UV.y)*smoothstep(0.0,.06,1.0-UV.y);
    float fins = smoothstep(.22,.42,abs(UV.x-.5));
    // Continuous full-sprite UV field: no independently filtered mask seams.
    uv.y += sin(time*fin_speed*3.0+UV.y*7.0+side*.8)*.018*fins*fin_strength*animation_amount*edges;
    uv.x += side*sin(time*fin_speed*3.0+UV.y*5.0)*.008*fins*fin_strength*animation_amount*edges;
    uv += (UV-.5)*sin(time*2.1)*.008*(1.0-fins)*idle_strength*animation_amount*edges;
    vec2 mouth_local = (UV-jaw_center)/max(jaw_extent,vec2(.01));
    float mouth_mask = 1.0-smoothstep(.55,1.0,length(mouth_local));
    float opening = .5+.5*sin(time*jaw_speed*3.0);
    uv.y -= mouth_mask*opening*.018*jaw_strength*animation_amount;
    uv.x -= sign(mouth_local.x)*mouth_mask*opening*.008*jaw_strength*animation_amount;
    uv = clamp(uv,TEXTURE_PIXEL_SIZE*.5,vec2(1.0)-TEXTURE_PIXEL_SIZE*.5);
    // Use stable, mildly sharpened derivatives of the undeformed sprite.
    // Fine fin flex must not select a blurrier mip independently each frame.
    vec2 dx = dFdx(UV)*.60;
    vec2 dy = dFdy(UV)*.60;
    vec4 tex = textureGrad(TEXTURE,uv,dx,dy);
    if (tex.a < .02) { discard; }
    float near_alpha = textureGrad(TEXTURE,uv+vec2(-TEXTURE_PIXEL_SIZE.x*2.0,0),dx,dy).a
        *textureGrad(TEXTURE,uv+vec2(0,-TEXTURE_PIXEL_SIZE.y*2.0),dx,dy).a;
    float rim = max(0.0,tex.a-near_alpha)*smoothstep(.35,.9,tex.a);
    float metal = smoothstep(.06,.20,tex.r-tex.b)*smoothstep(.1,.5,tex.r);
    vec3 rgb = tex.rgb*primary.rgb;
    rgb = mix(rgb,rgb*armor_color.rgb/vec3(.66,.42,.19),metal*.24);
    float energy = smoothstep(.12,.45,tex.g-tex.r)*smoothstep(.4,.85,tex.g);
    rgb += energy*secondary.rgb*(charge*.3+glow_intensity*.10);
    // Painted surface remains visible beneath restrained distress and flashes.
    float scar = step(.94,sin(uv.x*177.0+sin(uv.y*91.0)*3.0));
    rgb *= 1.0-damage*scar*.43;
    rgb = mix(rgb,rim_color.rgb,clamp(rim*rim_intensity*.22,0.0,.32));
    rgb = mix(rgb,vec3(1,.89,.72),hit*.36);
    COLOR = vec4(rgb,tex.a);
}

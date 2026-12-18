shader_type spatial;
render_mode diffuse_burley;
uniform vec4 soil_color : source_color = vec4(0.23, 0.26, 0.17, 1.0);
uniform vec4 grass_color : source_color = vec4(0.19, 0.29, 0.17, 1.0);
varying vec3 world_point;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) {
 vec2 cell=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(hash(cell),hash(cell+vec2(1,0)),f.x),mix(hash(cell+vec2(0,1)),hash(cell+vec2(1,1)),f.x),f.y);
}
void vertex() { world_point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
 vec2 p=world_point.xz;
 float broad=noise(p*0.38)*0.65+noise(p*1.3)*0.25+noise(p*9.0)*0.1;
 float path=1.0-smoothstep(0.65,1.8,abs(p.x-(7.4+sin(p.y*0.2)*1.6)));
 vec3 color=mix(grass_color.rgb*0.72,grass_color.rgb*1.15,broad);
 color=mix(color,soil_color.rgb*(0.8+noise(p*16.0)*0.35),path);
 float fleck=step(0.95,noise(p*28.0));
 ALBEDO=mix(color,vec3(0.32,0.31,0.25),fleck*0.3);
 ROUGHNESS=0.94;
}

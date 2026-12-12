shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 dye : source_color = vec4(0.08,0.08,0.085,1.0);
uniform float finish = 0.8;
uniform float alloy = 0.0;
uniform int kind = 0;
varying vec3 garment;
float hash(vec3 x){
 return fract(sin(dot(x,vec3(12.9898,78.233,35.712)))*43758.5453);
}
float noise3(vec3 x){
 vec3 a=floor(x);
 vec3 b=fract(x);b=b*b*(3.0-2.0*b);
 return mix(mix(mix(hash(a),hash(a+vec3(1,0,0)),b.x),mix(hash(a+vec3(0,1,0)),hash(a+vec3(1,1,0)),b.x),b.y),
 mix(mix(hash(a+vec3(0,0,1)),hash(a+vec3(1,0,1)),b.x),mix(hash(a+vec3(0,1,1)),hash(a+vec3(1,1,1)),b.x),b.y),b.z);
}
void vertex(){ garment=VERTEX; }
void fragment(){
 float grain=0.0;
 float diffuse_variation=1.0;
 float s=0.17;
 if(kind==0){
   vec3 c=garment*1550.0;
   float aa=clamp(1.0-0.26*length(fwidth(c)),0.0,1.0);
   float weave=cos(c.y*1.7+c.x*.5)*cos((c.x+c.z)*1.92+c.y*.47);
   grain=aa*weave*0.018;
   diffuse_variation+=0.10*(noise3(garment*96.0)-0.50)+grain;
   s=0.070;
 }else if(kind==1 || kind==2 || kind==6){
   float f=kind==1?650.0:390.0;
   float n=noise3(garment*f)-0.5;
   float wear=noise3(garment*56.0)-0.5;
   float coverage = 1.0 - smoothstep(0.4, 1.6, length(fwidth(garment * f)));
   grain=n*0.042*coverage;
   diffuse_variation+=0.12*wear+grain;
   s=kind==1?0.13:0.20;
 }else if(kind==4){s=0.27;}
 ALBEDO=dye.rgb*diffuse_variation;
 ROUGHNESS=clamp((kind==0?max(finish,0.90):finish)+grain*0.4,0.12,1.0);
 METALLIC=alloy;
 SPECULAR=s;

}

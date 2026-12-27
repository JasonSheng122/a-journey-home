#include <metal_stdlib>
using namespace metal;
struct Params {int w,h,shot,other;float sec,u,v,transition,du,dv,index,base,alpha,width,side;};
constant float PI=3.14159265f;
constant float TAU=6.2831853f;
constant float3 ONE=float3(1);
using Map=texture2d<float>;
using Volume=texture3d<float>;
using Atlas=array<texture2d<float>,17>;
constexpr sampler wrap(coord::normalized,address::repeat,filter::linear,mip_filter::linear);
constexpr sampler edge(coord::normalized,address::clamp_to_edge,filter::linear,mip_filter::linear);
constexpr sampler black(coord::normalized,address::clamp_to_zero,filter::linear,mip_filter::linear);
constexpr sampler tiled(coord::normalized,address::repeat,filter::linear);
float2 rot(float2 p,float a){float s=sin(a),c=cos(a);return float2(c*p.x-s*p.y,s*p.x+c*p.y);}
float sq(float x){return x*x;}
float lum(float3 a){return dot(a,float3(.2126,.7152,.0722));}
float3 linearize(float3 a){return a*a;}
float hash(float2 p){float3 p3=fract(p.xyx*float3(.1031,.1030,.0973));p3+=dot(p3,p3.yzx+33.33);return fract((p3.x+p3.y)*p3.z);}
float3 hash3(float3 p){
    p=fract(p*float3(.1031,.1030,.0973));p+=dot(p,p.yxz+33.33);return fract((p.xxy+p.yxx)*p.zyx);
}
float n3(Volume vol,float3 p){return vol.sample(tiled,(p+.5f)/128.f).x;}
float fbm(Volume vol,float3 p,int oct=5){
    float s=0,a=.56;
    for(int i=0;i<oct;i++){s+=a*(n3(vol,p)-.5f);p=2.057*p.yzx+float3(3.6,7.1,11.7);a*=.54;}
    return s;
}
float2 sphereUV(float3 p,float phase){
    return float2(.5+atan2(p.x,-p.z)/TAU+phase,.5-asin(clamp(p.y,-.99999f,.99999f))/PI);
}
// Directional star atlas. Add rare point sources at sub-texel scale in tangent space.
float3 sky(Atlas m,float3 d,float yaw,float roll,float lod=0){
    d.xy=rot(d.xy,roll);d.xz=rot(d.xz,yaw);
    float2 uv=sphereUV(d,0);
    float3 a=m[16].sample(wrap,uv,level(lod)).rgb;
    return a*a*(.7+4.0*a.g)*float3(.84,.91,1.05);
}
float3 halo(float2 p,float r,float3 c,float strength){
    float x=length(p)/r;
    float body=exp(-x*x*1.2)*12.+1.2/(.2+x*x)+.16*exp(-x*.086);
    float glint=.32*exp(-abs(p.y/r)*8.)*exp(-abs(p.x/r)*.058);
    return strength*(c*body+sqrt(c)*glint);
}
// A streak-free 3-D particle field. Project onto seeded planes, each at its own depth.
// Perspective as the camera moves distinguishes it from the distant celestial sphere.
float3 drift(float3 eye,float3 d,float pix,float scale,int layers,float3 col) {
    float3 sum=0;
    for(int i=0;i<layers;i++){
        float z=floor(eye.z)+float(i)+1;
        float depth=z-eye.z;
        float2 q=(eye.xy+depth*d.xy/d.z)*scale;
        float3 seed=hash3(float3(floor(q),z));
        float2 dif=fract(q)-(.15+.7*seed.xy);
        float width=max(.002+.007*pow(seed.z,15.f),pix*depth*scale*.68);
        float r2=dot(dif,dif)/(width*width);
        float w=exp(-1.55*r2)+.013*exp(-.05*r2);
        float I=pow(seed.z,5.f)*smoothstep(.12,.65,depth)*(1.-smoothstep(.5,1.,depth/layers));
        sum+=w*I*min(6.f,.00016f/sq(width))*mix(float3(.64,.76,1.2),float3(1.2,.86,.6),seed.x);
    }
    return sum*col;
}
float3 ray(float2 p,float lens){return normalize(float3(p*lens,1));}
float3 aim(float3 d,float2 shift){
    d.yz=rot(d.yz,shift.y);d.xz=rot(d.xz,shift.x);return d;
}

float3 scene(int id,float u,float2 p,float px,Atlas m,Volume v){
    switch(id){
    case 0:return heat(v,p,u);
    case 1:return firstStar(v,p,u,px);
    case 2:return spiral(m,v,p,u,px);
    case 3:return lens(m,v,p,u,px);
    case 4:return nursery(m,v,p,u,px);
    case 5:return genesis(m,v,p,u,px);
    case 6:return photosphere(p,u,px,m,v);
    case 7:return worlds(6,u,p,px,m,v);
    case 8:return worlds(7,u,p,px,m,v);
    case 9:return worlds(8,u,p,px,m,v);
    case 10:return canyon(p,u,px,m,v);
    case 11:return worlds(9,u,p,px,m,v);
    case 12:return tempest(p,u,px,m,v);
    default:return worlds(id-3,u,p,px,m,v);
    }
}
float3 shutter(Params f,float2 p,float px,Atlas m,Volume v){
    float3 a=scene(f.shot,f.shot>=17?f.sec-28.:f.u,p,px,m,v);
    if(f.other!=f.shot){
        float3 b=scene(f.other,f.other>=17?f.sec-28.:f.v,p,px,m,v);
        if(f.shot>=6 && f.shot<=16 && (f.shot<=8 || f.shot>=13 || f.shot==10)){
            // Fade through a brief shadow to prevent double planetary limbs.
            float span=f.shot==10?.68:.63;
            float fa=saturate(1.-f.transition/span), fb=saturate(1.-(1.-f.transition)/span);
            a=a*fa*fa+b*fb*fb;
        }else{
            a=sq(1.-f.transition)*a+sq(f.transition)*b+2.*f.transition*(1.-f.transition)*sqrt(max(0.,a*b));
        }
    }
    return a;
}
kernel void renderFrame(constant Params &f [[buffer(0)]],texture2d<half,access::write> out [[texture(0)]],
    Volume v [[texture(1)]],Atlas m [[texture(2)]],uint2 gid [[thread_position_in_grid]]){
    float px=1./f.h;
    float2 p=((float2(gid)+.5)*px-float2(1.2,.5))*float2(1,-1);
    float3 a=0;
    // Four strata within a 172.8 degree shutter. Stratify both lens pixel and time.
    float2 offsets[4]={float2(-.375,-.125),float2(.125,-.375),float2(.375,.125),float2(-.125,.375)};
    for(int i=0;i<SAMPLES;i++){
        Params sample=f;
        float dt=((float(i)+.5)/float(SAMPLES)-.5)*(.48/24.);
        sample.sec+=dt;
        sample.u=saturate(f.u+f.du*dt);
        sample.v=saturate(f.v+f.dv*dt);
        a+=shutter(sample,p+(SAMPLES>1?offsets[i]:float2(0))*px,px,m,v);
    }
    out.write(half4(half3(clamp(a/float(SAMPLES),0.,64.)),1),gid);
}
// Separable quadratic B-spline reconstruction over the HDR pyramid.
float3 blur(texture2d<half> t,float2 uv,float lod){
    float2 px=exp2(lod)/float2(t.get_width(),t.get_height());
    float2 d=px*.52;
    return .25*(float3(t.sample(edge,uv+d,level(lod)).xyz)+float3(t.sample(edge,uv-d,level(lod)).xyz)
        +float3(t.sample(edge,uv+float2(-d.x,d.y),level(lod)).xyz)+float3(t.sample(edge,uv+float2(d.x,-d.y),level(lod)).xyz));
}
float envelope(float s,float a,float b,float fade){return smoothstep(a,a+fade,s)*(1.-smoothstep(b-fade,b,s));}
float3 grade(constant Params &f,texture2d<half> t,Map words,Map story,uint2 g,float3 bloom){
    float2 uv=(float2(g)+.5)/float2(f.w,f.h);
    float3 a=float3(t.read(g).rgb)*.94+bloom;
    float2 q=uv-.5;
    a*=1.-.89*dot(q,q);
    // A soft shoulder keeps color in the gas, with a gentle toe in space.
    float3 c=1.-exp(-1.52*a);
    c=mix(c,ONE,smoothstep(1.,6.,lum(a))*.66);
    c=pow(max(c,0.),float3(.485));
    float sec=f.sec-28.;
    float lod=log2(1600./f.h);
    if(f.alpha>0.){
        float y=(uv.y-f.base)*1600.+168.;
        float left=f.side>.5?1.-uv.x:uv.x;
        float away=max(0.,left-.032-.79*f.width);
        float dy=max(0.,(y-146.)*(f.base>.5?-1.:1.))/1600.;
        float scrim=exp(-sq(away/.224)-sq(dy/.258));
        c*=1.-.65*f.alpha*scrim;
        if(y>4. && y<315.){
            float2 tx=float2(uv.x,(f.index*320.+y)/story.get_height());
            float ink=story.sample(black,tx,level(lod)).r;
            float3 paper=y<88.?float3(.96,.81,.57):float3(1.,.979,.935);
            c=mix(c,paper,ink*f.alpha);
        }
    }
    if(sec>=167.){
        float opacity=0,offset=0;
        if(sec<175.){opacity=envelope(sec,168.7,174.9,1.8);offset=.642-.5;}
        else if(sec<182.){opacity=envelope(sec,175.,181.5,1.45);offset=.385-.50;}
        else {opacity=.86*envelope(sec,182.,189.9,1.);offset=1.;}
        float2 tx=uv+float2(0,offset);
        float alpha=opacity*words.sample(black,tx*float2(1,.5),level(lod)).r*(abs(uv.y-.5)<(sec<175.?.122:sec>=182.?.46:.055));
        c*=1.-smoothstep(167.3,171.8,sec);
        c=mix(c,float3(.96,.941,.892),alpha);
    }
    float grain=(hash(float2(g)+fract(f.sec)*33.)-.5)*(.003+.009*c.g);
    return saturate(c+grain)*smoothstep(0.,.8,f.sec)*(1.-smoothstep(189.5,190.,sec));
}
kernel void develop(constant Params &f [[buffer(0)]],device ushort *dst [[buffer(1)]],
    texture2d<half> t [[texture(0)]],Map words [[texture(1)]],Map story [[texture(2)]],uint2 g [[thread_position_in_grid]]){
    uint2 p=g*2;float2 uv=float2(p+1)/float2(f.w,f.h);float lod=log2(float(f.h)/200.);
    float3 bloom=.046*blur(t,uv,lod)+.057*blur(t,uv,lod+2)+.069*blur(t,uv,lod+4)+.05*blur(t,uv,lod+5);
    float3 avg=0.;
    for(uint y=0;y<2;y++)for(uint x=0;x<2;x++){
        uint2 h=p+uint2(x,y);float3 c=grade(f,t,words,story,h,bloom);avg+=c*.25;
        dst[h.x+h.y*f.w]=ushort(round(64.+876.*lum(c)))<<6;
    }
    uint o=f.w*f.h+p.x+f.w*g.y;
    dst[o]=ushort(round(512.+896.*(avg.b-lum(avg))/1.8556))<<6;
    dst[o+1]=ushort(round(512.+896.*(avg.r-lum(avg))/1.5748))<<6;
}

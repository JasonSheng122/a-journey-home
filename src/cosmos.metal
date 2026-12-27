// From the first free photons to a circumstellar disk.
float3 heat(Volume v,float2 p,float u){
    // The hot field fills all directions. Its fluctuations are exaggerated.
    float3 d=ray(p,1.25);
    float3 a=d*mix(4.5,1.5,u)+float3(.5,-.2,u*1.3);
    float3 warp=float3(fbm(v,a),fbm(v,a+4.),fbm(v,a+10.));
    float3 q=a*4.6+warp*3.35;
    float f=fbm(v,q,7)+warp.x*.72;
    float web=abs(fbm(v,q*1.14+float3(0,0,1),6)+.15*f);
    float striation=fbm(v,q*3.2+5.2*warp,5);
    float glow=exp2(5.6*f+.95*exp(-web*19.)+.83*striation);
    float cooling=smoothstep(.36,.91,u);
    float pulse=exp(-sq((u-.36)*17.));
    float3 color=mix(float3(1.,.46,.13),float3(.95,.128,.023),cooling);
    color=mix(color,float3(1,.92,.74),pulse);
    return color*(.11+glow)*(.47+.9*pulse)*exp2(-12.*cooling)*smoothstep(.0,.32,u);
}
float3 firstStar(Volume v,float2 p,float u,float pix){
    float2 pos=float2(.12+.027*u,.06-.06*u);
    float3 d=ray(p-pos,1.1);
    float3 ro=float3(0,0,2.75*u-4.35);
    float3 sum=0;float T=1;
    float birth=smoothstep(.16,.54,u);
    float3 starColor=mix(float3(1,.4,.12),float3(.56,.77,1.12),birth);
    for(int i=0;i<30;i++){
        float3 x=ro+d*(.25+float(i)*.185);
        float r=length(x);
        float3 w=x*2.1+float3(2.8,.3,.5);
        float clump=fbm(v,w+fbm(v,w*1.4)*1.15,5);
        float dust=smoothstep(.005,.335,clump)*.24*smoothstep(.08,.55,r);
        float irradiance=(.008+birth*.68)/(.04+r*r);
        sum+=T*dust*irradiance*mix(starColor,float3(.055,.155,.38),smoothstep(.19,1.25,r));
        T*=1.-dust;
    }
    sum+=T*halo(p-pos,.001+.011*birth+.011*pow(u,6.),starColor,.12+3.7*birth);
    sum+=drift(ro,d,pix,9.,8,starColor)*(.006+birth*birth);
    return sum*smoothstep(.04,.31,u);
}
float3 spiral(Atlas m,Volume v,float2 p,float u,float pix){
    // Cross the dusty thickness of the galaxy on an inclined path.
    float2 q=rot(p-float2(.16-.49*u,.014+.07*u),-.32+.26*u);
    float inc=.73-.47*u;
    float3 ro=float3(0,sin(inc),-cos(inc))*(2.85-1.88*u);
    float3 d=ray(q,.84); d.yz=rot(d.yz,inc);
    float3 sum=sky(m,ray(p,1.),1.48-u*.2,.5)*.12;

    float hit=-ro.y/min(-.00001f,d.y);
    if(d.y<-.001 && hit<10.){
        float2 x=(ro+hit*d).xz;
        float r=length(x);
        float2 uv=rot(x,.6-u*.47)*float2(.46,-.59)+float2(.489,.5075);
        float lod=max(0.f,log2(1650.*pix*hit));
        float3 gas=m[14].sample(black,uv,level(lod)).rgb;
        float w=1.-smoothstep(.53,.815,r);
        float3 tint=mix(float3(1.40,.96,.65),float3(.57,.84,1.48),smoothstep(.025,.45,r));
        float3 light=linearize(max(gas-.038,0.))*tint*2.25;
        sum+=1.18*w*light;
        for(int j=0;j<9;j++){
            float t=hit+(.026-j*.008)/(-d.y);
            float3 s=ro+d*t;
            float2 c=rot(s.xz,.6-u*.47)*float2(.46,-.59)+float2(.489,.5075);
            float3 layer=m[14].sample(black,c,level(lod+.8)).rgb;
            float density=smoothstep(.04,.72,layer.g)*w*exp(-abs(s.y)*32.);
            float lumps=fbm(v,s*27.,4);
            sum=sum*(1.-.48*density*smoothstep(.05,.38,lumps))+density*tint*layer*(.085+.19*lumps);
        }
        sum+=float3(1.,.69,.38)*(.6*exp(-r*12.)+5.*exp(-r*75.));
    }
    sum+=drift(float3(0,0,u*1.8),ray(q,.91),pix,13.,7,float3(.37,.48,.75))*(.45+u);
    return sum;
}
// Schwarzschild null geodesics in units of the Schwarzschild radius.
// Shoot from infinity with u=1/r, u'=1/b. Integrate u'' = 1.5*u*u-u
// in the photon's orbital plane. Both near and far disk crossings can radiate.
float3 lens(Atlas m,Volume v,float2 p,float u,float pix){
    float radius=.086+.245*u+.91*pow(u,5.f);
    float2 center=float2(-.19+.27*u,.04-.08*u);
    float roll=-.25+.42*u;
    float2 q=rot(p-center,roll);
    float impact=max(.01,length(q)*2.598076/radius);
    float3 axis=float3(q/max(.00001,length(q)),0);
    float tilt=.24-.205*u;
    float3 normal=float3(0,cos(tilt),-sin(tilt));
    float3 F=float3(0,0,-1), prev=F;
    float h=.115, sn=sin(h),cs=cos(h);
    float3 tangent=axis;
    float w=0, speed=1./impact, trans=1.;
    float3 color=0;
    for(int j=0;j<96;j++){
        float last=w;
        speed+=.5*h*w*(1.5*w-1.);
        w+=h*speed;
        speed+=.5*h*w*(1.5*w-1.);
        prev=F;F=cs*prev+sn*tangent;tangent=cs*tangent-sn*prev;
        float s0=dot(prev,normal),s1=dot(F,normal);
        if(s0*s1<0.){
            float f=s0/(s0-s1);
            float inv=mix(last,w,f);
            if(inv>.040 && inv<.333333){
                float r=1./inv;
                float3 x=normalize(mix(prev,F,f));
                float theta=atan2(x.z,x.x)+u*6.3*pow(4./r,1.5)+log(r)*3.;
                float band=fbm(v,float3(r*3.1,1.4*cos(theta),1.4*sin(theta)),5);
                float fine=fbm(v,float3(r*28.,3.5*cos(theta),3.5*sin(theta)),4);
                float emissivity=smoothstep(3.,3.74,r)*(1.-smoothstep(11.,24.,r))*pow(4.*inv,2.15);
                float doppler=saturate(.5-.5*x.x);
                float3 hot=mix(float3(.84,.17,.028),float3(1.,.73,.47),saturate(5.*inv-.36+.21*doppler));
                hot=mix(hot,float3(1.05,.98,.93),smoothstep(.72,1.,doppler)*smoothstep(.12,.26,inv));
                float alpha=(1.-smoothstep(8.,24.,r))*.94*smoothstep(3.,3.32,r);
                color+=trans*hot*emissivity*exp2(3.4*band+2.*fine)*(.23+3.9*pow(doppler,2.4));
                trans*=1.-alpha;
            }
        }
        if(w>1.||trans<.015)break;
        if(w<0.){
            float3 dir=normalize(mix(prev,F,last/(last-w)));
            float3 pole=float3(-axis.y,axis.x,0.);
            float angle=atan(.64*length(q))*smoothstep(3.,6.,impact);
            dir=cos(angle)*dir+sin(angle)*cross(pole,dir);
            dir.xy=rot(dir.xy,-roll);
            color+=trans*sky(m,dir,1.92+.11*u,-.23)*.245;
            break;
        }
    }
    color+=float3(1,.63,.35)*exp(-abs(impact-2.598)*120.)*.64;
    return color*(1.-smoothstep(.91,.995,u));
}
float3 nursery(Atlas m,Volume vol,float2 p,float u,float pix){
    float3 d=ray(rot(p,-.14+.13*u),1.12);
    float3 ro=float3(1.74*u,.61*u,u*3.69);
    float3 sum=sky(m,aim(d,float2(-.11+.26*u,.02)),PI+.08,.38)*.68;
    float dustward=smoothstep(.23,.77,u);
    float3 pos=ro+d*(6.-ro.z)/d.z;
    float2 uv=(pos.xy-float2(.67,.22))*float2(.074,-.127)+.5;
    float3 plate=m[15].sample(black,uv,level(max(0.f,log2(pix*(6.-ro.z)*320.)))).rgb;
    float3 gas=linearize(plate)*.89;
    // Stars occur only at the back, gas and illuminated fronts extend toward the eye.
    for(int j=0;j<18;j++){
        float3 s=ro+d*(5.9-ro.z)*(1.-float(j)/18.)/d.z;
        float density=fbm(vol,s*1.8,5);
        float a=.072*smoothstep(.025,.39,density+plate.r*.24);
        float3 glow=mix(float3(.02,.045,.09),float3(.48,.15,.032),smoothstep(.12,.78,plate.r));
        gas=mix(gas,glow*(.28+1.2*density),a);
    }
    sum=mix(sum,gas,dustward);
    sum+=drift(ro,d,pix,5.,8,float3(.8,.9,1.))*1.22;
    sum+=halo(p-float2(.27-.19*u,.04+.02*u),.006*pow(u,3.)+.0004,float3(1.,.69,.42),u*u*2.);
    return sum*smoothstep(.05,.14,u);
}
float3 genesis(Atlas m,Volume v,float2 p,float u,float pix){
    float2 center=float2(.085-.19*u,.06-.08*u);
    float2 q=rot(p-center,.20+.18*u);
    float inc=.5-.38*u;
    float3 ro=float3(0,sin(inc),-cos(inc))*(5.6-4.34*u);
    float3 d=ray(q,.85);d.yz=rot(d.yz,inc);
    float3 sum=sky(m,ray(p,1.),.48+.17*u,-.25)*.41;
    if(d.y<0.){
        float t=-ro.y/d.y;
        float2 x=(ro+d*t).xz;
        float r=max(.02f,length(x));
        float a=atan2(x.y,x.x)-2.1*u/(.24+pow(r,1.5))+2.*log(r);
        float cloud=fbm(v,float3(r*4.,2.*cos(a),2.*sin(a)),6);
        float ridges=.65+.92*fbm(v,float3(14.*r,2.,0.),5);
        float gap=(1.-.94*exp(-sq((r-1.18)*16.)))*(1.-.8*exp(-sq((r-2.32)*8.)));
        float l=exp2(5.2*cloud)*ridges*gap*(1.-smoothstep(2.4,4.,r))*.42/(.18+r*r);
        sum+=l*mix(float3(1.,.39,.13),float3(.29,.35,.52),smoothstep(.3,3.,r));
    }
    sum+=halo(q,.018+.043*u*u,float3(1,.59,.22),1.08);
    sum+=drift(float3(0,0,3.*u),ray(q,.85),pix,6.,7,float3(1.,.63,.24))*.4;
    return sum;
}

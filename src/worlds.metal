// Planet classes, camera moves and lighting. Radius is in image heights at the optical axis.
// Camera-relative coordinates point into the frame along +z. All light vectors point at the Sun.
struct World {
    float2 center;
    float radius, focal, bank, tilt, spin;
    float3 light;
};
World path(int k,float u) {
    float t=u*u*(3.-2.*u);
    switch(k) {
    case 6: // The Sun emerges from behind the cratered limb.
        return {float2(.27+.39*t,-.068+.13*u),.43+.82*u*u,.68,.12+.27*t,-.06,.09-.17*u,float3(-1,.28,2.85-3.48*t)};
    case 7: // Drop out of Venusian cloud cover, turn to see a sickle.
        return {float2(-.75+.51*t,-1.16+1.22*t),1.64-1.30*t,.55,-.43+.22*u,.17,.65+.145*u,float3(.95,.35,-.57+1.71*u)};
    case 8: // Valles Marineris, about 14 degrees south of the equator
        return {float2(.44-.48*u,-.042+.027*u),.355+.22*u+3.9*pow(u,5.),.46-.27*t,.31-.37*u,.075+.076*t,-.299+.080*u,float3(-.74,.42,-.6-.51*u)};
    case 9: // Follow the southern equatorial belt to the Great Red Spot
        return {float2(-.49+.495*t,.14-.14*t),.5+.29*u+5.25*pow(u,4.2),.4-.29*t,-.27+.36*t,.14+.223*t,-.231+.098*t,float3(.86,.24,-.58-.52*t)};
    case 10: // Saturn, down to the ice
        return {float2(.16-.77*u*u,.083-.18*u),.261+.66*pow(u,2.8),.51,-.47+.55*u,.34-.335*t,-.155+.24*u,float3(.82,.60,-.75+.44*u)};
    case 11:
        return {float2(-.63+.76*u,.02+.065*u),.66-.375*t,.58,1.13+.48*t,.25+.19*t,-.13+.07*u,float3(.82,.14,.45-.75*u)};
    case 12:
        return {float2(.37-.52*t,-.02-.03*t-2.28*pow(u,3.5)),.276+.26*t+2.12*pow(u,3.5),.49,.53-.62*t,.16,.15-.31*u,float3(-.62,.42,-.73+.9*t)};
    default: // Keep the Earth north-up under the Moon's horizon before the push in.
        float age=saturate((u-144.7)/16.);
        float a=smoothstep(156.,174.,u);
        float size=.106+.076*age+.295*a+1.01*a*a*a;
        float2 center=float2(.27-.2*age-.47*a*a,.066+.018*age-.13*a-.74*a*a*a);
        float focus=mix(.01659/(.106+.076*age),.33,a);
        return {center,size,focus,-.17+.25*a,.18-.08*a,.035+.009*age+.198*a,float3(-.67,.40,-.86+1.19*a*a)};
    }
}
float3 orient(float3 n,World w){
    n.xy=rot(n.xy,w.bank);n.yz=rot(n.yz,-w.tilt);return n;
}
float3 albedo(Map m,float3 n,float phase,float lod) {
    return m.sample(wrap,sphereUV(n,phase),level(lod)).rgb;
}
float3 starGlare(float2 p,float u,Atlas m,Volume vol){
    World w=path(6,u);
    float2 c=w.center+float2(-.963,.269)*(.194+1.88*u*u+.55*u);
    float2 q=p-c;
    float size=.031;
    float r=length(q)/size;
    float3 light=float3(1.,.44,.12);
    float3 sun=light*(.68*exp(-abs(r-1.)*4.)+.09/(.12+r*r));
    if(r<1.){
        float3 n=float3(q/size,-sqrt(max(0.,1.-r*r)));
        float3 tex=albedo(m[13],n,.15+.029*u,0.);
        float fire=fbm(vol,16.*n+float3(0,0,u),6);
        sun+=float3(1.,.49,.14)*(.34+3.05*tex.g*tex.g)*(.67+.48*abs(n.z))*(1.+fire);
    }
    if(r>.94&&r<1.8) {
        float flare=fbm(vol,float3(q/size*4.,.33*u),5);
        sun+=light*exp(-abs(r-1.)*12.)*exp2(6.*flare);
    }
    return sun;
}
float3 terrestrial(Atlas m,Volume vol,float3 n,float3 d,float3 l,float mu,float incidence,World w,float lod,float u){
    float2 uv=sphereUV(n,w.spin);
    float water=m[3].sample(wrap,uv,level(lod)).r;
    float3 base=m[0].sample(wrap,uv,level(lod)).rgb;
    float3 land=linearize(base)*float3(1.18,1.17,.88);
    land=mix(land,float3(.001,.015,.050)+linearize(base)*.3,water);
    float3 lights=m[2].sample(wrap,uv,level(lod)).rgb;
    float2 wind=float2(.00013*(u-144.),0);
    float cloud=m[1].sample(wrap,uv+wind,level(lod)).r;
    float shade=m[1].sample(wrap,sphereUV(normalize(n+.0026*l/max(.13,mu)),w.spin)+wind,level(lod)).r;
    float3 V=normalize(l-d);
    float glint=pow(saturate(dot(n,V)),98.)*.44+pow(saturate(dot(n,V)),480.)*1.8;
    float3 reflected=land*(1.-.66*shade)+water*glint*float3(1.,.84,.68);
    float airMass=pow(1.-incidence,3.5);
    float3 haze=float3(.083,.30,.63)*airMass;
    float3 blue=float3(.012,.047,.118);
    float coverage=saturate(pow(cloud,1.38)*1.23);
    float3 day=mix(reflected,float3(.93,.961,1.)*(.72+cloud*.3),coverage);
    float3 sun=mix(float3(1.37,.44,.12),float3(1.,.995,.98),smoothstep(-.09,.19,mu));
    day=(day+blue*.31)*sun*1.17*pow(max(0.,mu+.058),.74);
    float3 night=linearize(lights)*float3(3.5,2.1,.91)*smoothstep(.022,.16,lights.r);
    night*=1.-smoothstep(-.17,.018,mu);
    return day+night*(1.-.66*coverage)+haze*smoothstep(-.25,.32,mu);
}
// Ring color is premultiplied in the loader. Shadow rays reuse the same radial profile.
float4 rings(Map ring,int k,float radius,float lod) {
    if(k==11){
        float opacity=.36*exp(-sq((radius-2.02)*245.))+.17*exp(-sq((radius-1.83)*280.))
            +.21*exp(-sq((radius-1.92)*257.))+.08*exp(-sq((radius-1.65)*246.));
        return float4(float3(.33,.46,.49)*opacity,opacity);
    }
    return ring.sample(black,float2((radius-1.16)/1.18,.5),level(lod));
}
float3 planet(int k,float u,float2 p,float px,Atlas m,Volume vol,float3 bg){
    World w=path(k,u);
    float3 l=orient(normalize(w.light),w);
    float2 q=p-w.center;
    float3 d=orient(ray(q,w.focal),w);
    float D=sqrt(1.+1./sq(w.radius*w.focal));
    float3 ro=orient(float3(0,0,-D),w);
    float flatten=k==9?1.07:k==10?1.108:k==11?1.023:k==12?1.017:1.;
    float3 scale=float3(1,flatten,1);
    float3 eye=scale*ro,dir=normalize(scale*d);
    float b=-dot(eye,dir);
    float impact=length(cross(eye,dir));
    float delta=(impact-1.)*w.radius;
    float hit=1e5;
    float3 sum=bg;
    float3 air=0;
    if(k==7)air=float3(.97,.62,.31);
    if(k==8)air=float3(.43,.225,.13);
    if(k==9||k==10)air=float3(.16,.13,.1);
    if(k==11||k==12)air=float3(.13,.39,.51);
    if(k>=14)air=float3(.074,.35,.91);
    float thickness=k==7?.016:k>=14?.007:.009;
    float haze=exp(-abs(impact-1.)/thickness);
    if(b>0.&&impact<1.){
        hit=(b-sqrt(max(0.,1.-impact*impact)))/length(scale*d);
        float3 n=normalize((ro+d*hit)*scale);
        float3 norm=normalize(n*scale);
        float mu=dot(norm,l);
        float facing=saturate(-dot(norm,d));
        int index=k==6?5:k==7?6:k==8?7:k==9?8:k==10?9:k==11?11:k==12?12:0;
        Map map=m[index];
        float lod=max(0.,log2(float(map.get_width())*px*hit*w.focal/(5.8*max(.24,facing))));
        float3 base=albedo(map,n,w.spin,lod);
        float relief=0;
        if(k==6||k==8){
            float3 shifted=normalize(n+.0012*l);
            relief=(base.r-albedo(map,shifted,w.spin,lod).r)*.74;
            mu+=relief*(1.-smoothstep(.18,.68,mu))*smoothstep(-.155,.0,mu);
            if(k==6)base*=float3(1.21,1.16,1.08);
            else base=mix(base,ONE*lum(base),.17)*float3(1.06,.99,.975);
        }
        if(k==7){
            float3 wisp=n*float3(19.,43.,22.)+float3(2.*u,0,0);
            float eddy=fbm(vol,wisp*.24,5);
            float cloud=fbm(vol,wisp+eddy*4.,6);
            base=mix(float3(.89,.795,.60),base,.69)+float3(.15,.23,.31)*(cloud+eddy);
        }
        if(k==9){
            float3 q=n*float3(41.,186.,45.);
            float storm=fbm(vol,q*.72,4);
            float cloud=fbm(vol,q*2.9+storm*3.+float3(u*.74,0,0),5);
            base=(base*float3(1.02,1.,.99)+.12*(cloud+storm))*(1.04-.1*lum(base));
        }
        if(k==10)base=mix(base,ONE*lum(base),.12)*1.12;
        if(k==11||k==12){
            float3 jet=float3(8.*n.x+u*3.2,n.y*126.,n.z*3.);
            float stripe=fbm(vol,jet,4);
            float a=k==11?.93+.15*smoothstep(.5,.91,abs(n.y)):.37+1.23*lum(base);
            base=(a+.1*stripe)*(k==11?float3(.54,.83,.87):float3(.39,.68,.84));
            if(k==12){
                float change=fbm(vol,jet*.42,5);
                float methane=fbm(vol,jet*float3(3.3,4.7,6.5)+float3(4.6*u,change*3.7,0.),5);
                float cloud=smoothstep(.22,.68,methane+stripe*.37)*smoothstep(-.05,.22,change);
                base+=.54*float3(.97,.98,1.)*cloud;
            }
        }
        float3 surface=linearize(base)*pow(max(0.,mu),k==6?.66:.79)*1.07;
        if(k==12 && mu>-.12){
            // Lofted methane ice. Offset the radii, phase speeds across
            // three visible decks.
            for(int i=1;i<=3;i++){
                float h=float(i)*.0022;
                float dist=b-sqrt(max(0.,sq(1.+h)-impact*impact));
                float3 high=normalize(eye+dir*dist);
                float3 cell=high;
                cell.xz=rot(cell.xz,(.94+.115*i)*u);
                float cirrus=fbm(vol,cell*float3(11.,34.,12.),5);
                float3 turbulence=cell*float3(36.,423.,48.)+float3(i*1.51,cirrus*4.,0.);
                float wisp=fbm(vol,turbulence,5);
                float a=smoothstep(.165,.57,cirrus*1.29+.69*wisp);
                float3 ice=float3(.72,.89,.96)*pow(max(0.,mu+.1),.73);
                surface=mix(surface,ice,a*.66*smoothstep(-.105,.14,mu));
            }
        }
        if(k>=14)surface=terrestrial(m,vol,n,d,l,mu,facing,w,lod,u);
        if(k==10 && n.y*l.y<0.){
            float3 intercept=n/scale-(n.y/flatten)/l.y*l;
            float shadow=rings(m[10],k,length(intercept),lod+1.).a;
            surface*=1.-.9*shadow;
        }
        if(k<14) surface+=linearize(base)*.0025+air*pow(1.-facing,3.)*.33*smoothstep(-.2,.52,mu);
        sum=mix(bg,surface,smoothstep(0.,px*.84,-delta));
    }
    float scatter=smoothstep(-.28,.54,dot(normalize(ro+b*dir/scale),l));
    sum+=air*haze*scatter*(k>=14?.64:.28);
    if(k==10||k==11){
        float t=-ro.y/d.y;
        if(t>0.&&t<hit){
            float3 x=ro+d*t;
            float r=length(x);
            if(r<2.37&&r>1.12){
                float lod=max(0.,log2(3000.*px*t*w.focal/max(.26,abs(d.y))));
                float4 dust=rings(m[10],k,r,lod);
                float shadow=dot(x,l)<0.?smoothstep(.955,1.012,length(cross(x,l))):1.;
                float I=(.052+.98*shadow)*(.29+.76*pow(abs(l.y),.55));
                sum=sum*(1.-dust.a)+dust.rgb*I;
            }
        }
    }
    return sum;
}
float3 lunarOrbit(float3 bg,Atlas m,Volume v,float2 p,float u,float px){
    World w=path(14,u);
    // Orbit a sphere from an altitude of about 80 km. The local vertical
    // turns relative to the distant Earth by the arc travelled.
    float theta=acos(1./1.046);
    u=(u-144.7)/14.5;
    float track=.107*u;
    float height=.515-.94*u-.25*pow(max(u,0.),8.);
    float2 q=rot(p,.086-.074*u)-float2(0,height);
    float3 d=ray(q,w.focal);d.yz=rot(d.yz,theta);
    float3 eye=float3(0,1.046,0);
    float b=-dot(eye,d);
    float det=1.-dot(eye,eye)+b*b;
    if(det<=0.||b<0.)return bg;
    float t=b-sqrt(det);
    float3 x=normalize(eye+t*d);
    x.yz=rot(x.yz,track+.98);
    float2 uv=sphereUV(x,-.212);
    float3 a=m[4].sample(wrap,uv,level(0)).rgb;
    float3 l=normalize(float3(-.87,.13,-.26));l.yz=rot(l.yz,.98+track);
    float slope=0.;
    float3 g=x*930.;
    for(int j=0;j<5;j++){
        float amplitude=.16-.017*j;
        slope+=amplitude*(n3(v,g)-n3(v,g+l*.55));
        g=g*2.03+5.;
    }
    float albedoEdge=a.r-m[4].sample(wrap,uv+float2(-.00014,-.00008),level(0)).r;
    // Resolve sub-texel relief on the Moon: nested impact bowls with raised
    // outer ridges, low-angle light and occlusion from the sunward rim.
    float sun=dot(l,x)+.95*albedoEdge+slope;
    float2 terrain=float2(x.x,atan2(x.y,x.z));
    float2 light=normalize(float2(l.x,-.29));
    float occlusion=1.;
    for(int i=0;i<5;i++) {
        float2 grid=(terrain+.00086*fbm(v,x*93.,4))*(24.*pow(2.68,float(i)))+12.27*i;
        float3 key=hash3(float3(floor(grid),i+47));
        float radius=.02+.183*key.z*key.z;
        float2 q=(fract(grid)-.5-.21*(key.xy-.5))/radius;
        float r=length(q);
        float relief=smoothstep(.70,.94,key.z)*(1.-smoothstep(2.5,5.,float(i)))*(.53+.45*key.x);
        float g=dot(q,light);
        float lip=exp(-sq((r-1.)*5.));
        float floorShade=1.-smoothstep(.73,1.,r);
        float rimShade=-.53*g*floorShade+.4*g*lip;
        sun+=relief*rimShade;
        float contact=smoothstep(.53,1.,r)*lip;
        occlusion*=1.-.84*relief*floorShade*smoothstep(-.14,.46,g);
        a*=1.+.10*contact*relief;
    }
    return float3(.90,.89,.88)*linearize(a)*(.018+1.56*saturate(sun+.092)*occlusion);

}
// Near-field ice, seen at a grazing angle while descending toward the plane.
// Each seeded stratum has its own depth, projected velocity and size distribution.
float3 ice(float3 bg,float2 p,float u,float px,Volume vol){
    float t=smoothstep(.385,.874,u);
    World saturn=path(10,u);
    float2 q=rot(p-saturn.center,saturn.bank)-float2(0.,-.065*(1.-t)+.016);
    float3 d=ray(q,1.);
    float3 eye=float3(1.45*u,-.86+.84*t,u*11.);
    if(t<.01)return bg;
    float3 light=normalize(float3(.88,.41,-.24));
    for(int i=16;i>=0;i--){
        float z=floor(eye.z)+i+1;
        float depth=z-eye.z;
        float scale=2.6;
        float2 coord=(eye.xy+d.xy/d.z*depth)*scale;
        float3 key=hash3(float3(floor(coord),z+16.));
        float2 center=.22+.56*key.xy;
        float h=(floor(coord.y)+center.y)/scale;
        float size=.011+.164*pow(key.z,8.f);
        float2 v=(fract(coord)-center)/size;
        float a=t*t*exp(-abs(h)*6.15)*smoothstep(.16,.52,depth)*(1.-smoothstep(8.,17.,depth));
        if(a<.01||dot(v,v)>2.3)continue;
        float2 r=rot(v,6.28*key.x+u*3.*(key.y-.5));
        r.y*=1.4;
        float detail=fbm(vol,float3(r*3.+key.xy*12.,key.z*11.),4);
        float r2=dot(r,r)+.74*detail;
        float aa=clamp(px*depth*scale/size,.08,1.);
        float3 n=normalize(float3(v+detail,sqrt(max(.02,1.-r2))*-1.));
        float3 color=float3(.78,.83,.9)*(.019+pow(saturate(dot(n,light)+detail),1.28))*(.65+key.z);
        bg=mix(bg,color,saturate(2.7*a)*(1.-smoothstep(1.-aa,1.+aa,r2)));
    }
    return bg;
}
float3 worlds(int k,float u,float2 p,float px,Atlas m,Volume v){
    if(k>=14){
        if(u>172.)return 0;
        float3 space=sky(m,ray(p,.47),2.26+.003*(u-145.),.32)*.009;
        float3 earth=planet(14,u,p,px,m,v,space);
        return u<161.?lunarOrbit(earth,m,v,p,u,px):earth;
    }
    float3 bg=sky(m,ray(p,.85),1.25+.21*(k-6)+.125*u,.25+.07*k)*.024;
    if(k==6) bg+=starGlare(p,u,m,v);
    if(k==13){
        float2 c=float2(.14-.08*u,.045+.02*u);
        return sky(m,ray(p,1.),2.31+.17*u,-.41)*.13+halo(p-c,.002+.002*u,float3(.85,.92,1.),1.52);
    }

    float3 main=planet(k,u,p,px,m,v,bg);
    if(k==10)main=ice(main,p,u,px,v);
    if(k==6){
        World w=path(6,u);
        float2 c=w.center+float2(-.963,.269)*(.194+1.88*u*u+.55*u);
        float glint=smoothstep(-.036,.012,length(c-w.center)-w.radius);
        main+=halo(p-c,.024,float3(1.,.73,.44),glint*1.32);
    }

    return main;
}

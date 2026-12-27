// Local tangent coordinates on a rotating sphere. A bundle of nested magnetic
// arches carries luminous knots of gas up one foot and down the other.
float magneticArc(float2 z,float radius,float height,float age,float seed,Volume v){
    float2 q=z/float2(radius,height);
    if(abs(q.x)>1.73 || q.y>1.46 || q.y<-.05)return 0.;
    float3 pos=float3(q,seed)*float3(4.2,2.9,3.);
    q.x-=q.y*(.42*sin(seed*11.+age*2.)+.34*fbm(v,pos+age,3));
    q.y+=.1*fbm(v,pos*2.+age*.4,4);
    float a=atan2(q.y,q.x);
    float r=length(q)+.19*fbm(v,pos*.84+float3(age,0,-age),4);
    float density=0.;
    for(int k=0;k<3;k++){
        float f=float(k);
        float t=age*(2.6+f*.45)+seed;
        float w=1.-f*.173+.049*sin(a*2.3+t*1.33+f)+.035*sin(a*5.+f*3.+seed);
        float az=a-t;
        float tube=(r-w)*14.;
        float bundles=fbm(v,float3(3.7*tube,2.45*az,seed*5.+f*16.),4);
        float fine=n3(v,float3(19.*tube,5.*az,seed+f*29.));
        float condensate=fbm(v,float3(.92*tube,4.2*a-age*4.8,seed+f),4);
        density+=exp(-1.38*tube*tube)*exp2(7.45*bundles+1.44*fine+6.0*condensate-3.18);
    }
    return (density+.019*exp(-sq((r-.8)*3.)))*smoothstep(-.05,.02,q.y);
}
float3 photosphere(float2 p,float u,float px,Atlas m,Volume v){
    float push=smoothstep(.07,.84,u);
    float r=.072+2.93*push;
    float2 center=float2(-.105+.25*push,-.02-r+.072-.15*push);
    float2 q=rot((p-center)/r,.0);
    float theta=atan2(q.x,q.y);
    float rad=length(q);
    float h=rad-1.;
    float longitude=theta-.53+1.08*u;
    float time=1.4*u;
    float3 z=float3(40.*cos(longitude),40.*sin(longitude),time);
    float jets=fbm(v,z+float3(0,0,h*24.),6);
    float fringe=h+.005*jets;
    float3 flame=float3(1.,.175,.019);
    float3 sun=flame*(.073*exp(-7.*abs(h))+.32*exp(-46.*abs(h)))*exp2(jets*2.);
    if(h<.12){
        // An orthographic long lens reveals a rolling, foreshortened granular surface.
        float3 n=float3(q,-sqrt(max(0.,1.-dot(q,q))));
        n.xy=rot(n.xy,.53-1.08*u); n.yz=rot(n.yz,.93);
        n=normalize(n);
        float2 uv=sphereUV(n,.25);
        float3 flow=n*56.+float3(2.3,-1.2,.9)*time;
        float moving=fbm(v,flow,6);
        float cell=fbm(v,n*530.+float3(3.*time,moving*3.,0.),4);
        float3 tex=m[13].sample(wrap,uv,level(0)).rgb;
        float flameFront=1.-smoothstep(-.002,.002,fringe);
        float detail=moving+cell*.57+.9*(tex.g-.47);
        float emission=(.50+.6*saturate(-h*5.))*exp2(detail*2.4);
        float3 c=mix(float3(1.,.12,.011),float3(1.14,.51,.096),smoothstep(.2,2.,emission));
        sun+=flameFront*c*emission;
        sun+=float3(1.,.3,.06)*.78*exp(-105.*abs(fringe))*exp2(jets*4.9);
    }
    // Integrate compact flux bundles at several longitudes and heights.
    if(h>-.027 && h<.41 && q.y>.06){
        float arches=.67*magneticArc(float2(longitude+.216,h),.063,.079,time,4.6,v)
                +.64*magneticArc(float2(longitude-.53,h),.09,.05,time,6.9,v)
                +.65*magneticArc(float2(longitude-.194,h),.07,.126,time,6.44,v);
        for(int j=0;j<11;j++){
            float3 seed=hash3(float3(float(j+4),5.,2.1));
            float width=j==5?.165:.003+.061*sq(seed.x);
            float pos=j==5?.109:(float(j)-5.)*.235+seed.z*.182;
            float elevation=j==5?.215+.02*sin(u*6.):width*(.31+seed.y*1.16);
            float x=longitude-pos+.018*sin(4.*time+seed.y*7.);
            arches+=magneticArc(float2(x,h+.003),width,elevation,time,seed.x*12.,v);
        }
        float3 f=float3(620.*cos(longitude),620.*sin(longitude),h*46.+time*1.8);
        float thin=fbm(v,f+2.6*jets,5);
        float threads=exp(-max(h,0.)*62.)*exp2(10.*thin+jets*5.-3.8);
        sun+=float3(1.43,.206,.025)*(arches+threads);
    }
    float flares=1.-smoothstep(.035,.155,u);
    return sun+flares*halo(p-center,.027,float3(1.,.58,.2),.96);
}

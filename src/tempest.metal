// Differential rotation in an oblate storm, with turbulent eddies along
// the shear layer. Viewpoints follow the outside lane of the anticyclone.
float2 jovianField(float2 q,float u,Volume v) {
    q.y*=1.27;
    float r=length(q);
    float ang=atan2(q.y,q.x);
    float dr=fbm(v,float3(2.8*q,3.7),4);
    float edge=r+.19*dr;
    float a=ang-(.47+1.33*u)/(.35+edge*edge)+.57*edge-.37*dr;
    q=float2(cos(a),sin(a))*r;
    return q;
}
float4 weather(float3 x,float u,Volume v) {
    float2 q=jovianField(x.xz,u,v);
    float3 z=float3(q,x.y*.54);
    float b=fbm(v,z*3.53+2.72,4);
    float h=fbm(v,z*5.51+float3(2.9*b,-2.1*b,0),4);
    float edge=length(q)+.25*b+.11*h+.062*sin(atan2(q.y,q.x)*3.+b);
    float billow=fbm(v,x*39.3+float3(2.85*h,.27*u,1.9*b),4);
    float tint=smoothstep(.71,1.13,edge+.32*h+.21*billow);
    float rim=exp(-sq((edge-.98)*8.1));
    float height=.12*rim+.227*h+.137*billow+.12*b;
    return float4(height,tint,h+billow*.67,rim);
}
float3 tempest(float2 p,float u,float px,Atlas m,Volume v) {
    float t=smoothstep(.03,1.,u);
    float3 eye=float3(.02+.76*t,1.54-1.36*t,-.29-.32*t);
    float3 d=ray(rot(p,-.08+.43*u-.58*t*t),1.31);
    d.yz=rot(d.yz,1.39-1.045*t);
    d.xz=rot(d.xz,-.04+.47*t);
    float3 sun=normalize(float3(.91,.29,.43));
    float3 mist=mix(float3(.87,.62,.43),float3(.31,.185,.128),smoothstep(-.14,.26,d.y));
    mist*=.65+.49*pow(saturate(dot(d,sun)),6.);
    float start=max(.0,eye.y-.244)/max(.055,-d.y);
    float3 sum=0;
    float trans=1.;
    float step=.0107/max(.27,-d.y);
    start+=hash(p*1344.)*step;
    for(int i=0;i<47;i++){
        float dist=start+i*step;
        float3 x=eye+dist*d;
        if(dist>4.4)break;
        float4 w=weather(x,u,v);
        float density=smoothstep(-.029,.043,w.x-x.y);
        if(density<.003)continue;
        float far=weather(x+sun*.109,u,v).x;
        float near=weather(x+sun*.027,u,v).x;
        float light=saturate(.75-2.65*(far-x.y)-10.5*(near-x.y));
        float3 pigment=mix(float3(.52,.119,.036),float3(.79,.614,.49),w.y);
        pigment=mix(pigment,float3(.83,.71,.56),w.w*.44);
        float micro=fbm(v,x*162.+float3(w.z,0,u),4);
        float3 cloud=pigment*(.121+1.08*light)*exp2(1.62*w.z+.84*micro);
        float3 c=mix(mist,cloud,exp(-.119*max(0.,dist-.35)-1.16*max(0.,dist-2.13)));
        float alpha=(1.-exp(-density*step*73.))*(1.-smoothstep(2.45,4.4,dist));
        sum+=trans*alpha*c;trans*=1.-alpha;
        if(trans<.022)break;
    }
    return sum+mist*trans;
}

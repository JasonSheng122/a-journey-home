// Fly between the spurs of a Martian chasma. Horizontal distance and
// elevation share the same coordinate system. Slope fields guide erosion.
float valleyAxis(float z){return 1.3*sin(.53*z)+1.08*cos(.87*z)+1.75*cos(.28*z);}
float groundM(float2 q,Volume v,int oct=5){
    float x=q.x-valleyAxis(q.y);
    float margin=abs(x);
    float3 a=float3(q*.32,1.1);
    float erosion=fbm(v,a,4);
    float r=0., weight=.55;
    a=float3(q*.84+float2(0,erosion),3.74);
    for(int i=0;i<oct;i++){
        float n=n3(v,a)-.5;
        r+=weight*(.33*n+.96*(.18-abs(n)));
        a=2.091*a.yzx+float3(8.56,-3.2,1.1);
        weight*=.525;
    }
    float d=margin+2.84*erosion+1.75*r;
    float high=smoothstep(.62,5.1,d);
    float cliff=smoothstep(3.58,4.68,d);
    return .13*erosion+.13*r+(1.83*high+.82*cliff)*(1.+.143*erosion)+r*(.23+high*.57);
}
float3 canyon(float2 p,float u,float px,Atlas m,Volume v){
    float z=-3.5+13.*u;
    float e=smoothstep(.0,.88,u);
    float3 eye=float3(valleyAxis(z)+1.04*cos(5.3*u),4.26-3.50*e,z);
    float3 d=ray(rot(p,.15*cos(7.3*u)),1.03);
    d.yz=rot(d.yz,.941-.942*smoothstep(.0,.61,u));
    d.xz=rot(d.xz,-.27*(valleyAxis(z+2.4)-eye.x));
    float3 L=normalize(float3(-.87,.49,.40));
    float sig=saturate(dot(d,L));
    float3 mist=mix(float3(.968,.495,.284),float3(.57,.245,.121),smoothstep(0.,.48,d.y))*.87;
    mist+=float3(.71,.49,.26)*pow(sig,8.);
    float t=.018,prior=.0;
    bool hit=false;
    for(int i=0;i<182;i++){
        float3 pos=eye+d*t;
        if(t>33. || (pos.y>4.33&&d.y>0.))break;
        float h=pos.y-groundM(pos.xz,v);
        if(h<.0){hit=true;break;}
        prior=t;t+=max(.014+.0035*t,h*.283);
    }
    if(!hit)return mist;
    for(int i=0;i<7;i++){
        float x=.5*(t+prior);
        float3 s=eye+x*d;
        if(s.y<groundM(s.xz,v))t=x;
        else prior=x;
    }
    float3 x=eye+t*d;
    float eps=max(.003,t*px);
    float2 b=float2(eps,.0);
    float3 N=normalize(float3(groundM(x.xz-b.xy,v,7)-groundM(x.xz+b.xy,v,7),
                   2.*eps,groundM(x.xz-b.yx,v,7)-groundM(x.xz+b.yx,v,7)));
    float shadow=1.,step=.05;
    for(int j=0;j<12;j++){
        float3 g=x+L*step;
        shadow=min(shadow,saturate(.85+6.*(g.y-groundM(g.xz,v,4))/step));
        step*=1.54;
    }
    float layer=x.y+.115*fbm(v,x*.79,4);
    float strata=fbm(v,float3(2.,2.1,layer*53.),5);
    float rock=fbm(v,x*11.,5)+fbm(v,x*88.,4)*.61+strata*(1.-N.y);
    float3 base=mix(float3(.38,.116,.047),float3(.63,.245,.123),saturate(.81*N.y+.25*strata));
    float3 col=base*(float3(.114,.157,.226)*(.47+.53*N.y)+1.12*saturate(dot(N,L))*shadow)*exp2(rock*1.6);
    return mix(col,mist,1.-exp(-.059*t));
}

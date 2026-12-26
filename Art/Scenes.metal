#include <metal_stdlib>
using namespace metal;
float hash(float2 p){
 float3 a=fract(p.xyx*float3(.1031,.1030,.0973));
 a+=dot(a,a.yzx+33.33);
 return fract((a.x+a.y)*a.z);
}
float noise(float2 p) {
 float2 i=floor(p), f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+float2(1,0)),f.x),mix(hash(i+float2(0,1)),hash(i+1),f.x),f.y);
}
float fbm(float2 p, int n=6){
 float amp=.5,v=0;
 for(int j=0;j<n;j++){
  v+=amp*noise(p);
  p=float2(1.63*p.x+1.24*p.y,-1.24*p.x+1.63*p.y)+7.61;
  amp*=.493;
 }
 return v;
}
float stars(float2 p,float t,float grid) {
 p=p*grid;
 float2 q=floor(p);
 float h=hash(q);
 float d=length(fract(p)-.15-.70*float2(hash(q-163.),hash(q+196.)))*900/grid;
 return smoothstep(.958,1.,h)*(.80+.20*sin(435.*h+2.*t))*(exp(-2.*d*d)+.14*exp(-.30*d*d));
}
float3 sky(float2 uv,float t,bool night){
 float x=uv.x, y=uv.y;
 float2 cycle=float2(cos(t),sin(t));
 float3 c;
 if(night){
  float d=length(uv-float2(.34,.27));
  c=mix(float3(.023,.044,.143),float3(.10,.68,.76),exp(-4.2*y));
  float st=stars(uv,t,139.)+.45*stars(uv+.67,t,275.);
  c+=float3(.16,.22,.45)*pow(fbm(uv*float2(3,7)+1.),2.);
  c+=st*float3(.84,.96,1.)*smoothstep(.03,.25,y);
  for(int k=0;k<3;k++){
    float s=x+.7*k+.065*sin(5.*x+t+2.4*k)+.035*cycle.y;
    float w=s-y*(.4+.12*cos(4.*s))+.055*sin(8.*y+3.*s+t);
    float h=.212+.083*k+.091*sin(5.*w+2.9*k+.45*sin(t))+.05*sin(9*w+2*k+.4*cos(t))+.05*sin(3.*x+t);
    float a=y-h;
    float n=fbm(float2(w*5,3.+k+.2*sin(t)),5);
    float ray=.6+.35*noise(float2(115.*w+2.*sin(t),7.+k))+.1*noise(float2(530.*w,5.+k));
    float e=exp(-6.*abs(a))*smoothstep(-.065,.045,a)*(.3+1.2*n)*ray;
    float3 col=mix(float3(.04,.95,.72),float3(.35,.17,.9),smoothstep(-.06,.22,a)+.11*sin(10*w));
    c+=e*col*(.77+.34*sin(8.*w+k+t));
  }
  c+=float3(.34,.45,.70)*exp(-17.*d);
  c=mix(c,float3(.94,1.,1.),1.-smoothstep(.028,.029,d));
 }else{
  float d=length(uv-float2(.19,.199+.012*cycle.y));
  float glow=exp(-3.8*d);
  c=mix(float3(.99,.24,.27),float3(.17,.082,.33),smoothstep(.08,.63,y));
  c+=float3(.56,.49,.063)*glow+float3(.04,.22,.145)*exp(-9.*y);
  float n=fbm(uv*float2(2.2,13.)+float2(.25,.2)+.18*cycle);
  float clouds=smoothstep(.45,.74,n+.03*sin(x*20.))*smoothstep(.01,.3,y);
  c=mix(c,float3(.96,.50,.46)+.4*glow,clouds*.68);
  c+=float3(.16,.17,.12)*exp(-9.*d);
  c=mix(c,float3(1.,.966,.733),1.-smoothstep(.074,.075,d));
 }
 return c;
}
float3 mountains(float2 uv, float3 skyColor,bool night) {
 float x=uv.x,y=uv.y;
 float3 c=skyColor;
 for(int j=0;j<6;j++){
  float f=float(j);
  float side=pow(saturate(abs(x-(night?.10:.18))*.94),1.1);
  float u=x+.245*f-6.215;
  float n=fbm(float2(u*(4.+.49*f),10.57*f+32.),9)-.5;
  float h=(.127-f*.028)+(.18+.026*f)*side+.164*n+.041*cos(7.*x-2.2*f);
  if(j>=3) h+=.016*hash(float2(floor(x*800),f))*smoothstep(.05,.52,side);
  h=max(h,.004+.002*(5-f));
  float z=f*.20;
  float3 farcolor=night?float3(.127,.356,.542):float3(.82,.238,.266);
  float3 nearcolor=night?float3(.007,.021,.058):float3(.076,.043,.126);
  float3 rock=mix(nearcolor,farcolor,pow(max(0.00001,1.-z),1.9));
  float light=exp(-abs(x-(night?.34:.19))*3.5);
  rock+=(night?float3(.18,.34,.43):float3(.53,.38,.24))*light*pow(max(0.00001,1.-z),2.);
  float mist=exp(-y*(12.+f*3.));
  rock+=mist*(1.-z)*(night?float3(.18,.42,.44):float3(.42,.245,.17));
  if(y<h && j<3 && night) {
    float rough=fbm(float2(x*58+y*23,y*19),4);
    rock+=float3(.09,.14,.17)*smoothstep(.24,.35,y+rough*.13-z*.05)*smoothstep(.37,.62,rough);
  }
  c=mix(c,rock,1.-smoothstep(h-.0006,h+.0006,y));
 }
 return c;
}
float3 lake(float2 p,float t,bool night){
 p.y+=.181;
 float depth=max(-p.y,0.);
 float2 cycle=float2(cos(t),sin(t));
 float2 uv=float2(p.x,abs(p.y));
 float ripples=0;
 if(depth>0.){
   float2 water=p*float2(14,276)/(1.+5.*depth);
   ripples=noise(water+cycle*1.3)+.48*noise(water*2.7+2.*cycle.yx)+.29*noise(water*5.+cycle*3.)-.87;
   uv.y+=ripples*(.012+.25*depth);
   uv.x+=.013*ripples;
 }
 float3 c=mountains(uv,sky(uv,t,night),night);
 if(depth>0.){
  c*=(night?float3(.64,.74,.85):float3(.99,.68,.63))*(.94-.88*depth);
  c+=float3(.03,.05,.12)*(.55+ripples);
  float x=abs(p.x-(night?.34:.19))+.02*ripples;
  float s=exp(-x/(.014+.20*depth))*smoothstep(.13,.5,ripples);
  c+=s*(night?float3(.5,.92,1.):float3(1.85,.79,.31));
 }
 return c;
}
float3 silk(float2 p,float t){
 float2 uv=p;
 float3 c=float3(.055,.015,.126);
 uv.y-=.24*sin(p.x*3.1+.34*sin(t))-.14;
 float3 ca=float3(.21,.065,.63),cb=float3(1.,.20,.51),cc=float3(1.,.78,.48);
 for(int i=0;i<8;i++){
  float k=float(i);
  float x=p.x-.12*cos(t+.5*k);
  float ht=.075*k-.22+.251*sin(2.82*x+t*.0+.4*sin(t+.37*k)+k*.60)+.10*sin(4.6*x+.7*cos(t)-.43*k);
  float y=uv.y+ht;
  float d=abs(y);
  float3 hue=mix(ca,cb,.5+.5*sin(k*.9+p.x*3.+sin(t)));
  float v=.26+.73*pow(.5+.5*cos(x*4.7-.64*k+t),2.);
  float3 body=hue*(.16+.79*v*exp(-6.*d));
  body+=mix(cb,cc,.5+.5*sin(k+.9))*exp(-20.*d)*v;
  body+=float3(.24,.27,.46)*exp(-390.*d);
  body+=(.024+.019*cos(d*425.))*hue*exp(-8*d);
  c=mix(c,body,1.-smoothstep(-.001,.001,y));
  c+=.18*exp(-22.*d)*hue;
 }
 return c;
}
float3 orbit(float2 p,float t){
 float ang=-.32;
 float2 uv=float2(cos(ang)*p.x+sin(ang)*p.y,cos(ang)*p.y-sin(ang)*p.x);
 float2 q=uv-float2(.16,-.015);
 float d=length(q);
 float3 c=float3(.015,.025,.068);
 c+=float3(.21,.13,.068)*pow(fbm(uv*6.),2.);
 c+=(stars(uv,t,119.)+.4*stars(uv,t,287.))*float3(.91,.96,1.);
 float lit=.57+.42*sin(atan2(q.y,q.x)-.61+.19*cos(t));
 float r=.282;
 float3 tint=float3(1.,.45,.147);
 c+=tint*(1.2*exp(-48.*abs(d-r))+.42*exp(-6.*abs(d-r)))*lit*lit;
 if(d<r){
   float3 n=float3(q,sqrt(r*r-d*d))/r;
   float a=atan2(n.x,n.z)+t;
   float g=fbm(float2(cos(a)*6.+sin(a)*2.,n.y*34.+.56*sin(a)),7);
   float diffuse=saturate(dot(n,normalize(float3(-.55,.82,-.32))));
   float3 planet=float3(.019,.016,.028)+tint*pow(diffuse,.43)*(.3+.88*g);
   planet+=float3(1.3,.82,.32)*lit*pow(1.-n.z,3.);
   c=mix(c,planet,smoothstep(0.,.001,r-d));
 }
 float rings=length(q*float2(1.,6.8));
 float f=fbm(float2(38.*rings,1.),5);
 if(q.y<0.||d>=r){
  float a=smoothstep(.369,.39,rings)*(1.-smoothstep(.565,.596,rings))*(1.-.92*exp(-900.*abs(rings-.51)));
  float shine=.65+.32*sin(4.2*q.x+t);
  c=mix(c,float3(1.,.73,.44)*(.68+.32*shine)*(.5+f),a*pow(f,.63));
 }
 return c;
}
kernel void render(texture2d<float,access::write> dst [[texture(0)]], constant float2 &arg [[buffer(0)]],uint2 pos [[thread_position_in_grid]]){
 float2 wh=float2(dst.get_width(),dst.get_height());
 float2 p=((float2(pos)+.5)/wh-.5)*float2(wh.x/wh.y,-1.);
 float3 col;
 switch(int(arg.y)){
 case 0: col=lake(p,arg.x,true);break;
 case 1: col=lake(p,arg.x,false);break;
 case 2: col=silk(p,arg.x);break;
 case 4: col=lake(p,arg.x,true).gbr*float3(.6,1.,.97);break;
 case 6: col=silk(float2(p.x,-p.y),arg.x).brg;break;
 case 7: col=orbit(float2(-p.x,p.y),arg.x).bgr;break;
 case 5: case 8: {
   float t=arg.x;
   bool city=arg.y>7.;
   float3 sun=float3(1.,.85,.65);
   float2 q=p-float2(.29,.085+.018*sin(t));
   col=mix(float3(1.,.42,.48),float3(.16,.12,.44),smoothstep(-.08,.5,p.y));
   col+=.28*exp(-4.*length(q));
   col=mix(col,sun,1.-smoothstep(.126,.127,length(q)));
   float cloud=fbm(p*float2(3,24)+float2(.18*cos(t),.09*sin(t)),4);
   col=mix(col,float3(1.,.72,.69),.5*smoothstep(.57,.58,cloud));
   for(int j=0;j<4;j++){
     float x=p.x*float(24-4*j);
     float y=.08-.103*j+(city ? .30*(hash(float2(floor(x),j))-.5) : .09*sin(4.*p.x+j)+.08*noise(float2(x*.34,j))-.19*exp(-5.*abs(p.x-.28)));
     if(p.y<y){
       col=mix(float3(.47,.22,.46),float3(.055,.04,.15),j/3.);
       if(city){
         float2 u=float2(x*5,p.y*87);
         float a=hash(floor(u));
         if(fract(u.x)<.48 && fract(u.y)<.58 && a>.76) col+=float3(.92,.52,.41)*(.6+.3*sin(t+35.*a));
       }
     }
   }
   if(!city){
     float2 u=p*6+float2(-t,t)*.95492966;
     float a=hash(floor(u)-6.*floor(u/6.));
     float2 f=fract(u)-.5+.23*float2(cos(6*a+t),sin(9*a+t));
     float b=t+20.*a;
     float d=length(float2(dot(f,float2(cos(b),sin(b))),2.*dot(f,float2(-sin(b),cos(b)))));
     col=mix(col,float3(1.,.76,.87),1.-smoothstep(.04,.052,d));
   }
   break;
 }
 default: col=orbit(p,arg.x);break;
 }
 col*=1.-.176*dot(p,p);
 col+=.015*(hash(float2(pos))-.5);
 dst.write(float4(col,1.),pos);
}

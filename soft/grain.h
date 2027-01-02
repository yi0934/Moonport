#include <stdlib.h>
#define NOMINMAX
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
// SI-like pan coordinates. Fixed packet planes keep state local to each serving.
constexpr int RICE=7600,CAP=7840;
struct GrainStep {
 V *x,*v,*mat,*rot,*bonds;
 V old[CAP];
 short heads[64*64*64],next[CAP];
 int occupied[RICE];
 struct Pair{short a,b;};
 Pair pairs[CAP*12+1]; // Last slot absorbs rejected candidates when full.
 int count,active,broken,mixed,carried;
 bool plating;
 GrainStep *second;
 static float limit(float x,float lo,float hi){return x<lo?lo:x>hi?hi:x;}
 static float rand01(int i){unsigned a=i*2654435761u;return ((a^(a>>13))&65535)/65535.f;}
 static int bin(float v){int q=int(v);return q-int(v<float(q));}
 static int cell(int i,int j,int k){return (i&63)+64*(j&63)+4096*(k&63);}
 // Within a vessel all grains share a coordinate system and cell width.
 // Visit each occupied bin and its forward half-neighbourhood just once.
 void broad(int begin,bool transferMode=false,int region=-1){
  count=0;
  if(begin==0)for(int group=0;group<=(int)transferMode;group++){
   if(region>=0&&region!=group)continue;
   float scale=(group&&!plating)?20.f:11.88f;
   int used=0;
   for(int i=0;i<RICE;i++){
    if(mat[i].x<=0 || (transferMode && (rot[i].z==-10)!=bool(group)))continue;
    V c=x[i]*scale;
    int key=cell(bin(c.x),bin(c.y),bin(c.z));
    if(!heads[key])occupied[used++]=key;
    next[i]=heads[key];heads[key]=short(i+1);
   }
   auto candidate=[&](int i,int j){
    float r=mat[i].x+mat[j].x+.016f;
    // Stable compaction without a hard-to-predict branch in dense cells.
    pairs[count]={short(i),short(j)};
    count+=int(((x[i]-x[j]).sq()<=r*r) & (count<CAP*12));
   };
   for(int u=0;u<used;u++){
    int key=occupied[u],a=key&63,b=(key>>6)&63,d=key>>12;
    int first=heads[key]-1;
    for(int i=first;i>=0;i=next[i]-1)
     for(int j=next[i]-1;j>=0;j=next[j]-1)candidate(i,j);
    for(int z=0;z<=1;z++)for(int y=z?-1:0;y<=1;y++)for(int k=(z||y)?-1:1;k<=1;k++){
     int other=heads[cell(a+k,b+y,d+z)]-1;
     if(other<0)continue;
     for(int i=first;i>=0;i=next[i]-1)
      for(int j=other;j>=0;j=next[j]-1)candidate(i,j);
    }
   }
   for(int i=RICE;i<CAP;i++){
    if(mat[i].x<=0 || (transferMode && (rot[i].z==-10)!=bool(group)))continue;
    V c=x[i]*scale;
    int a=int(floorf(c.x)),b=int(floorf(c.y)),d=int(floorf(c.z));
    int reach=int(ceilf((mat[i].x+.051f)*scale));
    for(int z=d-reach;z<=d+reach;z++)for(int y=b-reach;y<=b+reach;y++)for(int k=a-reach;k<=a+reach;k++)
     for(int j=heads[cell(k,y,z)]-1;j>=0;j=next[j]-1)candidate(i,j);
   }
   for(int u=0;u<used;u++)heads[occupied[u]]=0;
  }
  for(int i=RICE;i<CAP;i++)if(mat[i].x>0 && (region<0 || (rot[i].z==-10)==bool(region)))
   for(int j=RICE;j<i;j++)if(mat[j].x>0 && (!transferMode || (rot[j].z==-10)==(rot[i].z==-10))){
    float r=mat[i].x+mat[j].x+.04f;
    if((x[i]-x[j]).sq()<r*r && count<CAP*12)pairs[count++]={(short)i,(short)j};
   }
 }
 void contact(int i,int j){
  V gap=x[i]-x[j];
  float r=mat[i].x+mat[j].x;
  if(gap.sq()>=r*r)return;
  // Rice is spherical and has unit inverse mass. Keep the full friction
  // projection, avoiding ellipsoid conversion for rice-to-rice pairs.
  if(i<RICE && j<RICE){
   float dist=sqrtf(gap.sq()+1e-12f);
   if(dist>=r)return;
   V n=dist<.00001f?V{0,1,0}:gap*(1/dist);
   V slip=(x[i]-old[i])-(x[j]-old[j]);
   float dep=r-dist;
   V push=(n*dep-(slip-n*slip.dot(n)).cap((plating?.77f:.29f)*dep))*.395f;
   x[i]=x[i]+push;x[j]=x[j]-push;
   return;
  }
  float aspect=(mat[i].z+mat[j].z)/r;
  gap.y*=aspect;
  float dist=sqrtf(gap.sq()+1e-12f);
  if(dist>=r)return;
  V n=dist<.00001f?V{0,1,0}:gap*(1/dist);
  n.y/=aspect;
  V slip=(x[i]-old[i])-(x[j]-old[j]);
  float dep=r-dist;
  float wi=mat[i].y,wj=mat[j].y;
  // Light garnish and prawns resting on a granular bed resist rolling off.
  if(plating && rot[i].z!=-10 && i>=RICE && j<RICE && n.y>0){
   wi*=3.4f;
   n.x*=.42f;n.z*=.42f;
  }
  V push=(n*dep-(slip-n*slip.dot(n)).cap((plating?.77f:.29f)*dep))*(.79f/(wi+wj));
  x[i]=x[i]+push*wi;x[j]=x[j]-push*wj;
  if(i>=RICE && j<RICE)mixed++;
  if(i>=RICE)rot[i].x+=push.x*.43f;
 }
#include "transfer.h"
 void run(V *p){
  x=p+H;v=x+CAP;mat=v+CAP;rot=mat+CAP;bonds=rot+CAP;
  plating=p[6].x==2;
  if(p[6].x>0){transfer(p);return;}
  float dt=limit(p[0].x,.0001f,.08f);
  int steps=(int)ceilf(dt*89.99f);
  float h=dt/steps,launch=p[0].y,power=p[0].z;
  int begin=p[5].x>0?0:RICE;

  V sweep=((p[2]-p[1])*(1/dt)).cap(9);
  for(int step=0;step<steps;step++){
   V spoon=p[1]+(p[2]-p[1])*((step+1.f)/steps);
   float time=launch-(steps-step-1)*h;
   for(int i=begin;i<CAP;i++){
    if(mat[i].x<=0)continue;
    if(i<RICE && mat[i].x<.031f+.003f*rand01(i)){
     mat[i].x=fminf(.031f+.003f*rand01(i),mat[i].x+h*.083f);
     mat[i].z=mat[i].x;
    }
    old[i]=x[i];
    V f=x[i];
    float b=rand01(i),weight=mat[i].y;
    float mobility=.60f+.40f*sqrtf(weight);
    float bottom=limit(1.f-2.05f*(f.y-.1f-.22f*(f.x*f.x+f.z*f.z)),0,1);
    if(launch>=0 && p[5].z>0 && !step)
     rot[i].z=limit(.125f+.042f*f.z+.013f*(b-.5f)-.026f*bottom,.055f,.22f);
    if(launch>=0 && rot[i].z>0){
     if(time<rot[i].z){
      v[i].z=-(2.8f+power)*limit(f.z+1.56f,0,1);
      v[i].y=fmaxf(v[i].y,.45f*f.z*v[i].z);
     }else{
      float kick=(4.1f+4.8f*power)*(.71f+.31f*b+.25f*bottom)*(.83f+.17f*mobility);
      float vy=fminf(kick,14.f*(.51f+.34f*power-rot[i].z));
      v[i]={-.59f*f.x+(b-.5f)*2.f,vy,-2.f*f.z+.56f+1.35f*(rand01(i+31)-.5f)};
      rot[i].x=(b-.44f)*19.f*mobility;rot[i].z=-1;
     }
    }
    V d=f-spoon;
    float r2=d.x*d.x+d.z*d.z;
    float shear=0;
    if(p[3].x>0 && r2<.49f && fabsf(d.y)<.71f){
     float reach=1-r2/.49f;
     // On the mouse path the blade first ploughs, then folds the layer above it.
     if(p[5].y>0){
      float flick=(p[5].y-1.f)*limit((fabsf(sweep.x)-1.3f)/4.7f,0,1);
      float mass=limit(mobility,.61f,1.f);
      V wish={sweep.x*(.92f-.49f*flick)+d.x*2.9f,-.28f,sweep.z*.60f+d.z*3.1f};
      float pull=limit(h*27*reach*mass,0,.65f);
      v[i].x+=(wish.x-v[i].x)*pull;
      v[i].z+=(wish.z-v[i].z)*pull;
      // A fast pass under the food can throw only the intercepted portion.
      if(flick>.05f && d.y>-.34f && d.y<.53f && reach>.17f){
       float kick=(7.8f+2.7f*b+1.1f*bottom)*flick*mass*sqrtf(reach);
       v[i].y=fmaxf(v[i].y,kick);
       rot[i].x+=h*reach*flick*58.f;
      }
     }else{
      float scoop=bottom*(i>=RICE?8.4f:4.3f);
      V wish=sweep*(.64f+bottom*.45f)+V{d.x*2.7f,1.9f+reach+scoop-p[3].y*5.f,d.z*2.7f};
      v[i]=v[i]+(wish-v[i])*limit(h*19*mobility*reach,0,.65f);
     }
     rot[i].x+=h*9.f*reach*(sweep.x+sweep.z);
     shear=reach*(2.7f+.45f*sqrtf(sweep.sq())+p[3].y*6.f);
     carried++;
    }
    float base=.05f+.215f*(f.x*f.x+f.z*f.z);
    if(f.y<base+.64f && launch<0)v[i]=v[i]+p[4]*h;
    if(i<RICE && p[3].z>0){
     float damage=h*shear+(launch>=0 && p[5].z>0 && !step?.095f:0);
     if(launch>=0 && f.y<base+.09f && v[i].y< -3)damage+=.093f;
     for(int k=0;k<3;k++){
      auto &link=bonds[3*i+k];
      if(link.z>0){link.z-=damage;if(link.z<=0)broken++;}
     }
    }
    v[i].y-=28*h;
    x[i]=x[i]+v[i].cap(13.f)*h;
   }
   broad(begin);
   for(int pass=0;pass<3;pass++){
    if(begin==0 && p[3].z>0)for(int i=0;i<RICE;i++)if(mat[i].x>0)
     for(int k=0;k<3;k++){
      V &link=bonds[i*3+k];if(link.z<=0)continue;
      if(!(link.x>=0 && link.x<i)){link.z=0;continue;}
      int j=(int)link.x;
      V delta=x[i]-x[j];float dist=sqrtf(delta.sq()+1e-10f);
      if(dist>link.y+.064f+link.z*.04f){link.z=0;broken++;continue;}
      if(dist>link.y){
       V correction=delta*(.38f*(1-link.y/dist));
       x[i]=x[i]-correction;x[j]=x[j]+correction;
      }
     }
    for(int k=0;k<count;k++){auto pair=pairs[pass%2?k:count-1-k];contact(pair.a,pair.b);}
    for(int i=begin;i<CAP;i++){
     if(mat[i].x<=0)continue;
     V f=x[i];float r=f.x*f.x+f.z*f.z;
     float edge=2.02f-mat[i].x;
     if(r>edge*edge){float scale=edge/sqrtf(r);f.x*=scale;f.z*=scale;r=edge*edge;}
     float floor=.038f+.221f*r+mat[i].x*mat[i].x/mat[i].z;
     if(f.y<floor){
      V n={-.442f*f.x,1,-.442f*f.z};
      float depth=floor-f.y;
      V move=f-old[i];
      f=f+n*(depth/n.sq())-(move-n*(move.dot(n)/n.sq())).cap(.34f*depth);
     }
     x[i]=f;
    }
   }
   for(int i=begin;i<CAP;i++)if(mat[i].x>0){
    V speed=((x[i]-old[i])*(1/h)).cap(13);
    float air=x[i].y-.22f*(x[i].x*x[i].x+x[i].z*x[i].z);
    float drag=air>.66f?.41f:3.9f;
    // Projection of a dense pour must not create kinetic energy.
    float ceiling=sqrtf(v[i].sq())+(p[3].x>0 || launch>=0 ? .82f : .15f);
    if(speed.sq()>ceiling*ceiling)speed=speed.cap(ceiling);
    v[i]=speed*(1-drag*h);
    rot[i].x*=1-h*drag;rot[i].y+=h*rot[i].x;
   }
  }
  if(begin==0)for(int i=0;i<3*RICE;i++)active+=bonds[i].z>0;
  p[7]={(float)active,(float)mixed,(float)carried/steps};
 }
};
static void mix_food(V *p){
 // Keep one arena for the usual single caller; independent extra arenas
 // on contention avoid a megabyte of static TLS on every engine thread.
 static GrainStep arena,extra;
 static unsigned char busy;
 if(__atomic_test_and_set(&busy,__ATOMIC_ACQUIRE)){
  auto *tmp=(GrainStep*)calloc(1,sizeof(GrainStep));
  if(tmp){tmp->run(p);free(tmp);}
  return;
 }
 arena.count=arena.active=arena.broken=arena.mixed=arena.carried=0;
 arena.second=&extra;
 arena.run(p);
 __atomic_clear(&busy,__ATOMIC_RELEASE);
}


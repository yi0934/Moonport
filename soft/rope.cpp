#include "gdextension_interface.h"
#include <math.h>
struct V {
 float x,y,z;
 V operator+(V b)const{return {x+b.x,y+b.y,z+b.z};}
 V operator-(V b)const{return {x-b.x,y-b.y,z-b.z};}
 V operator*(float f)const{return {x*f,y*f,z*f};}
 float dot(V b)const{return x*b.x+y*b.y+z*b.z;}
 float sq()const{return dot(*this);}
 V cap(float f)const{return sq()>f*f?*this*(f/sqrtf(sq())):*this;}
};
constexpr int N=57*24, H=12;
#include "tubes.h"
static uint64_t tube_name,upload_name;
static void simulate(V* p);
static GDExtensionInterfaceGetProcAddress api;
static GDExtensionClassLibraryPtr lib;
#define FN(name,str) ((GDExtensionInterface##name)api(str))
static uint64_t cls,parent,method,arg,blank,grain_name;
#include "grain.h"
#include "rice_fast.h"
static uint64_t fill_name,buffer_name,shade_name;
constexpr auto floats=GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY;
constexpr auto type=GDEXTENSION_VARIANT_TYPE_PACKED_VECTOR3_ARRAY;
static void call(void* mix,void*,const void*const* args,int64_t count,void* ret,GDExtensionCallError* err){
 err->error=GDEXTENSION_CALL_OK;
 if(mix==&buffer_name || mix==&shade_name){
  auto kind=FN(VariantGetType,"variant_get_type");
  if(count!=3||kind(args[0])!=floats||kind(args[1])!=type||kind(args[2])!=GDEXTENSION_VARIANT_TYPE_TRANSFORM3D){
   FN(VariantNewNil,"variant_new_nil")(ret);return;
  }
  FN(VariantDuplicate,"variant_duplicate")(args[0],ret,1);
  auto get=FN(GetVariantGetInternalPtrFunc,"variant_get_ptr_internal_getter");
  auto buf=get(floats)(ret);
  auto state=get(type)((void*)args[1]);
  auto tr=get(GDEXTENSION_VARIANT_TYPE_TRANSFORM3D)((void*)args[2]);
  auto out=FN(PackedFloat32ArrayOperatorIndex,"packed_float32_array_operator_index");
  auto in=FN(PackedVector3ArrayOperatorIndexConst,"packed_vector3_array_operator_index_const");
  if(out(buf,16*RICE-1)&&in(state,H+7*CAP-1)){
   if(mix==&shade_name)shade_rice(out(buf,0),(const V*)in(state,0));
   else rice_buffer(out(buf,0),(const V*)in(state,0),(const V*)tr);
  }
  return;
 }
 if(count!=1 || FN(VariantGetType,"variant_get_type")(args[0])!=type){
   FN(VariantNewNil,"variant_new_nil")(ret);return;
 }
 FN(VariantDuplicate,"variant_duplicate")(args[0],ret,1);
 auto data=FN(GetVariantGetInternalPtrFunc,"variant_get_ptr_internal_getter")(type)(ret);
 auto at=FN(PackedVector3ArrayOperatorIndex,"packed_vector3_array_operator_index");
 if(mix==&upload_name){if(at(data,N+2*VERTS))upload_tubes((V*)at(data,0));return;}
 if(mix==&tube_name){if(at(data,N+2*VERTS))tubes((V*)at(data,0));return;}
 if(mix==&fill_name){if(at(data,H+7*CAP-1))prepare_bowl((V*)at(data,0));return;}
 if(mix){if(at(data,H+7*CAP-1))mix_food((V*)at(data,0));return;}
 if(!at(data,H+2*N-1))return;
 V* packet=(V*)at(data,0);
 if(packet[11].z==2.f && !at(data,H+2*N+5))return;
 simulate(packet);
}
static void init(void*,GDExtensionInitializationLevel l){
 if(l!=GDEXTENSION_INITIALIZATION_SCENE)return;
 auto sn=FN(StringNameNewWithLatin1Chars,"string_name_new_with_latin1_chars");
 sn(&cls,"WokSoftRods",0);sn(&parent,"Object",0);sn(&method,"advance",0);sn(&arg,"packet",0);
 GDExtensionClassCreationInfo6 ci={}; ci.is_abstract=ci.is_exposed=1;
 FN(ClassdbRegisterExtensionClass6,"classdb_register_extension_class6")(lib,&cls,&parent,&ci);
 GDExtensionPropertyInfo a={};a.type=type;a.name=&arg;a.class_name=&blank;a.hint_string=&blank;
 GDExtensionClassMethodArgumentMetadata md={};
 GDExtensionClassMethodInfo m={};m.name=&method;m.call_func=call;m.has_return_value=1;
 m.method_flags=1|GDEXTENSION_METHOD_FLAG_STATIC|GDEXTENSION_METHOD_FLAG_VARARG;
 m.argument_count=1;m.arguments_info=&a;m.arguments_metadata=&md;m.return_value_info=&a;
 FN(ClassdbRegisterExtensionClassMethod,"classdb_register_extension_class_method")(lib,&cls,&m);
 sn(&tube_name,"build_tubes",0);m.name=&tube_name;m.method_userdata=&tube_name;
 FN(ClassdbRegisterExtensionClassMethod,"classdb_register_extension_class_method")(lib,&cls,&m);
 sn(&upload_name,"upload_tubes",0);m.name=&upload_name;m.method_userdata=&upload_name;
 FN(ClassdbRegisterExtensionClassMethod,"classdb_register_extension_class_method")(lib,&cls,&m);
 sn(&grain_name,"mix_food",0);m.name=&grain_name;m.method_userdata=&grain_name;
 FN(ClassdbRegisterExtensionClassMethod,"classdb_register_extension_class_method")(lib,&cls,&m);
 sn(&fill_name,"prepare_bowl",0);m.name=&fill_name;m.method_userdata=&fill_name;
 FN(ClassdbRegisterExtensionClassMethod,"classdb_register_extension_class_method")(lib,&cls,&m);
 sn(&buffer_name,"rice_buffer",0);m.name=&buffer_name;m.method_userdata=&buffer_name;
 a.type=floats;
 FN(ClassdbRegisterExtensionClassMethod,"classdb_register_extension_class_method")(lib,&cls,&m);
 sn(&shade_name,"shade_rice",0);m.name=&shade_name;m.method_userdata=&shade_name;
 FN(ClassdbRegisterExtensionClassMethod,"classdb_register_extension_class_method")(lib,&cls,&m);
}
static void done(void*,GDExtensionInitializationLevel l){
 if(l!=GDEXTENSION_INITIALIZATION_SCENE)return;
 FN(ClassdbUnregisterExtensionClass,"classdb_unregister_extension_class")(lib,&cls);
 auto del=FN(VariantGetPtrDestructor,"variant_get_ptr_destructor")(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
 del(&upload_name);del(&tube_name);del(&shade_name);del(&fill_name);del(&buffer_name);del(&grain_name);del(&cls);del(&method);del(&arg);del(&parent);
}
extern "C" __declspec(dllexport) GDExtensionBool rope_init(GDExtensionInterfaceGetProcAddress a,GDExtensionClassLibraryPtr b,GDExtensionInitialization* i){
 api=a;lib=b;i->minimum_initialization_level=GDEXTENSION_INITIALIZATION_SCENE;i->initialize=init;i->deinitialize=done;return 1;
}




// Position-based rods. Packet contains frame controls, current positions and velocities.
static float sat(float x){return x<0?0:x>1?1:x;}
static float len(V v){return sqrtf(v.sq()+1e-14f);}
static V lerp(V a,V b,float u){return a+(b-a)*u;}
struct Pair { unsigned short a,b; };
struct Step {
 V *x,*vel,old[N],middle[N];
 float pinch[N],glide[N];
 bool hanging[57]={},slippery[57]={};
 int head[32768],next[N],np;
 Pair pairs[32768];
 int bucket(int x,int y,int z){return (x&31)+32*(y&31)+1024*(z&31);}
 void broad(){
  np=0;
  for(int &h:head)h=-1;
  for(int i=0;i<N;i++)if(i%24!=23){
   V m=middle[i]=(x[i]+x[i+1])*.5f;
   int a=int(floorf(m.x*4)),b=int(floorf(m.y*4)),c=int(floorf(m.z*4));
   for(int u=a-1;u<=a+1;u++)for(int v=b-1;v<=b+1;v++)for(int w=c-1;w<=c+1;w++)
    for(int j=head[bucket(u,v,w)];j>=0;j=next[j]){
     if((i-j<3 && i/24==j/24)||(m-middle[j]).sq()>.0625f)continue;
     V d=middle[j]-m,e=x[i]-x[i+1],f=x[j]-x[j+1];
     if(fabsf(d.x)>.11f+.5f*(fabsf(e.x)+fabsf(f.x)) ||
        fabsf(d.y)>.11f+.5f*(fabsf(e.y)+fabsf(f.y)) ||
        fabsf(d.z)>.11f+.5f*(fabsf(e.z)+fabsf(f.z)))continue;
     if(np<32768)pairs[np++]={(unsigned short)i,(unsigned short)j};
    }
   auto &h=head[bucket(a,b,c)];next[i]=h;h=i;
  }
 }
 float contact(int i,int j,bool audit){
  V u=x[i+1]-x[i],v=x[j+1]-x[j],r=x[i]-x[j];
  float a=u.sq()+1e-10f,b=u.dot(v),c=v.sq()+1e-10f,d=u.dot(r),e=v.dot(r);
  float s=sat((b*e-c*d)/fmaxf(1e-12f,a*c-b*b)),t=sat((e+b*s)/c);
  s=sat((t*b-d)/a);
  V diff=r+u*s-v*t;
  float l=len(diff);
  if(audit||l>=.079f)return l;
  V n=l<1e-6f?V{0,1,0}:diff*(1/l);
  V slip=diff-(lerp(old[i],old[i+1],s)-lerp(old[j],old[j+1],t));
  float depth=.079f-l;
  // Oil lubricates sliding strands. Keep the full normal separation constraint.
  bool separate=i/24!=j/24 && (slippery[i/24]||slippery[j/24]);
  V tangent=slip-n*slip.dot(n);
  // A shearing contact slips locally, even between two unpicked strands.
  float mu=separate ? 0.f:(i/24==j/24?.20f:.038f+.115f/(1.f+95000.f*tangent.sq()));
  // In fast, crowded contacts the oily surface transmits normal force
  // without dragging the adjacent strand through all seven iterations.
  if(i/24!=j/24)mu*=1.f-.985f*fmaxf(glide[i],glide[j]);
  // Resolve a crossing by letting the lifted loop yield around the settled one.
  // No tangential traction between different sliding noodles.
  float wi=1.f,wj=1.f;
  if(separate && hanging[i/24]!=hanging[j/24]){
   if(hanging[i/24] && n.y<-.1f){
    wj=.09f;pinch[i]=fmaxf(pinch[i],-n.y*depth);
   }
   if(hanging[j/24] && n.y>.1f){
    wi=.09f;pinch[j]=fmaxf(pinch[j],n.y*depth);
   }
  }
  float denom=wi*(1-2*s*(1-s))+wj*(1-2*t*(1-t));
  V push=(n*depth-tangent.cap(mu*depth))*(.92f/denom);
  x[i]=x[i]+push*(wi*(1-s));x[i+1]=x[i+1]+push*(wi*s);
  x[j]=x[j]-push*(wj*(1-t));x[j+1]=x[j+1]-push*(wj*t);
  return l;
 }
 void audit(V* p){
  int overlaps=0,deep=0;float worst=0;
  // Independent all-pairs validation without the simulation's spatial grid.
  for(int i=0;i<N;i++)if(i%24!=23)for(int j=0;j<i;j++){
   if(j%24==23 || (i-j<3 && i/24==j/24))continue;
   float depth=.068f-contact(i,j,true);
   if(depth>0){overlaps++;worst=fmaxf(worst,depth);if(depth>.017f)deep++;}
  }
  p[9]={(float)overlaps,(float)deep,worst};
 }
 // Throw a rolling sheet over the curved pan. Blend the local and strand
 // moment arms so neighbouring links turn together without locking into a ball.
 void launch(float impulse){
  // Use segment separation, not strand centres, to detect tightly packed loops.
  broad();
  V pressure[N]={};
  for(int k=0;k<np;k++){
   int a=pairs[k].a,b=pairs[k].b;
   if(a/24==b/24)continue;
   V d=middle[a]-middle[b];
   float l=len(d),w=sat(1.f-l/.175f);
   if(w<=0)continue;
   V push=d*(w/(l+.001f));
   pressure[a]=pressure[a]+push; pressure[a+1]=pressure[a+1]+push;
   pressure[b]=pressure[b]-push; pressure[b+1]=pressure[b+1]-push;
  }
  V center={},mid[57]={};
  for(int i=0;i<N;i++)mid[i/24]=mid[i/24]+x[i]*(1.f/24);
  for(V m:mid)center=center+m*(1.f/57);
  float power=sat((impulse-4.35f)/4.4f);
  for(int i=0;i<N;i++){
   V m=mid[i/24],arm=x[i]-m,offset=m-center;
   float height=sat((x[i].y-.135f-.248f*(x[i].x*x[i].x+x[i].z*x[i].z))*1.65f);
   float spin=1.45f+power*(4.25f+1.15f*sinf(i/24*2.4f));
   float roll=spin*(arm.z+.18f*arm.x);
   // Average over five links to prevent sawtooth kicks. Tangential slip
   // frees the tails while the middle of the noodle turns over the lip.
   V relief={};
   for(int k=-2;k<=2;k++)if(i+k>=0 && (i+k)/24==i/24)
    relief=relief+pressure[i+k]*((3.f-fabsf(float(k)))/9.f);
   float fan=.25f+2.65f*power;
   float speed=impulse*(.83f+.16f*height)+power*(3.6f*(height-.55f)+3.65f*offset.z+1.8f*offset.x+1.05f*sinf(i/24*2.4f));
   // A tall throw peels off along the diagonal from heel to lip.
   float band=sat(.48f+.7f*offset.z+.65f*offset.x+1.5f*offset.y);
   speed+=power*(7.0f*band-4.50f);
   V launch={fan*offset.x-1.55f*center.x-.18f*spin*arm.y+.85f*power*offset.z,
             fmaxf(1.3f,fminf(10.95f,speed+roll)),
             -spin*arm.y-3.4f*offset.y+1.34f*offset.z-.85f*power*offset.x-1.5f*center.z-.24f};
   float tail=(i%24-11.5f)/11.5f;
   V tangent=x[i+(i%24<23)]-x[i-(i%24>0)];
   V slide=tangent*(tail/(len(tangent)+.001f));
   launch=launch+(relief.cap(1.2f)*1.65f+slide*.88f+V{arm.x*1.4f,arm.y*.85f,arm.z*.78f})*power;
   // Outer lanes leave at a shallower angle to stay over the pan.
   float radial=x[i].x*launch.x+x[i].z*launch.z;
   float rr=x[i].x*x[i].x+x[i].z*x[i].z;
   if(radial>0.f){
    float brake=sat((rr-1.12f)*.6f)*radial/(rr+.01f);
    launch.x-=brake*x[i].x;launch.z-=brake*x[i].z;
   }
   V carried=vel[i].cap(4.f)*(.22f+.18f*height);
   vel[i]=(launch+carried).cap(11.6f);
  }
 }
 void run(V* p){
  x=p+H;vel=x+N;
  if(p[0].x<=0){audit(p);return;}
  float dt=fminf(.1f,p[0].x);
  int steps=(int)ceilf(dt*119.99f);float h=dt/steps;
  if(p[0].y>0)launch(p[0].y);
  int carried=0;
  for(int st=0;st<steps;st++){
   float u=(st+1.f)/steps;
   V tool=lerp(p[1],p[2],u),move=(p[2]-p[1])*(1.f/steps);
   V axis=p[3],up=p[4],side=p[5];
   // A mouse lift skims the surface. At most six independent contact points
   // sit on the lip. The remaining nodes still solve gravity, bend and collisions.
   const bool lifting=p[11].x>0 && p[6].x>0;
   const float age=p[6].z;
   const float delay=p[11].y;
   V picks[2]={p[8],p[10]};
   int ids[]={int(picks[0].x)-1,int(picks[0].y)-1,int(picks[0].z)-1,
              int(picks[1].x)-1,int(picks[1].y)-1,int(picks[1].z)-1};
   bool supported[57]={};
   int count=0;
   while(count<6 && ids[count]>=0 && ids[count]<N && ids[count]%24>=7 && ids[count]%24<=16)count++;
   float drag[57]={},slide[6]={};
   for(bool &flag:hanging)flag=false;
   for(bool &flag:slippery)flag=false;
   if(lifting)for(float &r:pinch)r=0;
   if(lifting)for(int k=0;k<count;k++){
    int i=ids[k];
    // Outer strands spill over the lip first. Advance along the strand
    // toward its short end, allowing the heavier tail to draw it through.
    int rank=2*k<count ? 2*k:2*(count-1-k)+1;
    slippery[i/24]=true;
    // Slide along the actual spoon side vector. Each contact retains its own
    // velocity, so tipping back brakes a sliding noodle without rewinding it.
    float t=0;
    if(p[11].z==2.f){
     V &state=p[H+2*N+k];
     float slope=-side.y;
     float imbalance=fabsf((i%24)-11.5f)/4.5f;
     float acceleration=26.f*(slope-.074f*sat(up.y))+.74f*imbalance;
     float path=.175f+.145f*rank+.022f*(1-imbalance);
     if(age>delay-.115f){
      state.y=fminf(1.85f,fmaxf(0.f,(state.y+h*acceleration)/(1.f+6.8f*h)));
      state.x=sat(state.x+h*state.y/path);
     }
     t=state.x;
     if(t>=1.f && state.z==0)state.z=age;
    }
    slide[k]=t*t;
    float release=sat((t-.65f)/.35f);
    drag[i/24]=1.f-release*release*(3.f-2.f*release);
    hanging[i/24]=t<1.f;
   }
   for(int i=0;i<N;i++){
    old[i]=x[i];
    vel[i].y-=26*h;
    x[i]=x[i]+vel[i].cap(12)*h;
   }
   broad();
   for(float &v:glide)v=0;
   for(int k=0;k<np;k++){
    int a=pairs[k].a,b=pairs[k].b;
    if(a/24==b/24 || (middle[a]-middle[b]).sq()>.026f)continue;
    glide[a]+=.26f;glide[b]+=.26f;
   }
   for(int i=0;i<N;i++)glide[i]=sat(glide[i])*sat((vel[i].sq()-.24f)*.48f+1.8f*(x[i].y-.76f));
   for(int it=0;it<7;it++){
    if(it==5 && (p[0].z>0 || lifting || move.sq()>.0016f))broad();
    for(int q=0;q<N;q++){
     int i=it%2?q:N-1-q;
     float rest=.128f+.012f*sinf((i/24)*7.3f);
     if(i%24<22){
      V d=x[i+2]-x[i];float l=len(d);
      V bend=d*((l-1.94f*rest)/l*(l<rest*1.45f?.16f:.019f));
      x[i]=x[i]+bend;x[i+2]=x[i+2]-bend;
     }
     if(i%24<23){
      V d=x[i+1]-x[i];V dp=d*(.48f*(1-rest/len(d)));
      x[i]=x[i]+dp;x[i+1]=x[i+1]-dp;
     }
    }
    for(int k=0;k<np;k++){
     Pair pair=pairs[it%2?k:np-1-k];contact(pair.a,pair.b,false);
    }
    for(int i=0;i<N;i++){
     V z=x[i]-tool;
     if(p[6].x>0 && z.sq()<.78f){
      float a=z.dot(axis),b=z.dot(side),y=z.dot(up),r=a*a+b*b*1.291f;
      float depth=.075f+.71f*r-y;
      // Unloaded strands slide along the outside of the tipped blade.
      // Limit correction by elapsed time so a rising blade cannot catapult the pile.
      float hold=drag[i/24];
      float radius=lifting ? .058f*hold : .349f;
      if(r<radius && depth>0 && depth<.134f && (move.y>-.015f || depth<.036f)){
       if(lifting)depth=fminf(depth,h*(.19f+.68f*hold));
       // Share a bounded normal impulse over the seven iterations. The outer
       // rim sheds food sideways instead of carrying a wall of noodles.
       float edge=sat((r-.12f)/.229f);
       if(!lifting)depth=fminf(depth,h*(.96f-.56f*edge));
       depth=fminf(depth,.018f);
       V n=up-axis*(1.42f*a)-side*(1.83f*b);
       V delta=x[i]-old[i]-move;
       float inv=1/n.sq();
       x[i]=x[i]+n*(depth*inv)-(delta-n*(n.dot(delta)*inv)).cap(depth*(.135f-.091f*edge));
       supported[i/24]=true;
      }
     }
     V point=x[i];float rr=point.x*point.x+point.z*point.z;
     float floor=.135f+.248f*rr;
     if(point.y<floor){
      V n={-.496f*point.x,1,-.496f*point.z};float inv=1/n.sq();
      V delta=point-old[i];float depth=floor-point.y;
      // On impact, deflect into a short glide along the bowl before settling.
      float impact=sat((-n.dot(vel[i])-2.5f)*.19f);
      x[i]=point+n*(depth*inv)-(delta-n*(n.dot(delta)*inv)).cap(depth*(.32f-.24f*impact));
     }
     if(rr>3.61f){float f=1.9f/sqrtf(rr);x[i].x*=f;x[i].z*=f;}
    }
    if(lifting)for(int k=0;k<count;k++){
     int i=ids[k],base=(i/24)*24;
     float hold=drag[i/24];if(hold<=0)continue;
     // Parallel lanes on the front rim. Each contact is an interpolated point
     // on a segment, not an attachment of the whole length of the noodle.
     float lane=(k-.5f*(count-1))*.158f;
     float q=i%24,sign=q<11.5f?-1.f:1.f;
     float arc=q+sign*slide[k]*5.5f;
     int a=base+(int)arc,b=a+1;
     float t=arc-(int)arc;
     float roll=sat((age-.18f)/.29f);
     float lip=.095f+roll*(.24f-.45f*lane*lane)+.145f*slide[k];
     V rim=tool+axis*(lane+.055f)+up*(.19f+.182f*roll-.062f*slide[k])+side*lip;
     V d=rim-lerp(x[a],x[b],t);
     if(d.sq()>.74f){
      if(p[11].z==2.f)p[H+2*N+k]={1.f,0.f,age};
      continue;
     }
     // When a trapped loop resists, ease the lip and feed slack through
     // the two adjacent links instead of pulling the overlying stack up.
     float jam=sat(62.f*fmaxf(pinch[a],fmaxf(pinch[a-1],pinch[b])));
     if(it==6 && p[11].z==2.f && d.y>.095f && jam>.12f){
      V &state=p[H+2*N+k];
      state.x=sat(state.x+h*jam*5.f*sat(d.y*4.f));
     }
     V step=(d*.39f).cap(h*1.38f*(1.f-.76f*jam))*(hold/(t*t+(1-t)*(1-t)));
     x[a]=x[a]+step*(1-t);x[b]=x[b]+step*t;
     // Over the rounded lip the tangent bends down on both sides.
     // Beyond the first few links, gravity and neighbouring rods take over.
     float drape=sat((age-.24f)/.32f)*hold;
     if(drape>.001f){
      float front=(x[b+1]-x[a-1]).dot(side)>=0?1.f:-1.f;
      for(int j=a-3;j<=b+3;j++){
       if(j<base||j>=base+24)continue;
       float offset=j-base-arc,dist=fabsf(offset);
       if(dist<.65f)continue;
       float across=front*.184f*offset/(.86f+dist);
       V guide=rim+side*across+V{0,-.088f*(dist-.57f),0};
       if(across<0)guide=guide+up*(.042f*dist);
       V delta=guide-x[j];
       x[j]=x[j]+(delta*.16f).cap(h*.58f)*(drape*(1.f-sat(80.f*pinch[j])));
      }
     }
     supported[i/24]=true;
    }
   }
   // Final nonpenetration pass after external constraints, including self-contact.
   if(st==steps-1){
    broad();
    for(int pass=0;pass<18;pass++){
     if(pass==7)broad();
     int hits=0;
     for(int k=0;k<np;k++){
      auto pair=pairs[k];
      if(contact(pair.a,pair.b,true)<.073f){contact(pair.a,pair.b,false);hits++;}
     }
     if(!hits)break;
    }
   }
   carried=0;for(bool s:supported)carried+=s;
   for(int i=0;i<N;i++){
    vel[i]=((x[i]-old[i])*(1/h)).cap(12.f)*(1-h*(x[i].y>.85f?.48f:2.6f));
    if(lifting && vel[i].y>0){
     float limit=hanging[i/24]?fmaxf(.5f,move.y/h+.18f):.38f;
     vel[i].y=fminf(vel[i].y,limit);
    }
    if(p[0].z>0 && !st)vel[i]={};
   }
  }
  p[7].x=(float)carried;
  if(p[6].y>0)audit(p);
 }
};
static void simulate(V* p){Step solver;solver.run(p);}


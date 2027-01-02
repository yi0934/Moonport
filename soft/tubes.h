// Same 47 interpolated rings and six-sided cross section per physical noodle.
// Reuse the two shared rings across adjacent triangle pairs.
constexpr int VERTS=57*47*6;
static V cross3(V a,V b){return {a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}
static V unit3(V a){float r=a.sq();return r>1e-18f?a*(1.f/sqrtf(r)):V{};}
static void tubes(V *packet){
 V *dst=packet+N+1,*normal=dst+VERTS;
 const bool physical=packet[N].x>0;
 constexpr float c[]={1,.5f,-.5f,-1,-.5f,.5f};
 constexpr float s[]={0,.8660254f,.8660254f,0,-.8660254f,-.8660254f};
 for(int r=0;r<57;r++){
  V *p=packet+24*r,centers[47];
  for(int i=0;i<24;i++){
   centers[2*i]=p[i];if(i==23)break;
   V mid=(p[i]+p[i+1])*.5f;
   V offset=(p[i]+p[i+1]-p[i?i-1:0]-p[i<22?i+2:23])*.0625f;
   centers[2*i+1]=mid+(physical?offset.cap(.0024f):offset);
  }
  V side={};
  for(int k=0;k<47;k++){
   V dir=unit3(centers[k<46?k+1:46]-centers[k?k-1:0]);
   side=unit3(cross3(dir,k?cross3(side,dir):V{0,1,0}));
   if(side.sq()<.1f)side={1,0,0};
   V up=cross3(dir,side);
   for(int j=0;j<6;j++){
    V n=side*c[j]+up*s[j];
    *normal++=n;*dst++=centers[k]+n*.034f;
   }
  }
 }
}

// Uncompressed Godot 4 vertex buffer: positions followed by octahedral
// normals and tangents. Index and color data stay on the GPU. The old
// build_tubes entry is kept for tools and builds with a different format.
static uint32_t oct16(V n,bool tangent){
 float d=fabsf(n.x)+fabsf(n.y)+fabsf(n.z);
 float u=n.x/d,v=n.y/d;
 if(n.z<0.f){
  float a=(1.f-fabsf(v))*(u>=0.f?1.f:-1.f);
  v=(1.f-fabsf(u))*(v>=0.f?1.f:-1.f);
  u=a;
 }
 u=u*.5f+.5f;v=v*.5f+.5f;
 if(tangent)v=.5f+.5f*v;
 uint32_t a=(uint32_t)(u*65535.f),b=(uint32_t)(v*65535.f);
 return a|(b<<16);
}
static void upload_tubes(V *packet){
 tubes(packet);
 // Compress in place. Read all 12 bytes of each normal before writing
 // its 8-byte normal/tangent pair. The tangent matches Godot's fallback.
 V *normals=packet+N+1+VERTS;
 unsigned char *dst=reinterpret_cast<unsigned char*>(normals);
 for(int i=0;i<VERTS;i++){
  V n=normals[i];
  V t=unit3(cross3(n,V{-n.z,n.x,-n.y}));
  if(t.sq()<.01f)t=unit3(cross3(n,V{1,0,0}));
  uint32_t pair[]={oct16(n,false),oct16(t,true)};
  __builtin_memcpy(dst+8*i,pair,sizeof(pair));
 }
}

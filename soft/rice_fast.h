// WokSoftRods: prepare full-density rice with fresh, irregular bonds for each bowl.
static void prepare_bowl(V *p){
 V *x=p+H,*v=x+CAP,*m=v+CAP,*rot=m+CAP,*links=rot+CAP;
 unsigned seed=(unsigned)p[6].y+12345u;
 auto sample=[&](){seed^=seed<<13;seed^=seed>>17;seed^=seed<<5;return float(seed>>8)/16777216.f;};
 short layer[2][36*36]={};
 int i=0;
 for(int y=0;y<24;y++){
  short *now=layer[y&1],*below=layer[1-(y&1)];
  for(int b=0;b<1296;b++)now[b]=0;
  for(int z=-17;z<=17;z++)for(int a=-17;a<=17;a++){
   V q={a*.034f,y*.034f,z*.034f};
   float r=sqrtf(q.x*q.x+q.z*q.z),edge=fmaxf(0,r-.4f);
   if(r>.54f||q.y<3.25f*edge*edge||q.y>.61f-1.55f*r*r)continue;
   x[i]=q-V{0,.136f,0};v[i]={};m[i]={.0168f,1,.0168f};rot[i]={0,0,-10};
   int b=(z+17)*36+a+17;
   float patch=.37f+.45f*sinf(17*q.x+7*q.z)*cosf(18*q.z-12*q.y);
   int ids[]={now[b-1],below[b],now[b-36]};
   int n=0;
   for(int adj:ids)if(adj && sample()>.18f)links[i*3+n++]={float(adj-1),.066f,patch-.19f+.58f*sample()};
   for(;n<3;n++)links[i*3+n]={};
   now[b]=short(++i);
   if(i==RICE)return;
  }
 }
}
// Godot single-precision Transform3D is three rows and the origin.
static void rice_buffer(float *dst,const V *p,const V *t){
 const V *x=p+H,*rot=x+3*CAP;
 for(int i=0;i<RICE;i++,dst+=16){
  V f=x[i];
  if(rot[i].z==-10.f)f=V{t[0].dot(f),t[1].dot(f),t[2].dot(f)}+t[3];
  dst[3]=f.x;dst[7]=f.y;dst[11]=f.z;
  if(fabsf(rot[i].x)>.18f){
   float angle=p[0].x*rot[i].x,c=cosf(angle),s=sinf(angle);
   for(int j=0;j<3;j++){
    float u=dst[j],v=dst[j+4];
    dst[j]=c*u-s*v;dst[j+4]=s*u+c*v;
   }
  }
 }
}

static void shade_rice(float *dst,const V *p){
 float height[4096]={};
 auto cell=[](V q){
  auto coord=[](float a){return int(GrainStep::limit(32+a*13,3,60));};
  return 64*coord(q.z)+coord(q.x);
 };
 const V *x=p+H,*mat=x+2*CAP;
 for(int i=0;i<CAP;i++){
  V m=mat[i];if(m.x<=0||m.z<=0)continue;
  int k=cell(x[i]);
  height[k]=fmaxf(height[k],x[i].y+m.x*m.x/m.z);
  if(i<RICE)continue;
  int extent=int(fminf(3,ceilf(m.x*13)));
  for(int z=-extent;z<=extent;z++)for(int a=-extent;a<=extent;a++){
   int j=k+64*z+a;
   if(a*a+z*z<=extent*extent)height[j]=fmaxf(height[j],x[i].y+.04f);
  }
 }
 const int offsets[]={-64,64,1,-1,-63,63,-65,65};
 for(int i=0;i<RICE;i++){
  int k=cell(x[i]);float shadow=0;
  for(int off:offsets)shadow+=GrainStep::limit((height[k+off]-x[i].y-.04f)*7,0,1)*.125f;
  for(int c=0;c<3;c++)dst[16*i+12+c]*=1-shadow*(.39f+c*.09f);
 }
}

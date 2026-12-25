 // Transfers use local coordinates while inside the vessel. The lip switches
 // positions and velocities to the receiving frame, with no destination targets.
 static V pitch(V q,float c,float s){return {q.x,q.y*c-q.z*s,q.z*c+q.y*s};}
 void project_region(int region){
  const bool serve=plating;
   broad(0,true,region);
   for(int pass=0;pass<4;pass++){
    for(int i=0;i<RICE;i++)if(region<0 || (rot[i].z==-10)==bool(region))for(int k=0;k<3;k++){
     V &link=bonds[i*3+k];if(link.z<=0)continue;
     if(!(link.x>=0 && link.x<i)){link.z=0;continue;}
     int j=(int)link.x;
     if((rot[i].z==-10)!=(rot[j].z==-10))continue;
     V d=x[i]-x[j];float l=sqrtf(d.sq()+1e-12f);
     float rest=serve?link.y:mat[i].x+mat[j].x;
     if(l>rest*2.3f){link.z=0;continue;}
     if(l>rest){
      V shift=d*(.34f*(1-rest/l));
      x[i]=x[i]-shift;x[j]=x[j]+shift;
     }
    }
    for(int k=0;k<count;k++){
     auto pair=pairs[pass%2?k:count-1-k];
     contact(pair.a,pair.b);
    }
    for(int i=0;i<CAP;i++)if(mat[i].x>0 && (region<0 || (rot[i].z==-10)==bool(region))){
     V f=x[i],n={0,1,0};
     bool inside=rot[i].z==-10;
     float r=sqrtf(f.x*f.x+f.z*f.z+1e-9f);
     float height=mat[i].x*mat[i].x/mat[i].z;
     float floor,mu;
     if(!serve && inside){
      float lip=fmaxf(0,r-.40f);
      floor=-.156f+3.24f*lip*lip;
      n={-6.48f*lip*f.x/r,1,-6.48f*lip*f.z/r};
      mu=.26f;
      if(r>.60f)continue;
     }else if(serve && !inside){
      // Porcelain foot, sloping shoulder, raised rim.
      float rim=fmaxf(0,r-1.42f);
      floor=.09f+.31f*rim*rim;
      n={-.62f*rim*f.x/r,1,-.62f*rim*f.z/r};
      mu=1.05f;
      float wall=2.12f-mat[i].x;
      if(r>wall){f.x*=wall/r;f.z*=wall/r;}
     }else{
      float rim=serve?2.34f:2.02f-mat[i].x;
      if(r>rim && !serve){f.x*=rim/r;f.z*=rim/r;r=rim;}
      if(r>rim && serve)continue;
      floor=.032f+.225f*r*r;
      n={-.45f*f.x,1,-.45f*f.z};
      mu=serve?.19f:.33f;
     }
     float dep=floor+height-f.y;
     if(dep>0){
      V move=f-old[i];
      f=f+n*(dep/n.sq())-(move-n*(move.dot(n)/n.sq())).cap(mu*dep);
     }
     x[i]=f;
    }
   }
 }
 static void CALLBACK project_inside(PTP_CALLBACK_INSTANCE,void* ctx,PTP_WORK){
  static_cast<GrainStep*>(ctx)->project_region(1);
 }
 void transfer(V *p){
  PTP_WORK worker=nullptr;
  if(second){
   second->x=x;second->mat=mat;second->rot=rot;second->bonds=bonds;second->plating=plating;
   worker=CreateThreadpoolWork(project_inside,second,nullptr);
  }

  const bool serve=p[6].x==2;
  const float dt=limit(p[0].x,.0001f,.1f);
  const int steps=int(ceilf(dt*119.99f));
  const float h=dt/steps;
  int blade=0;
  for(int step=0;step<steps;step++){
   int held=0;
   float t=(step+1.f)/steps;
   V origin=p[8]+(p[9]-p[8])*t;
   float angle=p[10].x+(p[10].y-p[10].x)*t;
   float c=cosf(angle),s=sinf(angle);
   V tool=p[1]+(p[2]-p[1])*t;
   V sweep=((p[2]-p[1])*(1/dt)).cap(7.f);
   for(int i=0;i<CAP;i++)if(mat[i].x>0){
    bool inside=rot[i].z==-10;
    held+=int(inside && i<RICE);
    old[i]=x[i];
    V f=x[i];
    if(inside){
     v[i]=v[i]+V{0,-28*c,28*s}*h;
     if(serve){
      // Concave blade catches the near face of the pile and rolls it over.
      V d=f-tool;
      float gap=d.x*d.x+1.6f*d.z*d.z;
      if(gap<.41f && fabsf(d.y)<.48f && sweep.z>0){
       float a=1-gap/.41f;
       V push={sweep.x*.85f-3.8f*f.x,sweep.y+.85f,sweep.z+.7f};
       v[i]=v[i]+(push-v[i])*limit(a*38*h,0,.85f);
       rot[i].x+=h*a*15;
       blade++;
      }
     }
    }else{
     v[i].y-=28*h;
     if(!serve && i<RICE && mat[i].x<.031f+.003f*rand01(i)){
      mat[i].x=fminf(.031f+.003f*rand01(i),mat[i].x+h*.083f);
      mat[i].z=mat[i].x;
     }
    }
    x[i]=f+v[i].cap(12)*h;
   }
   // Neither side changes coordinate systems during projection. Only the
   // lip transfer below can switch ownership, after joining the worker.
   if(worker && held>450 && held<RICE-450){
    memcpy(second->old,old,sizeof(old));
    second->mixed=0;
    SubmitThreadpoolWork(worker);
    project_region(0);
    WaitForThreadpoolWorkCallbacks(worker,FALSE);
   }else project_region(-1);
   for(int i=0;i<CAP;i++)if(mat[i].x>0){
    V f=x[i];
    V speed=((f-old[i])*(1/h)).cap(sqrtf(v[i].sq())+.19f);
    bool inside=rot[i].z==-10;
    float drag=inside?(serve?(3.24f+mat[i].x*30.f):2.65f):(serve && f.y<.95f?8.4f:1.3f);
    if(serve && !inside && f.y<.25f){
     float brake=limit(h*37.f,0,.8f);
     speed.x*=1-brake;speed.z*=1-brake;
    }
    if(serve && !inside && (speed.sq()<1.6f || i>=RICE) && f.y<1.05f){
     // Static grain friction arrests shallow slides after landing.
     float drag_floor=limit(h*(i>=RICE?76.f:39.f),0,.88f);
     speed.x*=1-drag_floor;speed.z*=1-drag_floor;
    }
    v[i]=speed*(1-h*drag);
    rot[i].x*=1-h*drag;rot[i].y+=h*rot[i].x;
    float rim=serve?2.34f:.60f;
    if(inside && (f.x*f.x+f.z*f.z>=rim*rim || (!serve && f.y>.04f && f.z>.53f))){
     x[i]=origin+pitch(f,c,s);
     V tang=V{0,-f.z,f.y}*((p[10].y-p[10].x)/dt);
     V carry=((p[9]-p[8])*(1/dt)+pitch(tang,c,s)).cap(2.2f);
     v[i]=pitch(v[i],c,s)+carry;
     if(serve){
      // Dissipate sliding energy as the food clears the rolled rim.
      // The concave pan turns inward at its rolled edge.
      V radial=V{f.x,0,f.z}*(1/2.34f);
      float towards=v[i].dot(radial);
      if(towards>0)v[i]=v[i]-radial*(.68f*towards);
      v[i].x*=.70f;
      v[i].z*=.43f;
      if(i>=RICE){
       v[i].z*=.36f;
       v[i].x*=.48f;
      }
     }
     rot[i].z=-3;
    }
   }
  }
  if(worker)CloseThreadpoolWork(worker);
  int left=0,passed=0;float peak=0;
  for(int i=0;i<CAP;i++)if(mat[i].x>0){
   if(rot[i].z==-10)left++;
   else{passed++;peak=fmaxf(peak,x[i].y);}
  }
  p[11]={(float)left,(float)passed,(float)blade};
  p[6].z=peak;
 }

# Peeled prawn, outer dorsal groove and curved transverse folds
pearl=mat("Pearl flesh","fff2d9",.34)
blush=mat("Blush","ffc0a1",.31)
stripe=mat("Coral","ff7951",.32)
rim=mat("Flush","f55935",.37)
def prawn(g):
 verts=[];faces=[];tones=[]
 n=36
 for i in range(97):
  t=i/96
  a=-.76+4.7*t
  radius=.18+.036*(1-t)+.012*sin(5*t)
  thick=(.14-.058*t-.042*t**4)*min(1,sqrt(max(.001,1-max(0,1-t/.139)**2)),sqrt(max(.001,(1-t)/.054)))
  for j in range(n):
   p=j*T/n
   u=cos(p);v=sin(p)
   phase=5.66*t-.29*u+.055*sin(p*3)
   fold=exp(-((phase-round(phase))/.069)**2)
   groove=exp(-((u-.995)/.043)**2)
   w=thick*(1-.16*fold-.185*groove+.033*sin(17*p+8*t))
   d=radius+w*u
   verts.append((d*cos(a),d*sin(a),1.04*w*v+.026*sin(6*t)+.006*sin(9*p+7*t)))
   if i:
    k=i*n+j;kn=i*n+(j+1)%n
    faces.append((k-n,k,kn,kn-n))
    tone=0
    if u>-.53 and i>7:
     tone=1
     if (phase%1)<.19+.22*u or u>.78:tone=2
     if u>.7 and phase%1<.4:tone=3
    tones.append(tone)
 ob=mesh('Peeled shrimp',verts,faces,pearl,g)
 for m in [blush,stripe,rim]:ob.data.materials.append(m)
 for f,tone in zip(ob.data.polygons,tones):f.material_index=tone


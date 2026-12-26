/* A pretended GRUB of Fedora, for tests: first in the boot list, as on the laptop.
   key u = what a person does with Esc at the first picture: the entry of the USB stick, once; key x: the same with a stick entry taken out of the list after the start */
typedef unsigned long long U; typedef unsigned short W; typedef unsigned char B; typedef unsigned int D;
#define E __attribute__((ms_abi))
typedef struct {D a; W b,c; B d[8];} G;
static G GV={0x8BE4DF61,0x93CA,0x11d2,{0xAA,0x0D,0x00,0xE0,0x98,0x03,0x2B,0x8C}}, LI={0x5B1B31A1,0x9562,0x11d2,{0x8E,0x3F,0x00,0xA0,0xC9,0x69,0x72,0x3B}}, DP={0x09576e91,0x6d3f,0x11d2,{0x8e,0x39,0x00,0xa0,0xc9,0x69,0x72,0x3b}};
static void*ST,**BS,**RT,**CO,**CI;
static void out(int p,int v){__asm__ volatile("outb %b0,%w1"::"a"(v),"Nd"(p));}
static void s(const char*t){W w[2]={0,0};for(;*t;t++){w[0]=*t;if(*t=='\n'){W r[2]={13,0};((U(E*)(void*,W*))CO[1])(CO,r);}((U(E*)(void*,W*))CO[1])(CO,w);}}
static void hex(int k){char h[5];for(int i=0;i<4;i++)h[i]="0123456789ABCDEF"[(k>>(12-4*i))&15];h[4]=0;s(h);}
static U get(W*n,void*b,U m){D a;U z=m;if(((U(E*)(W*,G*,D*,U*,void*))RT[9])(n,&GV,&a,&z,b))return 0;return z;}
static U set(W*n,void*b,U m){return ((U(E*)(W*,G*,D,U,void*))RT[11])(n,&GV,7,m,b);}
static W nm[9]=u"Boot0000"; static W*bn(int k){for(int i=0;i<4;i++)nm[4+i]="0123456789ABCDEF"[(k>>(12-4*i))&15];return nm;}
static B o[4096],q[4096]; static W l[512];
static G FS={0x964e5b22,0x6459,0x11d2,{0x8e,0x39,0x00,0xa0,0xc9,0x69,0x72,0x3b}};
static void chain(void*im,void*own){U n=0;void**h=0;((U(E*)(int,G*,void*,U*,void*))BS[39])(2,&FS,0,&n,&h);
 for(U i=0;i<n;i++)if(h[i]!=own){B*p;if(((U(E*)(void*,G*,void*))BS[19])(h[i],&DP,&p))continue;int k=0;while(p[0]!=0x7f){int z=p[2]|p[3]<<8;while(z--)q[k++]=*p++;}
  const char*t="\\EFI\\BOOT\\BOOTX64.EFI";int a=0;while(t[a])a++;a=4+2*(a+1);q[k++]=4;q[k++]=4;q[k++]=a;q[k++]=0;for(;;t++){q[k++]=*t;q[k++]=0;if(!*t)break;}q[k++]=0x7f;q[k++]=0xff;q[k++]=4;q[k++]=0;
  void*im2=0;if(((U(E*)(int,void*,void*,void*,U,void*))BS[25])(0,im,q,0,0,&im2)){s("cannot load\n");continue;}s("chain\n");((U(E*)(void*,void*,void*))BS[26])(im2,0,0);}s("no chain\n");}
static int has(B*b,U z,const char*t){W w[32];int n=0;for(;t[n];n++)w[n]=t[n];for(U i=0;i+2*n<=z;i++){int j=0;for(;j<2*n&&b[i+j]==((B*)w)[j];j++);if(j==2*n)return 1;}return 0;}
static void list(void){U z=get(u"BootOrder",l,1024);U c;W v=0;s("list:");for(U i=0;i<z/2;i++){s(" ");hex(l[i]);c=get(bn(l[i]),q,4096);s("=");for(U j=6;j+1<c&&q[j];j+=2){char x[2]={q[j],0};s(x);}}s("\n");if(get(u"BootNext",&v,2)){s("next ");hex(v);s("\n");}if(get(bn(0x7077),q,4096))s("7077 is there\n");}
U E efi_main(void*im,void*st){ST=st;CI=((void***)st)[6];CO=((void***)st)[8];RT=((void***)st)[11];BS=((void***)st)[12];
 s("\nPRETENDED GRUB of Fedora. "); U z=get(u"BootOrder",l,1024),c; int f=-1;
 for(U i=0;i<z/2;i++){c=get(bn(l[i]),q,4096);if(c&&has(q,c,"Fedora"))f=l[i];}
 if(f<0){void**li,*dp;((U(E*)(void*,G*,void*))BS[19])(im,&LI,&li);((U(E*)(void*,G*,void*))BS[19])(li[3],&DP,&dp);
  B*p=dp;int n=6;o[0]=1;for(const char*t="Fedora";;t++){o[n++]=*t;o[n++]=0;if(!*t)break;}int a=n;while(p[0]!=0x7f){int k=p[2]|p[3]<<8;while(k--)o[n++]=*p++;}
  const char*t="\\EFI\\fedora\\shimx64.efi";int k=0;while(t[k])k++;k=4+2*(k+1);o[n++]=4;o[n++]=4;o[n++]=k;o[n++]=0;for(;;t++){o[n++]=*t;o[n++]=0;if(!*t)break;}o[n++]=0x7f;o[n++]=0xff;o[n++]=4;o[n++]=0;o[4]=n-a;o[5]=(n-a)>>8;
  f=0x30;set(bn(f),o,n);W m[512];m[0]=f;for(U i=0;i<z/2;i++)m[i+1]=l[i];set(u"BootOrder",m,z+2);s("Put itself first. ");}
 list(); s("u = the stick, once\n");
 for(;;){D key=0;if(!((U(E*)(void*,D*))CI[1])(CI,&key)){W ch=key>>16; if(ch=='l')list(); if(ch=='c'){void**li;((U(E*)(void*,G*,void*))BS[19])(im,&LI,&li);chain(im,li[3]);}
  if(ch=='u'){z=get(u"BootOrder",l,1024);for(U i=0;i<z/2;i++){c=get(bn(l[i]),q,4096);if(c&&has(q,c,"USB")){W v=l[i];set(u"BootNext",&v,2);s("the stick is ");hex(v);s("\n");((void(E*)(int,U,U,void*))RT[13])(0,0,0,0);}}s("no stick\n");}}
  ((U(E*)(U))BS[31])(10000);}
}

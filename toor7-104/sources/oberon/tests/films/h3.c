#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#define __USE_GNU
#include <signal.h>
#include <ucontext.h>
#include <sys/time.h>
static unsigned long hist[1<<20]; static int hn; static void on(int a,siginfo_t*b,void*c){ if(hn<(1<<20)) hist[hn++]=((ucontext_t*)c)->uc_mcontext.gregs[16]; }
extern void tinit(void) __asm__("T.init");
extern int cfg(unsigned char*,int,int,int) __asm__("Avc1.Config");
extern int dec(unsigned char*,int,int,int) __asm__("Avc1.Decode");
extern void hold(int) __asm__("Avc1.Hold"); extern void drop(int) __asm__("Avc1.Drop");
extern int why __asm__("Avc1.why"),W __asm__("Avc1.W"),H_ __asm__("Avc1.H"),cw __asm__("Avc1.cw"),ch __asm__("Avc1.ch"),cx __asm__("Avc1.cx"),cy __asm__("Avc1.cy"),fs __asm__("Avc1.fs"),nf __asm__("Avc1.nf"),errors __asm__("Avc1.errors");
extern char soft __asm__("Avc1.softOff");
extern unsigned char Y[] __asm__("AvcP1.Y");
typedef struct {int pts,slot;} P;
/* h film.pak [ref.yuv | -t] : decodes, compares in order of pts with the reference (yuv420p, cropped) */
int main(int c,char**v){
  tinit(); FILE*f=fopen(v[1],"rb"); fseek(f,0,2); long n=ftell(f); rewind(f); unsigned char*d=malloc(n+64); fread(d,1,n,f); fclose(f);
  int al=*(int*)d; int ok=cfg(d,n,4,al); int cnt=*(int*)(d+4+al); printf("config %d why %d  %dx%d show %dx%d+%d+%d store %d samples %d\n",ok&1,why,W,H_,cw,ch,cx,cy,nf,cnt); if(!(ok&1)) return 2;
  if(getenv("NOSOFT")) soft=1;
  long p=8+al; int time=c>2&&!strcmp(v[2],"-t"); FILE*r=0; 
  int *off=malloc(cnt*4),*sz=malloc(cnt*4),*pts=malloc(cnt*4),*ord=malloc(cnt*4);
  for(int i=0;i<cnt;i++){sz[i]=*(int*)(d+p);pts[i]=*(int*)(d+p+4);off[i]=p+8;p+=8+sz[i];}
  /* rank by pts */
  for(int i=0;i<cnt;i++){int k=0;for(int j=0;j<cnt;j++) if(pts[j]<pts[i]) k++; ord[i]=k;}
  static unsigned long long A[100000],Bh[100000]; int na=0,nb=0; unsigned char*q=malloc(4000*4000); struct timespec a,b; clock_gettime(CLOCK_MONOTONIC,&a); int badf=0;
  for(int i=0;i<cnt;i++){ int s=dec(d,n,off[i],sz[i]); if(s<0){printf("sample %d: %d why %d\n",i,s,why); if(why) return 3; continue;}
    unsigned char*y=Y+(long)s*fs; unsigned long long H=1469598103934665603ULL; for(int pl=0;pl<3;pl++){int w=pl?cw/2:cw,h=pl?ch/2:ch,st=pl?W/2:W; unsigned char*o=pl==0?y+cy*W+cx: y+(long)W*H_+(pl-1)*(long)(W/2)*(H_/2)+cy/2*st+cx/2; for(int j=0;j<h;j++) for(int x=0;x<w;x++) H=(H^o[(long)j*st+x])*1099511628211ULL;} A[na++]=H; }
  r=fopen(v[2],"rb"); long fr=(long)cw*ch*3/2; while(fread(q,1,fr,r)==fr){ unsigned long long H=1469598103934665603ULL; for(long i=0;i<fr;i++) H=(H^q[i])*1099511628211ULL; Bh[nb++]=H; }
  int same=0; for(int i=0;i<na;i++){int f=0; for(int j=0;j<nb;j++) if(Bh[j]==A[i]&&!f){f=1;Bh[j]=0;} same+=f; if(!f&&badf++==0) printf("first wrong picture %d\n",i);} printf("%dx%d pictures %d reference %d same %d\n",cw,ch,na,nb,same);
  clock_gettime(CLOCK_MONOTONIC,&b); double t=b.tv_sec-a.tv_sec+(b.tv_nsec-a.tv_nsec)*1e-9;
  printf("%s: %d pictures, %d wrong, errors %d, %.2f s = %.1f pictures/s\n",badf?"BAD":"OK",cnt,badf,errors,t,cnt/t); if(getenv("PROF")){struct itimerval tv={{0}}; setitimer(ITIMER_PROF,&tv,0); FILE*q=fopen("/tmp/prof.txt","w"); for(int i=0;i<hn;i++) fprintf(q,"%lx\n",hist[i]); fclose(q);} return badf!=0;
}

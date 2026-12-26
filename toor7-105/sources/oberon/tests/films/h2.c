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
extern int cfg(unsigned char*,int,int,int) __asm__("Avc2.Config");
extern int dec(unsigned char*,int,int,int) __asm__("Avc2.Decode");
extern void hold(int) __asm__("Avc2.Hold"); extern void drop(int) __asm__("Avc2.Drop");
extern int why __asm__("Avc2.why"),W __asm__("Avc2.W"),H __asm__("Avc2.H"),cw __asm__("Avc2.cw"),ch __asm__("Avc2.ch"),cx __asm__("Avc2.cx"),cy __asm__("Avc2.cy"),fs __asm__("Avc2.fs"),nf __asm__("Avc2.nf"),errors __asm__("Avc2.errors");
extern char soft __asm__("Avc2.noSoft");
#include <pthread.h>
extern void worker(void) __asm__("Avc2.Worker"); extern void settwo(int) __asm__("Avc2.SetTwo"); extern void quit(void) __asm__("Avc2.Quit"); extern int ready(int) __asm__("Avc2.Ready"); extern int behind(void) __asm__("Avc2.Behind"); extern int waits __asm__("Avc2.waits");
static void*wk(void*a){worker();return 0;}
extern unsigned char Y[] __asm__("Avc2.Y");
typedef struct {int pts,slot;} P;
/* h film.pak [ref.yuv | -t] : decodes, compares in order of pts with the reference (yuv420p, cropped) */
extern void paint(int*,int,int,int,int,int,int,int) __asm__("PT.Paint"); extern int shown __asm__("PT.shown"); extern void ptinit(void) __asm__("PT.init"); static int px[1920*1200];
int main(int c,char**v){
  tinit(); FILE*f=fopen(v[1],"rb"); fseek(f,0,2); long n=ftell(f); rewind(f); unsigned char*d=malloc(n+64); fread(d,1,n,f); fclose(f);
  int al=*(int*)d; int ok=cfg(d,n,4,al); int cnt=*(int*)(d+4+al); printf("config %d why %d  %dx%d show %dx%d+%d+%d store %d samples %d\n",ok&1,why,W,H,cw,ch,cx,cy,nf,cnt); if(!(ok&1)) return 2;
  if(getenv("NOSOFT")) soft=1; int two=getenv("TWO")!=0; pthread_t th; if(two){settwo(1); pthread_create(&th,0,wk,0);}
  long p=8+al; int time=c>2&&!strcmp(v[2],"-t"); FILE*r=0; 
  int *off=malloc(cnt*4),*sz=malloc(cnt*4),*pts=malloc(cnt*4),*ord=malloc(cnt*4);
  for(int i=0;i<cnt;i++){sz[i]=*(int*)(d+p);pts[i]=*(int*)(d+p+4);off[i]=p+8;p+=8+sz[i];}
  /* rank by pts */
  for(int i=0;i<cnt;i++){int k=0;for(int j=0;j<cnt;j++) if(pts[j]<pts[i]) k++; ord[i]=k;}
  if(c>2&&!time) r=fopen(v[2],"rb"); long fr=(long)cw*ch*3/2; unsigned char*ref=malloc(fr+1); int badf=0,first=-1;
  if(getenv("PROF")){struct sigaction sa={0}; sa.sa_sigaction=on; sa.sa_flags=SA_SIGINFO|SA_RESTART; sigaction(SIGPROF,&sa,0); struct itimerval tv={{0,1000},{0,1000}}; setitimer(ITIMER_PROF,&tv,0);} struct timespec a,b; clock_gettime(CLOCK_MONOTONIC,&a); int only=c>3?atoi(v[3]):-1;
  for(int i=0;i<cnt;i++){
    int s=dec(d,n,off[i],sz[i]); if(s<0){printf("sample %d: %d why %d\n",i,s,why); if(why) return 3; continue;}
    if(r){ while(!(ready(s)&1)) __asm__("pause"); if(fseek(r,fr*ord[i],0)||fread(ref,1,fr,r)!=fr){printf("no ref %d\n",ord[i]);continue;}
      unsigned char*y=Y+(long)s*fs,*q=ref; int bad=0,bx=0,by=0,bp=0;
      for(int pl=0;pl<3&&!bad;pl++){int w=pl?cw/2:cw,h=pl?ch/2:ch,st=pl?W/2:W; unsigned char*o=pl==0?y+cy*W+cx: y+(long)W*H+(pl-1)*(long)(W/2)*(H/2)+cy/2*st+cx/2;
        for(int j=0;j<h&&!bad;j++) for(int x=0;x<w;x++) if(o[(long)j*st+x]!=q[(long)j*w+x]){bad=1;bx=x;by=j;bp=pl;break;} q+=(long)w*h;}
      if(bad){badf++; if(first<0){first=i;printf("first difference: sample %d (picture %d) plane %d x %d y %d (square %d,%d)\n",i,ord[i],bp,bx,by,bx/(bp?8:16),by/(bp?8:16));
        unsigned char*o=bp==0?y+cy*W+cx:y+(long)W*H+(bp-1)*(long)(W/2)*(H/2); int st=bp?W/2:W,w=bp?cw/2:cw; q=ref+(bp?(long)cw*ch+(bp-1)*(long)(cw/2)*(ch/2):0); int m=bp?8:16; int X=bx/m*m,Yy=by/m*m;
        for(int j=0;j<m;j++){for(int x=0;x<m;x++) printf("%3d%c",o[(long)(Yy+j)*st+X+x],o[(long)(Yy+j)*st+X+x]==q[(long)(Yy+j)*w+X+x]?' ':'*'); printf("  |  ");for(int x=0;x<m;x++) printf("%3d ",q[(long)(Yy+j)*w+X+x]);puts("");}}}
    }
  }
  while(behind()>0) __asm__("pause"); clock_gettime(CLOCK_MONOTONIC,&b); if(two) printf("waits %d\n",waits); double t=b.tv_sec-a.tv_sec+(b.tv_nsec-a.tv_nsec)*1e-9;
  if(getenv("PPM")){ptinit(); shown=dec(d,n,off[0],sz[0]); for(int i=1;i<20;i++) shown=dec(d,n,off[i],sz[i]); int w=1366,hh=768; clock_gettime(CLOCK_MONOTONIC,&a); for(int i=0;i<50;i++) paint(px,1366*768,1366,768,0,0,w,hh); clock_gettime(CLOCK_MONOTONIC,&b); printf("paint %.2f ms\n",((b.tv_sec-a.tv_sec)*1e9+(b.tv_nsec-a.tv_nsec))/50e6); FILE*q=fopen(getenv("PPM"),"wb"); fprintf(q,"P6 1366 768 255\n"); for(int i=0;i<1366*768;i++){fputc(px[i]>>16&255,q);fputc(px[i]>>8&255,q);fputc(px[i]&255,q);} fclose(q);}
  printf("%s: %d pictures, %d wrong, errors %d, %.2f s = %.1f pictures/s\n",badf?"BAD":"OK",cnt,badf,errors,t,cnt/t); if(getenv("PROF")){struct itimerval tv={{0}}; setitimer(ITIMER_PROF,&tv,0); FILE*q=fopen("/tmp/prof.txt","w"); for(int i=0;i<hn;i++) fprintf(q,"%lx\n",hist[i]); fclose(q);} return badf!=0;
}

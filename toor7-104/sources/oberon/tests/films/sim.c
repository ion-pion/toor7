#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <pthread.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/syscall.h>
static double SPEED=1; static double real(void){struct timespec t; syscall(SYS_clock_gettime,CLOCK_MONOTONIC,&t); return t.tv_sec+t.tv_nsec*1e-9;} static double T0;
extern int ring[] __asm__("Synth9.ring"); static double A0=-1; static pthread_t me;
int clock_gettime(clockid_t c, struct timespec*t){ double x=(real()-T0)*SPEED+1000; if(A0>=0) ring[65535]=(int)((x-1000-A0/1000)*48000); t->tv_sec=(long)x; t->tv_nsec=(long)((x-(long)x)*1e9); return 0; }
static double now(void){return (real()-T0)*SPEED*1000;}
int M_open(char*n,int l) __asm__("Mesh8.OpenBig"); int M_open(char*n,int l){return open(n,O_RDONLY);}
int M_jump(int h,int a) __asm__("Mesh8.Jump"); int M_jump(int h,int a){return lseek(h,a,0);}
int M_size(int h) __asm__("Mesh8.Size"); int M_size(int h){struct{long x[20];}s; long p=lseek(h,0,1),e=lseek(h,0,2); lseek(h,p,0); return e;}
static double KBMS=20000; /* the stick: KB a second */
int M_fetch(int h,char*b,int l,int at,int n) __asm__("Mesh8.Fetch"); int M_fetch(int h,char*b,int l,int at,int n){ int r=read(h,b+at,n); double e=now()+n/1024.0/KBMS*1000; while(now()<e) __asm__("pause"); return r;}
void M_close(int h) __asm__("Mesh8.CloseFile"); void M_close(int h){close(h);}
char*fb_copy; static char*glass; static double tNow[100000]; static int nNow;
void M_now(int x0,int y0,int x1,int y1,int hide) __asm__("Mesh8.Now"); void M_now(int x0,int y0,int x1,int y1,int hide){ char*f=(char*)0x8040000000+32; for(int y=y0;y<y1;y++) memcpy(glass+(y*1366l+x0)*4,f+(y*1366l+x0)*4,(x1-x0)*4); if(nNow<100000) tNow[nNow++]=now(); }
static int twost; static void(*wp)(void); static pthread_t th; static int TWO;
static void*wk(void*a){wp(); __atomic_store_n(&twost,1,__ATOMIC_SEQ_CST); return 0;}
int M_go(void(*p)(void)) __asm__("Mesh8.TwinGo"); int M_go(void(*p)(void)){ if(!TWO) return 0; wp=p; twost=2; pthread_create(&th,0,wk,0); pthread_detach(th); return 1;}
int M_st(void) __asm__("Mesh8.TwinState"); int M_st(void){return TWO?__atomic_load_n(&twost,__ATOMIC_SEQ_CST):0;}
int M_stop(void) __asm__("Mesh8.TwinStop"); int M_stop(void){printf("TwinStop!\n"); return 1;}
extern void Sinit(void) __asm__("S.init"); extern void Sopen(char*,int) __asm__("S.Open"); extern void Sframe(void) __asm__("S.Frame"); extern int Sget(int) __asm__("S.Get"); extern void Sseek(int) __asm__("S.Seek"); extern void Sfill(int) __asm__("S.Fill"); extern void Spause(void) __asm__("S.Pause"); extern void Splay(void) __asm__("S.Play"); extern void Sclose(void) __asm__("S.Close");
extern int ring[] __asm__("Synth9.ring"); extern int draws __asm__("S.draws");
int main(int c,char**v){
  T0=real(); if(getenv("SPEED")) SPEED=atof(getenv("SPEED")); TWO=getenv("TWO")!=0; if(getenv("KBMS")) KBMS=atof(getenv("KBMS")); double secs=c>2?atof(v[2]):10;
  int*fb=mmap((void*)0x8040000000,32+1366*800*4+4096,PROT_READ|PROT_WRITE,MAP_PRIVATE|MAP_ANONYMOUS|MAP_FIXED,-1,0); fb[1]=1366; fb[2]=788; fb_copy=calloc(1366*800,4); glass=calloc(1366*800,4);
  Sinit(); if(getenv("FILL")) Sfill(1); Sopen(v[1],strlen(v[1])+1); double t0=now(), nx=1000; int up=0; double st=-1; double a0=now(); A0=a0;
  int seek=getenv("SEEK")?atoi(getenv("SEEK")):0;
  while(now()-t0<secs*1000){
    double f0=now(); ring[65535]=(int)((now()-a0)*48);
    Sframe();
    if(st<0&&!Sget(9)&&Sget(0)==2) {st=now()-t0; printf("begins after %.0f ms\n",st);}
    if(now()-t0>nx){ nx+=1000; if(!getenv("Q")) printf("%4.0f s: state %d pos %6d  %2d of %2d  out %3d  ready %2d behind %2d  read %3d ms  under %d wait %d soft %d fast %d two %d\n",(now()-t0)/1000,Sget(0),Sget(1),Sget(2),Sget(3),Sget(4),Sget(5),Sget(6),Sget(7),Sget(8),Sget(9),!Sget(11),Sget(12),Sget(13));
      if(seek&&now()-t0>4000){Sseek(seek); printf("seek\n"); seek=0;} }
    double w=16-(now()-f0); if(w>0) usleep(w*1000/SPEED);
  }
  /* how even: the gaps between two pictures */
  double mx=0,s2=0,m=0; int n=0; for(int i=nNow/4;i+1<nNow;i++){double g=tNow[i+1]-tNow[i]; if(g>mx) mx=g; m+=g; s2+=g*g; n++;} m/=n; 
  double dev=s2/n-m*m; printf("%s speed %.0f two %d: made %d left out %d shown %d; gap mean %.1f dev %.1f max %.0f ms; sound breaks %d; draws %d\n",v[1],SPEED,TWO,Sget(10),Sget(4),nNow,m,dev>0?__builtin_sqrt(dev):0,mx,Sget(8),draws);
  if(getenv("PPM")){FILE*q=fopen(getenv("PPM"),"wb"); fprintf(q,"P6 1366 768 255\n"); unsigned*p=(unsigned*)glass; for(int i=0;i<1366*768;i++){fputc(p[i]>>16&255,q);fputc(p[i]>>8&255,q);fputc(p[i]&255,q);} fclose(q);}
  double q0=now(); Sclose(); printf("closed in %.0f ms\n",now()-q0); return 0;
}

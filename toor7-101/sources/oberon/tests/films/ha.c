#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <time.h>
extern void tinit(void) __asm__("Aac1.init");
extern int cfg(unsigned char*,int,int,int) __asm__("Aac1.Config"); extern int fr(unsigned char*,int,int,int) __asm__("Aac1.Frame");
extern double out[] __asm__("Aac1.out"); extern int rate __asm__("Aac1.rate"),chans __asm__("Aac1.chans"),why __asm__("Aac1.why"); extern char bad __asm__("Aac1.bad");
int main(int c,char**v){ tinit(); FILE*f=fopen(v[1],"rb"); fseek(f,0,2); long n=ftell(f); rewind(f); unsigned char*d=malloc(n+64); fread(d,1,n,f); fclose(f);
 int al=*(int*)d; int ok=cfg(d,n,4,al)&1; int cnt=*(int*)(d+4+al); long p=8+al; float*r=0; long rn=0; int ch=chans; 
 if(c>2){f=fopen(v[2],"rb"); fseek(f,0,2); rn=ftell(f)/4; rewind(f); r=malloc(rn*4); fread(r,4,rn,f); fclose(f);}
 double se=0,ss=0,mx=0; long pos=0; int nb=0; struct timespec a,b; clock_gettime(CLOCK_MONOTONIC,&a);
 for(int i=0;i<cnt;i++){int s=*(int*)(d+p); int g=fr(d,n,p+8,s)&1; p+=8+s; if(!g||bad){nb++; if(nb<4&&r) printf("frame %d: bad %d why %d\n",i,bad,why);}
  if(r&&g) for(int k=0;k<1024;k++) for(int q=0;q<chans;q++){ if(pos<rn){double x=out[q*1024+k]/32768,y=r[pos]; se+=(x-y)*(x-y); ss+=y*y; if(fabs(x-y)>mx) mx=fabs(x-y);} pos++; } }
 clock_gettime(CLOCK_MONOTONIC,&b); double t=b.tv_sec-a.tv_sec+(b.tv_nsec-a.tv_nsec)*1e-9;
 printf("config %d rate %d channels %d frames %d bad %d | signal/error %.1f dB, largest error %.6f (%ld of %ld) | %.2f s\n",ok,rate,chans,cnt,nb,r?10*log10(ss/(se+1e-30)):0,mx,pos,rn,t); return 0;}

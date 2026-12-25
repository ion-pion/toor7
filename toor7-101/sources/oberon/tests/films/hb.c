#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
/* stubs */
int m_open(char*n,int l){return open(n,O_RDONLY);} 
#define S(n) __asm__(n)
int mo(char*n,int l) S("Mesh8.OpenBig"); int mo(char*n,int l){return open(n,O_RDONLY);}
int mj(int h,int a) S("Mesh8.Jump"); int mj(int h,int a){return lseek(h,a,0);}
int ms(int h) S("Mesh8.Size"); int ms(int h){long c=lseek(h,0,1),e=lseek(h,0,2);lseek(h,c,0);return e>0x7fffffff?-1:e;}
int mf(int h,char*b,int l,int at,int n) S("Mesh8.Fetch"); int mf(int h,char*b,int l,int at,int n){ if(n>l-at)n=l-at; return read(h,b+at,n);}
void mc(int h) S("Mesh8.CloseFile"); void mc(int h){close(h);}
#define V(n) void S(n)
void a1(void) S("Http11.Stop"); void a1(void){} void a2(void) S("Http11.Extra"); void a2(void){} void a3(void) S("Http11.ToSink"); void a3(void){} void a4(void) S("Http11.AskWeb"); void a4(void){}
void a5(void) S("Http11.Allow"); void a5(void){} void a6(void) S("Http11.Poll"); void a6(void){} void a7(void) S("Http11.Sunk"); void a7(void){} void a8(void) S("Http11.Why"); void a8(void){}
void i1(void) S("Mesh8.init"); void i1(void){} void i2(void) S("Http11.init"); void i2(void){}
void binit(void) S("Box1.init"); void ropen(char*,int) S("Reel1.Open"); void rwork(void) S("Reel1.Work"); void beg(void) S("Box1.Begin"); void step(void) S("Box1.Step"); void more(void) S("Box1.More");
extern int st S("Box1.state"),n[] S("Box1.n"),off[] S("Box1.off"),siz[] S("Box1.siz"),dts[] S("Box1.dts"),cto[] S("Box1.cto"),dur S("Box1.dur"),codec[] S("Box1.codec"); extern char key[] S("Box1.key"),all S("Box1.all"),why[] S("Box1.why"),name[] S("Box1.name");
int main(int c,char**v){ binit(); ropen(v[1],strlen(v[1])+1); beg(); for(int i=0;i<4000&&st==0;i++){rwork();step();} fprintf(stderr,"state %d %s codecs %d %d dur %d\n",st,why,codec[0],codec[1],dur);
 if(c>2){ int jump(int) S("Box1.Jump"); extern int tries S("Box1.tries"); for(int a=2;a<c;a++){ int t=atoi(v[a]); int f=jump(t),i=0; for(;i<4000&&st==1&&n[0]==0&&!all;i++){more();rwork();} int w=i; for(;i<9000&&!all&&dts[n[0]-1]<t+20000;i++){more();rwork();} int k=-1; for(int j=0;j<n[0];j++) if(key[j]&1&&dts[j]+cto[j]<=t) k=j; printf("to %d: %d, begins %d, sound %d, key %d, steps %d tries %d dur %d all %d\n",t,f,dts[0],n[1]?dts[500000]:-1,k<0?-1:dts[k]+cto[k],w,tries,dur,all&1);} return 0;}
 for(int i=0;i<100000&&st==1&&!all;i++){ more(); rwork(); }
 for(int t=0;t<2;t++) for(int i=0;i<n[t];i++){int k=t*500000+i; printf("%d %d %d %d %d %d\n",t,dts[k],t?0:cto[i],siz[k],off[k],t?1:key[i]&1);} return 0;}

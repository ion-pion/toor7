#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <time.h>
#define S(n) __asm__(n)
void i1(void) S("Mesh8.init"); void i1(void){}
void ini(void) S("Ilyrium2.init"); void enc(void*,char*,int,char*,int,char*,int,int) S("Ilyrium2.Encrypt"); void dec(void*,char*,int,char*,int,char*,int,int) S("Ilyrium2.Decrypt"); void lng(void*,char*,int,char*,int,char*,int,int) S("Ilyrium2.Long"); void tra(void*,int,char*,int) S("Ilyrium2.Trajectory"); int ks(void*,char*,int) S("Ilyrium2.KeySeed"); extern int slow S("Ilyrium2.slow");
struct K{char ax[7]; int st[7]; int n; int px[13],py[13],pz[13];} k;
static unsigned char a[1<<21],b[1<<21],c[1<<21];
double msq(double) S("Math.sqrt"); double msq(double x){return sqrt(x);} void mi(void) S("Math.init"); void mi(void){}
int main(int n,char**v){ ini(); char iv[16],salt[8],sb[24]; const char*A="XYZXYZX"; for(int i=0;i<7;i++){k.ax[i]=A[i];k.st[i]=i;} for(int i=0;i<16;i++)iv[i]=i*37+11; for(int i=0;i<8;i++)salt[i]=i*91+5; for(int i=0;i<24;i++)sb[i]=i*53+7;
 tra(&k,7,sb,24); printf("seed %d (want -364316446)\n",ks(&k,salt,8)); char t[]="E pur si torque. Toor7-77 + ILYRIUM in Oberon!"; int l=strlen(t); enc(&k,iv,16,salt,8,t,64,l); for(int i=0;i<l;i++)printf("%02x",(unsigned char)t[i]); puts("\n60bb1671cc278233c85d29ddcabaf1a39a56bd67debf89e89057d5e80867f4e35e36a9eb3c976ee688a35d5ffb7a70a6cf1332b091 (want, last part)");
 int N=atoi(v[1]); srand(atoi(v[2])); long bad=0; for(int r=0;r<atoi(v[3]);r++){ for(int i=1;i<7;i++){k.ax[i]="XYZ"[rand()%3];k.st[i]=rand()%7;} for(int i=0;i<16;i++)iv[i]=rand(); for(int i=0;i<8;i++)salt[i]=rand(); for(int i=0;i<24;i++)sb[i]=rand(); tra(&k,5+rand()%9,sb,24); for(int i=0;i<N;i++)a[i]=b[i]=c[i]=rand(); enc(&k,iv,16,salt,8,a,sizeof a,N); lng(&k,iv,16,salt,8,b,sizeof b,N); bad+=memcmp(a,b,N)!=0; dec(&k,iv,16,salt,8,a,sizeof a,N); bad+=memcmp(a,c,N)!=0; }
 printf("different: %ld, slow way %d times\n",bad,slow); clock_t t0=clock(); enc(&k,iv,16,salt,8,a,sizeof a,300000); printf("quick %.0f KB/s\n",300000/1024./((clock()-t0)/1e6)); t0=clock(); lng(&k,iv,16,salt,8,a,sizeof a,10000); printf("long %.0f KB/s\n",10000/1024./((clock()-t0)/1e6)); }

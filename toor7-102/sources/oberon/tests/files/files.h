#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <time.h>
#include <unistd.h>
#include <fcntl.h>
#include <dirent.h>
#include <sys/stat.h>
#include <sys/random.h>
#define S(n) __asm__(n)
static char root[200]="."; static char*P(char*n){ char nb[700]; if(n[0]==58){ snprintf(nb,700,"/%s",n+1); n=nb;} static char q[4][600]; static int i; i=(i+1)&3; if(n[0]=='/')snprintf(q[i],600,"%s%s",root,n); else snprintf(q[i],600,"%s/PIXIPOGO/%s",root,n); return q[i]; }
double msq(double) S("Math.sqrt"); double msq(double x){return sqrt(x);} void mi(void) S("Math.init"); void mi(void){} void i1(void) S("Mesh8.init"); void i1(void){} void i2(void) S("Clock.init"); void i2(void){} void i3(void) S("File.init"); void i3(void){}
int clk(void) S("Clock.Ms"); int clk(void){struct timespec t;clock_gettime(1,&t);return t.tv_sec*1000+t.tv_nsec/1000000;}
int oB(char*n,int l) S("Mesh8.OpenBig"); int oB(char*n,int l){return open(P(n),O_RDONLY);} int oF(char*n,int l) S("Mesh8.OpenFile"); int oF(char*n,int l){return open(P(n),O_RDONLY);}
int jm(int h,int a) S("Mesh8.Jump"); int jm(int h,int a){ if(a<0)return lseek(h,0,1); return lseek(h,a,0);} int sz(int h) S("Mesh8.Size"); int sz(int h){struct stat t;fstat(h,&t);return t.st_size;}
int ft(int h,char*b,int l,int at,int n) S("Mesh8.Fetch"); int ft(int h,char*b,int l,int at,int n){ if(at<0||at>=l)return 0; if(n>l-at)n=l-at; return read(h,b+at,n);}
int stx=1<<30; int stf(int h,char*b,int l,int at,int n) S("Mesh8.Store"); int stf(int h,char*b,int l,int at,int n){ if(at<0||at>=l)return 0; if(n>l-at)n=l-at; if(n>stx)n=stx; stx-=n; return n?write(h,b+at,n):-28;}
void cl(int h) S("Mesh8.CloseFile"); void cl(int h){close(h);} int cr(char*n,int l) S("Mesh8.Create"); int cr(char*n,int l){return open(P(n),O_RDWR|O_CREAT|O_TRUNC,0644);} int ap(char*n,int l) S("Mesh8.Append"); int ap(char*n,int l){return open(P(n),O_RDWR|O_CREAT|O_APPEND,0644);}
int inf(char*n,int l) S("Mesh8.Info"); int inf(char*n,int l){struct stat t; if(stat(P(n),&t))return -1; return S_ISDIR(t.st_mode)?1:t.st_size*2;}
int by(char*n,int l) S("Mesh8.Bytes"); int by(char*n,int l){struct stat t; if(stat(P(n),&t)||S_ISDIR(t.st_mode)||t.st_size>2147483647)return -1; return t.st_size;}
int rn(char*a,int l,char*b,int m) S("Mesh8.Rename"); 
int rn(char*a,int l,char*b,int m){ if(access(P(b),0)==0)return 0; return rename(P(a),P(b))==0;} int dl(char*n,int l) S("Mesh8.Delete"); int dl(char*n,int l){return unlink(P(n))==0;}
int room=1000000; int rm_(void) S("Mesh8.Room"); int rm_(void){return room;} int od(void) S("Mesh8.OnDisk"); int od(void){return 0;} int wd(char*n,int l) S("Mesh8.Word"); int wd(char*n,int l){printf("word %s\n",n);return 0;}
void md(char*n,int l) S("Mesh8.MakeDir"); void md(char*n,int l){mkdir(P(n),0755);} void dc(char*b,int l) S("Mesh8.Dice"); void dc(char*b,int l){getrandom(b,l,0);}
int en(char*d,int l,int k,char*o,int m) S("Mesh8.Entry"); int en(char*d,int l,int k,char*o,int m){ DIR*D=opendir(P(d)); if(!D)return -1; struct dirent*e; int r=-1; while((e=readdir(D))){ if(!strcmp(e->d_name,".")||!strcmp(e->d_name,".."))continue; if(k--==0){ char q[900]; snprintf(q,900,"%s/%s",P(d),e->d_name); struct stat t; stat(q,&t); if((int)strlen(e->d_name)>=m)r=-2; else {strcpy(o,e->d_name); r=t.st_size*2; if(S_ISDIR(t.st_mode))r=r*0+1;} break;} } closedir(D); return r;}
int nopen; FILE*__real_fopen(const char*,const char*); FILE*__wrap_fopen(const char*n,const char*m){FILE*f=__real_fopen(P((char*)n),m); if(f)nopen++; return f;} int __real_remove(const char*); int __wrap_remove(const char*n){return __real_remove(P((char*)n));} int __real_fclose(FILE*); int __wrap_fclose(FILE*f){nopen--; return __real_fclose(f);}
int __real_fputc(int,FILE*); int __wrap_fputc(int c,FILE*f){ if(stx<=0)return -1; stx--; return __real_fputc(c,f);}

// random test of Fat9 on an image: a model in memory is compared with what Fat9 gives back
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <unistd.h>
#include <fcntl.h>
extern int Fat9_open(char*,int) __asm__("Fat9.Open"); extern int Fat9_create(char*,int) __asm__("Fat9.Create");
extern void Fat9_close(int) __asm__("Fat9.Close"); extern void Fat9_drop(int) __asm__("Fat9.Drop"); extern void Fat9_write(int,int) __asm__("Fat9.Write");
extern int Fat9_read(int) __asm__("Fat9.Read"); extern int Fat9_block(int,int,int) __asm__("Fat9.Block"); extern _Bool Fat9_put(int,int,int) __asm__("Fat9.Put");
extern int Fat9_room(void) __asm__("Fat9.Room"); extern _Bool Fat9_mkdir(char*,int) __asm__("Fat9.MakeDir"); extern _Bool Fat9_delete(char*,int) __asm__("Fat9.Delete");
extern int Fat9_seek(int,int) __asm__("Fat9.Seek"); extern _Bool Fat9_entry(char*,int,int,char*,int,int*,int*) __asm__("Fat9.Entry");
extern _Bool Fat9_dir(char*,int) __asm__("Fat9.Dir"); extern _Bool Fat9_next(char*,int,int*,int*) __asm__("Fat9.Next");
extern _Bool Fat9_mount(void) __asm__("Fat9.MountDisk"); extern void Fat9_init(void) __asm__("Fat9.init");
extern _Bool Fat9_err __asm__("Fat9.err"), Fat9_ok __asm__("Fat9.closedOk"), Fat9_verbose __asm__("Fat9.verbose");
int fd, nd, lo, hi, refused; long nr, nw; int failat=-1;
void D_init(void) __asm__("Disk1.init"); void D_init(void){}
void D_start(int) __asm__("Disk1.Start"); int D_n __asm__("Disk1.n"), D_found __asm__("Disk1.found"), D_other __asm__("Disk1.other"); int D_size[4] __asm__("Disk1.size"); char D_model[4][44] __asm__("Disk1.model");
void D_start(int m){ if(m&4095) abort(); D_n=1; D_size[0]=lseek(fd,0,2)/512; strcpy(D_model[0],"IMAGE"); }
void D_use(int) __asm__("Disk1.Use"); void D_use(int k){lo=hi=0;}
void D_fence(int,int) __asm__("Disk1.Fence"); void D_fence(int a,int n){lo=a;hi=a+n;}
_Bool D_flush(void) __asm__("Disk1.Flush"); _Bool D_flush(void){return 1;}
_Bool D_sec(_Bool,int,int,int) __asm__("Disk1.Sectors");
_Bool D_sec(_Bool w,int l,int n,int a){ if(l<0||n<1||n>128||l>D_size[0]-n) {printf("out of the disk %d %d\n",l,n);return 0;}
  if(w&&(l<lo||l+n>hi)){refused++;printf("REFUSED %d\n",l);return 0;} if(w)nw++;else nr++; if(failat>=0&&nw+nr>failat) return 0;
  long r=w?pwrite(fd,(void*)(intptr_t)a,n*512,(long)l*512):pread(fd,(void*)(intptr_t)a,n*512,(long)l*512); return r==n*512; }
int xinb(void); int xinb(void){return 0x12;}
#define L(s) s,(int)strlen(s)+1
#define MF 400
struct F{char p[300];unsigned char*d;int n;}f[MF];int nf;
static unsigned char big[4<<20], buf[4<<20];
static const char*parts[]={"a","Song","IMG_2026122","long name with spaces ","ăîșț în balon ","x+y=z ","UPPER","MiXeD","日本語","😀 ","dot.dot.","Toor7-91"};
static const char*ext[]={".mp3",".TXT",".jpeg",".Mod","",".webp",".c"};
static const char*dirs[]={"","PIXIPOGO/","MUSIC/","SHARED/","MUSIC/Album ăâ/"};
int low(int c){return c>='A'&&c<='Z'?c+32:c;}
int same(char*a,char*b){while(*a&&low(*a)==low(*b))a++,b++;return low(*a)==low(*b);}
int find(char*p){for(int i=0;i<nf;i++)if(same(f[i].p,p))return i;return -1;}
void die(const char*s,char*p){printf("FAIL %s %s\n",s,p);exit(2);}
void check(int i,int how){ int h=Fat9_open(L(f[i].p)); if(h<0)die("open",f[i].p); int n=0;
  if(how==0){ while(n<=f[i].n){int c=Fat9_read(h); if(c<0)break; buf[n++]=c;} }
  else if(how==1){ int k; do{ int w=1+rand()%70000; k=Fat9_block(h,(int)(intptr_t)buf+n,w); n+=k;}while(k>0); }
  else { for(int t=0;t<20&&f[i].n;t++){int p=rand()%f[i].n; Fat9_seek(h,p); int w=rand()%40000; int k=rand()&1?Fat9_block(h,(int)(intptr_t)buf,w):-1; if(k<0){k=0;int c;while(k<w&&(c=Fat9_read(h))>=0)buf[k++]=c;} int e=f[i].n-p<w?f[i].n-p:w; if(k!=e||memcmp(buf,f[i].d+p,k))die("seek",f[i].p);} Fat9_close(h); return; }
  if(n!=f[i].n||memcmp(buf,f[i].d,n)){printf("%d %d how %d\n",n,f[i].n,how);die("content",f[i].p);} Fat9_close(h);}
int main(int c,char**v){ setvbuf(stdout,0,_IONBF,0); fd=open(v[1],O_RDWR); int seed=atoi(v[2]),ops=atoi(v[3]); srand(seed); if(c>4)failat=atoi(v[4]); Fat9_init(); Fat9_verbose=seed==1;
 if(!Fat9_mount()){printf("no mount\n");return 1;} int r0=Fat9_room(); if(seed==1)printf("room %d KB\n",r0);
 Fat9_mkdir(L("MUSIC"));Fat9_mkdir(L("SHARED"));Fat9_mkdir(L("MUSIC/Album ăâ"));
 for(int o=0;o<ops&&!Fat9_err;o++){ int a=rand()%100;
  if(a<55){ char p[300]; sprintf(p,"%s%s%s%s",dirs[rand()%5],parts[rand()%12],parts[rand()%12],ext[rand()%7]); if(rand()%3==0)sprintf(p+strlen(p),"%d.q",rand()%1000);
    int n=rand()%4==0?rand()%3000000:rand()%60000; if(rand()%20==0)n=0; if(rand()%6==0)n=n/4096*4096; for(int i=0;i<n;i+=4)*(int*)(big+i)=rand();
    int h=Fat9_create(L(p)); if(h<0)die("create",p); int m=rand()%3,i=0;
    if(m==0&&n<200000)for(i=0;i<n;i++)Fat9_write(h,big[i]);
    else while(i<n){int k=m==1?32768:1+rand()%50000;if(k>n-i)k=n-i;if(!Fat9_put(h,(int)(intptr_t)big+i,k)){if(!Fat9_err&&Fat9_room()>200)die("put",p);break;}i+=k;}
    if(rand()%12==0){Fat9_drop(h);continue;}
    Fat9_close(h); if(!Fat9_ok){ if(Fat9_err)break; if(Fat9_room()>8000)die("close",p); int j=find(p); if(j>=0&&i<n)check(j,1); continue;}
    int j=find(p); if(j<0){j=nf++;if(nf>=MF)break;strcpy(f[j].p,p);}else free(f[j].d); f[j].d=malloc(n+8);memcpy(f[j].d,big,n);f[j].n=n; check(j,rand()%3);
  } else if(a<75&&nf){int i=rand()%nf;check(i,rand()%3);}
  else if(a<92&&nf){int i=rand()%nf;if(!Fat9_delete(L(f[i].p)))die("delete",f[i].p);if(Fat9_open(L(f[i].p))>=0)die("still there",f[i].p);free(f[i].d);f[i]=f[--nf];}
  else { const char*ds[]={"PIXIPOGO","MUSIC","SHARED"}; char*D=(char*)ds[rand()%3]; int cnt=0,want=0; char nm[300];int sz,dd; int two=rand()&1;
    for(int i=0;i<nf;i++){int l=strlen(D);if(!strncmp(f[i].p,D,l)&&f[i].p[l]=='/'&&!strchr(f[i].p+l+1,'/'))want++;}
    if(two){for(int k=0;Fat9_entry(D,strlen(D)+1,k,nm,300,&sz,&dd);k++){if(dd)continue;char q[600];sprintf(q,"%s/%s",D,nm);int j=find(q);if(j<0){if(strstr(q,".ELF")||strstr(q,"KEEP"))continue;die("extra",q);}if(strcmp(f[j].p,q)&&0)die("case",q);if(sz!=f[j].n)die("size",q);cnt++;if(rand()%9==0)check(j,1);}}
    else {Fat9_dir(D,strlen(D)+1);while(Fat9_next(nm,300,&sz,&dd)){if(dd)continue;char q[600];sprintf(q,"%s/%s",D,nm);int j=find(q);if(j<0){if(strstr(q,".ELF"))continue;die("extra",q);}cnt++;}}
    if(cnt!=want){printf("%d %d\n",cnt,want);die("count",D);} }
 }
 int e=Fat9_err; if(!e)for(int i=0;i<nf;i++)check(i,i%3);
 FILE*m=fopen("model.txt","w"); for(int i=0;i<nf;i++){unsigned s=0;for(int j=0;j<f[i].n;j++)s=s*31+f[i].d[j];fprintf(m,"%d %u %s\n",f[i].n,s,f[i].p);}fclose(m);
 printf("seed %d: %d files, reads %ld writes %ld refused %d err %d room %d\n",seed,nf,nr,nw,refused,e,Fat9_room()); return refused||(e&&failat<0); }

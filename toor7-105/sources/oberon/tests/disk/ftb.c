// random test of Fat9 (Toor7-92) on an image: files and folders in a model, against what Fat9 gives back. With Append, Rename, RemoveDir.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <unistd.h>
#include <fcntl.h>
extern int F_open(char*,int) __asm__("Fat9.Open"); extern int F_create(char*,int) __asm__("Fat9.Create"); extern int F_append(char*,int) __asm__("Fat9.Append");
extern void F_close(int) __asm__("Fat9.Close"); extern void F_drop(int) __asm__("Fat9.Drop"); extern void F_write(int,int) __asm__("Fat9.Write");
extern int F_read(int) __asm__("Fat9.Read"); extern int F_block(int,int,int) __asm__("Fat9.Block"); extern _Bool F_put(int,int,int) __asm__("Fat9.Put");
extern void F_idle(void) __asm__("Fat9.Idle"); extern int F_freecl __asm__("Fat9.freeCl"); int D_cur __asm__("Disk1.cur");
extern int F_room(void) __asm__("Fat9.Room"); extern _Bool F_mkdir(char*,int) __asm__("Fat9.MakeDir"); extern _Bool F_delete(char*,int) __asm__("Fat9.Delete");
extern _Bool F_rename(char*,int,char*,int) __asm__("Fat9.Rename"); extern _Bool F_rmdir(char*,int) __asm__("Fat9.RemoveDir"); extern int F_size(int) __asm__("Fat9.Size");
extern _Bool F_info(char*,int,int*,int*) __asm__("Fat9.Info");
extern _Bool F_dir(char*,int) __asm__("Fat9.Dir"); extern _Bool F_next(char*,int,int*,int*) __asm__("Fat9.Next");
extern _Bool F_mount(void) __asm__("Fat9.MountDisk"); extern void F_init(void) __asm__("Fat9.init");
extern _Bool F_err __asm__("Fat9.err"), F_ok __asm__("Fat9.closedOk"), F_verbose __asm__("Fat9.verbose");
int fd, lo, hi, refused; long nr, nw; long failat=-1;
void D_init(void) __asm__("Disk1.init"); void D_init(void){}
void D_start(int) __asm__("Disk1.Start"); int D_n __asm__("Disk1.n"), D_found __asm__("Disk1.found"), D_other __asm__("Disk1.other"); int D_size[4] __asm__("Disk1.size"); char D_model[4][44] __asm__("Disk1.model");
void D_start(int m){ if(m&4095) abort(); D_n=1; D_size[0]=lseek(fd,0,2)/512; strcpy(D_model[0],"IMAGE"); }
void D_use(int) __asm__("Disk1.Use"); void D_use(int k){lo=hi=0;}
void D_fence(int,int) __asm__("Disk1.Fence"); void D_fence(int a,int n){lo=a;hi=a+n;}
_Bool D_flush(void) __asm__("Disk1.Flush"); _Bool D_flush(void){return failat<0||nw+nr<=failat;}
_Bool D_sec(_Bool,int,int,int) __asm__("Disk1.Sectors");
_Bool D_sec(_Bool w,int l,int n,int a){ if(l<0||n<1||n>128||l>D_size[0]-n) {printf("out of the disk %d %d\n",l,n);return 0;}
  if(w&&(l<lo||l+n>hi)){refused++;printf("REFUSED %d\n",l);return 0;} if(w)nw++;else nr++; if(failat>=0&&nw+nr>failat) return 0;
  long r=w?pwrite(fd,(void*)(intptr_t)a,n*512,(long)l*512):pread(fd,(void*)(intptr_t)a,n*512,(long)l*512); return r==n*512; }
unsigned char xinb(void); unsigned char xinb(void){return 0x12;}
#define L(s) s,(int)strlen(s)+1
#define MF 500
struct F{char p[256];unsigned char*d;int n,dir;}f[MF];int nf;   // folders too; f[].p = the whole path
static unsigned char big[1<<20], buf[8<<20];
int low(int c){return c>='A'&&c<='Z'?c+32:c;}
int same(const char*a,const char*b){while(*a&&low(*a)==low(*b))a++,b++;return low(*a)==low(*b);}
int find(char*p){for(int i=0;i<nf;i++)if(same(f[i].p,p))return i;return -1;}
int inside(const char*p,const char*d){while(*d&&low(*d)==low(*p))d++,p++;return !*d&&*p=='/';}
int kids(int i){for(int j=0;j<nf;j++)if(inside(f[j].p,f[i].p))return 1;return 0;}
char now[1200]="";   // what is being done (for the run that breaks off)
void dump(const char*name){FILE*m=fopen(name,"w"); for(int i=0;i<nf;i++){unsigned s=7;for(int j=0;j<f[i].n;j++)s=s*31+f[i].d[j];fprintf(m,"%d %d %u %s\n",f[i].dir,f[i].n,s,f[i].p);}fclose(m);}
void die(const char*s,const char*p){printf("FAIL %s | %s | %s\n",s,p,now);exit(2);}
int rd(char*p,int how){int h=F_open(L(p));if(h<0)return -1;int n=0,k;if(how){do{k=F_block(h,(int)(intptr_t)buf+n,1+rand()%70000);n+=k;}while(k>0);}else{int c;while((c=F_read(h))>=0)buf[n++]=c;}F_close(h);return n;}
void check(int i){ if(F_err)return; if(f[i].dir){int s,d;if((!F_info(L(f[i].p),&s,&d)||!d)&&!F_err)die("folder",f[i].p);return;} int n=rd(f[i].p,rand()%4); if(F_err)return; if(n!=f[i].n||memcmp(buf,f[i].d,n)){printf("%d %d\n",n,f[i].n);die("content",f[i].p);} }
static const char*parts[]={"a","Song","IMG_2026122","long name with spaces ","ăîșț în balon ","x+y=z ","UPPER","MiXeD","readme","b.c.d."};
static const char*ext[]={".mp3",".TXT",".jpeg",".Mod","",".webp"};
int adir(void){int c[MF],k=0;for(int i=0;i<nf;i++)if(f[i].dir)c[k++]=i;return k?c[rand()%k]:-1;}
int afile(void){int c[MF],k=0;for(int i=0;i<nf;i++)if(!f[i].dir)c[k++]=i;return k?c[rand()%k]:-1;}
int depth(char*p){int k=0;while(*p)k+=*p++=='/';return k;}
void name(char*p,int d){ if(d>=0&&strlen(f[d].p)<130&&depth(f[d].p)<4)sprintf(p,"%s/",f[d].p);else *p=0; sprintf(p+strlen(p),"%s%s",parts[rand()%10],ext[rand()%6]); if(rand()%2)sprintf(p+strlen(p)-0,"%d",rand()%40); }
int main(int c,char**v){ setvbuf(stdout,0,_IONBF,0); fd=open(v[1],O_RDWR); int seed=atoi(v[2]),ops=atoi(v[3]); srand(seed); if(c>4)failat=atol(v[4]); F_init(); F_verbose=0;
 if(!F_mount()){printf("no mount\n");return 1;} int cnt[12]={0}, no[12]={0};
 for(int o=0;o<ops&&!F_err;o++){ int a=rand()%100; char p[400],q[400]; int d=rand()%4?adir():-1; dump("model0.txt"); 
  if(rand()%3==0)F_idle(); int room=rand()%2?F_room():0;
  if(a<22){ name(p,d); int j=find(p); int n=rand()%6==0?rand()%900000:rand()%30000; if(rand()%12==0)n=0; if(rand()%6==0)n=n/4096*4096; for(int i=0;i<n;i+=4)*(int*)(big+i)=rand(); sprintf(now,"create %s",p);
    int h=F_create(L(p)); if(h<0){if(F_err)break;die("create",p);} int all=1; for(int i=0;i<n;){int k=1+rand()%50000;if(k>n-i)k=n-i;if(!F_put(h,(int)(intptr_t)big+i,k)){all=0;break;}i+=k;}
    F_close(h); if(F_err)break; if(j>=0&&f[j].dir){ if(F_ok)die("a file over a folder",p); no[0]++; continue; }
    if(!F_ok){ if(room>n/1024+200)die("close",p); no[0]++; if(j>=0)check(j); else if(F_open(L(p))>=0)die("half a file",p); continue; } if(!all)die("said it is all there",p);
    if(j<0){if(nf>=MF-2)break;j=nf++;f[j].dir=0;f[j].d=0;} strcpy(f[j].p,p); free(f[j].d); f[j].d=malloc(n+8); memcpy(f[j].d,big,n); f[j].n=n; cnt[0]++; check(j);
  } else if(a<47){ int j=afile(); if(j<0||rand()%9==0){name(p,d);j=find(p);if(j>=0&&f[j].dir)continue;}else strcpy(p,f[j].p); sprintf(now,"append %s",p); int old=j<0?0:f[j].n;
    int h=F_append(L(p)); if(h<0){if(F_err)break;die("append",p);} if(j>=0){ // while it is open nobody else touches it
      int h2=F_append(L(p)); if(h2>=0)die("two at the end of one file",p); if(rand()%3==0&&F_delete(L(p))&&!F_err)die("deleted under it",p); if(rand()%3==0&&F_rename(L(p),L("away"))&&!F_err)die("renamed under it",p);
      if(rand()%3==0){int h3=F_create(L(p));if(h3>=0){F_write(h3,65);F_close(h3);if(F_ok&&!F_err)die("replaced under it",p);}} int k=afile(); if(k>=0&&k!=j&&rand()%3==0&&F_rename(L(f[k].p),L(p))&&!F_err)die("replaced by another name",p); }
    int n=0,want=0; for(int t=1+rand()%5;t>0;t--){int k=rand()%5==0?rand()%120000:rand()%3000; if(rand()%8==0)k=k/512*512; for(int i=0;i<k;i++)big[want+i]=rand(); want+=k; if(rand()%2&&k<4000){for(int i=want-k;i<want;i++)F_write(h,big[i]);}else F_put(h,(int)(intptr_t)big+want-k,k); if(want>800000)break;}
    n=F_size(h)-old; if(F_err)break; if(n!=want&&room>want/1024+200)die("append is short",p); F_close(h); if(F_err)break; if((n==want)!=F_ok&&room>want/1024+200)die("append says",p);
    if(j<0){ if(!F_ok){no[1]++;continue;} if(nf>=MF-2)break; j=nf++;strcpy(f[j].p,p);f[j].dir=0;f[j].d=0;f[j].n=0;} f[j].d=realloc(f[j].d,old+n+8); memcpy(f[j].d+old,big,n); f[j].n=old+n; cnt[1]++; if(n<want)no[1]++; check(j);
  } else if(a<72){ if(!nf)continue; int i=rand()%nf; strcpy(p,f[i].p); int j=afile(); if(rand()%4==0&&j>=0)strcpy(q,f[j].p); else if(rand()%5==0){strcpy(q,p);for(char*s=strrchr(q,'/')?strrchr(q,'/'):q;*s;s++)if(rand()%2)*s=(*s>='a'&&*s<='z')?*s-32:low(*s);} else name(q,d);
    j=find(q); int can=1; if(f[i].dir&&(inside(q,p)||(j>=0&&j!=i)))can=0; if(j>=0&&j!=i&&f[j].dir)can=0; char par[400]; strcpy(par,q); char*s=strrchr(par,'/'); if(s){*s=0; if(find(par)<0||!f[find(par)].dir)can=0;} sprintf(now,"rename %s -> %s",p,q);
    _Bool r=F_rename(L(p),L(q)); if(F_err)break; if(r&&!can)die("rename that cannot be",q); if(!r&&can&&room>200)die("rename",q); if(!r){no[2]++;check(i);if(j>=0)check(j);continue;} cnt[2]++;
    if(j>=0&&j!=i){free(f[j].d);f[j].d=0;strcpy(q,f[j].p);} /* what was there keeps its letters */ int l=strlen(p); if(f[i].dir)for(int k=0;k<nf;k++)if(inside(f[k].p,p)){char t[600];sprintf(t,"%s%s",q,f[k].p+l);if(strlen(t)>250)die("long",t);strcpy(f[k].p,t);}
    strcpy(f[i].p,q); if(j>=0&&j!=i){char*x=f[i].p;(void)x;int g=i;f[j]=f[--nf];if(g==nf)g=j;i=g;} check(i); if(!same(p,q)){int sz,dd;if(F_info(L(p),&sz,&dd))die("the old name is still there",p);}
  } else if(a<82){ name(p,d); int j=find(p); sprintf(now,"mkdir %s",p); _Bool r=F_mkdir(L(p)); if(F_err)break; if(j>=0){if(r!=f[j].dir)die("mkdir on",p);continue;} if(!r){if(room>200)die("mkdir",p);no[3]++;continue;} if(nf>=MF-2)break; j=nf++; strcpy(f[j].p,p);f[j].dir=1;f[j].n=0;f[j].d=0;cnt[3]++;
  } else if(a<90){ int i=rand()%3?adir():(nf?rand()%nf:-1); if(i<0)continue; int can=f[i].dir&&!kids(i); sprintf(now,"rmdir %s",f[i].p); int h=-1; if(can&&rand()%4==0){sprintf(q,"%s/busy",f[i].p);h=F_create(L(q));F_write(h,1);can=0;} _Bool r=F_rmdir(L(f[i].p)); if(F_err)break; if(r!=can)die(can?"rmdir":"rmdir that cannot be",f[i].p); if(h>=0)F_drop(h); if(F_err)break; if(!r){no[4]++;continue;} cnt[4]++; strcpy(p,f[i].p); f[i]=f[--nf]; int sz,dd; if(F_info(L(p),&sz,&dd))die("still there",p);
  } else if(a<95){ int i=afile(); if(i<0)continue; sprintf(now,"delete %s",f[i].p); if(!F_delete(L(f[i].p))){if(F_err)break;die("delete",f[i].p);} if(F_err)break; free(f[i].d); f[i]=f[--nf]; cnt[5]++;
  } else { int i=rand()%8==0?-1:adir(); char*D=i<0?"":f[i].p; int want=0,got=0; for(int k=0;k<nf;k++){ if(i<0?!strchr(f[k].p,'/'):(inside(f[k].p,D)&&!strchr(f[k].p+strlen(D)+1,'/')))want++; } char nm[300]; int sz,dd; F_dir(D,strlen(D)+1); while(F_next(nm,300,&sz,&dd)){ char t[700]; if(*D)sprintf(t,"%s/%s",D,nm);else strcpy(t,nm); int j=find(t); if(j<0){if(same(t,"PIXIPOGO"))continue;die("extra",t);} if(strcmp(strrchr(f[j].p,'/')?strrchr(f[j].p,'/')+1:f[j].p,nm))die("letters of the name",t); if(sz!=f[j].n)die("size",t); got++; } if(F_err)break; if(got!=want){printf("%d %d\n",got,want);die("count",D);} cnt[6]++; }
  now[0]=0; if(F_err)dump("model0.txt");
 }
 int e=F_err; if(!e)while(F_freecl<0)F_idle(); if(!e)for(int i=0;i<nf;i++)check(i); if(!e)dump("model0.txt"); dump("model.txt"); FILE*m=fopen("now.txt","w");fprintf(m,"%s\n",now);fclose(m);
 printf("seed %d: %d things; done create %d append %d rename %d mkdir %d rmdir %d delete %d list %d; refused/full %d %d %d %d %d; r %ld w %ld outside %d err %d room %d KB\n",seed,nf,cnt[0],cnt[1],cnt[2],cnt[3],cnt[4],cnt[5],cnt[6],no[0],no[1],no[2],no[3],no[4],nr,nw,refused,e,e?0:F_room()); return refused||(e&&failat<0)?3:0; }

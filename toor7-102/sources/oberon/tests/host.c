// host.c: runs a Toor7 fairy (OBERON.ELF) on Linux for tests: maps it at 512 GB, answers its calls (seccomp -> SIGSYS), gives it traps, a screen and a script of input.
// host DIR WxH SCRIPT : DIR holds PIXIPOGO/. The script is read one action each time the program sleeps.
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <unistd.h>
#include <fcntl.h>
#include <errno.h>
#include <signal.h>
#include <time.h>
#include <dirent.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <poll.h>
#include <ucontext.h>
#include <elf.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <sys/prctl.h>
#include <stddef.h>
#include <linux/seccomp.h>
#include <linux/filter.h>
#include <sys/syscall.h>
#define B 0x8000000000ULL
static uint32_t *fb,*in; static int W=1280,H=800; static size_t size; static uint64_t trap,armed; static char root[512]; static FILE*script; static struct timespec t0; static int brk_pending;
static char kw[300]; static char lines[64][400]; static int lr,lw; static long skew;
static int ms(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return (t.tv_sec-t0.tv_sec)*1000+(t.tv_nsec-t0.tv_nsec)/1000000+skew;}
static void path(char*o,const char*n){ if(*n==':')sprintf(o,"%s/%s",root,n+1); else if(*n=='/')sprintf(o,"%s%s",root,n); else sprintf(o,"%s/PIXIPOGO/%s",root,n);}
static void key(int c){int n=in[16]+1;in[15]=c;in[32+n%32]=c;in[31]=1364804939;in[16]=n;}
static void shot(const char*f){FILE*o=fopen(f,"wb");fprintf(o,"P6 %d %d 255\n",W,H);unsigned char*b=malloc(W*3);for(int y=0;y<H;y++){for(int x=0;x<W;x++){uint32_t c=fb[8+y*W+x];b[3*x]=c>>16;b[3*x+1]=c>>8;b[3*x+2]=c;}fwrite(b,3,W,o);}fclose(o);free(b);}
static struct{int pid,in,out,code;}P[64]; static int pf[2][16];   // pipes: index -> fd
static FILE*wav; static int under,sect; static void sound(void){ // the sound card: takes from the ring what its time says
  if(getenv("NOSOUND"))return; in[20]=1398099506; in[23]=48000; static int t0,on; int t=ms(); static int rest; int len=20*W-2; uint32_t*r=fb+8+(H-20)*W; if(r[len]!=1398099506){t0=t;on=0;return;} if(!on){on=1;t0=t;sect++;}
  int n=(t-t0)*48; t0=t; if(!wav&&getenv("WAV"))wav=fopen(getenv("WAV"),"wb"); int wr=r[len+1],tk=in[21]; if(wr-tk>len||wr-tk<0)tk=wr; while(n-->0){ short v=0; if(tk-wr<0){v=r[((tk%len)+len)%len];tk++;}else under++; if(wav)fwrite(&v,2,1,wav);} in[21]=in[22]=tk; in[24]=under; }
static int step(void){ char l[1000]; if(!script||!fgets(l,1000,script))return 0; l[strcspn(l,"\n")]=0; int a,b,c;
  if(!strncmp(l,"type ",5)){ static int k=0; long p=ftell(script); (void)p; for(char*s=l+5;*s;s++){key(*s=='\\'&&s[1]=='n'?(s++,1066):(unsigned char)*s); if((s-l-5)%20==19){k++;}} }
  else if(sscanf(l,"key %d",&a)==1)key(a); else if(sscanf(l,"mod %d",&a)==1)in[5]=a;
  else if(sscanf(l,"mouse %d %d %d",&a,&b,&c)==3){ if((c&1)&&!(in[0]&1))in[3]++; in[1]=a;in[2]=b;in[4]=c;in[0]=c&1;}
  else if(!strncmp(l,"shot ",5))shot(l+5); else if(!strncmp(l,"line ",5)){strcpy(lines[lw++%64],l+5);} else if(!strncmp(l,"say ",4)){fprintf(stderr,"== %s (%d ms)\n",l+4,ms());}
  else if(sscanf(l,"wait %d",&a)==1)skew+=a; else if(sscanf(l,"sleep %d",&a)==1)usleep(a*1000); else if(!strcmp(l,"break"))brk_pending=1; else if(!strcmp(l,"quit")){if(wav)fclose(wav);if(sect)fprintf(stderr,"sound: %d times on, %d samples missing\n",sect,under);_exit(0);}; return 1;}
static long lc[6]; static long call(ucontext_t*u){ greg_t*g=u->uc_mcontext.gregs; lc[0]=g[REG_RAX];lc[1]=g[REG_RDI];lc[2]=g[REG_RSI];lc[3]=g[REG_RDX];lc[4]=g[REG_R10];lc[5]=g[REG_RIP]; long nr=g[REG_RAX],a=g[REG_RDI],b=g[REG_RSI],c=g[REG_RDX],d=g[REG_R10],e=g[REG_R8]; char p[1400],q[1400]; struct stat st;
  switch(nr){
  case 0: fprintf(stderr,"exit %ld\n",a); _exit(a&255);
  case 1: if(a<=2){fwrite((void*)b,1,c,stdout);fflush(stdout);return c;} return write(a,(void*)b,c);
  case 2: return a==0?0:read(a,(void*)b,c);
  case 3: path(p,(char*)a); { int f=open(p,b?O_RDWR|O_CREAT|O_TRUNC:O_RDONLY,0666); if(f>=0&&!fstat(f,&st)&&S_ISDIR(st.st_mode)){close(f);f=-1;} return f<0?-1:f; }
  case 4: return close(a);
  case 5: sound(); return ms();
  case 6: sound(); if(!step()&&script){if(wav)fclose(wav);if(sect)fprintf(stderr,"sound: %d times on, %d samples missing\n",sect,under);fprintf(stderr,"script done %d ms\n",ms());_exit(0);} { struct timespec t={0,a>5?1000000:a*1000000}; skew+=a>5?a-1:0; nanosleep(&t,0);} return 0;
  case 13: { static int cs[49],fd[49]; static char wy[49][100]; struct pollfd pf1; if(a!=0&&(b<0||b>48))return -1; switch(a){   // the net: 0 open, 1 state, 2 send, 3 receive, 4 close, 5 reason. Names: numbers, localhost, NAMES="a=127.0.0.1 b=..."
     case 0: { int k=0; while(k<49&&cs[k])k++; if(k==49)return -1; memcpy(p,(void*)c,d); p[d]=0; char*x=strrchr(p,':'); if(!x)return -1; *x=0; struct sockaddr_in sa={.sin_family=AF_INET,.sin_port=htons(atoi(x+1))}; wy[k][0]=0; cs[k]=1; fd[k]=-1;
        const char*ip=p; char*nm=getenv("NAMES"); if(nm){ sprintf(q,"%s=",p); char*z=strstr(nm,q); if(z&&(z==nm||z[-1]==' ')){ static char t[40]; sscanf(z+strlen(q),"%39s",t); ip=t; } } if(!strcmp(p,"localhost"))ip="127.0.0.1";
        if(!inet_pton(AF_INET,ip,&sa.sin_addr)){cs[k]=4;strcpy(wy[k],"the name is not known");return k;} fd[k]=socket(AF_INET,SOCK_STREAM|SOCK_NONBLOCK|SOCK_CLOEXEC,0); if(connect(fd[k],(void*)&sa,sizeof sa)&&errno!=EINPROGRESS){cs[k]=4;strcpy(wy[k],strerror(errno));} return k; }
     case 1: if(cs[b]==1){ pf1.fd=fd[b];pf1.events=POLLOUT;pf1.revents=0; if(poll(&pf1,1,0)>0){int er=0;socklen_t n=4;getsockopt(fd[b],SOL_SOCKET,SO_ERROR,&er,&n); if(er){cs[b]=4;strcpy(wy[b],strerror(er));}else cs[b]=2;} } return cs[b];
     case 2: { if(cs[b]!=2)return 0; long r=send(fd[b],(void*)c,d>8192?8192:d,MSG_NOSIGNAL); return r<0?0:r; }
     case 3: { if(cs[b]!=2)return 0; long r=recv(fd[b],(void*)c,d,0); if(r==0&&d>0)cs[b]=3; if(r<0&&errno!=EAGAIN)cs[b]=3; return r<0?0:r; }
     case 4: if(fd[b]>=0&&cs[b])close(fd[b]); cs[b]=0; return 0;
     case 5: snprintf((char*)c,d,"%s",wy[b]); return 0; } return -1; }
  case 11: return a?256:W*H*4+32;
  case 14: path(p,(char*)b); switch(a){
     case 6: { int f=open(p,c?O_RDWR|O_CREAT|O_TRUNC:O_RDONLY,0666); if(f>=0&&!fstat(f,&st)&&S_ISDIR(st.st_mode)){close(f);f=-1;} return f<0?-1:f; }
     case 0: if(stat(p,&st))return -1; return S_ISDIR(st.st_mode)?1:st.st_size*2;
     case 1: { struct dirent**n; int k=scandir(p,&n,0,alphasort),j=0; long r=-1; for(int i=0;i<k;i++){ if(n[i]->d_name[0]!='.'&&j++==c){ strncpy((char*)d,n[i]->d_name,e); sprintf(q,"%s/%s",p,n[i]->d_name); stat(q,&st); r=S_ISDIR(st.st_mode)?1:st.st_size*2;} free(n[i]);} if(k>=0)free(n); return r; }
     case 4: return mkdir(p,0777)?-1:0; case 5: return unlink(p)?-1:0; case 10: return rmdir(p)?-1:0; case 9: path(q,(char*)d); return rename(p,q)?-1:0; } return -1;
  case 15: switch(a){
     case 0: { char*v[80]; int n=0; char*s=(char*)b; while(n<d){v[n++]=s;s+=strlen(s)+1;} v[n]=0; path(p,v[0]); if(stat(p,&st))return -1; int i[2],o[2]; if(pipe(i)||pipe(o))return -4; int pid=vfork(); if(!pid){dup2(i[0],0);dup2(o[1],1);dup2(o[1],2);close(i[1]);close(o[0]); if(chdir(root)){} if(chdir("PIXIPOGO")){} chmod(p,0755); execv(p,v); _exit(126);} close(i[0]);close(o[1]);
        fcntl(o[0],F_SETFL,O_NONBLOCK); int k=2;while(k<63&&P[k].pid)k++; int x=0,y; while(pf[0][x]||pf[1][x])x++; pf[0][x]=i[1]; y=x+1; while(pf[0][y]||pf[1][y])y++; pf[1][y]=o[0]; P[k].pid=pid;P[k].code=-1; return k+64*x+1024*y; }
     case 1: { int r=read(pf[1][b],(void*)c,d); return r>0?r:r==0?-1:0; }
     case 2: { int r=write(pf[0][b],(void*)c,d); return r; }
     case 3: { int s; if(b<0||b>63||!P[b].pid)return 0; if(P[b].code<0&&waitpid(P[b].pid,&s,WNOHANG)>0){P[b].code=WIFEXITED(s)?WEXITSTATUS(s):256+WTERMSIG(s);} return P[b].code; }
     case 4: if(P[b].pid)kill(P[b].pid,9); return 0;
     case 5: if(b>=0&&b<16){if(pf[0][b])close(pf[0][b]);if(pf[1][b])close(pf[1][b]);pf[0][b]=pf[1][b]=0;} return 0;
     case 6: if(lr==lw)return -1; strncpy((char*)b,lines[lr++%64],c); return 0;
     case 7: trap=b; armed=c; return 0;
     case 8: sprintf(kw,"[the kernel would do: %s]",(char*)b); return 0;
     case 10: if(b>0||!kw[0])return -1; strncpy((char*)c,kw,d); kw[0]=0; return 0; } return -1;
  } fprintf(stderr,"call %ld?\n",nr); return -1; }
static void onsys(int s,siginfo_t*i,void*v){ ucontext_t*u=v; long r=call(u); u->uc_mcontext.gregs[REG_RAX]=r; }
static void ontrap(int s,siginfo_t*i,void*v){ ucontext_t*u=v; greg_t*g=u->uc_mcontext.gregs; uint64_t ip=g[REG_RIP];
  if(ip<B||ip>=B+size){ if(s==SIGALRM)return; if(getenv("LSFD"))system("ls -l /proc/$PPID/fd | tail -30 >&2; ls /proc/$PPID/fd | wc -l >&2"); if(!trap||(ip>=B+0x100000000ULL)||s!=SIGSEGV){fprintf(stderr,"host: signal %d at %lx addr %p rsp %llx rbp %llx last call %lx (%lx %lx %lx %lx) from %lx %s\n",s,ip,i->si_addr,g[REG_RSP],g[REG_RBP],lc[0],lc[1],lc[2],lc[3],lc[4],lc[5],lc[0]==14&&lc[2]>B?(char*)lc[2]:"");_exit(99);} }
  if(ip<B+0x1000&&s==SIGSEGV&&getenv("DBG")){ uint64_t*q=(void*)g[REG_RSP]; fprintf(stderr,"jump to %lx, stack:",ip); for(int k=0;k<24;k++)fprintf(stderr," %lx",q[k]); fprintf(stderr,"\n"); FILE*f=fopen("/tmp/m.bin","wb"); fwrite((void*)B,1,size,f); fclose(f); }
  static int bk=-1; if(bk<0)bk=getenv("BRK")?atoi(getenv("BRK")):0; if(bk&&ms()>bk){bk=0;brk_pending=1;}
  int vec=s==SIGILL?6:s==SIGFPE?0:s==SIGALRM?100:14; if(s==SIGALRM&&(!brk_pending||!armed||(!*(int*)armed&&!getenv("FORCE"))))return; if(s==SIGALRM)brk_pending=0;
  if(!trap){fprintf(stderr,"trap %d at %lx without handler\n",vec,ip);_exit(98);}
  g[REG_RDI]=vec; g[REG_RSI]=ip; g[REG_RDX]=vec==14?(uint64_t)i->si_addr:0; g[REG_RIP]=trap; }
int main(int n,char**v){ clock_gettime(CLOCK_MONOTONIC,&t0); strcpy(root,v[1]); if(root[0]!='/'){char c[256];getcwd(c,256);sprintf(root,"%s/%s",c,v[1]);} sscanf(v[2],"%dx%d",&W,&H); if(n>3)script=fopen(v[3],"r"); char p[600]; sprintf(p,"%s/PIXIPOGO/%s",root,n>4?v[4]:"OBERON.ELF");
  FILE*f=fopen(p,"rb"); static unsigned char h[4096]; fread(h,1,4096,f); Elf64_Ehdr*e=(void*)h; Elf64_Phdr*ph=(void*)(h+e->e_phoff); uint64_t sf=0; for(int i=0;i<e->e_phnum;i++)if(ph[i].p_type==1&&ph[i].p_vaddr+ph[i].p_memsz-B>sf)sf=ph[i].p_vaddr+ph[i].p_memsz-B;
  size=(sf+0x2000000+0x100000+0x1fffff)/0x200000*0x200000; if(mmap((void*)B,size,7,MAP_PRIVATE|MAP_ANONYMOUS|MAP_FIXED|MAP_NORESERVE,-1,0)!=(void*)B){perror("mmap");return 1;}
  for(int i=0;i<e->e_phnum;i++)if(ph[i].p_type==1){fseek(f,ph[i].p_offset,0);fread((void*)ph[i].p_vaddr,1,ph[i].p_filesz,f);} fclose(f);
  fb=mmap((void*)0x8040000000ULL,W*H*4+4096,3,MAP_SHARED|MAP_ANONYMOUS|MAP_FIXED,-1,0); in=mmap((void*)0x8080000000ULL,4096,3,MAP_SHARED|MAP_ANONYMOUS|MAP_FIXED,-1,0); fb[1]=W;fb[2]=H;fb[4]=1; in[1]=W/2;in[2]=H/2;in[31]=1364804939;
  static char alt[65536]; stack_t ss={.ss_sp=alt,.ss_size=65536}; sigaltstack(&ss,0); struct sigaction sa={0}; sa.sa_flags=SA_SIGINFO|SA_ONSTACK|SA_NODEFER; sa.sa_sigaction=onsys; sigaction(SIGSYS,&sa,0); sa.sa_sigaction=ontrap; sigaction(SIGILL,&sa,0);sigaction(SIGSEGV,&sa,0);sigaction(SIGBUS,&sa,0);sigaction(SIGFPE,&sa,0); sa.sa_flags|=SA_RESTART; sigaction(SIGALRM,&sa,0); signal(SIGPIPE,SIG_IGN);
  timer_t t; struct sigevent se={.sigev_notify=SIGEV_SIGNAL,.sigev_signo=SIGALRM}; timer_create(CLOCK_MONOTONIC,&se,&t); struct itimerspec it={{0,20000000},{0,20000000}}; timer_settime(t,0,&it,0);
  struct sock_filter fl[]={ BPF_STMT(BPF_LD|BPF_W|BPF_ABS,offsetof(struct seccomp_data,instruction_pointer)+4), BPF_JUMP(BPF_JMP|BPF_JEQ|BPF_K,0x80,0,1), BPF_STMT(BPF_RET|BPF_K,SECCOMP_RET_TRAP), BPF_STMT(BPF_RET|BPF_K,SECCOMP_RET_ALLOW)}; struct sock_fprog pr={4,fl}; prctl(PR_SET_NO_NEW_PRIVS,1,0,0,0); if(prctl(PR_SET_SECCOMP,SECCOMP_MODE_FILTER,&pr)){perror("seccomp");return 1;}
  uint64_t heap=B+((sf+4095)/4096*4096), top=B+size-16, en=e->e_entry; uint64_t end=B+size-0x100000;
  __asm__ volatile("mov %0,%%rsp; mov %1,%%rdi; mov %2,%%rsi; xor %%ebp,%%ebp; jmp *%3"::"r"(top),"r"(heap),"r"(end),"r"(en):"rdi","rsi"); return 0; }

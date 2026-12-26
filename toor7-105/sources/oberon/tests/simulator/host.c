/* Pixipogo on the machine that builds it: the calls of Toor7, made from those of Linux. Time is virtual: it goes on only when the program sleeps, so a run is always the same.
   host ROOT W H SCRIPT   (the script: one command a line, see step) */
typedef unsigned char B; typedef unsigned int D; typedef long L; typedef unsigned long U;
static L sys(L n,L a,L b,L c,L d,L e,L f){register L r10 __asm__("r10")=d,r8 __asm__("r8")=e,r9 __asm__("r9")=f;L r;__asm__ volatile("syscall":"=a"(r):"a"(n),"D"(a),"S"(b),"d"(c),"r"(r10),"r"(r8),"r"(r9):"rcx","r11","memory");return r;}
#define S1(n,a) sys(n,(L)(a),0,0,0,0,0)
#define S3(n,a,b,c) sys(n,(L)(a),(L)(b),(L)(c),0,0,0)
#define FB ((D*)0x8040000000)
#define IN ((int*)0x8080000000)
static int W,H,rows=20; static L vt=1000; static int fr=-1,seenF; static char root[200]; static char*scr; static int waitf; static L waitms; static int held=1;
static int len(const char*s){int n=0;while(s[n])n++;return n;}
static void say(const char*s){S3(1,2,s,len(s));}
static void num(L n){char b[24];int i=23;b[i]=0;int m=n<0;if(m)n=-n;do{b[--i]='0'+n%10;n/=10;}while(n);if(m)b[--i]='-';say(b+i);}
static int low(int c){return c>='A'&&c<='Z'?c+32:c;}
static int eqi(const char*a,const char*b){while(*a&&low(*a)==low(*b)){a++;b++;}return !*a&&!*b;}
static char cwd[200]="/PIXIPOGO";
static void find(char*path,const char*name){ /* one more step, letters small or big alike */
 char full[600];int n=len(path);path[n]='/';int i=0;while(name[i]){path[n+1+i]=name[i];i++;}path[n+1+i]=0;
 char st[256];if(S3(4,path,st,0)==0)return; path[n]=0; L h=S3(2,n?path:"/",0x10000,0); if(h>=0){static B b[65536];L k;while((k=S3(217,h,b,65536))>0){L o=0;while(o<k){unsigned short r=*(unsigned short*)(b+o+16);char*nm=(char*)b+o+19;if(eqi(nm,name)){int j=0;path[n]='/';while(nm[j]){path[n+1+j]=nm[j];j++;}path[n+1+j]=0;S1(3,h);return;}o+=r;}}S1(3,h);} path[n]='/';}
static int real(const char*p,char*o){ char t[600]; int n=0; if(*p==':')p++; if(*p!='/'){for(int i=0;cwd[i];i++)t[n++]=cwd[i];t[n++]='/';} while(*p&&n<500)t[n++]=*p++; t[n]=0;
 int k=0;while(root[k]){o[k]=root[k];k++;}o[k]=0;int base=k; char g[256];int i=0;while(t[i]){while(t[i]=='/')i++;int j=0;while(t[i]&&t[i]!='/')g[j++]=t[i++];g[j]=0;if(!j||(j==1&&g[0]=='.'))continue;if(j==2&&g[0]=='.'&&g[1]=='.'){int e=len(o);while(e>base&&o[e]!='/')e--;o[e]=0;continue;}find(o,g);}return 1;}
static int isclock(const char*s){int n=len(s);return n>=9&&eqi(s+n-9,"clock.txt");}
static struct{int fd;int virt;int at;}fh[40];
static int slot(void){for(int i=0;i<32;i++)if(!fh[i].fd)return i;return -1;}
static const char ck[]="2026 12 26 12 34 10 5\n";
static L info(const char*p){L st[32];if(S3(4,p,st,0)<0)return -1;D mode=((D*)st)[6];L sz=st[6];return (mode&0170000)==0040000?1:sz*2;}
static L openf(const char*name,int mode){char p[700];int i=slot();if(i<0)return -1;if(!mode&&isclock(name)){fh[i].fd=-1;fh[i].virt=1;fh[i].at=0;return 3+i;}
 real(name,p);if(!mode&&(info(p)&1)==1&&info(p)>=0)return -1;L h=S3(2,p,mode==0?0:mode==1?(1|0100|01000):(1|0100|02000),0644);if(h<0)return -1;fh[i].fd=h;fh[i].virt=0;return 3+i;}
/* the net */
static struct{int s,st;}cell[49];
static L net(L kind,L c,char*a,L n){ if(kind==0){char nm[210];int i=0;while(i<n&&i<200&&a[i]){nm[i]=a[i];i++;}nm[i]=0;int p=0,k=i-1;while(k>=0&&nm[k]!=':')k--;for(int j=k+1;nm[j];j++)p=p*10+nm[j]-'0';
  for(int j=0;j<49;j++)if(!cell[j].st){L s=S3(41,2,1|04000,0);B sa[16]={2,0,p>>8,p,127,0,0,1};nm[8]=0;if(!eqi(nm,"10.0.2.2")){cell[j].st=4;cell[j].s=s;return j;}L r=S3(42,s,sa,16);cell[j].s=s;cell[j].st=(r<0&&r!=-115)?4:1;return j;}return -1;}
 if(c<0||c>48)return -1; if(kind==1){if(cell[c].st==1){struct{int f;short e,r;}q={cell[c].s,4,0};if(S3(7,&q,1,0)>0){int e=0,z=4;sys(55,cell[c].s,1,4,(L)&e,(L)&z,0);cell[c].st=e?4:2;}}return cell[c].st;}
 if(kind==2){L r=sys(44,cell[c].s,(L)a,n,0x4000,0,0);return r==-11?0:r;} if(kind==3){L r=S3(0,cell[c].s,a,n);if(r==-11)return 0;if(r==0){cell[c].st=3;return -1;}return r;}
 if(kind==4){S1(3,cell[c].s);cell[c].st=0;return 0;} if(kind==5){char*m="test";int i=0;while(m[i]&&i<n-1){a[i]=m[i];i++;}a[i]=0;return i;} return -1;}
static B hd[128];
static int raw; static char outd[200];
static void shot(const char*nm){char p[300];int k=0;for(int i=0;outd[i];i++)p[k++]=outd[i];p[k++]='/';for(int i=0;nm[i]&&nm[i]>' ';i++)p[k++]=nm[i];const char*e=".raw";while(*e)p[k++]=*e++;p[k]=0;L h=S3(2,p,1|0100|01000,0644);
 static B line[4096*4];D*f=FB+8;int hdr[2]={W,H};S3(1,h,hdr,8);S3(1,h,f,(L)W*H*4);S1(3,h);}
static int modq; static void key(int c){int n=IN[16]+1;modq=(modq&0x1fffff)*8+(IN[5]&7);IN[15]=c;IN[32+n%32]=c;IN[16]=n;IN[30]=(n%64)<<24|modq;IN[10]=1145851208;}
static int arg(char**p){char*s=*p;while(*s==' ')s++;int m=0,v=0;if(*s=='-'){m=1;s++;}while(*s>='0'&&*s<='9')v=v*10+*s++-'0';*p=s;return m?-v:v;}
static int st(char*l,const char*w){int i=0;while(w[i]&&l[i]==w[i])i++;return !w[i];}
static int pend; static int act; static L snd; static int stopat;
static void step(void){ /* once a frame */
 if(act){ if(act==1){IN[0]=1;IN[3]++;IN[4]|=1;act=2;return;} if(act<5){act++;return;} IN[0]=0;IN[4]&=~1;act=0;waitf=3;return;}
 if(waitf>0){waitf--;return;} if(waitms>vt)return;
 while(*scr){ char*l=scr;while(*scr&&*scr!='\n')scr++;int more=*scr=='\n';char*e=scr;if(more){*scr=0;scr++;}
  char*a=l;while(*a&&*a!=' ')a++;
  if(st(l,"wait")){waitf=arg(&a);return;} else if(st(l,"ms")){waitms=vt+arg(&a);return;}
  else if(st(l,"move")){IN[1]=arg(&a);IN[2]=arg(&a);waitf=1;return;}
  else if(st(l,"tap")){IN[1]=arg(&a);IN[2]=arg(&a);act=1;return;}
  else if(st(l,"down")){IN[0]=1;IN[3]++;IN[4]|=1;waitf=1;return;} else if(st(l,"up")){IN[0]=0;IN[4]&=~1;waitf=1;return;}
  else if(st(l,"buttons")){IN[4]=arg(&a);waitf=2;return;} else if(st(l,"mods")){IN[5]=arg(&a);}
  else if(st(l,"keys")){while(*a)a++;(void)0;}
  else if(st(l,"key ")){key(arg(&a));waitf=2;return;}
  else if(st(l,"type ")){static char*tp;tp=l+5;while(*tp){key(*tp++);}waitf=6;return;}
  else if(st(l,"hold")){int k=arg(&a);IN[26+k/24]|=1<<(k%24);waitf=1;return;} else if(st(l,"free")){int k=arg(&a);IN[26+k/24]&=~(1<<(k%24));waitf=1;return;}
  else if(st(l,"shot")){while(*a==' ')a++;shot(a);} else if(st(l,"say")){say(a);say("\n");} else if(st(l,"end")){S1(231,0);}
 }
 say("script over\n");S1(231,0);}
static L wh=-1;
static void sound(void){ /* the card: what was written since is played, into sound.raw */
 if(!snd)return; int ring=rows*W-2; D*s=FB+8+(L)W*H; if((int)s[ring]!=1398099506)return; int wr=s[ring+1],pl=IN[22]; L t=(vt-snd)*48; while(pl<t){ if(pl>=wr){IN[24]++;break;} int v=s[pl%ring]; static short b[4096];static int n; b[n++]=v; if(n==4096){S3(1,wh,b,8192);n=0;} pl++; } IN[22]=pl; IN[21]=pl;}
static void look(void){ static L last; int f=FB[3]; if(f!=seenF||vt-last>120){seenF=f; last=vt; sound(); if(held)IN[11]++; step();} }
L tcall(L*r){ /* rax rdi rsi rdx r10 r8 */ L n=r[0],a=r[1],b=r[2],c=r[3],d=r[4],e=r[5]; char p[700],q[700];
 switch(n){
 case 0: say("exit ");num(a);say("\n");S1(231,a);
 case 1: if(a<3)return S3(1,1,b,c); a-=3; if(a<0||a>31||!fh[a].fd||fh[a].virt)return -1; return S3(1,fh[a].fd,b,c);
 case 2: if(a==0)return 0; a-=3; if(a<0||a>31||!fh[a].fd)return -1; if(fh[a].virt){int k=0;while(k<c&&ck[fh[a].at])((char*)b)[k++]=ck[fh[a].at++];return k;} {L t=0;while(t<c){L k=S3(0,fh[a].fd,b+t,c-t);if(k<=0)break;t+=k;}return t;}
 case 3: return openf((char*)a,b);
 case 4: a-=3; if(a<0||a>31||!fh[a].fd)return -1; if(!fh[a].virt)S1(3,fh[a].fd); fh[a].fd=0; return 0;
 case 5: {static int k;if(++k%50==0)vt++;} return vt;
 case 6: vt+=a<1?1:a; sound(); look(); return 0;
 case 11: if(a==16)return 0; if((a&255)==0){return 32+(L)W*(H+rows)*4;} return a==1?4096:-1;
 case 13: return net(a,b,(char*)c,d);
 case 14:
  if(a==12)return 1000000; if(a==13)return 0; if(a==14)return -1; if(a==15)return 0;
  if(a==2){b-=3;if(b<0||b>31||!fh[b].fd)return -1;if(fh[b].virt)return 0;return S3(8,fh[b].fd,c<0?0:c,c<0?1:0);} if(a==3){b-=3;if(b<0||b>31||!fh[b].fd)return -1;L o=S3(8,fh[b].fd,0,1),z=S3(8,fh[b].fd,0,2);S3(8,fh[b].fd,o,0);return z;}
  real((char*)b,p);
  if(a==0){if(isclock((char*)b))return 60;return info(p);} if(a==6)return openf((char*)b,c);
  if(a==1){L h=S3(2,p,0x10000,0);if(h<0)return -1;static B bf[65536];L k,i=0;L res=-1;while(res==-1&&(k=S3(217,h,bf,65536))>0){L o=0;while(o<k){unsigned short l=*(unsigned short*)(bf+o+16);char*nm=(char*)bf+o+19;if(nm[0]!='.'){if(i==c){int j=0;while(nm[j]){((char*)d)[j]=nm[j];j++;}((char*)d)[j]=0;int m=len(p);p[m]='/';for(int z=0;z<=j;z++)p[m+1+z]=nm[z];res=info(p);break;}i++;}o+=l;}}S1(3,h);return res;}
  if(a==4){L k=S3(83,p,0755,0);return k<0?-1:0;} if(a==5){return S1(87,p)<0?-1:0;} if(a==9){real((char*)d,q);return S3(82,p,q,0)<0?-1:0;} return -1;
 }
 return -1;}
__asm__(".globl tsys\ntsys: push %rcx; push %r11; push %r9; push %r8; push %r10; push %rdx; push %rsi; push %rdi; push %rax; push %rbp; mov %rsp,%rbp; lea 8(%rsp),%rdi; and $-16,%rsp; cld; call tcall; mov %rbp,%rsp; pop %rbp; add $8,%rsp; pop %rdi; pop %rsi; pop %rdx; pop %r10; pop %r8; pop %r9; pop %r11; pop %rcx; ret\n");
extern void _start(void*,void*);
static int atoi1(char*s){return arg(&s);}
void cstart(L*sp){ char**v=(char**)(sp+1); int k=0; while(v[1][k]){root[k]=v[1][k];k++;} W=atoi1(v[2]); H=atoi1(v[3]); k=0;while(v[5][k]){outd[k]=v[5][k];k++;}
 L h=S3(2,v[4],0,0); static char t[200000]; L n=S3(0,h,t,199999); t[n>0?n:0]=0; scr=t; S1(3,h);
 sys(9,0x8040000000,32+(L)W*(H+rows)*4+65536,3,0x32,-1,0); sys(9,0x8080000000,4096,3,0x32,-1,0);
 FB[0]=0; FB[1]=W; FB[2]=H+rows; FB[4]=1; IN[31]=1364804939; IN[10]=1145851208; IN[1]=W/2; IN[2]=H/2; IN[20]=1398099506; IN[23]=48000; snd=vt; {char p[300];int i=0;while(outd[i]){p[i]=outd[i];i++;}const char*e="/sound.raw";while(*e)p[i++]=*e++;p[i]=0;wh=S3(2,p,1|0100|01000,0644);}
 L heap=sys(9,0x9000000000,1L<<30,3,0x4022|0x10,-1,0); _start((void*)heap,(void*)(heap+(1L<<30))); }
__asm__(".globl hstart\nhstart: mov %rsp,%rdi; and $-16,%rsp; call cstart\n");

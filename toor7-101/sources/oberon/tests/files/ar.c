#include "files.h"
void a1(void) S("Space1.init"),a2(void) S("Arch2.init");
int tk(char*,int) S("Arch2.Take"),pk(char*,int) S("Arch2.PackTo"),lo(char*,int) S("Arch2.Look"),ou(char*,int,int,char*,int) S("Arch2.OutTo"),se(char*,int,char*,int) S("Arch2.Search"),pv(char*,int) S("Arch2.Prove"),jo(char*,int) S("Arch2.JoinTo"),nl(void) S("Arch2.Lines"),li(int,char*,int) S("Arch2.Line"),pc(void) S("Arch2.Percent");
void wk(int) S("Arch2.Work"),sp(void) S("Arch2.Stop"),cr0(void) S("Arch2.Clear"),cm(char*,int) S("Arch2.Command");
extern char busy S("Arch2.busy"),well S("Arch2.well"),made[] S("Arch2.made"); extern int nfa S("Arch2.nfa");
#define A(x) x,(int)strlen(x)+1
int main(int c,char**v){ strcpy(root,v[1]); a1();a2(); char*o=v[2]; int stop=0; if(getenv("STOP"))stop=atoi(getenv("STOP")); if(getenv("FULL"))stx=atoi(getenv("FULL"));
 int r=0; if(!strcmp(o,"cmd")){cm(A(v[3]));} else { if(!strcmp(o,"pack")||!strcmp(o,"join")){cr0(); for(int i=4;i<c;i++)if(!tk(A(v[i])))printf("no %s\n",v[i]); r=o[0]=='p'?pk(A(v[3])):jo(A(v[3]));}
 if(!strcmp(o,"look"))r=lo(A(v[3])); if(!strcmp(o,"out"))r=ou(A(v[3]),atoi(v[4]),A(v[5])); if(!strcmp(o,"find"))r=se(A(v[3]),A(v[4])); if(!strcmp(o,"prove"))r=pv(A(v[3]));
 int k=0,mx=0,t0=clk(),lp=-9; while(busy){int t=clk(); wk(10); t=clk()-t; if(t>mx)mx=t; k++; if(pc()>=lp+25){lp=pc(); if(getenv("V"))printf("%d%% ",lp);} if(stop&&k==stop){sp();}} printf("begun %d well %d turns %d longest %d ms, %d ms, made %s\n",r,well,k,mx,clk()-t0,made);}
 char b[60]; for(int i=0;i<nl();i++){int q=li(i,b,60); printf("  %d %s\n",q,b);} if(nopen)printf("OPEN %d\n",nopen); }

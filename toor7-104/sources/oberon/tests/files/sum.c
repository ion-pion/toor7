#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define S(n) __asm__(n)
void i1(void) S("Mesh8.init"); void i1(void){}
void ini(void) S("Sum1.init"); void in(int) S("Sum1.Init"); void da(int,char*,int,int,int) S("Sum1.Data"); void dn(int,char*,int,int) S("Sum1.Done"); void ky(char*,int,int) S("Sum1.Key"); void fi(char*,int,int,int) S("Sum1.First"); void ro(int) S("Sum1.Rounds"); void ma(char*,int,int) S("Sum1.Made"); void hx(char*,int,int,char*,int) S("Sum1.Hex");
int main(int c,char**v){ ini(); char o[32],s[80]; if(c==2){ static char b[1<<20]; int n; in(0); int k=1; while((n=fread(b,1,k,stdin))>0){ da(0,b,sizeof b,0,n); k=(k*7+3)%sizeof b+1; } dn(0,o,32,0); hx(o,32,32,s,80); puts(s); return 0;}
 ky(v[1],strlen(v[1])+1,strlen(v[1])); fi(v[2],strlen(v[2])+1,strlen(v[2]),1); ro(atoi(v[3])-1); ma(o,32,0); hx(o,32,32,s,80); puts(s); }

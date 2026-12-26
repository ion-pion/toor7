#include "files.h"
void a1(void) S("Sum1.init"),a2(void) S("Cipher3.init"),a3(void) S("Ilyrium2.init"),a4(void) S("Ily1.init"); void lk(char*,int,char*,int,char*,int) S("Ily1.Lock"),ul(char*,int,char*,int,char*,int) S("Ily1.Unlock"); void stp(int) S("Ily1.Step"); extern int st S("Ily1.state"); extern char why[] S("Ily1.why"),res[] S("Ily1.result");
#define A(x) x,strlen(x)+1
int main(int c,char**v){ strcpy(root,v[1]); a1();a2();a3();a4(); if(v[2][0]=='l') lk(A(v[3]),A(v[4]),A(v[5])); else ul(A(v[3]),A(v[4]),A(v[5])); if(c>6)stx=atoi(v[6]); int k=0; while(st==1||st==2){stp(10);k++;} printf("%d %s|%s|%d\n",st,why,res,k); }

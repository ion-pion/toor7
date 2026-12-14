#include <stdio.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
static double t(void){struct timespec s; clock_gettime(CLOCK_MONOTONIC,&s); return s.tv_sec+s.tv_nsec/1e9;}
int main(void){ int s=socket(AF_INET,SOCK_STREAM,0); struct sockaddr_in a={0}; a.sin_family=AF_INET; a.sin_port=htons(8000); inet_pton(AF_INET,"10.0.2.2",&a.sin_addr);
 double t0=t(); if(connect(s,(void*)&a,sizeof a)){puts("connect rau");return 1;} const char*q="GET /mare.bin HTTP/1.0\r\n\r\n"; write(s,q,strlen(q));
 static char b[65536]; long n=0; int k; while((k=read(s,b,sizeof b))>0) n+=k; double d=t()-t0;
 printf("mare: %ld octeti in %.2f s (%.0f KB/s)\n",n,d,n/1024/d); 
 FILE*f=fopen("MARE.BIN","w"); double t1=t(); for(int i=0;i<200;i++) fwrite(b,1,4096,f); fclose(f); printf("scris 800 KB pe stick in %.2f s\n",t()-t1); return 0;}

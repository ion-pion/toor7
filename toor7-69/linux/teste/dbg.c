#include <stdio.h>
#include <errno.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/stat.h>
#include <sys/syscall.h>
int main(void){ int fd=open("SALUT.TXT",O_RDONLY); struct stat st; int r=fstat(fd,&st);
 printf("fd %d fstat %d errno %s size %lld mode %o\n",fd,r,strerror(errno),(long long)st.st_size,st.st_mode);
 long x=syscall(SYS_lseek,fd,5,0); printf("lseek raw %ld\n",x); return 0;}

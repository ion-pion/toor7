#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <sys/utsname.h>
#include <unistd.h>
int main(int argc, char **argv) {
    struct utsname u; uname(&u);
    printf("Salut din Linux! sunt %s, pe %s %s (%s)\n", argv[0], u.sysname, u.release, u.machine);
    time_t t = time(NULL); struct tm *g = gmtime(&t);
    printf("acum (UTC): %04d-%02d-%02d %02d:%02d:%02d\n", g->tm_year + 1900, g->tm_mon + 1, g->tm_mday, g->tm_hour, g->tm_min, g->tm_sec);
    size_t n = 50 * 1000 * 1000; char *p = malloc(n);  /* 50 MB: mmap */
    if (!p) { printf("malloc a esuat\n"); return 1; }
    memset(p, 7, n); long s = 0; for (size_t i = 0; i < n; i += 4096) s += p[i];
    printf("malloc 50 MB: suma %ld\n", s); free(p);
    char *q[1000]; for (int i = 0; i < 1000; i++) { q[i] = malloc(100 + i); sprintf(q[i], "%d", i * i); }
    printf("1000 de malloc mici: ultimul %s\n", q[999]);
    FILE *f = fopen("PIXIPOGO/SALUT.TXT", "r");
    if (f) { char b[200]; if (fgets(b, sizeof b, f)) printf("SALUT.TXT: %s", b); fclose(f); } else printf("nu gasesc SALUT.TXT\n");
    f = fopen("PIXIPOGO/LINUX.TXT", "w"); if (f) { fprintf(f, "scris de un program Linux pe Toor7, %ld\n", (long)t); fclose(f); }
    f = fopen("PIXIPOGO/LINUX.TXT", "r"); if (f) { char b[200]; if (fgets(b, sizeof b, f)) printf("inapoi: %s", b); fclose(f); }
    double x = 0; for (int i = 1; i < 1000000; i++) x += 1.0 / ((double)i * i);
    printf("pi^2/6 ~ %.10f\n", x);
    struct timespec a, b; clock_gettime(CLOCK_MONOTONIC, &a); usleep(200000); clock_gettime(CLOCK_MONOTONIC, &b);
    printf("usleep(200 ms): %ld ms\n", (b.tv_sec - a.tv_sec) * 1000 + (b.tv_nsec - a.tv_nsec) / 1000000);
    return 0;
}

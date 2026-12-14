/* dosar.c: fisiere si dosare ca in Linux pe Toor7 (puntea10) */
#include <stdio.h>
#include <string.h>
#include <errno.h>
#include <fcntl.h>
#include <unistd.h>
#include <dirent.h>
#include <sys/stat.h>
static void lista(const char *d) {
    DIR *x = opendir(d); if (!x) { printf("opendir %s: %s\n", d, strerror(errno)); return; }
    struct dirent *e; int n = 0; printf("ls %s:", d);
    while ((e = readdir(x))) { struct stat st; char p[300]; snprintf(p, sizeof p, "%s/%s", d, e->d_name);
        if (stat(p, &st) == 0) printf(" %s%s(%lld)", e->d_name, S_ISDIR(st.st_mode) ? "/" : "", (long long)st.st_size); else printf(" %s?", e->d_name); n++; }
    closedir(x); printf("  [%d]\n", n);
}
int main(void) {
    char cwd[64]; printf("getcwd: %s\n", getcwd(cwd, sizeof cwd) ? cwd : strerror(errno));
    int r = mkdir("TEST7", 0755); printf("mkdir TEST7: %d %s\n", r, r ? strerror(errno) : "");
    FILE *f = fopen("TEST7/a.txt", "w"); for (int i = 0; i < 100; i++) fprintf(f, "rand %03d: salut din Linux\n", i); fclose(f);
    struct stat st; r = stat("TEST7/a.txt", &st); printf("stat a.txt: %d marime %lld fisier %d\n", r, (long long)st.st_size, S_ISREG(st.st_mode));
    r = stat("/PIXIPOGO", &st); printf("stat /PIXIPOGO: %d dosar %d\n", r, S_ISDIR(st.st_mode));
    r = stat("nimic.txt", &st); printf("stat nimic.txt: %d %s\n", r, strerror(errno));
    int fd = open("./TEST7/../TEST7/a.txt", O_RDONLY); char b[64] = {0};
    fstat(fd, &st); printf("fstat: marime %lld\n", (long long)st.st_size);
    printf("lseek 1500: %ld\n", (long)lseek(fd, 1500, SEEK_SET)); read(fd, b, 26); b[26] = 0; printf("citit: %s", b);
    printf("SEEK_CUR: %ld  SEEK_END: %ld\n", (long)lseek(fd, 0, SEEK_CUR), (long)lseek(fd, 0, SEEK_END));
    memset(b, 0, sizeof b); pread(fd, b, 26, 26 * 7); printf("pread rand 7: %s", b);
    lseek(fd, 0, SEEK_SET); memset(b, 0, sizeof b); read(fd, b, 26); printf("inapoi la 0: %s", b); close(fd);
    lista("/"); lista("."); lista("TEST7");
    printf("O_DIRECTORY pe fisier: %d %s\n", open("TEST7/a.txt", O_RDONLY | O_DIRECTORY), strerror(errno));
    fd = open("/limine.conf", O_RDONLY); memset(b, 0, sizeof b); read(fd, b, 40); close(fd);
    char *nl = strchr(b, '\n'); if (nl) *nl = 0; printf("/limine.conf: %s\n", b);
    int p[2]; pipe(p); fflush(stdout);
    int sv = dup(1); int d2 = dup2(p[1], 1);
    printf("aceasta linie a mers prin teava (dup2)\n"); fflush(stdout);
    dup2(sv, 1); close(sv); close(p[1]);
    memset(b, 0, sizeof b); int k = read(p[0], b, sizeof b - 1);
    printf("dup %d, dup2 %d; din teava (%d): %s", sv, d2, k, b);
    k = read(p[0], b, 8); printf("dupa ce s-a inchis capatul de scriere: %d\n", k);
    int q[2]; pipe(q); fcntl(q[0], F_SETFL, fcntl(q[0], F_GETFL) | O_NONBLOCK);
    k = read(q[0], b, 8); printf("O_NONBLOCK: %d %s (F_GETFL %#x)\n", k, k < 0 ? strerror(errno) : "", fcntl(q[0], F_GETFL));
    printf("access a.txt: %d\n", access("TEST7/a.txt", R_OK));
    r = unlink("TEST7/a.txt"); printf("unlink: %d; stat dupa: %d %s\n", r, stat("TEST7/a.txt", &st), strerror(errno));
    lista("TEST7");
    return 0;
}

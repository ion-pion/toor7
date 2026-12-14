#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <pthread.h>
#include <sys/epoll.h>
#include <sys/eventfd.h>
#include <sys/select.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
static int p[2], ev;
static void *producator(void *a) {
    long k = (long)a; char m[64];
    for (int i = 0; i < 50; i++) { int n = snprintf(m, sizeof m, "f%ld:%d;", k, i); write(p[1], m, n); if (i % 10 == 0) usleep(2000); }
    return 0;
}
static void *ajutor(void *a) {
    pthread_t *t = a; pthread_join(t[0], 0); pthread_join(t[1], 0);
    unsigned long long u = 7; write(ev, &u, 8);   /* "gata" pe eventfd */
    close(p[1]); return 0;                          /* cititorul vede sfarsitul tevii */
}
int main(void) {
    pipe(p); ev = eventfd(0, 0);
    int s = socket(AF_INET, SOCK_STREAM, 0);
    struct sockaddr_in a; memset(&a, 0, sizeof a); a.sin_family = AF_INET; a.sin_port = htons(8000); inet_pton(AF_INET, "10.0.2.2", &a.sin_addr);
    int areSoclu = connect(s, (void *)&a, sizeof a) == 0;
    if (areSoclu) { const char *q = "GET / HTTP/1.0\r\n\r\n"; write(s, q, strlen(q)); }
    int ep = epoll_create1(0); struct epoll_event e;
    e.events = EPOLLIN; e.data.u64 = 1; epoll_ctl(ep, EPOLL_CTL_ADD, p[0], &e);
    e.events = EPOLLIN; e.data.u64 = 2; epoll_ctl(ep, EPOLL_CTL_ADD, ev, &e);
    if (areSoclu) { e.events = EPOLLIN; e.data.u64 = 3; epoll_ctl(ep, EPOLL_CTL_ADD, s, &e); }
    pthread_t t[3]; pthread_create(&t[0], 0, producator, (void *)1); pthread_create(&t[1], 0, producator, (void *)2);
    pthread_create(&t[2], 0, ajutor, t);
    long octeti = 0, retea = 0; int mesaje = 0, semnal = 0, sfarsit = 0, treziri = 0, deschise = areSoclu ? 3 : 2;
    while (deschise > 0) {
        struct epoll_event v[8]; int n = epoll_wait(ep, v, 8, 5000); treziri++;
        if (n <= 0) { printf("epoll_wait: %d (timp expirat?)\n", n); break; }
        for (int i = 0; i < n; i++) {
            char b[4096]; int k;
            if (v[i].data.u64 == 1) { k = read(p[0], b, sizeof b); if (k > 0) { octeti += k; for (int j = 0; j < k; j++) if (b[j] == ';') mesaje++; } else { sfarsit = 1; epoll_ctl(ep, EPOLL_CTL_DEL, p[0], 0); deschise--; } }
            else if (v[i].data.u64 == 2) { unsigned long long u; read(ev, &u, 8); semnal = (int)u; epoll_ctl(ep, EPOLL_CTL_DEL, ev, 0); deschise--; }
            else { k = read(s, b, sizeof b); if (k > 0) retea += k; else { epoll_ctl(ep, EPOLL_CTL_DEL, s, 0); close(s); deschise--; } }
        }
    }
    pthread_join(t[2], 0);
    printf("epoll: %d mesaje (%ld octeti) pe teava, sfarsit %d, eventfd %d, retea %ld octeti, %d treziri\n", mesaje, octeti, sfarsit, semnal, retea, treziri);
    int q[2]; pipe(q); write(q[1], "x", 1);
    fd_set r; FD_ZERO(&r); FD_SET(q[0], &r); struct timeval tv = {1, 0};
    int k = select(q[0] + 1, &r, 0, 0, &tv);
    printf("select: %d gata, citire %d\n", k, FD_ISSET(q[0], &r) ? 1 : 0);
    return mesaje == 100 ? 0 : 1;
}

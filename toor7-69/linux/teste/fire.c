#include <stdio.h>
#include <pthread.h>
#include <unistd.h>
#include <sys/syscall.h>
static pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t c = PTHREAD_COND_INITIALIZER;
static long total = 0; static int gata = 0;
static _Thread_local long al_meu = 0;
static void *lucru(void *a) {
    long k = (long)a, s = 0;
    for (long i = k * 2500000; i < (k + 1) * 2500000; i++) { s += i % 7; if (i % 500000 == 0) usleep(1000); }
    al_meu = s;
    pthread_mutex_lock(&m); total += al_meu; gata++; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
    printf("firul %ld (tid %ld): %ld\n", k, (long)syscall(SYS_gettid), al_meu);
    return (void *)(s % 1000);
}
int main(void) {
    pthread_t t[4]; al_meu = -1;
    printf("main: pid %d, tid %ld\n", getpid(), (long)syscall(SYS_gettid));
    for (long i = 0; i < 4; i++) if (pthread_create(&t[i], 0, lucru, (void *)i)) { printf("pthread_create a esuat\n"); return 1; }
    pthread_mutex_lock(&m); while (gata < 4) pthread_cond_wait(&c, &m); pthread_mutex_unlock(&m);
    long r = 0; for (int i = 0; i < 4; i++) { void *v; pthread_join(t[i], &v); r += (long)v; }
    long s = 0; for (long i = 0; i < 10000000; i++) s += i % 7;
    printf("total %ld (asteptat %ld), join %ld, TLS-ul lui main ramas %ld\n", total, s, r, al_meu);
    return total == s ? 0 : 1;
}

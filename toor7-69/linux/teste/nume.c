#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <netdb.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
static void ia(const char *host, const char *port) {
    struct addrinfo h, *r; memset(&h, 0, sizeof h); h.ai_family = AF_INET; h.ai_socktype = SOCK_STREAM;
    int e = getaddrinfo(host, port, &h, &r);
    if (e) { printf("getaddrinfo(%s): %s\n", host, gai_strerror(e)); return; }
    char ip[32]; inet_ntop(AF_INET, &((struct sockaddr_in *)r->ai_addr)->sin_addr, ip, sizeof ip);
    printf("getaddrinfo(%s) = %s\n", host, ip);
    int s = socket(r->ai_family, r->ai_socktype, 0);
    if (connect(s, r->ai_addr, r->ai_addrlen) < 0) { perror("connect"); freeaddrinfo(r); return; }
    char q[200]; snprintf(q, sizeof q, "GET / HTTP/1.0\r\nHost: %s\r\n\r\n", host); write(s, q, strlen(q));
    char b[4096]; long t = 0; int k; while ((k = read(s, b, sizeof b)) > 0) t += k;
    printf("  %ld octeti de la %s:%s\n", t, host, port); close(s); freeaddrinfo(r);
}
int main(void) {
    ia("toor7.test", "8000");
    ia("nimic.invalid", "80");
    struct hostent *he = gethostbyname("alt.toor7.test");
    if (he) printf("gethostbyname(alt.toor7.test) = %s\n", inet_ntoa(*(struct in_addr *)he->h_addr_list[0]));
    else printf("gethostbyname: nu\n");
    return 0;
}

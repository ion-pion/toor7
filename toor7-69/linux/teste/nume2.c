/* NUME.ELF: program Linux obisnuit (C, musl). Pentru fiecare argument "site[:port]": getaddrinfo, connect, GET /, cati octeti.
   Pe Toor7 argumentele vin din NUME.ARG; numele le afla o celula a cubului (puntea8 + Dns7). */
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <netdb.h>
#include <sys/socket.h>
#include <arpa/inet.h>
int main(int argc, char **argv) {
    if (argc < 2) { printf("NUME: dati site-uri in NUME.ARG (ex: example.com neverssl.com)\n"); return 0; }
    for (int a = 1; a < argc; a++) {
        char host[200], *port = "80"; snprintf(host, sizeof host, "%s", argv[a]);
        char *p = strchr(host, ':'); if (p) { *p = 0; port = p + 1; }
        struct addrinfo h, *r; memset(&h, 0, sizeof h); h.ai_family = AF_INET; h.ai_socktype = SOCK_STREAM;
        int e = getaddrinfo(host, port, &h, &r);
        if (e) { printf("%s: %s\n", host, gai_strerror(e)); continue; }
        char ip[32]; inet_ntop(AF_INET, &((struct sockaddr_in *)r->ai_addr)->sin_addr, ip, sizeof ip);
        int s = socket(AF_INET, SOCK_STREAM, 0);
        if (connect(s, r->ai_addr, r->ai_addrlen) < 0) { printf("%s = %s: nu se leaga\n", host, ip); freeaddrinfo(r); close(s); continue; }
        char q[300]; snprintf(q, sizeof q, "GET / HTTP/1.0\r\nHost: %s\r\nUser-Agent: Toor7 (program Linux prin puntea8)\r\n\r\n", host);
        write(s, q, strlen(q));
        char b[4096], first[80] = ""; long t = 0; int k;
        while ((k = read(s, b, sizeof b)) > 0) { if (!t) { int i = 0; while (i < k && i < 79 && b[i] != '\r' && b[i] != '\n') { first[i] = b[i]; i++; } first[i] = 0; } t += k; }
        printf("%s = %s: \"%s\", %ld octeti\n", host, ip, first, t);
        close(s); freeaddrinfo(r);
    }
    return 0;
}

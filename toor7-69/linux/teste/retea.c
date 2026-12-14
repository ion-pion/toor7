#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
int main(void) {
    int s = socket(AF_INET, SOCK_STREAM, 0);
    struct sockaddr_in a; memset(&a, 0, sizeof a); a.sin_family = AF_INET; a.sin_port = htons(8000);
    inet_pton(AF_INET, "10.0.2.2", &a.sin_addr);
    if (connect(s, (struct sockaddr *)&a, sizeof a) < 0) { perror("connect"); return 1; }
    const char *r = "GET / HTTP/1.0\r\nHost: 10.0.2.2\r\n\r\n";
    write(s, r, strlen(r));
    char b[4096]; long tot = 0; int k; int first = 1;
    while ((k = read(s, b, sizeof b)) > 0) { if (first) { fwrite(b, 1, k < 120 ? k : 120, stdout); printf("\n...\n"); first = 0; } tot += k; }
    close(s);
    printf("retea (Linux, socket/connect/read): %ld octeti prin celula cubului\n", tot);
    return 0;
}

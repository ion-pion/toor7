import sys
TPL=sys.argv[1] if len(sys.argv)>1 else 'puntea15.tpl'
OUT=sys.argv[2] if len(sys.argv)>2 else 'puntea15.s'
H={0:'h_read',1:'h_write',2:'h_open',3:'h_close',4:'h_stat',5:'h_fstat',6:'h_stat',8:'h_espipe',9:'h_mmap',10:'h_zero',11:'h_zero',
12:'h_brk',13:'h_zero',14:'h_zero',16:'h_ioctl',19:'h_readv',20:'h_writev',24:'h_yield',25:'h_enomem',28:'h_zero',35:'h_nanosleep',
7:'h_poll',22:'h_pipe',293:'h_pipe2',284:'h_eventfd',290:'h_eventfd2',213:'h_epoll_create',291:'h_epoll_create',233:'h_epoll_ctl',232:'h_epoll_wait',281:'h_epoll_wait',23:'h_select',270:'h_pselect',271:'h_ppoll',39:'h_getpid',41:'h_socket',42:'h_connect',44:'h_sendto',45:'h_recvfrom',46:'h_sendmsg',47:'h_recvmsg',48:'h_zero',49:'h_bind',51:'h_sockname',52:'h_sockname',54:'h_zero',55:'h_zero',60:'h_exit',63:'h_uname',
72:'h_zero',74:'h_zero',79:'h_getcwd',95:'h_umask',96:'h_gettimeofday',102:'h_zeroid',104:'h_zeroid',107:'h_zeroid',108:'h_zeroid',110:'h_getpid',
131:'h_zero',158:'h_arch_prctl',186:'h_gettid',201:'h_time',202:'h_futex',218:'h_settid',228:'h_clock_gettime',230:'h_clock_nanosleep',
231:'h_exit_group',56:'h_clone',204:'h_affinity',200:'h_zero',62:'h_zero',234:'h_zero',257:'h_openat',262:'h_newfstatat',273:'h_zero',318:'h_getrandom'}
H.update({3:'h_close',4:'h_stat',5:'h_fstat',6:'h_stat',8:'h_lseek',17:'h_pread',21:'h_access',269:'h_faccessat',439:'h_faccessat',
32:'h_dup',33:'h_dup2',292:'h_dup3',72:'h_fcntl',83:'h_mkdir',258:'h_mkdirat',84:'h_rmdir',87:'h_unlink',263:'h_unlinkat',
89:'h_readlink',267:'h_readlink',217:'h_getdents64',2:'h_open',257:'h_openat',262:'h_newfstatat',58:'h_vfork',59:'h_execve',61:'h_wait4',157:'h_zero'})
FD={0,1,5,8,16,17,18,19,20,32,33,292,42,44,45,46,47,48,49,51,52,54,55,72,74,75,77,217,262,232,281,233}
N=440
tab='\n'.join('\t.quad\t%s'%H.get(i,'h_nosys') for i in range(N))
fdarg='\n'.join('\t.byte\t'+','.join('1' if j in FD else '0' for j in range(i,min(i+40,N))) for i in range(0,N,40))
src=open(TPL).read().replace('@@FDARG@@',fdarg).replace('@@TAB@@',tab).replace('@@N@@',str(N))
open(OUT,'w').write(src)

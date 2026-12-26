import signal; signal.signal(signal.SIGPIPE,signal.SIG_DFL)
import subprocess,bisect,collections,sys
S=sorted((int(l.split()[0],16),l.split()[2]) for l in subprocess.run(['nm','h2'],capture_output=True,text=True).stdout.split('\n') if len(l.split())==3 and l.split()[1] in 'tT')
A=[a for a,_ in S]; H=[int(x,16) for x in open('/tmp/prof.txt')]; C=collections.Counter(S[max(bisect.bisect_right(A,h)-1,0)][1] for h in H)
print(len(H)); [print('%5.1f%% %s'%(100*n/len(H),k)) for k,n in C.most_common(22)]

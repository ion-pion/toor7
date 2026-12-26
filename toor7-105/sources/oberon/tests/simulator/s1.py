from r2 import *
S1='ms 9000\ntap %d %d\nwait 20\ntap %d %d\nwait 30\n'%(X(1)*2)
if __name__=='__main__':
    r,o=run(S1+'shot s1\nhold 44\nhold 46\nhold 34\nms 600\nshot s2\nfree 44\nfree 46\nfree 34\nms 300\ntap 990 420\nwait 5\nshot s3',new=True); print(r,o[-300:])

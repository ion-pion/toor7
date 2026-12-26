from s3 import *
r,o=run(S1+'tap 1040 60\nwait 4\ntap 1050 294\nwait 4\nmove 1000 420\n'+'key 1020\n'*9+'wait 3\ntap 900 213\nwait 4\ntap 1050 213\nwait 4\nshot v1\ntap 1050 253\nwait 5\nshot v2\nkey 1111\nwait 5\nshot v3\ntap 200 557\nwait 5\nhold 16\nms 400\nshot v4\nfree 16\nms 300\ntap 309 735\nwait 20\nshot v5\n',new=True); print(r,o[-200:])

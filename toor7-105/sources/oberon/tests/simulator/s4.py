from s3 import *
T='ms 300\n'
r,o=run(S1+'tap 1040 60\nwait 4\ntap 188 310\nwait 4\nshot v1\nkey 1111\nwait 3\nmove 1000 420\n'+'key 1020\n'*9+'wait 3\nshot v2\ntap 900 454\nwait 4\ntap 1050 454\nwait 4\nshot v3\ntap 1050 494\nwait 5\nshot v4\nkey 1111\nwait 5\ntap 200 557\nwait 5\nhold 30\nms 400\nshot v5\nfree 30\ntap 150 65\nwait 3\nkey 1067\nkey 1067\nkey 1067\nwait 3\nshot v6',new=True); print(r,o[-200:])

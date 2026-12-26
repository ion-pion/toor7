from s1 import *
r,o=run(S1+'tap 1040 60\nwait 5\ntap 1245 60\nms 2600\nshot t1\nms 9000\nkey 1066\ntap 920 294\nms 300\nmove 484 60\nkey 1020\nkey 1020\nmove 250 200\nkey 1019\nkey 1019\nshot t2\nmove 40 370\nwait 2\nkey 1019\nwait 2\nshot t3\ntap 180 420\ntype  C5:2\nwait 3\nshot t4\nkey 1111\nhold 44\nms 400\nfree 44\nms 200\nshot t5',new=True); print(r,o[-300:])

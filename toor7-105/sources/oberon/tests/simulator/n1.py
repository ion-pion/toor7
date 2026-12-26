from r2 import *
r,o=run(S+go('10.0.2.2:7100/')+'ms 2500\nshot d1\n'+go('10.0.2.2:7100/films')+'ms 2500\nshot d2\n'+go('10.0.2.2:7100/r1')+'ms 1000\nshot d3\n'+go('10.0.2.2:7100/nope')+'ms 1000\nshot d4\nmods 4\nkey 1021\nmods 0\nms 1500\nmods 4\nkey 1021\nmods 0\nms 1500\nshot d5\nmods 4\nkey 1022\nmods 0\nms 1500\nshot d6\n',new=True); print(r,o[-300:])

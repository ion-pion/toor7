from r2 import *
r,o=run(S+go('10.0.2.2:7100/films')+'ms 2500\ntap 640 410\nms 6000\nshot e1\nkey 1111\nms 500\nshot e2\n'+go('10.0.2.2:7100/dl')+'ms 1500\nshot e3\ntap 300 200\nms 700\nshot e4\nms 3000\ntap 1292 68\nms 800\nshot e5\n',new=True); print(r,o[-300:])

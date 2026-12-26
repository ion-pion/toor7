python3 -c "
import random
random.seed($1)
for s in range($1,$1+150): print(s,700,'64','2',random.randint(300,45000))" | timeout 580 xargs -P 2 -L 1 bash one.sh > r2.txt 2>&1

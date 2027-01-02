"""Regarde ce que fait le fil principal de chaque copie du jeu, vingt fois par seconde. guette.py sortie secondes"""
import os, sys, time
out = open(sys.argv[1], 'w'); end = time.time() + float(sys.argv[2])
def pids():
    l = []
    for p in os.listdir('/proc'):
        if p.isdigit():
            try:
                c = open(f'/proc/{p}/cmdline').read()
            except OSError:
                continue
            if 'duo.tscn' in c and c.split('\0')[0].endswith('godot'):
                l.append((int(p), 'hote' if 'role=hote' in c else 'ami'))
    return l
last = {}; k = 0; P = []
while time.time() < end:
    if k % 20 == 0:
        P = pids()
    k += 1
    for p, who in P:
        try:
            s = open(f'/proc/{p}/task/{p}/stat').read().rsplit(')', 1)[1].split()
            w = open(f'/proc/{p}/task/{p}/wchan').read()
            try:
                y = open(f'/proc/{p}/task/{p}/syscall').read().split()[0]
            except OSError:
                y = '?'
            n = [0, 0]
            for t in os.listdir(f'/proc/{p}/task'):
                q = open(f'/proc/{p}/task/{t}/stat').read().rsplit(')', 1)[1].split()
                n[0] += 1; n[1] += int(q[11]) + int(q[12])
        except (OSError, IndexError):
            continue
        cpu = int(s[11]) + int(s[12])
        a = last.get(p, (cpu, n[1]))
        last[p] = (cpu, n[1])
        out.write('%.2f %s %d %s cpu=%d tous=%d fils=%d %s %s\n' % (time.time() % 10000, who, p, s[0], cpu - a[0], n[1] - a[1], n[0], w, y))
    time.sleep(0.05)

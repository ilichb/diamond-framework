import sys,csv,re,random; sys.path.insert(0,'tools'); import provenance_check as pc
from pathlib import Path
c=pc.Checker(Path('.').resolve()); res={r['id']:(r,t,st,s) for r,t,st,s in c.run()}
rows=[r for r in csv.DictReader(open('docs/audit/provenance-main-dispositions.csv')) if r['status']=='needs_label']
STOP=set('the and for with from that this are table value section line not only each must into than then when where which their values means mean per use used using'.split())
def words(s):
    return {w.lower() for w in re.findall(r'[A-Za-z][A-Za-z0-9_*+\-]{2,}',s) if w.lower() not in STOP}
print('NEEDS_LABEL',len(rows))
rng=random.Random(20261217); sample=set(r['id'] for r in rng.sample(rows,min(20,len(rows))))
for r in rows:
    rid=r['id']; row,t,st,s=res[rid]
    paper=c.paper[int(row['line'])-1]
    paths=c._paths(row); cands=c._candidates(paths)
    pw=words(paper)
    seen={}; scores=[]
    for v,tok,where,line in cands:
        if where in seen: continue
        seen[where]=line
        ow=words(line); common=pw & ow
        scores.append((len(common),where,line,common))
    scores.sort(reverse=True)
    mark='SAMPLE' if rid in sample else ''
    print(f"\n=== {rid} L{row['line']} tok={row['token']} {mark}")
    print('PAPER:',paper.strip()[:220])
    for sc,where,line,common in scores[:3]:
        print(f"  score={sc} {where.split('/')[-1]} common={sorted(common)} | {line.strip()[:120]}")
    if not scores: print('  NO CANDIDATE LINES')

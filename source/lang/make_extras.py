# make_extras.py <code> <language>: extras_<code>.tsv (English text -> text) -> out/extras_<language>.txt
import json,sys,os
d=os.path.dirname(os.path.abspath(__file__)); code,lang=sys.argv[1],sys.argv[2]
def esc(s): return s.replace('\\','\\\\').replace('"','\\"').replace('\n','\\n')
out=['"lang"','{','"Language" "%s"'%lang,'"Tokens"','{']
n=0
# extras_<code>.num: "<line in extras_base.lst>\t<text>" -> made into extras_<code>.tsv (English\ttext)
num=os.path.join(d,'extras_%s.num'%code)
if os.path.exists(num):
    base=open(os.path.join(d,'extras_base.lst'),encoding='utf-8').read().split('\n')
    rows=[]
    for line in open(num,encoding='utf-8'):
        line=line.rstrip('\n')
        if '\t' in line:
            i,t=line.split('\t',1); rows.append(base[int(i)-1]+'\t'+t)
    open(os.path.join(d,'extras_%s.tsv'%code),'w',encoding='utf-8').write('\n'.join(rows)+'\n')
for line in open(os.path.join(d,'extras_%s.tsv'%code),encoding='utf-8'):
    line=line.rstrip('\n')
    if not line.strip(): continue
    src,t=line.split('\t',1)
    src=src.replace('\\n','\n'); t=t.replace('\\n','\n')
    if src.count('%')!=t.count('%'): print('placeholders differ:',i,repr(src)[:60],file=sys.stderr)
    out.append('"@%s" "%s"'%(esc(src),esc(t))); n+=1
# country names (server browser filter) from macOS's Unicode list, unless the tsv has its own
have={l.split('\t',1)[0] for l in open(os.path.join(d,'extras_%s.tsv'%code),encoding='utf-8') if '\t' in l}
cp=os.path.join(d,'countries_%s.tsv'%code)
if os.path.exists(cp):
    for line in open(cp,encoding='utf-8'):
        if '\t' not in line: continue
        src,t=line.rstrip('\n').split('\t',1)
        if src not in have: out.append('"@%s" "%s"'%(esc(src),esc(t))); n+=1
out+=['}','}','']
os.makedirs(os.path.join(d,'out'),exist_ok=True)
open(os.path.join(d,'out','extras_%s.txt'%lang),'w',encoding='utf-8').write('\ufeff'+'\n'.join(out))
print(lang,n)

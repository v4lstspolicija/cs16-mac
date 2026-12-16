# extract.py [code]: our own English menu texts (string literals in mainui menus/controls) -> extras_en.lst;
# with a language code, prints the ones extras_<code>.tsv has no translation for
import re,glob,os,sys
d=os.path.dirname(os.path.abspath(__file__)); src=os.path.join(d,'..','cs16-client','3rdparty','mainui_cpp')
files=sorted(glob.glob(src+'/menus/*.cpp')+glob.glob(src+'/menus/client/*.cpp')+glob.glob(src+'/controls/*.cpp'))
def unesc(s): return re.sub(r'\\(["\\nt\'])',lambda m:{'n':'\n','t':'\t'}.get(m.group(1),m.group(1)),s)
out=[];seen=set()
for f in files:
    s=open(f,errors='ignore').read()
    s=re.sub(r'//[^\n]*','',s); s=re.sub(r'/\*.*?\*/','',s,flags=re.S); s=re.sub(r'#\s*include[^\n]*','',s)
    s=re.sub(r'(Con_N?D?Printf|Con_Reportf|ClientCmdF?|ClientCmd)\s*\([^;]*;','',s)  # console output, commands
    for m in re.finditer(r'"((?:\\.|[^"\\\n])*)"(?:\s*"((?:\\.|[^"\\\n])*)")*',s):
        t=unesc(''.join(re.findall(r'"((?:\\.|[^"\\\n])*)"',m.group(0))))
        if not re.search(r'[A-Za-z]{2}',t) or '\\x' in t: continue
        if re.match(r'^(#|GameUI_|Cstrike_|CStrike_|ServerBrowser_|StringsList_|@)',t): continue
        if t.startswith(('<','+','-','.','gfx/','models/','http','logos/','touch_','\\')): continue
        if re.match(r'^[A-Z]{2,3}$',t) or re.match(r'^[A-Za-z0-9]+_[A-Za-z0-9_]+$',t): continue
        if re.match(r'^[a-z0-9_+\-/.*%]+( [^A-Z]*)?\n?$',t) and not re.search(r'[a-z]+ [a-z]+ [a-z]+',t): continue
        if re.match(r'^[A-Za-z0-9]+$',t) and not re.match(r'^[A-Z][a-z]+$',t): continue
        if re.search(r'[{}]|^\$|^%[a-z0-9.]+$',t) or t.endswith('\n'): continue
        if t not in seen: seen.add(t); out.append(t)
open(os.path.join(d,'extras_en.lst'),'w',encoding='utf-8').write('\n'.join(x.replace('\n','\\n') for x in out)+'\n')
print(len(out),'texts',file=sys.stderr)
if len(sys.argv)>1:
    have=set()
    for line in open(os.path.join(d,'extras_%s.tsv'%sys.argv[1]),encoding='utf-8'):
        if '\t' in line: have.add(line.split('\t',1)[0])
    for x in out:
        k=x.replace('\n','\\n')
        if k not in have: print(k)

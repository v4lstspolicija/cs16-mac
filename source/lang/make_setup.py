# setup/<code>.num (numbered like setup/base.lst, the English) -> out/setup/<language>.txt:
# "English<TAB>translation" lines for the setup window (installer/cs16_setup.m LoadLanguage)
import re,sys,os
L=os.path.dirname(os.path.abspath(__file__))
names={'fr':'french','es':'spanish','pl':'polish','pt-BR':'brazilian','ro':'romanian','tr':'turkish',
       'ru':'russian','uk':'ukrainian','zh-Hans':'schinese','zh-Hant':'tchinese'}
def read(p): return dict(l.rstrip('\n').split('\t',1) for l in open(p,encoding='utf-8') if '\t' in l)
base=read(f'{L}/setup/base.lst')
os.makedirs(f'{L}/out/setup',exist_ok=True)
bad=0
for code,lang in names.items():
    tr=read(f'{L}/setup/{code}.num')
    out=[]
    for n,en in base.items():
        t=tr.get(n)
        if not t: print(lang,'missing',n); bad+=1; continue
        ph=lambda s: sorted(re.findall(r'%(?:@|d|llu|%)',s))
        if ph(t)!=ph(en) or t.count('\\n')!=en.count('\\n'): print(lang,'placeholders',n); bad+=1
        out.append(f'{en}\t{t}')
    open(f'{L}/out/setup/{lang}.txt','w',encoding='utf-8').write('\n'.join(out)+'\n')
    print(lang,len(out))
# every text the setup asks for is in the list (a new one: add it to setup/base.lst and translate it)
src=open(os.path.expanduser('~/Library/Caches/cs16-native-build/installer/cs16_setup.m'),encoding='utf-8').read()
for m in re.finditer(r'T\( @"((?:[^"\\]|\\.)*)" \)',src):
    t=m.group(1).replace('\\"','"')
    if t not in base.values(): print('not in base.lst:',t[:70]); bad+=1
sys.exit(1 if bad else 0)

import json,glob,sys,os,math
from pathlib import Path
O=Path(__file__).parent
import csv,statistics as s
for h in range(4):
 vals=[]; jumps=[]; f=[]; summary={}
 for p in sorted((O/f'helm{h}').rglob('*.csv')):
  r=list(csv.DictReader(p.open()))
  vals.extend([abs(float(x['datum'])*57.3) for x in r]);jumps.extend([abs(float(t['datum'])-float(q['datum']))*57.3 for t,q in zip(r[1:],r)])
  f.extend([abs(float(t['authority'])-float(q['authority'])) for t,q in zip(r[1:],r) if float(t['signal'])*float(q['signal'])>0])
  if 'care' in p.name or 'save' in p.name or 'lean' in p.name: summary[p.stem]=(r[-1]['aboard'],len(r),round(float(r[-1]['x'])))
 print(h,*[round(max(x),2) for x in (vals,jumps,f)],summary)

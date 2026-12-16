"""Run with Python 3.10+ from any folder. No modifications or network access."""
from pathlib import Path
import csv, re, wave, sys
root=Path(__file__).resolve().parents[1]
def rows(name):
 with (root/name).open(encoding='utf-8-sig',newline='') as f:
  return list(csv.DictReader(f))
def audio(path):
 if not path.is_file() or path.stat().st_size<64:return False
 if path.suffix=='.wav':
  with wave.open(str(path)) as w:
   assert w.getnframes()>0 and w.getframerate()>0, path
   if w.getnchannels()!=1:print('Check mono for spatial playback',path)
 return True
def lookup(folder,stem):
 folder=root/folder.removeprefix('res://')
 matches=[p for p in folder.glob(stem+'.*') if p.suffix in {'.wav','.mp3','.ogg'} and p.stem==stem and audio(p)]
 assert len(matches)<2,('Duplicate formats',matches)
 return bool(matches)
v=rows('VOICE_RECORDING_MANIFEST.csv')
m=rows('MONSTER_AUDIO_MANIFEST.csv')
loc={r['keys']:r for r in rows('localization/strings.csv')}
spoken={k for k in loc if re.fullmatch(r'(P_ME_\d|P_CUSTOMER_1|LINE_.+|C[1-6]_(?:ME|SEC|TAPE|CALL|RADIO|ENTITY)_\d|V5_(?:ME2?|SEC2?|HOME|FREE|TAPE|RESIDENT)|V6_(?:ORDER|RIDE|[QGTSH]\d))',k)}-{'C5_TAPE_6'}
assert {r['dialogue_id'] for r in v if r['type']=='spoken'}==spoken
code='\n'.join(f.read_text(encoding='utf-8') for p in ['scripts','data'] for f in (root/p).rglob('*') if f.suffix in {'.gd','.json'})
assert len({r['dialogue_id'] for r in v})==len(v)
assert len({r['id'] for r in m})==len(m)
for r in v:
 k=r['dialogue_id']
 assert all(r.values()) and r['required_filename']==k+'.wav' and '"'+k+'"' in code,k
 if k in spoken:assert [r['turkish_dialogue'],r['english_dialogue']]==[loc[k]['tr'],loc[k]['en']],k
print('Spoken',len(spoken),'nonverbal',len(v)-len(spoken))
for lang in ('tr','en'):
 missing=[r['dialogue_id'] for r in v if not lookup(r[lang+'_destination_folder'],r['dialogue_id'])]
 print(lang,'files found',len(v)-len(missing),'/',len(v),'missing',len(missing))
 if '--list' in sys.argv:print(' '.join(missing))
external=0
for r in m:
 p=root/r['included_source'].removeprefix('res://')
 assert all(r.values()) and audio(p) and p.name==r['filename'] and r['id']==p.stem.upper(),p
 with wave.open(str(p)) as w:assert abs(w.getnframes()/w.getframerate()-float(r['duration_seconds']))<.01,p
 external+=lookup(r['destination_folder'],p.stem)
print('Monster sounds',len(m),'external overrides',external)
print('File presence only. Check licensing, speech, timing and levels before release.')

"""Offline by default. Opt-in ElevenLabs synthesis uses a licensed voice map and ffmpeg."""
import argparse, csv, io, json, os, re, shutil, subprocess, urllib.request, wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LANG = {'tr': 'turkish_dialogue','en':'english_dialogue'}

def manifest(root=ROOT):
    with (root/'VOICE_RECORDING_MANIFEST.csv').open(encoding='utf-8-sig', newline='') as f:
        return list(csv.DictReader(f))

def exists(path):
    return any(path.with_suffix(ext).exists() for ext in ('.wav','.ogg','.mp3'))

def slots(rows,root=ROOT):
    seen=set()
    for row in rows:
        key=row['dialogue_id']
        if key in seen or not re.fullmatch('[A-Z0-9_]+',key) or row['required_filename']!=key+'.wav':
            raise ValueError(key)
        seen.add(key)
        for lang,field in LANG.items():
            folder='res://assets/voice/'+lang+'/'
            if row[lang+'_destination_folder']!=folder: raise ValueError(folder)
            path=root/'assets'/'voice'/lang/(key+'.wav')
            if exists(path): continue
            yield dict(dialogue_id=key,language=lang,character_name=row['character_name'],text=row[field],
                emotional_delivery=row['emotional_delivery'],voice_characteristics=row['voice_characteristics'],
                scene=row['scene'],trigger=row['dialogue_trigger'],destination=folder,filename=path.name,
                status='MISSING',method='manual' if row['type']!='spoken' else 'tts'),path

def save_new(path, data):
    with wave.open(io.BytesIO(data),'rb') as audio:
        if audio.getnchannels()!=1 or audio.getnframes()<100: raise ValueError('Invalid audio')
    if exists(path): raise FileExistsError(path)
    path.parent.mkdir(parents=True,exist_ok=True)
    with path.open('xb') as out:
        out.write(data)

def synth(row,voice,token):
    url='https://api.elevenlabs.io/v1/text-to-speech/'+voice+'?output_format=mp3_44100_128'
    body=json.dumps(dict(text=row['text'],model_id='eleven_multilingual_v2',language_code=row['language'])).encode()
    req=urllib.request.Request(url,data=body,headers={'xi-api-key':token,'Content-Type':'application/json'})
    with urllib.request.urlopen(req,timeout=90) as resp:
        mp3=resp.read()
    import tempfile
    with tempfile.TemporaryDirectory() as folder:
        output=Path(folder)/'take.wav'
        subprocess.run(['ffmpeg','-nostdin','-loglevel','error','-f','mp3','-i','pipe:0','-ac','1','-ar','44100','-c:a','pcm_s16le',str(output)],input=mp3,check=True)
        return output.read_bytes()

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--lang',choices=LANG)
    parser.add_argument('--generate',action='store_true')
    parser.add_argument('--limit',type=int)
    parser.add_argument('--voice-map',type=Path)
    args=parser.parse_args()
    jobs=[(r,p) for r,p in slots(manifest()) if not args.lang or r['language']==args.lang]
    eligible=[(r,p) for r,p in jobs if r['method']=='tts']
    print('Missing',len(jobs),'spoken',len(eligible),'manual',len(jobs)-len(eligible))
    if not args.generate:
        for r,p in jobs: print(r['method'],r['character_name'],p.relative_to(ROOT))
        return
    if not args.lang or not args.voice_map or not args.limit or args.limit<1:
        parser.error('Explicit --lang, --voice-map and positive --limit required')
    if not eligible: return
    if not shutil.which('ffmpeg'): parser.error('Install ffmpeg first')
    token=os.environ.get('ELEVENLABS_API_KEY')
    if not token: parser.error('Set ELEVENLABS_API_KEY outside this project')
    voices=json.loads(args.voice_map.read_text(encoding='utf-8-sig'))[args.lang]
    batch=eligible[:args.limit]
    for row,path in batch:
        if not re.fullmatch('[A-Za-z0-9_-]{5,100}',voices.get(row['character_name'],'')):
            parser.error('Missing voice for '+row['character_name'])
    for row,path in batch:
        if exists(path): continue
        save_new(path,synth(row,voices[row['character_name']],token))
        print('Created',path.name)
if __name__=='__main__': main()

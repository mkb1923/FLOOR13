"""Network-free checks. WAV fixtures exist only inside TemporaryDirectory."""
import contextlib, csv, io, tempfile, unittest, wave, sys
from pathlib import Path
from unittest.mock import patch
import missing_voice as mv

class Safety(unittest.TestCase):
    def test_inventory(self):
        rows=mv.manifest()
        jobs=list(mv.slots(rows))
        with (mv.ROOT/'MISSING_RECORDINGS.csv').open(encoding='utf-8-sig',newline='') as f:
            self.assertEqual([r for r,_ in jobs],list(csv.DictReader(f)))
        self.assertEqual(len(rows),124)
        self.assertEqual(len(jobs),64)
        self.assertEqual([r['dialogue_id'] for r,_ in jobs if r['method']=='manual'],['RX_IMPACT']*2)
        for lang in mv.LANG:
            self.assertEqual(sum(r['language']==lang for r,_ in jobs),32)

    def test_dry_run(self):
        with patch.object(sys,'argv',['missing_voice.py']), patch.object(mv,'synth') as request:
            with contextlib.redirect_stdout(io.StringIO()): mv.main()
            request.assert_not_called()

    def test_reject_duplicates(self):
        first=mv.manifest()[0]
        with self.assertRaises(ValueError): list(mv.slots([first,first]))

    def test_no_overwrite(self):
        buf=io.BytesIO()
        with wave.open(buf,'wb') as f:
            f.setparams((1,2,24000,0,'NONE','none'))
            f.writeframes(bytes(480))
        with tempfile.TemporaryDirectory() as d:
            for ext in ('.wav','.mp3','.ogg'):
                path=Path(d)/('clip_'+ext[1:]+'.wav')
                other=path.with_suffix(ext)
                other.write_bytes(b'keep')
                with self.assertRaises(FileExistsError): mv.save_new(path,buf.getvalue())
                self.assertEqual(other.read_bytes(),b'keep')
            new=Path(d)/'new.wav'
            mv.save_new(new,buf.getvalue())
            self.assertEqual(new.read_bytes(),buf.getvalue())
            with self.assertRaises(wave.Error): mv.save_new(Path(d)/'bad.wav',b'bad data')

if __name__=='__main__': unittest.main()

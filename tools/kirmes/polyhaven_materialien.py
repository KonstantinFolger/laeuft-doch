"""Reproduziert die CC0-Materialkarten; Quelle und Originalprüfsummen in QUELLEN.json.
Benötigt Python, Pillow und NumPy. Normalen RG + Rauheit B werden zusammengepackt.
"""
import json,urllib.request,hashlib,os,concurrent.futures,io
from pathlib import Path
from PIL import Image
import numpy as np
root=Path(__file__).resolve().parents[2]/'assets'/'grafik'/'pbr'
root.mkdir(parents=True,exist_ok=True)
ids={'gras':'sparse_grass','weg':'forest_ground_04','matsch':'mud_forest','fels':'mossy_rock','rinde':'pine_bark','holz':'weathered_planks'}
ua={'User-Agent':'LaeuftDoch game material setup (private development; Poly Haven CC0 assets)'}
def get(url):
 return urllib.request.urlopen(urllib.request.Request(url,headers=ua),timeout=45).read()
def fetch(pair):
 name,asset=pair
 info=json.loads(get('https://api.polyhaven.com/files/'+asset));result={}; manifest={}
 for typ in ['Diffuse','nor_gl','Rough']:
  entry=info[typ]['1k']['jpg']; data=get(entry['url']);assert hashlib.md5(data).hexdigest()==entry['md5']
  im=Image.open(io.BytesIO(data)).convert('RGB');result[typ]=im;manifest[typ]={'url':entry['url'],'md5':entry['md5']}
 # Source diffuse kept as JPG (1k); normals + roughness packed, resampled only if needed.
 result['Diffuse'].save(root/(name+'_farbe.jpg'),quality=92,optimize=True)
 n=np.asarray(result['nor_gl']);rough=np.asarray(result['Rough'].resize(result['nor_gl'].size).convert('L'))
 arr=np.dstack((n[:,:,:2],rough));Image.fromarray(arr,'RGB').save(root/(name+'_nr.jpg'),quality=95,subsampling=0,optimize=True)
 print(name,asset,result['Diffuse'].size,flush=True)
 return name,{'asset':asset,'page':'https://polyhaven.com/a/'+asset,'license':'CC0-1.0','source':manifest}
with concurrent.futures.ThreadPoolExecutor(max_workers=3) as ex:
 results=dict(ex.map(fetch,ids.items()))
(root/'QUELLEN.json').write_text(json.dumps(results,indent=2)+'\n')

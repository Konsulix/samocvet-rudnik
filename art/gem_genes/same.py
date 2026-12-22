# the gem without inclusions must stay as it was, to the pixel: py art/gem_genes/same.py <plain folder A> <plain folder B>
import sys,glob,os
from PIL import Image,ImageChops
for p in sorted(glob.glob(sys.argv[1]+'/*_plain.png')):
    a=Image.open(p).convert('RGB'); b=Image.open(os.path.join(sys.argv[2],os.path.basename(p))).convert('RGB')
    d=ImageChops.difference(a,b); print(os.path.basename(p),'max',max(x[1] for x in d.getextrema()),'bbox',d.getbbox())

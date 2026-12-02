# compare.py <out.png> <shot,shot,...> <dir:label> ...: one row per layout, one column per shot, cropped to the phone outline
import sys
from PIL import Image, ImageDraw
import numpy as np
out, shots, rows = sys.argv[1], sys.argv[2].split(','), [a.split(':', 1) for a in sys.argv[3:]]
def crop(path, label):
    im = Image.open(path).convert('RGB'); a = np.array(im).astype(int)
    m = (abs(a[:,:,0]-255)<30)&(a[:,:,1]<40)&(abs(a[:,:,2]-255)<30)
    ys, xs = np.nonzero(m)
    c = im.crop((xs.min(), ys.min(), xs.max()+1, ys.max()+1))
    d = ImageDraw.Draw(c); d.rectangle((0, c.height-22, 8+7*len(label), c.height), fill=(0,0,0)); d.text((5, c.height-18), label, fill=(255,255,0))
    return c
ims = [[crop(f'{d}/{s}.png', f'{lab} / {s}') for s in shots] for d, lab in rows]
w = max(i.width for r in ims for i in r); h = max(i.height for r in ims for i in r)
sheet = Image.new('RGB', (w*len(shots)+4*(len(shots)-1), h*len(rows)+4*(len(rows)-1)), (40,40,40))
for y, r in enumerate(ims):
    for x, i in enumerate(r): sheet.paste(i, (x*(w+4), y*(h+4)))
sheet.save(out); print(out, sheet.size)

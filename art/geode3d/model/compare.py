from PIL import Image,ImageDraw,ImageFont,ImageOps
from pathlib import Path
import os
os.chdir(Path(__file__).resolve().parent)
ref=Image.open('shell_e.png').convert('RGB')
sheet=Image.new('RGB',(1496,1220),'#1c1817')
draw=ImageDraw.Draw(sheet)
font=ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf',21)
for n,(label,crop) in enumerate([('FRONT',(14,40,451,404)),('EXPLODED',(12,466,780,1012))]):
    y=62+n*599
    left=ref.crop(crop)
    if not n: right_crop=(54,54,846,846)
    right=Image.open('preview_'+label.lower()+'.png').convert('RGB')
    if not n: right=right.crop(right_crop)
    for i,im in enumerate([left,right]):
        x=24+i*732
        draw.text((x,y-38),label+'    /    '+['REFERENCE','CYCLES'][i],fill='#e8ded3',font=font)
        im=ImageOps.pad(im,(716,535),method=Image.Resampling.LANCZOS,color=im.getpixel((3,3)))
        sheet.paste(im,(x,y))
sheet.save('cmp.png')



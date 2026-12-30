from PIL import Image
import sys
o=sys.argv[1]; L=lambda n:Image.open(f'{o}/{n}.png').convert('RGB')
s=Image.new('RGB',(8*260,450+563)); 
for i,n in enumerate(('front','back')): m=L(n).resize((800,450)); s.paste(m,(i*805,0))
s.paste(L('outside').resize((465,349)),(1612,0))
for k in range(8): s.paste(L(f'phone_{k+1}').resize((257,556)),(k*260,455))
s.save(o+'/sheet.jpg',quality=90)

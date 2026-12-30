# the cabinet's floor plan, eight walls, second order: py plan8.py -> plan8.png
from PIL import Image, ImageDraw, ImageFont
from math import *
S=1400; c=(S/2,S/2+20); R=570; A=R*cos(pi/8)
im=Image.new('RGB',(S,S+20),'#14161c'); d=ImageDraw.Draw(im)
F=lambda n:ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf',n)
P=lambda a,r:(c[0]+r*sin(radians(a)),c[1]-r*cos(radians(a)))
v=[P(22.5+45*i,R) for i in range(8)]
d.polygon(v,fill='#3a2a20')
for i in range(8): d.line([v[i],P(22.5+45*i,80)],fill='#5a4332',width=5)
d.line(v+[v[0]],fill='#a9835b',width=26,joint='curve')
def rect(a,w,r0,r1,col):
    t=(cos(radians(a)),sin(radians(a))); n=(sin(radians(a)),-cos(radians(a)))
    q=lambda x,r:(c[0]+t[0]*x+n[0]*r,c[1]+t[1]*x+n[1]*r)
    d.polygon([q(-w/2,r1),q(w/2,r1),q(w/2,r0),q(-w/2,r0)],fill=col)
W=lambda a,w,col:rect(a,w,A-11,A+11,col)
W(45,310,'#6fa8ff'); W(135,160,'#e0b070'); W(270,130,'#7a5a3a')
rect(180,300,A-14,A+110,'#a9835b'); rect(180,262,A-20,A+92,'#3a2a20'); rect(180,262,A+92,A+112,'#6fa8ff'); rect(180,262,A+45,A+90,'#8a3a3a')
rect(270,300,A-34,A-16,'#a8324a'); rect(225,300,A-70,A-16,'#c9a13a')
rect(0,330,A-90,A-16,'#7c5cc0'); rect(45,240,A-130,A-55,'#8a6238'); rect(90,280,A-100,A-16,'#c2571f'); rect(-45,350,A-100,A-16,'#8a6238')
for p in v: d.ellipse([p[0]-22,p[1]-22,p[0]+22,p[1]+22],fill='#d9b27c')
d.ellipse([c[0]-75,c[1]-75,c[0]+75,c[1]+75],outline='#d9b27c',width=6)
def tx(a,r,s,col='#f2e6d0',n=32):
    x,y=P(a,r); d.multiline_text((x,y),s,font=F(n),fill=col,anchor='mm',align='center',spacing=4)
tx(0,0,'ты\nздесь','#d9b27c',30)
tx(0,360,'1. Витрина\nс камнями'); tx(45,305,'2. Большое\nокно и стол'); tx(90,315,'3. Камин\nи награды'); tx(135,400,'4. Вход'); tx(180,410,'5. Эркер:\nокно, скамья,\nтелескоп'); tx(225,335,'6. Украшения'); tx(270,350,'7. Гобелен\n(за ним дверь)',n=28); tx(-45,300,'8. Верстак\nи ниша')
im.save('plan8.png')

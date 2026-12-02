"""Pixel clothing overlays for Yecatz. Requires PySide6.

Jewel mask assets are maintained separately by generate_jewel_mask.swift.
This script deliberately leaves all jewel and jewel-spark overlays untouched.
"""
from pathlib import Path
from PySide6.QtCore import QPoint, Qt
from PySide6.QtGui import QColor, QImage, QPainter, QPolygon
root=Path(__file__).resolve().parent.parent
out=root/'Assets'/'Wardrobe'

def rect(p,c,x,y,w,h):p.fillRect(x,y,w,h,QColor(c))
def poly(p,c,pts):
 p.setPen(Qt.PenStyle.NoPen);p.setBrush(QColor(c));p.drawPolygon(QPolygon([QPoint(x,y) for x,y in pts]))

def paint(p,kind,center,side=False):
 if kind=='walker':
  x=center; ink='#17171b'; black='#25262c'; shade='#41434a'
  left,right = (-34,53) if side else (-45,45)
  poly(p,ink,[(x+left,91),(x+left+5,87),(x+right-5,87),(x+right,91),(x+right-5,107),(x+25,113),(x-25,113),(x+left+5,107)])
  poly(p,black,[(x+left+3,92),(x+left+7,89),(x+right-7,89),(x+right-3,92),(x+right-7,104),(x+23,110),(x-23,110),(x+left+7,104)])
  rect(p,shade,x+left+7,91,right-left-14,2)
  # White, angular interlocking AW monogram in the spirit of Alan Walker's mark.
  white='#e8e9e5'
  for xx,yy in [(-13,104),(-11,101),(-9,98),(-7,95),(-5,98),(-3,101),(-1,104),
                (0,95),(1,98),(2,101),(3,104),(5,101),(7,98),(8,101),(9,104),(11,101),(12,98),(13,95)]:
   rect(p,white,x+xx,yy,2,2)
  rect(p,white,x-10,102,8,2)
 elif kind in ('formal','tails'):
  # Satin lapel edge and buttons follow the original jacket silhouette.
  light='#77737b'; shadow='#19171d'
  if side:
   for i in range(10):rect(p,light,center+12+i*2,119+i*2,3,3)
   rect(p,'#d5c4a5',center+5,160,2,2)
   if kind=='tails':
    poly(p,shadow,[(center+17,173),(center+35,171),(center+39,198),(center+28,202),(center+21,186)])
    poly(p,'#35313a',[(center+20,175),(center+33,174),(center+36,195),(center+29,198),(center+23,184)])
  else:
   for i in range(10):
    rect(p,light,center-25+i*2,120+i*2,3,3);rect(p,light,center+22-i*2,120+i*2,3,3)
   for y in (158,168):rect(p,'#b9a785',center+1,y,2,2)
   if kind=='tails':
    for direction in (-1,1):
     poly(p,shadow,[(center+direction*15,174),(center+direction*31,174),(center+direction*35,200),(center+direction*23,203),(center+direction*17,187)])
     poly(p,'#35313a',[(center+direction*18,176),(center+direction*29,176),(center+direction*32,197),(center+direction*25,199),(center+direction*20,186)])

for name in ('cat','cat-blink','cat-entry'):
 original=QImage(str(root/'Assets'/f'{name}.png'))
 entry=name=='cat-entry';width=720 if entry else 180
 small=original.scaled(width,220,Qt.AspectRatioMode.IgnoreAspectRatio,Qt.TransformationMode.FastTransformation)
 for kind in ('formal','tails','walker','glove-white','glove-black'):
  layer=QImage(width,220,QImage.Format.Format_RGBA8888);layer.fill(Qt.GlobalColor.transparent)
  if kind.startswith('glove-'):
   # Recolor only orange pixels in the hand-height region; retain the original paw silhouette.
   for y in range(135,178):
    for x in range(width):
     c=small.pixelColor(x,y)
     if c.alpha()>80 and c.red()>110 and c.red()>c.green()*1.2 and c.green()>40 and c.green()>c.blue()*1.1:
      lum=(c.red()+c.green()+c.blue())/3
      if kind=='glove-white': v=max(145,min(245,int(175+(lum-100)*0.48)))
      else:v=max(30,min(90,int(45+(lum-100)*0.22)))
      layer.setPixelColor(x,y,QColor(v,v-2,v-1,c.alpha()))
  else:
   p=QPainter(layer)
   if entry:
    for i in range(4):
     p.save();p.translate(i*180,0);paint(p,kind,74 if i<3 else 80,i<3);p.restore()
   else:paint(p,kind,90)
   p.end()
  layer=layer.scaled(original.width(),original.height(),Qt.AspectRatioMode.IgnoreAspectRatio,Qt.TransformationMode.FastTransformation)
  assert layer.save(str(out/f'{name}-clothes-{kind}.png'))
 print(name,'done')

print('Jewel mask assets unchanged. Generate them separately with tools/generate_jewel_mask.swift.')

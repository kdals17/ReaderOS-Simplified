#!/usr/bin/env python3
"""Illustrative RC3 layout renders at representative dp widths, not device screenshots."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path('dist/rc3-previews')
OUT.mkdir(parents=True, exist_ok=True)
PAPER = '#f6f2e9'
SURFACE = '#fffdf8'
INK = '#292722'
MUTED = '#716c62'
ACCENT = '#765744'
LINE = '#d9d0c3'
WASH = '#eee8dc'
SERIF = '/usr/share/fonts/google-noto/NotoSerif-Regular.ttf'
SANS = '/usr/share/fonts/google-noto/NotoSans-Regular.ttf'
SCALE = 3

def font(size, serif=False):
    return ImageFont.truetype(SERIF if serif else SANS, size * SCALE)

def draw_preview(name, width, height, density, settings=False):
    im = Image.new('RGB', (width * SCALE, height * SCALE), PAPER)
    d = ImageDraw.Draw(im)
    def box(x0,y0,x1,y1,color,r=0,outline=None):
        d.rounded_rectangle((x0*SCALE,y0*SCALE,x1*SCALE,y1*SCALE), radius=r*SCALE,
                            fill=color, outline=outline, width=SCALE if outline else 1)
    def txt(x,y,value,size,color=INK,serif=False):
        d.text((x*SCALE,y*SCALE), value, font=font(size,serif), fill=color,
               stroke_width=0, anchor='lt')
    def lines(x,y,value,size,max_width,color=MUTED,serif=False,line_height=None):
        line_height = line_height or size + 8
        words=value.split()
        current=''
        for word in words:
            candidate=(current+' '+word).strip()
            if d.textlength(candidate,font=font(size,serif)) / SCALE > max_width and current:
                txt(x,y,current,size,color,serif); y+=line_height; current=word
            else: current=candidate
        if current: txt(x,y,current,size,color,serif); y+=line_height
        return y
    def button(x,y,w,h,label,fill,fg=INK,outline=None,size=15):
        box(x,y,x+w,y+h,fill,13,outline)
        f=font(size)
        bb=d.textbbox((0,0),label,font=f)
        textw=(bb[2]-bb[0])/SCALE
        txt(x+(w-textw)/2,y+(h-size)/2-2,label,size,fg)
    x=24; usable=width-48
    if settings:
        button(x,20,usable,48,'‹  ReaderOS Home',PAPER,ACCENT,size=15)
        box(x,68,width-x,69,LINE)
        txt(x,88,'READEROS  /  SETTINGS',12,ACCENT)
        txt(x,120,'Make reading yours.',32,INK,True)
        y=172
        y=lines(x,y,'Choose one app for Read. Favorites stay close by on Home.',15,usable)
        y+=16
        txt(x,y,'YOUR READERS',12,ACCENT); y+=27
        panel_y=y
        rows=[('KOReader','Local EPUB and PDF reading','Installed · Available'),
              ('Amazon Kindle','Purchased Kindle books','Installed · Available'),
              ('Libby','Public library books and audio','Not installed'),
              ('Google Play Books','Google book collections','Not installed'),
              ('Moon+ Reader','Customizable local reading','Not installed')]
        heights=[131,131,180,180,180]
        box(x,panel_y,width-x,panel_y+sum(heights)+12,SURFACE,18,LINE)
        offset=0
        for i,(reader_name,purpose,state) in enumerate(rows):
            ry=panel_y+12+offset
            if i: box(x+16,ry-5,width-x-16,ry-4,LINE)
            txt(x+18,ry,reader_name,19,INK if i<2 else MUTED,True)
            txt(x+18,ry+29,purpose,13,MUTED)
            txt(x+18,ry+52,state,13,ACCENT)
            txt(x+19,ry+85,'◉  Use for Read' if i==0 else '○  Use for Read',15,INK)
            txt(x+usable//2,ry+85,'□  Favorite',15,INK)
            if i>=2:
                button(x+18,ry+120,usable-36,48,'Official install page',SURFACE,ACCENT,LINE,14)
            offset+=heights[i]
    else:
        txt(x,24,'READEROS  /  YOUR READING SPACE',12,ACCENT)
        box(x,53,width-x,54,LINE)
        txt(x,73,'Settle in and read.',34,INK,True)
        txt(x,130,'A quiet place for the books you love.',15,MUTED)
        card_y=170
        card_h=308
        box(x,card_y,width-x,card_y+card_h,SURFACE,18,LINE)
        cx=x+20; cw=usable-40
        txt(cx,card_y+16,'READ',12,ACCENT)
        txt(cx,card_y+40,'Your next chapter',27,INK,True)
        txt(cx,card_y+83,'Open KOReader to continue reading.',15,MUTED)
        button(cx,card_y+118,cw,66,'Read in KOReader',INK,SURFACE,size=19)
        # Optional favorite state shown so the arrangement is reviewable.
        box(cx,card_y+200,x+usable-20,card_y+201,LINE)
        txt(cx,card_y+214,'ALSO OPEN',12,ACCENT)
        gap=8; cell=(cw-gap)//2
        button(cx,card_y+238,cell,52,'Kindle',WASH,size=14)
        button(cx+cell+gap,card_y+238,cw-cell-gap,52,'Libby',WASH,size=14)
        # In the native UI the card expands to fit favorites.
        box(x,card_y+330,width-x,card_y+331,LINE)
        txt(x,card_y+349,'SEND BOOKS',12,ACCENT)
        y=lines(x,card_y+373,'Move EPUB or PDF books from your phone or computer on the same Wi-Fi. Find them in /Books with KOReader.',15,usable)
        button(x,y+12,usable,52,'Send Books over Wi-Fi',PAPER,INK,LINE,15)
        txt(x,y+72,'Books stay on this tablet in /Books.',13,MUTED)
        box(x,y+109,width-x,y+110,LINE)
        button(x,y+114,usable,48,'ReaderOS Settings  ›',PAPER,MUTED,size=15)
    target=(int(width*density),int(height*density))
    im.resize(target,Image.Resampling.LANCZOS).save(OUT/name)

for width,height,density in [(360,780,1),(360,780,2),(600,960,1.5)]:
    label=f'{width}dp-{density:g}x'
    draw_preview(f'home-{label}.png',width,height,density)
    draw_preview(f'settings-{label}.png',width,height,density,True)
print('Created illustrative Home and Settings renders at 360dp/1x, 360dp/2x, and 600dp/1.5x.')

"""Selbst gezeichnete Walzensymbole für Kasse Kaputt; keine Fremdassets."""
from pathlib import Path
import random, math
from PIL import Image,ImageDraw
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'assets/textures/automat';OUT.mkdir(parents=True,exist_ok=True)
W,H=384,512
rng=random.Random(85331)
def tile(symbol):
    im=Image.new('RGB',(W,H),(218,205,166))
    for y in range(H):
        f=math.sin(y*.012)*4+math.sin(y*.051)*1.5
        for x in range(W):
            n=int(f+3*math.sin(x*.021)+rng.gauss(0,2.4))
            im.putpixel((x,y),(max(0,min(255,218+n)),max(0,min(255,205+n)),max(0,min(255,166+n))))
    d=ImageDraw.Draw(im)
    d.rounded_rectangle((12,14,W-13,H-15),radius=27,outline=(98,65,41),width=6)
    d.rounded_rectangle((23,26,W-24,H-27),radius=24,outline=(155,111,55),width=3)
    d.ellipse((35,86,349,426),fill=(234,221,182),outline=(139,92,49),width=4)
    for x in (47,W-47):
        for y in (61,H-61):d.polygon([(x,y-13),(x+8,y),(x,y+13),(x-8,y)],fill=(131,49,41))
    if symbol=='7':
        poly=[(83,126),(298,126),(310,146),(310,198),(222,394),(159,394),(148,369),(230,190),(83,190)]
        d.polygon(poly,fill=(112,39,30));d.line(poly+[poly[0]],fill=(90,55,26),width=13,joint='curve')
        d.polygon([(86,133),(290,133),(290,181),(214,385),(161,385),(247,177),(86,177)],fill=(186,59,44))
        d.line([(96,143),(275,143),(275,163)],fill=(244,202,99),width=9);d.line([(156,369),(207,369),(291,186)],fill=(218,125,61),width=6)
    elif symbol=='X':
        d.ellipse((68,198,321,353),fill=(138,66,34),outline=(88,44,26),width=9)
        d.rounded_rectangle((53,175,331,315),radius=60,fill=(216,158,78),outline=(109,67,31),width=9)
        d.rounded_rectangle((63,185,322,277),radius=47,fill=(246,196,103),outline=(164,97,36),width=4)
        d.rounded_rectangle((74,151,312,253),radius=46,fill=(146,57,38),outline=(90,43,33),width=10)
        d.line([(102,163),(278,163)],fill=(202,112,64),width=9)
        for x in range(124,280,38):d.line([(x,173),(x-15,219)],fill=(76,37,29),width=9)
        d.line([(83+i,198+11*math.sin(i*.065)) for i in range(210)],fill=(236,179,59),width=10)
        for x,y in [(86,275),(136,291),(238,293),(297,271)]:d.ellipse((x,y,x+8,y+5),fill=(255,225,164))
    elif symbol=='€':
        heart=[(192,400),(52,270),(39,221),(52,165),(88,130),(138,126),(192,167),(246,126),(296,130),(332,165),(345,221),(332,270)]
        d.polygon(heart,fill=(123,66,32));d.line(heart+[heart[0]],fill=(90,45,24),width=12,joint='curve')
        d.line([(192,375),(70,261),(56,220),(69,174),(97,145),(135,143),(192,187),(249,143),(287,145),(315,174),(328,220),(314,261),(192,375)],fill=(237,205,154),width=11,joint='curve')
        d.ellipse((132,216,173,252),fill=(214,90,90));d.ellipse((170,216,211,252),fill=(214,90,90));d.polygon([(134,232),(210,232),(172,276)],fill=(214,90,90))
        d.ellipse((220,245,249,274),fill=(247,210,177))
        for x,y in ((92,212),(292,211),(120,294),(257,293),(190,345)):d.ellipse((x-5,y-7,x+5,y+7),fill=(238,219,182))
    elif symbol=='K':
        d.rounded_rectangle((104,117,280,389),radius=18,fill=(43,98,110),outline=(44,60,55),width=10)
        d.rounded_rectangle((115,137,269,363),radius=10,fill=(80,147,153),outline=(49,93,105),width=6)
        d.rounded_rectangle((90,107,294,143),radius=13,fill=(213,222,189),outline=(68,88,77),width=6)
        d.rectangle((95,362,288,388),fill=(48,64,61));d.rounded_rectangle((137,162,248,343),radius=8,outline=(52,91,97),width=7)
        d.rectangle((225,246,241,281),fill=(37,67,63));d.rounded_rectangle((150,188,234,225),radius=8,fill=(226,218,180),outline=(63,84,75),width=3)
        d.ellipse((159,195,174,211),fill=(47,104,121));d.line([(192,195),(223,195),(223,209),(192,209)],fill=(47,104,121),width=5)
        for x in range(136,260,17):d.line([(x,148),(x,157)],fill=(40,79,73),width=4)
    else:
        d.rounded_rectangle((91,279,293,391),radius=38,fill=(46,69,65),outline=(39,42,37),width=8)
        d.polygon([(146,288),(190,344),(237,288)],fill=(230,209,157));d.polygon([(183,326),(200,326),(210,374),(174,374)],fill=(126,47,37))
        for x in (102,252):d.ellipse((x,210,x+31,257),fill=(179,119,72),outline=(88,55,34),width=5)
        d.ellipse((114,151,271,316),fill=(214,161,101),outline=(88,53,33),width=8);d.rectangle((137,171,251,197),fill=(198,143,87))
        d.ellipse((99,122,285,191),fill=(50,66,59),outline=(41,39,34),width=8);d.rounded_rectangle((95,158,289,195),radius=15,fill=(42,42,37),outline=(86,64,41),width=6);d.ellipse((179,135,205,160),fill=(193,148,65),outline=(101,76,38),width=4)
        for x in (151,219):
            d.ellipse((x,214,x+19,234),fill=(232,221,172));d.ellipse((x+7,221,x+15,232),fill=(45,36,28))
        d.line([(145,211),(169,207)],fill=(75,47,32),width=6);d.line([(216,205),(240,213)],fill=(75,47,32),width=6)
        d.ellipse((178,220,207,250),fill=(192,124,76),outline=(120,70,43),width=4);d.ellipse((143,249,191,273),fill=(71,48,35));d.ellipse((189,249,239,273),fill=(71,48,35));d.arc((173,262,213,286),0,180,fill=(104,52,36),width=4)
    for _ in range(350):
        x=rng.randrange(35,W-35); y=rng.randrange(35,H-35)
        if rng.random()<.54:d.line((x,y,x+rng.choice([1,1,2]),y),fill=(171,151,112),width=1)
    return im
atlas=Image.new('RGB',(W,H*5))
for index,symbol in enumerate(reversed(['7','X','€','K','!'])):atlas.paste(tile(symbol),(0,index*H))
atlas.save(OUT/'walzenband.png',optimize=True)
print('Walzenband:',atlas.size)

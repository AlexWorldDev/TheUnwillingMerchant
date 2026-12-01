"""Standalone storyboard preview. Does not import, modify, or build the game."""
from pathlib import Path
import math
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageOps

OUT = Path(__file__).resolve().parent
ROOT = OUT.parent.parent
W, H = 960, 540
FPS = 20
DURATION = 12.5
GOLD = (221, 178, 103)
CREAM = (244, 234, 211)
TEAL = (104, 172, 157)
FONTS = Path('C:/Windows/Fonts')

def font(size, face='segoeui.ttf'):
    return ImageFont.truetype(str(FONTS / face), max(1, round(size)))

def ease(a, b, t):
    p = max(0., min(1., (t-a)/(b-a)))
    return p*p*(3.-2.*p)

def mix(a, b, p):
    return a+(b-a)*p

def text(im, xy, value, size, color=CREAM, face='segoeui.ttf', anchor='mm'):
    ImageDraw.Draw(im).text(xy, value, font=font(size, face), fill=color, anchor=anchor)

def tracked(im, xy, value, size=11, spacing=3, color=GOLD):
    f = font(size)
    widths = [f.getlength(c) for c in value]
    x = xy[0] - (sum(widths)+spacing*(len(value)-1))/2
    d = ImageDraw.Draw(im)
    for c, width in zip(value, widths):
        d.text((x, xy[1]), c, font=f, fill=color, anchor='lm')
        x += width+spacing

def apply_alpha(im, alpha):
    im.putalpha(im.getchannel('A').point(lambda a: round(a*max(0., min(1., alpha)))))
    return im

yy, xx = np.mgrid[0:H, 0:W]
left_glow = np.exp(-((xx-290)**2/(300**2)+(yy-235)**2/(220**2)))
right_glow = np.exp(-((xx-680)**2/(260**2)+(yy-235)**2/(220**2)))
base = np.zeros((H,W,3), dtype=np.float32)
base[:] = [12, 18, 22]
base += left_glow[:,:,None]*np.array([14, 10, 3])
base += right_glow[:,:,None]*np.array([0, 15, 15])
BASE = Image.fromarray(base.clip(0,255).astype('uint8')).convert('RGBA')
SHOP = Image.open(ROOT/'assets/detail/shop.png').convert('RGB')
LOGO = Image.open(ROOT/'assets/branding/awd-reference.png').convert('RGBA')
# Keep the full wordmark: padding rather than cropping the wide reference.
LOGO = ImageOps.pad(LOGO, (168,168), method=Image.Resampling.LANCZOS, color=(34,40,50,255))
mask = Image.new('L', (168,168))
ImageDraw.Draw(mask).rounded_rectangle((1,1,166,166), radius=28, fill=255)
LOGO.putalpha(mask)
random.seed(23)
PARTICLES = [(random.uniform(35,925),random.uniform(40,510),random.uniform(3,13),random.uniform(0,6.28)) for _ in range(32)]

def background(t, reveal):
    im = BASE.copy()
    if reveal > 0:
        zoom = 1.0 + .025*ease(7,12.5,t)
        shop = ImageOps.fit(SHOP,(round(W*zoom),round(H*zoom)),method=Image.Resampling.LANCZOS)
        cx = (shop.width-W)//2
        cy = (shop.height-H)//2
        shop = shop.crop((cx,cy,cx+W,cy+H)).convert('RGBA')
        shade = Image.new('RGBA',(W,H))
        # Strong shade behind the menu, much less over the shop window.
        ar = np.empty((H,W,4),dtype=np.uint8)
        ar[:,:,:3] = [8,12,15]
        ar[:,:,3] = np.clip(235-xx*.20,35,235).astype('uint8')
        shade = Image.fromarray(ar)
        shop = Image.alpha_composite(shop,shade)
        im = Image.blend(im,shop,reveal)
    dust = Image.new('RGBA',(W,H))
    d = ImageDraw.Draw(dust)
    for x,y,speed,phase in PARTICLES:
        py = (y-t*speed)%H
        px = x+5*math.sin(t*.65+phase)
        a = round(36+25*(.5+.5*math.sin(t+phase)))
        d.ellipse((px,py,px+1.4,py+1.4), fill=(*GOLD,a))
    return Image.alpha_composite(im,dust)

def brand(t):
    layer = Image.new('RGBA',(W,H))
    d = ImageDraw.Draw(layer)
    a = ease(.15,1.0,t)*(1-ease(3.75,4.45,t))
    if a <= 0:
        return layer
    tracked(layer,(480,100),'A GAME BY',11,4,(158,163,159))
    left = Image.new('RGBA',(W,H))
    left.alpha_composite(LOGO,(239,150))
    text(left,(323,346),'DEVELOPER',10,(168,157,136))
    # The provided logo already includes the AlexWorldDev wordmark.
    left_alpha = ease(.15,1.05,t)
    layer = Image.alpha_composite(layer,apply_alpha(left,left_alpha))
    right = Image.new('RGBA',(W,H))
    text(right,(643,204),'>_',38,TEAL,'consola.ttf')
    text(right,(643,263),'Codex',45,CREAM,'segoeuisl.ttf')
    tracked(right,(643,346),'DEVELOPMENT ASSISTANCE',9,1.6,(148,168,162))
    layer = Image.alpha_composite(layer,apply_alpha(right,ease(.9,1.7,t)))
    cross = Image.new('RGBA',(W,H))
    text(cross,(480,240),'×',34,GOLD,'segoeuil.ttf')
    layer = Image.alpha_composite(layer,apply_alpha(cross,ease(.65,1.25,t)))
    line = Image.new('RGBA',(W,H))
    dl = ImageDraw.Draw(line)
    extent = 260*ease(1.2,2.1,t)
    dl.line((480-extent,397,480+extent,397),fill=(*GOLD,100),width=1)
    text(line,(480,432),'AlexWorldDev × Codex',14,(167,174,168))
    layer = Image.alpha_composite(layer,apply_alpha(line,ease(1.2,2.1,t)))
    # A brief moving light across the underline, without flashing the screen.
    p = ease(1.65,2.8,t)
    if 0 < p < 1:
        x = 220+520*p
        dl = ImageDraw.Draw(layer)
        dl.line((x-18,397,x+18,397),fill=(*CREAM,220),width=2)
    return apply_alpha(layer,a)

def title_and_menu(t):
    layer = Image.new('RGBA',(W,H))
    a = ease(4.3,5.25,t)
    if a <= 0:
        return layer
    p = ease(7.4,9.2,t)
    x = mix(480,285,p)
    y = mix(219,143,p)
    scale = mix(1.,.77,p)
    title = Image.new('RGBA',(W,H))
    tracked(title,(x,y-82*scale),'AWD PRESENTS',10*scale,3*scale,(177,160,126))
    text(title,(x,y-22*scale),'The Unwilling',36*scale,CREAM,'georgia.ttf')
    text(title,(x,y+39*scale),'Merchant',78*scale,GOLD,'georgiab.ttf')
    dt = ImageDraw.Draw(title)
    line_y = y+103*scale
    length = 122*scale*ease(4.65,5.7,t)
    dt.line((x-length-16,line_y,x-16,line_y),fill=(*GOLD,145))
    dt.line((x+16,line_y,x+length+16,line_y),fill=(*GOLD,145))
    dt.polygon([(x,line_y-4),(x+4,line_y),(x,line_y+4),(x-4,line_y)],fill=GOLD)
    title = apply_alpha(title,a)
    layer = Image.alpha_composite(layer,title)
    if t < 8.8:
        sub = Image.new('RGBA',(W,H))
        tracked(sub,(480,385),'EVERY COIN HAS A PRICE',11,2.5,(177,166,144))
        layer = Image.alpha_composite(layer,apply_alpha(sub,ease(5.4,6.2,t)*(1-ease(7.25,8.1,t))))
    if p > 0:
        menu = Image.new('RGBA',(W,H))
        dm = ImageDraw.Draw(menu)
        for index,(label,yy) in enumerate([('New Game',310),('Settings',363),('Quit',416)]):
            offset = 12*(1-ease(8.5+index*.13,9.3+index*.13,t))
            if index == 0:
                dm.rounded_rectangle((141,yy-22+offset,429,yy+22+offset),radius=3,fill=(205,166,99,22),outline=(205,166,99,95),width=1)
                text(menu,(163,yy+offset),'›',23,GOLD)
            text(menu,(285,yy+offset),label,21,GOLD if index == 0 else (206,203,193))
        tracked(menu,(285,489),'ENGLISH  /  РУССКИЙ',10,1.3,(167,161,145))
        text(menu,(927,514),'AWD × Codex',11,(159,152,137),anchor='rm')
        layer = Image.alpha_composite(layer,apply_alpha(menu,ease(8.65,9.6,t)))
    return layer

def frame(t):
    im = background(t,ease(7.1,9.25,t))
    im = Image.alpha_composite(im,brand(t))
    im = Image.alpha_composite(im,title_and_menu(t))
    return im.convert('RGB')

if __name__ == '__main__':
    # One shared palette avoids GIF color pumping in the crossfades.
    samples = [frame(t).resize((240,135)) for t in [1.5,3,5.5,7.5,9,11]]
    sheet = Image.new('RGB',(240*len(samples),135))
    for i,sample in enumerate(samples):
        sheet.paste(sample,(i*240,0))
    palette = sheet.quantize(colors=192,method=Image.Quantize.MEDIANCUT)
    frames = []
    for i in range(round(DURATION*FPS)):
        frames.append(frame(i/FPS).quantize(palette=palette,dither=Image.Dither.NONE))
        if i%50 == 0:
            print(f'Rendered {i}/{round(DURATION*FPS)}',flush=True)
    target = OUT/'AWD-Codex-The-Unwilling-Merchant-v1.gif'
    frames[0].save(target,save_all=True,append_images=frames[1:],duration=50,loop=0,optimize=True,disposal=1)
    for label,t in [('credits',2.8),('title',6.5),('menu',11.3)]:
        frame(t).save(OUT/f'{label}.png')
    with Image.open(target) as check:
        duration = 0
        for i in range(check.n_frames):
            check.seek(i)
            duration += check.info.get('duration',0)
        print(f'GIF verified: {check.size}, {check.n_frames} frames, {duration} ms, {target.stat().st_size:,} bytes',flush=True)
    print(target,flush=True)

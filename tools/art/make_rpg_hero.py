"""Ten concepts for the hero of game 7, Lanternmoor, and her portrait.

Each concept is built from shared parts (face, hair, arms, legs, clothes) in
SVG, a text format for drawings. The face and front hair come from
rpg/hero_base.svg. All original art.

Run from the repository root:
    python3 tools/art/make_rpg_hero.py [number 1 to 10]
Writes tools/art/rpg/hero.svg (the portrait of that concept; 1 if left out)
and tools/art/rpg/hero_concepts.svg (all ten on one sheet). Then run
make_rpg_characters.js to turn the portrait into the game's PNG.
"""
import math
import os
import re
import sys

HERE=os.path.dirname(os.path.abspath(__file__))+'/rpg/'
PICK=int(sys.argv[1]) if len(sys.argv)>1 else 1
INK='#2a1e24'
src=open(HERE+'hero_base.svg').read()
defs=src[src.index('<defs>')+6:src.index('</defs>')]
BL='#9cc6de';BM='#6ea3c4';BD='#4a7694';NAVY='#38536e';OFF='#f3ecdf';OFFD='#cbbfa9';LE='#8f5e3c';LD='#5b3824';H='url(#hair)'
def g(a,b,ang=1): 
    global gid,extra
    gid+=1; i='g%d'%gid
    extra+='<linearGradient id="%s" gradientUnits="userSpaceOnUse" x1="200" y1="300" x2="450" y2="760"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>'%(i,a,b)
    return 'url(#%s)'%i
gid=0;extra=''
def P(d,f='none',w=3,s=INK,o=''): return '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" %s/>'%(d,f,s,w,o)
def L(d,w=2.6,s=INK,o=''): return P(d,'none',w,s,o)
def mir(d): # mirror a path about x=320 (absolute commands only)
    out='';n=0;c=''
    for t in re.findall(r'[A-Za-z]|-?[\d.]+',d):
        if t.isalpha(): out+=t;n=0;c=t
        else: out+=(' %g'%(640-float(t)) if c=='H' or (c!='V' and n%2==0) else ' '+t);n+=1
    return out
def both(d,f,w=3): return P(d,f,w)+P(mir(d),f,w)
def quad(p,q,a,b):
    dx,dy=q[0]-p[0],q[1]-p[1];l=math.hypot(dx,dy) or 1;nx,ny=-dy/l,dx/l
    return 'M%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fZ'%(p[0]+nx*a,p[1]+ny*a,q[0]+nx*b,q[1]+ny*b,q[0]-nx*b,q[1]-ny*b,p[0]-nx*a,p[1]-ny*a)
def lerp(p,q,t): return (p[0]+(q[0]-p[0])*t,p[1]+(q[1]-p[1])*t)
def tube(parts,f,line=5):
    """parts: list of (p,q,ra,rb): drawn as one outlined shape"""
    s=''
    for ink in (1,0):
        at='fill="%s" stroke="%s" stroke-width="%s"'%((INK,INK,line) if ink else (f,'none',0))
        for p,q,a,b in parts:
            s+='<path d="%s" %s/><circle cx="%.1f" cy="%.1f" r="%.1f" %s/><circle cx="%.1f" cy="%.1f" r="%.1f" %s/>'%(quad(p,q,a,b),at,*p,a,at,*q,b,at)
    return s
def hand(w,ang,glove):
    x,y=w
    c=glove or '#eebb99'
    s='<g transform="translate(%.1f %.1f) rotate(%.1f)">'%(x,y,ang)
    s+=P('M-13 -6C-18 8 -18 24 -8 32C2 37 14 34 17 24C20 12 18 2 13 -6Z',c)
    s+=P('M13 0C21 4 24 14 19 23C13 22 10 14 10 8Z',c,2.4)+L('M-13 14C-4 11 6 12 12 16M-11 23C-3 20 5 21 11 25',1.8,'#a8644c' if not glove else LD)
    return s+'</g>'
def arm(sh,el,wr,sleeve,fore=None,glove=None,puff=False,wide=False,bare=False):
    ang=math.degrees(math.atan2(wr[1]-el[1],wr[0]-el[0]))-90
    s=hand(wr,ang,glove)
    if wide:
        n=lerp(el,wr,.7)
        s+=tube([(sh,el,25,24),(el,n,24,34)],sleeve)
        s+='<path d="%s" fill="%s" stroke="%s" stroke-width="3"/>'%(quad(lerp(el,wr,.6),n,35,37),OFF,INK)
    elif puff:
        s+=tube([(lerp(sh,el,.1),lerp(sh,el,.85),29,31),(el,lerp(el,wr,.7),29,25)],sleeve)
        s+='<path d="%s" fill="%s" stroke="%s" stroke-width="3"/>'%(quad(lerp(el,wr,.78),lerp(el,wr,.95),17,18),fore or OFF,INK)
    else:
        s+=tube([(sh,el,25,20),(el,wr,20,15)],sleeve)
        if fore:
            a,b=lerp(el,wr,.22),lerp(el,wr,.97)
            s+='<path d="%s" fill="%s" stroke="%s" stroke-width="3" stroke-linejoin="round"/>'%(quad(a,b,22,18),fore,INK)
            for t in(.4,.62,.82):
                q=lerp(el,wr,t);u=lerp(el,wr,t+.03);s+='<path d="%s" fill="%s" stroke="none"/>'%(quad(q,u,20,19.5),LD)
    return s
FACE_T='''<path d="M286 214C288 244 284 264 268 282L320 318L374 282C358 264 354 244 356 214Z" fill="#dfa583"/><path d="M286 222C300 250 330 262 356 236L356 262L366 276C346 292 300 290 280 268Z" fill="#a8684f" opacity=".55" stroke="none"/>'''
def face(smile,look=0,scar=False,freck=True):
    a=src.index('<!-- ears, face -->');b=src.index('<!-- nose, mouth')
    s=src[a:b]
    if look: s=re.sub(r'<circle cx="([\d.]+)"',lambda m:'<circle cx="%g"'%(float(m[1])+look),s)
    s+='<path d="M323 152C326 170 332 182 329 190C324 195 316 195 311 191" fill="none" stroke="#a8644c" stroke-width="2.4"/><path d="M317 152C316 168 317 178 318 185" stroke="#fff3e2" stroke-width="4" opacity=".6"/>'
    if smile=='open':
        s+='<path d="M297 210C306 209 314 207 320 209C326 207 334 209 344 210C339 227 330 233 320 233C310 233 301 227 297 210Z" fill="#c4675c" stroke="none"/><path d="M301 212.5C313 215 328 215 340 212.5C336 221 329 225 320 225C311 225 305 221 301 212.5Z" fill="#fffaf2" stroke="none"/>'
        s+='<path d="M293 208.500C304 213 336 213 348 208.500" fill="none" stroke="#7a2f30" stroke-width="2.2"/>'
    elif smile=='soft':
        s+='<path d="M299 214C308 208 315 209 320 211C326 209 333 208 342 214C335 226 306 226 299 214Z" fill="#c4675c" stroke="none"/><path d="M293 210C304 218 336 218 348 210" fill="none" stroke="#7a2f30" stroke-width="2.4"/>'
    else: # smirk
        s+='<path d="M300 215C309 210 315 211 320 212C327 209 336 208 344 210C338 224 308 226 300 215Z" fill="#c4675c" stroke="none"/><path d="M296 215C310 218 334 217 351 206" fill="none" stroke="#7a2f30" stroke-width="2.4"/>'
    s+='<path d="M311 240C317 242 325 242 331 240" fill="none" stroke="#bd7a5e" stroke-width="1.8"/>'
    if freck: s+='<g fill="#b8694a" stroke="none" opacity=".6"><circle cx="296" cy="184" r="1.5"/><circle cx="304" cy="188" r="1.3"/><circle cx="287" cy="182" r="1.2"/><circle cx="344" cy="184" r="1.5"/><circle cx="337" cy="188" r="1.3"/><circle cx="354" cy="182" r="1.2"/></g>'
    if scar: s+='<path d="M349 118L357 145" stroke="#f9e0cc" stroke-width="3"/><path d="M351 118L359 144" stroke="#a8644c" stroke-width="1.2"/>'
    return s
CAP=P('M318 40C252 38 230 92 234 150C236 190 250 226 276 246L368 244C396 222 408 186 408 148C410 90 384 42 318 40Z','#b57f4e')
HL='#ffe6bd';HS='#a4623c'
def front(kind):
    if kind=='part':
        i=src.index('<!-- hair in front');j=src.index('<!-- loose locks');return src[i:j]
    if kind=='side':
        return P('M360 58C300 40 238 66 236 134C236 156 242 174 250 188C250 164 254 146 262 132C300 128 344 108 366 78Z',H)+P('M356 56C392 66 406 100 404 138C404 160 398 178 390 192C392 160 384 120 362 84Z',H)+L('M350 62C306 62 262 84 246 140M356 68C322 88 288 104 256 116M364 70C384 92 392 118 396 150',2.2,HS)+L('M330 60C292 66 264 82 252 108',3.5,HL,'opacity=".8"')
    if kind=='fringe':
        return P('M320 42C260 40 232 86 236 140C236 160 242 176 250 190C250 168 252 150 258 136C268 128 282 126 296 128C312 124 334 124 348 128C362 126 374 130 382 138C388 152 390 170 390 192C398 176 404 158 404 138C408 86 380 42 320 42Z',H)+L('M286 126C282 106 290 80 302 62M322 124C318 100 320 78 324 60M356 126C362 104 356 80 346 62M256 134C254 110 262 90 274 76M386 136C388 112 380 92 370 78',2.2,HS)+L('M262 92C276 72 294 62 312 60',3.500,HL,'opacity=".8"')
    if kind=='back': # swept straight back
        return P('M320 42C258 40 230 88 236 146C238 160 242 172 248 180C250 150 262 122 280 104C304 92 338 92 360 104C378 122 390 150 392 180C398 172 402 160 404 146C410 88 382 42 320 42Z',H)+L('M246 160C248 124 262 96 288 70M268 118C276 96 292 78 308 66M394 160C392 124 378 96 352 70M372 118C364 96 348 78 332 66M320 94V62',2.2,HS)+L('M262 98C276 76 292 66 310 62',3.5,HL,'opacity=".8"')+L('M252 172C246 190 248 206 254 222M388 172C396 192 392 208 388 224',6,'#e2ad70')
def plait(x,y,n,step=30,w=17,lean=0,f=H):
    s=''
    for i in range(n):
        k=w*(1-.35*i/n);cx=x+lean*i+(k*.35 if i%2 else -k*.35);cy=y+i*step
        s+=P('M%.0f %.0fC%.0f %.0f %.0f %.0f %.0f %.0fC%.0f %.0f %.0f %.0f %.0f %.0fZ'%(cx-k*.3,cy-step*.55,cx+k*1.35,cy-step*.2,cx+k*1.1,cy+step*.6,cx,cy+step*.75,cx-k*1.2,cy+step*.4,cx-k*1.2,cy-step*.2,cx-k*.3,cy-step*.55),f,2.6)
    ex,ey=x+lean*n,y+n*step
    return s+P('M%.0f %.0fC%.0f %.0f %.0f %.0f %.0f %.0fC%.0f %.0f %.0f %.0f %.0f %.0fZ'%(ex-8,ey-12,ex-18,ey+10,ex-10,ey+28,ex,ey+42,ex+12,ey+26,ex+16,ey+8,ex+8,ey-12),f,2.6)+'<rect x="%.0f" y="%.0f" width="24" height="11" rx="4" fill="%s" stroke-width="2.4"/>'%(ex-12,ey-16,BM)
LOCK='M256 180C240 216 226 246 214 284C202 326 204 366 192 408C208 402 218 392 224 380C224 404 218 426 208 446C234 434 246 410 250 382C254 340 252 300 264 262C274 240 274 212 262 190Z'
def locks(): return both(LOCK,H)+L('M264 226C246 270 236 310 236 350C236 374 230 398 222 418M256 206C240 250 222 290 218 340',2.2,HS)+L(mir('M264 226C246 270 236 310 236 350C236 374 230 398 222 418')+mir('M256 206C240 250 222 290 218 340'),2.2,HS)+L('M250 220C236 254 222 284 212 320',4,HL,'opacity=".7"')
BACKLONG=P('M250 180C196 260 168 320 154 400C142 460 150 500 128 552C152 548 166 536 172 522C170 550 162 574 148 594C186 578 206 548 212 510L428 510C434 548 454 578 492 594C478 574 470 550 468 522C474 536 488 548 512 552C490 500 498 460 486 400C472 320 444 260 390 180Z','#c58f5c')+L('M196 330C176 400 184 450 176 520M444 330C464 400 456 450 464 520',3,'#8f5432')
WAVY=P('M250 170C200 220 176 270 178 320C150 360 170 400 144 440C128 480 156 510 134 556C160 552 178 540 184 520C190 550 180 576 168 600C200 590 218 560 222 520L418 520C422 560 440 590 472 600C460 576 450 550 456 520C462 540 480 552 506 556C484 510 512 480 496 440C470 400 490 360 462 320C464 270 440 220 390 170Z','#c58f5c')+L('M206 300C190 350 206 400 180 440C172 470 190 500 184 520M434 300C450 350 434 400 460 440C468 470 450 500 456 520',3,'#8f5432')
def legs(tr,boot,cuff=True,top=905):
    d='M320 640L318 700C316 780 312 850 308 %d L252 %d C246 860 238 800 230 750C222 700 222 640 234 590L330 590Z'%(1060,1060)
    s=both(d,tr)+L('M250 700C254 770 262 850 268 940M390 700C386 770 378 850 372 940',2.4,'#00000055')+L('M308 712C296 724 284 730 270 732M332 712C344 724 356 730 370 732',2.4,'#00000055')
    b='M240 %d C244 960 250 1010 250 1060C246 1090 226 1108 224 1130L310 1130C314 1080 312 980 314 %d Z'%(top,top)
    s+=both(b,boot)+both('M222 1128H311V1138H222Z',INK,2)
    if cuff: s+=both('M236 %d H317V%d H238Z'%(top-8,top+20),'url(#leather)' if boot!='url(#leather)' else LD)
    s+=L('M252 1062C272 1070 292 1070 310 1062M388 1062C368 1070 348 1070 330 1062',2.4,LD)
    return s
TORSO='M228 304C246 288 264 280 286 276H354C376 280 394 288 412 304C414 350 408 400 392 436C380 470 380 500 392 530C404 560 412 584 414 610H226C228 584 236 560 248 530C260 500 260 470 248 436C232 400 226 350 228 304Z'
def torso(f): return P(TORSO,f)
def tunic(f,hem=OFF,y=660): return P('M250 526C234 570 220 610 216 %d C250 %d 286 %d 308 %d L320 %d L332 %d C354 %d 390 %d 424 %d C420 610 406 570 390 526Z'%(y,y+18,y+22,y+20,y-20,y+20,y+22,y+18,y),f)+P('M218 %d C250 %d 286 %d 312 %d L308 %d C286 %d 250 %d 216 %d Z'%(y-14,y+4,y+8,y+6,y+20,y+22,y+18,y),hem,2)+P(mir('M218 %d C250 %d 286 %d 312 %d L308 %d C286 %d 250 %d 216 %d Z'%(y-14,y+4,y+8,y+6,y+20,y+22,y+18,y)),hem,2)+L('M270 566C256 600 250 630 248 650M370 566C384 600 390 630 392 650M296 570C288 610 284 640 284 660M344 570C352 610 356 640 356 660',2.4,'#00000044')
VEST='M252 296C264 290 272 288 282 290L306 326H334L358 290C368 288 376 290 388 296C388 330 394 360 396 388C396 416 382 442 378 470C376 490 382 508 388 524C366 536 344 540 320 540C296 540 274 536 252 524C258 508 264 490 262 470C258 442 244 416 244 388C246 360 252 330 252 296Z'
SEAM='M246 398C256 422 284 432 316 424M394 398C384 422 356 432 324 424'
def vest(f,lace=True):
    s=P(VEST,f)+L(SEAM,2.4,'#00000066')
    if lace: s+=P('M311 326L315 540H325L329 326Z',BL,2)+L(''.join('M304 %dL336 %dM336 %dL304 %d'%(y,y+18,y,y+18) for y in range(346,500,32)),4,'#efe3c8')
    return s
def belt(buckle=True,f='url(#leather)',y=0): return '<g transform="translate(0 %d)">'%y+P('M249 516C272 530 296 535 320 535C344 535 368 530 391 516L400 542C376 558 348 564 320 564C292 564 264 558 240 542Z',f)+('<rect x="302" y="530" width="36" height="34" rx="5" fill="url(#brass)"/><rect x="311" y="539" width="18" height="16" rx="2" fill="#4b2f1e"/>' if buckle else '')+'</g>'
def collar(f,kind='stand'):
    if kind=='stand': return P('M266 266C280 282 300 290 320 290C340 290 360 282 374 266L390 294C372 312 348 322 320 322C292 322 268 312 250 294Z',f)+L('M320 290V322',2.2,'#00000066')
    if kind=='shirt': return P('M270 262L320 312L296 338L252 296Z',f)+P('M370 262L320 312L344 338L388 296Z',f)
def cloak(f,l=900,w=0): return P('M226 268C156 300 %d 420 %d 600C%d %d %d %d %d %d L%d %d C%d %d %d %d %d 600C%d 420 484 300 414 268Z'%(130-w,112-w,102-w,l-160,92-w,l-60,86-w,l,554+w,l,548+w,l-60,538+w,l-160,528+w,510+w),f)+L('M160 420C142 560 134 700 %d %dM480 420C498 560 506 700 %d %d'%(128-w,l-4,512+w,l-4),4,'#00000044')
def scarfcollar(f): return P('M262 256C236 262 212 276 198 302C224 318 262 334 320 336C378 334 416 318 442 302C428 276 404 262 378 256C366 282 344 292 320 292C296 292 274 282 262 256Z',f)+L('M236 292C262 310 292 316 320 316C348 316 378 310 404 292',2.4,'#00000055')
def pouch(x,y,c='#8f5e3c'): return P('M%d %dh34v34c0 9-34 9-34 0Z'%(x,y),'#7a4e33')+P('M%d %dh38v15l-19 10-19-10Z'%(x-2,y-3),c)+'<circle cx="%d" cy="%d" r="3.5" fill="url(#brass)" stroke-width="1.5"/>'%(x+17,y+17)
def lantern(x,y): return '<g transform="translate(%d %d)">'%(x-158,y-690)+'<circle cx="158" cy="776" r="120" fill="url(#glow)" stroke="none"/><path d="M136 716C136 686 180 686 180 716" fill="none" stroke="#7c5220" stroke-width="7"/><path d="M122 736L158 706L194 736Z" fill="url(#brass)"/><rect x="118" y="734" width="80" height="11" rx="3" fill="url(#brass)"/><path d="M126 745H190L186 826H130Z" fill="#ffe6a0"/><path d="M158 756C176 780 178 800 158 818C138 800 140 780 158 756Z" fill="url(#flame)" stroke="#d9761f" stroke-width="2"/><path d="M126 745L130 826M190 745L186 826" fill="none" stroke="#7c5220" stroke-width="5"/><rect x="116" y="824" width="84" height="16" rx="4" fill="url(#brass)"/></g>'
def sheath(x,y,rot,l=260): return '<g transform="translate(%d %d) rotate(%d)">'%(x,y,rot)+P('M-13 0L-8 %dL0 %dL8 %dL13 0Z'%(l,l+16,l),'#4a2f24')+P('M-15 0H15V16H-15Z','url(#brass)')+P('M-36 -14H36V0H-36Z','url(#brass)')+P('M-7 -62H7V-14H-7Z','#5a3a2c')+'<circle cx="0" cy="-70" r="12" fill="url(#brass)"/></g>'
def blade(x,y,rot,l=330,w=12,guard=38): return '<g transform="translate(%d %d) rotate(%d)">'%(x,y,rot)+P('M-%d 0L-%d %dL0 %dL%d %dL%d 0Z'%(w,w*.8,l,l+26,w*.8,l,w),'url(#steel)')+L('M0 6V%d'%(l-20),2.4,'#6b7886')+P('M-%d -14H%dV0H-%dZ'%(guard,guard,guard),'url(#brass)')+P('M-7 -60H7V-14H-7Z','#5a3a2c')+'<circle cx="0" cy="-68" r="11" fill="url(#brass)"/></g>'
SA,SB=(244,322),(396,322)
C=[]
def add(name,note,s): C.append((name,note,s))
blue=g('#a9d3ea','#5b8fb2');off=g('#fbf6ea','#c9bda8');slate=g('#6f93b0','#38566f');navy=g('#54789a','#2c455e');lea='url(#vest)';boot='url(#leather)';darkb=g('#6b4a3a','#38241c')
# 1 Lantern warden
add('Lantern warden','lantern, sword, laced vest',cloak(slate)+BACKLONG+legs(off,boot)+sheath(446,632,-17)+torso(blue)+tunic(blue)+vest(lea)+belt()+pouch(250,570)+arm(SB,(486,452),(434,566),blue,lea,'#6b4530')+lantern(166,664)+arm(SA,(176,470),(166,618),blue,lea,'#6b4530')+FACE_T+scarfcollar(slate)+collar(BL)+CAP+face('open',0,True)+front('part')+locks())
# 2 Ranger
bow=L('M96 250C190 380 190 760 96 900',13,INK)+L('M96 250C190 380 190 760 96 900',8,'#9a6a40')+L('M96 250L96 900',2,'#e8dfc8')+P('M152 540h24v74h-24Z','#5a3a2c')
quiv='<g transform="rotate(24 430 250)">'+P('M412 190h44v230h-44Z',lea)+''.join(P('M%d 190V150l-7-10V118l7 8 7-8V140l-7 10'%x,OFF,2.4) for x in(420,434,448))+'</g>'
add('Moor ranger','longbow, hood, side plait',cloak(off,760,-14)+quiv+legs(g('#b8ab95','#7d705d'),boot)+torso(blue)+tunic(blue,'#6b4530',640)+vest(lea,False)+P('M262 300L392 500L380 522L246 318Z','#6b4530')+belt()+pouch(350,566)+bow+arm(SB,(484,440),(420,560),blue,lea,'#6b4530')+arm(SA,(196,440),(164,566),blue,lea,'#6b4530')+FACE_T+scarfcollar(off)+CAP+face('soft')+front('side')+plait(392,250,8,31,18,2.5))
# 3 Duellist
pony=P('M330 60C420 20 480 90 470 190C466 260 500 320 486 400C478 440 460 470 440 486C446 440 436 400 424 360C404 300 416 220 400 150C390 110 360 90 330 84Z','#c58f5c')+L('M400 80C444 130 430 220 444 290C456 350 466 390 456 440',3,'#8f5432')
add('Duellist','rapier, waistcoat, high ponytail',pony+legs(off,darkb,True,850)+torso(off)+P('M252 300L300 330L316 540C292 542 270 538 250 528C262 500 262 470 248 436C238 400 246 350 252 300Z',blue)+P(mir('M252 300L300 330L316 540C292 542 270 538 250 528C262 500 262 470 248 436C238 400 246 350 252 300Z'),blue)+''.join('<circle cx="%d" cy="%d" r="4.5" fill="url(#brass)" stroke-width="1.6"/>'%(x,y) for y in range(366,520,34) for x in(300,340))+P('M250 520C240 560 232 590 230 620L300 600L318 540ZM390 520C400 560 408 590 410 620L340 600L322 540Z',blue)+belt(True,lea)+blade(150,640,8,400,6,30)+'<path d="M126 628C120 600 140 580 168 590" fill="none" stroke="url(#brass)" stroke-width="6"/>'+arm(SB,(490,440),(422,548),off,OFF,'#6b4530',True)+arm(SA,(178,452),(156,584),off,OFF,'#6b4530',True)+FACE_T+collar(OFF,'shirt')+P('M306 306C300 330 296 350 304 372L320 350L336 372C344 350 340 330 334 306Z',BM)+CAP+face('smirk')+front('back')+'<path d="M326 40l26-6 8 22-26 6Z" fill="%s" stroke="%s" stroke-width="3"/>'%(BM,INK))
# 4 Moon mage
robe=P('M250 524C226 620 196 800 176 1040C214 1062 262 1068 300 1062L316 640H324L340 1062C378 1068 426 1062 464 1040C444 800 414 620 390 524Z',blue)+P('M300 1062L316 640L304 560L284 1064ZM340 1062L324 640L336 560L356 1064Z',OFF,2)+P('M176 1040C214 1062 262 1068 300 1062L301 1042C262 1048 216 1042 179 1020ZM464 1040C426 1062 378 1068 340 1062L339 1042C378 1048 424 1042 461 1020Z',OFF,2)+L('M250 620C236 740 226 880 220 1030M390 620C404 740 414 880 420 1030',2.6,'#00000044')
def star(x,y,r,f='#f6dc92'): return P('M'+'L'.join('%.1f %.1f'%(x+(r if i%2==0 else r*.4)*math.sin(i*math.pi/4),y-(r if i%2==0 else r*.4)*math.cos(i*math.pi/4)) for i in range(8))+'Z',f,1.6)
staff=L('M508 210V1090',13)+L('M508 210V1090',8,'#8f6a48')+P('M508 96C556 104 572 160 540 196C530 208 520 212 508 214C526 188 528 150 508 134C492 146 484 160 486 180C470 150 476 106 508 96Z','url(#brass)')+'<circle cx="508" cy="168" r="70" fill="url(#glow)" stroke="none"/><circle cx="508" cy="172" r="14" fill="#d9f2ff"/>'
add('Moon mage','staff, star coat, silver circlet',WAVY+legs(off,boot)+torso(blue)+robe+P('M284 290L320 330L356 290L346 520H294Z',OFF)+L('M320 334V520',2,'#a4977f')+star(248,760,16)+star(394,700,13)+star(232,900,12)+star(418,880,17)+star(384,980,11)+belt(False,slate)+star(320,548,20)+staff+arm(SB,(476,430),(506,540),blue,None,None,False,True)+arm(SA,(170,424),(136,330),blue,None,None,False,False)+'<circle cx="128" cy="240" r="90" fill="url(#glow)" stroke="none"/><circle cx="128" cy="244" r="24" fill="#e9f8ff" stroke="#7fb2d0"/>'+star(74,196,9,'#fff')+star(180,190,8,'#fff')+FACE_T+collar(OFF)+CAP+face('soft')+front('part')+L('M250 124C284 104 356 104 390 124',5,'#c3ccd4')+P('M320 100l9 13-9 14-9-14Z','#8fd0f0',2)+locks())
# 5 Rogue
dag=lambda x,y,r:blade(x,y,r,110,10,22)
add('Shadow scout','twin daggers, hooded jacket',P('M350 200C420 260 440 340 430 430C426 470 440 500 420 530C396 490 392 440 384 400Z','#c58f5c')+P('M232 280C200 300 196 340 214 372C250 352 390 352 426 372C444 340 440 300 408 280C380 330 260 330 232 280Z',navy)+legs(g('#d8cdb9','#94876f'),darkb,True,860)+torso(navy)+P('M250 526C240 556 232 580 230 606C260 618 296 620 314 616L320 540L326 616C344 620 380 618 410 606C408 580 400 556 390 526Z',navy)+L('M320 330V616',3,BL)+L(SEAM,2.4,'#00000066')+P('M256 298L402 514L388 534L240 318Z',LD)+P(mir('M256 298L402 514L388 534L240 318Z'),LD)+'<circle cx="320" cy="412" r="15" fill="url(#brass)"/>'+belt()+pouch(246,564)+pouch(360,564)+both('M238 720C262 730 292 730 316 722V742C292 750 262 750 236 740Z',LD)+arm(SB,(486,446),(424,556),navy,lea,'#3d2a22')+dag(140,610,196)+arm(SA,(170,460),(146,590),navy,lea,'#3d2a22')+FACE_T+P('M252 262C240 286 246 312 270 326C300 340 340 340 370 326C394 312 400 286 388 262C372 288 346 296 320 296C294 296 268 288 252 262Z',BL)+P('M284 326L262 402L290 392L306 408L318 334Z',BL)+CAP+face('smirk',2)+front('side')+P('M256 186C246 210 246 236 254 260C262 240 266 220 264 200Z',H))
# 6 Healer
dress=P('M250 524C222 620 206 720 196 850C234 872 280 878 320 878C360 878 406 872 444 850C434 720 418 620 390 524Z',off)+L('M262 600C246 690 240 770 236 860M378 600C394 690 400 770 404 860M320 640V876',2.6,'#00000033')
add('Hedge healer','herbs, satchel, crown plait',BACKLONG+legs(blue,boot)+dress+torso(off)+P('M264 330H376L370 520L396 800C350 816 290 816 244 800L270 520Z',blue)+P('M244 800C290 816 350 816 396 800L394 780C350 796 290 796 246 780Z',OFF,2)+P('M309 380h22v24h24v22h-24v24h-22v-24h-24v-22h24Z',OFF,2.4)+belt(False)+P('M382 300L236 590L252 600L398 312Z',LD)+P('M186 580h88v70c0 14-88 14-88 0Z','#8f5e3c')+P('M182 576h96v30l-48 20-48-20Z','#a8734c')+arm(SA,(178,448),(222,560),off,None,None,True)+''.join(L('M446 420Q%d 380 %d 338'%(440+i*8,424+i*14),4,'#5d7a3a')+'<circle cx="%d" cy="%d" r="9" fill="%s" stroke-width="2"/>'%(424+i*14,334-(i%2)*10,c) for i,c in enumerate(('#fff6e0','#b9a0e0','#fff6e0','#8fc7e8','#fff6e0')))+arm(SB,(488,456),(446,410),off,None,None,True)+FACE_T+P('M262 262C230 268 206 284 196 316C240 336 280 352 320 356C360 352 400 336 444 316C434 284 410 268 378 262C366 284 344 294 320 294C296 294 274 284 262 262Z',blue)+P('M196 316C240 336 280 352 320 356C360 352 400 336 444 316L440 304C400 324 360 338 320 342C280 338 240 324 200 304Z',OFF,2)+CAP+face('open')+front('part')+''.join(P('M%d %dc14-10 30-4 32 10c-10 12-28 10-32-10Z'%(236+i*22,96-int(44*math.sin((i+.7)/8*math.pi))),'#e9b87c',2.4) for i in range(7))+locks())
# 7 Spear scout
spear=L('M132 130V1120',13)+L('M132 130V1120',8,'#9a6a40')+P('M132 20L154 88L140 130H124L110 88Z','url(#steel)')+P('M118 130h28v18h-28Z','url(#brass)')+P('M144 150C176 160 180 186 164 210C160 190 150 180 140 178Z',BL)
shield='<circle cx="430" cy="420" r="120" fill="#6b4530"/><circle cx="430" cy="420" r="104" fill="%s"/>'%BM
add('Hill spearwoman','spear, shield, twin plaits',shield+legs(g('#c8b99c','#8a7a60'),boot)+torso(blue)+tunic(blue,OFF,690)+vest(off,False)+L('M320 330V538',3,'#8a7d6a')+''.join(P('M306 %dh28v8h-28Z'%y,LD,2) for y in(360,400,440,480))+belt()+pouch(356,566)+spear+arm(SB,(490,444),(424,556),blue,lea,None)+arm(SA,(186,430),(134,520),blue,lea,None)+FACE_T+P('M256 262C224 262 196 284 198 312C210 322 220 314 228 326C240 320 250 332 262 326C272 338 286 328 296 338C306 330 312 340 320 336C328 340 334 330 344 338C354 328 368 338 378 326C390 332 400 320 412 326C420 314 430 322 442 312C444 284 416 262 384 262C368 288 346 296 320 296C294 296 272 288 256 262Z',off)+CAP+face('open',0,False)+front('fringe')+plait(246,226,8,30,16,-1)+plait(394,226,8,30,16,1))
# 8 Alchemist
bun='<circle cx="330" cy="36" r="42" fill="url(#hair)"/>'+L('M302 34C316 10 346 10 358 34M308 50C326 30 346 34 354 52',2.6,HS)
coat=P('M250 300C216 420 190 640 172 930C200 944 232 946 256 940L276 540ZM390 300C424 420 450 640 468 930C440 944 408 946 384 940L364 540Z',off)
flask='<g transform="translate(132 300)"><circle cx="0" cy="-34" r="74" fill="#8fe0ff" opacity=".25" stroke="none"/>'+P('M-10 -92H10V-62C34 -50 40 -16 22 0H-22C-40 -16 -34 -50 -10 -62Z','#e6f6fb')+P('M-30 -36C-14 -28 14 -44 30 -36C34 -20 30 -8 21 -1H-21C-30 -8 -34 -20 -30 -36Z','#5cc0ea',2)+P('M-12 -104H12V-90H-12Z','#a8734c')+'<circle cx="-8" cy="-20" r="4" fill="#fff" stroke="none"/><circle cx="8" cy="-14" r="3" fill="#fff" stroke="none"/></g>'
bottles=''.join(P('M%d 556h16v10l5 8v26h-26v-26l5-8Z'%x,c,2.4)+P('M%d 550h12v8h-12Z'%(x+2),'#a8734c',2) for x,c in((252,'#e88a6a'),(284,'#8fd07a'),(342,'#f0cf6a'),(374,'#8fc7f0')))
add('Field alchemist','potions, goggles, long coat',bun+P('M250 180C224 240 220 300 226 350C240 340 250 320 254 300ZM390 180C416 240 420 300 414 350C400 340 390 320 386 300Z','#c58f5c')+legs(g('#9c8f7c','#665a4a'),darkb)+torso(off)+P('M250 526C240 570 232 600 230 630L410 630C408 600 400 570 390 526Z',blue)+vest(blue,False)+''.join('<circle cx="320" cy="%d" r="5" fill="url(#brass)" stroke-width="1.6"/>'%y for y in range(360,520,32))+coat+belt()+bottles+arm(SB,(490,450),(426,560),off,None,'#6b4530')+arm(SA,(168,440),(132,340),off,None,'#6b4530')+flask+FACE_T+collar(OFF,'shirt')+P('M300 318L320 330L340 318L336 344L320 336L304 344Z',BM)+CAP+face('open')+front('side')+P('M238 104C280 84 360 84 402 104V120C360 100 280 100 238 120Z',LD)+''.join('<circle cx="%d" cy="92" r="27" fill="url(#brass)"/><circle cx="%d" cy="92" r="18" fill="#a9dcf2"/><path d="M%d 86l10-8" stroke="#fff" stroke-width="4"/>'%(x,x,x-8) for x in(288,352))+P('M250 176C242 206 244 240 252 268C260 244 264 214 262 190Z',H)+P('M390 176C398 206 396 240 388 268C380 244 376 214 378 190Z',H))
# 9 Bard
lute='<g transform="rotate(-24 300 520)">'+P('M400 498H560V524H400Z','#6b4530')+P('M556 490L604 474L608 520L556 532Z','#8f5e3c')+P('M190 510C190 440 262 420 320 452C360 474 396 494 412 511C396 528 360 548 320 570C262 602 190 580 190 510Z','#c98f55')+'<circle cx="300" cy="511" r="27" fill="#3a2418"/><path d="M216 490V532" stroke="#4b2f1e" stroke-width="9"/>'+L('M216 500L590 500M216 508L590 506M216 516L590 512M216 524L590 518',1.6,'#fff6e0')+'</g>'
hat=P('M196 92C230 60 270 52 300 58C350 40 420 44 456 84C420 96 390 100 360 100C300 112 240 112 196 92Z',blue)+P('M246 82C250 20 330 -6 384 36C402 52 408 70 404 88C360 100 290 104 246 82Z',blue)+P('M246 82C290 104 360 100 404 88L404 74C360 88 290 90 247 68Z',LD,2.4)+P('M380 70C430 20 480 0 520 -4C516 30 470 70 392 84Z',OFF)+L('M392 78C430 50 470 24 508 4',2.2,'#a4977f')
add('Road bard','lute, feathered hat, doublet',BACKLONG+cloak(navy,640,-30)+legs(off,boot,True,880)+torso(blue)+P('M250 526C238 570 230 600 228 636C260 652 380 652 412 636C410 600 402 570 390 526Z',blue)+L('M320 330V640',3,'#3f6a88')+''.join(L('M296 %dH344'%y,4,OFF) for y in(350,378,406))+belt()+arm(SA,(176,440),(256,520),blue,OFF,None,True)+lute+arm(SB,(490,424),(454,430),blue,OFF,None,True)+FACE_T+collar(OFF,'shirt')+CAP+face('open')+front('part')+locks()+hat)
# 10 Wayfaring swordswoman
sh10='<g><circle cx="150" cy="560" r="104" fill="#6b4530"/><circle cx="150" cy="560" r="90" fill="%s"/>'%BL+P('M150 470V650M60 560H240','none',12,OFF)+'<circle cx="150" cy="560" r="24" fill="url(#steel)"/></g>'
quilt=''.join(L('M%d %dL%d %d'%(a,b,c,d),1.8,'#3f6a88') for a,b,c,d in [(250,330+i*38,392,400+i*38) for i in range(3)]+[(392,330+i*38,250,400+i*38) for i in range(3)])
add('Wandering blade','sword on shoulder, round shield',BACKLONG+blade(478,322,140,215,15,40)+legs(off,boot)+torso(blue)+tunic(blue,LD,680)+quilt+L('M320 326V530',3,'#3f6a88')+belt()+P('M250 550L262 640L286 632L272 556Z',LD)+arm(SB,(492,430),(472,350),blue,lea,'#6b4530')+P('M372 290C410 280 444 300 446 346C424 362 396 360 378 348Z',lea)+L('M384 326C404 334 426 334 444 326',2.4,LD)+arm(SA,(178,450),(152,540),blue,lea,'#6b4530')+sh10+FACE_T+scarfcollar(off)+CAP+face('open',0,True)+front('part')+L('M244 132C284 110 356 110 396 132',11,INK)+L('M244 132C284 110 356 110 396 132',7,BM)+locks())
W,HH=420,800;cols=5
out='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d"><defs>%s</defs><rect width="100%%" height="100%%" fill="#20262f"/>'%(W*cols+40,HH*2+60,W*cols+40,HH*2+60,defs+extra)
for i,(n,note,s) in enumerate(C):
    x,y=20+W*(i%cols),20+(HH+20)*(i//cols)
    out+='<g transform="translate(%d %d)"><rect x="6" width="%d" height="%d" rx="14" fill="#7c8d82"/><ellipse cx="210" cy="696" rx="130" ry="16" fill="#000" opacity=".25"/><svg x="6" y="8" width="%d" height="700" viewBox="0 -30 640 1190" preserveAspectRatio="xMidYMid meet"><g stroke="%s" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">%s</g></svg><path d="M6 712H%dV786a14 14 0 0 1-14 14H20a14 14 0 0 1-14-14Z" fill="#141922"/><circle cx="44" cy="756" r="27" fill="#f6dc92"/><text x="44" y="767" font-size="32" font-weight="800" text-anchor="middle" font-family="Alegreya" fill="#20262f">%d</text><text x="84" y="750" font-size="29" font-weight="800" font-family="Alegreya" fill="#f6ecd6">%s</text><text x="84" y="779" font-size="21" font-family="Alegreya" fill="#c4cbd2">%s</text></g>'%(x,y,W-12,HH,W-12,INK,s,W-6,i+1,n,note)
open(HERE+'hero_concepts.svg','w').write(out+'</svg>')
name,note,art=C[PICK-1]
open(HERE+'hero.svg','w').write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 640 920" width="640" height="920"><defs>%s</defs><g transform="translate(0 20)" stroke="%s" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">%s</g></svg>'%(defs+extra,INK,art))
print('Portrait: %d, %s'%(PICK,name))

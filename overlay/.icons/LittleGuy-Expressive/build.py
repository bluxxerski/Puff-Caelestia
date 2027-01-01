#!/usr/bin/env python3
from pathlib import Path
import cairo, ctypes, io, math, struct, subprocess, sys, tempfile
ROOT = Path(__file__).resolve().parent
SIZES = (24,28,32,36,40,48,64,96)
WHITE = "#ffffff"
BLACK = "#000000"
def path(d, fill=BLACK, stroke=WHITE, width=2.6):
    return f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>'
def line(d, width=3, color=WHITE):
    return path(d,"none",color,width)
def circle(cx,cy,r,fill=BLACK,stroke=WHITE,width=2.6):
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{width}"/>'
def group(content, x=0,y=0,s=1,angle=0):
    return f'<g transform="translate({x} {y}) scale({s}) rotate({angle})">{content}</g>'
def planet(cx,cy,r,expression="neutral"):
    # The rear portion is behind the body; the foreground is a filled black
    # orbit band, outlined on both sides, just like the approved concept.
    rear='<ellipse cx="0" cy="3" rx="26" ry="8" transform="rotate(-23 0 3)" fill="#000" stroke="#fff" stroke-width="2.4"/>'
    body=circle(0,0,20,width=2.4)
    if expression=="happy":
        eyes=line("M -10 -5 Q -7 -12 -4 -5 M 4 -5 Q 7 -12 10 -5",3.0)
    elif expression=="mad":
        # Deeply slanted brows, squinting eyes with side-glancing pupils, and clenched teeth.
        eyes=line("M -13 -13 L -3 -10 M 13 -15 L 3 -10",3.5)
        eyes+=path("M -13 -8 L -2 -5 Q -3 1 -8 0 Q -13 -1 -13 -8 Z",WHITE,WHITE,0.6)
        eyes+=path("M 2 -6 L 13 -11 Q 13 -3 8 -2 Q 4 -2 2 -6 Z",WHITE,WHITE,0.6)
        eyes+=circle(-5.2,-4,2.4,BLACK,BLACK,.25)+circle(10,-6.5,2.5,BLACK,BLACK,.25)
        eyes+=path("M -10 4 Q -1 -1 10 0 Q 11 6 4 8 L -4 10 Q -10 10 -10 4 Z",WHITE,WHITE,.8)
        eyes+=line("M -9 7 Q 0 4 9 3 M -5 3 L -3 9 M 0 1 L 2 7 M 5 0 L 7 5",0.9,BLACK)
    else:
        eyes='<rect x="-9" y="-10" width="4" height="9" rx="2" fill="#fff"/><rect x="5" y="-10" width="4" height="9" rx="2" fill="#fff"/>'
    front=group(path("M -26 3 C -26 8 -13 11 0 11 C 13 11 26 8 26 3 C 27 14 13 17 0 17 C -13 17 -27 14 -26 3 Z",width=2.4),0,3,1,-23)
    # rotate around the same center as rear, adjusting the internal y center
    front=f'<g transform="rotate(-23 0 3)">{path("M -26 3 C -26 8 -13 11 0 11 C 13 11 26 8 26 3 C 27 14 13 17 0 17 C -13 17 -27 14 -26 3 Z",width=2.4)}</g>'
    return group(rear+body+eyes+front,cx,cy,r/20)
def hand():
    return path("M 16 28 L 16 8 Q 16 3 20 3 Q 24 3 24 8 L 24 19 Q 25 15 29 16 Q 33 16 33 21 Q 35 18 38 19 Q 41 20 41 25 Q 43 22 46 24 Q 49 25 49 30 L 49 37 Q 49 53 34 54 L 30 54 Q 22 54 17 46 L 8 32 Q 6 28 9 26 Q 13 24 16 28 Z",width=3)
def doublearrow(x,y,w=48,h=19,angle=0):
    q=w/2; b=h/2; neck=max(4,b*.50); a=b*1.20
    return group(path(f"M {-q} 0 L {-q+a} {-b} L {-q+a} {-neck} L {q-a} {-neck} L {q-a} {-b} L {q} 0 L {q-a} {b} L {q-a} {neck} L {-q+a} {neck} L {-q+a} {b} Z",width=2.9),x,y,1,angle)
def spinner(cx,cy,r,frame,count=8,working=False):
    s=""
    for i in range(count):
        a=(i*360/count)+frame*30
        # Three arcs for working; eight segments (one bright) for busy.
        if working:
            color=WHITE if i==0 else "#aaaaaa"
        else:
            color=WHITE if i==0 else "#9b9b9b"
        s+=group(path("M -3 -2 Q 0 -3 3 -2 Q 5 0 3 2 Q 0 3 -3 2 Q -5 0 -3 -2 Z",stroke=color,width=2.2),cx+r*math.cos(math.radians(a)),cy+r*math.sin(math.radians(a)),1,a+90)
    return s
def badge(cx,cy,kind):
    c=circle(cx,cy,10,width=2.5)
    if kind=="no": c+=line(f"M {cx-4} {cy+4} L {cx+4} {cy-4}",3)
    if kind=="help": c+=line(f"M {cx-3} {cy-3} Q {cx-2} {cy-7} {cx+2} {cy-5} Q {cx+7} {cy-2} {cx+1} {cy+1} L {cx} {cy+3}",2.3)+circle(cx,cy+6,1.1,WHITE,WHITE,.2)
    if kind=="plus": c+=line(f"M {cx-4} {cy} L {cx+4} {cy} M {cx} {cy-4} L {cx} {cy+4}",2.6)
    if kind=="minus": c+=line(f"M {cx-4} {cy} L {cx+4} {cy}",2.6)
    if kind=="alias": c+=line(f"M {cx-4} {cy+4} L {cx+4} {cy-4} M {cx-2} {cy-4} L {cx+4} {cy-4} L {cx+4} {cy+2}",2.5)
    if kind=="menu": c+=line(f"M {cx-4} {cy-3} L {cx+4} {cy-3} M {cx-4} {cy} L {cx+4} {cy} M {cx-4} {cy+3} L {cx+4} {cy+3}",1.8)
    return c
def design(name,frame=0):
    if name=="default": return planet(32,33,21), (32,26)
    if name=="pointer": return planet(32,33,21,"happy"),(32,26)
    if name=="progress": return spinner(32,32,26,frame,3,True)+planet(32,33,17),(32,27)
    if name=="wait": return spinner(32,32,26,frame,8)+planet(32,33,16),(32,27)
    if name in ("text","vertical-text"):
        ib=path("M 5 3 L 29 3 Q 32 3 32 6 Q 32 9 29 9 L 21 9 L 21 43 L 29 43 Q 32 43 32 46 Q 32 49 29 49 L 5 49 Q 2 49 2 46 Q 2 43 5 43 L 13 43 L 13 9 L 5 9 Q 2 9 2 6 Q 2 3 5 3 Z",width=2.6)
        if name=="vertical-text": return group(ib,36,0,.70,90)+planet(42,43,13),(18,12)
        return group(ib,2,2,.93)+planet(43,44,14),(18,26)
    if name in ("crosshair","cell"):
        cross=path("M 16 3 Q 20 3 20 7 L 20 16 L 29 16 Q 33 16 33 20 Q 33 24 29 24 L 20 24 L 20 33 Q 20 37 16 37 Q 12 37 12 33 L 12 24 L 3 24 Q -1 24 -1 20 Q -1 16 3 16 L 12 16 L 12 7 Q 12 3 16 3Z",width=2.7)
        return group(cross,5,2,.85)+planet(42,43,15),(19,19)
    if name=="all-resize":
        return doublearrow(32,32,54,18,0)+doublearrow(32,32,54,18,90)+planet(32,32,12),(32,32)
    if name in ("ew-resize","ns-resize","nesw-resize","nwse-resize"):
        if name=="ew-resize": return doublearrow(32,12,52,18)+planet(32,43,15),(32,12)
        if name=="ns-resize": return doublearrow(13,32,52,18,90)+planet(43,32,14),(13,32)
        if name=="nesw-resize": return doublearrow(18,18,36,16,-45)+planet(43,43,14),(18,18)
        return doublearrow(18,18,36,16,45)+planet(43,43,14),(18,18)
    if name in ("not-allowed","no-drop"):
        return planet(30,29,19,"mad")+badge(50,50,"no"),(30,22)
    if name=="help": return planet(30,29,19)+badge(50,50,"help"),(30,22)
    if name in ("copy","alias","context-menu","zoom-in","zoom-out"):
        k={"copy":"plus","alias":"alias","context-menu":"menu","zoom-in":"plus","zoom-out":"minus"}[name]
        return planet(30,29,19)+badge(50,50,k),(30,22)
    if name in ("grab","grabbing"):
        # The regular pointing hand is replaced by a rounded closed mitten.
        fist=path("M 7 16 Q 9 10 14 13 L 17 17 L 17 9 Q 17 5 21 5 Q 25 5 25 10 L 25 14 Q 28 8 32 13 L 33 16 Q 37 10 40 15 L 41 20 Q 46 17 47 23 L 47 34 Q 46 48 32 49 Q 15 49 10 34 L 4 22 Q 2 17 7 16 Z",width=3)
        return group(fist,1,0,.67)+planet(41,43,15,"happy" if name=="grab" else "neutral"),(17,12)
    raise KeyError(name)
def svg(name,frame=0):
    body,hot=design(name,frame)
    return '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">'+body+'</svg>',hot
def raster(name,size,frame=0):
    source,hot=svg(name,frame)
    png=subprocess.check_output(["rsvg-convert","-w",str(size),"-h",str(size)],input=source.encode())
    img=cairo.ImageSurface.create_from_png(io.BytesIO(png))
    assert img.get_width()==size and img.get_height()==size and img.get_format()==cairo.FORMAT_ARGB32
    img.flush()
    raw=bytes(img.get_data())
    assert len(raw)==size*size*4
    assert any(raw[3::4]) and any(a==0 for a in raw[3::4])
    hx,hy=(round(v*size/64) for v in hot)
    assert 0<=hx<size and 0<=hy<size
    return raw,hx,hy,img
def build_file(name,where):
    chunks=[]
    for size in SIZES:
        frames=12 if name in ("wait","progress") else 1
        for frame in range(frames):
            rgba,hx,hy,_=raster(name,size,frame)
            delay=70 if frames>1 else 0
            chunk=struct.pack("<9I",36,0xfffd0002,size,1,size,size,hx,hy,delay)+rgba
            chunks.append((size,chunk))
    head=struct.pack("<4I",0x72756358,16,0x10000,len(chunks))
    pos=16+12*len(chunks); toc=b""
    for size,chunk in chunks:
        toc+=struct.pack("<3I",0xfffd0002,size,pos);pos+=len(chunk)
    where.write_bytes(head+toc+b"".join(c for _,c in chunks))
ALIASES={
"default":"left_ptr arrow top_left_arrow left-arrow default-pointer right_ptr",
"pointer":"hand2 link select hand pointing_hand pointing-hand 9d800788f1b08800ae810202380a0822 e29285e634086352946a0e7090d73106",
"progress":"left_ptr_watch half-busy 08e8e1c95fe2fc01f976f1e063a24ccd 3ecb610c1bf2410f44200f48c40d3599",
"wait":"watch busy clock",
"text":"xterm ibeam",
"vertical-text":"vertical_text",
"crosshair":"cross cross_reverse diamond_cross tcross X_cursor plus",
"cell":"",
"all-resize":"all-scroll fleur move size_all dnd-move 4498f0e0c1937ffe01fd06f973665830",
"ew-resize":"col-resize e-resize w-resize right_side left_side sb_h_double_arrow h_double_arrow size_hor split_h 028006030e0e7ebffc7f7070c0600140 14fef782d02440884392942c11205230",
"ns-resize":"row-resize n-resize s-resize top_side bottom_side sb_v_double_arrow v_double_arrow size_ver split_v 00008160000006810000408080010102 2870a09082c103050810ffdffffe0204",
"nesw-resize":"ne-resize sw-resize top_right_corner bottom_left_corner fd_double_arrow size_bdiag fcf1c3c7cd4491d801f1e1c78f100000",
"nwse-resize":"nw-resize se-resize top_left_corner bottom_right_corner bd_double_arrow size_fdiag c7088f0f3e6c8088236ef8e1e3e70000",
"not-allowed":"forbidden crossed_circle dnd-none 03b6e0fcb3499374a867c041f52298f0",
"no-drop":"dnd-no-drop",
"help":"question_arrow whats_this 5c6cd98b3f3ebcb1f9c7f1c204630408 d9ce0ab605698f320427677b458ad60b",
"copy":"dnd-copy 1081e37283d90000800003c07f3ef6bf",
"alias":"dnd-link 3085a0e285430894940527032f8b26df",
"context-menu":"dnd-ask",
"grab":"hand1 openhand open_hand 5aca4d189052212118709018842178b6",
"grabbing":"closedhand closed_hand 208530c400c041818281048008011002",
"zoom-in":"zoom_in",
"zoom-out":"zoom_out",
}
def verify(root):
    class Image(ctypes.Structure):
        _fields_=[("version",ctypes.c_uint),("size",ctypes.c_uint),("width",ctypes.c_uint),("height",ctypes.c_uint),("xhot",ctypes.c_uint),("yhot",ctypes.c_uint),("delay",ctypes.c_uint),("pixels",ctypes.POINTER(ctypes.c_uint32))]
    class Images(ctypes.Structure):
        _fields_=[("nimage",ctypes.c_int),("images",ctypes.POINTER(ctypes.POINTER(Image))),("name",ctypes.c_char_p)]
    lib=ctypes.CDLL("libXcursor.so.1")
    lib.XcursorFilenameLoadImages.argtypes=[ctypes.c_char_p,ctypes.c_int]
    lib.XcursorFilenameLoadImages.restype=ctypes.POINTER(Images)
    lib.XcursorImagesDestroy.argtypes=[ctypes.POINTER(Images)]
    for name in ALIASES:
        for size in SIZES:
            p=lib.XcursorFilenameLoadImages(str(root/"cursors"/name).encode(),size)
            assert p, (name,size)
            try:
                a=p.contents; assert a.nimage==(12 if name in ("wait","progress") else 1),(name,a.nimage)
                for j in range(a.nimage):
                    v=a.images[j].contents
                    assert (v.width,v.height)==(size,size)
                    assert v.xhot<size and v.yhot<size and bool(v.pixels)
            finally: lib.XcursorImagesDestroy(p)
    assert not any(not f.exists() for f in (root/"cursors").iterdir())
    print("Verified all canonical states, frame counts, sizes, hotspots and aliases via libXcursor.")
def preview(where):
    states=[("default","Normal"),("pointer","Happy link"),("progress","Working"),("wait","Busy"),("text","Text"),("crosshair","Precision"),("all-resize","Move"),("not-allowed","VERY MAD"),("ew-resize","Horizontal"),("ns-resize","Vertical"),("nesw-resize","Diagonal"),("help","Help")]
    surf=cairo.ImageSurface(cairo.FORMAT_ARGB32,1000,830);c=cairo.Context(surf)
    c.set_source_rgb(.18,.18,.18);c.paint();c.set_source_rgb(1,1,1);c.select_font_face("Sans",cairo.FONT_SLANT_NORMAL,cairo.FONT_WEIGHT_BOLD);c.set_font_size(30);c.move_to(36,45);c.show_text("LITTLE GUY  /  NATIVE CURSOR SET")
    c.set_font_size(17);c.move_to(36,70);c.show_text("Black body, outlined ring, 36 px default, 24–96 px available")
    for j,(name,label) in enumerate(states):
        x=25+(j%4)*242;y=100+(j//4)*235
        c.set_source_rgb(.28,.28,.28);c.rectangle(x,y,225,218);c.fill()
        _,_,_,im=raster(name,150,0);c.set_source_surface(im,x+37,y+8);c.paint()
        _,_,_,im2=raster(name,36,0);c.set_source_surface(im2,x+94,y+157);c.paint()
        c.set_source_rgb(1,1,1);c.set_font_size(17);ext=c.text_extents(label);c.move_to(x+(225-ext.width)/2,y+211);c.show_text(label)
    surf.write_to_png(str(where))
def main():
    root=Path(sys.argv[1]) if len(sys.argv)>1 else ROOT
    root.mkdir(parents=True,exist_ok=True); (root/"cursors").mkdir(exist_ok=True);(root/"svg").mkdir(exist_ok=True)
    (root/"index.theme").write_text("[Icon Theme]\nName=LittleGuy-Expressive\nComment=Black Saturn mascot with native cursor shapes and expressions\nInherits=Adwaita\n")
    for name,aliases in ALIASES.items():
        (root/"svg"/(name+".svg")).write_text(svg(name)[0])
        build_file(name,root/"cursors"/name)
        for alias in aliases.split():
            p=root/"cursors"/alias
            if p.is_symlink(): p.unlink()
            if not p.exists(): p.symlink_to(name)
    verify(root);preview(root/"preview.png")
    print("Created",len(ALIASES),"native shapes at",SIZES,"and",len(list((root/"cursors").iterdir())),"cursor names.")
if __name__=="__main__": main()


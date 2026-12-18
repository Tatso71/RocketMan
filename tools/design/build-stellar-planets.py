"""Generate the illustrated spheres used by the stellar chart. Standard library only."""
import math
import re
import struct
import zlib
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "arcade/story/planets"
NAMES = ["ocra","viridia","nox","luna","fulmen","prismara","concordia","ferrum",
         "brina","pelagia","vulcania","duna","nimbo","ombra"]
SIZE = 192

def solar_distances():
    atlas = (OUT.parents[2] / "arcade/story/stellar_atlas.gd").read_text()
    sun = re.search(r"const SUN := Vector2\((\d+),(\d+)\)", atlas)
    centres = atlas.split("const CENTRES := [", 1)[1].split("]", 1)[0]
    points = re.findall(r"Vector2\((\d+),(\d+)\)", centres)
    sx, sy = map(float, sun.groups())
    return [math.hypot(float(x)-sx, float(y)-sy) for x,y in points]

def climate_colour(distance, value):
    # Surface colours follow the distance on the chart.
    stops = [
        (80, (105,44,24), (255,192,72)),
        (150, (137,55,18), (255,202,64)),
        (260, (16,83,60), (119,225,91)),
        (330, (13,84,66), (87,208,131)),
        (400, (24,75,113), (160,231,251)),
        (510, (31,60,106), (143,198,242)),
        (660, (12,13,28), (57,49,83)),
    ]
    for (a, lo_a, hi_a), (b, lo_b, hi_b) in zip(stops, stops[1:]):
        if distance <= b:
            t = max(0, min(1, (distance-a)/(b-a)))
            return mix(mix(lo_a, lo_b, t), mix(hi_a, hi_b, t), value)
    return mix(stops[-1][1], stops[-1][2], value)

def noise(x, y, seed):
    ix, iy = math.floor(x), math.floor(y)
    fx, fy = x-ix, y-iy
    fx, fy = fx*fx*(3-2*fx), fy*fy*(3-2*fy)
    def value(a, b):
        n = math.sin(a*127.1+b*311.7+seed*74.7)*43758.5453
        return n-math.floor(n)
    a = value(ix,iy)*(1-fx)+value(ix+1,iy)*fx
    b = value(ix,iy+1)*(1-fx)+value(ix+1,iy+1)*fx
    return a*(1-fy)+b*fy

def terrain(x,y,s):
    return sum(noise(x*f,y*f,s+int(f))*w for f,w in [(2, .54),(5,.27),(12,.13),(29,.06)])

def mix(a,b,t):
    t = max(0,min(1,t))
    return [a[i]*(1-t)+b[i]*t for i in range(3)]

def surface(i,x,y,z):
    n = terrain(x+z*.37,y-z*.21,i+2)
    if i == 3:
        c = mix((87,98,112),(203,198,181),n)
        for cx,cy,r in [(-.42,-.33,.20),(.27,-.55,.14),(.32,.23,.26),(-.49,.38,.13),(.02,.0,.10)]:
            d = math.hypot(x-cx,y-cy)/r
            if d<1.3:
                c = mix(c,(70,79,91),max(0,1-d)*.75)
                c = mix(c,(222,215,193),max(0,1-abs(d-1.03)*6)*.8)
        return c
    if i == 1:
        return mix((23,76,103),(86,160,91),max(0,(n-.42)*3)) if n<.68 else mix((86,160,91),(190,210,139),(n-.68)*3)
    if i == 9:
        # Twist the cloud field around several broad atmospheric vortices.
        u, v = x, y
        for cx,cy,r,turn in [(-.42,-.22,.48,4.8),(.35,.25,.55,-5.2),(.26,-.59,.30,4.0)]:
            dx, dy = u-cx, v-cy
            angle = turn*math.exp(-(dx*dx+dy*dy)/(r*r))
            u, v = cx+dx*math.cos(angle)-dy*math.sin(angle), cy+dx*math.sin(angle)+dy*math.cos(angle)
        clouds = terrain(u*1.7+z*.3,v*1.7-z*.2,31)
        wisps = noise(u*24+clouds*3,v*24,47)
        return mix((151,88,17),(255,226,104),max(0,min(1,(clouds-.25)*1.8+wisps*.15)))
    if i == 7:
        metal = mix((55,60,69),(163,157,145),n)
        return mix(metal,(166,92,49),max(0,n-.58)*1.8)
    if i == 8:
        crack = abs(math.sin((x*9+y*5+n*8)*2.1))
        c = mix((52,111,157),(193,237,239),n*1.35)
        return mix(c,(228,250,255),max(0,1-crack*12)*.85)
    if i == 10:
        ridge = abs(math.sin((x*5-y*3+n*5)*3))
        return mix(mix((49,29,39),(143,59,39),n), (255,171,38), max(0,1-ridge*3))
    if i in (0,7,11):
        bands = .5+.5*math.sin(y*(17 if i==11 else 9)+n*7)
        palettes = [((113,53,29),(251,166,63)),((67,52,55),(180,111,77)),((132,85,40),(240,192,103))]
        a,b = palettes[(0,7,11).index(i)]
        return mix(a,b,.55*n+.45*bands)
    if i in (2,4,12):
        band = .5+.5*math.sin(y*17+n*8+x*2)
        palettes = [((24,47,114),(95,171,223)),((83,41,123),(221,154,240)),((57,73,137),(165,192,239))]
        a,b = palettes[(2,4,12).index(i)]
        return mix(a,b,.4*n+.6*band)
    if i == 5:
        return mix((64,45,128),(183,138,237),n) if n<.58 else mix((183,138,237),(244,208,255),(n-.58)*3)
    if i == 6:
        return mix((103,75,43),(249,218,141),n)
    return mix((12,12,25),(47,36,65),n)

def png(path, pixels):
    def chunk(tag,data):
        return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data)&0xffffffff)
    data = b"".join(b"\0"+pixels[y*SIZE*4:(y+1)*SIZE*4] for y in range(SIZE))
    path.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",SIZE,SIZE,8,6,0,0,0))+
                     chunk(b"IDAT",zlib.compress(data,9))+chunk(b"IEND",b""))

def main():
    OUT.mkdir(parents=True,exist_ok=True)
    distances = solar_distances()
    for i,name in enumerate(NAMES):
        pixels = bytearray()
        for row in range(SIZE):
            for col in range(SIZE):
                x,y = (col+.5-SIZE/2)/(SIZE/2-2),(row+.5-SIZE/2)/(SIZE/2-2)
                rr = x*x+y*y
                if rr>=1:
                    pixels.extend((0,0,0,0))
                    continue
                z = math.sqrt(1-rr)
                c = surface(i,x,y,z)
                value = max(0, min(1, (sum(c)/3-35)/150))
                climate = climate_colour(distances[i], value)
                # The Moon has no atmosphere. Nox retains dark waters and
                # Vulcania retains its volcanic heat beneath the cold surface.
                blend = {3:.12, 2:.40, 7:0., 9:0., 10:.40, 6:.50, 13:.55}.get(i, .70)
                c = mix(c, climate, blend)
                light = max(0,-.48*x-.55*y+.68*z)
                # Preserve the night side while bringing out surface colours.
                luminance = sum(c[k]*w for k,w in enumerate((.2126,.7152,.0722)))
                saturation = 2.15 if i not in (3, 13) else 1.15
                c = [luminance+(v-luminance)*saturation for v in c]
                shade = .43+.82*light
                rim = (1-z)**2.4*.38
                # Atmosphere takes its hue from the surface, with a bright edge.
                peak = max(c) or 1
                atmosphere = [max(0,c[k])/peak*170+(65,100,150)[k] for k in range(3)]
                glint = max(0, -.38*x-.42*y+.82*z)**22 * .13
                pixels.extend([int(max(0,min(255,c[k]*shade+rim*atmosphere[k]+glint*255))) for k in range(3)])
                pixels.append(int(255*min(1,(1-rr)*SIZE/3)))
        png(OUT/(name+".png"),pixels)

if __name__ == "__main__":
    main()

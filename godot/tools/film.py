"""python film.py FRAMES_FOLDER OUT.gif WIDTH [every]  |  frames -> gif"""
import glob, sys
from PIL import Image
f = sorted(glob.glob(sys.argv[1] + '/*.[jp][pn]g'))[::int(sys.argv[4]) if len(sys.argv) > 4 else 1]; w = int(sys.argv[3]); a = [Image.open(x) for x in f]
a = [x.resize((w, x.height * w // x.width), Image.LANCZOS) for x in a]; p = a[len(a) // 2].quantize(200)
a = [x.quantize(palette=p, dither=0) for x in a]; a[0].save(sys.argv[2], save_all=True, append_images=a[1:], duration=50 * (int(sys.argv[4]) if len(sys.argv) > 4 else 1), loop=0)

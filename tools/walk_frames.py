"""Bake real walk frames from one painted picture per enemy.

Each enemy gets a skeleton: limbs = polygon(s) of pixels + a chain of joints, in
pixels of the source picture <name>_0.webp. The joints are animated (feet plant,
lift and swing; arms swing against the legs; wings flap) and the picture bends
with them. Writes frames 20..31, one full cycle. Prints `stride`: how far the body travels in
one cycle, in picture heights; the game needs it in ANIM_SPEC so feet do not slide.

Usage: python tools/walk_frames.py [name ...]   then: python tools/recolor_enemies.py
"""
import math
import os
import sys

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from recolor_enemies import A, drop_debris, save  # noqa: E402

N, FIRST = 12, 20
UP, OUT = 4, 2      # source is read at 4x and written at 2x, so stretching leaves no holes


def leg(poly, joints, phase, z=0, **k):
    return dict(kind="leg", poly=[poly], j=joints, phase=phase, z=z, **k)


def swing(poly, joints, phase, deg, z=0, lag=0.0, beat=1, **k):
    polys = poly if isinstance(poly[0], list) else [poly]
    return dict(kind="swing", poly=polys, j=joints, phase=phase, deg=deg, z=z, lag=lag, beat=beat, **k)


def mirrored(limb, width, phase):
    m = dict(limb, phase=phase, bias=-limb.get("bias", 0), poly=[[(width - x, y) for x, y in p] for p in limb["poly"]],
             j=[(width - x, y) for x, y in limb["j"]])
    if limb["kind"] == "swing":
        m["deg"] = -limb["deg"]
    return m


# phase 0..1 of the cycle; stride = (x, y) half step of a foot, lift = height, both in px.
# Front views walk toward the viewer, so a step goes down the screen; side views to the right.
RIGS = {
    "skeleton": dict(stride=(6, 36), lift=24, duty=0.4, back=-6, bob=6, sway=2.2, pelvis=(135, 178), limbs=[
        swing([[(100, 98), (84, 122), (80, 165), (66, 205), (36, 195), (18, 165), (35, 95), (60, 112), (68, 105)],
               [(18, 155), (42, 155), (95, 183), (135, 205), (165, 222), (188, 264), (158, 256), (130, 235), (92, 212), (72, 220), (58, 215), (60, 200), (38, 190)]],
              [(88, 100), (75, 120), (50, 180)], 0.5, 4, z=3, lag=0.08, over=True),
        swing([(186, 118), (200, 115), (212, 108), (222, 95), (262, 95), (298, 125), (260, 208), (215, 226), (200, 206), (196, 155), (190, 140)],
              [(193, 118), (202, 145), (242, 155)], 0.0, 5, z=2, lag=0.08),
        swing([(122, 180), (163, 180), (161, 222), (154, 209), (148, 217), (140, 203), (132, 211), (124, 199)], [(142, 180), (145, 215)], 0.15, 5, z=1),
        swing([(143, 14), (202, 14), (198, 90), (180, 100), (145, 75)], [(170, 98), (170, 40)], 0.1, 2.5, z=2, beat=2),
        leg([(86, 186), (122, 190), (108, 225), (100, 250), (86, 304), (40, 310), (44, 270), (62, 222), (68, 205)],
            [(98, 188), (88, 222), (62, 278)], 0.0),
        leg([(160, 182), (180, 178), (205, 200), (224, 203), (212, 232), (203, 262), (228, 285), (224, 294), (160, 292), (172, 262), (180, 235), (172, 205)],
            [(168, 186), (203, 212), (192, 270)], 0.5)]),
    "goblin": dict(stride=(40, 4), lift=20, duty=0.4, back=0, bob=6, sway=2.5, pelvis=(150, 140), limbs=[
        swing([(205, 25), (285, 25), (285, 170), (235, 170), (215, 140), (195, 110), (165, 65)], [(200, 120), (260, 120)], 0.1, 4, z=3, beat=2),
        swing([(10, 85), (95, 90), (100, 130), (90, 140), (10, 140)], [(97, 122), (55, 112), (18, 125)], 0.2, 13, z=1, lag=0.15),
        leg([(165, 135), (200, 130), (198, 165), (205, 180), (242, 188), (242, 222), (212, 234), (195, 208), (156, 180), (172, 165)],
            [(183, 138), (178, 172), (213, 205)], 0.0, z=2),
        leg([(95, 130), (135, 125), (130, 160), (105, 173), (88, 172), (82, 206), (36, 206), (45, 180), (70, 150)],
            [(118, 135), (95, 158), (62, 190)], 0.5, z=2),
        leg([(215, 163), (235, 165), (262, 170), (305, 178), (302, 210), (262, 206), (250, 190), (220, 182)],
            [(225, 165), (250, 176), (283, 192)], 0.5, z=-1),
        leg([(105, 173), (130, 158), (130, 176), (120, 202), (93, 204), (95, 188)], [(128, 158), (115, 176), (106, 195)], 0.0, z=-1)]),
    "troll": dict(stride=(3, 25), lift=20, duty=0.5, back=-4, bob=7, sway=3.5, pelvis=(165, 180), limbs=[
        swing([(62, 110), (100, 100), (112, 135), (86, 165), (112, 185), (108, 238), (50, 246), (34, 205), (4, 165), (15, 112), (50, 125)],
              [(98, 118), (88, 152), (78, 212)], 0.5, 8, z=3, lag=0.08),
        swing([(210, 110), (245, 112), (250, 135), (275, 118), (314, 140), (312, 202), (260, 204), (225, 192), (210, 150)],
              [(222, 122), (240, 165), (282, 160)], 0.0, 7, z=2, lag=0.08),
        swing([(158, 70), (212, 72), (215, 130), (165, 142)], [(186, 112), (186, 70)], 0.1, 3, z=2, beat=2),
        leg([(108, 165), (145, 180), (137, 215), (124, 264), (70, 267), (75, 238), (95, 238), (110, 205)], [(125, 182), (118, 215), (105, 250)], 0.0),
        leg([(178, 180), (215, 165), (234, 205), (244, 258), (178, 260), (178, 225), (183, 212)], [(198, 180), (213, 207), (212, 246)], 0.5)]),
    "ogreBoss": dict(stride=(4, 10), lift=16, bob=6, sway=3, pelvis=(180, 185), limbs=[
        swing([(5, 92), (88, 92), (85, 140), (110, 143), (118, 160), (225, 172), (265, 163), (314, 195), (285, 212), (225, 207), (110, 187), (80, 182), (75, 210), (5, 215)],
              [(200, 180), (40, 150)], 0.5, 4, z=3),
        swing([(82, 15), (228, 10), (226, 72), (175, 105), (135, 104), (130, 70), (84, 78)], [(172, 75), (150, 30)], 0.1, 3, z=2, beat=2),
        swing([(160, 183), (207, 190), (202, 220), (188, 242), (163, 226)], [(183, 185), (185, 235)], 0.15, 9, z=1),
        leg([(116, 188), (160, 188), (156, 215), (156, 257), (93, 262), (93, 243), (115, 225), (106, 200)], [(137, 188), (130, 212), (130, 246)], 0.0),
        leg([(205, 195), (228, 190), (264, 205), (272, 235), (287, 267), (243, 270), (235, 245), (213, 225)], [(215, 196), (240, 216), (262, 254)], 0.5)]),
    "pirate": dict(stride=(8, 30), lift=20, duty=0.4, back=-4, bob=6, sway=3, pelvis=(160, 175), limbs=[
        swing([(8, 10), (42, 10), (88, 122), (100, 125), (120, 130), (118, 155), (97, 182), (48, 178), (48, 140), (60, 125), (10, 60)],
              [(122, 120), (108, 138), (78, 152)], 0.5, 8, z=3, lag=0.08),
        swing([(205, 135), (225, 145), (240, 136), (308, 150), (308, 232), (260, 242), (220, 226), (225, 187), (205, 165)],
              [(212, 132), (216, 155), (232, 172)], 0.0, 9, z=2, lag=0.08),
        swing([(118, 15), (227, 20), (224, 65), (200, 110), (160, 105), (133, 65)], [(178, 108), (178, 50)], 0.1, 4, z=2, beat=2),
        leg([(120, 200), (137, 203), (132, 235), (114, 272), (86, 272), (90, 240), (100, 218)], [(138, 188), (120, 218), (105, 256)], 0.0),
        leg([(178, 195), (213, 190), (213, 235), (220, 268), (173, 268), (180, 235)], [(188, 188), (200, 208), (194, 256)], 0.5)]),
    "mummy": dict(stride=(3, 32), lift=22, duty=0.4, back=-6, bob=5, sway=3.5, pelvis=(122, 175), white=True, limbs=[
        swing([(110, 158), (136, 158), (133, 214), (113, 214)], [(122, 160), (122, 210)], 0.15, 6, z=2),
        swing([(2, 40), (64, 40), (72, 75), (80, 82), (80, 120), (18, 168), (18, 110), (2, 90)], [(78, 95), (50, 110), (32, 72)], 0.5, 9, z=2, lag=0.1),
        swing([(162, 75), (180, 85), (185, 58), (236, 58), (236, 115), (215, 172), (193, 168), (160, 115)], [(163, 92), (195, 114), (208, 76)], 0.5, 9, z=2, lag=0.1),
        swing([(73, 5), (167, 5), (167, 85), (120, 100), (73, 80)], [(120, 100), (120, 40)], 0.05, 4, z=3),
        leg([(86, 185), (118, 195), (122, 240), (127, 312), (90, 312), (88, 240)], [(105, 190), (108, 230), (108, 285)], 0.0, z=1),
        leg([(120, 200), (157, 185), (165, 245), (152, 292), (125, 294), (124, 240)], [(138, 190), (138, 228), (137, 274)], 0.5)]),
    "turtle": dict(stride=(25, 3), lift=14, duty=0.5, back=0, bob=4, sway=2, pelvis=(150, 150), limbs=[
        swing([(195, 95), (302, 78), (302, 160), (230, 166), (200, 150)], [(212, 130), (270, 125)], 0.1, 5, z=3, beat=1),
        swing([(3, 143), (50, 150), (55, 178), (3, 168)], [(54, 165), (12, 150)], 0.2, 10),
        leg([(100, 145), (125, 133), (150, 136), (180, 150), (172, 180), (150, 202), (142, 242), (80, 242), (84, 205), (105, 185)], [(150, 152), (125, 185), (112, 225)], 0.0, z=2),
        leg([(40, 165), (100, 170), (95, 188), (87, 230), (28, 230), (35, 205), (55, 185)], [(76, 170), (70, 192), (57, 215)], 0.5, z=2),
        leg([(255, 158), (290, 145), (311, 165), (311, 200), (292, 234), (260, 217), (258, 185)], [(272, 160), (288, 185), (283, 218)], 0.5, z=-1),
        leg([(178, 188), (213, 188), (227, 224), (178, 224)], [(198, 186), (198, 200), (203, 214)], 0.0, z=-1)]),
}
_so = leg([(75, 193), (94, 203), (55, 235), (54, 297), (8, 300), (24, 285), (38, 250), (33, 232)], [(84, 203), (42, 238), (28, 288)], 0.0)
_si = leg([(118, 213), (120, 240), (92, 237), (84, 265), (82, 312), (48, 312), (55, 290), (60, 250), (75, 213), (95, 210)], [(112, 228), (78, 228), (64, 300)], 0.5, z=1)
_sp = swing([(8, 48), (86, 48), (86, 110), (70, 145), (106, 165), (106, 195), (60, 192), (30, 207), (8, 150)], [(105, 182), (50, 172), (45, 90)], 0.0, 6, z=2, lag=0.12)
RIGS["scorpion"] = dict(stride=(4, 24), lift=16, duty=0.5, back=0, bob=4, sway=1.5, pelvis=(150, 215), white=True, limbs=[
    _sp, mirrored(_sp, 299, 0.5),
    swing([(118, 8), (180, 8), (217, 60), (212, 128), (175, 130), (165, 100), (118, 115)], [(192, 130), (195, 70), (145, 30)], 0.2, 6, lag=0.15),
    _so, _si, mirrored(_so, 299, 0.5), mirrored(_si, 299, 0.0)])
_cb = leg([(55, 63), (84, 63), (86, 100), (57, 132), (13, 152), (13, 125), (45, 118)], [(84, 84), (66, 82), (28, 138)], 0.0)
_cm = leg([(60, 118), (105, 118), (110, 138), (74, 136), (57, 187), (18, 208), (13, 190), (35, 175)], [(98, 128), (62, 136), (28, 196)], 0.5)
_cf = leg([(72, 153), (112, 153), (112, 172), (90, 180), (92, 200), (108, 215), (102, 247), (60, 268), (58, 245), (80, 230), (64, 200)], [(108, 162), (77, 176), (74, 248)], 0.0, z=1)
RIGS["scarab"] = dict(stride=(4, 30), lift=16, duty=0.4, back=0, bob=4, sway=2, pelvis=(160, 140), limbs=[
    _cb, _cm, _cf, mirrored(_cb, 320, 0.5), mirrored(_cm, 320, 0.0), mirrored(_cf, 320, 0.5)])
_ff = leg([(105, 190), (150, 215), (154, 307), (116, 307), (120, 270), (100, 235)], [(125, 198), (132, 240), (135, 294)], 0.0, z=1)
_fb = leg([(86, 270), (105, 235), (120, 245), (118, 290), (86, 294)], [(112, 238), (108, 262), (102, 284)], 0.5, z=-1)
_ft = swing([(5, 35), (55, 35), (106, 85), (106, 230), (28, 250), (5, 140)], [(112, 190), (50, 150)], 0.0, 5, z=-1)
RIGS["shardfox"] = dict(stride=(2, 40), lift=24, duty=0.36, back=-6, bob=6, sway=2, pelvis=(158, 210), limbs=[
    swing([(88, 5), (228, 5), (228, 118), (160, 152), (88, 118)], [(158, 150), (158, 90)], 0.1, 3, z=2),
    _ff, _fb, _ft, mirrored(_ff, 317, 0.5), mirrored(_fb, 317, 0.0), mirrored(_ft, 317, 0.0)])
_pf = leg([(60, 200), (100, 185), (108, 215), (110, 307), (43, 314), (60, 240)], [(88, 190), (85, 240), (78, 298)], 0.0, z=1)
_pb = leg([(112, 238), (145, 245), (142, 294), (106, 294)], [(128, 235), (125, 262), (125, 285)], 0.5, z=-1)
_pw = swing([(5, 30), (106, 35), (100, 110), (98, 140), (62, 290), (5, 290)], [(98, 130), (45, 250)], 0.0, 6, z=-1)
RIGS["sphinx"] = dict(stride=(3, 25), lift=18, duty=0.5, back=-5, bob=5, sway=1.5, pelvis=(153, 215), white=True, limbs=[
    swing([(98, 15), (212, 15), (214, 135), (93, 135)], [(153, 140), (153, 60)], 0.1, 2.5, z=2),
    _pf, _pb, _pw, mirrored(_pf, 306, 0.5), mirrored(_pb, 306, 0.0), mirrored(_pw, 306, 0.0)])
_vw = swing([(5, 15), (107, 15), (107, 105), (128, 120), (126, 182), (97, 190), (97, 265), (5, 265)], [(126, 132), (88, 60), (62, 230)], 0.0, 23, lag=0.13, bias=9)
RIGS["vulture"] = dict(stride=(0, 0), lift=0, bob=-9, beat=1, sway=0, pelvis=(160, 160), limbs=[_vw, mirrored(_vw, 320, 0.0)])


RIGS["imp"] = dict(stride=(0, 0), lift=0, bob=-9, beat=1, sway=0, pelvis=(160, 130), limbs=[
    swing([(22, 25), (122, 38), (124, 75), (129, 105), (125, 138), (55, 112)], [(130, 112), (118, 58), (40, 40)], 0.0, 20, lag=0.13, bias=-6),
    swing([(180, 28), (292, 0), (292, 60), (234, 120), (200, 120), (190, 142), (178, 120), (178, 98)], [(180, 118), (187, 45), (280, 10)], 0.0, -20, z=-1, lag=0.13, bias=6),
    swing([(156, 150), (212, 140), (212, 190), (160, 190)], [(180, 148), (185, 180)], 0.2, 8, z=-1)])
_iw = swing([(20, 50), (118, 88), (120, 110), (137, 150), (137, 190), (105, 208), (20, 208)], [(138, 160), (110, 105), (42, 68)], 0.0, 20, lag=0.13, bias=-4)
RIGS["icebat"] = dict(stride=(0, 0), lift=0, bob=-9, beat=1, sway=0, pelvis=(161, 170), limbs=[_iw, mirrored(_iw, 322, 0.0)])
_ga = swing([(28, 108), (60, 98), (62, 125), (52, 165), (47, 190), (22, 262), (8, 258), (8, 110)], [(55, 110), (38, 135), (30, 176)], 0.5, 13, z=-1, lag=0.08)
RIGS["frostling"] = dict(src=6, stride=(3, 38), lift=30, duty=0.4, back=-6, bob=8, sway=4, pelvis=(100, 165), limbs=[
    swing([(5, 25), (192, 25), (192, 85), (145, 95), (100, 112), (55, 95), (5, 62)], [(100, 108), (100, 50)], 0.1, 4, z=3, beat=2),
    leg([(50, 162), (88, 160), (92, 195), (91, 215), (97, 240), (86, 278), (60, 276), (60, 235), (46, 215)], [(80, 162), (70, 200), (76, 262)], 0.0, z=1, drop=(-2, 24)),
    leg([(104, 196), (142, 200), (144, 250), (130, 310), (96, 306), (96, 260), (102, 235)], [(122, 180), (122, 236), (115, 290)], 0.5, z=0),
    _ga, dict(mirrored(_ga, 198, 0.5), deg=13)])
_ya = swing([(8, 115), (50, 88), (82, 130), (80, 165), (74, 200), (72, 238), (60, 247), (12, 240)], [(65, 128), (48, 165), (45, 225)], 0.5, 4, z=2, lag=0.08)
_yl = leg([(72, 200), (130, 226), (124, 288), (53, 290), (53, 263), (77, 250)], [(102, 212), (94, 240), (88, 272)], 0.0)
RIGS["yeti"] = dict(src=2, stride=(4, 26), lift=22, duty=0.5, back=-4, bob=7, sway=4, pelvis=(131, 205), limbs=[
    _ya, dict(mirrored(_ya, 262, 0.5), deg=4),
    swing([(80, 40), (182, 40), (166, 90), (166, 135), (132, 162), (99, 135), (97, 90)], [(132, 135), (132, 70)], 0.1, 3.5, z=3, beat=2),
    _yl, mirrored(_yl, 262, 0.5)])
RIGS["crab"] = dict(stride=(12, 26), lift=18, duty=0.4, back=0, bob=5, sway=3, pelvis=(160, 200), limbs=[
    swing([(3, 10), (106, 10), (120, 60), (105, 120), (88, 150), (80, 165), (112, 175), (117, 192), (85, 197), (38, 182), (3, 130)], [(108, 186), (70, 165), (50, 90)], 0.0, 8, z=2, lag=0.12),
    swing([(203, 0), (318, 0), (318, 120), (297, 162), (260, 177), (224, 184), (216, 165), (245, 150), (250, 135), (203, 80)], [(220, 174), (260, 145), (275, 70)], 0.4, 8, z=2, lag=0.12),
    leg([(82, 225), (130, 208), (138, 226), (106, 240), (100, 308), (70, 290), (74, 240)], [(128, 218), (90, 230), (90, 296)], 0.0, z=1),
    leg([(48, 196), (100, 212), (100, 224), (74, 226), (68, 290), (55, 297), (33, 295), (33, 255), (50, 215)], [(100, 218), (62, 212), (46, 284)], 0.5),
    leg([(205, 206), (255, 203), (282, 250), (274, 292), (254, 287), (254, 255), (240, 230), (208, 230)], [(210, 218), (248, 215), (264, 278)], 0.0, z=1),
    leg([(214, 230), (243, 231), (248, 265), (240, 297), (220, 288)], [(222, 224), (232, 246), (230, 286)], 0.5, z=-1),
    leg([(180, 230), (213, 226), (213, 255), (192, 284), (174, 280), (190, 250)], [(202, 226), (200, 250), (185, 275)], 0.0, z=-1)])
RIGS["frostgiant"] = dict(src=2, full=True, stride=(5, 9), lift=13, bob=6, sway=3.5, pelvis=(110, 225), limbs=[
    swing([(130, 73), (177, 78), (208, 145), (214, 170), (190, 192), (150, 192), (143, 165), (165, 135), (133, 112)], [(148, 158), (178, 184), (172, 110)], 0.0, 2.5, z=2, lag=0.08),
    swing([(22, 175), (70, 180), (72, 215), (70, 247), (33, 247), (18, 200)], [(58, 168), (46, 196), (50, 232)], 0.5, 9, z=2, lag=0.08),
    swing([(83, 72), (133, 72), (136, 145), (118, 202), (93, 150)], [(114, 158), (114, 90)], 0.1, 3.5, z=3, beat=2),
    leg([(62, 242), (98, 246), (95, 278), (77, 285), (78, 312), (43, 312), (34, 285), (48, 262)], [(84, 238), (72, 262), (60, 296)], 0.0),
    leg([(124, 246), (156, 246), (160, 265), (152, 283), (172, 310), (118, 312), (122, 275)], [(138, 238), (138, 265), (142, 296)], 0.5)])
RIGS["kraken"] = dict(RIGS["frostgiant"])
RIGS["wraith"] = dict(stride=(0, 0), lift=0, bob=5, beat=1, sway=2, pelvis=(182, 150), limbs=[
    swing([(52, 105), (118, 105), (128, 165), (122, 250), (52, 250)], [(122, 128), (75, 150)], 0.0, 9, z=1),
    swing([(250, 105), (314, 105), (314, 250), (240, 250), (238, 165)], [(244, 128), (290, 150)], 0.35, 9, z=1),
    swing([(135, 5), (248, 5), (248, 60), (228, 130), (142, 130)], [(185, 140), (185, 60)], 0.15, 4, z=2),
    swing([(124, 185), (250, 185), (262, 280), (98, 280)], [(182, 170), (180, 225), (175, 268)], 0.1, 7, lag=0.18)])
RIGS["lanternfin"] = dict(stride=(0, 0), lift=0, bob=4, beat=1, sway=2, pelvis=(170, 130), limbs=[
    swing([(10, 88), (100, 108), (102, 146), (86, 158), (22, 180)], [(108, 128), (75, 126), (38, 130)], 0.0, 12, lag=0.12),
    swing([(10, 40), (120, 62), (142, 105), (100, 118)], [(135, 100), (60, 60)], 0.3, 7, z=1),
    swing([(82, 172), (150, 172), (140, 212), (86, 216)], [(135, 176), (108, 200)], 0.5, 12, z=1),
    swing([(194, 15), (310, 5), (310, 130), (222, 128), (232, 62), (206, 45), (203, 80), (192, 80)], [(198, 82), (212, 30), (266, 50)], 0.2, 5, z=1, lag=0.12)])


def rot(p, c, deg):
    a = math.radians(deg)
    x, y = p[0] - c[0], p[1] - c[1]
    return np.array([c[0] + x * math.cos(a) - y * math.sin(a), c[1] + x * math.sin(a) + y * math.cos(a)])


def pose(rig, limb, u):
    """New joint positions of a limb at cycle time u, and of the body around it."""
    c = 2 * math.pi
    # sway leans over the standing leg; the body is highest when one foot is lifted
    if rig.get("beat") == 1:
        dy = -rig["bob"] * math.sin(c * (u - 0.1))
    elif rig.get("duty", 0.5) < 0.5:  # a run: highest while both feet are off the ground
        dy = -rig["bob"] * (0.5 + 0.5 * math.cos(2 * c * (u - 0.25 + rig["duty"] / 2)))
    else:
        dy = -rig["bob"] * (0.5 - 0.5 * math.cos(2 * c * u))
    turn = rig["sway"] * math.sin(c * u)

    def body(p):
        return rot(p, rig["pelvis"], turn) + (0, dy)
    if limb is None:
        return body
    j = [np.array(p, float) for p in limb["j"]]
    if limb["kind"] == "swing":
        t = u + limb["phase"]
        out, ang = [body(j[0])], turn + limb.get("bias", 0)
        for i in range(1, len(j)):
            ang_i = ang + limb["deg"] * sum(math.sin(c * (limb["beat"] * t - limb["lag"] * k)) for k in range(i))
            out.append(out[-1] + rot(j[i] - j[i - 1], (0, 0), ang_i))
        return out
    # leg: the foot swings forward through the air, then stands on the ground. There
    # it moves back at one speed, the speed of the body, so in the game it stays put.
    t, duty = (u + limb["phase"]) % 1, rig.get("duty", 0.5)
    if t < 1 - duty:
        p = t / (1 - duty)
        along, up = -math.cos(math.pi * p), math.sin(math.pi * p)
    else:
        along, up = 1 - 2 * (t - 1 + duty) / duty, 0.0
    sx, sy = rig["stride"]
    foot = j[2] + np.array(limb.get("drop", (0, 0))) + (sx * along, sy * along + rig.get("back", 0) - rig["lift"] * up)
    hip = body(j[0])
    a, b = np.linalg.norm(j[1] - j[0]), np.linalg.norm(j[2] - j[1])
    d = np.linalg.norm(foot - hip)
    side = np.sign((j[2] - j[0])[0] * (j[1] - j[0])[1] - (j[2] - j[0])[1] * (j[1] - j[0])[0]) or 1
    reach = min(d, (a + b) * 0.999)
    x = (reach ** 2 + a * a - b * b) / (2 * reach)
    h = math.sqrt(max(0.0, a * a - x * x))
    dirv = (foot - hip) / d
    knee_ik = hip + dirv * x + side * h * np.array([-dirv[1], dirv[0]])
    knee_soft = j[1] + 0.5 * (foot - j[2]) + 0.5 * (hip - j[0])
    return [hip, 0.55 * knee_ik + 0.45 * knee_soft, foot]


def bone_move(P, a, b, a2, b2):
    """Turn and stretch points along bone a->b so that it becomes a2->b2."""
    v, v2 = b - a, b2 - a2
    L, L2 = np.linalg.norm(v), np.linalg.norm(v2)
    e, e2 = v / L, v2 / L2
    n, n2 = np.array([-e[1], e[0]]), np.array([-e2[1], e2[0]])
    q = P - a
    return a2 + np.outer(q @ e * (L2 / L), e2) + np.outer(q @ n, n2)


def bake(name):
    rig = RIGS[name]
    im = np.asarray(Image.open(f"{A}/{name}_{rig.get('src', 0)}.webp").convert("RGBA")).astype(np.float32)
    H, W = im.shape[:2]
    if rig.get("white"):  # background left between the legs
        w = ((im[..., :3].min(-1) > 236) & (im[..., 3] > 128)).astype(np.uint8)
        k, lab, st, _ = cv2.connectedComponentsWithStats(w)
        for i in range(1, k):
            if st[i, 4] > 45 and st[i, 1] > H * 0.33:
                im[cv2.dilate((lab == i).astype(np.uint8), np.ones((3, 3))) > 0] = 0
    im[..., :3] *= im[..., 3:] / 255
    yy, xx = np.mgrid[0:H, 0:W]
    P = np.stack([xx.ravel(), yy.ravel()], 1).astype(float)
    masks = []
    for l in rig["limbs"]:
        m = np.zeros((H, W), np.uint8)
        for p in l["poly"]:
            cv2.fillPoly(m, [np.array(p, np.int32)], 1)
        masks.append(m > 0)

    def owners(limbs):  # the first limb that covers a pixel owns it
        o = np.full((H, W), -1)
        for i in limbs:
            o[masks[i] & (o < 0)] = i
        return o
    every = range(len(masks))
    over = [i for i in every if rig["limbs"][i].get("over")]
    layers = []
    if over:  # a weapon held in front: its own layer, and the legs behind it are painted in
        top = owners(every)
        top_im = im * np.isin(top, over)[..., None]
        rest = [i for i in every if i not in over]
        mine = np.isin(top, over).astype(np.uint8)
        # below the hips nothing but limbs is left, so the blade's own outline goes too
        hidden = (cv2.dilate(mine, np.ones((3, 3))) > 0) | ((cv2.dilate(mine, np.ones((11, 11))) > 0) & (owners(rest) < 0) & (yy > 205))
        rgb = cv2.inpaint(np.clip(im[..., :3], 0, 255).astype(np.uint8), (hidden | (im[..., 3] < 200)).astype(np.uint8), 5, cv2.INPAINT_TELEA)
        base = im * ~hidden[..., None]
        fill = hidden & (owners(rest) >= 0)
        base[fill] = np.concatenate([rgb[fill], np.full((fill.sum(), 1), 255)], 1)
        layers = [(base, owners(rest), 0), (top_im, top, 50)]
    else:
        layers = [(im, owners(every), 0)]

    parts = []
    for img, owner, ztop in layers:
        zmap = np.full((H, W), ztop, np.float32)
        for i in every:
            zmap[owner == i] += rig["limbs"][i]["z"]
        big = np.clip(cv2.resize(img, (W * UP, H * UP), interpolation=cv2.INTER_CUBIC), 0, 255)
        keep = big[..., 3].ravel() > 8
        zb = cv2.resize(zmap, (W * UP, H * UP), interpolation=cv2.INTER_NEAREST).ravel()[keep]
        parts.append((img[..., 3] / 255, owner, keep, big.reshape(-1, 4)[keep], zb))
    rgba = np.concatenate([p[3] for p in parts])
    order = np.argsort(np.concatenate([p[4] for p in parts]) + 100 * (rgba[:, 3] > 150), kind="stable")  # soft edges never cover solid paint
    pad = 24
    frames = []
    for f in range(N):
        u = f / N
        body = pose(rig, None, u)
        o, ex, ey = body((0, 0)), body((1, 0)), body((0, 1))
        xs, ys = [], []
        for alpha, owner, keep, _, _ in parts:
            D = (o + np.outer(P[:, 0], ex - o) + np.outer(P[:, 1], ey - o)) - P
            for i, l in enumerate(rig["limbs"]):
                s = (owner == i).ravel()
                if not s.any():
                    continue
                q, new = P[s], pose(rig, l, u)
                j = [np.array(p, float) for p in l["j"]]
                tot, acc = 0, 0
                for a, b, a2, b2 in zip(j, j[1:], new, new[1:]):
                    t = np.clip((q - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)[:, None]
                    w = 1 / (np.linalg.norm(q - (a + t * (b - a)), axis=1)[:, None] + 3) ** 4
                    acc, tot = acc + w * bone_move(q, a, b, a2, b2), tot + w
                res = acc / tot
                if l["kind"] == "leg":  # the foot stays flat: past the ankle it only shifts
                    ax = j[2] - j[1]
                    past = np.clip((q - j[2]) @ (ax / np.linalg.norm(ax)) / 10 + 0.6, 0, 1)[:, None]
                    res = res * (1 - past) + (q + (new[2] - j[2])) * past
                D[s] = res - q
            D = D.reshape(H, W, 2).astype(np.float32)
            wa = cv2.GaussianBlur(alpha, (0, 0), 4) + 1e-4
            D = np.stack([cv2.GaussianBlur(D[..., k] * alpha, (0, 0), 4) / wa for k in (0, 1)], -1)
            Db = cv2.resize(D, (W * UP, H * UP), interpolation=cv2.INTER_LINEAR).reshape(-1, 2)[keep]
            gy, gx = np.divmod(np.flatnonzero(keep), W * UP)
            xs.append(np.round(((gx + 0.5) / UP + Db[:, 0] + pad) * OUT - 0.5).astype(int))
            ys.append(np.round(((gy + 0.5) / UP + Db[:, 1] + pad) * OUT - 0.5).astype(int))
        cw, ch = (W + 2 * pad) * OUT, (H + 2 * pad) * OUT
        x, y = np.clip(np.concatenate(xs), 0, cw - 1), np.clip(np.concatenate(ys), 0, ch - 1)
        dst = np.zeros((ch, cw, 4), np.float32)
        dst[y[order], x[order]] = rgba[order]
        hole = (dst[..., 3] < 8) & (cv2.morphologyEx((dst[..., 3] > 128).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5))) > 0)
        if hole.any():
            fill = cv2.dilate(dst, np.ones((3, 3)))
            dst[hole] = fill[hole]
        frames.append(cv2.resize(dst, (W + 2 * pad, H + 2 * pad), interpolation=cv2.INTER_AREA))
    # one crop for all frames, so the body does not jump; same height as the source
    a = np.max([f[..., 3] for f in frames], 0) > 10
    ys, xs = np.flatnonzero(a.any(1)), np.flatnonzero(a.any(0))
    if rig.get("full"):  # same canvas as the other frames of this enemy (raised hammer)
        ys, xs = np.array([pad + 6, pad + H - 7]), np.array([pad + 6, pad + W - 7])
    for i, f in enumerate(frames):
        f = f[max(0, ys[0] - 6):ys[-1] + 7, max(0, xs[0] - 6):xs[-1] + 7]
        al = f[..., 3:]
        rgb = np.where(al > 0, f[..., :3] * 255 / np.maximum(al, 1), 0)
        out = Image.fromarray(np.clip(np.concatenate([rgb, al], -1), 0, 255).astype(np.uint8), "RGBA")
        save(drop_debris(out) if over else out, f"{name}_{FIRST + i}", 86)
    return f.shape[0]


if __name__ == "__main__":
    for name in sys.argv[1:] or RIGS:
        height = bake(name)
        rig = RIGS[name]
        print(name, "stride", round(2 * math.hypot(*rig["stride"]) / rig.get("duty", 0.5) / height, 2), flush=True)

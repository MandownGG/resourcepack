"""Build the 1.8.9 Giltwood Staff resource pack. Requires NumPy and Pillow.

The cube's lines are real quads. 1.8 models cannot move, so every pair of poses has its own
quads, and a small "gate" sprite shows them on those two ticks only. A line is a flat quad
in one of the 21 plane orientations a 1.8 element can take. Its texture is a 45-degree band.
Stretching the band over the quad gives a straight line of constant width at any slope. On
the pair's second tick the band sits a little to one side, which carries the line to the
next pose. The core's fill is a stack of exact cube cross-sections behind the core's lines.
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

MC = Path(__file__).resolve().parents[1] / "bard-staff/assets/minecraft"
CIT = MC / "mcpatcher/cit/mandown"
TEX = "blocks/mandown/"
TEXTURES = MC / "textures" / TEX
MODELS = MC / "models/item"
PALETTES = Path(__file__).resolve().parent / "gem-palettes"
# The server selects states by MandownStaffGem on a golden hoe; carrier items keep their vanilla models.
EFFECTS = ("idle", "speed", "strength", "resistance", "regeneration", "jump_boost", "fire_resistance", "levitation", "invisibility")
FRAMES, SLOT = 64, 4           # poses per third of a turn, and poses that share one set of quads
CENTER = np.array([8.0, 22.7, 8.0])
CONTACT_Y = 19.8875            # top of the gold pin, unchanged from the voxel build
EDGE, CORE_EDGE = 3.15, 2.07   # model units
WIDTH, CORE_WIDTH = 0.26, 0.20 # line widths
TILE, BAND = 32, 0.12          # gate tile size, band half-width in tile UV
STEPS = (0.02, 0.06)           # sideways band travel per tick in tile UV, one tile column each
DEPTH = 0.12                   # largest distance between a line and the quad that shows it
PULSE, WAVE = 16, 3.0          # transition loop in ticks, and its wavelength in model units
PLATES, CELL, CORE_SPAN = 16, 16, 3.6  # core fill: planes per axis, texels per plane side, model units
LIGHT = np.array([-0.48, 0.75, 0.45])

# Orthonormal rows map cube coordinates into staff coordinates. Body diagonal becomes +Y.
BASIS = np.array([[1, -1, 0], [1, 1, 1], [-1, -1, 2]], dtype=float)
BASIS /= np.linalg.norm(BASIS, axis=1)[:, None]


def turn(axis, degrees):
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    i, j = [(1, 2), (2, 0), (0, 1)][axis]
    m = np.eye(3)
    m[i, i] = m[j, j] = c
    m[i, j], m[j, i] = -s, s
    return m


def pose(frame):
    return turn(1, 120 * frame / FRAMES) @ BASIS


# Every plane a 1.8 element can lie in: thin axis, rotation axis, angle, rotation, normal.
PLANES = []
for thin in range(3):
    for axis in range(3):
        for angle in (0, 22.5, -22.5, 45, -45):
            if axis != thin:
                r = turn(axis, angle)
                if not any(abs(abs(r[:, thin] @ p[4]) - 1) < 1e-9 for p in PLANES):
                    PLANES.append((thin, axis, angle, r, r[:, thin]))
assert len(PLANES) == 21
# In-plane axes (U, V) per thin axis, the front and back face, and whether V falls as the axis rises.
FACES = {0: (2, 1, "west", "east", True), 1: (0, 2, "up", "down", False), 2: (0, 1, "south", "north", True)}
WORST = [0.0]  # largest in-plane distance between a band and its true line, model units
SPIN = np.cross([0, math.radians(120 / FRAMES), 0], np.eye(3)).T  # movement per tick = SPIN @ offset from the axis


def ribbon(a, b, width, least, crossed, texture, out):
    """Append the quads that draw the segment a-b. texture(point) names a piece's sprite and tile row."""
    d = (b - a) / np.linalg.norm(b - a)
    length = np.linalg.norm(b - a)

    def drift(normal):  # how far the turning line leaves a fixed plane during the group's ticks
        return (SLOT - 1) / 2 * max(abs(normal @ SPIN @ (a - CENTER)), abs(normal @ SPIN @ (b - CENTER)))
    ranked = sorted(PLANES, key=lambda p: length * abs(p[4] @ d) / 4 + drift(p[4]))
    chosen = ranked[:1]
    if crossed:  # a second plane keeps the line visible when the first is seen edge-on
        chosen.append(next(p for p in ranked[1:] if abs(p[4] @ ranked[0][4]) < 0.9))
    pad = width / 2 + 0.05  # room for the band's sideways travel
    for thin, axis, angle, r, normal in chosen:
        pieces = max(least, math.ceil(length * abs(normal @ d) / (2 * DEPTH)))

        def extents(count):  # half the UV rectangle one piece needs; it must stay inside the tile
            step = r.T @ ((b - a) / count + d * width * 0.7)
            du, dv = abs(step[FACES[thin][0]]), abs(step[FACES[thin][1]])
            return (du * dv + 2 * pad * max(du, dv)) * BAND / (width * math.hypot(du, dv))
        while extents(pieces) > 0.5:
            pieces += 1
        for n in range(pieces):
            p, q = a + (b - a) * n / pieces - d * width * 0.35, a + (b - a) * (n + 1) / pieces + d * width * 0.35
            mid = (p + q) / 2
            lp, lq = r.T @ (p - mid), r.T @ (q - mid)
            iu, iv, front, back, falls = FACES[thin]
            du, dv = abs(lq[iu] - lp[iu]), abs(lq[iv] - lp[iv])
            run = math.hypot(du, dv)
            hu, hv = (du + 2 * pad) * dv * BAND / (width * run), (dv + 2 * pad) * du * BAND / (width * run)
            assert max(hu, hv) <= 0.5
            rising = (lq[iu] - lp[iu]) * (lq[iv] - lp[iv]) >= 0
            # Tile UV grows by `across` per model unit to one side of the line. The line moves that way or the other.
            across = np.array([dv, -du if rising else du]) * 2 * BAND / (width * run)
            moved = r.T @ (SPIN @ (mid - CENTER))
            travel = across @ [moved[iu], moved[iv]]
            column = min(range(len(STEPS)), key=lambda j: abs(abs(travel) - STEPS[j]))
            sprite, row = texture(mid)
            if travel < 0:  # turn the tile half round: same line, opposite travel
                hu, hv = -hu, -hv
            if not rising:
                hv = -hv
            lo, hi = mid.copy(), mid.copy()
            lo[iu] -= du / 2 + pad; hi[iu] += du / 2 + pad
            lo[iv] -= dv / 2 + pad; hi[iv] += dv / 2 + pad
            u0, u1 = 8 * (column + 0.5 - hu), 8 * (column + 0.5 + hu)
            v0, v1 = 8 * (row + 0.5 - hv), 8 * (row + 0.5 + hv)  # v0 belongs to the low end of the V axis
            if falls:
                v0, v1 = v1, v0
            rear = [u0, v1, u1, v0] if thin == 1 else [u1, v0, u0, v1]
            part = {"from": lo.round(4).tolist(), "to": hi.round(4).tolist(), "shade": False,
                    "faces": {front: {"uv": [round(x, 4) for x in (u0, v0, u1, v1)], "texture": sprite},
                              back: {"uv": [round(x, 4) for x in rear], "texture": sprite}}}
            # Self-check with the finished UVs: on every tick of the group the band must lie on the turned line.
            for tick in range(SLOT):
                ahead = tick - (SLOT - 1) / 2
                for end in (p, q, mid):
                    at = r.T @ (CENTER + turn(1, 120 * ahead / FRAMES) @ (end - CENTER) - mid)
                    fu, fv = (at[iu] - lo[iu] + mid[iu]) / (hi[iu] - lo[iu]), (at[iv] - lo[iv] + mid[iv]) / (hi[iv] - lo[iv])
                    off = (u0 + (u1 - u0) * fu) / 8 - column - ((v1 if falls else v0) + ((v0 - v1) if falls else (v1 - v0)) * fv) / 8 + row
                    WORST[0] = max(WORST[0], abs(off - STEPS[column] * ahead) * width / (2 * BAND))
            if angle:
                part["rotation"] = {"axis": "xyz"[axis], "origin": mid.round(4).tolist(), "angle": angle}
            out.append(part)


def cube_edges(half):
    corners = [np.array([x, y, z]) * half for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    return [(p, q) for i, p in enumerate(corners) for q in corners[i+1:] if np.count_nonzero(p != q) == 1]


def lines(slot):
    """Quads for one pair of poses. The sprite names a set (e inside the pulse, w outside) and the pair."""
    out, rotation = [], pose(slot * SLOT + (SLOT - 1) / 2)

    def texture(point):
        mid = point - CENTER
        inside = (slot * SLOT % PULSE / PULSE - np.linalg.norm(mid) / WAVE) % 1 < 0.5
        return f"#{'e' if inside else 'w'}{slot}", int(0.52 + mid / 3 @ LIGHT * 0.63 < 0.5)

    # The outer frame gets at least two pieces per edge so the pulse and the highlight can cross it.
    for half, width, least, crossed in ((EDGE / 2, WIDTH, 2, True), (CORE_EDGE / 2, CORE_WIDTH, 1, True)):
        for p, q in cube_edges(half):
            ribbon(CENTER + rotation @ p, CENTER + rotation @ q, width, least, crossed, texture, out)
    return out


def plate(frame, axis, index):
    """The core's cross-section on one plane, as palette indices. Opposite faces share a tone, so plates pair up."""
    def centres(count):
        half = (np.arange(count // 2) + 0.5) * (CORE_SPAN / count)
        return np.concatenate((-half[::-1], half))  # exactly symmetric
    side = centres(CELL)
    # Rows and columns follow the face UV: west U=+Z V=-Y, up U=+X V=+Z, south U=+X V=-Y.
    rows, cols = np.meshgrid(side[::-1] if axis != 1 else side, side, indexing="ij")
    point = np.zeros((CELL, CELL, 3))
    point[..., axis] = centres(PLATES)[index]
    point[..., (1, 2, 1)[axis]] = rows
    point[..., (2, 0, 0)[axis]] = cols
    rotation = pose(frame)
    local = np.abs(point @ rotation)
    solid = local.max(axis=-1) < CORE_EDGE / 2 - 0.09  # the stepped rim stays under the core's lines
    tone = np.abs(LIGHT @ rotation)[local.argmax(axis=-1)]
    return np.where(solid, 1 + 126 * np.clip(0.15 + 0.8 * tone, 0, 1), 0).astype(np.uint8)


def add_core(model, columns, du):
    for axis in range(3):
        for index in range(PLATES):
            mirrored = index >= PLATES // 2
            slot = axis * PLATES // 2 + (PLATES - 1 - index if mirrored else index)
            u, v = slot % columns * du, slot // columns * du
            uv = [u+du, v+du, u, v] if mirrored else [u, v, u+du, v+du]
            back = [uv[0], uv[3], uv[2], uv[1]] if axis == 1 else [uv[2], uv[1], uv[0], uv[3]]
            a, b = (("west", "east"), ("up", "down"), ("south", "north"))[axis]
            lo, hi = CENTER - CORE_SPAN/2, CENTER + CORE_SPAN/2
            lo[axis] = hi[axis] = lo[axis] + (index + 0.5) * CORE_SPAN/PLATES
            model["elements"].append({"from": lo.tolist(), "to": hi.tolist(), "shade": False,
                "faces": {a: {"uv": uv, "texture": "#core"}, b: {"uv": back, "texture": "#core"}}})


def staff_art(contact_y):
    # Wide tone changes like the reference's blade bevels and dark mount sidewalls.
    ramps = {
        "gold": ["392B32","674027","946036","BB8540","D7AA59","ECD187","FFF0B0","FFF6D5"],
        "bronze": ["26212A","392C31","4D3633","735045","936955","B8916C","CBAD86","ECD8AD"],
        "wine": ["291926","452033","70283B","933446","B34850","D06361","E58A77","F2ADA0"],
        "teal": ["153039","1B4850","215E64","307679","4D9690","75B7AB","B0D8C9","DDFFEE"],
        "bark": ["271F27","392B30","4B3735","61483F","7A5A49","977958","B49670","CCAF83"],
        "shadow_gold": ["5A3F12","6E4E17","7C5A1C","8A6420","A1752A","B8862E","CC9A3E","DDAE52"],
    }
    palette = Image.new("RGB",(32,32))
    pp = ImageDraw.Draw(palette)
    for row, colors in enumerate(ramps.values()):
        for k, color in enumerate(colors):
            pp.rectangle((k*4,row*4,k*4+3,row*4+3),fill="#"+color)
    el = []
    def block(x,y,w,h,d,mat,tone=4,angle=0,z=8,wood=False,inner_face=None,inner_tone=0):
        lo=[x-w/2,y-h/2,z-d/2]; hi=[x+w/2,y+h/2,z+d/2]
        faces={}
        shifts={"south":0,"north":-1,"west":0,"east":-2,"up":1,"down":-2}
        for i,(face,shift) in enumerate(shifts.items()):
            face_mat,value=("shadow_gold",inner_tone) if face==inner_face else (mat,tone+shift)
            u=2*max(0,min(7,value))+.5; v=2*list(ramps).index(face_mat)+.5
            uv=[u,v,u+1,v+1]; tex="#metal"
            if wood and i<4:
                u=i*4+.25
                uv=[u, (16-hi[1])*0.49, u+3.5, (16-lo[1])*0.49]; tex="#timber"
            faces[face]={"uv":[round(a,4) for a in uv],"texture":tex}
        part={"from":[round(a,4) for a in lo],"to":[round(a,4) for a in hi],"faces":faces}
        if angle:
            assert angle in (-45,-22.5,22.5,45)
            part["rotation"]={"axis":"z","origin":[round(x,4),round(y,4),z],"angle":angle}
        el.append(part)

    # Walk the cutting edge. Each segment has a dark forged spine, raised gold face,
    # and narrow pale inner bevel. Small depth offsets separate overlapping mitres.
    x,y=13.95,26.0
    links=[(135,2.2,.47,6),(157.5,4.2,1.12,5),(180,3.3,1.88,5),
           (225,4.05,2.68,4),(247.5,3.5,3.10,4),(292.5,3.3,3.00,3),
           (315,3.9,2.50,3),(0,4.1,1.94,4),(22.5,3.6,1.15,5),(45,1.65,.48,6)]
    for i,(heading,length,width,tone) in enumerate(links):
        dx,dy=math.cos(math.radians(heading)),math.sin(math.radians(heading))
        cx,cy=x+dx*length/2,y+dy*length/2
        vertical=round(heading/90)%2
        angle=heading-round(heading/90)*90
        inner_face=("west" if dy>0 else "east") if vertical else ("down" if dx<0 else "up")
        # One warm deep gold per link on the whole concave rim, darkest in the deepest part of the curve.
        # Neighbouring links differ by one tone at most, so the rim reads as one surface in shadow.
        deep=(5,4,3,2,2,2,3,4,5,5)[i]
        for breadth,offset,depth,material,value,inner_tone in (
            (1,0, .75+.45*width,"bronze",3 if i in (3,4,5) else 4,deep),
            (.79,.045,.93+.45*width,"gold",tone,deep),
            (.30,.285,1.03+.45*width,"gold",min(7,tone+1),deep)):
            along=length+min(1.48,width*.47)
            w,h=(breadth*width,along) if vertical else (along,breadth*width)
            # The concave rim keeps the original bronze faces: Cody chose them over a recoloured gold.
            block(cx-dy*offset*width,cy+dx*offset*width,w,h,depth+.014*i,material,value,angle)
        # Wind down the lower-left bar to the heel. Clear the spine in width and the bevel in depth.
        turns=()
        if i==5:
            turns=((.34,.20,3),(.65,.22,4))
        elif i==6:
            turns=((.25,.21,4),(.51,.19,3),(.75,.25,5))
        for spot,band,value in turns:
            w,h=(width+.08,band) if vertical else (band,width+.08)
            block(x+dx*length*spot,y+dy*length*spot,w,h,1.11+.45*width+.014*i,"wine",value,angle)
        x+=dx*length; y+=dy*length

    # The post seats directly in the crescent and meets the cube's lowest corner.
    block(7.8,16.05,2.65,2.6,2.65,"bronze",3,45)
    block(7.8,16.05,1.9,1.9,2.86,"gold",4,45)
    block(7.8,16.05,.82,.82,2.97,"teal",4,45)
    # Sink the heel of the forging into the crest. Its upper facets meet the pin.
    block(8,18.23,1.54,.38,1.14,"bronze",4)
    block(8,18.34,1.13,1.13,.94,"gold",4,45)
    # No pin: the cube floats clear of the crescent.

    # A dogleg above and below the grip, with a projecting knot and a peeled stave.
    for x,y,w,h,d,angle in ((7.84,11.93,2.0,6.55,1.84,0),(8.21,8.15,2.12,2.32,2.0,22.5),
                               (8.68,4.25,2.14,6.31,1.96,0),(8.65,-.64,1.92,3.64,1.78,0),
                               (8.04,-3.62,1.87,3.36,1.67,-22.5),(7.45,-8.68,1.78,7.42,1.62,0)):
        block(x,y,w,h,d,"bark",3,angle,wood=True)
    # Split the final 1.60 units along the grain. The long bark tongue keeps the original tip.
    shoulder, tip_y = -12.39, -13.99
    for x,z,w,d,length,material,weathered in (
        (6.86,8,.60,1.62,1.60,3,True),(7.75,7.58,1.18,.78,.60,4,True),
        (8.07,8.39,.54,.84,1.04,5,False),(7.45,8.40,.70,.82,.34,6,False)):
        block(x,shoulder-length/2,w,length,d,"bark",material,z=z,wood=weathered)
    assert min(part["from"][1] for part in el) == tip_y
    block(6.96,9.12,.77,2.32,.84,"bark",3,22.5,z=8.35)
    block(6.57,10.29,.61,.42,.65,"bark",6,22.5,z=8.35)
    # The exposed pale strip narrows into the dark check at its foot.
    block(7.40,11.75,.46,2.75,.14,"bark",5,z=8.94)
    block(7.54,10.10,.21,.92,.12,"bark",2,-22.5,z=8.95)
    block(8.25,-5.79,.34,2.08,.18,"bark",5,-22.5,z=8.79)
    block(7.80,-6.83,.18,.71,.15,"bark",6,z=8.84)
    block(7.67,12.48,.82,.23,.15,"bronze",3,-22.5,z=9.05)
    # The loose end slips off the last turn, bends under its weight, then forks.
    block(3.26,16.44,.50,1.55,.38,"wine",4,-22.5,z=8.92)
    block(2.99,14.50,.37,2.70,.35,"wine",3,z=8.92)
    block(3.36,14.93,.28,1.85,.29,"wine",4,22.5,z=8.98)

    # Hand-placed longitudinal grain. Dark forked checks and pale torn cambium
    # occupy different parts of the shaft instead of repeating across the grip.
    timber=Image.new("RGB",(32,32)); pen=ImageDraw.Draw(timber)
    wood=["#"+c for c in ramps["bark"]]
    for side in range(4):
        ox=8*side
        for col,tone in enumerate((2,3,4,4,3,3,2,1)):
            pen.line((ox+col,0,ox+col,31),fill=wood[max(1,tone-(side in (1,3)))])
        for start,run,base in ((1,6,3),(10,7,5),(21,8,2)):
            col=1+(base+side)%5
            pen.line((ox+col,start,ox+col,start+run//2,ox+col-1,start+run//2+1,ox+col-1,start+run),fill=wood[1])
        pen.line((ox+4,2+side,ox+4,5+side,ox+3,6+side,ox+3,8+side),fill=wood[6])
        pen.line((ox+2,22-side,ox+2,25-side),fill=wood[5])
        pen.line((ox+5,16,ox+4,17,ox+4,20),fill=wood[0])
    display={k:dict(rotation=r,translation=t,scale=[s]*3) for k,(r,t,s) in {
        "thirdperson":([0,90,-80],[0,1.25,-1.5],.61),"firstperson":([0,-135,0],[0,4.5,1],.75),
        "gui":([0,0,45],[.5,-1,0],.59),"ground":([0,0,-45],[0,2.5,0],.5),
        "fixed":([0,0,-45],[0,0,0],.6)}.items()}
    assert all(-16 <= a <= 32 for e in el for key in ("from","to") for a in e[key])
    return {"textures":{"particle":TEX+"giltwood_metal","metal":TEX+"giltwood_metal","timber":TEX+"giltwood_timber"},
            "elements":el,"display":display},{"giltwood_metal":palette,"giltwood_timber":timber}


def palette(effect):
    name = "default" if effect == "idle" else effect
    with Image.open(PALETTES / f"{name}.png") as sprite:
        sample = sprite.convert("RGB")
        dark, body, light, bright = [sample.getpixel(p) for p in ((0,0),(2,2),(4,3),(4,4))]
    if effect == "levitation":
        dark, body, light, bright = (61,50,101),(153,133,218),(213,193,255),(249,242,255)
    return np.vstack(([0,0,0], np.linspace(dark,body,127), np.linspace(body,light,76),
                      np.linspace(light,bright,53)[1:])).round().astype(np.uint8).tobytes()


def write_json(path, obj):
    path.write_text(json.dumps(obj,separators=(",",":"))+"\n",encoding="ascii")


def mesh_texture(effect):
    colors = np.frombuffer(palette(effect), dtype=np.uint8).reshape(-1,3)
    image = Image.new("RGBA", (64,64))
    draw = ImageDraw.Draw(image)
    for row, (edge, core) in enumerate(((250,108),(213,77),(173,39),(192,58))):
        y = 16*row
        def color(index):
            return tuple(map(int, colors[index])) + (255,)
        draw.rectangle((0,y,15,y+15), outline=color(edge), width=2)
        draw.rectangle((16,y,31,y+15), fill=color(core))
    return image


def gate(effect, slot):
    """One pair's gate sprite: blank, then the band on each of its ticks. Rows are tones, columns are travel."""
    colors = np.frombuffer(palette(effect), dtype=np.uint8).reshape(-1, 3)
    u = (np.arange(TILE) + 0.5) / TILE
    image = np.zeros((SLOT + 1, 2 * TILE, 2 * TILE, 4), np.uint8)
    for tick in range(SLOT):
        for row, color in enumerate((240, 180)):
            for column, step in enumerate(STEPS):
                band = np.abs(u[None, :] - u[:, None] - step * (tick - (SLOT - 1) / 2)) <= BAND
                image[1 + tick, row*TILE:(row+1)*TILE, column*TILE:(column+1)*TILE][band] = (*colors[color], 255)
    order = [1 + tick % SLOT if tick // SLOT == slot else 0 for tick in range(FRAMES)]
    return Image.fromarray(image.reshape(-1, 2 * TILE, 4)), {"animation": {"frametime": 1, "frames": order}}


def main():
    assert np.allclose(pose(FRAMES) @ np.ones(3), pose(0) @ np.ones(3))
    for k in range(FRAMES):
        assert np.allclose(pose(k) @ np.ones(3), [0, math.sqrt(3), 0])
    stored = [(a, i) for a in range(3) for i in range(PLATES // 2)]
    columns = math.ceil(math.sqrt(len(stored)))
    side = math.ceil(columns * CELL / 16) * 16
    strip = Image.new("L", (side, side * FRAMES))
    for k in range(FRAMES):
        for slot, (a, i) in enumerate(stored):
            tile = plate(k, a, i)
            assert np.array_equal(tile, plate(k, a, PLATES - 1 - i)[::-1, ::-1])
            strip.paste(Image.fromarray(tile), (slot % columns * CELL, k*side + slot//columns*CELL))
    model, artwork = staff_art(CONTACT_Y)
    # Bake two little cubes inside the solid bolster. The optional renderer moves
    # their twelve textured faces into place. The pack-only client sees the lines.
    # In the released renderer (.25,.25,.25) spans 2.8125 vertical model units.
    # Sliding the templates along that diagonal adjusts height in existing clients.
    mesh_center = np.array([8.,16.,8.]) + (CENTER[1] - 23.6) * .25 / 2.8125
    for half, u in ((.25,0),(.171875,4)):
        faces={}
        for face,row in zip(("up","south","east","down","north","west"),(0,1,2,2,3,1)):
            faces[face]={"texture":"#mesh","uv":[u,4*row,u+4,4*row+4]}
        model["elements"].append({"from":(mesh_center-half).tolist(),"to":(mesh_center+half).tolist(),
                                  "shade":False,"faces":faces})
    before = len(model["elements"])
    add_core(model, columns, 16 * CELL / side)
    for slot in range(FRAMES // SLOT):
        model["elements"].extend(lines(slot))
    CIT.mkdir(parents=True,exist_ok=True)
    for name, im in artwork.items():
        im.save(TEXTURES / (name+".png"))

    def textures(inner, outer, fill):
        # The sprite names end in a digit. The optional renderer finds the cube's quads by that.
        chosen = {"mesh":TEX+"giltwood_mesh_"+fill, "core":TEX+f"giltwood_{fill}_0"}
        for key, effect in (("e", inner), ("w", outer)):
            for slot in range(FRAMES // SLOT):
                chosen[f"{key}{slot}"] = TEX+f"giltwood_{effect}_{slot + 1}"
        return chosen

    common = "mandown_giltwood"
    model["textures"].update(textures("idle", "idle", "idle"))
    write_json(MODELS / (common+".json"),model)
    match = "type=item\nitems=minecraft:golden_hoe\nnbt.MandownCustomItem=BARD_STAFF\n"

    def rule(state, weight):
        gem = "" if state == "idle" else f"nbt.MandownStaffGem={state}\n"
        (CIT / ("giltwood_"+state+".properties")).write_text(
            match+gem+f"model=giltwood_{state}\nweight={weight}\n",encoding="ascii")

    for old in TEXTURES.glob("giltwood_*_*[0-9].png*"):
        old.unlink()
    for effect in EFFECTS:
        mesh_texture(effect).save(TEXTURES / ("giltwood_mesh_"+effect+".png"))
        # Identical frame order and timing keep the spin in phase when the gem changes.
        image = strip.copy()
        image.putpalette(palette(effect))
        image.save(TEXTURES / f"giltwood_{effect}_0.png",transparency=0)
        write_json(TEXTURES / f"giltwood_{effect}_0.png.mcmeta",{"animation":{"frametime":1}})
        for slot in range(FRAMES // SLOT):
            image, meta = gate(effect, slot)
            image.save(TEXTURES / f"giltwood_{effect}_{slot + 1}.png")
            write_json(TEXTURES / f"giltwood_{effect}_{slot + 1}.png.mcmeta", meta)
        # Self-contained wrapper: overriding a carrier's vanilla model would turn that real item into the staff.
        write_json(CIT / ("giltwood_"+effect+".json"),{"parent":"item/"+common,"textures":textures(effect, effect, effect)})
        rule(effect, 100 if effect == "idle" else 110)
        if effect != "idle":
            # The new colour leaves the core in waves. The core already has the colour the cube ends in.
            for state, inner, outer in ((effect+"_in", effect, "idle"), (effect+"_out", "idle", effect)):
                write_json(CIT / ("giltwood_"+state+".json"),
                           {"parent":"item/"+common,"textures":textures(inner, outer, inner)})
                rule(state, 110)
    assert WORST[0] < 0.09, WORST
    texels = len(EFFECTS) * (FRAMES // SLOT * (SLOT + 1) * (2 * TILE) ** 2 + FRAMES * side ** 2)
    upload = len(EFFECTS) * ((SLOT + 1) * (2 * TILE) ** 2 // SLOT + side ** 2)  # a gate uploads only when its frame changes
    print(f"{texels/1e6:.2f}M animated texels, {upload/1e3:.0f}K uploaded per tick")
    print(f"{3*len(EFFECTS)-2} states, bands within {WORST[0]:.3f} of their lines, {2*(len(model['elements'])-before)} cube quads, "
          f"{side}px core sheet, {FRAMES} poses")


if __name__ == "__main__":
    main()

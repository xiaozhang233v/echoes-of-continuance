"""Build the two Outer Lab ceiling and floor kits at native pixel resolution."""

import argparse
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter


ROOT = Path(__file__).resolve().parents[2]


WIDTH = 1600
STRUCT_W, DAMAGE_W = 160, 224
TILE_H = 401
PLENUM_Y, CUT_Y = 232, 348


def color(hex_rgb):
    return np.array(tuple(bytes.fromhex(hex_rgb.lstrip("#"))), dtype=float)


OUTLINE = color("2a3035")
RECESS = color("4e5458")
FACE = color("a3a7ab")
HIGHLIGHT = color("c6cacd")
SHADOW = color("767b80")
INSET = color("93979b")
INSET_HI = color("b8bcc0")


class Canvas:
    """Draw one panel band at native resolution."""

    def __init__(self, height, width=WIDTH):
        self.rgb = np.empty((height, width, 3))
        self.rgb[:] = RECESS

    def rect(self, x, y, w, h, rgb):
        self.rgb[max(0, y):max(0, y+h), max(0, x):max(0, x+w)] = rgb

    def panel(self, x, y, w, h, *, inset=False, chamfer=2):
        base, hi = (INSET, INSET_HI) if inset else (FACE, HIGHLIGHT)
        self.rect(x, y, w, h, OUTLINE)
        self.rect(x+1, y+1, w-2, h-2, base)
        self.rect(x+1, y+1, w-2, 1, hi)
        self.rect(x+1, y+1, 1, h-2, hi)
        self.rect(x+1, y+h-2, w-2, 1, SHADOW)
        self.rect(x+w-2, y+1, 1, h-2, SHADOW)
        for i in range(chamfer):
            for xx in (x+i, x+w-1-i):
                self.rect(xx, y, 1, chamfer-i, OUTLINE)
                self.rect(xx, y+h-chamfer+i, 1, chamfer-i, OUTLINE)
        if w > 60 and h > 30:
            for bx in (x+2, x+w-8):
                for by in (y+4, y+h-10):
                    self.rect(bx, by, 6, 6, OUTLINE)
                    self.rect(bx+1, by+1, 4, 4, hi)
                    self.rect(bx+2, by+2, 2, 2, SHADOW)

    def cable(self, y, span, sag):
        for x0 in range(0, WIDTH, span):
            # Each clamp crosses the end of its span, including the tile seam.
            for cx in (x0+span-4, x0+span-4-WIDTH):
                self.rect(cx, y-3, 5, 7, INSET_HI)
                self.rect(cx, y-3, 5, 1, OUTLINE)
                self.rect(cx, y+3, 5, 1, OUTLINE)
        cable_shadow = color("22272b")
        for x in range(WIDTH):
            t = (x % span) / span
            cy = round(y + sag * 4 * t * (1-t))
            self.rect(x, cy, 1, 2, OUTLINE)
            self.rect(x, cy+3, 1, 1, cable_shadow)

    def finish(self, seed, shade_height=None):
        height = len(self.rgb)
        # The visible floor base had 48 rows in the mockup. Continue its last
        # shade down the extended posts instead of stretching the top highlight.
        shaded = min(shade_height or height, height)
        grad = np.linspace(1.06, 0.93, shaded)
        if shaded < height:
            grad = np.pad(grad, (0, height-shaded), mode="edge")
        light_faces = self.rgb.mean(axis=2) > 120
        self.rgb *= np.where(light_faces, grad[:, None], 1)[:, :, None]
        rng = np.random.default_rng(seed)
        for x in rng.choice(WIDTH, 25, replace=False):
            y = int(rng.integers(0, shaded // 2))
            length = int(rng.integers(4, shaded-y))
            self.rgb[y:y+length, x] *= np.linspace(0.9, 1, length)[:, None]
        return np.clip(self.rgb, 0, 255)


def panel_edges(seed, widths):
    rng = np.random.default_rng(seed)
    edges = [0]
    while edges[-1] < WIDTH:
        width = int(rng.choice(widths))
        end = min(edges[-1] + width, WIDTH)
        if WIDTH-end < min(widths) // 2:
            end = WIDTH
        edges.append(end)
    return edges


def structure_tile(rng):
    # Draw the two adjoining panels beyond the canvas to keep their outer
    # outlines and bolts away from tile edges. Only the interior seam is visible.
    canvas = Canvas(TILE_H - 1, STRUCT_W)

    def panel_row(y, height, chance, lines, gap, allow_vent=False):
        seam = None
        vent = False
        if rng.random() < chance:
            vent = allow_vent and rng.random() < 0.45
            # A 56px vent begins 40px to the right of its seam.
            seam = int(rng.integers(26, STRUCT_W - (100 if vent else 26)))
        edges = [-80] + ([] if seam is None else [seam]) + [STRUCT_W + 80]
        for left, right in zip(edges, edges[1:]):
            canvas.panel(left, y, right - left, height, chamfer=3)
            for offset, ink in lines:
                canvas.rect(left + gap, y + offset, right - left - 2 * gap, 1, ink)
        if vent:
            x = seam + 40
            canvas.panel(x, y + 14, 56, 18, inset=True)
            for dy in range(0, 10, 3):
                canvas.rect(x + 4, y + 18 + dy, 48, 1, HIGHLIGHT)
                canvas.rect(x + 4, y + 19 + dy, 48, 2, SHADOW)

    for y in (-26, 60, 146):
        panel_row(y, 84, 0.6, [(42, SHADOW)], 10)
    panel_row(PLENUM_Y + 8, 84, 0.65, [(42, SHADOW)], 10, allow_vent=True)
    rail = PLENUM_Y + 94
    canvas.rect(0, rail, STRUCT_W, 20, INSET)
    canvas.rect(0, rail, STRUCT_W, 1, OUTLINE)
    canvas.rect(0, rail + 1, STRUCT_W, 1, INSET_HI)
    canvas.rect(0, rail + 19, STRUCT_W, 1, OUTLINE)
    cable = PLENUM_Y + 72
    canvas.rect(0, cable, STRUCT_W, 2, OUTLINE)
    canvas.rect(0, cable + 3, STRUCT_W, 1, color("22272b"))
    if rng.random() < 0.5:
        x = int(rng.integers(20, STRUCT_W - 20))
        canvas.rect(x - 2, cable - 3, 5, 9, OUTLINE)
        canvas.rect(x - 2, cable - 2, 5, 7, INSET_HI)
    panel_row(CUT_Y, 52, 0.6, [(30, SHADOW), (31, HIGHLIGHT)], 6)
    if rng.random() < 0.15:
        x = int(rng.integers(10, STRUCT_W - 50))
        canvas.panel(x, CUT_Y + 10, 40, 14, inset=True)
        for dx in range(6, 22, 5):
            canvas.rect(x + dx, CUT_Y + 16, 1, 1, color("4fc9e0"))

    # Match finish() on each original band, including the cropped upper row.
    grad = np.concatenate((np.tile(np.linspace(1.06, 0.93, 86), 3)[26:],
                           np.linspace(1.06, 0.93, 116), np.linspace(1.06, 0.93, 52)))
    rgb = canvas.rgb
    rgb *= np.where(rgb.mean(axis=2) > 120, grad[:, None], 1)[:, :, None]
    return Image.fromarray(np.concatenate((rgb, rgb[-1:])).astype(np.uint8))


def repeat_bottom(band):
    return np.concatenate((band, band[-1:]))


def floor_front():
    canvas = Canvas(72)
    canvas.rect(0, 0, WIDTH, 4, INSET_HI)
    canvas.rect(0, 4, WIDTH, 1, OUTLINE)
    edges = panel_edges(3, (220, 260, 320))
    for left, right in zip(edges, edges[1:]):
        canvas.panel(left, 6, right-left, 44, chamfer=3)
        canvas.rect(left+8, 28, right-left-16, 1, SHADOW)
    for x in edges[2:-1:3]:
        canvas.panel(x+30, 12, 40, 26, inset=True)
        canvas.rect(x+33, 15, 34, 20, FACE)
        for row in range(0, 18, 3):
            stagger = 2 * ((row // 3) % 2)
            for col in range(stagger+1, 32, 4):
                canvas.rect(x+33+col, 16+row, 2, 2, color("33393f"))
    canvas.panel(0, 50, WIDTH, 22, inset=True, chamfer=0)
    canvas.cable(57, 320, 6)
    return repeat_bottom(canvas.finish(33))


def floor_base():
    canvas = Canvas(240)
    # The post at the wrap boundary straddles both ends of the texture.
    posts = panel_edges(4, (160, 200, 260))[1:-1] + [-6, WIDTH-6]
    for x in posts:
        canvas.panel(x, 0, 12, 240, inset=True, chamfer=0)
    canvas.rect(0, 10, WIDTH, 3, color("3a4147"))
    canvas.rect(0, 10, WIDTH, 1, INSET_HI)
    return canvas.finish(35, shade_height=48)


AMBIENT = np.array([0.50, 0.55, 0.61])
WALL_RAMP = np.array([color(value) for value in (
    "#060708", "#0e0f11", "#1e2226", "#252a2e", "#33393f", "#4a535b", "#6a747c",
)])


def present_ramp(rgb):
    level = rgb.mean(axis=-1) * (len(WALL_RAMP) - 1) / 255
    index = np.minimum(level.astype(int), len(WALL_RAMP) - 2)
    fraction = (level - index)[..., None]
    return 0.88 * ((1 - fraction) * WALL_RAMP[index] + fraction * WALL_RAMP[index + 1])


def ambient_texture(screen):
    # Target image quantization truncates to whole screen RGB values.
    return np.clip(np.rint(np.floor(screen) / AMBIENT), 0, 255).astype(np.uint8)


def draw_drips(pixels, ledges, count, seed, x_start, span):
    rng = np.random.default_rng(seed)
    for _ in range(count):
        x = x_start + int(rng.integers(0, span - 3))
        y = int(rng.choice(ledges)) + int(rng.integers(0, 3))
        length = int(rng.integers(4, 60))
        width = int(rng.choice([1, 1, 2, 2, 3]))
        shade = rng.uniform(0.45, 0.7)
        columns = (x + np.arange(width)) % pixels.shape[1]
        for step in range(min(length, len(pixels) - y)):
            if rng.random() >= 0.08:
                tip_width = width if step < 0.7 * length else 1
                pixels[y + step, columns[:tip_width], :3] *= shade


def draw_tear(pixels, x, y, width, height, rng):
    top = y + 3 + np.clip(np.cumsum(rng.integers(-1, 2, width)), -3, 3)
    bottom = y + height - 3 + np.clip(np.cumsum(rng.integers(-1, 2, width)), -3, 3)
    for column, (a, b) in enumerate(zip(top, bottom), x):
        pixels[a:b, column] = (14, 15, 17, 0)
        pixels[a - 2, column] = (6, 7, 8, 0)
        pixels[a - 1, column] = (92, 101, 109, 0)
        pixels[b, column] = (51, 57, 63, 0)
        for rib in (y + height // 3, y + 2 * height // 3):
            if x + 2 <= column < x + width - 2 and a < rib < b:
                pixels[rib, column] = (30, 34, 38, 0)
    for wire in rng.choice(np.arange(x + 6, x + width - 6), 2, replace=False):
        length = height + int(rng.integers(4, 22))
        phase = rng.uniform(0, 6)
        for step in range(min(length, len(pixels) - y - 4)):
            column = int(wire + 2 * np.sin(step / 4 + phase))
            pixels[y + 4 + step, column:column + 2] = (20, 22, 24, 0)


def draw_vines(pixels, x, y, rng, count, lengths, mask_value=0):
    # The fourth channel carries coverage when the vines are drawn as a decal.
    for _ in range(int(rng.integers(*count))):
        root_x = x + int(rng.integers(-12, 12))
        root_y = y + int(rng.integers(0, 3))
        length = int(rng.integers(*lengths))
        phase = rng.uniform(0, 6)
        for step in range(length):
            row = root_y + step
            column = int(root_x + 2 * np.sin(step / 6 + phase))
            if row < len(pixels):
                pixels[row, column] = (20, 26, 26, mask_value)
            if step % 4 == 1:
                side = column - 4 if (step // 4) % 2 else column + 1
                leaf = (60, 66, 66) if rng.random() < 0.4 else (44, 52, 52)
                pixels[row:row + 4, side:side + 4] = (14, 18, 18, mask_value)
                pixels[row:row + 3, side + 1:side + 3] = (*leaf, mask_value)
                pixels[row:row + 1, side + 1] = (78, 86, 86, mask_value)


def floor_art_rng(word_offset):
    # Floor damage and vines originally shared 32-bit words from seed 78 with
    # the old ceiling. Start each retained detail at its original stream offset.
    rng = np.random.default_rng(78)
    rng.integers(1 << 32, size=word_offset, dtype=np.uint32)
    return rng


def present_floor_and_vines(memory):
    rgb = np.concatenate((memory["floor_front_a"][:-1], memory["floor_base_a"]))
    floor = np.dstack((present_ramp(rgb), np.zeros(rgb.shape[:2])))
    ledges = (5, 20, 50, 60)
    draw_drips(floor[:120], ledges, 260, 6, 120, 1280)
    draw_drips(floor, ledges, 65, 16, 1400, 320)
    draw_tear(floor, 980, 10, 66, 24, floor_art_rng(286))
    for x, y, offset in ((981, 40, 429), (286, 18, 486), (602, 18, 528), (135, 18, 579)):
        rng = floor_art_rng(offset)
        for step in range(int(rng.integers(14, 40))):
            x += int(rng.choice([0, 1, 1]))
            if step % 2:
                y += int(rng.integers(2))
            floor[y, x] = (6, 7, 8, 0)

    vines = np.zeros((64, WIDTH, 4))
    rng = floor_art_rng(637)
    for x in (160, 270, 375, 450, 520, 730, 810, 880, 1025, 1130, 1220, 1300, 1370):
        draw_vines(vines, x, 20, rng, (3, 7), (10, 55), mask_value=1)
    rng = floor_art_rng(1937)
    rng.random(7)  # The seven final leaf shades left the buffered half-word intact.
    for x in (160, 420, 740, 1120, 1340):
        draw_vines(floor, x, 4, rng, (2, 5), (8, 40))
    for x in (68, 1443, 1550):
        draw_vines(vines, x, 20, rng, (3, 7), (10, 55), mask_value=1)
    draw_vines(floor, 1528, 4, floor_art_rng(2600), (2, 5), (8, 40))
    return {
        "floor_front_a": ambient_texture(np.concatenate((floor[:72], floor[71:72]))[..., :3]),
        "floor_base_a": ambient_texture(floor[72:, :, :3]),
        "ceiling_vines_a": np.dstack((ambient_texture(vines[..., :3]), vines[..., 3] * 255)).astype(np.uint8),
    }


def crack_path(rng, x0, x1, y0, y1, amp):
    """Angular zigzag, y for each x in [x0, x1); pinned at both ends."""
    px_, py_ = [x0], [y0]
    while px_[-1] < x1 - 1:
        px_.append(min(x1 - 1, px_[-1] + int(rng.integers(6, 22))))
        py_.append(py_[-1] + rng.normal(0, 0.45) * amp)
    py_[-1] = y1
    # Pull the walk back toward the straight line so it ends where it must.
    t = (np.array(px_) - x0) / max(1, x1 - 1 - x0)
    lin = y0 + (y1 - y0) * t
    # Free inside, pinned only near the ends (no single big arch).
    env = np.clip(np.minimum(t, 1 - t) / 0.12, 0, 1)
    py_ = lin + np.clip(np.array(py_) - lin, -amp, amp) * env
    xs = np.arange(x0, x1)
    return xs, np.round(np.interp(xs, px_, py_)).astype(int)


def draw_crack(px, xs, ys, rng, lo, hi, taper=None):
    for i, (x, y) in enumerate(zip(xs, ys)):
        y = int(np.clip(y, lo, hi))
        if taper is not None and rng.random() < taper[i]:
            continue
        wide = taper is None or taper[i] < 0.3
        prev = int(np.clip(ys[i-1], lo, hi)) if i else y
        a, b = sorted((prev, y))
        px[a:b+1, x, :3] = (6, 7, 8)
        if wide and rng.random() < 0.7:
            extra = int(rng.choice([1, 1, 2, 2, 3]))
            extra = min(extra, hi + 2 - b)
            px[a:b+1+extra, x, :3] = (6, 7, 8)
            px[min(b+1+extra, hi+3), x, :3] = (88, 96, 103)
        else:
            px[b+1, x, :3] = (70, 77, 84)
        px[a-1, x, :3] *= 0.7
        # Chipped paint along the crack.
        if wide and rng.random() < 0.08:
            cy = a - int(rng.integers(1, 3))
            px[cy:a, x:x+int(rng.integers(2, 4)), :3] *= 0.45


def branch(px, rng, x, y, lo, hi):
    length = int(rng.integers(8, 26))
    d = rng.choice([-1, 1])
    dx = rng.choice([-1, 1])
    for s in range(length):
        if s % int(rng.integers(3, 7)) == 0:
            d = rng.choice([-1, 0, 1])
        x += dx
        y += d
        if not (lo <= y <= hi and 0 <= x < px.shape[1]):
            break
        if rng.random() < 0.95 - s / length * 0.5 and 2 <= x < px.shape[1] - 2:
            px[y, x, :3] = (6, 7, 8)
            px[min(y+1, hi), x, :3] *= 1.2


def impact_star(px, rng, cx, cy, lo, hi):
    yy, xx = np.mgrid[0:px.shape[0], 0:px.shape[1]]
    dent = (((xx - cx) / 5) ** 2 + ((yy - cy) / 3) ** 2 < 1) & (yy >= lo) & (yy <= hi)
    px[dent, :3] *= 0.55
    for k in range(int(rng.integers(3, 6))):
        t = rng.uniform(0, 2*np.pi)
        x, y = float(cx), float(cy)
        for s_ in range(int(rng.integers(4, 13))):
            if s_ % 4 == 3:
                t += rng.uniform(-0.6, 0.6)
            x += np.cos(t) * 1.3
            y += np.sin(t) * 0.8
            xi, yi = int(round(x)), int(round(y))
            if 0 <= xi < px.shape[1] and lo <= yi <= hi:
                px[yi, xi, :3] = (6, 7, 8)
                if yi + 1 <= hi:
                    px[yi+1, xi, :3] *= 1.3


def ragged_hole(px, rng, cx, cy, rx, ry, lo, hi):
    """Irregular blob: low-frequency outline plus one torn lobe; broken lit lip; flaps; wires."""
    h, w = px.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    theta = np.arctan2((yy - cy) / ry, (xx - cx) / rx)
    r = np.hypot((yy - cy) / ry, (xx - cx) / rx)
    edge = np.ones_like(r)
    for k in range(2, 7):
        edge += rng.uniform(0, 0.42 / k) * np.cos(k * theta + rng.uniform(0, 2 * np.pi))
    lobe = rng.uniform(-np.pi, np.pi)
    d = np.angle(np.exp(1j * (theta - lobe)))
    edge += rng.uniform(0.3, 0.7) * np.exp(-(d / 0.35) ** 2)
    edge += rng.uniform(-0.05, 0.05, edge.shape)
    band = (yy >= lo) & (yy <= hi)
    inside = (r < edge) & band
    rim = (r < edge + 0.14) & ~inside & band
    dent = (r < edge + 0.5) & ~inside & ~rim & band
    px[dent, :3] *= 0.75
    noise = rng.random(edge.shape)
    px[rim, :3] = (12, 13, 14)
    lit = rim & (yy > cy) & (noise > 0.35)
    px[lit, :3] = (80, 88, 95)
    depth = np.clip(1 - r / np.maximum(edge, 1e-3), 0, 1)
    void = np.stack([9 + 7 * depth, 10 + 7 * depth, 12 + 8 * depth], axis=-1)
    px[inside, :3] = void[inside]
    if rng.random() < 0.7:
        rib_y = int(cy + rng.integers(-ry // 3, ry // 3 + 1))
        x0 = cx - rx + int(rng.integers(0, rx))
        x1 = x0 + int(rng.integers(rx // 2, rx + 1))
        sel = inside & (xx >= x0) & (xx <= x1)
        px[sel & (abs(yy - rib_y) <= 1), :3] = (30, 34, 38)
        px[sel & (yy == rib_y - 2), :3] = (42, 47, 52)
    flaps(px, rng, inside, lo, hi)
    wires(px, rng, cx, cy, rx, ry)


def torn_strip(px, rng, cx, half, ledge, lo, hi):
    """Panel torn off below a ledge: straight top, ragged bottom."""
    h, w = px.shape[:2]
    xs = np.arange(max(0, cx - half), min(w, cx + half))
    depth = np.empty(len(xs))
    i, d = 0, (hi - ledge) * rng.uniform(0.2, 0.5)
    while i < len(xs):
        run = int(rng.integers(3, 10))
        d = np.clip(d + rng.uniform(-0.35, 0.35) * (hi - ledge), 4, (hi - ledge) * 0.95)
        depth[i:i + run] = d + rng.integers(-1, 2, len(depth[i:i + run]))
        i += run
    # Ends close back up toward the ledge, unevenly.
    k = int(rng.integers(3, 9))
    depth[:k] *= np.linspace(0.2, 1, k)
    k = int(rng.integers(3, 9))
    depth[-k:] *= np.linspace(1, 0.1, k)
    inside = np.zeros((h, w), bool)
    for x, d in zip(xs, depth.astype(int)):
        inside[ledge:min(hi, ledge + d), x] = True
        px[min(hi, ledge + d), x, :3] = (80, 88, 95) if rng.random() > 0.3 else (12, 13, 14)
    yy, xx = np.mgrid[0:h, 0:w]
    depth_px = np.clip((yy - ledge) / max(1, hi - ledge), 0, 1)
    void = np.stack([16 - 6 * depth_px, 17 - 6 * depth_px, 20 - 7 * depth_px], axis=-1)
    px[inside, :3] = void[inside]
    # Frame members behind the missing sheet.
    frame_x = cx - half + int(rng.integers(6, 2 * half - 6))
    px[inside & (abs(xx - frame_x) <= 1), :3] = (30, 34, 38)
    flaps(px, rng, inside, lo, hi)
    wires(px, rng, cx, ledge, half, hi - ledge)


def flaps(px, rng, inside, lo, hi):
    w = px.shape[1]
    xs = np.nonzero(inside)[1]
    if len(xs) == 0:
        return
    for _ in range(int(rng.integers(1, 4))):
        i = int(rng.integers(len(xs)))
        bx = int(xs[i])
        by = int(np.flatnonzero(inside[:, bx])[-1]) - 1
        fw, fl = int(rng.integers(4, 11)), int(rng.integers(5, 14))
        lean = rng.uniform(-0.7, 0.7)
        for s in range(fl):
            half = max(0, int(fw * (1 - s / fl) / 2))
            y, xc = by + s, int(bx + lean * s)
            if lo <= y <= hi:
                px[y, max(0, xc - half):min(w, xc + half + 1), :3] = (50, 56, 61)
                if 0 <= xc - half - 1 < w:
                    px[y, xc - half - 1, :3] = (12, 13, 14)
                if 0 <= xc + half < w:
                    px[y, xc + half, :3] = (92, 100, 106)


def wires(px, rng, cx, cy, rx, ry):
    h, w = px.shape[:2]
    for _ in range(int(rng.integers(0, 4))):
        wx = cx + int(rng.integers(-max(1, rx // 2), max(1, rx // 2) + 1))
        length = int(ry * 0.6 + rng.integers(6, 30))
        phase = rng.uniform(0, 6)
        for s in range(length):
            y, x = int(cy + s), int(wx + 2 * np.sin(s / 5 + phase))
            if 0 <= x < w and y < h:
                px[y, x, :3] = (20, 22, 24)


def draw_damage(full_tile, left, right, seed, hole):
    # Keep the reference's lower-band RNG stream. Relocate some of its drips to
    # upper ledges using a separate stream, preserving the approved fracture and hole shapes.
    rng = np.random.default_rng(seed)
    drip_rows = np.random.default_rng(seed + 8000)
    px = full_tile[PLENUM_Y:-1]
    band_height = len(px)
    cut_start = CUT_Y - PLENUM_Y
    plenum_bounds = (12, 90)
    cut_bounds = (cut_start + 3, band_height - 4)
    ledges = (8, 30, 50, 94, cut_start, cut_start + 12, cut_start + 30)
    upper_ledges = (0, 16, 60, 102, 146, 188)
    for _ in range(int(rng.integers(60, 100))):
        x = int(rng.integers(0, DAMAGE_W - 3))
        ledge = int(rng.choice(ledges))
        offset = int(rng.integers(0, 3))
        y = PLENUM_Y + ledge + offset
        if drip_rows.random() < len(upper_ledges) / (len(upper_ledges) + len(ledges)):
            y = int(drip_rows.choice(upper_ledges)) + offset
        length, width = int(rng.integers(4, 60)), int(rng.choice([1, 1, 2, 2, 3]))
        shade = rng.uniform(0.45, 0.7)
        for step in range(min(length, band_height - ledge - offset)):
            if rng.random() >= 0.08:
                tip = width if step < 0.7 * length else 1
                full_tile[y + step, x:x + tip, :3] *= shade
    for bit, (lo, hi) in enumerate((plenum_bounds, cut_bounds)):
        ey = (34, cut_start + 20)[bit]
        l, r = (left >> bit) & 1, (right >> bit) & 1
        amp = (hi - lo) * rng.uniform(0.25, 0.6)
        if l and r:
            xs, ys = crack_path(rng, 0, DAMAGE_W, ey, ey, amp)
            draw_crack(px, xs, ys, rng, lo, hi)
            for _ in range(int(rng.integers(0, 3))):
                i = int(rng.integers(10, DAMAGE_W - 10))
                branch(px, rng, xs[i], ys[i], lo, hi)
        elif l or r:
            end, end_y = int(rng.integers(50, DAMAGE_W - 40)), int(rng.integers(lo + 4, hi - 4))
            if l:
                xs, ys = crack_path(rng, 0, end, ey, end_y, amp)
                taper = np.clip((xs - end * 0.6) / (end * 0.4), 0, 1) * 0.8
            else:
                xs, ys = crack_path(rng, end, DAMAGE_W, end_y, ey, amp)
                taper = np.clip((end + (DAMAGE_W - end) * 0.4 - xs) / ((DAMAGE_W - end) * 0.4), 0, 1) * 0.8
            draw_crack(px, xs, ys, rng, lo, hi, taper)
            if rng.random() < 0.5:
                i = int(rng.integers(5, len(xs) - 5))
                branch(px, rng, xs[i], ys[i], lo, hi)
        elif rng.random() < 0.6:
            a_ = int(rng.integers(8, DAMAGE_W // 2))
            b_ = int(rng.integers(a_ + 30, DAMAGE_W - 6))
            xs, ys = crack_path(rng, a_, b_, int(rng.integers(lo + 4, hi - 4)), int(rng.integers(lo + 4, hi - 4)), amp)
            m = (xs - a_) / (b_ - a_)
            draw_crack(px, xs, ys, rng, lo, hi, np.clip(1 - np.minimum(m, 1 - m) * 4, 0, 1) * 0.8)
    if rng.random() < 0.25:
        lo, hi = plenum_bounds if rng.random() < 0.5 else cut_bounds
        impact_star(px, rng, int(rng.integers(20, DAMAGE_W - 20)), int(rng.integers(lo + 8, hi - 8)), lo, hi)
    if hole:
        kind = rng.choice(["plenum", "cut", "both", "torn_plenum", "torn_cut"])
        cx = int(rng.integers(56, DAMAGE_W - 56))
        if kind == "plenum":
            ragged_hole(px, rng, cx, int(rng.integers(36, 62)), int(rng.integers(16, 34)), int(rng.integers(12, 22)), 9, 92)
        elif kind == "cut":
            ragged_hole(px, rng, cx, cut_start + int(rng.integers(20, 30)), int(rng.integers(16, 30)), int(rng.integers(10, 15)), cut_start + 1, band_height - 2)
        elif kind == "both":
            ragged_hole(px, rng, cx, cut_start - 6, int(rng.integers(26, 40)), int(rng.integers(20, 30)), 9, band_height - 2)
        elif kind == "torn_plenum":
            torn_strip(px, rng, cx, int(rng.integers(24, 50)), 9, 9, 92)
        else:
            torn_strip(px, rng, cx, int(rng.integers(24, 50)), cut_start + 1, cut_start + 1, band_height - 2)
    vrng = np.random.default_rng(rng.integers(1 << 30))
    if vrng.random() < 0.4:
        draw_vines(px, int(vrng.integers(16, DAMAGE_W - 16)), 98, vrng, (2, 4), (8, 30))


def damage_entries():
    entries = [dict(left=left, right=right, hole=False)
               for left in range(4) for right in range(4) for _ in range(2)]
    # The twelve random edge pairs on the approved v2 damage sheet, in atlas order.
    hole_edges = ((0, 1), (2, 0), (1, 3), (2, 0), (1, 2), (2, 1),
                  (1, 1), (3, 3), (0, 3), (2, 2), (2, 1), (0, 1))
    entries.extend(dict(left=left, right=right, hole=True) for left, right in hole_edges)
    return entries


def damage_tile(index, entry):
    # The same marks on two flat backgrounds distinguish replacement from multiplication.
    samples = []
    for value in (100.0, 200.0):
        pixels = np.full((TILE_H, DAMAGE_W, 4), value)
        draw_damage(pixels, entry["left"], entry["right"], 1000 + index, entry["hole"])
        pixels[-1] = pixels[-2]
        samples.append(pixels[..., :3])
    dark, light = samples
    replaced = np.all(np.isclose(dark, light), axis=2)
    cover = np.zeros((TILE_H, DAMAGE_W, 4), dtype=np.uint8)
    cover[replaced, :3] = ambient_texture(dark[replaced])
    cover[replaced, 3] = 255
    shade = np.clip(np.rint(dark * (255 / 100)), 0, 255).astype(np.uint8)
    shade[replaced] = 255
    return Image.fromarray(cover), Image.fromarray(shade)


BAYER_4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6],
                     [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16


def make_blotch(rx, ry, rng, mud_phase=None):
    """Bake one lumpy, dithered ellipse with runs (ceiling) or drops (floor)."""
    is_mud = mud_phase is not None
    cx, cy = int(np.ceil(rx * 1.7)) + 18, int(np.ceil(ry * 1.7)) + 18
    w, h = cx * 2 + 1, cy * 2 + 1
    yy, xx = np.mgrid[:h, :w]
    noise_rows = h // (4 if is_mud else 6) + 2
    coarse = (rng.random((noise_rows, w // 8 + 2)) * 255).astype(np.uint8)
    noise = np.asarray(Image.fromarray(coarse).resize((w, h), Image.Resampling.BICUBIC)) / 255
    if is_mud:
        phase3, phase5 = mud_phase
    else:
        phase3 = rng.uniform(0, 6)
        phase5 = 2 * phase3
    x, y = (xx - cx) / rx, (yy - cy) / ry
    angle = np.arctan2(y, x)
    lump = 1 + 0.22 * np.sin(3 * angle + phase3) + 0.15 * np.sin(5 * angle + phase5)
    lump += 0.25 * (noise - 0.5)
    coverage = np.clip((1.15 - np.hypot(x, y) / lump) * 3, 0, 1)

    if is_mud:
        for _ in range(rng.integers(2, 4)):
            sx = cx + rng.choice([-1, 1]) * rng.integers(rx + 3, rx + 14)
            sy = cy + rng.integers(-3, 4)
            radius = rng.uniform(1.5, 3.0)
            distance = np.hypot((xx - sx) / (1.8 * radius), (yy - sy) / radius)
            coverage = np.maximum(coverage, np.clip((1.1 - distance) * 3, 0, 1))
        tint = np.array([1.0, 0.69, 0.43])
    else:
        for _ in range(rng.integers(0, 3)):
            sx = int(cx + rng.uniform(-rx / 2, rx / 2))
            top = int(cy + 0.6 * ry)
            length, width = rng.integers(6, 18), rng.integers(1, 3)
            coverage[top:top + length, sx:sx + width] = 1
        tint = np.array([1.0, 0.738, 0.523])

    inside = coverage > BAYER_4[yy % 4, xx % 4]
    rgba = np.full((h, w, 4), 255, dtype=np.uint8)
    rgba[inside, :3] = np.rint(255 * tint)
    rgba[coverage > 0.85, :3] = np.rint(255 * 0.85 * tint)
    rgba[~inside] = (255, 255, 255, 0)
    decal = Image.fromarray(rgba)
    return decal.crop(decal.getchannel("A").getbbox())


def make_decals():
    decals = {}
    rng = np.random.default_rng(1)
    for letter, u in zip("abcdefgh", (0.05, 0.2, 0.35, 0.5, 0.62, 0.75, 0.88, 1.0)):
        rx = 12 + 48 * u ** 1.6
        decals[f"ceiling_stain_{letter}"] = make_blotch(rx, rx * 0.45, rng)

    rng = np.random.default_rng(11)
    mud = [(34, 5.5, (215, 15)), (52, 7, (905, 12)),
           (20, 4, (1170, 19)), (44, 6, (415, 16))]
    for letter, (rx, ry, phase) in zip("abcd", mud):
        decals[f"floor_mud_{letter}"] = make_blotch(rx, ry, rng, phase)
    return decals


def godot_pcg(seed):
    """Godot 4.7.2 PCG32 stream used by RandomNumberGenerator."""
    increment = (1442695040888963407 << 1) | 1
    multiplier = 6364136223846793005
    mask32, mask64 = (1 << 32) - 1, (1 << 64) - 1
    state = ((increment + seed) * multiplier + increment) & mask64
    while True:
        bits = (((state >> 18) ^ state) >> 27) & mask32
        rotation = state >> 59
        yield ((bits >> rotation) | (bits << ((-rotation) & 31))) & mask32
        state = (state * multiplier + increment) & mask64


def godot_randf(stream):
    exponent = next(stream)
    if exponent == 0:
        return 0.0
    significand = np.float32(next(stream) | 0x80000001)
    return float(significand) * 2.0 ** (exponent.bit_length() - 64)


def lamp_sprites(present):
    """Housings start four bracket pixels above the underside. Emit and cone are centered on them."""
    sprites = {}
    tube = (233, 222, 190) if present else (244, 248, 251)
    metal = np.array((58, 64, 70)) if present else INSET_HI
    dark = (16, 18, 20) if present else OUTLINE
    for letter, width in (("a", 88), ("b", 104)):
        name = "ceiling_lamp_" + letter
        body = np.zeros((13, width, 3))
        body[:4, 8:12] = body[:4, -12:-8] = dark
        body[4:] = dark
        body[5:10, 1:-1] = metal
        body[5, 1:-1] = 1.25 * metal
        body[9, 1:-1] = 0.7 * metal
        body[10:12, 3:-3] = (40, 44, 48) if present else (150, 155, 160)
        alpha = np.where(body.any(axis=2), 255, 0).astype(np.uint8)
        rgb = ambient_texture(body) if present else body.astype(np.uint8)
        sprites[name] = Image.fromarray(np.dstack((rgb, alpha)))
        if present:
            notch = width // 3
            body[10, notch:notch + 6] = (70, 76, 82)
            body[11, notch + 4:notch + 7] = dark
            sprites[name + "_off"] = Image.fromarray(np.dstack((ambient_texture(body), alpha)))

        # Same top origin as the housing, with 12px of halo margin on either side.
        lens = Image.new("L", (width + 24, 25))
        ImageDraw.Draw(lens).rectangle((15, 10, width + 8, 11), fill=255)
        halo = np.array(lens.filter(ImageFilter.GaussianBlur(4)), dtype=float)
        halo[:10] = 0
        emit = Image.new("RGBA", lens.size, tube)
        emit.putalpha(Image.fromarray(np.maximum(lens, halo * (1.26 if present else 0.84)).astype(np.uint8)))
        sprites[name + "_emit"] = emit

    # The shared cone uses the 88px housing. Stretch X by width/88 around its center for b.
    height, width = 110, 264
    yy, xx = np.ogrid[:height, :width]
    distance = abs(xx - (width - 1) / 2) - (41 + 0.7 * yy)
    falloff = np.clip(1 - np.maximum(distance, 0) / 12, 0, 1)
    strength = 0.16 * (1 - yy / height) ** 1.5 * (1.0 if present else 0.45)
    cone = Image.new("RGBA", (width, height), tube)
    cone.putalpha(Image.fromarray(np.rint(255 * strength * falloff).astype(np.uint8)))
    sprites["light_ceiling_cone_a"] = cone
    return sprites


def preview_tile_order(layer, width):
    rng = np.random.default_rng(layer["seed"])
    entries = layer.get("tiles")
    recent, order = layer["repeat_gap"], []
    for _ in range(math.ceil(width / layer["width"])):
        options = [i for i in range(layer["count"]) if i not in order[-recent:]]
        if entries:
            if order:
                edge = entries[order[-1]]["right"]
                options = [i for i in options if entries[i]["left"] == edge
                           and not (entries[i]["hole"] and i in order[-layer["hole_repeat_gap"]:])]
            else:
                options = [i for i in options if not entries[i]["hole"]]
            weights = np.array([(layer["hole_weight"] if entries[i]["hole"] else 1.0)
                                * layer["right_bit_weight"] ** int(entries[i]["right"]).bit_count()
                                for i in options])
            order.append(int(rng.choice(options, p=weights / weights.sum())))
        else:
            order.append(int(rng.choice(options)))
    return order


def preview_strip(assets, config, present, width):
    def unroll(atlas, layer, order):
        w, h, cols = layer["width"], layer["height"], layer["columns"]
        strip = Image.new(atlas.mode, (width, h))
        for j, index in enumerate(order):
            row, col = divmod(index, cols)
            strip.paste(atlas.crop((col * w, row * h, (col + 1) * w, (row + 1) * h)), (j * w, 0))
        return strip

    structure = config["structure"]
    strip = unroll(assets["ceiling_tiles_a"], structure, preview_tile_order(structure, width)).convert("RGB")
    if present:
        damage = config["damage"]
        order = preview_tile_order(damage, width)
        shade = unroll(assets["ceiling_damage_shade_a"], damage, order)
        cover = unroll(assets["ceiling_damage_cover_a"], damage, order)
        strip = ImageChops.multiply(strip, shade)
        strip.paste(cover, mask=cover.getchannel("A"))
        strip = Image.fromarray(np.rint(np.asarray(strip) * AMBIENT).astype(np.uint8))
    return strip


def r1_stains(frame, assets, world_left):
    # Actual R1 ceiling span [0, 1664), y=168. The screenshot already includes floor mud.
    stream = godot_pcg(4187650651)  # hash(Vector2i(0, 168))
    x = godot_randf(stream) * 130
    while x < 1664:
        plenum = godot_randf(stream) < 0.5
        variant = next(stream) % 4 + (4 if plenum else 0)
        stamp = assets["ceiling_stain_" + "abcdefgh"[variant]]
        y = 116 - (36 + godot_randf(stream) * 62) - stamp.height / 2 if plenum else 120
        if godot_randf(stream) < 0.5:
            stamp = stamp.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        left = math.floor(x - world_left - stamp.width / 2 + 0.5)
        top = math.floor(y + 0.5)
        region = frame.crop((left, top, left + stamp.width, top + stamp.height))
        frame.paste(ImageChops.multiply(region, stamp.convert("RGB")), (left, top), stamp.getchannel("A"))
        x += 130 + godot_randf(stream) * 252


def r1_lamps(frame, assets, present, world_left):
    stream = godot_pcg(4187650651 + 1)
    x = 120 + godot_randf(stream) * 200
    while True:
        name = "ceiling_lamp_" + "ab"[next(stream) % 2]
        housing = assets[name]
        if x + housing.width > 1664 - 40:
            break
        left, top = round(x) - world_left, 190 - 4
        # Always consume the roll so both eras get identical positions and widths.
        broken = godot_randf(stream) < 0.30 and present
        if broken:
            housing = assets[name + "_off"]
        rgb = np.asarray(housing)[..., :3]
        if present:
            rgb = np.rint(rgb * AMBIENT).astype(np.uint8)
        frame.paste(Image.fromarray(rgb), (left, top), housing.getchannel("A"))
        if not broken:
            emit = assets[name + "_emit"]
            frame.paste(emit, (left - (emit.width - housing.width) // 2, top), emit.getchannel("A"))
            cone = assets["light_ceiling_cone_a"]
            cone = cone.resize((round(cone.width * housing.width / 88), cone.height), Image.Resampling.NEAREST)
            cx, cy = left - (cone.width - housing.width) // 2, top + 12
            region = frame.crop((cx, cy, cx + cone.width, cy + cone.height))
            light = ImageChops.multiply(cone.convert("RGB"), cone.getchannel("A").convert("RGB"))
            frame.paste(ImageChops.add(region, light), (cx, cy))
        x += 360 + godot_randf(stream) * 260


def write_previews(output, eras, config):
    captures = ROOT / "production/qa/evidence/ceiling-floor-kit-2026-12/rooms_depth"
    output.mkdir(parents=True, exist_ok=True)
    for era, assets in eras.items():
        present = era == "present"
        strip = preview_strip(assets, config, present, 3840)
        strip.save(output / f"long_{era}.png")
        with Image.open(captures / f"r1_{era}.png") as capture:
            old = capture.convert("RGB").crop((0, 0, 1280, 300))
        frame = old.copy()
        world_left = 192
        world_x = world_left + np.arange(frame.width)
        # Shear the clean fallback texture across the underside, as in DepthPlane.
        cut = np.asarray(assets["ceiling_cut_a"], dtype=float)
        if present:
            cut *= AMBIENT
        for row in range(22):
            depth = row / 21
            x = np.floor(world_x + 0.5 - 18 * depth).astype(int)
            light = (1.05 - 0.45 * depth) * (1.5 if row == 0 else 1)
            t = min((21 - row) / 3, 1)
            light *= 0.59 + 0.41 * t * t * (3 - 2 * t)
            seam = np.where(x % 96 < 2, 0.35, np.where(x % 96 == 2, 1.35, 1.0))
            pixels = cut[row * cut.shape[0] // 22, x % cut.shape[1]] * (light * seam[:, None])
            frame.paste(Image.fromarray(np.clip(np.rint(pixels), 0, 255).astype(np.uint8)[None]), (0, 168 + row))
        frame.paste(strip.crop((world_left, 232, world_left + frame.width, 401)), (0, 0))
        if present:
            r1_stains(frame, assets, world_left)
            vines = assets["ceiling_vines_a"].crop((world_left, 0, world_left + frame.width, 22))
            vine_rgb = np.rint(np.asarray(vines)[..., :3] * AMBIENT).astype(np.uint8)
            frame.paste(Image.fromarray(vine_rgb), (0, 168), vines.getchannel("A"))
        # The existing R1 hanging fixtures and front pipe occlude the underside.
        # Reuse their silhouettes to retain the photographed pixels and lighting.
        kit = ROOT / "game/assets/environment/kit_v1" / era
        prefix = "env_outerlab_" + ("pre_" if present else "mem_")
        foreground = Image.new("L", (frame.width, 21))
        with Image.open(kit / (prefix + "prop_lamp_hanging_a.png")) as lamp:
            for world_x in (700 + 18, 1420 + 18):
                foreground.paste(lamp.getchannel("A"), (world_x - world_left - (lamp.width + 1) // 2,
                                                       172 - lamp.height // 2 - 169))
        if present:
            with Image.open(kit / (prefix + "prop_pipe_vertical_a.png")) as pipe:
                foreground.paste(pipe.getchannel("A"), (1180 - world_left, -1))
        frame.paste(old.crop((0, 169, frame.width, 190)), (0, 169), foreground)
        r1_lamps(frame, assets, present, world_left)
        comparison = Image.new("RGB", (frame.width, old.height + 6 + frame.height), (200, 200, 200))
        comparison.paste(old)
        comparison.paste(frame, (0, old.height + 6))
        comparison.save(output / f"compare_{era}.png")


def tile_atlas(tiles, layout, background=0):
    cols, width, height = layout["columns"], layout["width"], layout["height"]
    atlas = Image.new(tiles[0].mode, (cols * width, math.ceil(len(tiles) / cols) * height), background)
    for i, tile in enumerate(tiles):
        atlas.paste(tile, (i % cols * width, i // cols * height))
    return atlas


def build_ceiling(eras):
    entries = damage_entries()
    structure = dict(width=STRUCT_W, height=TILE_H, columns=5, count=20, seed=11, repeat_gap=1)
    damage = dict(width=DAMAGE_W, height=TILE_H, columns=8, count=len(entries), seed=7, repeat_gap=6,
                  hole_weight=0.5, right_bit_weight=0.55, hole_repeat_gap=14, tiles=entries)

    rng = np.random.default_rng(21)
    memory = [structure_tile(rng) for _ in range(structure["count"])]
    present = [Image.fromarray(ambient_texture(present_ramp(np.asarray(tile)))) for tile in memory]
    for era, tiles in (("memory", memory), ("present", present)):
        assets = eras[era]
        assets["ceiling_tiles_a"] = tile_atlas(tiles, structure)
        cut = Image.new("RGB", (WIDTH, TILE_H - CUT_Y))
        for i, tile in enumerate(tiles[:WIDTH // STRUCT_W]):
            cut.paste(tile.crop((0, CUT_Y, STRUCT_W, TILE_H)), (i * STRUCT_W, 0))
        assets["ceiling_cut_a"] = cut
        assets.update(lamp_sprites(era == "present"))

    covers, shades = zip(*(damage_tile(i, entry) for i, entry in enumerate(entries)))
    eras["present"]["ceiling_damage_cover_a"] = tile_atlas(covers, damage)
    eras["present"]["ceiling_damage_shade_a"] = tile_atlas(shades, damage, "white")
    return {"structure": structure, "damage": damage}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=ROOT / "game/assets/environment/kit_v1",
                        help="kit root containing the memory and present folders")
    parser.add_argument("--preview", type=Path, metavar="DIR", help="write R1 comparisons here")
    args = parser.parse_args()
    strips = {"floor_front_a": floor_front(), "floor_base_a": floor_base()}
    memory = {name: Image.fromarray(rgb.astype(np.uint8)) for name, rgb in strips.items()}
    present = {name: Image.fromarray(data) for name, data in present_floor_and_vines(strips).items()}
    present.update(make_decals())
    eras = {"memory": memory, "present": present}
    config = build_ceiling(eras)
    for era, prefix in (("memory", "mem"), ("present", "pre")):
        folder = args.out / era
        folder.mkdir(parents=True, exist_ok=True)
        for name, texture in eras[era].items():
            texture.save(folder / f"env_outerlab_{prefix}_{name}.png")
    (args.out / "ceiling_tiles.json").write_text(json.dumps(config, indent=2) + "\n", encoding="utf-8")
    if args.preview:
        write_previews(args.preview, eras, config)


if __name__ == "__main__":
    main()

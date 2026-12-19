reinitialize

load 4g3e.pdb, raw
remove solvent or resn SO4

create chainA, raw and chain A and polymer.protein
create chainB, raw and chain B and polymer.protein
create ligand, raw and resn 0WC
delete raw

set_color col_chainA, [0.988, 0.976, 0.945]
set_color col_chainB, [0.816, 0.882, 0.933]
set_color col_lig_g,  [0.247, 0.549, 0.431]
set_color col_lig_r,  [0.702, 0.239, 0.153]
set_color ink_navy,   [0.120, 0.160, 0.280]

bg_color white

hide everything
show cartoon, chainA or chainB
set cartoon_flat_sheets, 1
set cartoon_smooth_loops, 1
set cartoon_oval_length, 1.35
set cartoon_oval_width, 0.46
set cartoon_rect_length, 1.40
set cartoon_rect_width, 0.42
set cartoon_loop_radius, 0.25

color col_chainA, chainA
color col_chainB, chainB

show sticks, ligand
set stick_radius, 0.28, ligand
set stick_ball, 1
set stick_ball_ratio, 1.40
set valence, 1
color col_lig_g, ligand and elem C
color col_lig_r, ligand and not elem C

set ray_trace_mode, 1
set ray_trace_gain, 0.09
set ray_trace_color, ink_navy
set light_count, 1
set specular, 0
set ambient, 0.55
set direct, 0.45
set power, 0.25
set ray_shadow, 0
set depth_cue, 0
set antialias, 2
set ray_opaque_background, 0

orient chainA or chainB
turn x, 18
turn y, -15
zoom chainA or chainB, 4
ray 1800, 1800
png comic_4g3e_ab_raw.png, dpi=300

python
import os
import numpy as np
from PIL import Image, ImageFilter

raw_path = "comic_4g3e_ab_raw.png"
out_path = "comic_4g3e_ab.png"

fg_img = Image.open(raw_path).convert("RGBA")
w, h = fg_img.size
fg = np.asarray(fg_img, dtype=np.float32) / 255.0
rgb_fg = fg[..., :3]
alpha = fg[..., 3:4]

rng = np.random.default_rng(7)

def make_noise(scale_div, blur_r):
    sw, sh = max(4, w // scale_div), max(4, h // scale_div)
    n = rng.normal(0.0, 1.0, (sh, sw)).astype(np.float32)
    n_img = Image.fromarray(((np.clip(n, -3, 3) + 3) / 6.0 * 255).astype(np.uint8))
    n_img = n_img.resize((w, h), Image.Resampling.BICUBIC)
    if blur_r > 0:
        n_img = n_img.filter(ImageFilter.GaussianBlur(radius=blur_r))
    return (np.asarray(n_img, dtype=np.float32) / 255.0 - 0.5) * 2.0

# 1. Paper grain texture for the printed ink on the molecule
paper_coarse = make_noise(18, 5)
paper_tooth = make_noise(2, 0.5)
paper_fine = np.clip(rng.normal(0.0, 1.0, (h, w)).astype(np.float32), -2.5, 2.5) / 2.5

gx = np.zeros_like(paper_tooth)
gy = np.zeros_like(paper_tooth)
gx[:, 1:-1] = paper_tooth[:, 2:] - paper_tooth[:, :-2]
gy[1:-1, :] = paper_tooth[2:, :] - paper_tooth[:-2, :]
paper_emboss = (-0.6 * gx - 0.6 * gy)[..., None]

# 2. Classic 45-degree rotated Ben-Day / halftone dot grid
yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
cos45 = np.float32(0.70710678)
u = xx * cos45 + yy * cos45
v = -xx * cos45 + yy * cos45

def halftone_dots(pitch, radius_map):
    du = (u % pitch) / pitch - 0.5
    dv = (v % pitch) / pitch - 0.5
    dist = np.sqrt(du * du + dv * dv)
    return np.clip((radius_map - dist) / 0.06, 0.0, 1.0)

# 3. Translucent offset Ben-Day halftone drop shadow (alpha-only over transparent background)
shift_x, shift_y = 24, 24
shadow_alpha = np.zeros((h, w), dtype=np.float32)
shadow_alpha[shift_y:, shift_x:] = alpha[:-shift_y, :-shift_x, 0]
shadow_soft = np.asarray(
    Image.fromarray((shadow_alpha * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5.5)),
    dtype=np.float32
) / 255.0
bg_dots = halftone_dots(10.5, 0.34 * shadow_soft)[..., None]
ink_navy = np.array([0.12, 0.16, 0.28], dtype=np.float32)[None, None, :]
sh_a = 0.32 * bg_dots

# 4. Ben-Day halftone dots + subtle paper tooth inside the molecule
lum = 0.299 * rgb_fg[..., 0] + 0.587 * rgb_fg[..., 1] + 0.114 * rgb_fg[..., 2]
not_outline = np.clip((lum - 0.14) / 0.10, 0.0, 1.0)
dot_r = np.clip(0.16 + 0.22 * (1.0 - lum), 0.14, 0.36) * not_outline
mol_dots = halftone_dots(9.0, dot_r)[..., None]
rgb_comic = rgb_fg * (1.0 - 0.20 * mol_dots) + (rgb_fg * 0.56) * (0.20 * mol_dots)
ink_grain = 1.0 + 0.030 * paper_fine[..., None] + 0.048 * paper_emboss + 0.014 * paper_coarse[..., None]
mol_rgb = np.clip(rgb_comic * ink_grain, 0.0, 1.0)

# 5. Porter-Duff composite: molecule over translucent Ben-Day shadow on transparent background
out_a = alpha + sh_a * (1.0 - alpha)
out_rgb = (mol_rgb * alpha + ink_navy * sh_a * (1.0 - alpha)) / np.maximum(out_a, 1e-6)
out_rgba = np.concatenate([np.clip(out_rgb, 0.0, 1.0), np.clip(out_a, 0.0, 1.0)], axis=-1)

Image.fromarray((out_rgba * 255).astype(np.uint8), mode="RGBA").save(out_path, dpi=(300, 300))
if os.path.exists(raw_path):
    os.remove(raw_path)
print("Saved transparent comic halftone render to:", out_path)
python end

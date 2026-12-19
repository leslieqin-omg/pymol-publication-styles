reinitialize

load 4g3e.pdb, raw
remove not chain A
remove solvent or resn SO4

create protein, raw and polymer.protein
create ligand, raw and resn 0WC
create pocket_res, protein and (byres (protein within 4.0 of ligand))
delete raw

bg_color white

# Baker Lab / IPD Pastel Macaron Palette (RFdiffusion 1-3, Nature / Science)
set_color ipd_pastel_peach,    [0.988, 0.831, 0.675]
set_color ipd_pastel_rose,     [0.988, 0.675, 0.706]
set_color ipd_pastel_lavender, [0.580, 0.580, 0.769]
set_color ipd_pastel_iceblue,  [0.659, 0.737, 0.878]
set_color ipd_pastel_slate,    [0.424, 0.533, 0.769]
set_color ipd_motif_teal,      [0.298, 0.722, 0.675]
set_color ipd_ligand_carbon,   [0.282, 0.282, 0.298]

hide everything
show cartoon, protein
set cartoon_side_chain_helper, 1
set cartoon_smooth_loops, 0
set cartoon_flat_sheets, 1
set cartoon_oval_length, 1.30
set cartoon_loop_radius, 0.24

# Iconic Baker Lab N->C macaron pastel gradient
spectrum count, ipd_pastel_peach ipd_pastel_rose ipd_pastel_lavender ipd_pastel_iceblue ipd_pastel_slate, protein

# Focal small-molecule ligand in signature Baker motif teal + clean heteroatoms
show sticks, ligand
set stick_radius, 0.22, ligand
set stick_ball, 0
color ipd_motif_teal, ligand and elem C
util.cnc ligand

# Canonical Baker Lab / IPD paper-cutout macaron lighting
set specular, 0
set ray_shadow, 0
set valence, 0
set antialias, 2
set ray_trace_mode, 1
set ray_trace_disco_factor, 1
set ray_trace_gain, 0.1
set power, 0.2
set ambient, 0.4
set ray_trace_color, gray30
set ambient_occlusion_mode, 0
set depth_cue, 0
set ray_opaque_background, 1

orient protein
turn y, 30
turn x, -25
zoom protein, 3
ray 1800, 1800
png baker_macaron_4g3e.png, dpi=300

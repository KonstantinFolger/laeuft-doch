"""Blender 4.3 • kleine Werkstatt für den Stiltest.

Meter, +Z oben, -Y schaut zur Kamera. Der glTF-Export stellt auf Godots
+Y oben / +Z vorne um. Bauteile mit gleichem Lack landen auf einer Fläche.
Keine Texturdateien, Bibliotheken oder Schriften nötig.
"""
import math
from contextlib import contextmanager
from functools import lru_cache
from math import cos, sin, tau, pi
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

AUSGABE = Path(__file__).resolve().parents[2] / "stiltest" / "modelle"

# sRGB, Rauheit, Metallanteil und optional eigene Leuchtstärke.
# Die Materialnamen dienen in Godot auch zur Auswahl von Stoff, Holz und Haut.
FARBEN = {
    "Emaille": ("135459", .30, .18), "Benzin": ("0c313b", .36, .34),
    "Himbeere": ("bc1f43", .29, .19), "Kirsch": ("771931", .35, .18),
    "Sahne": ("ffdfa0", .33, .10), "Safran": ("ffac23", .29, .22),
    "Patentrot": ("eb4124", .24, .12), "Leder": ("4d2730", .52, .03),
    "Chrom": ("cedbe1", .23, .79), "Guss": ("334450", .46, .71),
    "Stahl": ("8598a4", .32, .68), "Gummi": ("171625", .60, .01),
    "Schwarz": ("161324", .5, 0), "Messing": ("e89a38", .29, .64),
    "Oxid": ("934027", .83, .25), "Faden": ("462635", .71, 0),
    "Licht_Schrift": ("ffe181", .26, .08, 1.55),
    "Licht_Honig": ("ffad42", .20, .04, 4.5),
    "Licht_Milch": ("ffe6ab", .20, .04, 5.2),
    "Licht_Eis": ("29edda", .20, .04, 3.2),
    "Licht_Rot": ("ff2141", .20, .04, 3.3),
}
MATERIAL = {}
V = Vector
I = Matrix.Identity(4)
M = I
VERTS, FACES, MATS, SMOOTH = [], [], [], []
VERTEX_BONES = []
BONE = "torso"
FACE_POINTS = {}


@contextmanager
def joint(name):
    """Anatomisches Bauteil: im Standmodell ohne Auswirkung, im Rig Gewicht."""
    global BONE
    parent = BONE
    BONE = name
    try:
        yield
    finally:
        BONE = parent


def srgb(code):
    def linear(c):
        return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
    return tuple(linear(int(code[i:i+2], 16) / 255) for i in (0, 2, 4)) + (1.,)


def material(key):
    if key in MATERIAL:
        return MATERIAL[key]
    code, rough, metal, *emission = FARBEN[key]
    mat = bpy.data.materials.new(key)
    mat.diffuse_color = srgb(code)
    mat.use_nodes = True
    p = mat.node_tree.nodes["Principled BSDF"].inputs
    p["Base Color"].default_value = mat.diffuse_color
    p["Roughness"].default_value = rough
    p["Metallic"].default_value = metal
    if emission:
        p["Emission Color"].default_value = mat.diffuse_color
        p["Emission Strength"].default_value = emission[0]
    MATERIAL[key] = mat
    return mat


def rx(a):
    return Matrix.Rotation(a, 4, 'X')


def ry(a):
    return Matrix.Rotation(a, 4, 'Y')


def rz(a):
    return Matrix.Rotation(a, 4, 'Z')


@contextmanager
def local(p=(0, 0, 0), rotation=I):
    """Temporärer lokaler Ursprung, z.B. für jede Facette des Kranzes."""
    global M
    parent = M
    M = M @ Matrix.Translation(p) @ rotation
    try:
        yield
    finally:
        M = parent


def add(mat, vertices, faces, smooth=False):
    base = len(VERTS)
    VERTS.extend(tuple(M @ V(v)) for v in vertices)
    VERTEX_BONES.extend([BONE] * (len(VERTS) - base))
    FACES.extend(tuple(i + base for i in face) for face in faces)
    MATS.extend([mat] * len(faces))
    SMOOTH.extend([smooth] * len(faces))


@lru_cache(maxsize=256)
def rounded(size, radius, segments):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.)
    bmesh.ops.scale(bm, vec=V(size), verts=list(bm.verts))
    if radius > 0.00001:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(radius, min(size) * .485),
                        segments=segments, profile=.5, affect='EDGES')
    bm.verts.index_update()
    points = [tuple(v.co) for v in bm.verts]
    faces = [tuple(v.index for v in face.verts) for face in bm.faces]
    bm.free()
    return points, faces


def box(mat, p, size, bevel=.015, rotation=I, seg=2):
    with local(p, rotation):
        add(mat, *rounded(tuple(size), bevel, seg))


def ring_faces(n, count, loop=False):
    return [(r*n + j, r*n + (j+1) % n, ((r+1) % count)*n + (j+1) % n,
             ((r+1) % count)*n + j)
            for r in range(count if loop else count - 1) for j in range(n)]


def signed_pow(x, e):
    return math.copysign(abs(x) ** e, x)


def loft(mat, rings, n=20, e=1., smooth=True):
    """Ringe von unten nach oben: Höhe, Halbachsen, optional Mittelpunkt."""
    pts = []
    for z, a, b, *center in rings:
        x, y = center or (0, 0)
        pts.extend((x + a*signed_pow(cos(tau*j/n), e),
                    y + b*signed_pow(sin(tau*j/n), e), z) for j in range(n))
    faces = ring_faces(n, len(rings))
    faces += [tuple(reversed(range(n))), tuple(range(len(pts)-n, len(pts)))]
    add(mat, pts, faces, smooth)


def lathe(mat, rings, n=32, smooth=True):
    loft(mat, [(z, r, r) for z, r in rings], n, smooth=smooth)


def ball(mat, p, radii, n=16, rings=10, rotation=I, e=1., smooth=True):
    if isinstance(radii, (int, float)):
        radii = (radii,) * 3
    a, b, h = radii
    with local(p, rotation):
        sections = []
        for j in range(rings + 1):
            t = (j / rings - .5) * (pi - .045)
            u = cos(t) ** e
            sections.append((h*signed_pow(sin(t), e), a*u, b*u))
        loft(mat, sections, n, e, smooth)


def disk(mat, p, radius, h, bevel=.008, n=24, rotation=I, smooth=True):
    b = min(bevel, h*.44, radius*.45)
    hi = .5 * h
    with local(p, rotation):
        lathe(mat, [(-hi, radius-b), (-hi+b, radius), (hi-b, radius), (hi, radius-b)]
              if b > 0 else [(-hi, radius), (hi, radius)], n, smooth)


def rod(mat, p, q, radius, n=10, bevel=.0):
    a, b = V(p), V(q)
    d = b - a
    disk(mat, .5*(a+b), radius, d.length, bevel, n,
         d.to_track_quat('Z', 'Y').to_matrix().to_4x4())


def beam(mat, p, q, width, depth, bevel=.01):
    a, b = V(p), V(q)
    d = b-a
    box(mat, (a+b)*.5, (width, depth, d.length), bevel,
        d.to_track_quat('Z', 'Y').to_matrix().to_4x4())


def tube(mat, path, radius, n=8, loop=False, axis=None):
    """Rohr entlang einer räumlichen Linie mit mitgeführter Querrichtung."""
    pts = list(map(V, path))
    verts = []
    prev = V(axis) if axis else None
    for i, p in enumerate(pts):
        before = pts[i-1] if i or loop else pts[0]
        after = pts[(i+1) % len(pts)] if i+1 < len(pts) or loop else pts[-1]
        tangent = (after - before).normalized()
        if prev is None:
            prev = tangent.orthogonal().normalized()
        normal = (prev - tangent*tangent.dot(prev)).normalized()
        side = tangent.cross(normal)
        r = radius[i] if isinstance(radius, (list, tuple)) else radius
        verts.extend(p + r*(cos(tau*j/n)*normal + sin(tau*j/n)*side) for j in range(n))
        prev = normal
    faces = ring_faces(n, len(pts), loop)
    if not loop:
        faces += [tuple(reversed(range(n))), tuple(range(len(verts)-n, len(verts)))]
    add(mat, verts, faces, True)


def curve(mat, points, radius, n=8, steps=4):
    pts = [V(points[0])] + list(map(V, points)) + [V(points[-1])]
    path = []
    for j in range(1, len(pts) - 2):
        a, b, c, d = pts[j-1:j+3]
        for k in range(steps):
            t = k / steps
            path.append(.5*(2*b + (c-a)*t + (2*a-5*b+4*c-d)*t*t + (3*b-a-3*c+d)*t**3))
    tube(mat, path + [pts[-1]], radius, n)


def hoop(mat, p, a, b, radius, n=32, sides=8, rotation=I):
    with local(p, rotation):
        tube(mat, [(a*cos(tau*j/n), b*sin(tau*j/n), 0) for j in range(n)],
             radius, sides, True, (0, 0, 1))


def badge(mat, outline, y, depth=.02):
    """Gefülltes, ausgesägtes Schild in der XZ-Ebene."""
    pts = list(outline)
    area = sum(x*w - z*v for (x,z),(v,w) in zip(pts, pts[1:] + pts[:1]))
    if area < 0:
        pts.reverse()
    m = len(pts)
    coords = [(x, y + off, z) for off in (-depth/2, depth/2) for x,z in pts]
    faces = [tuple(range(m)), tuple(reversed(range(m, 2*m)))]
    faces += [(i, i+m, (i+1) % m + m, (i+1) % m) for i in range(m)]
    add(mat, coords, faces)


def star(mat, p, r, n=5, inside=.47, depth=.022):
    with local(p):
        badge(mat, [((inside if i%2 else 1)*r*sin(i*pi/n),
                     (inside if i%2 else 1)*r*cos(i*pi/n)) for i in range(n*2)], 0, depth)


def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATERIAL.clear()
    FACE_POINTS.clear()


def finish(name):
    """Ein knapper, importfertiger GLB pro eigenständig platzierbarer Form."""
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(VERTS, [], FACES)
    ordered = list(dict.fromkeys(MATS))
    for key in ordered:
        mesh.materials.append(material(key))
    ids = {key: i for i, key in enumerate(ordered)}
    mesh.polygons.foreach_set('material_index', [ids[k] for k in MATS])
    mesh.polygons.foreach_set('use_smooth', SMOOTH)
    mesh.validate(verbose=True)
    mesh.update()
    mesh.set_sharp_from_angle(angle=math.radians(54))
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    ziel = Path(__file__).resolve().parents[2] / "assets" / "models" / "kirmes" if name in {"mast", "kranz", "festlicht", "spiel_sitz", "spiel_buegel", "ketten_rest", "sitz_tape", "werkzeug", "pult", "hebel", "notaus", "schalter", "motor", "wasserfass", "dixi", "dixituer", "eimer", "schubkarre", "hand_schluessel", "hand_griff", "lose_sitz", "panzerrolle", "park_neu", "rad_neu", "gondel_neu", "wagen_neu", "bolt_neu", "torfluegel", "fichte", "rad_schild", "dienstcart", "servicekiste"} else AUSGABE
    ziel.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(ziel / (name + ".glb")),
                              export_format="GLB", use_selection=True, export_yup=True,
                              export_animations=False, export_texcoords=False,
                              export_cameras=False, export_lights=False)
    print(f"{name}: {len(VERTS)} Punkte, {len(FACES)} Flächen, {len(ordered)} Materialien")
    for group in (VERTS, FACES, MATS, SMOOTH, VERTEX_BONES):
        group.clear()

#!/usr/bin/env python3
"""Gera Eudora_Roblox.rbxlx (XML do Roblox Studio) com mapa + scripts."""
import math, os, html

ROOT = os.path.dirname(os.path.abspath(__file__))
_counter = [0]

def ref():
    _counter[0] += 1
    return f"RBX{_counter[0]}"

def esc(s):
    return html.escape(str(s), quote=True)

class Item:
    def __init__(self, cls, name, props=None, children=None):
        self.cls, self.name = cls, name
        self.props = props or []
        self.children = children or []
    def xml(self, indent=1):
        pad = "  " * indent
        lines = [f'{pad}<Item class="{self.cls}" referent="{ref()}">', f"{pad}  <Properties>",
                 f'{pad}    <string name="Name">{esc(self.name)}</string>']
        for p in self.props:
            lines.append(pad + "    " + p)
        lines.append(f"{pad}  </Properties>")
        for c in self.children:
            lines.append(c.xml(indent + 1))
        lines.append(f"{pad}</Item>")
        return "\n".join(lines)

def p_bool(name, v): return f'<bool name="{name}">{"true" if v else "false"}</bool>'
def p_float(name, v): return f'<float name="{name}">{v}</float>'
def p_int(name, v): return f'<int name="{name}">{v}</int>'
def p_token(name, v): return f'<token name="{name}">{v}</token>'
def p_string(name, v): return f'<string name="{name}">{esc(v)}</string>'
def p_color(name, rgb):
    r, g, b = (c / 255 for c in rgb)
    return f'<Color3 name="{name}"><R>{r:.5f}</R><G>{g:.5f}</G><B>{b:.5f}</B></Color3>'
def p_vec3(name, v):
    return f'<Vector3 name="{name}"><X>{v[0]}</X><Y>{v[1]}</Y><Z>{v[2]}</Z></Vector3>'
def p_cframe(pos, ry=0, rx=0, rz=0):
    # rotacao YXZ simples
    cy, sy = math.cos(ry), math.sin(ry)
    cx, sx = math.cos(rx), math.sin(rx)
    cz, sz = math.cos(rz), math.sin(rz)
    # R = Ry * Rx * Rz
    r00 = cy*cz + sy*sx*sz; r01 = -cy*sz + sy*sx*cz; r02 = sy*cx
    r10 = cx*sz;            r11 = cx*cz;            r12 = -sx
    r20 = -sy*cz + cy*sx*sz; r21 = sy*sz + cy*sx*cz; r22 = cy*cx
    vals = [r00, r01, r02, r10, r11, r12, r20, r21, r22]
    tags = "".join(f"<R{i//3}{i%3}>{v:.6f}</R{i//3}{i%3}>" for i, v in enumerate(vals))
    return (f'<CoordinateFrame name="CFrame"><X>{pos[0]}</X><Y>{pos[1]}</Y><Z>{pos[2]}</Z>{tags}</CoordinateFrame>')
def p_udim2(name, xs, xo, ys, yo):
    return f'<UDim2 name="{name}"><XS>{xs}</XS><XO>{xo}</XO><YS>{ys}</YS><YO>{yo}</YO></UDim2>'

# Material tokens: Plastic 256, SmoothPlastic 272, Wood 512, WoodPlanks 528,
# Marble 784, Slate 800, Concrete 816, Granite 832, Brick 848, Pebble 864,
# Cobblestone 880, Neon 288, Glass 1568, ForceField 1584, Grass 1280,
# Sand 1296, Ice 1536, Water 2048
MAT = dict(plastic=256, smooth=272, neon=288, wood=512, planks=528, marble=784,
           slate=800, concrete=816, brick=848, cobble=880, grass=1280, sand=1296, ice=1536,
           granite=832, pebble=864, glass=1568)

SHAPE = {"ball": 0, "block": 1, "cylinder": 2}  # Enum.PartType (v1: trocado, chao/parede viravam esfera)

def part(name, size, pos, color, mat="smooth", shape="block", ry=0, rx=0, rz=0,
         collide=True, transparency=0, children=None, cls="Part", cast_shadow=True):
    props = [p_bool("Anchored", True), p_bool("CanCollide", collide),
             p_bool("CastShadow", cast_shadow),
             p_bool("CanQuery", True), p_bool("CanTouch", True),
             p_color("Color3uint8", color) if False else p_color("Color", color),
             p_token("Material", MAT[mat]), p_vec3("size", size),
             p_cframe(pos, ry, rx, rz), p_float("Transparency", transparency)]
    if cls == "Part":
        props.append(p_token("shape", SHAPE[shape]))
    return Item(cls, name, props, children)

def disc(name, diameter, thickness, pos, color, mat="smooth", collide=True, transparency=0, children=None):
    # cilindro do Roblox: Size.X e o comprimento (eixo); girando rz=90 o eixo vira vertical
    return part(name, (thickness, diameter, diameter), pos, color, mat,
                shape="cylinder", rz=math.pi/2, collide=collide,
                transparency=transparency, children=children)

def sign(text, color=(255, 255, 255), studs=(9, 2.2), offset=(0, 4, 0)):
    label = Item("TextLabel", "Texto", [
        p_udim2("Size", 1, 0, 1, 0), p_float("BackgroundTransparency", 1),
        p_string("Text", text), p_color("TextColor3", color),
        p_float("TextStrokeTransparency", 0.35), p_bool("TextScaled", True),
        p_token("Font", 26),  # GothamBold
    ])
    # Size em SCALE = studs (v1 usava offset em pixels: placa gigante na tela)
    return Item("BillboardGui", "Placa", [
        p_udim2("Size", studs[0], 0, studs[1], 0), p_vec3("StudsOffset", offset),
        p_bool("AlwaysOnTop", False), p_float("MaxDistance", 75),
        p_float("LightInfluence", 0)], [label])

def luz(color=(255, 205, 130), brightness=1.1, range_=22):
    return Item("PointLight", "Luz", [p_color("Color", color),
                p_float("Brightness", brightness), p_float("Range", range_),
                p_bool("Shadows", False)])

def particulas(color_rate=14):
    return Item("ParticleEmitter", "Particulas", [
        p_float("Rate", color_rate), p_bool("Enabled", True),
        p_float("LightEmission", 0.8), p_float("LightInfluence", 0),
        p_float("ZOffset", 0.5)])

def caixa(nome, size, pos, color, mat="smooth", ry=0, rz=0, collide=True, transparency=0, children=None,
          cast_shadow=True):
    return part(nome, size, pos, color, mat, ry=ry, rz=rz, collide=collide,
                transparency=transparency, children=children, cast_shadow=cast_shadow)

def cilindro_v(nome, diametro, altura, pos, color, mat="smooth", collide=True, transparency=0, children=None):
    return disc(nome, diametro, altura, pos, color, mat, collide=collide,
                transparency=transparency, children=children)

def rot_local(x, z, ry, lx, lz):
    """Ponto local (lx,lz) girado por ry em volta de (x,z). Frente da casa = -Z local."""
    return (x + lx * math.cos(ry) + lz * math.sin(ry),
            z - lx * math.sin(ry) + lz * math.cos(ry))

def lampiao(x, z):
    return Item("Model", "Lampiao", [], [
        caixa("Base", (1.6, 0.8, 1.6), (x, 0.4, z), (70, 68, 80), "slate"),
        caixa("Poste", (0.55, 8.4, 0.55), (x, 4.6, z), (55, 52, 64), "slate"),
        caixa("Braco", (2.2, 0.4, 0.4), (x, 8.9, z), (55, 52, 64), "slate"),
        part("Globo", (1.7, 1.7, 1.7), (x, 8.2, z), (255, 214, 130), "neon",
             shape="ball", collide=False, children=[luz()]),
        part("Chapeu", (2.4, 1.0, 2.4), (x, 9.4, z), (70, 66, 92), "slate", shape="ball"),
    ])

def banco(x, z, ry=0):
    g = [caixa("Assento", (6, 0.5, 1.8), (x, 1.7, z), (140, 100, 62), "planks", ry=ry)]
    bx, bz = rot_local(x, z, ry, 0, 0.95)
    g.append(caixa("Encosto", (6, 1.8, 0.4), (bx, 2.9, bz), (140, 100, 62), "planks", ry=ry))
    for sgn in (-1, 1):
        px, pz = rot_local(x, z, ry, 2.5 * sgn, 0)
        g.append(caixa("Pe", (0.6, 1.7, 1.6), (px, 0.85, pz), (90, 64, 42), "wood", ry=ry))
    return Item("Model", "Banco", [], g)

def barril(x, z):
    return Item("Model", "Barril", [], [
        cilindro_v("Corpo", 2.6, 3.4, (x, 1.7, z), (138, 96, 58), "planks"),
        cilindro_v("Aro1", 2.75, 0.35, (x, 0.8, z), (70, 66, 74), "slate", collide=False),
        cilindro_v("Aro2", 2.75, 0.35, (x, 2.7, z), (70, 66, 74), "slate", collide=False),
    ])

def caixa_madeira(x, z, ry=0, s=3.0):
    return Item("Model", "Caixa", [], [
        caixa("Corpo", (s, s, s), (x, s / 2, z), (168, 128, 82), "planks", ry=ry),
        caixa("Tampa", (s + 0.25, 0.35, s + 0.25), (x, s + 0.15, z), (140, 104, 64), "wood", ry=ry),
    ])

def banca_mercado(x, z, ry, cor_toldo, nome="Mercado"):
    g = [caixa("Balcao", (10, 2.6, 5), (x, 1.3, z), (150, 108, 68), "planks", ry=ry)]
    for sx, sz in ((-4.6, -2.6), (4.6, -2.6), (-4.6, 2.6), (4.6, 2.6)):
        px, pz = rot_local(x, z, ry, sx, sz)
        g.append(caixa("Poste", (0.55, 7.6, 0.55), (px, 3.8, pz), (105, 74, 46), "wood", ry=ry))
    for i in range(5):
        lx = -4.4 + i * 2.2
        px, pz = rot_local(x, z, ry, lx, 0)
        cor = cor_toldo if i % 2 == 0 else (246, 240, 228)
        g.append(caixa("Toldo", (2.25, 0.35, 7.6), (px, 7.9, pz), cor, "smooth", ry=ry, collide=False))
    # mercadorias coloridas sobre o balcao
    cores = [(230, 90, 70), (245, 180, 70), (110, 190, 90), (150, 100, 220), (240, 120, 160)]
    for i, cor in enumerate(cores):
        px, pz = rot_local(x, z, ry, -3.6 + i * 1.8, -1.2)
        g.append(part("Mercadoria", (1.25, 1.25, 1.25), (px, 3.25, pz), cor, "smooth", shape="ball", collide=False))
    px, pz = rot_local(x, z, ry, 0, -3.1)
    g.append(caixa("PlacaBanca", (0.4, 3.4, 0.4), (px, 5.4, pz), (105, 74, 46), "wood", ry=ry,
                   children=[sign(nome, (255, 240, 200), (7.5, 1.8), (0, 1.6, 0))]))
    return Item("Model", "BancaMercado", [], g)

def cerca_run(x1, z1, x2, z2, cor=(132, 96, 60)):
    """Cerca de madeira entre dois pontos (postes + 2 travessas)."""
    dist = math.hypot(x2 - x1, z2 - z1)
    ry = math.atan2(x2 - x1, z2 - z1) + math.pi / 2
    g = []
    n = max(1, int(dist // 6))
    for i in range(n + 1):
        t = i / n
        g.append(caixa("PosteCerca", (0.55, 3.2, 0.55),
                       (x1 + (x2 - x1) * t, 1.6, z1 + (z2 - z1) * t), cor, "wood"))
    mx, mz = (x1 + x2) / 2, (z1 + z2) / 2
    for y in (1.1, 2.4):
        g.append(caixa("Travessa", (dist, 0.45, 0.3), (mx, y, mz), cor, "planks", ry=ry, collide=False))
    return Item("Model", "Cerca", [], g)

def muro_run(x1, z1, x2, z2, altura=13):
    dist = math.hypot(x2 - x1, z2 - z1)
    ry = math.atan2(x2 - x1, z2 - z1) + math.pi / 2
    mx, mz = (x1 + x2) / 2, (z1 + z2) / 2
    g = [caixa("Muro", (dist, altura, 3.2), (mx, altura / 2, mz), (168, 158, 148), "brick", ry=ry),
         caixa("TopoMuro", (dist, 1.4, 4.4), (mx, altura + 0.7, mz), (140, 130, 122), "slate", ry=ry)]
    n = max(1, int(dist // 9))
    for i in range(n + 1):
        t = i / n
        g.append(caixa("Ameia", (3.4, 2.6, 4.2),
                       (x1 + (x2 - x1) * t, altura + 2.6, z1 + (z2 - z1) * t),
                       (150, 140, 132), "brick", ry=ry))
    return Item("Model", "Muralha", [], g)

def torre(x, z, altura=30, cor_telhado=(96, 84, 150), nome="Torre"):
    g = [cilindro_v("Corpo", 15, altura, (x, altura / 2, z), (178, 168, 156), "brick"),
         cilindro_v("Varanda", 18.5, 2.2, (x, altura + 1, z), (150, 140, 130), "slate"),
         part("TelhadoCone", (altura * 0.55, 13, 13), (x, altura + 8.5, z), cor_telhado,
              "slate", shape="cylinder", rz=math.pi / 2)]
    # janelinhas brilhantes em volta
    for i in range(6):
        a = i * math.pi / 3
        g.append(caixa("JanelaTorre", (1.8, 3.2, 0.4),
                       (x + math.sin(a) * 7.6, altura * 0.68, z + math.cos(a) * 7.6),
                       (255, 220, 140), "neon", ry=a, collide=False))
    g.append(caixa("PortaTorre", (4, 7, 0.5), (x, 3.5, z - 7.6), (105, 72, 44), "wood"))
    g.append(part("CristalTorre", (2.4, 2.4, 2.4), (x, altura + altura * 0.28 + 2.5, z),
                  (255, 214, 130), "neon", shape="ball", collide=False, children=[luz(range_=30)]))
    return Item("Model", nome, [], g)

def arbusto(x, z, cor=(70, 150, 80), s=1.0):
    return Item("Model", "Arbusto", [], [
        part("Folha1", (3.6*s, 2.8*s, 3.6*s), (x, 1.3*s, z), cor, "grass", shape="ball"),
        part("Folha2", (2.6*s, 2.2*s, 2.6*s), (x + 1.6*s, 1.8*s, z + 0.8*s), cor, "grass", shape="ball"),
    ])

def flores(x, z):
    g = []
    cores = [(240, 110, 150), (250, 210, 90), (170, 130, 240), (245, 245, 245)]
    for i in range(6):
        dx = ((i * 37) % 7) - 3
        dz = ((i * 53) % 7) - 3
        g.append(caixa("Caule", (0.22, 1.1, 0.22), (x + dx, 0.55, z + dz), (70, 150, 80), "grass", collide=False))
        g.append(part("Flor", (0.85, 0.85, 0.85), (x + dx, 1.3, z + dz), cores[i % 4], "neon",
                      shape="ball", collide=False))
    return Item("Model", "Flores", [], g)

def pedra(x, z, s=4.0):
    return part("Pedra", (s, s * 0.75, s * 0.9), (x, s * 0.32, z), (140, 140, 148), "granite", shape="ball")

def pinheiro(x, z, cor=(46, 110, 70), s=1.0):
    g = [cilindro_v("Tronco", 1.7*s, 6*s, (x, 3*s, z), (100, 68, 44), "wood")]
    for i, (d, y) in enumerate(((11, 8), (8.5, 12), (5.5, 16))):
        g.append(part("CopaPinheiro", (7*s, d*s, d*s), (x, y*s, z), cor, "grass",
                      shape="cylinder", rz=math.pi / 2))
    return Item("Model", "Pinheiro", [], g)

def placa_rua(x, z, texto, ry=0):
    return Item("Model", "PlacaRua", [], [
        caixa("Poste", (0.5, 6.4, 0.5), (x, 3.2, z), (105, 74, 46), "wood"),
        caixa("Tabua", (6.4, 1.7, 0.35), (x, 5.9, z), (150, 108, 68), "planks", ry=ry,
              children=[sign(texto, (255, 244, 210), (7, 1.7), (0, 0.4, 0))]),
    ])

def house(x, z, ry, wall, roof, nome=None):
    g = []
    g.append(part("Fundacao", (18, 1.2, 16), (x, 0.6, z), (150, 145, 140), "concrete", ry=ry))
    # corpo, telhado (2 wedges), porta, janelas, chamine
    g.append(part("Parede", (16, 10, 14), (x, 5.6, z), wall, "planks", ry=ry))
    # telhado simplificado: bloco inclinado nao; usa 2 WedgePart girados
    for sgn in (-1, 1):
        # desloca no eixo local Z
        dx = math.sin(ry) * 3.5 * sgn
        dz = math.cos(ry) * 3.5 * sgn
        g.append(part("Telhado", (18, 5, 8.5), (x + dx, 12.5, z + dz), roof, "slate",
                      ry=ry + (0 if sgn > 0 else math.pi), cls="WedgePart"))
    dx = math.sin(ry) * -7.1; dz = math.cos(ry) * -7.1
    g.append(part("Porta", (3.4, 6, 0.4), (x + dx, 3, z + dz), (110, 72, 40), "wood", ry=ry))
    for sgn in (-1, 1):
        lx = math.cos(ry) * 4.5 * sgn; lz = -math.sin(ry) * 4.5 * sgn
        g.append(part("Janela", (2.6, 2.6, 0.35), (x + dx + lx, 6, z + dz + lz),
                      (255, 220, 130), "neon", ry=ry, collide=False))
    g.append(part("Chamine", (2, 5, 2), (x + 4, 14, z + 2), (140, 90, 80), "brick", ry=ry))
    # vigas de madeira na fachada + degrau + floreiras (detalhe medieval)
    for lx in (-7.6, 0, 7.6):
        px, pz = rot_local(x, z, ry, lx, -7.15)
        g.append(caixa("Viga", (0.8, 10, 0.5), (px, 5.6, pz), (105, 72, 44), "wood", ry=ry, collide=False))
    px, pz = rot_local(x, z, ry, 0, -8.2)
    g.append(caixa("Degrau", (5, 0.7, 2.4), (px, 0.35, pz), (160, 152, 142), "concrete", ry=ry))
    for sgn in (-1, 1):
        px, pz = rot_local(x, z, ry, 4.5 * sgn, -7.6)
        g.append(caixa("Floreira", (3.2, 0.9, 1.1), (px, 4.2, pz), (130, 88, 54), "wood", ry=ry, collide=False))
        g.append(part("FloresJanela", (2.8, 1.1, 0.9), (px, 5.0, pz), (235, 120, 160), "grass",
                      shape="ball", collide=False))
    if nome:
        px, pz = rot_local(x, z, ry, 0, -7.8)
        g.append(caixa("Letreiro", (0.4, 4.6, 0.4), (px, 8.6, pz), (105, 72, 44), "wood", ry=ry,
                       children=[sign(nome, (255, 238, 190), (8.5, 2.0), (0, 1.4, 0))]))
    return Item("Model", nome or "Casa", [], g)

def tree(x, z, leaf=(62, 140, 70), s=1.0):
    return Item("Model", "Arvore", [], [
        part("Tronco", (7*s, 1.6*s, 1.6*s), (x, 3.5*s, z), (105, 72, 45), "wood", shape="cylinder", rz=math.pi/2),
        part("Copa", (7*s, 7*s, 7*s), (x, 9.5*s, z), leaf, "grass", shape="ball"),
        part("CopaTopo", (4.5*s, 4.5*s, 4.5*s), (x, 13*s, z), leaf, "grass", shape="ball"),
    ])

def portal(name, x, z, color, text, ry=0):
    # portal grande: escada, pilares de pedra empilhados, arco, redemoinho
    # brilhante com particulas + luz, cristais e estandartes laterais.
    # A parte com o nome do portal (PortalGelo etc.) continua sendo a que
    # o servidor usa pra teleportar (CanTouch, sem colisao).
    g = []
    for i, (larg, prof) in enumerate(((17, 9), (14.5, 7), (12, 5))):
        g.append(caixa("DegrauPortal", (larg, 0.8, prof), (x, 0.4 + i * 0.8, z),
                       (158, 150, 160), "cobble", ry=ry))
    for sgn in (-1, 1):
        px, pz = rot_local(x, z, ry, 5.6 * sgn, 0)
        for nivel in range(4):
            g.append(caixa("PilarPortal", (2.7 - nivel * 0.18, 3.6, 2.7 - nivel * 0.18),
                           (px, 3.4 + nivel * 3.6, pz), (92, 86, 112), "slate", ry=ry))
        g.append(caixa("Capitel", (3.6, 1.2, 3.6), (px, 17.6, pz), (120, 112, 140), "marble", ry=ry))
        # estandarte colorido pendurado no pilar
        bx, bz = rot_local(x, z, ry, 5.6 * sgn, -1.9)
        g.append(caixa("Estandarte", (2.0, 6.5, 0.3), (bx, 12.6, bz), color, "smooth", ry=ry, collide=False))
        g.append(part("CristalPilar", (1.5, 1.5, 1.5), (px, 19.1, pz), color, "neon",
                      shape="ball", collide=False, children=[luz(color, 1.2, 26)]))
    g.append(caixa("ArcoPortal", (15.5, 2.4, 3.4), (x, 18.9, z), (92, 86, 112), "slate", ry=ry))
    g.append(caixa("ArcoPortal2", (11, 1.8, 3.0), (x, 20.9, z), (120, 112, 140), "marble", ry=ry))
    g.append(part("CristalArco", (2.6, 2.6, 2.6), (x, 23.2, z), color, "neon", shape="ball",
                  collide=False, children=[luz(color, 1.6, 34), particulas(10)]))
    # redemoinho: disco fino atras + a parte de teleporte na frente
    g.append(part("Redemoinho", (0.5, 11.5, 11.5), (x, 9.2, z), color, "neon", shape="cylinder",
                  ry=ry, collide=False, transparency=0.45))
    children = [sign(text, color, (10, 2.4), (0, 6.4, 0)),
                luz(color, 1.5, 30), particulas(18)]
    g.append(part(name, (10.5, 17, 3.2), (x, 8.5, z), color, "neon", ry=ry,
                  collide=False, transparency=0.32, children=children))
    return Item("Model", "Portal_" + name, [], g)

# v6.6: cercas baixas tematicas bem afastadas (a parede alta da v6.5
# ficou claustrofobica). Cerca visivel de ~5,5 studs a cx+-32 (antes
# parede de 14 a cx+-11): da pra ver o ceu e o cenario por cima.
# Acima da cerca, so na borda, colisao invisivel ate ~12 studs pra
# ninguem pular/cair pra fora do mapa.
TEMAS_PAREDE = {
    # tema: (cor cerca, material, cor topo, cor pilar, cor detalhe, tipo detalhe)
    "gelo":      ((165, 205, 232), "ice",    (205, 232, 245), (130, 185, 222), (140, 225, 255), "cristal"),
    "vulcao":    ((52, 46, 50),    "slate",  (78, 66, 64),    (40, 36, 40),    (255, 110, 40),  "chama"),
    "sombria":   ((66, 54, 96),    "slate",  (92, 74, 130),   (52, 42, 78),    (185, 130, 255), "cristal"),
    "floresta":  ((74, 128, 70),    "grass",  (56, 105, 54),   (105, 74, 46),   (110, 200, 95),  "folha"),
    "deserto":   ((198, 165, 115), "sand",   (178, 145, 95),  (185, 152, 100), (255, 176, 92),  "chama"),
    "cristal":   ((120, 200, 230), "ice",    (170, 235, 252), (90, 160, 205),  (140, 240, 255), "cristal"),
    "cemiterio": ((104, 106, 118), "granite",(70, 72, 84),    (88, 90, 102),   (200, 205, 225), "tumulo"),
}

def _cerca(g, tema, cor, mat, topo, pilar_cor, detalhe, tipo, ybase,
           size, pos, horiz):
    """Um trecho de cerca baixa + colisao invisivel acima dela.
    horiz=True: trecho ao longo de X (fundo); False: ao longo de Z."""
    comp = size[0] if horiz else size[2]
    x, z = pos
    def tam(larg, alt):
        return (comp, alt, larg) if horiz else (larg, alt, comp)
    if tema == "cemiterio":
        # muretinha de pedra + grade de ferro baixa em cima
        g.append(caixa("CercaMundo", tam(3, 3.2), (x, ybase + 1.6, z), cor, mat))
        g.append(caixa("GradeFerro", tam(0.7, 2.3), (x, ybase + 4.35, z),
                       (42, 44, 54), "granite", transparency=0.3))
        g.append(caixa("CorrimaoGrade", tam(1.1, 0.6), (x, ybase + 5.8, z),
                       (42, 44, 54), "granite"))
    else:
        g.append(caixa("CercaMundo", tam(3.2, 5.5), (x, ybase + 2.75, z), cor, mat,
                       transparency=0.25 if tema == "cristal" else 0))
        g.append(caixa("TopoCerca", tam(4.0, 0.9), (x, ybase + 5.9, z), topo, mat))
        # faixa do tema correndo a cerca (lava/roxa/cristal brilha)
        g.append(caixa("FaixaCerca", tam(3.4, 0.7), (x, ybase + 4.4, z), detalhe,
                       "neon" if tipo in ("chama", "cristal") else mat, collide=False))
    g.append(caixa("BaseCerca", tam(4.4, 1.4), (x, ybase + 0.7, z), pilar_cor, mat))
    # colisao invisivel acima da cerca (ate ~12 studs do chao): segura
    # o pulo sem fechar a vista. So existe nesta borda afastada.
    g.append(caixa("ColisaoInvisivel", tam(2, 7), (x, ybase + 9, z), (255, 255, 255),
                   "smooth", transparency=1, cast_shadow=False))

def paredes_mundo(cx, tema):
    cor, mat, topo, pilar_cor, detalhe, tipo = TEMAS_PAREDE[tema]
    g = []
    meia = 32                   # cerca a cx+-32 (area livre de 64 de largura)
    z0, z1 = -72, 68            # pontas (centro das cercas de fundo)
    comp = z1 - z0              # 140
    zm = (z0 + z1) / 2
    ybase = 2                   # chao da ilha
    for sgn in (-1, 1):         # cercas laterais afastadas
        _cerca(g, tema, cor, mat, topo, pilar_cor, detalhe, tipo, ybase,
               (3.2, 5.5, comp), (cx + meia * sgn, zm), horiz=False)
    for z in (z0, z1):          # fundo (atras do chefao) e inicio (atras do portal)
        _cerca(g, tema, cor, mat, topo, pilar_cor, detalhe, tipo, ybase,
               (2 * meia + 3, 5.5, 3.2), (cx, z), horiz=True)
    # pilares baixos e espacados com detalhe do tema + cantos
    posicoes = [(cx + meia * sgn, z) for sgn in (-1, 1)
                for z in (-72, -38, -4, 30, 68)]
    for i, (x, z) in enumerate(posicoes):
        g.append(caixa("PilarCerca", (4.2, 8, 4.2), (x, ybase + 4, z), pilar_cor, mat))
        g.append(caixa("CapitelCerca", (5.0, 1.1, 5.0), (x, ybase + 8.5, z), topo, mat))
        canto = z in (-72, 68)
        if tipo == "tumulo":
            g.append(caixa("TumuloPilar", (2.4, 3.4, 0.8), (x, ybase + 10.7, z),
                           (168, 166, 180), "granite"))
        elif tipo == "folha":
            g.append(part("CopaPilar", (5.2, 5.2, 5.2), (x, ybase + 11.4, z), detalhe,
                          "grass", shape="ball"))
        else:
            filhos = [luz(detalhe, 1.0, 24)] if canto else []
            g.append(part("DetalhePilar", (2.2, 2.2, 2.2), (x, ybase + 10.2, z), detalhe,
                          "neon", shape="ball", collide=False, children=filhos))
    return Item("Model", "CercasMundo", [], g)

def island(cx, ground, accent, name, portal_color, deco, tema="gelo",
           idx=1, next_name="Vila do Paulo", next_color=(255, 220, 140)):
    items = [
        part("Plataforma", (134, 4, 150), (cx, 0, 0), ground, "smooth"),
        part("Borda", (140, 3, 156), (cx, -2.8, 0), accent, "slate"),
        disc("PracaIlha", 34, 0.6, (cx, 2.3, 34), accent, "cobble"),
        caixa("EstradaIlha", (14, 0.5, 122), (cx, 2.25, -4), accent, "cobble"),
        portal("PortalVoltar", cx, 56, portal_color, "Voltar para a Vila"),
    ]
    # v6.6: cercas baixas afastadas (sem cair do mapa, sem claustrofobia)
    items.append(paredes_mundo(cx, tema))
    # portao do chefao no fim (z=-64), dentro das paredes
    for sgn in (-1, 1):
        items.append(caixa("PilarPortao", (3.4, 15, 3.4), (cx + 8.2 * sgn, 9.5, -64),
                           (92, 86, 112), "slate"))
        items.append(part("CristalPortao", (2.2, 2.2, 2.2), (cx + 8.2 * sgn, 18.2, -64),
                          portal_color, "neon", shape="ball", collide=False,
                          children=[luz(portal_color, 1.3, 28)]))
    items.append(caixa("ArcoPortao", (20, 2.6, 3.6), (cx, 17.6, -64), (92, 86, 112), "slate"))
    # v6.7: portal de verdade no fim do caminho. Comeca FECHADO:
    # barreira de pedra tapando o portao + disco do portal invisivel.
    # Ao derrotar o chefao, o servidor some com a barreira (fade),
    # acende o disco giratorio na cor do proximo mundo (luz +
    # particulas) e troca a placa pra "-> proximo mundo (aberto!)".
    # Nomes com o indice do mundo pro servidor achar cada um.
    items.append(caixa(f"BarreiraPortao{idx}", (13.5, 14, 1.2), (cx, 9, -64),
                       (52, 48, 66), "slate", transparency=0.12))
    items.append(part(f"PortalFim{idx}", (0.6, 12.5, 12.5), (cx, 8.2, -64.8),
                      next_color, "neon", shape="cylinder", ry=math.pi / 2,
                      collide=False, transparency=1,
                      children=[luz(next_color, 1.8, 34), particulas(26)]))
    items.append(part(f"PlacaPortalFim{idx}", (0.2, 0.2, 0.2), (cx, 15.4, -62.4),
                      (255, 255, 255), "smooth", collide=False, transparency=1,
                      cast_shadow=False,
                      children=[sign("Derrote o chefao para abrir o portal!",
                                     (255, 205, 140), (16, 2.8), (0, 0, 0))]))
    items.append(part("PlacaPortao", (2, 9, 2), (cx + 7.6, 6.5, -58), (110, 78, 48), "wood",
                      children=[sign("Chefao no fim do caminho!", (255, 220, 150),
                                     (11, 2.6), (0, 2.4, 0))]))
    items.append(part("PlacaInicio", (2, 9, 2), (cx - 7.6, 6.5, 44), (110, 78, 48), "wood",
                      children=[sign(name + " - siga o caminho reto", (255, 255, 255),
                                     (12, 2.6), (0, 2.4, 0))]))
    items.append(part("Totem", (2, 10, 2), (cx + 7.6, 7, 42), accent, "slate",
                      children=[sign(name, (255, 255, 255), (11, 2.6), (0, 2.4, 0))]))
    # lampioes/tochas ao longo da estrada da ilha
    for dx, dz in [(-8.6, 20), (8.6, 20), (-8.6, -12), (8.6, -12), (-8.6, -44), (8.6, -44)]:
        items.append(lampiao(cx + dx, dz))
    spots = [(-52, -48), (52, -52), (-58, 12), (58, 6), (-30, -62), (30, -62), (-58, -28), (58, -34)]
    if tema == "gelo":
        # cristais de gelo + pinheiros nevados + boneco de neve
        for i, (dx, dz) in enumerate(spots):
            h = 12 + (i % 3) * 6
            items.append(part("CristalGelo", (h, 5.5, 5.5), (cx + dx, 2 + h / 2, dz), deco, "ice",
                              shape="cylinder", rz=math.pi / 2))
            items.append(part("PontaGelo", (3.2, 3.2, 3.2), (cx + dx, 2 + h + 1.4, dz),
                              (190, 235, 255), "neon", shape="ball", collide=False))
        for dx, dz in [(-42, 34), (42, 34), (-62, -8), (62, -16), (-24, 58), (24, 58)]:
            items.append(pinheiro(cx + dx, dz, (120, 190, 205), 1.05))
        items.append(Item("Model", "BonecoNeve", [], [
            part("CorpoNeve", (5, 5, 5), (cx + 16, 4.4, 40), (222, 232, 240), "smooth", shape="ball"),
            part("CabecaNeve", (3.4, 3.4, 3.4), (cx + 16, 8.4, 40), (222, 232, 240), "smooth", shape="ball"),
            caixa("Nariz", (0.5, 0.5, 2.2), (cx + 16, 8.4, 37.6), (245, 130, 50), "smooth", collide=False),
        ]))
        items.append(disc("LagoGelo", 30, 0.6, (cx - 40, 2.3, -6), (170, 225, 250), "ice", collide=False, transparency=0.15))
    elif tema == "vulcao":
        # pedras de lava, tochas, fissuras brilhantes
        for i, (dx, dz) in enumerate(spots):
            h = 10 + (i % 3) * 5
            items.append(pedra(cx + dx, dz, 7 + (i % 3) * 2))
            items.append(part("Brasa", (3, 3, 3), (cx + dx, 2 + h * 0.55, dz),
                              (255, 120, 45), "neon", shape="ball", collide=False,
                              children=[luz((255, 130, 60), 1.2, 24), particulas(8)]))
        for dx, dz in [(-40, 36), (40, 36), (-60, -6), (60, -14)]:
            items.append(pinheiro(cx + dx, dz, (90, 66, 58), 0.95))
        for dx, dz in [(-32, -18), (30, -26), (0, -6), (-52, 22), (52, 26)]:
            items.append(disc("Lava", 19, 0.7, (cx + dx, 2.35, dz), (255, 95, 30), "neon",
                              collide=False, children=[luz((255, 110, 45), 1.0, 26)]))
        items.append(caixa("PonteLava", (7, 1, 30), (cx, 3.0, -16), (120, 92, 72), "planks"))
    elif tema in ("floresta", "deserto", "cristal", "cemiterio"):
        for i, (dx, dz) in enumerate(spots):
            h = 11 + (i % 3) * 5
            items.append(part("MarcoTema", (h, 5, 5), (cx + dx, 2 + h / 2, dz), deco, "slate",
                              shape="cylinder", rz=math.pi / 2))
            items.append(part("PontaTema", (3.2, 3.2, 3.2), (cx + dx, 2 + h + 1.4, dz),
                              portal_color, "neon", shape="ball", collide=False,
                              children=[luz(portal_color, 1.0, 22), particulas(6)]))
        for dx, dz in [(-42, 34), (42, 34), (-62, -8), (62, -16), (-24, 58), (24, 58)]:
            items.append(pinheiro(cx + dx, dz, accent, 1.0))
        for dx, dz in [(-36, -44), (36, -46), (-48, 18), (48, 20)]:
            items.append(pedra(cx + dx, dz, 6.0))
    else:  # sombria: arvores mortas, tumulos, cristais roxos, neblina de particulas
        for i, (dx, dz) in enumerate(spots):
            h = 12 + (i % 3) * 5
            items.append(part("CristalSombrio", (h, 5, 5), (cx + dx, 2 + h / 2, dz), deco, "slate",
                              shape="cylinder", rz=math.pi / 2))
            items.append(part("PontaSombria", (3.4, 3.4, 3.4), (cx + dx, 2 + h + 1.5, dz),
                              (185, 130, 255), "neon", shape="ball", collide=False,
                              children=[luz((160, 105, 255), 1.1, 24), particulas(7)]))
        for dx, dz in [(-42, 34), (42, 34), (-62, -8), (62, -16), (-24, 58), (24, 58)]:
            items.append(pinheiro(cx + dx, dz, (74, 58, 104), 1.0))
        for i, (dx, dz) in enumerate([(-36, -44), (-26, -50), (36, -46), (46, -40), (-48, 18), (48, 20)]):
            items.append(caixa("Tumulo", (3.2, 4.6, 0.8), (cx + dx, 4.2, dz), (150, 148, 162),
                               "granite", ry=math.radians(i * 17)))
            items.append(caixa("BaseTumulo", (4.2, 1.0, 2.6), (cx + dx, 2.5, dz), (120, 118, 134), "slate"))
        items.append(disc("LagoSombrio", 28, 0.6, (cx + 40, 2.3, -4), (96, 70, 150), "neon",
                          collide=False, transparency=0.35))
    return Item("Model", name.replace(" ", "_"), [], items)

def rua(items, x, z, larg, comp, ry=0, cor=(176, 162, 142), mat="cobble", nome="Rua"):
    items.append(caixa(nome, (larg, 0.55, comp), (x, 0.28, z), cor, mat, ry=ry))
    # meios-fios dos dois lados
    for sgn in (-1, 1):
        px, pz = rot_local(x, z, ry, (larg / 2 + 0.7) * sgn, 0)
        items.append(caixa("MeioFio", (1.3, 0.9, comp), (px, 0.45, pz), (150, 144, 136), "concrete", ry=ry))

def faixa_pedestre(items, x, z, ry=0):
    for i in range(5):
        px, pz = rot_local(x, z, ry, -6 + i * 3, 0)
        items.append(caixa("Faixa", (1.7, 0.62, 7), (px, 0.32, pz), (242, 240, 232), "smooth", ry=ry, collide=False))

def carroca(x, z, ry=0):
    g = [caixa("Cacamba", (7, 2.2, 4.4), (x, 3.0, z), (150, 108, 68), "planks", ry=ry)]
    for sx, sz in ((-2.6, -2.5), (2.6, -2.5), (-2.6, 2.5), (2.6, 2.5)):
        px, pz = rot_local(x, z, ry, sx, sz)
        g.append(part("Roda", (0.7, 3.2, 3.2), (px, 1.6, pz), (96, 66, 42), "wood",
                      shape="cylinder", ry=ry))
    for sgn in (-1, 1):
        px, pz = rot_local(x, z, ry, 5.6, 1.4 * sgn)
        g.append(caixa("Vara", (4.6, 0.45, 0.45), (px, 2.2, pz), (105, 74, 46), "wood", ry=ry))
    g.append(part("Feno", (4.6, 2.6, 3.6), (x, 5.2, z), (232, 196, 105), "grass", shape="ball"))
    return Item("Model", "Carroca", [], g)

def build_vila_extra(items):
    # ---------- ruas e estradas ----------
    rua(items, -96, 0, 15, 128, ry=math.pi / 2, nome="RuaOeste")    # leste-oeste
    rua(items, 96, 0, 15, 128, ry=math.pi / 2, nome="RuaLeste")
    rua(items, 0, -92, 15, 118, nome="EstradaNorte")                 # praca -> campo
    rua(items, 0, 82, 15, 96, nome="EstradaPortais")                 # praca -> portais/portao
    rua(items, -64, 48, 11, 76, ry=math.pi / 2, cor=(190, 168, 130), mat="sand", nome="RuaMercado")
    rua(items, 64, 48, 11, 76, ry=math.pi / 2, cor=(190, 168, 130), mat="sand", nome="RuaMercado2")
    rua(items, -64, -48, 11, 76, ry=math.pi / 2, cor=(190, 168, 130), mat="sand", nome="RuaTaverna")
    rua(items, 64, -48, 11, 76, ry=math.pi / 2, cor=(190, 168, 130), mat="sand", nome="RuaFerraria")
    # anel da praca
    items.append(disc("AnelPraca", 70, 0.5, (0, 0.22, 0), (168, 154, 134), "cobble"))
    items.append(disc("PracaCentro", 58, 0.62, (0, 0.34, 0), (200, 186, 162), "cobble"))
    for x, z, ry in ((-38, 0, 0), (38, 0, 0), (0, -38, math.pi / 2), (0, 38, math.pi / 2)):
        faixa_pedestre(items, x, z, ry)
    items.append(placa_rua(13, -36, "Campo de Monstros"))
    items.append(placa_rua(13, 40, "Estrada dos Portais"))
    items.append(placa_rua(-40, 13, "Mercado", math.pi / 2))
    items.append(placa_rua(40, -13, "Taverna e Ferraria", math.pi / 2))

    # ---------- mais casas (total 12) ----------
    extras = [(-100, -38, -math.pi/2, (238, 226, 205), (150, 84, 60), "Padaria"),
              (100, -38, math.pi/2, (226, 234, 240), (84, 104, 150), None),
              (-100, 66, -math.pi/2, (242, 232, 214), (104, 150, 96), None),
              (100, 66, math.pi/2, (240, 224, 206), (160, 96, 120), "Alquimista"),
              (-72, 112, 0, (232, 238, 226), (120, 90, 160), None),
              (72, 112, 0, (244, 230, 208), (176, 116, 56), None)]
    for hx, hz, ry, wall, roof, nome in extras:
        items.append(house(hx, hz, ry, wall, roof, nome))

    # ---------- mercado, poco, bancos, barris ----------
    items.append(banca_mercado(-44, 44, math.radians(45), (205, 70, 70), "Frutas"))
    items.append(banca_mercado(44, 44, math.radians(-45), (70, 120, 205), "Pocoes"))
    items.append(banca_mercado(-44, -44, math.radians(135), (90, 175, 95), "Ervas"))
    items.append(banca_mercado(44, -44, math.radians(-135), (150, 95, 205), "Cristais"))
    # poco de pedra
    items.append(Item("Model", "Poco", [], [
        cilindro_v("ParedePoco", 7.5, 3.4, (30, 1.7, -30), (158, 150, 144), "brick"),
        disc("AguaPoco", 6.2, 0.5, (30, 3.2, -30), (80, 175, 235), "smooth", collide=False, transparency=0.2),
        caixa("PostePocoE", (0.6, 7.5, 0.6), (26.8, 3.75, -30), (105, 74, 46), "wood"),
        caixa("PostePocoD", (0.6, 7.5, 0.6), (33.2, 3.75, -30), (105, 74, 46), "wood"),
        caixa("TelhadoPoco", (9.5, 0.5, 6), (30, 7.9, -30), (150, 84, 60), "slate"),
        barril(36.5, -26),
    ]))
    for x, z, ry in ((-24, 16, 0.7), (24, 16, -0.7), (-24, -16, 2.4), (24, -16, -2.4),
                     (-58, 8, math.pi/2), (58, -8, -math.pi/2)):
        items.append(banco(x, z, ry))
    for x, z in ((-56, -24), (-53, -27), (56, -24), (52, 30), (-52, 30), (64, 96), (-64, 96)):
        items.append(barril(x, z))
    for x, z, ry in ((-58, 26, 0.4), (58, 26, -0.3), (48, -56, 0.2), (-48, -56, 0.9), (84, 96, 0.5)):
        items.append(caixa_madeira(x, z, ry))
    items.append(carroca(-62, 16, math.pi / 2))
    items.append(carroca(66, 58, 0.3))

    # ---------- igreja com torre do relogio (noroeste) ----------
    items.append(house(-118, -92, math.radians(35), (240, 236, 226), (96, 84, 150), "Igreja"))
    items.append(torre(-138, -112, 38, (96, 84, 150), "TorreRelogio"))
    items.append(caixa("CruzV", (0.7, 6, 0.7), (-138, 62, -112), (255, 220, 140), "neon", collide=False))
    items.append(caixa("CruzH", (3.6, 0.7, 0.7), (-138, 63, -112), (255, 220, 140), "neon", collide=False))
    items.append(disc("Relogio", 7, 0.6, (-138, 30, -119.8), (250, 246, 232), "marble"))

    # ---------- moinho (nordeste) ----------
    moinho = [cilindro_v("CorpoMoinho", 17, 30, (122, 15, -104), (226, 214, 196), "planks"),
              part("TelhadoMoinho", (13, 15, 15), (122, 36.5, -104), (150, 84, 60), "slate",
                   shape="cylinder", rz=math.pi / 2),
              caixa("PortaMoinho", (4.4, 7.5, 0.6), (122, 3.75, -112.8), (105, 72, 44), "wood",
                    children=[sign("Moinho", (255, 240, 200), (7.5, 1.9), (0, 5.4, 0))])]
    for i in range(4):
        a = math.radians(45 + i * 90)
        moinho.append(caixa("PaMoinho", (2.6, 19, 0.45),
                            (122 + math.sin(a) * 9.5, 33 + math.cos(a) * 9.5, -114.5),
                            (244, 238, 224), "smooth", rz=a, collide=False))
    moinho.append(part("EixoMoinho", (2.6, 2.6, 2.6), (122, 33, -114.5), (105, 74, 46), "wood", shape="ball"))
    items.append(Item("Model", "Moinho", [], moinho))

    # ---------- fazenda (leste): celeiro, silo, trigo, feno ----------
    items.append(house(122, 34, math.pi / 2, (196, 84, 70), (120, 70, 52), "Celeiro"))
    items.append(Item("Model", "Silo", [], [
        cilindro_v("CorpoSilo", 9, 24, (138, 12, 52), (196, 198, 204), "concrete"),
        part("TopoSilo", (7, 9.6, 9.6), (138, 27.5, 52), (150, 84, 60), "slate",
             shape="cylinder", rz=math.pi / 2)]))
    items.append(caixa("TerraPlantada", (44, 0.5, 34), (112, 0.25, 82), (128, 96, 66), "sand"))
    for gx in range(7):
        for gz in range(5):
            items.append(caixa("Trigo", (1.5, 3.4, 1.5),
                               (94 + gx * 6, 1.9, 69 + gz * 6.2), (236, 200, 105), "grass", collide=False))
    for x, z in ((88, 100), (104, 102), (128, 98)):
        items.append(part("FenoRedondo", (5.5, 5.5, 5.5), (x, 2.75, z), (232, 196, 105), "grass",
                          shape="cylinder", ry=0.6))
    items.append(cerca_run(88, 62, 136, 62))
    items.append(cerca_run(88, 62, 88, 104))
    items.append(cerca_run(88, 104, 136, 104))

    # ---------- estabulo (oeste) ----------
    estabulo = []
    for sx, sz in ((-10, -7), (10, -7), (-10, 7), (10, 7)):
        estabulo.append(caixa("PosteEstabulo", (0.9, 10, 0.9), (-118 + sx, 5, 88 + sz), (105, 74, 46), "wood"))
    estabulo.append(caixa("TelhadoEstabulo", (25, 0.7, 19), (-118, 10.6, 88), (150, 84, 60), "slate"))
    estabulo.append(caixa("FundoEstabulo", (22, 8, 0.8), (-118, 4, 95.4), (170, 132, 92), "planks"))
    estabulo.append(part("FenoEstabulo", (6, 3.4, 5), (-124, 1.7, 88), (232, 196, 105), "grass", shape="ball"))
    estabulo.append(part("FenoEstabulo2", (5, 3, 4.4), (-112, 1.5, 90), (232, 196, 105), "grass", shape="ball"))
    estabulo.append(caixa("PlacaEstabulo", (0.4, 4, 0.4), (-118, 8, 80.4), (105, 74, 46), "wood",
                          children=[sign("Estabulo", (255, 240, 200), (7.5, 1.9), (0, 1.6, 0))]))
    items.append(Item("Model", "Estabulo", [], estabulo))
    items.append(cerca_run(-136, 74, -100, 74))
    items.append(cerca_run(-136, 74, -136, 102))

    # ---------- rio + ponte (leste) ----------
    items.append(caixa("LeitoRio", (17, 0.6, 300), (152, 0.1, -8), (196, 178, 138), "sand"))
    items.append(caixa("Rio", (13, 0.7, 300), (152, 0.45, -8), (84, 178, 238), "glass",
                      collide=False, transparency=0.28))
    ponte = [caixa("TabuleiroPonte", (26, 1.1, 13), (152, 2.2, 0), (150, 112, 72), "planks")]
    for sgn in (-1, 1):
        ponte.append(caixa("GuardaPonte", (26, 0.55, 0.55), (152, 4.6, 6.1 * sgn), (105, 74, 46), "wood"))
        for dx in (-11, -5.5, 0, 5.5, 11):
            ponte.append(caixa("PostePonte", (0.6, 2.6, 0.6), (152 + dx, 3.4, 6.1 * sgn), (105, 74, 46), "wood"))
    for dx in (-8, 8):
        ponte.append(caixa("PilarPonte", (3.4, 3.2, 11), (152 + dx, 0.8, 0), (158, 150, 144), "brick"))
    items.append(Item("Model", "Ponte", [], ponte))
    for x, z in ((140, -52), (164, -38), (141, 44), (163, 62), (140, 96)):
        items.append(pedra(x, z, 4.5))
        items.append(arbusto(x - 4, z + 5))

    # ---------- muralha, portao sul e torres de guarda ----------
    items.append(muro_run(-162, -158, 162, -158))
    items.append(muro_run(-162, -158, -162, 138))
    items.append(muro_run(162, -158, 162, -11))  # abertura da ponte
    items.append(muro_run(162, 11, 162, 138))
    items.append(muro_run(-162, 138, -15, 138))
    items.append(muro_run(15, 138, 162, 138))
    portao = []
    for sgn in (-1, 1):
        portao.append(caixa("PilarPortao", (5, 21, 5), (13.5 * sgn, 10.5, 138), (168, 158, 148), "brick"))
        portao.append(caixa("EstandartePortao", (3.2, 9, 0.35), (13.5 * sgn, 14.5, 135.2),
                            (150, 90, 220), "smooth", collide=False))
        portao.append(part("TochaPortao", (1.7, 1.7, 1.7), (13.5 * sgn, 22.6, 138),
                           (255, 176, 92), "neon", shape="ball", collide=False,
                           children=[luz((255, 180, 100), 1.3, 28), particulas(9)]))
    portao.append(caixa("ArcoPortao", (33, 4.4, 5.6), (0, 22.6, 138), (150, 140, 132), "slate",
                        children=[sign("Vila do Paulo", (255, 232, 170), (13, 3.0), (0, 3.4, 0))]))
    portao.append(caixa("ArcoPortaoTopo", (24, 3, 5), (0, 26.2, 138), (120, 112, 140), "marble"))
    items.append(Item("Model", "PortaoSul", [], portao))
    for x, z in ((-162, 138), (162, 138), (-162, -158), (162, -158)):
        items.append(torre(x, z, 27, (150, 84, 60), "TorreGuarda"))

    # ---------- lampioes das ruas ----------
    for x, z in [(-11, -52), (11, -86), (-11, -120), (11, 52), (-11, 86), (11, 120),
                 (-52, 11), (-86, -11), (-120, 11), (52, -11), (86, 11), (120, -11),
                 (-44, 56), (44, 56), (-44, -56), (44, -56)]:
        items.append(lampiao(x, z))

    # ---------- natureza espalhada (sem tapar rua/praca/casas) ----------
    casas_xy = [(-48, -30), (48, -30), (-55, 25), (55, 25), (-35, 62), (35, 62),
                (-100, -38), (100, -38), (-100, 66), (100, 66), (-72, 112), (72, 112),
                (-118, -92), (122, -104), (122, 34), (-118, 88)]
    arvores = 0
    for gx in range(-148, 149, 24):
        for gz in range(-146, 131, 24):
            x = gx + ((gx * 7 + gz * 13) % 9) - 4
            z = gz + ((gx * 11 + gz * 5) % 9) - 4
            if abs(x) < 44 and abs(z) < 44: continue          # praca
            if abs(x) < 15 or abs(z) < 15: continue           # ruas principais
            if abs(z - 48) < 11 or abs(z + 48) < 11: continue # ruas do mercado
            if z > 66 and abs(x) < 58: continue               # portais
            if z < -56 and abs(x) < 84: continue              # campo de monstros
            if x > 134: continue                              # rio
            if any(math.hypot(x - hx, z - hz) < 21 for hx, hz in casas_xy): continue
            if (gx // 24 + gz // 24) % 3 == 0:
                items.append(pinheiro(x, z, s=0.95))
            else:
                items.append(tree(x, z, s=0.9 + ((gx + gz) % 3) * 0.12))
            arvores += 1
    for x, z in [(-36, 28), (36, 28), (-28, -36), (64, 20), (-64, -20), (84, -64),
                 (-84, 64), (28, 68), (-28, 68), (118, -58), (-118, -58)]:
        items.append(arbusto(x, z))
        items.append(flores(x + 5, z + 4))
    for x, z, s in [(-76, -72, 6), (76, -72, 5), (-132, 28, 7), (64, 122, 5), (-64, 122, 6)]:
        items.append(pedra(x, z, s))

    # ---------- montanhas e nuvens ao fundo ----------
    for i in range(16):
        a = i * math.pi / 8
        r = 205 + (i % 3) * 12
        h = 52 + (i % 4) * 14
        items.append(part("Montanha", (h, 62, 62), (math.cos(a) * r, h / 2 - 6, math.sin(a) * r),
                          (116, 124, 150), "slate", shape="cylinder", rz=math.pi / 2))
        items.append(part("NeveMontanha", (16, 30, 30), (math.cos(a) * r, h - 12, math.sin(a) * r),
                          (205, 216, 232), "smooth", shape="cylinder", rz=math.pi / 2))
    for i, (x, z, y) in enumerate([(-120, -90, 88), (60, -140, 96), (140, 40, 90),
                                   (-60, 120, 92), (0, -40, 104), (-170, 30, 98)]):
        nuvem = [part("Nuvem", (34, 8, 18), (x, y, z), (228, 220, 214), "smooth",
                      shape="ball", collide=False, transparency=0.18),
                 part("Nuvem2", (22, 7, 15), (x + 16, y + 2.5, z + 3), (228, 220, 214), "smooth",
                      shape="ball", collide=False, transparency=0.18)]
        items.append(Item("Model", "Nuvem", [], nuvem))
    return arvores

def build_workspace():
    items = []
    # chao da vila
    items.append(part("Baseplate", (500, 2, 500), (0, -1, 0), (72, 126, 64), "grass"))
    items.append(disc("Praca", 62, 0.8, (0, 0.4, 0), (196, 182, 160), "cobble"))
    items.append(part("CaminhoNorte", (12, 0.5, 90), (0, 0.25, -75), (186, 170, 140), "cobble"))
    items.append(part("CaminhoSul", (12, 0.5, 60), (0, 0.25, 55), (186, 170, 140), "cobble"))
    # fonte
    fountain = [
        disc("Bacia", 20, 2.4, (0, 1.6, 0), (150, 155, 170), "marble"),
        disc("Agua", 17, 0.8, (0, 2.6, 0), (80, 180, 240), "smooth", collide=False, transparency=0.25),
        disc("PilarFonte", 3, 9, (0, 6, 0), (170, 175, 190), "marble"),
        disc("TopoFonte", 7, 1.6, (0, 10.8, 0), (150, 155, 170), "marble"),
        part("CristalFonte", (2.2, 2.2, 2.2), (0, 13.2, 0), (150, 110, 255), "neon", shape="ball", collide=False,
             children=[sign("Vila do Paulo - Eudora", (255, 230, 160), (12, 2.6), (0, 2.6, 0))]),
    ]
    items.append(Item("Model", "Fonte", [], fountain))
    # spawn na fonte
    items.append(Item("SpawnLocation", "SpawnFonte", [
        p_bool("Anchored", True), p_bool("CanCollide", True), p_bool("Neutral", True),
        p_color("Color", (120, 200, 120)), p_token("Material", MAT["smooth"]),
        p_vec3("size", (10, 1, 10)), p_cframe((0, 1.3, 14)), p_float("Transparency", 0.4),
        p_int("Duration", 0)]))
    # casas em volta da praca
    houses = [(-48, -30, math.radians(50), (240, 225, 200), (170, 70, 55), "Taverna"),
              (48, -30, math.radians(-50), (225, 235, 245), (70, 90, 160), "Ferraria"),
              (-55, 25, math.radians(95), (245, 230, 210), (120, 80, 160), None),
              (55, 25, math.radians(-95), (235, 220, 200), (60, 140, 90), None),
              (-35, 62, math.radians(160), (240, 228, 215), (180, 110, 50), None),
              (35, 62, math.radians(-160), (228, 238, 228), (150, 60, 80), "Guilda dos Herois")]
    for hx, hz, ry, wall, roof, nome in houses:
        items.append(house(hx, hz, ry, wall, roof, nome))
    # arvores e lampioes
    for tx, tz in [(-30, -55), (30, -55), (-70, -5), (70, -5), (-70, 55), (70, 55),
                   (-25, 85), (25, 85), (-90, -70), (90, -70), (-90, 30), (90, 30)]:
        items.append(tree(tx, tz))
    for lx, lz in [(-18, -18), (18, -18), (-18, 18), (18, 18)]:
        items.append(lampiao(lx, lz))
    items.append(Item("Model", "Forja", [], [
        caixa("Forno", (6, 6.5, 6), (60, 3.25, -18), (140, 100, 88), "brick"),
        caixa("BocaForno", (3.4, 3, 0.6), (60, 2.6, -21.2), (255, 140, 60), "neon", collide=False,
              children=[luz((255, 150, 70), 1.4, 26), particulas(10)]),
        caixa("BigornaBase", (3.6, 1.8, 2.2), (53, 0.9, -16), (105, 74, 46), "wood"),
        caixa("Bigorna", (4.2, 1.1, 1.6), (53, 2.35, -16), (90, 92, 104), "granite"),
        barril(64, -14),
    ]))
    # campo de monstros ao norte (placa + cerca simples)
    items.append(part("PlacaCampo", (2, 9, 2), (-10, 4.5, -62), (110, 78, 48), "wood",
                      children=[sign("Campo de monstros", (255, 240, 190), (10, 2.4), (0, 2.2, 0))]))
    for fx in range(-60, 61, 10):
        if abs(fx) > 8:
            items.append(part("Cerca", (9.5, 2.6, 0.6), (fx, 1.3, -62), (130, 95, 60), "wood"))
    # chao do campo de monstros (terra) + area dos portais (pedra)
    items.append(part("ChaoCampo", (150, 0.5, 80), (0, 0.25, -105), (150, 128, 92), "sand"))
    items.append(part("ChaoPortais", (110, 0.5, 46), (0, 0.25, 92), (170, 162, 150), "cobble"))
    for fz in range(-140, -64, 10):
        for fx in (-72, 72):
            items.append(part("Cerca", (0.6, 2.6, 9.5), (fx, 1.3, fz), (130, 95, 60), "wood"))
    # bau perto da fonte (servidor da recompensa ao encostar)
    items.append(Item("Model", "Bau", [], [
        part("BauFonte", (4.4, 2.6, 3.2), (13, 2.1, 13), (120, 80, 45), "wood"),
        part("BauTampa", (4.6, 1.1, 3.4), (13, 3.9, 13), (150, 100, 55), "wood"),
        part("BauFecho", (0.9, 1.1, 0.4), (13, 3.4, 11.2), (255, 200, 70), "neon", collide=False,
             children=[sign("Bau de recompensa", (255, 220, 130), (8, 1.9), (0, 2.6, 0))]),
    ]))
    # portais das ilhas (sul da praca)
    items.append(portal("PortalGelo", -34, 88, (120, 210, 255), "Mundo 1: Ilha do Gelo - ENTRE AQUI"))
    items.append(portal("PortalVulcao", 0, 96, (255, 120, 50), "Mundo 2: Ilha do Vulcao"))
    items.append(portal("PortalSombria", 34, 88, (160, 100, 255), "Mundo 3: Ilha Sombria"))
    items.append(portal("PortalFloresta", -68, 88, (80, 220, 130), "Mundo 4: Floresta Encantada"))
    items.append(portal("PortalDeserto", 68, 88, (245, 205, 110), "Mundo 5: Deserto das Ruinas"))
    items.append(portal("PortalCristal", -17, 112, (110, 235, 255), "Mundo 6: Caverna de Cristal"))
    items.append(portal("PortalCemiterio", 17, 112, (200, 205, 225), "Mundo 7: Cemiterio Antigo"))
    # v6: area de treino (oeste da vila) - ficar nela ganha Forca
    items.append(disc("ChaoTreino", 34, 0.7, (-85, 0.35, -35), (205, 175, 130), "sand"))
    items.append(part("PlacaTreino", (2, 10, 2), (-85, 5, -16), (110, 78, 48), "wood",
                      children=[sign("Area de Treino: fique aqui pra ganhar Forca!",
                                     (255, 230, 160), (13, 2.8), (0, 2.6, 0))]))
    for dx, dz in [(-8, -8), (8, -8), (-8, 8), (8, 8), (0, 0)]:
        items.append(caixa("BonecoTreinoBase", (2.6, 1.2, 2.6), (-85 + dx, 0.9, -35 + dz),
                           (105, 74, 46), "wood"))
        items.append(cilindro_v("BonecoTreino", 2.2, 5.5, (-85 + dx, 4.2, -35 + dz),
                                (190, 150, 95), "wood"))
        items.append(part("CabecaBoneco", (1.8, 1.8, 1.8), (-85 + dx, 7.8, -35 + dz),
                          (220, 185, 130), "smooth", shape="ball"))
    for dx, dz in [(-14, 0), (14, 0), (0, -14), (0, 14)]:
        items.append(barril(-85 + dx, -35 + dz))
    # v6.1: Cantinho de XP (leste da vila) - orbes infinitas do servidor
    items.append(disc("ChaoXP", 36, 0.7, (85, 0.35, -35), (88, 62, 140), "smooth"))
    items.append(disc("ChaoXP2", 26, 0.8, (85, 0.4, -35), (120, 85, 185), "smooth"))
    items.append(part("PlacaXP", (2, 10, 2), (85, 5, -16), (90, 60, 130), "wood",
                      children=[sign("Cantinho de XP: pegue as orbes roxas!",
                                     (230, 205, 255), (14, 2.8), (0, 2.6, 0))]))
    for dx, dz in [(-13, -13), (13, -13), (-13, 13), (13, 13), (0, 0)]:
        items.append(part("CristalXP", (2.4, 5.5, 2.4), (85 + dx, 3.2, -35 + dz),
                          (170, 110, 255), "neon", shape="ball", collide=False,
                          children=[luz((180, 130, 255), 1.5, 26), particulas(12)]))
    for dx, dz in [(-16, 0), (16, 0), (0, 16)]:
        items.append(lampiao(85 + dx, -35 + dz))
    items.append(part("PlacaPortais", (2, 9, 2), (0, 4.5, 74), (110, 78, 48), "wood",
                      children=[sign("Portais das Ilhas", (255, 240, 190), (10, 2.4), (0, 2.2, 0))]))
    build_vila_extra(items)
    # ilhas
    items.append(island(600, (168, 205, 228), (105, 175, 220), "Ilha do Gelo", (120, 210, 255), (140, 200, 232), "gelo", idx=1, next_name="Ilha do Vulcao", next_color=(255, 120, 50)))
    items.append(island(1200, (74, 62, 60), (235, 110, 45), "Ilha do Vulcao", (255, 120, 50), (120, 80, 70), "vulcao", idx=2, next_name="Ilha Sombria", next_color=(160, 100, 255)))
    items.append(island(1800, (62, 52, 92), (140, 95, 220), "Ilha Sombria", (160, 100, 255), (90, 70, 130), "sombria", idx=3, next_name="Floresta Encantada", next_color=(80, 220, 130)))
    items.append(island(2400, (70, 140, 80), (60, 190, 110), "Floresta Encantada", (80, 220, 130), (50, 130, 75), "floresta", idx=4, next_name="Deserto das Ruinas", next_color=(245, 205, 110)))
    items.append(island(3000, (205, 175, 122), (198, 158, 88), "Deserto das Ruinas", (245, 205, 110), (182, 146, 95), "deserto", idx=5, next_name="Caverna de Cristal", next_color=(110, 235, 255)))
    items.append(island(3600, (70, 95, 130), (110, 220, 245), "Caverna de Cristal", (110, 235, 255), (90, 170, 210), "cristal", idx=6, next_name="Cemiterio Antigo", next_color=(200, 205, 225)))
    items.append(island(4200, (88, 92, 105), (160, 165, 185), "Cemiterio Antigo", (200, 205, 225), (110, 115, 135), "cemiterio", idx=7, next_name="Vila do Paulo", next_color=(255, 220, 140)))
    return Item("Workspace", "Workspace", [
        p_float("Gravity", 196.2)], items)

def script_item(cls, name, path):
    with open(path, encoding="utf-8") as f:
        src = f.read()
    assert "]]>" not in src
    return Item(cls, name, [f'<ProtectedString name="Source"><![CDATA[\n{src}\n]]></ProtectedString>'])

def build():
    data = script_item("ModuleScript", "EudoraData",
                       os.path.join(ROOT, "src/ReplicatedStorage/EudoraData.lua"))
    remotes = Item("Folder", "Remotes", [], [
        Item("RemoteEvent", n) for n in
        ["ChooseHero", "Attack", "Power", "InventoryUpdate", "Toast", "UseItem", "BuyCrate", "CrateResult",
         "V6Action", "V6Update", "V6Result", "AdminAction"]])
    replicated = Item("ReplicatedStorage", "ReplicatedStorage", [], [data, remotes])
    server = Item("ServerScriptService", "ServerScriptService", [], [
        script_item("Script", "GameServer",
                    os.path.join(ROOT, "src/ServerScriptService/GameServer.server.lua")),
        script_item("Script", "AssetsGratis",
                    os.path.join(ROOT, "src/ServerScriptService/AssetsGratis.server.lua"))])
    starter_player = Item("StarterPlayer", "StarterPlayer", [
        p_float("CharacterWalkSpeed", 16), p_float("CharacterJumpPower", 50)], [
        Item("StarterPlayerScripts", "StarterPlayerScripts", [], [
            script_item("LocalScript", "HudClient",
                        os.path.join(ROOT, "src/StarterPlayer/StarterPlayerScripts/HudClient.client.lua"))]),
        Item("StarterCharacterScripts", "StarterCharacterScripts"),
    ])
    # v6.6: iluminacao de fim de tarde sem estourar (antes Brightness
    # 2.4 + ambiente claro deixava tudo branco/claro demais). Nevoa
    # mais perto esconde o mapa vazio ao longe.
    lighting = Item("Lighting", "Lighting", [
        p_float("ClockTime", 16.75), p_float("Brightness", 1.15),
        p_float("ExposureCompensation", -0.55),
        p_float("EnvironmentDiffuseScale", 0.55),
        p_float("EnvironmentSpecularScale", 0.4),
        p_color("Ambient", (88, 84, 112)), p_color("OutdoorAmbient", (105, 108, 138)),
        p_color("FogColor", (168, 152, 172)),
        p_float("FogStart", 160), p_float("FogEnd", 420),
        p_bool("GlobalShadows", True), p_float("GeographicLatitude", -20),
        p_color("ColorShift_Top", (255, 196, 138)), p_color("ColorShift_Bottom", (92, 104, 168)),
    ], [
        Item("Sky", "Sky", [p_int("StarCount", 1500), p_float("SunAngularSize", 14),
                            p_float("MoonAngularSize", 9)]),
        Item("Atmosphere", "Atmosphere", [p_float("Density", 0.38), p_float("Offset", 0.25),
                                          p_color("Color", (214, 188, 176)),
                                          p_color("Decay", (112, 108, 158)), p_float("Glare", 0.15),
                                          p_float("Haze", 1.8)]),
        Item("BloomEffect", "Bloom", [p_float("Intensity", 0.15), p_float("Size", 18),
                                      p_float("Threshold", 1.35)]),
        Item("SunRaysEffect", "SunRays", [p_float("Intensity", 0.04), p_float("Spread", 0.7)]),
        Item("ColorCorrectionEffect", "ColorCorrection", [
            p_float("Brightness", -0.06), p_float("Contrast", 0.12),
            p_float("Saturation", 0.18), p_color("TintColor", (255, 238, 224))]),
    ])
    starter_gui = Item("StarterGui", "StarterGui", [p_bool("ResetPlayerGuiOnSpawn", True)])
    players = Item("Players", "Players", [p_bool("CharacterAutoLoads", True),
                                          p_float("RespawnTime", 4)])
    services = [build_workspace(), lighting, replicated, server, starter_player, starter_gui, players]
    body = "\n".join(s.xml(1) for s in services)
    return ('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
            'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
            'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n'
            "\t<External>null</External>\n\t<External>nil</External>\n"
            + body + "\n</roblox>\n")

if __name__ == "__main__":
    out = os.path.join(ROOT, "Eudora_Roblox.rbxlx")
    with open(out, "w", encoding="utf-8") as f:
        f.write(build())
    print("gerado:", out, os.path.getsize(out), "bytes, itens:", _counter[0])

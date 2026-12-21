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
           slate=800, concrete=816, brick=848, cobble=880, grass=1280, sand=1296, ice=1536)

SHAPE = {"ball": 0, "block": 1, "cylinder": 2}  # Enum.PartType (v1: trocado, chao/parede viravam esfera)

def part(name, size, pos, color, mat="smooth", shape="block", ry=0, rx=0, rz=0,
         collide=True, transparency=0, children=None, cls="Part"):
    props = [p_bool("Anchored", True), p_bool("CanCollide", collide),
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

def house(x, z, ry, wall, roof):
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
    return Item("Model", "Casa", [], g)

def tree(x, z, leaf=(62, 140, 70), s=1.0):
    return Item("Model", "Arvore", [], [
        part("Tronco", (7*s, 1.6*s, 1.6*s), (x, 3.5*s, z), (105, 72, 45), "wood", shape="cylinder", rz=math.pi/2),
        part("Copa", (7*s, 7*s, 7*s), (x, 9.5*s, z), leaf, "grass", shape="ball"),
        part("CopaTopo", (4.5*s, 4.5*s, 4.5*s), (x, 13*s, z), leaf, "grass", shape="ball"),
    ])

def portal(name, x, z, color, text, ry=0):
    children = [sign(text, color, (10, 2.4), (0, 2.2, 0))]
    items = [
        part("PilarE", (1.6, 13, 1.6), (x - 4.5*math.cos(ry), 6.5, z + 4.5*math.sin(ry)), (70, 66, 92), "slate", ry=ry),
        part("PilarD", (1.6, 13, 1.6), (x + 4.5*math.cos(ry), 6.5, z - 4.5*math.sin(ry)), (70, 66, 92), "slate", ry=ry),
        part("Topo", (11, 1.8, 2), (x, 13.5, z), (70, 66, 92), "slate", ry=ry),
        part(name, (7.5, 12, 0.6), (x, 6, z), color, "neon", ry=ry, collide=False, transparency=0.35, children=children),
    ]
    return Item("Model", "Portal_" + name, [], items)

def island(cx, ground, accent, name, portal_color, deco):
    items = [
        part("Plataforma", (130, 4, 130), (cx, 0, 0), ground, "smooth"),
        part("Borda", (134, 2, 134), (cx, -2.4, 0), accent, "slate"),
        disc("PracaIlha", 30, 0.6, (cx, 2.3, 30), accent, "cobble"),
        portal("PortalVoltar", cx, 52, portal_color, "Voltar para a Vila"),
    ]
    # placa da ilha
    items.append(part("Totem", (2, 10, 2), (cx - 12, 7, 38), accent, "slate",
                      children=[sign(name, (255, 255, 255), (11, 2.6), (0, 2.4, 0))]))
    # decoracoes tematicas: cones/cristais
    spots = [(-45, -40), (45, -45), (-50, 10), (50, 5), (-25, -55), (25, -55), (0, -45)]
    for i, (dx, dz) in enumerate(spots):
        h = 10 + (i % 3) * 5
        items.append(part("Decoracao", (h, 6, 6), (cx + dx, 2 + h/2, dz), deco, "smooth",
                          shape="cylinder", rz=math.pi/2))
        items.append(part("Ponta", (3.5, 3.5, 3.5), (cx + dx, 2 + h + 1.5, dz), accent, "neon", shape="ball", collide=False))
    for dx, dz in [(-38, 38), (38, 38), (-55, -15), (55, -20)]:
        items.append(tree(cx + dx, dz, deco, 0.9))
    return Item("Model", name.replace(" ", "_"), [], items)

def build_workspace():
    items = []
    # chao da vila
    items.append(part("Baseplate", (360, 2, 360), (0, -1, 0), (96, 168, 84), "grass"))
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
    houses = [(-48, -30, math.radians(50), (240, 225, 200), (170, 70, 55)),
              (48, -30, math.radians(-50), (225, 235, 245), (70, 90, 160)),
              (-55, 25, math.radians(95), (245, 230, 210), (120, 80, 160)),
              (55, 25, math.radians(-95), (235, 220, 200), (60, 140, 90)),
              (-35, 62, math.radians(160), (240, 228, 215), (180, 110, 50)),
              (35, 62, math.radians(-160), (228, 238, 228), (150, 60, 80))]
    for hx, hz, ry, wall, roof in houses:
        items.append(house(hx, hz, ry, wall, roof))
    # arvores e lampioes
    for tx, tz in [(-30, -55), (30, -55), (-70, -5), (70, -5), (-70, 55), (70, 55),
                   (-25, 85), (25, 85), (-90, -70), (90, -70), (-90, 30), (90, 30)]:
        items.append(tree(tx, tz))
    for lx, lz in [(-18, -18), (18, -18), (-18, 18), (18, 18), (-8, -60), (8, -60)]:
        items.append(Item("Model", "Lampiao", [], [
            part("Poste", (0.7, 8, 0.7), (lx, 4, lz), (60, 58, 70), "slate"),
            part("Luz", (1.6, 1.6, 1.6), (lx, 8.6, lz), (255, 214, 130), "neon", shape="ball", collide=False)]))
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
    items.append(portal("PortalGelo", -34, 88, (120, 210, 255), "Ilha do Gelo"))
    items.append(portal("PortalVulcao", 0, 96, (255, 120, 50), "Ilha do Vulcao"))
    items.append(portal("PortalSombria", 34, 88, (160, 100, 255), "Ilha Sombria"))
    items.append(part("PlacaPortais", (2, 9, 2), (0, 4.5, 74), (110, 78, 48), "wood",
                      children=[sign("Portais das Ilhas", (255, 240, 190), (10, 2.4), (0, 2.2, 0))]))
    # ilhas
    items.append(island(600, (215, 240, 252), (120, 190, 235), "Ilha do Gelo", (120, 210, 255), (170, 225, 250)))
    items.append(island(1200, (74, 62, 60), (235, 110, 45), "Ilha do Vulcao", (255, 120, 50), (120, 80, 70)))
    items.append(island(1800, (62, 52, 92), (140, 95, 220), "Ilha Sombria", (160, 100, 255), (90, 70, 130)))
    # lava / cristais extras no vulcao e sombria
    for dx, dz in [(-30, -20), (28, -28), (0, -8)]:
        items.append(disc("Lava", 18, 0.7, (1200 + dx, 2.3, dz), (255, 95, 30), "neon", collide=False))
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
        ["ChooseHero", "Attack", "Power", "InventoryUpdate", "Toast", "UseItem"]])
    replicated = Item("ReplicatedStorage", "ReplicatedStorage", [], [data, remotes])
    server = Item("ServerScriptService", "ServerScriptService", [], [
        script_item("Script", "GameServer",
                    os.path.join(ROOT, "src/ServerScriptService/GameServer.server.lua"))])
    starter_player = Item("StarterPlayer", "StarterPlayer", [
        p_float("CharacterWalkSpeed", 16), p_float("CharacterJumpPower", 50)], [
        Item("StarterPlayerScripts", "StarterPlayerScripts", [], [
            script_item("LocalScript", "HudClient",
                        os.path.join(ROOT, "src/StarterPlayer/StarterPlayerScripts/HudClient.client.lua"))]),
        Item("StarterCharacterScripts", "StarterCharacterScripts"),
    ])
    lighting = Item("Lighting", "Lighting", [
        p_float("ClockTime", 16.5), p_float("Brightness", 2.4),
        p_color("Ambient", (150, 135, 160)), p_color("OutdoorAmbient", (170, 160, 180)),
        p_color("FogColor", (210, 190, 200)), p_float("FogEnd", 900),
        p_bool("GlobalShadows", True), p_float("GeographicLatitude", -20),
        p_color("ColorShift_Top", (255, 214, 160)), p_color("ColorShift_Bottom", (120, 130, 190)),
    ], [
        Item("Sky", "Sky", [p_int("StarCount", 1500), p_float("SunAngularSize", 14),
                            p_float("MoonAngularSize", 9)]),
        Item("Atmosphere", "Atmosphere", [p_float("Density", 0.28), p_float("Offset", 0.2),
                                          p_color("Color", (235, 215, 200)),
                                          p_color("Decay", (150, 140, 190)), p_float("Glare", 0.4),
                                          p_float("Haze", 1.2)]),
        Item("BloomEffect", "Bloom", [p_float("Intensity", 0.35), p_float("Size", 24),
                                      p_float("Threshold", 1.1)]),
        Item("SunRaysEffect", "SunRays", [p_float("Intensity", 0.08), p_float("Spread", 0.7)]),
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

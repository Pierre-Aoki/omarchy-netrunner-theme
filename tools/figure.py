"""Silhouette stylisee : coupe au carre, veste courte, bottes.
Boite normalisee 100 x 260 (pieds a y=260). Les pieces partagent le meme
fill : l'union se fait par recouvrement, pas par operation booleenne."""

HAIR = [
    # calotte + carre coupe a la machoire
    "M 33,28 C 31,11 69,11 67,28 C 68,40 69,52 70,61 L 30,61 C 31,52 32,40 33,28 Z",
    # meches avant effilees, plus longues que la coupe
    "M 30,48 L 37,52 L 34,80 L 27,64 Z",
    "M 70,48 L 63,52 L 66,80 L 73,64 Z",
]
NECK = ["M 44,52 L 56,52 L 56,68 L 44,68 Z"]

TORSO = [
    # veste : epaules ~1,5 tete, taille marquee, basque courte
    "M 39,64 C 30,66 26,76 25,90 L 27,127 C 28,139 29,148 29,154 "
    "L 71,154 C 71,148 72,139 73,127 L 75,90 C 74,76 70,66 61,64 Z",
]
ARMS = [
    "M 26,75 C 21,87 18,107 18,127 C 18,134 19,139 20,143 L 27,142 "
    "C 26,137 25,132 25,126 C 25,107 27,89 30,79 Z",
    "M 74,75 C 79,87 82,107 82,127 C 82,134 81,139 80,143 L 73,142 "
    "C 74,137 75,132 75,126 C 75,107 73,89 70,79 Z",
    "M 20,141 C 16,146 17,155 21,155 C 25,154 26,148 26,142 Z",
    "M 80,141 C 84,146 83,155 79,155 C 75,154 74,148 74,142 Z",
]
LEGS = [
    "M 31,148 L 47,148 L 46,198 L 44,243 L 33,243 L 32,198 Z",
    "M 53,148 L 69,148 L 68,198 L 67,243 L 56,243 L 54,198 Z",
    "M 32,236 L 45,236 L 45,255 L 47,260 L 29,260 Z",     # bottes
    "M 55,236 L 68,236 L 71,260 L 53,260 L 55,255 Z",
]

# variante : bras droit tendu vers le haut, main ouverte (depart du monowire)
ARM_RAISED = [
    "M 26,75 C 21,87 18,107 18,127 C 18,134 19,139 20,143 L 27,142 "
    "C 26,137 25,132 25,126 C 25,107 27,89 30,79 Z",
    "M 20,141 C 16,146 17,155 21,155 C 25,154 26,148 26,142 Z",
    # epaule -> coude -> poignet, tendu en diagonale
    "M 70,66 C 82,63 95,52 105,39 L 112,45 C 102,60 87,73 73,78 Z",
    # main
    "M 105,39 C 110,32 117,30 119,34 C 121,39 116,45 112,45 Z",
]

STANDING  = HAIR + NECK + TORSO + ARMS + LEGS
REACHING  = HAIR + NECK + TORSO + ARM_RAISED + LEGS
WIRE_HAND = (118.0, 34.0)   # point de sortie du fil, en coords de la boite
# Buste (tete + epaules), boite 100 x 150 : epaules larges, coupe poitrine.
BUST = [
    "M 34,26 C 32,8 68,8 66,26 C 67,38 68,50 69,60 L 31,60 C 32,50 33,38 34,26 Z",
    "M 31,48 L 38,51 L 35,74 L 28,61 Z",
    "M 69,48 L 62,51 L 65,74 L 72,61 Z",
    "M 42,56 L 58,56 L 58,66 L 42,66 Z",
    "M 41,60 C 31,64 23,70 17,81 C 10,92 6,112 5,150 "
    "L 95,150 C 94,112 90,92 83,81 C 77,70 69,64 59,60 Z",
]

# Buste de profil, tourne vers la gauche. Boite 100 x 150, coupe poitrine.
# Le carre est un bloc plein ; le visage en depasse vers l'avant.
_P_FACE = ("M 38,30 C 31,32 28,36 27,41 L 25,47 L 22,54 C 24,56 25,56 27,57 "
           "L 25,61 L 28,64 L 26,68 C 27,72 30,76 36,78 "
           "C 42,80 49,80 53,79 L 63,76 L 63,30 Z")
_P_HAIR = ("M 26,42 C 23,21 37,9 53,9 C 69,9 77,23 77,43 "
           "C 78,58 78,74 79,88 L 43,97 C 39,79 32,60 26,42 Z")
_P_NECK = "M 42,74 L 60,74 L 62,104 L 40,104 Z"
_P_SHLD = ("M 48,93 C 31,96 15,104 2,119 C -11,133 -19,142 -27,150 "
           "L 127,150 C 119,138 111,124 99,112 C 85,99 68,94 58,93 Z")
PROFILE = [_P_SHLD, _P_NECK, _P_FACE, _P_HAIR]

def paths_svg(paths, fill, transform, opacity=1.0, extra=""):
    d = "".join('<path d="%s"/>' % p for p in paths)
    return ('<g transform="%s" fill="%s" fill-opacity="%.3f">%s%s</g>'
            % (transform, fill, opacity, d, extra))

def figure_svg(fill, transform, opacity=1.0, extra="", pose=None):
    return paths_svg(pose or STANDING, fill, transform, opacity, extra)

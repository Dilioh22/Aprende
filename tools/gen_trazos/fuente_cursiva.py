"""Prepara app/assets/fonts/PlaywriteMX-Regular.ttf a partir de la fuente
variable de Google Fonts (licencia OFL): un solo grosor y solo los caracteres
del español, para que pese poco.

    curl -O https://raw.githubusercontent.com/google/fonts/main/ofl/playwritemx/PlaywriteMX%5Bwght%5D.ttf
    pip install fonttools
    python tools/gen_trazos/fuente_cursiva.py PlaywriteMX%5Bwght%5D.ttf
"""

import sys
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

OUT = Path(__file__).resolve().parents[2] / "app/assets/fonts/PlaywriteMX-Regular.ttf"
LETTERS = "abcdefghijklmnñopqrstuvwxyzáéíóúü"

font = instantiateVariableFont(TTFont(sys.argv[1]), {"wght": 400})
options = subset.Options(layout_features=["*"], glyph_names=False)
s = subset.Subsetter(options)
s.populate(text=LETTERS + LETTERS.upper() + "0123456789 .,;:¡!¿?-\"'()")
s.subset(font)
font.save(OUT)

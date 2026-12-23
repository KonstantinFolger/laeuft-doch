"""Aus dem Projektordner: blender -b --factory-startup --python-exit-code 1 -P tools/stiltest/bauen.py"""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import werkstatt
import karussell
import bude
import gaeste
import festschmuck

module = {"karussell": karussell, "bude": bude, "gaeste": gaeste, "schmuck": festschmuck, "spielkarussell": karussell}
auswahl = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
werkstatt.start()
for name in auswahl or [x for x in module if x != "spielkarussell"]:
    if name == "spielkarussell":
        module[name].spielbauen()
    else:
        module[name].bauen()

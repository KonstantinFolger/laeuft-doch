"""Einzelfigur aus dem gemeinsamen Figuren-Baukasten regenerieren.
Für das komplette Typenprofil: blender -b --factory-startup --python-exit-code 1 -P tools/figuren/varianten.py
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
from varianten import oma
oma()

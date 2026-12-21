"""Render the game and application icons with librsvg's rsvg-convert."""

from pathlib import Path
import subprocess
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parent
svg = ET.parse(root / "logo.svg")
for size in (512, 64, 32):
    if size == 32:
        # Keep the feet on the bottle and leave daylight under the leaf.
        beetle = svg.find(".//*[@id='beetle']")
        beetle.set("transform", "translate(41 47) scale(1.38 1.18)")
    subprocess.run(
        ["rsvg-convert", "-w", str(size), "-o", root / f"icon-{size}.png"],
        input=ET.tostring(svg.getroot()),
        check=True,
    )

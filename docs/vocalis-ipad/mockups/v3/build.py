#!/usr/bin/env python3
"""Builds the v3 mockups for docs/vocalis-ipad/20-ui-specification.md, section 6.2.

  python3 build.py                 writes the HTML files next to this script
  python3 build.py --render DIR    also screenshots each file into DIR as PNG,
                                   with an installed Chrome or Chromium

Icons, colours and type come from ../v2/parts.py; kit.py adds what v3 changes, and
frames.py holds the screens. The limits stated in ../v2/build.py apply here too:
drawn for Chromium, placeholder icons, Inter where the iPad uses SF Pro.
"""
import os
import shutil
import subprocess
import sys

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "v2"))

from frames import SCREENS  # noqa: E402
from kit import page  # noqa: E402


def main():
  render_dir = None
  if "--render" in sys.argv:
    render_dir = sys.argv[sys.argv.index("--render") + 1]
    os.makedirs(render_dir, exist_ok=True)
  chrome = None
  for name in ("google-chrome", "chromium", "chromium-browser"):
    chrome = chrome or shutil.which(name)
  if render_dir and not chrome:
    sys.exit("No Chrome or Chromium found; nothing was rendered.")
  for name, (title, width, height, theme, body) in SCREENS.items():
    path = os.path.join(HERE, name + ".html")
    with open(path, "w", encoding="utf-8") as out:
      out.write(page(title, width, height, theme, body))
    if render_dir:
      png = os.path.join(render_dir, name + ".png")
      subprocess.run(
        [chrome, "--headless=new", "--no-sandbox", "--disable-gpu",
         "--hide-scrollbars", "--force-device-scale-factor=1",
         "--disable-component-update", "--disable-background-networking",
         "--no-proxy-server", "--host-resolver-rules=MAP * ~NOTFOUND",
         f"--window-size={width},{height + 28}", f"--screenshot={png}",
         "file://" + path],
        check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
  print(f"{len(SCREENS)} mockups written to {HERE}")


if __name__ == "__main__":
  main()

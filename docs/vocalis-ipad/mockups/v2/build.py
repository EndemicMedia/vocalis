#!/usr/bin/env python3
"""Builds the v2 mockups for docs/vocalis-ipad/20-ui-specification.md.

  python3 build.py                 writes the HTML files next to this script
  python3 build.py --render DIR    also screenshots each file into DIR as PNG,
                                   with an installed Chrome or Chromium

The HTML files are self-contained: no scripts, no network. They are drawn for
Chromium only. Glass is imitated with backdrop-filter, icons are placeholders
(not SF Symbols), and the font is Inter where the iPad uses SF Pro. They show
layout, hierarchy, wording and states. They do not show how SwiftUI renders.
"""
import os
import shutil
import subprocess
import sys

from screens import SCREENS
from parts import page

HERE = os.path.dirname(os.path.abspath(__file__))


def main():
  render_dir = None
  if "--render" in sys.argv:
    render_dir = sys.argv[sys.argv.index("--render") + 1]
    os.makedirs(render_dir, exist_ok=True)
  chrome = None
  for name in ("google-chrome", "chromium", "chromium-browser"):
    chrome = chrome or shutil.which(name)
  for name, (title, width, height, theme, body) in SCREENS.items():
    path = os.path.join(HERE, name + ".html")
    with open(path, "w", encoding="utf-8") as out:
      out.write(page(title, width, height, theme, body))
    if render_dir and chrome:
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

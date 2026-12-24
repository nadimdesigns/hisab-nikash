"""Turn the five supplied app-icon images into the Flutter apps' launcher icons and in-app logos.

usage (from flutter_app/):  python3 -I tools/make_icons.py <dir with <flavor>.png for dokan samity ayobyay betanboi norsundor>
(only the flavors that have a file in the folder are changed, the others are left as they are)

* opaque dark corners (a square icon exported on black) are cut out to transparent, with the dark edge fringe removed;
* stray specks outside the icon are dropped (only the main shape is kept);
* the shape is cropped to its own bounding box and fitted to the full width and height of a square canvas (no padding),
  then written as the legacy launcher icons (`ic_launcher.png` + `ic_launcher_round.png`, every density) under
  `android/app/src/<flavor>/res/mipmap-*` and as the 384 px in-app logo `assets/img/logo_<flavor>.png`.
After changing an icon also update `AppFlavor.gradStart` / `primary` / `gradEnd` (lib/core/flavor.dart): the two ends and the middle of the icon's box gradient.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

FLAVORS = ['dokan', 'samity', 'ayobyay', 'betanboi', 'norsundor']
DENSITY = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
APP = Path(__file__).resolve().parent.parent


def clean(im: Image.Image) -> Image.Image:
    im = im.convert('RGBA')
    w, h = im.size
    a = np.array(im)
    corner = a[2, 2]
    if corner[3] > 200 and int(corner[:3].max()) < 60:
        # opaque dark corners: flood from the four corners over the dark pixels, they are the background
        dark = (a[..., :3].max(axis=2) <= 44)
        m = Image.fromarray(np.where(dark, 0, 255).astype('uint8'), 'L').copy()  # copy: fromarray shares a read-only buffer
        for seed in [(1, 1), (w - 2, 1), (1, h - 2), (w - 2, h - 2)]:
            if m.getpixel(seed) == 0:
                ImageDraw.floodfill(m, seed, 128, thresh=0)
        fg = np.array(m) != 128
        fgm = Image.fromarray((fg * 255).astype('uint8'), 'L')
        fgm = fgm.filter(ImageFilter.MinFilter(5))  # 2 px erosion removes the dark anti-alias fringe
        alpha = fgm.filter(ImageFilter.GaussianBlur(1.0))
    else:
        # transparent corners: keep only the main shape (the one through the centre), dropping specks around it
        solid = Image.fromarray(np.where(a[..., 3] > 128, 255, 0).astype('uint8'), 'L').copy()
        ImageDraw.floodfill(solid, (w // 2, h // 2), 200, thresh=0)
        main = Image.fromarray(np.where(np.array(solid) == 200, 255, 0).astype('uint8'), 'L')
        keep = np.array(main.filter(ImageFilter.MaxFilter(7))) > 0  # a little margin so the soft edge stays
        alpha = Image.fromarray(np.where(keep, a[..., 3], 0).astype('uint8'), 'L')
    out = im.copy()
    out.putalpha(alpha)
    return out


def fit_full(im: Image.Image) -> Image.Image:
    """Crop to the shape's bounding box and stretch it over the whole square canvas."""
    box = im.split()[3].point(lambda v: 255 if v > 128 else 0).getbbox()
    im = im.crop(box)
    side = max(im.size)
    return im.resize((side, side), Image.LANCZOS) if im.size != (side, side) else im


def main(src_dir: str) -> None:
    for flavor in FLAVORS:
        if not (Path(src_dir) / f'{flavor}.png').exists():
            continue
        raw = Image.open(Path(src_dir) / f'{flavor}.png')
        full = fit_full(clean(raw))
        print(flavor, 'source', raw.size, '-> master', full.size)
        for d, px in DENSITY.items():
            res = APP / 'android' / 'app' / 'src' / flavor / 'res' / f'mipmap-{d}'
            res.mkdir(parents=True, exist_ok=True)
            icon = full.resize((px, px), Image.LANCZOS)
            icon.save(res / 'ic_launcher.png', optimize=True)
            icon.save(res / 'ic_launcher_round.png', optimize=True)
        full.resize((384, 384), Image.LANCZOS).save(APP / 'assets' / 'img' / f'logo_{flavor}.png', optimize=True)


if __name__ == '__main__':
    main(sys.argv[1])

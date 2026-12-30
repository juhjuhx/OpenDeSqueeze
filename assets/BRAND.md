# OpenDeSqueeze visual identity · V2.1

Original vector geometry created for this project; all mark/banner assets
share the repository root [license](../LICENSE). No third-party artwork.
The banner illustrates optical geometry, not an application screenshot.

- Near-black: #0B0D10; warm amber: #FFB000; neutral white: #F4F6F8.
- The amber expanding brackets frame a round restored lens. The opaque
  square background avoids baked device-specific corner masks.
- Canonical mark: `opendesqueeze-mark.svg`; Web copies this exact source;
  Android VectorDrawable mirrors its path geometry. iOS loose PNGs are
  derived from the 1024×1024 RGB raster, at 120, 180, 76, 152, 167 pixels.
- Banner: `opendesqueeze-banner.svg` and matching 1500×640 raster.

To regenerate raster assets, use Inkscape to export both SVGs at their
viewBox dimensions. Convert the mark to RGB (no alpha) and resize it to
the five named iOS variants using a high-quality resampler. Never round
or add transparency to the iOS icons. Run `python3 scripts/test-brand-icons.py`
from the repo root to verify source consistency.

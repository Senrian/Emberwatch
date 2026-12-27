"""Bake the 2 m arrival survey into a compact distance field.

Usage: python tools/garden29_clearance.py ground.jsonl
Each line is [chart_id, [x,y,z,yaw,pitch], desk, rows[z][x]]. The item
at each of the 81 x 81 positions is [floor_y, vertical_obstruction].
The 35..41 surveys were made at the river stops before the chart expanded.
"""
import json
from pathlib import Path
from struct import pack
import sys

import numpy as np
from scipy.ndimage import distance_transform_edt

def bake(survey: Path) -> None:
    out = bytearray()
    seen = set()
    for line in survey.read_text(encoding='utf-8').splitlines():
        if not line.strip():
            continue
        chart, pose, _, samples = json.loads(line)
        code = chart + 16 if chart in range(35, 42) else chart
        if code in seen:
            raise ValueError(f'duplicate chart station {code}')
        seen.add(code)
        height = np.asarray(samples, dtype='f4')[:, :, 1]
        if height.shape != (81, 81) or not np.isfinite(height).all():
            raise ValueError(f'invalid survey at {chart}')
        empty = height < .229
        # Store the distance to an occupied sample in sixteenths of a metre.
        free = np.minimum(255., distance_transform_edt(empty)*32.).astype('u1')
        out.extend(pack('<Ifff', code, pose[0], pose[2], pose[3]))
        out.extend(free.tobytes())
    expected = set(range(1, 35)) | set(range(51, 58)) | {101, 102, 103}
    if seen != expected:
        raise ValueError(f'missing or unknown survey ids {seen ^ expected}')
    path = Path(__file__).resolve().parents[1]/'assets/garden29/clearance.land'
    path.write_bytes(out)
    print(f'{len(seen)} clearance fields, {len(out)} bytes')

if __name__ == '__main__':
    bake(Path(sys.argv[1]))

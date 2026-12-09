/**
 * Small spherical-geometry helpers for the showcase demos, so they need no geo library. On a
 * real project, Turf (https://turfjs.org) has all of these and more.
 */
export type LngLat = [number, number];

const R = 6_371_008.8; // mean Earth radius, meters
const rad = (deg: number) => (deg * Math.PI) / 180;
const deg = (r: number) => (r * 180) / Math.PI;

/** Great-circle distance in meters. */
export function distance([lng1, lat1]: LngLat, [lng2, lat2]: LngLat): number {
  const dLat = rad(lat2 - lat1);
  const dLng = rad(lng2 - lng1);
  const a = Math.sin(dLat / 2) ** 2 + Math.cos(rad(lat1)) * Math.cos(rad(lat2)) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.asin(Math.min(1, Math.sqrt(a)));
}

/** Initial bearing from one point to another, in degrees clockwise from north. */
export function bearing([lng1, lat1]: LngLat, [lng2, lat2]: LngLat): number {
  const y = Math.sin(rad(lng2 - lng1)) * Math.cos(rad(lat2));
  const x = Math.cos(rad(lat1)) * Math.sin(rad(lat2)) - Math.sin(rad(lat1)) * Math.cos(rad(lat2)) * Math.cos(rad(lng2 - lng1));
  return (deg(Math.atan2(y, x)) + 360) % 360;
}

/** The point `meters` away from `from`, heading `bearingDeg`. */
export function destination([lng, lat]: LngLat, meters: number, bearingDeg: number): LngLat {
  const d = meters / R;
  const b = rad(bearingDeg);
  const lat1 = rad(lat);
  const lat2 = Math.asin(Math.sin(lat1) * Math.cos(d) + Math.cos(lat1) * Math.sin(d) * Math.cos(b));
  const lng2 = rad(lng) + Math.atan2(Math.sin(b) * Math.sin(d) * Math.cos(lat1), Math.cos(d) - Math.sin(lat1) * Math.sin(lat2));
  return [((deg(lng2) + 540) % 360) - 180, deg(lat2)];
}

/** The point a fraction `t` of the way along the great circle from `a` to `b`. */
export function interpolateGreatCircle(a: LngLat, b: LngLat, t: number): LngLat {
  const [l1, p1, l2, p2] = [rad(a[0]), rad(a[1]), rad(b[0]), rad(b[1])];
  const d = distance(a, b) / R;
  if (d === 0) return a;
  const A = Math.sin((1 - t) * d) / Math.sin(d);
  const B = Math.sin(t * d) / Math.sin(d);
  const x = A * Math.cos(p1) * Math.cos(l1) + B * Math.cos(p2) * Math.cos(l2);
  const y = A * Math.cos(p1) * Math.sin(l1) + B * Math.cos(p2) * Math.sin(l2);
  const z = A * Math.sin(p1) + B * Math.sin(p2);
  return [deg(Math.atan2(y, x)), deg(Math.atan2(z, Math.sqrt(x * x + y * y)))];
}

/**
 * A great-circle arc from `a` to `b` as `steps + 1` points. Longitudes are kept continuous (they
 * may go past ±180), so an arc over the antimeridian isn't drawn the long way round.
 */
export function greatCircle(a: LngLat, b: LngLat, steps = 64): LngLat[] {
  const points = Array.from({ length: steps + 1 }, (_, i) => interpolateGreatCircle(a, b, i / steps));
  for (let i = 1; i < points.length; i++) {
    const previous = points[i - 1]![0];
    let lng = points[i]![0];
    while (lng - previous > 180) lng -= 360;
    while (lng - previous < -180) lng += 360;
    points[i]![0] = lng;
  }
  return points;
}

/** The longitude brought back into -180..180. */
export function wrap([lng, lat]: LngLat): LngLat {
  return [((((lng + 180) % 360) + 360) % 360) - 180, lat];
}

/** Length of a line in meters. */
export function length(line: LngLat[]): number {
  let total = 0;
  for (let i = 1; i < line.length; i++) total += distance(line[i - 1]!, line[i]!);
  return total;
}

/** Area of a polygon ring in square meters, on the sphere (the formula Turf's `area` uses). */
export function area(ring: LngLat[]): number {
  if (ring.length < 3) return 0;
  let total = 0;
  for (let i = 0; i < ring.length; i++) {
    const [l1, p1] = ring[i]!;
    const [l2, p2] = ring[(i + 1) % ring.length]!;
    total += rad(l2 - l1) * (2 + Math.sin(rad(p1)) + Math.sin(rad(p2)));
  }
  return Math.abs((total * R * R) / 2);
}

/** A smooth curve through the points (centripetal Catmull-Rom), `perSegment` points per segment. */
export function smooth(points: LngLat[], perSegment = 24): LngLat[] {
  const out: LngLat[] = [];
  for (let i = 0; i < points.length - 1; i++) {
    const p0 = points[Math.max(0, i - 1)]!;
    const p1 = points[i]!;
    const p2 = points[i + 1]!;
    const p3 = points[Math.min(points.length - 1, i + 2)]!;
    for (let s = 0; s < perSegment; s++) {
      const t = s / perSegment;
      const t2 = t * t;
      const t3 = t2 * t;
      const at = (k: 0 | 1) =>
        0.5 * (2 * p1[k] + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2 + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3);
      out.push([at(0), at(1)]);
    }
  }
  out.push(points[points.length - 1]!);
  return out;
}

/**
 * A line you can walk along at constant speed: `at(meters)` gives the point that far along,
 * and the bearing of the line there.
 */
export function measuredLine(line: LngLat[]) {
  const cumulative = [0];
  for (let i = 1; i < line.length; i++) cumulative.push(cumulative[i - 1]! + distance(line[i - 1]!, line[i]!));
  const total = cumulative[cumulative.length - 1]!;

  return {
    total,
    at(meters: number): { point: LngLat; bearing: number; index: number } {
      const m = Math.max(0, Math.min(total, meters));
      let i = 1;
      while (i < cumulative.length - 1 && cumulative[i]! < m) i++;
      const a = line[i - 1]!;
      const b = line[i]!;
      const span = cumulative[i]! - cumulative[i - 1]! || 1;
      const t = (m - cumulative[i - 1]!) / span;
      return { point: [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t], bearing: bearing(a, b), index: i };
    },
  };
}

/** Shortest turn from one angle to another, eased by `factor` (0..1): smooth camera headings. */
export function easeAngle(from: number, to: number, factor: number): number {
  const delta = ((to - from + 540) % 360) - 180;
  return (from + delta * factor + 360) % 360;
}

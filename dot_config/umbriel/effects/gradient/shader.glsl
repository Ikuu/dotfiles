// Diagonal gradient on the focused window's border, from accent_primary at the
// bottom left to accent_secondary at the top right (Noctalia's palette, so it
// follows the wallpaper). The palette wraps over [0, 1): accent_primary 0.0,
// accent_secondary 0.25, warning 0.5, error 0.75.
//
// - The direction is a true 45 degrees in pixels, so it doesn't skew on wide
//   or tall windows (plain uv would).
// - Colours blend in Oklab, which keeps the middle of the gradient clean and
//   evenly bright instead of the muddy midpoint of an RGB mix.
// - A gentle ease spends more of the border on each end colour.
// - The two accents are often close, so each end is pushed slightly apart in
//   lightness and chroma to make the gradient readable.
// The native ring's alpha keeps its shape and antialiased edges.

const float SPREAD = 0.06;  // How far each end is pushed apart (0 = exact accents)

vec3 to_linear(vec3 c) {
  return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

vec3 to_srgb(vec3 c) {
  c = max(c, 0.0);
  return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
}

vec3 to_oklab(vec3 c) {
  vec3 lms = vec3(
    0.4122214708 * c.r + 0.5363325363 * c.g + 0.0514459929 * c.b,
    0.2119034982 * c.r + 0.6806995451 * c.g + 0.1073969566 * c.b,
    0.0883024619 * c.r + 0.2817188376 * c.g + 0.6299787005 * c.b);
  lms = pow(lms, vec3(1.0 / 3.0));
  return vec3(
    0.2104542553 * lms.x + 0.7936177850 * lms.y - 0.0040720468 * lms.z,
    1.9779984951 * lms.x - 2.4285922050 * lms.y + 0.4505937099 * lms.z,
    0.0259040371 * lms.x + 0.7827717662 * lms.y - 0.8086757660 * lms.z);
}

vec3 from_oklab(vec3 c) {
  vec3 lms = vec3(
    c.x + 0.3963377774 * c.y + 0.2158037573 * c.z,
    c.x - 0.1055613458 * c.y - 0.0638541728 * c.z,
    c.x - 0.0894841775 * c.y - 1.2914855480 * c.z);
  lms = lms * lms * lms;
  return vec3(
     4.0767416621 * lms.x - 3.3077115913 * lms.y + 0.2309699292 * lms.z,
    -1.2684380046 * lms.x + 2.6097574011 * lms.y - 0.3413193965 * lms.z,
    -0.0041960863 * lms.x - 0.7034186147 * lms.y + 1.7076296484 * lms.z);
}

vec4 border(vec2 uv) {
  float ring = umbriel_sample(uv).a;

  // Position along the diagonal in pixels: 0 at the bottom left, 1 at the top right.
  vec2 p = uv * umbriel_size;
  float t = (p.x + umbriel_size.y - p.y) / (umbriel_size.x + umbriel_size.y);
  t = smoothstep(0.0, 1.0, t);

  vec3 a = to_oklab(to_linear(umbriel_palette_at(0.0).rgb));
  vec3 b = to_oklab(to_linear(umbriel_palette_at(0.25).rgb));

  // Push the ends apart: the darker end a little darker, the other a little
  // lighter, and both a touch more saturated.
  float dir = sign(b.x - a.x + 1e-4);
  a.x -= SPREAD * 0.5 * dir;
  b.x += SPREAD * 0.5 * dir;
  a.yz *= 1.0 + SPREAD * 2.0;
  b.yz *= 1.0 + SPREAD * 2.0;

  vec3 rgb = to_srgb(from_oklab(mix(a, b, t)));
  return vec4(rgb, 1.0) * ring;
}

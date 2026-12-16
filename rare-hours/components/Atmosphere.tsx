"use client";
import { useEffect, useRef } from "react";

// The Rare Hours room: slow haze in a black space, lit from one side by a warm lamp.
// Drawn by a small WebGL shader at low resolution (it is soft by nature), about 24 frames a second.
// It pauses when the tab is hidden or when the home film covers the screen, and it is a single still
// frame for visitors who ask for reduced motion. Without WebGL the CSS fallback glow shows instead.
const FRAG = `
precision mediump float;
uniform vec2 r; uniform float t;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f);
  return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
float fbm(vec2 p){ float a = 0.5, s = 0.0; for(int i = 0; i < 5; i++){ s += a*n(p); p = p*2.03 + vec2(17.0, 9.0); a *= 0.5; } return s; }
void main(){
  vec2 uv = gl_FragCoord.xy / r; vec2 p = uv; p.x *= r.x / r.y;
  float s = t * 0.018;
  // Two layers of haze folding through each other, drifting up and across.
  vec2 w = vec2(fbm(p*1.3 + vec2(s, -s*0.6)), fbm(p*1.3 + vec2(-s*0.7, s) + 4.0));
  float smoke = fbm(p*1.7 + w*1.6 + vec2(s*0.5, -s*1.2));
  smoke = smoothstep(0.32, 0.95, smoke);
  // The lamp: high on the right, falling off across the room.
  vec2 lamp = vec2(r.x / r.y * 0.92, 0.88);
  float d = distance(p, lamp);
  float breathe = 0.92 + 0.08 * sin(t * 0.35);
  float light = exp(-d * 1.55) * breathe;
  float beam = exp(-d * 0.75) * smoothstep(0.0, 1.0, uv.y * 0.6 + uv.x * 0.6);
  vec3 amber = vec3(1.0, 0.66, 0.30), ash = vec3(0.60, 0.58, 0.55);
  vec3 col = vec3(0.035, 0.034, 0.032);
  col += ash * smoke * 0.12 * (0.35 + beam);
  col += amber * smoke * light * 0.6;
  col += amber * light * 0.13;
  col += amber * exp(-d * 7.0) * 0.35;                                        // the bulb itself
  col *= 0.75 + 0.25 * smoothstep(1.25, 0.2, distance(uv, vec2(0.6, 0.6)));  // corners fall away
  col += (h(gl_FragCoord.xy + t) - 0.5) * 0.022;                           // fine grain, hides banding
  gl_FragColor = vec4(col, 1.0);
}`;

export default function Atmosphere() {
  const ref = useRef<HTMLCanvasElement>(null);
  useEffect(() => {
    const cv = ref.current!, gl = cv.getContext("webgl", { antialias: false, alpha: false, powerPreference: "low-power" });
    if (!gl) return;
    const sh = (type: number, src: string) => { const s = gl.createShader(type)!; gl.shaderSource(s, src); gl.compileShader(s); return s; };
    const pr = gl.createProgram()!;
    gl.attachShader(pr, sh(gl.VERTEX_SHADER, "attribute vec2 a; void main(){ gl_Position = vec4(a, 0.0, 1.0); }"));
    gl.attachShader(pr, sh(gl.FRAGMENT_SHADER, FRAG)); gl.linkProgram(pr);
    if (!gl.getProgramParameter(pr, gl.LINK_STATUS)) return;
    gl.useProgram(pr);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
    const a = gl.getAttribLocation(pr, "a"); gl.enableVertexAttribArray(a); gl.vertexAttribPointer(a, 2, gl.FLOAT, false, 0, 0);
    const ur = gl.getUniformLocation(pr, "r"), ut = gl.getUniformLocation(pr, "t");
    const calm = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    const size = () => { const k = 0.4; cv.width = Math.max(2, Math.round(cv.clientWidth * k)); cv.height = Math.max(2, Math.round(cv.clientHeight * k)); gl.viewport(0, 0, cv.width, cv.height); draw(); };
    const t0 = performance.now(); let last = 0, raf = 0;
    const draw = () => { gl.uniform2f(ur, cv.width, cv.height); gl.uniform1f(ut, calm ? 40 : 40 + (performance.now() - t0) / 1000); gl.drawArrays(gl.TRIANGLES, 0, 3); };
    const covered = () => { const f = document.querySelector(".film"); if (!f) return false; const b = f.getBoundingClientRect(); return b.top <= 0 && b.bottom >= window.innerHeight; };
    const loop = (now: number) => { raf = requestAnimationFrame(loop); if (now - last < 41 || document.hidden || covered()) return; last = now; draw(); };
    size(); cv.classList.add("on");
    window.addEventListener("resize", size);
    if (!calm) raf = requestAnimationFrame(loop);
    return () => { cancelAnimationFrame(raf); window.removeEventListener("resize", size); };
  }, []);
  return <div className="atmo" aria-hidden="true"><canvas ref={ref} /></div>;
}

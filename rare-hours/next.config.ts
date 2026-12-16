import type { NextConfig } from "next";

const config: NextConfig = {
  serverExternalPackages: ["@electric-sql/pglite", "onnxruntime-web", "sharp", "pg"],
  // The cut-out model and its WASM runtime must ship with the server functions that run the spin job.
  outputFileTracingIncludes: {
    "/api/**": ["./models/**", "./node_modules/onnxruntime-web/dist/ort-wasm-simd-threaded.*"],
  },
};
export default config;

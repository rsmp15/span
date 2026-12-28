// Static export of adapted HeroUI docs Next.js TSX source; no hosted services.
const basePath = process.env.NEXT_PUBLIC_BASE_PATH || "";

export default {
  output: "export",
  trailingSlash: true,
  images: { unoptimized: true },
  devIndicators: false,
  ...(basePath ? { basePath, assetPrefix: `${basePath}/` } : {}),
};

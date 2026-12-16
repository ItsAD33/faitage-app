// Génère les images de l'app Android à partir du logo Faîtage (toit blanc, maison bleue, fond bleu nuit).
// Usage : node resources-android/generer.js
// → resources-android/ : icon-only.png, icon-foreground.png, icon-background.png, splash.png, splash-dark.png
//   (lus par « npx capacitor-assets generate --android --assetPath resources-android » sur Codemagic)
// → ../app-store/google-play/ : icone-512.png et banniere-1024x500.png pour la fiche Google Play
// Aucune dépendance : même rendu que icones.js (sur-échantillonnage 4 × 4, encodeur PNG avec zlib).
const fs = require("fs");
const path = require("path");
const zlib = require("zlib");

const FOND = [10, 16, 32], BLANC = [255, 255, 255], BLEU = [76, 141, 255];
const TOIT = [[12, 35], [32, 16], [52, 35]], TOIT_EP = 6.4;
const MAISON = [[20, 38.5], [20, 50], [44, 50], [44, 38.5]], MAISON_EP = 5.4;

function distSegment(px, py, a, b) {
  const dx = b[0] - a[0], dy = b[1] - a[1];
  const t = Math.max(0, Math.min(1, ((px - a[0]) * dx + (py - a[1]) * dy) / (dx * dx + dy * dy)));
  const x = a[0] + t * dx - px, y = a[1] + t * dy - py;
  return Math.sqrt(x * x + y * y);
}
function dansTrait(px, py, pts, ep) {
  for (let i = 0; i < pts.length - 1; i++) if (distSegment(px, py, pts[i], pts[i + 1]) <= ep / 2) return true;
  return false;
}

// Image l × h ; le logo (carré de 64 unités) occupe un carré de côté `cote` pixels centré en (cx, cy).
// fond : true = bleu nuit partout, false = transparent autour du logo.
function rendre(l, h, cote, cx, cy, fond) {
  const px = Buffer.alloc(l * h * 4), N = 4, k = 64 / cote, x0 = cx - cote / 2, y0 = cy - cote / 2;
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < l; x++) {
      let r = 0, g = 0, b = 0, a = 0;
      for (let sy = 0; sy < N; sy++) {
        for (let sx = 0; sx < N; sx++) {
          const ux = (x + (sx + 0.5) / N - x0) * k, uy = (y + (sy + 0.5) / N - y0) * k;
          let c = fond ? FOND : null;
          if (dansTrait(ux, uy, MAISON, MAISON_EP)) c = BLEU;
          if (dansTrait(ux, uy, TOIT, TOIT_EP)) c = BLANC;
          if (!c) continue;
          r += c[0]; g += c[1]; b += c[2]; a += 1;
        }
      }
      const i = (y * l + x) * 4;
      if (a) { px[i] = Math.round(r / a); px[i + 1] = Math.round(g / a); px[i + 2] = Math.round(b / a); }
      px[i + 3] = Math.round((a / (N * N)) * 255);
    }
  }
  return px;
}

const CRC = (() => { const t = new Uint32Array(256); for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; } return t; })();
function crc32(buf) { let c = 0xFFFFFFFF; for (const o of buf) c = CRC[(c ^ o) & 0xFF] ^ (c >>> 8); return (c ^ 0xFFFFFFFF) >>> 0; }
function bloc(type, data) {
  const t = Buffer.from(type, "ascii"), l = Buffer.alloc(4), c = Buffer.alloc(4);
  l.writeUInt32BE(data.length); c.writeUInt32BE(crc32(Buffer.concat([t, data])));
  return Buffer.concat([l, t, data, c]);
}
function png(l, h, rgba) {
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(l, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 6;
  const ligne = l * 4 + 1, lignes = Buffer.alloc(ligne * h);
  for (let y = 0; y < h; y++) rgba.copy(lignes, y * ligne + 1, y * l * 4, (y + 1) * l * 4);
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), bloc("IHDR", ihdr), bloc("IDAT", zlib.deflateSync(lignes, { level: 9 })), bloc("IEND", Buffer.alloc(0))]);
}
function ecrire(fichier, l, h, rgba) {
  fs.mkdirSync(path.dirname(fichier), { recursive: true });
  fs.writeFileSync(fichier, png(l, h, rgba));
  console.log("  " + path.relative(process.cwd(), fichier));
}

const ICI = __dirname, PLAY = path.join(__dirname, "..", "..", "app-store", "google-play");
console.log("Images Android :");
// Icône adaptative : Android découpe un cercle ou un carré arrondi dans les 66 % centraux → logo à 70 % du cadre.
ecrire(path.join(ICI, "icon-foreground.png"), 1024, 1024, rendre(1024, 1024, 720, 512, 512, false));
ecrire(path.join(ICI, "icon-background.png"), 1024, 1024, rendre(1024, 1024, 1, -10, -10, true));
ecrire(path.join(ICI, "icon-only.png"), 1024, 1024, rendre(1024, 1024, 1024, 512, 512, true));
const splash = rendre(2732, 2732, 512, 1366, 1366, true);
ecrire(path.join(ICI, "splash.png"), 2732, 2732, splash);
ecrire(path.join(ICI, "splash-dark.png"), 2732, 2732, splash);
// Fiche Google Play : icône 512 × 512 et image de présentation 1024 × 500
ecrire(path.join(PLAY, "icone-512.png"), 512, 512, rendre(512, 512, 512, 256, 256, true));
ecrire(path.join(PLAY, "banniere-1024x500.png"), 1024, 500, rendre(1024, 500, 360, 512, 250, true));

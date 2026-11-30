// Genera las imágenes de marca de la app (assets/branding/) a partir del logotipo de la web.
// La web solo se LEE: se usa su copia de la librería sharp y su logotipo. Uso en el README.
// Logotipo completo (horno + «FORNEA PIZZERIA») sobre fondo blanco, como en la web.
const path = require('path');
const fs = require('fs');
const [webDir, logo, outDir] = process.argv.slice(2);
const sharp = require(path.join(webDir, 'node_modules', 'sharp'));

const WHITE = { r: 255, g: 255, b: 255, alpha: 1 };
const CLEAR = { r: 0, g: 0, b: 0, alpha: 0 };
/** PNG con paleta optimizada: mucho más ligero y sin diferencia visible en el móvil. */
const PNG = { palette: true, quality: 90, effort: 10, compressionLevel: 9 };

async function fullLogo(maxWidth, maxHeight) {
  return sharp(logo)
    .trim()
    .resize(maxWidth, maxHeight, { fit: 'inside' })
    .png()
    .toBuffer();
}

async function onCanvas(size, background, image, file) {
  await sharp({ create: { width: size, height: size, channels: 4, background } })
    .composite([{ input: image, gravity: 'center' }])
    .png(PNG)
    .toFile(path.join(outDir, file));
  console.log('creado', file);
}

(async () => {
  fs.mkdirSync(outDir, { recursive: true });
  // Icono completo (iOS y Android antiguos): el logotipo ocupa casi todo el ancho.
  await onCanvas(1024, WHITE, await fullLogo(880, 880), 'icon.png');
  // Icono adaptativo de Android: el sistema recorta los bordes; el logotipo queda en la zona segura.
  await onCanvas(1024, CLEAR, await fullLogo(640, 640), 'icon_foreground.png');
  // Arranque en Android 12+: el sistema muestra la imagen dentro de un círculo.
  await onCanvas(1152, CLEAR, await fullLogo(720, 720), 'splash_android12.png');
  // Arranque en el resto: el logotipo completo.
  await sharp(logo)
    .trim()
    .resize(768, 768, { fit: 'inside' })
    .png(PNG)
    .toFile(path.join(outDir, 'splash.png'));
  console.log('creado splash.png');
})().catch((e) => { console.error(e.message); process.exit(1); });

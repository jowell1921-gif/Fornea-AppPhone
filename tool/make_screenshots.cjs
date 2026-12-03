// Monta las capturas de la ficha de Google Play: 1080×1920 (9:16; Google no admite un lado más del
// doble que el otro y el Xiaomi hace 1080×2400), con un título de la marca encima de cada una.
// Usa la copia de sharp de la web (solo lectura) y las tipografías de la app.
//
//   node tool/make_screenshots.cjs "<ruta de Pizzeria FORNO>\frontend"
const path = require('path');
const fs = require('fs');
const [webDir] = process.argv.slice(2);
const sharp = require(path.join(webDir, 'node_modules', 'sharp'));

const ROOT = path.join(__dirname, '..');
const RAW = path.join(ROOT, 'store', 'screenshots', 'raw');
const OUT = path.join(ROOT, 'store', 'screenshots');
const TITLE_FONT = path.join(ROOT, 'assets', 'fonts', 'barlow_condensed', 'BarlowCondensed-ExtraBold.ttf');
const EYEBROW_FONT = path.join(ROOT, 'assets', 'fonts', 'inter', 'Inter-SemiBold.ttf');

const W = 1080;
const H = 1920;
const CREAM = { r: 0xf5, g: 0xe6, b: 0xc8, alpha: 1 };
const TITLE_TOP = 140;
const GAP = 50;
const BOTTOM = 60;
const RADIUS = 36;

/**
 * Capturas en orden. `crop` quita, en píxeles de la captura, la barra de estado (arriba) y la de
 * gestos (abajo) cuando la captura las trae.
 */
const SHOTS = [
  { file: '01-inicio', title: 'Tu pizzería, en el móvil' },
  { file: '02-carta', title: 'Toda la carta, con alérgenos', crop: { top: 100, bottom: 110 } },
  { file: '03-ficha', title: 'Personaliza tu pizza' },
  { file: '04-carrito', title: 'Revisa tu pedido' },
  { file: '05-checkout', title: 'Recoger o a domicilio' },
  { file: '06-club', title: 'Suma puntos con FORNEA CLUB' },
  { file: '07-acceso', title: 'Una cuenta para web y app' },
];

function findRaw(name) {
  const file = fs.readdirSync(RAW).find((f) => path.parse(f).name === name);
  return file ? path.join(RAW, file) : null;
}

/** Texto con la tipografía de la marca: `font` es el nombre de la familia y el tamaño (Pango). */
async function text(markup, font, fontfile, width) {
  return sharp({ text: { text: markup, font, fontfile, width, align: 'center', rgba: true, dpi: 72 } })
    .png()
    .toBuffer();
}

async function roundedScreenshot(file, crop, maxWidth, maxHeight) {
  let image = sharp(file);
  if (crop) {
    const meta = await image.metadata();
    image = sharp(
      await image
        .extract({ left: 0, top: crop.top, width: meta.width, height: meta.height - crop.top - crop.bottom })
        .toBuffer(),
    );
  }
  const resized = await image.resize(maxWidth, maxHeight, { fit: 'inside' }).png().toBuffer();
  const { width, height } = await sharp(resized).metadata();
  const mask = Buffer.from(
    `<svg width="${width}" height="${height}"><rect width="${width}" height="${height}" rx="${RADIUS}" ry="${RADIUS}"/></svg>`,
  );
  const rounded = await sharp(resized).composite([{ input: mask, blend: 'dest-in' }]).png().toBuffer();
  return { buffer: rounded, width, height };
}

(async () => {
  let index = 0;
  for (const shot of SHOTS) {
    const raw = findRaw(shot.file);
    if (!raw) {
      console.log('falta', shot.file, '(se omite)');
      continue;
    }
    index += 1;
    const eyebrow = await text('<span foreground="#A87A22" letter_spacing="4000">FORNEA · APP DE DEMOSTRACIÓN</span>', 'Inter SemiBold 30', EYEBROW_FONT, W - 120);
    const title = await text(`<span foreground="#171717">${shot.title.toUpperCase()}</span>`, 'Barlow Condensed ExtraBold 96', TITLE_FONT, W - 120);
    const eyebrowMeta = await sharp(eyebrow).metadata();
    const titleMeta = await sharp(title).metadata();
    // La captura empieza debajo del título (una o dos líneas) y ocupa el resto.
    const top = TITLE_TOP + titleMeta.height + GAP;
    const screenshot = await roundedScreenshot(raw, shot.crop, W - 160, H - top - BOTTOM);
    // Borde fino alrededor de la captura para separarla del fondo.
    const border = Buffer.from(
      `<svg width="${screenshot.width + 6}" height="${screenshot.height + 6}"><rect x="1.5" y="1.5" width="${screenshot.width + 3}" height="${screenshot.height + 3}" rx="${RADIUS + 3}" fill="none" stroke="#D9C49A" stroke-width="3"/></svg>`,
    );
    const left = Math.round((W - screenshot.width) / 2);
    const name = `${String(index).padStart(2, '0')}-${shot.file.replace(/^\d+-/, '')}.png`;
    await sharp({ create: { width: W, height: H, channels: 4, background: CREAM } })
      .composite([
        { input: eyebrow, left: Math.round((W - eyebrowMeta.width) / 2), top: 90 },
        { input: title, left: Math.round((W - titleMeta.width) / 2), top: TITLE_TOP },
        { input: border, left: left - 3, top: top - 3 },
        { input: screenshot.buffer, left, top },
      ])
      .flatten({ background: CREAM })
      .png({ compressionLevel: 9 })
      .toFile(path.join(OUT, name));
    console.log('creado', name);
  }
})().catch((e) => { console.error(e.message); process.exit(1); });

// Genera los recursos gráficos de la ficha de Google Play (store/) a partir del logotipo de la web y
// de la imagen de la pizza de la app. La web solo se LEE (su copia de sharp y su logotipo).
//
//   node tool/make_store_assets.cjs "<ruta de Pizzeria FORNO>\frontend" "<…>\public\image\logo-fornea.webp" store
const path = require('path');
const fs = require('fs');
const [webDir, logo, outDir] = process.argv.slice(2);
const sharp = require(path.join(webDir, 'node_modules', 'sharp'));

const WHITE = { r: 255, g: 255, b: 255, alpha: 1 };
const CREAM = { r: 0xf5, g: 0xe6, b: 0xc8, alpha: 1 };
const PIZZA = path.join(__dirname, '..', 'assets', 'images', 'hero_pizza.webp');

async function fitted(file, maxWidth, maxHeight) {
  return sharp(file).trim().resize(maxWidth, maxHeight, { fit: 'inside' }).png().toBuffer();
}

/** Gráfico destacado 1024×500 (sin transparencia, como pide Google Play). */
async function featureGraphic(background, file) {
  const logoImage = await fitted(logo, 470, 380);
  const pizza = await fitted(PIZZA, 520, 470);
  const pizzaMeta = await sharp(pizza).metadata();
  await sharp({ create: { width: 1024, height: 500, channels: 4, background } })
    .composite([
      { input: logoImage, left: 40, top: Math.round((500 - (await sharp(logoImage).metadata()).height) / 2) },
      { input: pizza, left: 1024 - pizzaMeta.width - 20, top: Math.round((500 - pizzaMeta.height) / 2) },
    ])
    .flatten({ background })
    .png({ compressionLevel: 9 })
    .toFile(path.join(outDir, file));
  console.log('creado', file);
}

(async () => {
  fs.mkdirSync(outDir, { recursive: true });
  // Icono de la ficha: 512×512, el mismo diseño que el de la app (Google redondea las esquinas).
  await sharp({ create: { width: 512, height: 512, channels: 4, background: WHITE } })
    .composite([{ input: await fitted(logo, 440, 440), gravity: 'center' }])
    .png({ compressionLevel: 9 })
    .toFile(path.join(outDir, 'icon-512.png'));
  console.log('creado icon-512.png');
  // Fondo crema elegido por el usuario (2026-12-03).
  await featureGraphic(CREAM, 'feature-graphic.png');
})().catch((e) => { console.error(e.message); process.exit(1); });

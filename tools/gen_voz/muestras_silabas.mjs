// Genera variantes de pronunciación de sílabas sueltas para elegir a oído.
// Uso: node muestras_silabas.mjs  (escribe en ./muestras/silabas/<variante>/<silaba>.mp3)
import { MsEdgeTTS, OUTPUT_FORMAT } from 'msedge-tts';
import { createWriteStream, mkdirSync } from 'node:fs';
import { join } from 'node:path';

const VOZ = process.env.VOZ ?? 'es-MX-DaliaNeural';
const SILABAS = ['ma', 'pla', 'tra', 'sol', 'cho', 'gle'];

const ssml = (cuerpo) =>
  `<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" xml:lang="es-MX">` +
  `<voice name="${VOZ}">${cuerpo}</voice></speak>`;

// Cada variante recibe la sílaba y devuelve el SSML completo.
const VARIANTES = {
  // 1. Como está hoy (texto plano, -15% velocidad, +5% tono).
  actual: (s) => ssml(`<prosody rate="-15%" pitch="+5%">${s}</prosody>`),
  // 2. Más lenta, con punto final para cerrar la entonación.
  lenta: (s) => ssml(`<prosody rate="-35%" pitch="+0%">${s}.</prosody>`),
  // 3. Signos de exclamación: entonación viva, como llamando la atención.
  exclama: (s) => ssml(`<prosody rate="-25%" pitch="+8%">¡${s}!</prosody>`),
  // 4. Puntos suspensivos antes: la voz arranca más pausada, sin pegarla.
  suspensivos: (s) => ssml(`<prosody rate="-30%">... ${s}.</prosody>`),
  // 5. Mayúscula inicial y coma: tono de maestra que dicta.
  dictado: (s) =>
    ssml(`<prosody rate="-30%" pitch="+3%">${s[0].toUpperCase()}${s.slice(1)},</prosody>`),
};

// Conversión mínima sílaba española -> IPA (suficiente para las muestras).
function aIpa(s) {
  return s
    .replace(/ch/g, 'tʃ')
    .replace(/gl/g, 'ɡl')
    .replace(/g(?=[ao])/g, 'ɡ')
    .replace(/c(?=[aou])/g, 'k')
    .replace(/qu/g, 'k')
    .replace(/ñ/g, 'ɲ');
}

async function nuevo() {
  const t = new MsEdgeTTS();
  await t.setMetadata(VOZ, OUTPUT_FORMAT.AUDIO_24KHZ_48KBITRATE_MONO_MP3);
  return t;
}

let tts = await nuevo();
for (const [nombre, armar] of Object.entries(VARIANTES)) {
  const dir = join('muestras', 'silabas', nombre);
  mkdirSync(dir, { recursive: true });
  let fallos = 0;
  for (const s of SILABAS) {
    try {
      await new Promise((ok, mal) => {
        const { audioStream } = tts.rawToStream(armar(s));
        const out = createWriteStream(join(dir, `${s}.mp3`));
        audioStream.pipe(out);
        out.on('finish', ok);
        out.on('error', mal);
        audioStream.on('error', mal);
      });
    } catch (e) {
      fallos++;
      tts.close();
      tts = await nuevo();
    }
  }
  console.log(fallos ? `FALLÓ ${nombre} (${fallos}/${SILABAS.length})` : `listo ${nombre}`);
}
tts.close();

// Genera una muestra corta con varias voces para elegir a oído.
// Uso: node muestra.mjs  (escribe en ./muestras/<voz>/<clave>.mp3)
import { MsEdgeTTS, OUTPUT_FORMAT } from 'msedge-tts';
import { mkdirSync, createWriteStream } from 'node:fs';
import { join } from 'node:path';

const VOCES = [
  'es-MX-DaliaNeural',
  'es-CO-SalomeNeural',
  'es-ES-ElviraNeural',
];
const TEXTOS = {
  ma: 'ma',
  que: 'que',
  gue: 'gue',
  pla: 'pla',
  tomate: 'tomate',
  campesino: 'campesino',
  frase: 'Todos respetamos el templo',
  muybien: '¡Muy bien!',
  felicitaciones: '¡Felicitaciones!',
  pregunta: '¿Cómo se llama?',
};

for (const voz of VOCES) {
  const dir = join('muestras', voz);
  mkdirSync(dir, { recursive: true });
  const tts = new MsEdgeTTS();
  await tts.setMetadata(voz, OUTPUT_FORMAT.AUDIO_24KHZ_48KBITRATE_MONO_MP3);
  for (const [clave, texto] of Object.entries(TEXTOS)) {
    const { audioStream } = tts.toStream(texto, { rate: '-15%', pitch: '+5%' });
    await new Promise((ok, mal) => {
      const out = createWriteStream(join(dir, `${clave}.mp3`));
      audioStream.pipe(out);
      out.on('finish', ok);
      out.on('error', mal);
      audioStream.on('error', mal);
    });
  }
  tts.close();
  console.log('listo', voz);
}

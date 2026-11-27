// Genera variantes de cada sílaba sospechosa, las recorta como generar.mjs y mide su duración.
// Uso: node probar_variantes.mjs [sil1,sil2,...]   -> muestras/variantes/<variante>/<silaba>.mp3
import { MsEdgeTTS, OUTPUT_FORMAT } from 'msedge-tts';
import { spawnSync } from 'node:child_process';
import { createWriteStream, mkdirSync, unlinkSync } from 'node:fs';
import { join } from 'node:path';

const VOZ = 'es-MX-DaliaNeural';
const SUSPECHOSAS = 'lle cra cre ble dra pri ce ci fri ne ru cu vu vo ba us dre gi ho xi xo xu ac uc ic um az as y'.split(' ');
const lista = process.argv[2] ? process.argv[2].split(',') : SUSPECHOSAS;

// Reescritura fonética (español latino: seseo, ll=y, v=b).
const FONETICA = {
  lle: 'ye', ce: 'se', ci: 'si', vu: 'bu', vo: 'bo', us: 'uz', gi: 'ji', ho: 'o',
  cu: 'ku', ru: 'rru', ac: 'ak', uc: 'uk', ic: 'ik', xi: 'ksi', xo: 'kso', xu: 'ksu',
  cra: 'kra', cre: 'kre', ble: 'blé', dra: 'dra', pri: 'pri', fri: 'fri', ne: 'né',
  ba: 'ba', dre: 'dre', um: 'um', az: 'as', as: 'as', y: 'i griega',
};

const ssml = (cuerpo) =>
  `<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" xml:lang="es-MX">` +
  `<voice name="${VOZ}">${cuerpo}</voice></speak>`;
const pro = (rate, t) => ssml(`<prosody rate="${rate}" pitch="+8%">${t}</prosody>`);

// sub_alias (<sub alias>) se probó: el servicio cierra la conexión sin audio (FALLA), descartado.
const VARIANTES = {
  actual: (s) => pro('-40%', `¡${s}!`),
  sin_signos: (s) => pro('-40%', s),
  r30_sin_signos: (s) => pro('-30%', s),
  fonetica: (s) => pro('-40%', `¡${FONETICA[s] ?? s}!`),
  acento: (s) => pro('-40%', `¡${s.replace(/[aeiou](?=[^aeiou]*$)/, (v) => ({ a: 'á', e: 'é', i: 'í', o: 'ó', u: 'ú' })[v])}!`),
  fonetica_sin_signos: (s) => pro('-40%', FONETICA[s] ?? s),
};

function recortar(entrada, salida) {
  const filtro =
    'silenceremove=start_periods=1:start_threshold=-38dB:start_silence=0,' +
    'areverse,silenceremove=start_periods=1:start_threshold=-38dB:start_silence=0.12,areverse,' +
    'adelay=100:all=1,apad=pad_dur=0.15';
  const r = spawnSync('ffmpeg', ['-y', '-v', 'error', '-i', entrada, '-af', filtro, '-ar', '24000', '-ac', '1', '-b:a', '48k', salida], { encoding: 'utf8' });
  if (r.status !== 0) throw new Error(`ffmpeg: ${r.stderr}`);
}
function medir(archivo) {
  const r = spawnSync('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', archivo], { encoding: 'utf8' });
  return parseFloat(r.stdout);
}
async function nuevo() {
  const t = new MsEdgeTTS();
  await t.setMetadata(VOZ, OUTPUT_FORMAT.AUDIO_24KHZ_48KBITRATE_MONO_MP3);
  return t;
}
async function generar(tts, xml, archivo) {
  const crudo = `${archivo}.crudo`;
  await new Promise((ok, mal) => {
    const { audioStream } = tts.rawToStream(xml);
    const out = createWriteStream(crudo);
    audioStream.pipe(out);
    out.on('finish', ok);
    out.on('error', mal);
    audioStream.on('error', mal);
  });
  try { recortar(crudo, archivo); } finally { unlinkSync(crudo); }
}

let tts = await nuevo();
const tabla = {};
for (const [nombre, armar] of Object.entries(VARIANTES)) {
  const dir = join('muestras', 'variantes', nombre);
  mkdirSync(dir, { recursive: true });
  for (const s of lista) {
    const archivo = join(dir, `${s}.mp3`);
    let dur = NaN;
    for (let i = 0; i < 3 && Number.isNaN(dur); i++) {
      try {
        await generar(tts, armar(s), archivo);
        dur = medir(archivo);
      } catch {
        tts.close();
        tts = await nuevo();
      }
    }
    (tabla[s] ??= {})[nombre] = Number.isNaN(dur) ? 'FALLA' : dur.toFixed(2);
  }
}
tts.close();
console.table(tabla);

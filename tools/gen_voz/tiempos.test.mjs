// Ejecutar: node --test
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { limites, tiemposDePalabras } from './tiempos.mjs';

const aviso = (ms, texto) =>
  Buffer.from(
    JSON.stringify({
      Metadata: [{ Type: 'WordBoundary', Data: { Offset: ms * 10000, text: { Text: texto } } }],
    }),
  );

test('usa los avisos del servicio, corridos al inicio del clip recortado', () => {
  const a = limites([aviso(200, 'El'), aviso(450, 'oso'), aviso(900, 'toma')]);
  assert.deepEqual(tiemposDePalabras('El oso toma', a, 1500), [100, 350, 800]);
});

test('sin un aviso por palabra, reparte la duración según las letras', () => {
  const t = tiemposDePalabras('El oso toma sopa.', [], 2250);
  assert.equal(t.length, 4);
  assert.equal(t[0], 100);
  for (let i = 1; i < t.length; i++) assert.ok(t[i] > t[i - 1]);
  assert.ok(t[3] < 2100);
});

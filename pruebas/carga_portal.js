import http from 'k6/http';
import { check, sleep } from 'k6';

// Uso: PORTAL_URL=https://nexo-traza-xxxx.southcentralus.cloudapp.azure.com k6 run pruebas/carga_portal.js
const BASE_URL = __ENV.PORTAL_URL || 'http://10.10.40.10';

export const options = {
  stages: [
    { duration: '30s', target: 10 }, // Calentamiento
    { duration: '1m', target: 30 },  // Carga sostenida
    { duration: '30s', target: 50 }, // Pico para buscar umbral de capacidad
    { duration: '20s', target: 0 },  // Enfriamiento
  ],
  thresholds: {
    http_req_duration: ['p(95)<500'],
    http_req_failed: ['rate<0.01'],
  },
};

export default function () {
  const resHealth = http.get(`${BASE_URL}/health`);
  check(resHealth, {
    'health status 200': (r) => r.status === 200,
  });

  const resPortal = http.get(`${BASE_URL}/`);
  check(resPortal, {
    'portal status 200': (r) => r.status === 200,
    'contiene lotes': (r) => r.body && r.body.includes('LOT-2026-001'),
  });

  sleep(1);
}

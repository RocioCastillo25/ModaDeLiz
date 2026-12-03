// Temporadas de las prendas. En la base se guardan sin acentos ("Otono-Invierno", "Todo el anio"),
// igual que en los datos iniciales y en la app; aquí solo se traduce el texto que se muestra.
// Así no hay que migrar datos y la app y la API siguen funcionando igual.

export const TEMPORADAS = [
  { valor: 'Primavera-Verano', texto: 'Primavera-Verano' },
  { valor: 'Otono-Invierno', texto: 'Otoño-Invierno' },
  { valor: 'Todo el anio', texto: 'Todo el año' },
];

/** Texto para mostrar; un valor que no está en la lista se muestra tal cual y uno vacío como "—". */
export function textoTemporada(valor) {
  if (!valor) return '—';
  return TEMPORADAS.find((t) => t.valor === valor)?.texto ?? valor;
}

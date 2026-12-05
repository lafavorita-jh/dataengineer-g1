# Descripción de proyecto
Se trabaja el proyecto llamado 'Termómetro económico'
La gerencia de una empresa que elabora ácidos para flotación de minerales trimestralmente renegocia los precios del ácido, cada tres meses se evalúa si es necesario cambiar el precio y para ello la gerencia requiere data del contexto macro de la economía (el precio del producto se pacta en dólares, las materias primas se compra en dólares)

Preguntas a responder 
• ¿Cómo se movió el dólar en los meses de mayor inflación?	
• ¿Cuál fue la semana más volátil del tipo de cambio?
• ¿Cómo crece el PBI del Perú frente a sus vecinos?



#  De dónde salen los datos

## Fuentes verificadas

Verifiqué las series contra las APIs. Estas son las que deben quedar en el catálogo:

| Uso | Fuente | Código | Frecuencia | Unidad |
|---|---|---|---|---|
| Tipo de cambio interbancario compra | BCRPData | `PD04637PD` | Diaria | S/ por US$ |
| Tipo de cambio interbancario venta | BCRPData | `PD04638PD` | Diaria | S/ por US$ |
| Inflación mensual (IPC Lima, var. %) | BCRPData | `PN01271PM` | Mensual | % |
| Inflación 12 meses (IPC Lima, var. %) | BCRPData | `PN01273PM` | Mensual | % |
| Tasa de referencia de política monetaria | BCRPData | `PD04722MM` | Mensual | % |
| Crecimiento anual del PBI real | World Bank | `NY.GDP.MKTP.KD.ZG` | Anual | % |
| Inflación anual (IPC) | World Bank | `FP.CPI.TOTL.ZG` | Anual | % |

Países del Banco Mundial: `per;chl;col;mex;bra`, rango `2015:2025`.

URLs:

```text
https://estadisticas.bcrp.gob.pe/estadisticas/series/api/{codigo}/json/{inicio}/{fin}/esp
https://api.worldbank.org/v2/country/per;chl;col;mex;bra/indicator/{indicador}?format=json&date=2015:2025&per_page=1000&page=1
```



# Arquitectura completa

```text
  BCRPData (API)          World Bank (API)
       │                        │
       └──────────┬─────────────┘
                  ▼
     NOTEBOOK 1 · Extracción (E/L)
     - requests + timeout + reintentos/backoff
     - valida contrato antes de escribir
     - guarda JSON en Volume (respaldo)
     - APPEND en Bronze
                  │
                  ▼
     BRONZE  · Delta append-only
     JSON crudo + metadatos de auditoría
                  │
                  ▼
     dbt · STAGING (vistas)
     parsea JSON, fechas en español, "n.d."
                  │
                  ▼
     dbt · SILVER (incremental MERGE)
     tipado, deduplicado, row_hash, cuarentena
                  │
                  ▼
     dbt · GOLD (tablas, overwrite)
     modelo estrella + marts que responden preguntas
                  │
                  ▼
     dbt · BI (vistas en español)
     contrato de consumo para Power BI
                  │
                  ▼
     POWER BI  ──►  Dashboard
                  │
                  └── Plan B: CSV exportados al Volume `bi.exports`
```




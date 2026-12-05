
## 🎥 Demo del proyecto

[![Ver demostración del proyecto](https://img.youtube.com/vi/kw5xTGt7GS4/hqdefault.jpg)](https://youtu.be/kw5xTGt7GS4)

*Haz clic en la imagen para reproducir el video.*

# El problema

La gerencia de una empresa productora de ácidos para flotación de minerales renegocia sus precios cada trimestre con ventas y compras pactadas en dólares, pero carece de un monitoreo centralizado y recurrente del entorno macroeconómico para decidir si debe ajustar precios.

> **En una frase:** Ayudar a la gerencia a decidir cada trimestre si ajusta el precio de sus ácidos mediante datos macroeconómicos confiables sobre el tipo de cambio, la inflación y el crecimiento regional.
> 
> 

#### Preguntas clave a responder

* **Tipo de cambio e inflación:** ¿Cómo se comportó el tipo de cambio interbancario (compra/venta) en los meses de mayor inflación (IPC Lima)?


* **Volatilidad cambiaria:** ¿Cuál fue la semana de mayor volatilidad del tipo de cambio y qué magnitud tuvo esa variación?


* **Contexto regional:** ¿Cómo ha evolucionado el crecimiento anual del PBI real del Perú frente a sus pares regionales (Chile, Colombia, México y Brasil) en el periodo analizado?



---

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


# Como replicar este proyecto
## Notebooks
En Databricks en el 'workspace' puede colocar los notebook y ejecutar el 'setup.ipynb' para crear la estructura 'bronze' de los datos

## DBT
El repositorio 'https://github.com/lafavorita-jh/dataengineer-g1' tiene la carpeta 'proyecto_final/dbt_termometro' se encuentra toda la estructura del bdt para la capa 'silver'(staging) y 'gold'(marts)
## PipeLine en Jobs de data bricks
Desde Jobs de Data Bricks ejecutamos el Notebook '1_ingesta_bronze' y configuramos la frecuencia semanal ya que gerencia sule revisar estos datos los Miercoles al medio día en reunión. 
Y para la tranformación de datos configuramos una 'Task dbt' que la conectamos directamente con la carpeta 'proyecto_final/dbt_termometro' en Git hub. 

## Respuesta a las preguntas
Desde power BI se hace las visualizaciones para que gerencia pueda visualizar la data trabajada y tenga el contexto para analizar las posibilidades de negociación de precios de manera anticipada.


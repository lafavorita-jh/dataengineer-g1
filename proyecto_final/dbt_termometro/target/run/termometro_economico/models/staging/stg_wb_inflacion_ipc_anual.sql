
      
  
  
  
  create or replace view `termometro_economico`.`silver_silver`.`stg_wb_inflacion_ipc_anual`
  
  
  as (
    with base as (
    select
        frequency as frecuencia,
        ingestion_timestamp,
        from_json(
            raw_payload,
            'ARRAY<STRING>'
        ) as payload_arr
    from `termometro_economico`.`bronze`.`wb_inflacion_ipc_anual`
),
registros as (
    select
        frecuencia,
        ingestion_timestamp,
        from_json(
            payload_arr[1],
            'ARRAY<STRUCT<
                countryiso3code:STRING,
                country:STRUCT<id:STRING,value:STRING>,
                indicator:STRUCT<id:STRING,value:STRING>,
                date:STRING,
                value:DOUBLE
            >>'
        ) as filas
    from base
),
explotado as (
    select
        upper(trim(r.countryiso3code)) as pais_iso3,
        trim(r.country.value) as pais_nombre,
        trim(r.indicator.id) as codigo_indicador,
        'INFLACION_ANUAL_WB' as indicador_tipo,
        '%' as unidad,
        frecuencia,
        try_cast(trim(r.date) as int) as anio,
        cast(r.value as double) as valor,
        ingestion_timestamp,
        row_number() over (
            partition by upper(trim(r.countryiso3code)), trim(r.indicator.id), trim(r.date)
            order by ingestion_timestamp desc
        ) as rn
    from registros
    lateral view explode(filas) as r
)
select
    pais_iso3,
    pais_nombre,
    codigo_indicador,
    indicador_tipo,
    unidad,
    frecuencia,
    anio,
    valor,
    ingestion_timestamp
from explotado
where rn = 1
  and pais_iso3 is not null
  and anio is not null
  and valor is not null
  )


    
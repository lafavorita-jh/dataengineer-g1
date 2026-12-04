
      
  
  
  
  create or replace view `termometro_economico`.`silver_silver`.`stg_bcrp_tc_venta`
  
  
  as (
    with base as (
    select
        source_code as codigo_serie,
        source_name as nombre_serie,
        frequency as frecuencia,
        payload_hash,
        ingestion_timestamp,
        from_json(
            raw_payload,
            'STRUCT<periods:ARRAY<STRUCT<name:STRING,values:ARRAY<STRING>>>>'
        ) as payload
    from `termometro_economico`.`bronze`.`bcrp_tc_venta`
),
explotado as (
    select
        codigo_serie,
        nombre_serie,
        frecuencia,
        trim(p.name) as periodo_crudo,
        trim(p.values[0]) as valor_crudo,
        payload_hash,
        ingestion_timestamp,
        row_number() over (
            partition by codigo_serie, trim(p.name)
            order by ingestion_timestamp desc
        ) as rn
    from base
    lateral view explode(payload.periods) as p
),
partes_fecha as (
    select
        codigo_serie,
        nombre_serie,
        frecuencia,
        periodo_crudo,
        valor_crudo,
        ingestion_timestamp,
        split(periodo_crudo, '\\.') as partes
    from explotado
    where rn = 1
),
con_fecha as (
    select
        codigo_serie,
        nombre_serie,
        frecuencia,
        periodo_crudo,
        make_date(
            case
                when length(trim(partes[2])) = 2 then 2000 + try_cast(trim(partes[2]) as int)
                else try_cast(trim(partes[2]) as int)
            end,
            case lower(trim(partes[1]))
                when 'ene' then 1
                when 'feb' then 2
                when 'mar' then 3
                when 'abr' then 4
                when 'may' then 5
                when 'jun' then 6
                when 'jul' then 7
                when 'ago' then 8
                when 'set' then 9
                when 'sep' then 9
                when 'oct' then 10
                when 'nov' then 11
                when 'dic' then 12
                else null
            end,
            try_cast(trim(partes[0]) as int)
        ) as fecha,
        case
            when lower(valor_crudo) in ('', 'n.d.', 'null') then cast(null as double)
            else try_cast(replace(valor_crudo, ',', '') as double)
        end as valor,
        ingestion_timestamp
    from partes_fecha
)
select
    codigo_serie,
    nombre_serie,
    frecuencia,
    fecha,
    valor,
    ingestion_timestamp
from con_fecha
where valor is not null
  and fecha is not null
  )


    
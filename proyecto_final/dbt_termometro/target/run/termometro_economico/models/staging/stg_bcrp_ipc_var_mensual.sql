
      
  
  
  
  create or replace view `termometro_economico`.`silver_silver`.`stg_bcrp_ipc_var_mensual`
  
  
  as (
    (
  with base as (
    select
      source_code as codigo_serie,
      frequency as frecuencia,
      ingestion_timestamp,
      from_json(
        raw_payload,
        'STRUCT<periods:ARRAY<STRUCT<name:STRING,values:ARRAY<STRING>>>>'
      ) as payload
    from
      `termometro_economico`.`bronze`.`bcrp_ipc_var_mensual`
  ),
  explotado as (
    select
      codigo_serie,
      frecuencia,
      trim(p.name) as periodo_crudo,
      trim(p.values[0]) as valor_crudo,
      ingestion_timestamp,
      row_number() over (
        partition by codigo_serie, trim(p.name)
        order by ingestion_timestamp desc
      ) as rn
    from
      base
      lateral view explode(payload.periods) as p
  ),
  limpio as (
    select
      codigo_serie,
      'INFLACION_MENSUAL' as indicador_tipo,
      '%' as unidad,
      frecuencia,
      periodo_crudo,
      split(periodo_crudo, '\\.') as partes_periodo,
      case
        when lower(valor_crudo) in ('', 'n.d.', 'null') then cast(null as double)
        else try_cast(replace(valor_crudo, ',', '') as double)
      end as valor,
      ingestion_timestamp
    from
      explotado
    where
      rn = 1
  ),
  con_fecha as (
    select
      codigo_serie,
      indicador_tipo,
      unidad,
      frecuencia,
      periodo_crudo,
      make_date(
        try_cast(trim(partes_periodo[1]) as int),
        case lower(trim(partes_periodo[0]))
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
        1
      ) as fecha,
      valor,
      ingestion_timestamp
    from
      limpio
  )
  select
    codigo_serie,
    indicador_tipo,
    unidad,
    frecuencia,
    fecha,
    valor,
    ingestion_timestamp
  from
    con_fecha
  where
    valor is not null
    and fecha is not null
)
  )


    
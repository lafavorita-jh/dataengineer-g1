
  
    
        create or replace table `termometro_economico`.`silver_gold`.`dim_indicador`
      
      
    using delta
  
      
      
      
      
      
      
      
      
      as
      with indicadores as (
    select distinct
        codigo_serie as codigo_indicador,
        'TC_VENTA' as indicador_tipo,
        nombre_serie as nombre_indicador,
        'S/ por US$' as unidad,
        frecuencia,
        'BCRP' as fuente
    from `termometro_economico`.`silver_silver`.`stg_bcrp_tc_venta`

    union all

    select distinct
        codigo_serie as codigo_indicador,
        'TC_COMPRA' as indicador_tipo,
        nombre_serie as nombre_indicador,
        'S/ por US$' as unidad,
        frecuencia,
        'BCRP' as fuente
    from `termometro_economico`.`silver_silver`.`stg_bcrp_tc_compra`

    union all

    select distinct
        codigo_serie as codigo_indicador,
        indicador_tipo,
        'Índice de Precios al Consumidor - Lima Metropolitana' as nombre_indicador,
        unidad,
        frecuencia,
        'BCRP' as fuente
    from `termometro_economico`.`silver_silver`.`stg_bcrp_ipc_indice_lima`

    union all

    select distinct
        codigo_serie as codigo_indicador,
        indicador_tipo,
        'Inflación Mensual (Variación % IPC Lima)' as nombre_indicador,
        unidad,
        frecuencia,
        'BCRP' as fuente
    from `termometro_economico`.`silver_silver`.`stg_bcrp_ipc_var_mensual`

    union all

    select distinct
        codigo_serie as codigo_indicador,
        indicador_tipo,
        'Tasa de Referencia de Política Monetaria' as nombre_indicador,
        unidad,
        frecuencia,
        'BCRP' as fuente
    from `termometro_economico`.`silver_silver`.`stg_bcrp_tasa_referencia`

    union all

    select distinct
        codigo_indicador,
        indicador_tipo,
        'Crecimiento del PIB (% anual)' as nombre_indicador,
        unidad,
        frecuencia,
        'Banco Mundial' as fuente
    from `termometro_economico`.`silver_silver`.`stg_wb_crecimiento_pib`

    union all

    select distinct
        codigo_indicador,
        indicador_tipo,
        'Inflación IPC (% anual)' as nombre_indicador,
        unidad,
        frecuencia,
        'Banco Mundial' as fuente
    from `termometro_economico`.`silver_silver`.`stg_wb_inflacion_ipc_anual`
)
select
    md5(concat_ws('|', fuente, codigo_indicador)) as indicador_key,
    codigo_indicador,
    indicador_tipo,
    nombre_indicador,
    unidad,
    frecuencia,
    fuente
from indicadores
  
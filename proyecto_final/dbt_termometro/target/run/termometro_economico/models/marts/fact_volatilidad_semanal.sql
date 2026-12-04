
  
    
        create or replace table `termometro_economico`.`silver_gold`.`fact_volatilidad_semanal`
      
      
    using delta
  
      
      
      
      
      
      
      
      
      as
      with diario as (
    select
        fecha,
        cast(date_trunc('week', fecha) as date) as inicio_semana_iso,
        concat(
            cast(year(date_trunc('week', fecha) + interval 3 days) as string),
            '-W',
            lpad(cast(weekofyear(fecha) as string), 2, '0')
        ) as anio_semana_iso,
        valor as tc_venta
    from `termometro_economico`.`silver_silver`.`stg_bcrp_tc_venta`
),
semanal as (
    select
        anio_semana_iso,
        inicio_semana_iso,
        count(*) as dias_cotizados,
        round(min(tc_venta), 4) as tc_min,
        round(max(tc_venta), 4) as tc_max,
        round(avg(tc_venta), 4) as tc_promedio,
        round(max(tc_venta) - min(tc_venta), 4) as rango_semanal,
        round(((max(tc_venta) - min(tc_venta)) / nullif(min(tc_venta), 0)) * 100.0, 4) as rango_semanal_pct,
        round(stddev_samp(tc_venta), 6) as desv_estandar_tc
    from diario
    group by anio_semana_iso, inicio_semana_iso
    having count(*) >= 2
)
select
    cast(date_format(inicio_semana_iso, 'yyyyMMdd') as int) as date_key,
    inicio_semana_iso as fecha,
    anio_semana_iso,
    dias_cotizados,
    tc_min,
    tc_max,
    tc_promedio,
    rango_semanal,
    rango_semanal_pct,
    desv_estandar_tc,
    dense_rank() over (order by rango_semanal desc, desv_estandar_tc desc) as ranking_volatilidad
from semanal
order by ranking_volatilidad
  
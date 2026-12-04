
  
    
        create or replace table `termometro_economico`.`silver_gold`.`dim_fecha`
      
      
    using delta
  
      
      
      
      
      
      
      
      
      as
      with rangos as (
    select
        least(
            (select min(fecha) from `termometro_economico`.`silver_silver`.`stg_bcrp_tc_venta`),
            (select min(fecha) from `termometro_economico`.`silver_silver`.`stg_bcrp_ipc_indice_lima`),
            (select make_date(min(anio), 1, 1) from `termometro_economico`.`silver_silver`.`stg_wb_crecimiento_pib`)
        ) as fecha_inicio,
        greatest(
            (select max(fecha) from `termometro_economico`.`silver_silver`.`stg_bcrp_tc_venta`),
            (select max(fecha) from `termometro_economico`.`silver_silver`.`stg_bcrp_ipc_indice_lima`),
            (select make_date(max(anio), 12, 31) from `termometro_economico`.`silver_silver`.`stg_wb_crecimiento_pib`)
        ) as fecha_fin
),
calendario as (
    select explode(sequence(fecha_inicio, fecha_fin, interval 1 day)) as fecha
    from rangos
)
select
    cast(date_format(fecha, 'yyyyMMdd') as int) as date_key,
    cast(fecha as date) as fecha,
    year(fecha) as anio,
    month(fecha) as mes,
    quarter(fecha) as trimestre,
    date_format(fecha, 'yyyy-MM') as anio_mes,
    cast(date_trunc('month', fecha) as date) as primer_dia_mes,
    concat(
        cast(year(date_trunc('week', fecha) + interval 3 days) as string),
        '-W',
        lpad(cast(weekofyear(fecha) as string), 2, '0')
    ) as anio_semana_iso,
    cast(date_trunc('week', fecha) as date) as inicio_semana_iso
from calendario
order by fecha
  
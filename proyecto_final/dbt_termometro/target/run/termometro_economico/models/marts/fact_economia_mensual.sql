
  
    
        create or replace table `termometro_economico`.`silver_gold`.`fact_economia_mensual`
      
      
    using delta
  
      
      
      
      
      
      
      
      
      as
      with tc_mensual as (
    select
        cast(date_trunc('month', v.fecha) as date) as primer_dia_mes,
        avg(v.valor) as tc_venta_promedio,
        max_by(v.valor, v.fecha) as tc_venta_cierre,
        avg(c.valor) as tc_compra_promedio
    from `termometro_economico`.`silver_silver`.`stg_bcrp_tc_venta` v
    left join `termometro_economico`.`silver_silver`.`stg_bcrp_tc_compra` c
        on v.fecha = c.fecha
    group by cast(date_trunc('month', v.fecha) as date)
),
ipc_indice as (
    select
        cast(fecha as date) as primer_dia_mes,
        valor as ipc_indice,
        lag(valor, 12) over (order by fecha) as ipc_indice_12m_atras
    from `termometro_economico`.`silver_silver`.`stg_bcrp_ipc_indice_lima`
),
base_mensual as (
    select
        t.primer_dia_mes,
        date_format(t.primer_dia_mes, 'yyyy-MM') as anio_mes,
        year(t.primer_dia_mes) as anio,
        month(t.primer_dia_mes) as mes,
        round(t.tc_venta_promedio, 4) as tc_venta_promedio,
        round(t.tc_venta_cierre, 4) as tc_venta_cierre,
        round(t.tc_compra_promedio, 4) as tc_compra_promedio,
        round(
            (t.tc_venta_promedio - lag(t.tc_venta_promedio) over (order by t.primer_dia_mes))
            / nullif(lag(t.tc_venta_promedio) over (order by t.primer_dia_mes), 0) * 100.0,
            4
        ) as var_tc_mensual_pct,
        round(i.ipc_indice, 2) as ipc_indice,
        round(((i.ipc_indice / nullif(i.ipc_indice_12m_atras, 0)) - 1) * 100.0, 2) as inflacion_12m_pct,
        round(m.valor, 2) as inflacion_mensual_pct,
        round(r.valor, 2) as tasa_referencia_pct,
        round(r.valor - lag(r.valor) over (order by t.primer_dia_mes), 2) as cambio_tasa_pp
    from tc_mensual t
    left join ipc_indice i
        on t.primer_dia_mes = i.primer_dia_mes
    left join `termometro_economico`.`silver_silver`.`stg_bcrp_ipc_var_mensual` m
        on t.primer_dia_mes = cast(m.fecha as date)
    left join `termometro_economico`.`silver_silver`.`stg_bcrp_tasa_referencia` r
        on t.primer_dia_mes = cast(r.fecha as date)
),
con_flags as (
    select
        *,
        round(tasa_referencia_pct - inflacion_12m_pct, 2) as tasa_real_ex_post_pct,
        percent_rank() over (order by inflacion_mensual_pct) as percentil_inflacion
    from base_mensual
)
select
    cast(date_format(primer_dia_mes, 'yyyyMMdd') as int) as date_key,
    primer_dia_mes as fecha,
    anio_mes,
    anio,
    mes,
    tc_venta_promedio,
    tc_venta_cierre,
    tc_compra_promedio,
    var_tc_mensual_pct,
    ipc_indice,
    inflacion_mensual_pct,
    inflacion_12m_pct,
    tasa_referencia_pct,
    cambio_tasa_pp,
    tasa_real_ex_post_pct,
    case when percentil_inflacion >= 0.90 then true else false end as es_pico_inflacion
from con_flags
order by primer_dia_mes
  
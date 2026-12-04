
  
    
        create or replace table `termometro_economico`.`silver_gold`.`mart_comparativa_pbi_regional`
      
      
    using delta
  
      
      
      
      
      
      
      
      
      as
      with base as (
    select
        p.pais_iso3,
        p.pais_nombre,
        p.anio,
        round(p.valor, 2) as crecimiento_pib_pct,
        round(i.valor, 2) as inflacion_anual_pct
    from `termometro_economico`.`silver_silver`.`stg_wb_crecimiento_pib` p
    left join `termometro_economico`.`silver_silver`.`stg_wb_inflacion_ipc_anual` i
        on p.pais_iso3 = i.pais_iso3
        and p.anio = i.anio
),
benchmark_vecinos as (
    select
        anio,
        round(avg(crecimiento_pib_pct), 2) as promedio_vecinos_pib_pct
    from base
    where pais_iso3 <> 'PER'
    group by anio
)
select
    md5(b.pais_iso3) as pais_key,
    b.pais_iso3,
    b.pais_nombre,
    case when b.pais_iso3 = 'PER' then true else false end as es_peru,
    b.anio,
    b.crecimiento_pib_pct,
    b.inflacion_anual_pct,
    v.promedio_vecinos_pib_pct,
    round(b.crecimiento_pib_pct - v.promedio_vecinos_pib_pct, 2) as brecha_vs_vecinos_pp,
    dense_rank() over (partition by b.anio order by b.crecimiento_pib_pct desc) as ranking_anual_pib
from base b
left join benchmark_vecinos v
    on b.anio = v.anio
order by b.anio desc, ranking_anual_pib
  
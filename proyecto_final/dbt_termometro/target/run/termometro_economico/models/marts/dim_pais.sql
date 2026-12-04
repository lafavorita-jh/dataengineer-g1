
  
    
        create or replace table `termometro_economico`.`silver_gold`.`dim_pais`
      
      
    using delta
  
      
      
      
      
      
      
      
      
      as
      with paises as (
    select distinct pais_iso3, pais_nombre
    from `termometro_economico`.`silver_silver`.`stg_wb_crecimiento_pib`
    union
    select distinct pais_iso3, pais_nombre
    from `termometro_economico`.`silver_silver`.`stg_wb_inflacion_ipc_anual`
)
select
    md5(pais_iso3) as pais_key,
    pais_iso3,
    pais_nombre,
    case when pais_iso3 = 'PER' then true else false end as es_peru,
    case when pais_iso3 in ('CHL', 'COL', 'ECU', 'BOL', 'BRA') then true else false end as es_vecino
from paises
order by es_peru desc, pais_nombre
  
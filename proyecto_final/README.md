# Descripción de proyecto
Se trabaja el proyecto llamado 'Termómetro económico'
'El problema: Construye un mini data warehouse con tipo de cambio, inflación y tasa de referencia para ver cómo se mueve la economía del Perú mes a mes, y compárala con la región.'
'
Preguntas que podrías responder
• ¿Cómo se movió el dólar en los meses de mayor inflación?	
• ¿Cuál fue la semana más volátil del tipo de cambio?		Para lograr este objetivo se usará la siguiente serie: https://estadisticas.bcrp.gob.pe/estadisticas/series/diarias/resultados/PD04637PD/html
• ¿Cómo crece el PBI del Perú frente a sus vecinos?
'

# Iniciación
Se trabaja con Data Bricks y noteboos en la carpeta llamada 'etl_termometro_economico'
se trae los datos desde 'estadisticas.bcrp.gob.pe' y 'api.worldbank.org'


# Descripción de un proceso de creacicón de proyecto end-to-end (pipe line ELT) para ingeniería de datos.
 ## Extraer de api
La extracción debe ser a prueba de errores: Tiempo de espera para respuesta, numero de intentos y extracción en bash '1000' en mil.
Traer todos los datos crudos y guardar el archivo y subirlo a una tabla al cual llegaron.
Backoff: El tiempo que tiene la API para que responda y cuantos reintentos y cada cuanto tiempo. Siempre se guarda lo que se extrae, en silver se deduplica.
## Subir a broze, los datos del archivo se suben tal cual llegaron.
	Sobre Bronze siempre se hace APPEND.
	Al consultar la Api se debe guardar el Archivo con la respuesta de la Api y guardar con la fecha de consulta 
## Crear capa Silver
La capa silver es la transformación, para tranformar usaremos 'dbt', para modularizar y seguir buenas prácticas.  	
	Se crearán reglas de calidad. (Las reglas de calidad definen lo imposible ya sea por pompletitud, Coherencia, Física. Ejemplo un valor faltante no representa un valor de 'cero', simplemtne de obviarse)
	Para los que no pasan las reglas de calidad desde bronze a Silver se guardarpan en cuarentena.
	En silver siepre se hace MERGE. 
Debe definirse en una columna si el dato proviene de la API o de un archivo de respaldo. 
## Crear capa Gold.
	En gold Siempre se hace OVERWRITE.
Debemos degar Los datos de respaldo en .csv para tenre un respaldo en caso de caida del servicio online.


## Criterios generales
Nota en capas de de visalización solo se da VISTA. 
Un pipeline sobrevide a la red que falla.


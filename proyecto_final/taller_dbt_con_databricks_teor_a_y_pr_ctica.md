# dbt con Databricks
**Del dato crudo al modelo estrella: teoría y práctica guiada del `proyecto_inicial`**

* **Flujo:** `raw` $\rightarrow$ `staging` $\rightarrow$ `marts`
* **Stack:** Taller de ventas | Databricks Free Edition | dbt Core

---

## Ruta del taller

1. **¿Qué es dbt?** Para qué sirve y dónde corre.
2. **El proyecto dbt:** Inicialización, carpetas y archivos `.yml` (*Ej. 01*).
3. **Fuentes y staging:** Declarar fuentes, limpiar y tipar (*Ej. 02 - 05*).
4. **Modelo estrella y marts:** Grano, dimensiones, hechos y agregados (*Ej. 06 - 09*).
5. **Calidad con tests:** Tests genéricos, singulares y diagnóstico (*Ej. 10 - 12*).
6. **Documentación y reto:** Linaje, docs y mart por categoría (*Ej. 13 - 14*).

---

## 01. ¿Qué es dbt?
*La herramienta que transforma datos dentro del warehouse usando solo SQL.*

### dbt es la T de ELT
**dbt (data build tool)** es un framework open source para transformar datos que ya están en el warehouse.
* Tú escribes `SELECT` en archivos `.sql`; dbt crea las tablas y vistas y las ejecuta en el orden correcto.
* Se usa con Databricks, Snowflake, BigQuery, PostgreSQL y otros mediante adaptadores.

| Etapa | Descripción | Herramientas |
| :--- | :--- | :--- |
| **E**xtract | Sacar datos del origen | Otras herramientas (Scripts, notebooks). |
| **L**oad | Cargarlos crudos al warehouse | En el taller: `sql/01_datos.sql` |
| **T**ransform | Limpiar y modelar con SQL | **dbt** (modelos SQL + tests + docs) |

### Lo que dbt hace y lo que no hace

**Sí hace:**
* Compila SQL + Jinja y lo ejecuta en el warehouse.
* Calcula el orden de ejecución (DAG) con `ref()`.
* Crea vistas y tablas según la materialización.
* Ejecuta tests de calidad de datos.
* Genera documentación y linaje.

**No hace:**
* Extraer datos de APIs, archivos o bases externas.
* Guardar los datos en tu computadora.
* Procesar datos con su propio motor: usa el del warehouse.
* Programar ejecuciones: dbt Core no trae scheduler (se usa Airflow, Databricks Jobs).

### ¿Para qué se usa dbt?
* **SQL modular:** Cada transformación vive en su propio archivo y se reutiliza con `ref()`. Nada de scripts gigantes.
* **Calidad verificable:** Reglas como "la clave es única" o "el estado es válido" se prueban en cada ejecución con tests.
* **Documentación y linaje:** dbt genera un sitio con descripciones, columnas y el grafo que muestra de dónde viene cada dato.
* **Trabajo en equipo:** Todo es texto: se versiona en Git, se revisa en pull requests y se separan entornos `dev` y `prod`.

### Arquitectura: Una parte en tu PC, otra en la nube

1. **Tu computadora:**
   * dbt Core (Python, entorno `uv`)
   * Archivos `.sql` y `.yml` del proyecto
   * Compila Jinja $\rightarrow$ SQL puro
   * Carpeta `target/` con lo compilado
2. **Comunicación:** Envía *SQL compilado (HTTPS)* y recibe *estado y resultados*.
3. **Databricks:**
   * SQL Warehouse ejecuta el SQL
   * Unity Catalog: `workspace`
   * Datos crudos: `taller_dbt_raw`
   * Modelos de dbt: `taller_dbt_analytics`

> **Nota:** Los datos se quedan en Databricks. Solo `dbt show` trae a la terminal una vista previa de pocas filas.

### Vocabulario esencial
* **Modelo:** Un archivo `.sql` con un `SELECT`. dbt lo convierte en vista o tabla con el nombre del archivo.
* **Source:** Tabla cruda que ya existe y se declara en YAML. Se lee con `source()`.
* **`ref()`:** Referencia a otro modelo. Crea la dependencia y resuelve el nombre completo.
* **Materialización:** Cómo se construye el modelo: `view`, `table` y otras.
* **Test:** Consulta que busca filas incorrectas. Si devuelve filas, el test falla.
* **DAG:** Grafo de dependencias entre fuentes y modelos. Define el orden de ejecución.

---

## 02. El proyecto dbt
*Cómo se crea, qué carpetas tiene y qué define cada archivo `.yml`.*

### Cómo se inicializa un proyecto dbt
1. **Instalar dbt Core y el adaptador:** `uv add dbt-core dbt-databricks`
2. **Crear el proyecto:** `dbt init mi_proyecto`
3. **Responder el asistente:** adaptador, host, http_path, auth, catalog, schema, threads.
4. **Probar la conexión:** `cd mi_proyecto` y `dbt debug`

> **En este taller:**
> * El proyecto ya existe: `proyecto_inicial/`
> * La conexión ya está en `config/profiles.yml`
> * **No ejecutes `dbt init` dentro de `proyecto_inicial`**

### Qué genera `dbt init`
Estructura creada:
```text
mi_proyecto/
├── dbt_project.yml
├── models/
│   └── example/
├── tests/
├── seeds/
├── macros/
├── snapshots/
├── analyses/
└── README.md

~/.dbt/profiles.yml  (conexión)
```

| Carpeta | Para qué sirve |
| :--- | :--- |
| `models/` | Modelos `.sql` y sus `.yml` (fuentes, descripciones, tests) |
| `tests/` | Tests singulares: consultas que buscan filas incorrectas |
| `seeds/` | CSV pequeños que dbt carga como tabla (catálogos, mapeos) |
| `macros/` | Funciones Jinja reutilizables |
| `snapshots/` | Historial de cambios de una tabla en el tiempo |
| `analyses/` | SQL que se compila pero no se materializa |

*En el taller solo usaremos `models/` y `tests/`.*

### La carpeta del taller (Material de la práctica)
```text
fundamentos_dbt/
├── config/
│   ├── profiles.yml
│   └── env.sh.example
├── sql/            01_datos · 02_errores · 03_verificar
├── datos/          clientes · productos · ventas (CSV)
├── plantillas/     esqueletos .txt para completar
└── proyecto_inicial/
    ├── dbt_project.yml
    ├── models/
    │   ├── staging/
    │   └── marts/
    └── tests/
```
* **`config/`:** Conexión a Databricks. `env.sh` (tu copia) no se sube a Git.
* **`sql/`:** Scripts para el editor SQL de Databricks: cargar, romper y verificar datos.
* **`plantillas/`:** Copias a `models/`, cambias la extensión y completas los TODO.
* **`proyecto_inicial/`:** Aquí ejecutas todos los comandos dbt.

### Los archivos `.yml` del proyecto
1. **`dbt_project.yml` (Qué es el proyecto / Cómo son los modelos):** Nombre, perfil a usar, rutas de carpetas y materialización por carpeta. Vive en `proyecto_inicial/`.
2. **`profiles.yml` (Cómo conectarse):** Host, HTTP Path, catálogo, esquema y autenticación. Aquí lee variables de entorno. Vive en `config/`.
3. **`sources.yml` (Qué datos crudos existen):** Declara las tablas de origen para poder usar `source()`. Vive en `models/staging/`.
4. **`schema.yml`:** Descripciones, columnas y tests de cada modelo. Vive en `models/`.

### `dbt_project.yml`: la configuración del proyecto
```yaml
# proyecto_inicial/dbt_project.yml
name: taller_ventas
version: '1.0.0'
config-version: 2

profile: taller_ventas

model-paths: [models]
test-paths: [tests]
clean-targets: [target, dbt_packages]

models:
  taller_ventas:
    staging:
      +materialized: view
    marts:
      +materialized: table
      +file_format: delta
```
* **`profile`:** Nombre del perfil que se busca dentro de `profiles.yml`.
* **`model-paths` / `test-paths`:** Carpetas donde dbt busca modelos y tests.
* **`models:` $\rightarrow$ `staging` / `marts`:** Configuración por carpeta. Todo lo que esté en `staging/` será vista; lo de `marts/`, tabla.
* **El prefijo `+`:** Indica una configuración que se hereda a todos los modelos de la carpeta.
* **`file_format: delta`:** Formato de tabla de Databricks (con transacciones e historial).

### `profiles.yml` y variables de entorno
```yaml
# config/profiles.yml (resumido)
taller_ventas:
  target: "{{ env_var('DBT_TARGET', 'dev') }}"
  outputs:
    dev:
      type: databricks
      host: "{{ env_var('DBT_DATABRICKS_HOST') }}"
      http_path: "{{ env_var('DBT_DATABRICKS_HTTP_PATH') }}"
      catalog: workspace
      schema: taller_dbt_analytics
      auth_type: oauth
    pat:
      # igual, pero con token: DBT_ENV_SECRET_...
```

```bash
# config/env.sh (no se sube a Git)
export DBT_DATABRICKS_HOST='dbc-...'
export DBT_DATABRICKS_HTTP_PATH='/sql/...'
export DBT_TARGET='dev'
```
* `target` elige qué conexión de `outputs` se usa.
* `dev` $\rightarrow$ OAuth: se abre el navegador para iniciar sesión.
* `pat` $\rightarrow$ token personal, alternativa si OAuth falla.
* Cárgalo en cada terminal nueva: `source ../config/env.sh`

### EJERCICIO 01 (25 min): Conexión y carga de datos
* **Objetivo:** Dejar listos los datos crudos en Databricks y comprobar que dbt se conecta al SQL Warehouse.
* **Dónde:** Databricks (SQL Editor y SQL Warehouse) y Terminal (`proyecto_inicial/`).
* **Pasos:**
  1. Activar el entorno de Python (`uv sync` o `pip install -r requirements.txt`).
  2. Encender el SQL Warehouse y ejecutar `sql/01_datos.sql` en el editor SQL.
  3. Cargar `config/env.sh`, entrar a `proyecto_inicial` y ejecutar `dbt debug`.
* **Comandos (en terminal dentro de `proyecto_inicial/`):**
  ```bash
  source ../config/env.sh
  dbt debug --profiles-dir ../config
  ```
* **Resultado esperado:** `All checks passed!` y las tablas crudas con 6, 5 y 12 filas.
* **Pista:**
  * Cuenta filas en Databricks: `select count(*) from taller_dbt_raw.clientes`
  * `dbt debug` prueba la conexión, no el contenido.
  * Si falla, revisa host, HTTP Path y que el warehouse esté encendido.

---

## 03. Fuentes y capa staging
*Declarar los datos crudos y limpiarlos sin cambiar su significado.*

### Los datos crudos del laboratorio
En el esquema `workspace.taller_dbt_raw` tenemos: **6** clientes, **5** productos y **12** líneas de venta.

**Muestra de `clientes`:**
| id_cliente | nombre | dni | ciudad |
| :--- | :--- | :--- | :--- |
| 1 | `' ana torres  '` | `00123456` | `'arequipa '` |
| 2 | `'LUIS RAMOS'` | `00023456` | `'LIMA'` |
| 3 | `'maría paz '` | `12345678` | `'cusco'` |

**Muestra de `ventas`:**
| id_linea | id_venta | estado |
| :--- | :--- | :--- |
| 1 | 1001 | `'  PAGADA '` |
| 3 | 1002 | `'Pagada'` |
| 9 | 1007 | `'pendiente '` |

**Problemas que vas a encontrar:**
* Espacios sobrantes al inicio y al final.
* Mayúsculas y minúsculas mezcladas.
* Estados escritos de varias formas.
* DNI con ceros a la izquierda.
* Columnas con nombres de origen (`id_cliente`).

### Arquitectura en capas

| Capa | Propósito | Materialización | Objetos en el proyecto |
| :--- | :--- | :--- | :--- |
| **raw / sources** | Los datos tal como llegan. | dbt solo los lee | `taller_dbt_raw.clientes`, `taller_dbt_raw.productos`, `taller_dbt_raw.ventas` |
| **staging** | Limpiar, renombrar y tipar. Una vista por fuente. | `view` | `stg_clientes`, `stg_productos`, `stg_ventas` |
| **marts** | Modelo estrella y tablas listas para el negocio. | `table` (Delta) | `dim_cliente`, `dim_producto`, `fact_ventas`, `mart_ventas_mes` |

### Sources: declarar lo que ya existe
```yaml
# models/staging/sources.yml (ejemplo)
version: 2

sources:
  - name: erp                      # nombre lógico
    database: "{{ target.catalog }}"
    schema: crudo_erp              # esquema físico
    tables:
      - name: pedidos
        description: Pedidos tal como llegan del ERP
      - name: repartidores
```
**Por qué declarar las fuentes:**
* El nombre físico se escribe una sola vez: si cambia el esquema, se cambia en un lugar.
* Las fuentes aparecen en el linaje como punto de partida.
* Se pueden documentar y probar igual que un modelo.
* dbt no crea ni modifica las fuentes: solo las lee.

Uso en SQL:
```sql
select *
from {{ source('erp', 'pedidos') }}
```
dbt lo compila a:
```sql
select *
from workspace.crudo_erp.pedidos
```

### `source()` y `ref()`: Jinja que conecta modelos
* `{{ source('erp', 'pedidos') }}`: Lee una tabla cruda declarada en YAML $\rightarrow$ `workspace.crudo_erp.pedidos`
* `{{ ref('stg_pedidos') }}`: Lee otro modelo del proyecto $\rightarrow$ `workspace.analytics.stg_pedidos`
* **Además, `ref()` dibuja el DAG:** dbt lee todos los `ref()` y `source()`, arma el grafo y ejecuta primero a los padres (`erp.pedidos` $\xrightarrow{\text{source()}}$ `stg_pedidos` $\xrightarrow{\text{ref()}}$ `fact_pedidos`).

### EJERCICIO 02 (15 min): Registro de las tres fuentes
* **Objetivo:** Declarar en YAML las tablas crudas para poder leerlas con `source()` desde los modelos.
* **Dónde:** `models/staging/sources.yml` (Plantilla: `plantillas/sources.yml.txt`).
* **Pasos:**
  1. Copiar la plantilla a `models/staging/sources.yml`.
  2. Declarar `clientes`, `productos` y `ventas` bajo la fuente `tienda`.
  3. Ejecutar `dbt parse` y listar las fuentes registradas.
* **Comandos (terminal dentro de `proyecto_inicial/`):**
  ```bash
  dbt parse --profiles-dir ../config
  dbt ls --resource-type source --profiles-dir ../config
  ```
* **Resultado esperado:** `dbt ls` muestra las 3 fuentes de `tienda`.
* **Pista:**
  * No modifiques el esquema físico `taller_dbt_raw`.
  * Un nombre de tabla mal escrito puede pasar `parse`, pero fallará al ejecutar el modelo.

### Staging: limpiar sin cambiar el significado

**Sí hace:**
* **Una vista por fuente:** Relación 1 a 1 con cada tabla cruda. Sin uniones.
* **Renombrar:** Nombres claros y consistentes: `id_pedido` $\rightarrow$ `pedido_id`.
* **Tipar:** `cast` a `integer`, `date`, `decimal(12,2)`.
* **Estandarizar texto:** `trim`, `lower`, `initcap` para quitar espacios y unificar mayúsculas.

**Lo que staging NO hace:**
* Filtrar filas (pendientes y canceladas también se quedan).
* Agregar o sumar.
* Unir con otras tablas.
* Calcular métricas de negocio.
* Cambiar datos que deben conservarse tal cual, como un DNI.

### Anatomía de un modelo staging (ejemplo otro dominio)
```sql
-- models/staging/stg_pedidos.sql
select
    cast(id_pedido as integer)     as pedido_id,
    cast(fecha as date)            as fecha,
    initcap(trim(cliente))         as cliente,
    lower(trim(estado))            as estado,
    cast(monto as decimal(12,2))   as monto
from {{ source('erp', 'pedidos') }}
```

**Lo que hace dbt con este archivo:**
1. Reemplaza `source()` por el nombre real.
2. Envuelve el `SELECT` en `create or replace view stg_pedidos as`.
3. Lo ejecuta en el SQL Warehouse.
4. El objeto se llama como el archivo.

| columna origen | valor crudo | valor en staging |
| :--- | :--- | :--- |
| `id_pedido` | `'0045'` | `45` |
| `cliente` | `' CARLA vega  '` | `'Carla Vega'` |
| `estado` | `'ENTREGADO'` | `'entregado'` |
| `monto` | `'120.5'` | `120.50` |

Comandos de ejecución y vista previa:
```bash
dbt run --select stg_pedidos
dbt show --select stg_pedidos
```

### EJERCICIO 03 (30 min): Limpieza de clientes y productos
* **Objetivo:** Crear los dos primeros modelos staging aplicando las reglas de limpieza.
* **Dónde:** `models/staging/stg_clientes.sql` y `models/staging/stg_productos.sql`.
* **Pasos:**
  1. Copiar las plantillas `stg_clientes` y `stg_productos` y renombrarlas a `.sql`.
  2. Convertir los IDs a `integer` y renombrarlos (`cliente_id`, `producto_id`).
  3. Quitar espacios, normalizar nombres y categorías y conservar el DNI como texto.
* **Comandos (terminal dentro de `proyecto_inicial/`):**
  ```bash
  dbt run --select stg_clientes stg_productos --profiles-dir ../config
  dbt show --select stg_clientes --profiles-dir ../config
  ```
* **Resultado esperado:** 6 clientes, 5 productos y el DNI `00123456` sin alteración.
* **Pista:**
  * Nombres de persona: primera letra en mayúscula (`initcap`).
  * Categorías: todo en minúsculas (`lower`).
  * ¿Qué pasa con `00123456` si lo conviertes a número?

### Tipos de datos: por qué importan
* **Dinero $\rightarrow$ `decimal`:** `float` guarda aproximaciones binarias ($0.1 + 0.2 = 0.30000000000000004$). Usa `decimal(12,2)`: 12 dígitos, 2 decimales.
* **Fechas $\rightarrow$ `date`:** Un texto `'2026-02-10'` no permite usar funciones de fecha (`date_trunc('month', fecha)`). Con `date` puedes agrupar por mes y ordenar bien.
* **Códigos $\rightarrow$ `texto`:** Un DNI no es un número: no se suma ni se promedia. `cast('00123456' as int) = 123456` (se pierden los ceros). Déjalo como `string`.

### EJERCICIO 04 (25 min): Tipos de datos de las ventas
* **Objetivo:** Crear `stg_ventas` con los tipos correctos y el estado normalizado, sin perder ninguna línea.
* **Dónde:** `models/staging/stg_ventas.sql` (Plantilla: `plantillas/stg_ventas.sql.txt`).
* **Pasos:**
  1. Incluir los 9 campos de origen con nombres claros (`linea_id`, `venta_id`, ...).
  2. Usar `date`, `integer` y `decimal` con escala explícita.
  3. Normalizar `estado` y conservar todas las filas, incluso pendientes y canceladas.
* **Comandos (terminal dentro de `proyecto_inicial/`):**
  ```bash
  dbt run --select stg_ventas --profiles-dir ../config
  dbt show --select stg_ventas --profiles-dir ../config
  ```
* **Resultado esperado:** 12 líneas conservadas y solo 3 valores distintos de estado.
* **Pista:**
  * Precio: `decimal(12,2)`. Descuento: `decimal(5,2)`.
  * Staging no filtra: el filtro por estado pagado llega más adelante.

### Materializaciones: `view` o `table`
* **`view` (Ideal para staging):**
  * Guarda solo la consulta.
  * Siempre muestra datos actuales.
  * No ocupa almacenamiento.
  * Se recalcula cada vez que alguien la consulta.
* **`table` (Ideal para marts):**
  * Guarda el resultado (Delta).
  * Lectura rápida.
  * Ocupa almacenamiento.
  * Se reconstruye en cada `dbt run`.

**Dónde se configura:**
```yaml
# dbt_project.yml (por carpeta)
staging:
  +materialized: view
```
```sql
-- dentro de un modelo (tiene prioridad / gana)
{{ config(materialized='table') }}
```
*(También existen `incremental` —agrega solo lo nuevo— y `ephemeral` —no crea objeto—. No se usan en esta práctica).*

### EJERCICIO 05 (15 min): Configuración por carpeta
* **Objetivo:** Entender cómo `dbt_project.yml` decide si un modelo se crea como vista o como tabla.
* **Dónde:** `proyecto_inicial/dbt_project.yml` y Databricks (`information_schema.tables`).
* **Pasos:**
  1. Leer la sección `models:` de `dbt_project.yml` y explicarla.
  2. Comprobar que `staging` usa `view` y `marts` usa `table`.
  3. Ejecutar toda la carpeta `staging` y revisar el tipo de objeto en Databricks.
* **Comandos:**
  En terminal dentro de `proyecto_inicial/`:
  ```bash
  dbt run --select staging --profiles-dir ../config
  ```
  En Databricks:
  ```sql
  select table_name, table_type
  from information_schema.tables
  where table_schema = 'taller_dbt_analytics'
    and table_name like 'stg_%';
  ```
* **Resultado esperado:** Los 3 objetos `stg_` aparecen como `VIEW`.
* **Pista:** Puedes cambiar temporalmente la materialización para ver el efecto, pero restaura `view` al terminar.

---

## 04. Modelo estrella y marts
*Organizar los datos limpios en hechos y dimensiones para responder preguntas de negocio.*

### Hechos y dimensiones
* **Tabla de hechos (`fact_ventas`) — Qué pasó y cuánto:**
  * Eventos medibles: cada línea de venta.
  * Medidas numéricas: cantidad, importes.
  * Claves que apuntan a dimensiones.
  * Muchas filas, crece todos los días.
* **Tabla de dimensión (`dim_cliente`, `dim_producto`) — Quién, qué, dónde:**
  * Contexto descriptivo: nombre, ciudad, categoría.
  * Una fila por entidad, clave única.
  * Se usa para filtrar y agrupar.
  * Pocas filas, cambia poco.

### El modelo estrella del proyecto
*Hecho al centro, dimensiones alrededor: por eso "estrella".*

* **`dim_cliente`:** `cliente_id` (clave), `nombre`, `dni`, `ciudad`
* **`dim_producto`:** `producto_id` (clave), `producto`, `categoria`
* **`dim_fecha`:** *(opcional: aquí la fecha vive en el hecho)*
* **`fact_ventas`:**
  * `linea_id` (clave)
  * `venta_id`
  * `fecha`
  * `cliente_id` $\rightarrow$ `dim_cliente`
  * `producto_id` $\rightarrow$ `dim_producto`
  * `cantidad`, `precio_unitario`, `descuento_pct`, `estado`
  * `venta_bruta`, `venta_neta`, `descuento`

### El grano: qué representa una fila
Una venta puede tener varias líneas:

| id_linea | id_venta | producto | cantidad |
| :--- | :--- | :--- | :--- |
| 1 | 1001 | 101 | 2 |
| 2 | 1001 | 103 | 1 |
| 3 | 1002 | 102 | 1 |

* **Grano:** El nivel de detalle de una fila de la tabla.
* La clave del hecho debe ser única en ese grano.
* **Pregunta:** ¿`id_linea` o `id_venta`?

**Cuidado con los JOIN que multiplican:**
Si `1 línea (S/ 100)` hace JOIN con `producto 101 (×2 filas)`, el resultado será `2 filas (S/ 200)`. Si una dimensión tiene la clave repetida, el JOIN duplica las filas del hecho y los importes se suman dos veces. Por eso las dimensiones deben tener una sola fila por clave.

### EJERCICIO 06 (15 min): Grano y prevención de duplicados
* **Objetivo:** Decidir cuál es la clave de `fact_ventas` y justificarla con datos.
* **Dónde:** Databricks (SQL Editor) sobre `taller_dbt_analytics.stg_ventas`.
* **Pasos:**
  1. Observar las líneas 1 y 2: ambas pertenecen a la venta `1001`.
  2. Comparar `count(*)` con `count(distinct venta_id)`.
  3. Elegir la clave de `fact_ventas` y explicar por qué.
* **Consulta (ejecutar en Databricks SQL Editor, no como modelo dbt):**
  ```sql
  select count(*)                 as lineas,
         count(distinct venta_id) as ventas
  from taller_dbt_analytics.stg_ventas;
  ```
* **Resultado esperado:** Los dos conteos son distintos. Explica qué significa cada uno.
* **Pista:**
  * `venta_id` se repite de forma legítima.
  * ¿Qué pasaría si `dim_producto` tuviera dos filas para el mismo producto?

### Dimensiones: una fila por entidad
* Se construyen con `ref()` sobre los modelos staging.
* Seleccionan columnas de forma explícita (no `select *`).
* La clave debe ser única y no nula.
* No uses `DISTINCT` para esconder duplicados: si el origen los trae, decide una regla y documéntala.

**Seleccionar con `+` en el grafo (`source` $\rightarrow$ `stg_` $\rightarrow$ `dim_`):**
```bash
dbt run --select +dim_cliente
# construye stg_clientes y luego dim_cliente

dbt run --select stg_clientes+
# stg_clientes y todo lo que depende de él
```

### EJERCICIO 07 (20 min): Dimensiones de cliente y producto
* **Objetivo:** Crear las dos dimensiones del modelo estrella a partir de staging.
* **Dónde:** `models/marts/dim_cliente.sql` y `models/marts/dim_producto.sql`.
* **Pasos:**
  1. Crear `dim_cliente` a partir de `stg_clientes` usando `ref()`.
  2. Crear `dim_producto` a partir de `stg_productos` usando `ref()`.
  3. Ejecutar ambas incluyendo sus modelos padres con `+`.
* **Comando (terminal dentro de `proyecto_inicial/`):**
  ```bash
  dbt run --select +dim_cliente +dim_producto --profiles-dir ../config
  ```
* **Resultado esperado:** 6 filas en `dim_cliente` y 5 en `dim_producto`, creadas como tablas.
* **Pista:**
  * Selecciona las columnas de forma explícita.
  * No hace falta `DISTINCT` con estos datos.

### La tabla de hechos: medidas calculadas

**Reglas de negocio de la venta:**
* `venta_bruta = cantidad * precio_unitario`
* `descuento = venta_bruta * descuento_pct / 100`
* `venta_neta = venta_bruta - descuento`

**Ejemplo con otros números:**
| campo | valor |
| :--- | :--- |
| `cantidad` | `4` |
| `precio_unitario` | `25.00` |
| `descuento_pct` | `5` |
| `venta_bruta` | `100.00` |
| `descuento` | `5.00` |
| `venta_neta` | `95.00` |

* Redondear importes a 2 decimales.
* Conservar todas las líneas: el hecho no filtra estados.
* No hace falta unir dimensiones si no se necesitan sus atributos.
* *Tip:* Una CTE ayuda a calcular `venta_bruta` una vez y reutilizarla en las demás columnas.

### EJERCICIO 08 (30 min): Construcción de `fact_ventas`
* **Objetivo:** Crear la tabla de hechos al grano de línea con las medidas calculadas.
* **Dónde:** `models/marts/fact_ventas.sql` (Plantilla: `plantillas/fact_ventas.sql.txt`).
* **Pasos:**
  1. Conservar claves, fecha, unidades, precio, descuento y estado.
  2. Calcular `venta_bruta`, `descuento` y `venta_neta`.
  3. Redondear importes a dos decimales y conservar las 12 líneas.
* **Comandos (terminal dentro de `proyecto_inicial/`):**
  ```bash
  dbt run --select fact_ventas --profiles-dir ../config
  dbt show --select fact_ventas --profiles-dir ../config
  ```
* **Resultado esperado:** La línea 3 tiene `venta_bruta` 80 y `venta_neta` 72 soles.
* **Pista:**
  * Divide entre `100.0` para no perder decimales.
  * Lee de `ref('stg_ventas')`.

### ¿Qué es un mart?
Un mart es una tabla final pensada para una pregunta de negocio: ya filtrada, agregada y lista para un dashboard o un analista.

Flujo: `fact_ventas` *(detalle por línea)* $\rightarrow$ `mart_ventas_mes` *(una fila por mes)* $\rightarrow$ `dashboard` *(gráfico de ventas)*.

* **Pregunta:** ¿Cuánto vendimos cada mes?
* **Columnas del mart:** `mes`, `ventas_pagadas`, `unidades`, `venta_neta`. Solo cuentan las ventas con estado `pagado`.

### Agregar sin duplicar
Ejemplo:
| pedido_id | linea | fecha | monto |
| :--- | :--- | :--- | :--- |
| 501 | 1 | 2026-05-03 | 40.00 |
| 501 | 2 | 2026-05-03 | 10.00 |
| 502 | 1 | 2026-05-20 | 30.00 |

* `count(*)` $\rightarrow$ **3** filas
* `count(distinct pedido_id)` $\rightarrow$ **2** pedidos
* `sum(monto)` $\rightarrow$ **80.00** importe

**Pasos para un agregado mensual:**
1. Filtrar antes de agrupar (`where`).
2. Truncar la fecha al mes: `cast(date_trunc('month', fecha) as date)`
3. Agrupar por la columna del mes.
4. Contar ventas con `count(distinct ...)`
5. Ordenar con `order by` solo al inspeccionar.

### EJERCICIO 09 (30 min): Mart de ventas mensuales
* **Objetivo:** Responder "¿cuánto vendimos cada mes?" con una tabla agregada a partir del hecho.
* **Dónde:** `models/marts/mart_ventas_mes.sql` (Plantilla: `plantillas/mart_ventas_mes.sql.txt`).
* **Pasos:**
  1. Crear `mart_ventas_mes` usando `ref('fact_ventas')`.
  2. Filtrar el estado `pagado` y agrupar por el primer día del mes.
  3. Calcular ventas distintas, unidades y suma de `venta_neta`.
* **Comandos (terminal dentro de `proyecto_inicial/`):**
  ```bash
  dbt run --select +mart_ventas_mes --profiles-dir ../config
  dbt show --select mart_ventas_mes --profiles-dir ../config
  ```
* **Resultado esperado:** 3 meses y una suma total de **S/ 647,00**.
* **Pista:**
  * Compara con `resultados_esperados.json`.
  * Si obtienes S/ 767,00, revisa el filtro de estado.

---

## 05. Calidad con tests
*Convertir las reglas del negocio en pruebas que se ejecutan en cada build.*

### `schema.yml`: describir y probar los modelos
```yaml
# models/schema.yml (ejemplo)
version: 2

models:
  - name: fact_pedidos
    description: Una fila por línea de pedido
    columns:
      - name: linea_id
        data_tests: [unique, not_null]
      - name: estado
        data_tests:
          - accepted_values:
              arguments:
                values: ['entregado', 'anulado']
      - name: repartidor_id
        data_tests:
          - relationships:
              arguments:
                to: ref('dim_repartidor')
                field: repartidor_id
```
* **`description`:** texto que aparece en la documentación.
* **`columns`:** lista de columnas del modelo.
* **`data_tests`:** pruebas que dbt genera y ejecuta por ti.
* **`arguments`:** parámetros del test (valores, tabla destino).
* Un solo `schema.yml` puede describir todos los modelos, o puedes tener uno por carpeta.

### Los cuatro tests genéricos
1. **`unique`:** No hay valores repetidos en la columna. *Úsalo en:* Claves de dimensiones y del hecho.
2. **`not_null`:** Ninguna fila tiene la columna vacía. *Úsalo en:* Claves y campos obligatorios.
3. **`accepted_values`:** Solo aparecen los valores de una lista. *Úsalo en:* Estados, categorías, códigos.
4. **`relationships`:** Cada valor existe en otra tabla. *Úsalo en:* Claves foráneas del hecho.

### EJERCICIO 10 (30 min): Tests genéricos del modelo estrella
* **Objetivo:** Proteger claves, estados y relaciones del modelo estrella con tests en `schema.yml`.
* **Dónde:** `models/schema.yml`.
* **Pasos:**
  1. Agregar `unique` y `not_null` a las claves de dimensiones y hecho.
  2. Validar `estado` con `accepted_values`.
  3. Validar `cliente_id` y `producto_id` con `relationships` y `not_null`.
* **Comandos (terminal dentro de `proyecto_inicial/`):**
  ```bash
  dbt run --profiles-dir ../config
  dbt test --profiles-dir ../config
  ```
* **Resultado esperado:** `dbt test` pasa sin errores con los datos base.
* **Pista:**
  * Usa `data_tests` y `arguments`.
  * ¿Puede `venta_id` ser `unique` en el hecho? Piensa en el grano.
  * Documenta solo los modelos que ya creaste.

### Tests singulares: reglas propias en SQL
* Un archivo `.sql` dentro de `tests/`.
* La consulta busca las filas incorrectas.
* **0 filas = el test pasa** | **1 o más = falla**.
* Sirve para reglas que no cubren los tests genéricos.

```sql
-- tests/pedidos_sin_fecha_futura.sql (ejemplo otro dominio)
-- Falla si hay pedidos con fecha posterior a hoy
select
    pedido_id,
    fecha
from {{ ref('fact_pedidos') }}
where fecha > current_date()
```
* *Nota:* No uses `select count(*) ...`: siempre devuelve una fila y el test fallaría siempre.
* Comando: `dbt test --select pedidos_sin_fecha_futura`
* Con los tests genéricos sigues cubriendo los `NULL`.

### EJERCICIO 11 (20 min): Prueba SQL de rangos válidos
* **Objetivo:** Escribir un test singular que detecte cantidades, precios y descuentos imposibles.
* **Dónde:** `tests/validar_rangos_venta.sql`.
* **Pasos:**
  1. Crear el archivo `tests/validar_rangos_venta.sql`.
  2. Seleccionar filas con `cantidad <= 0` o `precio_unitario < 0`.
  3. Agregar descuentos fuera del intervalo de 0 a 100.
* **Comando (terminal dentro de `proyecto_inicial/`):**
  ```bash
  dbt test --select validar_rangos_venta --profiles-dir ../config
  ```
* **Resultado esperado:** La consulta devuelve cero filas con los datos base.
* **Pista:**
  * Busca los registros incorrectos, no los correctos.
  * No uses un `count`, que siempre devuelve una fila.

### Cuando un test falla
1. **Leer el mensaje:** dbt indica qué test falló y cuántas filas lo rompen.
2. **Ver el SQL del test:** El SQL compilado queda en `target/compiled/`. Ejecútalo en Databricks.
3. **Encontrar la causa:** ¿Error en el origen o en la regla de negocio? Rastrea hacia atrás por las capas.
4. **Corregir y repetir:** Corrige el dato o el modelo y vuelve a ejecutar `dbt build`.

> **Advertencia:** Nunca "arregles" un fallo borrando el test o tapando duplicados con `DISTINCT`: el test está avisando de un problema real.

### EJERCICIO 12 (30 min): Diagnóstico de errores de calidad
* **Objetivo:** Romper los datos a propósito, encontrar cada problema con los tests y volver a un estado sano.
* **Dónde:** Databricks (scripts de la carpeta `sql/`) y Terminal (`proyecto_inicial/`).
* **Pasos:**
  1. Ejecutar `sql/02_inyectar_errores.sql` una sola vez en Databricks.
  2. Volver a la terminal, ejecutar `dbt run` y luego `dbt test`.
  3. Explicar cada fallo, restaurar con `sql/01_datos.sql` y ejecutar `dbt build`.
* **Comandos (terminal dentro de `proyecto_inicial/`):**
  ```bash
  # Después de inyectar errores en Databricks:
  dbt run --profiles-dir ../config
  dbt test --profiles-dir ../config

  # Después de restaurar con 01_datos.sql:
  dbt build --profiles-dir ../config
  ```
* **Resultado esperado:** Detectar 6 anomalías y recuperar una ejecución sin fallos.
* **Pista:**
  * Dos anomalías caen en el mismo test singular.
  * Anota en una tabla: test, columna y causa.

---

## 06. Documentación, linaje y reto final
*Publicar lo construido y aplicar todo en un nuevo mart.*

### Documentación y linaje
1. **`dbt docs generate`:** Lee el proyecto y el catálogo de Databricks y escribe `target/manifest.json` y `catalog.json`.
2. **`dbt docs serve --port 8080`:** Abre un sitio local en `http://localhost:8080` con modelos, columnas, tests y el grafo.

*Las descripciones salen de tus archivos `.yml`: documentar es parte del trabajo, no un extra.*

**Grafo de linaje (vista de docs - ejemplo parcial del proyecto):**
* `ventas` $\xrightarrow{\text{source()}}$ `stg_ventas` $\xrightarrow{\text{ref()}}$ `fact_ventas` $\xrightarrow{\text{ref()}}$ `mart_ventas_mes`
* `clientes` $\xrightarrow{\text{source()}}$ `stg_clientes` $\xrightarrow{\text{ref()}}$ `dim_cliente`

### EJERCICIO 13 (25 min): Documentación y linaje
* **Objetivo:** Generar la documentación del proyecto y leer el recorrido de los datos en el grafo.
* **Dónde:** `models/schema.yml`, `models/staging/sources.yml` y Navegador (`http://localhost:8080`).
* **Pasos:**
  1. Agregar `description` a los 7 modelos construidos hasta ahora.
  2. Generar la documentación y servirla en el puerto 8080.
  3. Localizar `fact_ventas` y explicar sus padres y descendientes.
* **Comandos (terminal dentro de `proyecto_inicial/`):**
  ```bash
  dbt docs generate --profiles-dir ../config
  dbt docs serve --profiles-dir ../config --port 8080
  ```
* **Resultado esperado:** El sitio muestra las descripciones y el recorrido desde `taller_dbt_raw.ventas` hasta `mart_ventas_mes`.
* **Pista:**
  * El grafo muestra `ref()` y `source()`, no todas las relaciones por clave.
  * Detén el servidor con `Ctrl+C`.

### EJERCICIO 14 (40 min): Reto final: ventas por categoría
* **Objetivo:** Aplicar todo lo aprendido en un nuevo mart que combina el hecho con una dimensión.
* **Dónde:** `models/marts/mart_ventas_categoria.sql`, `models/schema.yml` y `tests/unicidad_mes_categoria.sql`.
* **Pasos:**
  1. Crear `mart_ventas_categoria` con `ref()` a `fact_ventas` y `dim_producto`.
  2. Agrupar por mes y categoría usando solo ventas pagadas.
  3. Documentar el modelo y probar que la combinación `mes` + `categoría` sea única.
* **Comandos (terminal dentro de `proyecto_inicial/`):**
  ```bash
  dbt build --profiles-dir ../config
  dbt docs generate --profiles-dir ../config
  ```
* **Resultado esperado:** 10 filas y una venta neta total de **S/ 647,00**.
* **Pista:**
  * La llave es compuesta: `unique` sobre `mes` solo no sirve.
  * Antes de confiar en el JOIN, confirma que pasan `unique` de `dim_producto` y `relationships` del hecho.
  * *Extra:* resumen por ciudad.

---

## Resumen y Referencia Rápida

### Comandos que vas a usar
*Todos se ejecutan dentro de `proyecto_inicial/` y con `--profiles-dir ../config`.*

| Comando | Qué hace | ¿Toca Databricks? |
| :--- | :--- | :--- |
| `dbt debug` | Prueba el perfil y la conexión | Sí, solo conecta |
| `dbt parse` | Valida la sintaxis del proyecto | No |
| `dbt ls --resource-type source` | Lista recursos del proyecto | No |
| `dbt run --select modelo` | Crea vistas y tablas | Sí |
| `dbt show --select modelo` | Muestra una vista previa de filas | Sí, consulta |
| `dbt test` | Ejecuta todos los tests | Sí, consulta |
| `dbt build` | `run` + `test` en orden del DAG | Sí |
| `dbt docs generate / serve` | Genera y sirve la documentación | `generate`: sí \| `serve`: no |

### Checklist de la práctica completa
* [ ] **3** fuentes declaradas en `sources.yml`.
* [ ] **3** vistas staging `stg_`.
* [ ] **2** dimensiones y tabla de hechos.
* [ ] **2 + 1** marts: mensual y por categoría (+ extra opcional).
* [ ] `dbt build` termina sin errores ni tests fallidos.
* [ ] Los totales coinciden con `resultados_esperados.json` (**S/ 647,00** en ventas pagadas).
* [ ] `dbt docs` muestra descripciones y el linaje completo.
* [ ] `config/env.sh` no está en Git; los modelos sí.

### Buenas prácticas para llevarte
* Usa `source()` y `ref()` siempre.
* Una responsabilidad por capa.
* Define el grano antes de escribir un hecho.
* Cada regla de negocio, un test.
* Documenta mientras construyes.
* Ningún secreto en Git.
```

Puedes copiar todo este bloque y pegarlo en tu chat con la IA añadiendo una instrucción como: *"Actúa como mi tutor de ingeniería de datos. Usando este temario y guía práctica, enséñame dbt paso a paso, ejercicio por ejercicio, esperando mi confirmación antes de avanzar al siguiente"*.


**UNIVERSIDAD AUTÓNOMA «GABRIEL RENÉ MORENO»**

FACULTAD DE INGENIERÍA EN CIENCIAS DE LA COMPUTACIÓN Y TELECOMUNICACIONES

**INF432 · SISTEMAS PARA EL SOPORTE A LA TOMA DE DECISIONES**

**PROYECTO FINAL · SISTEMA DE SOPORTE A LA DECISIÓN**

**Del dato operacional**

**a la decisión**

*Data warehouse completo en  con capas Bronce, Plata y Oro, pronóstico con Prophet y ARIMA, dos algoritmos de minería e informes en Power BI*

Modalidad: proyecto grupal (hasta 3 integrantes) con defensa oral

Entrega: repositorio de GitHub, segun cronograma

Herramientas: SQL Server, Power BI Desktop, Python, Git y GitHub

**ENUNCIADO PARA EL ALUMNO**

# **1\. Presentación**

A lo largo del semestre recorrimos el camino completo de un sistema de soporte a la decisión: entendimos cómo decide una organización (Unidad I), qué componentes tiene un DSS y cómo se administran sus datos (Unidad II), cómo se diseña y se carga un **data warehouse** (Unidad III) y cómo la **minería de datos** descubre patrones y pronostica el futuro (Unidad IV).

En este proyecto, en grupos de **hasta tres integrantes**, ustedes construirán ese camino de principio a fin. **Cada grupo elige el rubro y la base de datos** con la que quiere trabajar (comercio, salud, educación, agropecuario, transporte, banca, turismo u otro) y con ella construye un **data warehouse completo en SQL Server con sus tres capas —Bronce, Plata y Oro—**, como en el proyecto de la Unidad 5\.

Sobre la capa Oro aplicarán **cuatro algoritmos de minería de datos**: **Prophet** y **ARIMA**, obligatorios, para pronosticar y comparar, y **dos algoritmos vistos en clase**, por ejemplo para clasificar o segmentar clientes o ventas. Finalmente, presentarán todo en **al menos cinco páginas de informe en Power BI** conectadas al data warehouse, pensadas para que un gerente tome decisiones concretas. No se evalúa la cantidad de código, sino que cada pieza técnica responda a una decisión de negocio.

# **2\. ¿Qué se evalúa?**

| Bloque | Temas del curso | Lo que deben demostrar |
| :---- | :---- | :---- |
| **Decisión** | Unidad I: proceso de decisión, fases, decisores | Que cada componente del proyecto responde a una decisión con decisor, frecuencia y KPI |
| **Capas Bronce y Plata** | Unidad III: integración de datos, calidad, transformación, carga, metadatos ; proyecto por capas  | Ingesta cruda en Bronce; limpieza, tipado, estandarización y rechazos en Plata; cifras de control y bitácora |
| **Capa Oro** | Unidad III: ciclo de vida , modelo multidimensional, estrella y copo de nieve , diseño físico  | Matriz de bus, grano, hechos y dimensiones, claves sustitutas, dimensión de fechas, índices |
| **Consultas** | Unidad III: operaciones OLAP , consultas al DW y front-end | Consultas con ROLLUP/CUBE y funciones de ventana; vistas para minería |
| **Minería de datos** | Unidad IV: series temporales (ARIMA), clasificación, agrupamiento y reducción de dimensionalidad; Prophet (investigación del grupo) | Prophet y ARIMA obligatorios y comparados, más dos algoritmos del curso, evaluados y guardados en la capa Oro |
| **Informes** | Power BI: modelo, medidas DAX y visualización  | Al menos 5 páginas de informe conectadas a la capa Oro, cada una al servicio de una decisión |
| **Comunicación** | Todas las unidades | Documento técnico, diapositivas y defensa oral para una audiencia gerencial |

# **3\. La consigna**

Cada grupo debe:

1. Elegir **el rubro y la base de datos** con la que quieren trabajar, y describir la **organización** (real, con autorización, o un escenario construido sobre datos públicos) y su contexto.

2. Identificar **al menos tres decisiones** que esa organización toma de forma recurrente y registrarlas en una **matriz de decisiones**.

3. Reunir **al menos dos fuentes de datos** que permitan apoyar esas decisiones.

4. Construir un **data warehouse completo en SQL Server con las capas Bronce, Plata y Oro**, cada una cargada por su propio procedimiento.

5. Pronosticar una serie de la capa Oro con **Prophet y con ARIMA**, ambos obligatorios, y comparar los dos modelos.

6. Aplicar **dos algoritmos más de los vistos en clase** sobre datos de la capa Oro.

7. Guardar todos los resultados de la minería en la capa Oro y construir **al menos cinco páginas de informe en Power BI** conectadas a esa capa.

8. Formular las **recomendaciones** para cada decisión, publicar todo el proyecto en un **repositorio de GitHub** y defenderlo oralmente.

## **3.1 Arquitectura de referencia: las tres capas**

![][image1]

# **4\. Los datos**

## **4.1 Requisitos de las fuentes**

| Requisito | Detalle |
| :---- | :---- |
| **Al menos dos fuentes** | Dos o más fuentes heterogéneas que se integren en el DW (por ejemplo, una base de datos operacional y un CSV o Excel; o varias tablas de origen con formatos distintos). Al menos una dimensión debe conformarse a partir de más de una fuente o requerir limpieza real. |
| **Libre elección del rubro** | Cada grupo elige el rubro y la base de datos. Debe tener transacciones con fecha (ventas, pagos, atenciones, viajes, matrículas, producción…) para poder construir una serie de tiempo y una tabla de hechos. |
| **Historia suficiente para Prophet y ARIMA** | La serie que se pronostica debe tener al menos 36 períodos después de agregarla (por ejemplo, 36 meses o 104 semanas) para poder separar entrenamiento y prueba y observar la estacionalidad. |
| **Volumen mínimo** | La tabla de hechos principal debe tener al menos 5 000 filas. |
| **Origen citable** | Datos públicos con fuente y licencia citadas en formato APA, o datos de una empresa local con autorización escrita y anonimizados. |
| **No están permitidos** | Data warehouses ya construidos (por ejemplo AdventureWorksDW o WideWorldImportersDW): se puede partir de la base operacional, pero el DW lo diseña y lo carga el grupo. Tampoco los conjuntos usados en las lecciones (dígitos, pingüinos, iris, Spambase, cáncer de mama, clientes de retail del reto, AirPassengers, los CSV de CRM y ERP del proyecto por capas de la Unidad 5 ni la base de ejemplo de la Unidad 5). |
| **Ética** | Sin datos personales identificables: nombres, documentos de identidad, teléfonos o correos se eliminan o se reemplazan por claves antes de cargarlos al data warehouse. |

# **5\. Requisitos técnicos mínimos**

| N.º | Requisito | Qué se espera como mínimo |
| :---- | :---- | :---- |
| **R1** | Matriz de decisiones | Al menos tres decisiones. Para cada una: decisión, decisor, frecuencia, KPI (con su fórmula), pregunta analítica, datos de la capa Oro que usa y técnica que la apoya. Cada uno de los cuatro algoritmos y cada página de informe debe apuntar a una fila de esta matriz. |
| **R2** | Base y capa Bronce | Una base de datos del grupo en SQL Server con un esquema por capa (Bronce, Plata y Oro) y otro para el control de las cargas. Cada fuente se carga sin cambios en la capa Bronce mediante un procedimiento almacenado. |
| **R3** | Capa Plata | Un procedimiento almacenado que lleva los datos de Bronce a Plata: tipos correctos, valores estandarizados, duplicados eliminados con una regla documentada y filas inválidas registradas. Cifras de control de la carga. |
| **R4** | Capa Oro | Matriz de bus, grano declarado de cada hecho, al menos 1 tabla de hechos y 4 dimensiones, incluida una dimensión de fechas generada, claves sustitutas, miembro desconocido, claves foráneas, índices y diccionario de datos. Un procedimiento almacenado de carga que se puede ejecutar más de una vez sin duplicar datos, con SCD tipo 1 (tipo 2 en al menos una dimensión se valora) y cifras de control. Bitácora ETL. |
| **R5** | Consultas analíticas | Al menos 5 consultas sobre la capa Oro que respondan preguntas de la matriz, con operaciones OLAP (subtotales) y funciones de ventana. Vistas en la capa Oro para la minería. |
| **R6** | Minería de datos | Prophet y ARIMA aplicados a la misma serie y comparados, y dos algoritmos más de los vistos en clase, en Python y con datos leídos solo de la capa Oro. Los resultados (pronósticos, segmentos, clases o probabilidades) se guardan de vuelta en la capa Oro. |
| **R7** | Informes en Power BI | Conectados solo a la capa Oro (no a Bronce, a Plata ni a los archivos fuente). Modelo igual al esquema estrella, medidas DAX propias y al menos 5 páginas de informe. Cada página indica qué decisión apoya. |
| **R8** | Decisiones y despliegue | Para cada decisión: respuesta, recomendación accionable, impacto esperado y plan de puesta en marcha y monitoreo (cada cuánto se cargan las tres capas, cuándo se reentrena cada modelo y qué indicador lo vigila). |
| **R9** | Reproducibilidad | Las tres capas se reconstruyen en una base vacía ejecutando los scripts en orden, y los notebooks se ejecutan de principio a fin sin errores, con semillas fijas y rutas relativas. |

## **5.1 Los cuatro algoritmos**

**Prophet y ARIMA son obligatorios** y se aplican a la misma serie. Además, elijan **dos algoritmos de los vistos en clase** según las decisiones de su matriz; se recomienda que al menos uno trabaje sobre clientes o ventas (clasificar o segmentar). Cada algoritmo cuenta una vez, aunque se aplique a varias preguntas.

| Obligatorios | Qué es | Decisiones que suele apoyar |
| :---- | :---- | :---- |
| **Prophet (Meta)** | Obligatorio. No se desarrolló en clase: cada grupo debe investigarlo | Pronosticar ventas, demanda, ingresos o carga de trabajo para planificar compras, inventario, personal o caja |
| **ARIMA (4.4)** | Obligatorio. Sobre la misma serie que Prophet, para comparar ambos modelos | La misma decisión de pronóstico: se elige el modelo que menos se equivoca en el período de prueba |

| Familia (elijan dos) | Algoritmos del curso | Decisiones que suele apoyar |
| :---- | :---- | :---- |
| **Clasificación** | kNN (3.3), Naive Bayes (3.4), árbol de decisión (3.5) | Clasificar clientes (abandono, morosidad, respuesta a una campaña, categoría de valor) o ventas (alto o bajo margen, riesgo de devolución) |
| **Agrupamiento** | Jerárquico (2.3), k-means (2.4), DBSCAN (2.5) | Segmentar clientes, productos o sucursales; detectar ventas atípicas o posibles fraudes |
| **Reducción de dimensionalidad** | PCA , LDA , t-SNE  | Resumir muchas variables de clientes o productos en pocos factores; visualizar grupos |
| **Series temporales con redes** | Perceptrón multicapa para series  | Pronóstico alternativo sobre otra serie, o tercer modelo frente a Prophet y ARIMA |

* **La descomposición de la serie  es obligatoria** como parte del análisis de pronóstico, pero no cuenta como algoritmo.

* Los dos algoritmos de libre elección deben ser distintos entre sí y distintos de Prophet y ARIMA. Si eligen el perceptrón multicapa (4.5), apliquen a otra serie o compárenlo como tercer modelo.

* t-SNE sirve para explorar y visualizar; si lo eligen, expliquen qué decisión apoya esa visualización.

## **5.2 Prophet**

 Cada grupo debe **investigar** por su cuenta qué es, cómo funciona y cómo se aplica, y explicarlo con sus palabras en el informe, citando las fuentes consultadas. Es obligatorio implementarlo, caso contrario hay una penalización del 30% sobre la nota obtenida

# **6\. Entregables**

## **6.1 Repositorio de GitHub (obligatorio)**

Todo el proyecto se entrega en **un repositorio de GitHub por grupo**, llamado INF432\_PF\_G\#\# (\#\# \= número de grupo). En el aula virtual solo se sube el enlace al repositorio.

* Si el repositorio es privado, agreguen al docente como colaborador (usuario de GitHub del docente: \_\_\_\_\_\_\_\_\_\_\_\_\_\_).

* Todos los integrantes trabajan en el mismo repositorio con su propia cuenta: el **historial de commits** muestra el aporte de cada uno y se revisa en la evaluación.

* La versión que se califica es la marcada con la etiqueta (tag) **\`entrega-final\`**, creada antes de la fecha límite. Los commits posteriores no se consideran.

* No suban contraseñas, cadenas de conexión con credenciales ni datos personales. Los archivos de más de 100 MB no se pueden subir a GitHub: compártanlos con un enlace en el README.

## **6.2 Estructura del proyecto**

El repositorio debe tener esta estructura de carpetas. Los nombres de los scripts y notebooks dentro de cada carpeta los define el grupo, numerados en el orden en que se ejecutan:

| INF432\_PF\_G\#\#/ ├── README.md                    integrantes, rubro, fuentes y cómo reconstruir todo ├── .gitignore ├── data/ │   ├── raw/                     fuentes originales (o enlace en el README si pesan más de 50 MB) │   └── processed/               solo si corresponde ├── sql/ │   ├── 00\_base\_y\_esquemas/      base de datos, esquemas y tablas de control │   ├── 01\_bronze/               tablas y procedimiento de carga de la capa Bronce │   ├── 02\_silver/               tablas y procedimiento de carga de la capa Plata │   ├── 03\_gold/                 modelo estrella, procedimiento de carga y vistas │   ├── 04\_consultas/            consultas analíticas │   └── ejecutar\_todo.sql        carga completa: Bronce → Plata → Oro ├── mineria/ │   ├── requirements.txt │   ├── 01\_prophet.ipynb │   ├── 02\_arima\_y\_comparacion.ipynb │   ├── 03\_\<algoritmo\>.ipynb │   └── 04\_\<algoritmo\>.ipynb ├── powerbi/ │   ├── INF432\_PF\_G\#\#\_Informes.pbix │   └── INF432\_PF\_G\#\#\_Informes.pdf      todas las páginas exportadas └── docs/     ├── INF432\_PF\_G\#\#\_Informe.docx  y  .pdf     ├── INF432\_PF\_G\#\#\_Bitacora\_ETL.pdf     └── INF432\_PF\_G\#\#\_Diapositivas.pptx  y  .pdf |
| :---- |

## **6.3 Informe técnico**

De 20 a 30 páginas sin anexos, con la plantilla del informe técnico. Secciones: resumen ejecutivo; organización y problema de decisión; requerimientos (matriz de decisiones y de bus); fuentes de datos; data warehouse por capas (Bronce, Plata y Oro); proceso ETL; consultas analíticas; minería de datos (Prophet, ARIMA y comparación, y un apartado por cada algoritmo); informes de Power BI; decisiones y despliegue; conclusiones; anexos (roles, declaración de uso de IA, referencias APA).

## **6.4 Bitácora ETL**

Documento propio del grupo (no hay plantilla) que registra paso a paso cómo se cargaron las tres capas. Debe coincidir con los scripts y con la tabla de control de las cargas. Contenido mínimo:

1. Inventario y perfilado de cada fuente: formato, filas, problemas de calidad encontrados y su tratamiento.

2. Mapeo de columnas: fuente → Bronce → Plata (con la regla de transformación) → Oro.

3. Procedimientos en el orden en que se ejecutan, qué hace cada uno y por qué se puede ejecutar más de una vez.

4. Dimensiones de la capa Oro: clave de negocio, clave sustituta, tipo de SCD y miembro desconocido.

5. Cifras de control de dos cargas completas seguidas, por capa.

6. Filas rechazadas por regla y qué se decidió hacer con ellas; problemas encontrados y decisiones tomadas.

## **6.5 Diapositivas**

Con la plantilla de diapositivas: 14 a 18 láminas, ningún texto de contenido menor a 14 puntos.

# **7\. Defensa oral**

* 20 minutos de exposición con las diapositivas; todos los integrantes presentan una parte.

* 10 minutos de preguntas del docente, dirigidas a cualquier integrante sobre cualquier parte del proyecto.

* El docente clona el repositorio en la etiqueta entrega-final y puede pedir que se ejecute en vivo la carga completa de las tres capas, una consulta, un notebook o que se actualicen los informes.

* El criterio «Defensa oral» se califica de forma individual; el resto es nota del grupo. Quien no se presenta sin justificación obtiene 0 en ese criterio.

# **8\. Rúbrica de evaluación (100 puntos)**

Criterios 1 a 8: **95 puntos**, nota del grupo. Criterio 9, defensa oral: **5 puntos**, nota individual. El puntaje puede ubicarse entre niveles cuando el trabajo está entre dos descriptores. ***NOTA: SIN DEFENSA PERSONAL NO HAY NOTA. EL GRUPO DEBE ESTAR COMPLETO Y EN CASO DE LA AUSENCIA DE UN INTEGRANTE, LA DEFENSA Y PROYECTO FINAL QUEDA EN 1 (UNO)***

| Criterio | Pts | Excelente (HASTA 100 %) | Suficiente (HASTA 60 %) | Insuficiente (0–30 %) |
| :---- | ----- | :---- | :---- | :---- |
| **1\. Problema de decisión y requerimientos** | 10 | Rubro y organización claros; matriz de decisiones con al menos 3 decisiones (decisor, frecuencia, KPI y pregunta analítica); matriz de bus coherente con las decisiones. | Decisiones generales o KPIs sin fórmula; matriz de bus incompleta. | No hay decisiones de negocio, o se plantean técnicas en lugar de decisiones. |
| **2\. Capas Bronce y Plata** | 12 | Bronce guarda cada fuente sin cambios; Plata limpia, tipa, estandariza y elimina duplicados; cada capa se carga con su propio procedimiento; reglas de calidad documentadas, rechazos registrados y cifras de control que cuadran entre capas. | Las capas existen, pero la limpieza se hace en Bronce o a mano, o faltan rechazos o cifras de control. | No hay capas separadas: los datos van directo de los archivos al modelo. |
| **3\. Capa Oro: modelo dimensional** | 14 | Grano declarado; estrella (o copo justificado) con al menos 1 hecho y 4 dimensiones, dimensión de fechas generada, claves sustitutas, miembro desconocido, claves foráneas e índices; carga re-ejecutable con cifras de control; diccionario completo. | Modelo correcto pero con grano ambiguo, dimensiones con atributos mezclados, sin claves sustitutas o con carga no re-ejecutable. | Se conserva la tabla plana o el modelo no permite responder la matriz de decisiones. |
| **4\. Consultas analíticas (SQL)** | 5 | Al menos 5 consultas sobre la capa Oro que responden la matriz con operaciones OLAP (subtotales) y funciones de ventana. | Consultas correctas pero solo con agrupaciones simples, o sin relación con las decisiones. | Menos de 3 consultas o resultados incorrectos. |
| **5a. Pronóstico con Prophet** | 12 | El grupo explica con sus palabras cómo funciona Prophet, citando las fuentes que investigó; lo aplica a una serie de la capa Oro con evaluación temporal correcta; interpreta sus componentes; el pronóstico, con su intervalo, se guarda en la capa Oro y se traduce a una decisión. | Prophet aplicado, pero sin explicar su funcionamiento, sin evaluación correcta o sin pronóstico guardado en Oro. | Sin investigación propia: no pueden explicar el modelo; o evaluado con los datos de entrenamiento. |
| **5b. Pronóstico con ARIMA y comparación** | 8 | ARIMA sobre la misma serie y el mismo período de prueba que Prophet; modelo justificado y diagnosticado; comparación de errores de Prophet, ARIMA y una referencia; elección del modelo justificada. | ARIMA ajustado, pero sin diagnóstico o sin comparación con Prophet y una referencia. | Sin ARIMA, o evaluado con otra serie o con los datos de entrenamiento. |
| **5c. Otros dos algoritmos** | 10 | Dos algoritmos del curso aplicados a preguntas de la matriz, con datos de la capa Oro, preparación y evaluación correctas y métricas adecuadas; resultados guardados en Oro. | Algoritmos correctos pero sin optimizar, sin métricas adecuadas o sin conexión con una decisión. | Menos de dos algoritmos, o resultados sin evaluar. |
| **6\. Informes en Power BI** | 12 | Conectados solo a la capa Oro; modelo igual al esquema estrella; al menos 5 páginas de informe, cada una con la decisión que apoya; medidas DAX propias; pronósticos y resultados de los otros algoritmos a la vista. | Menos de 5 páginas, o páginas que no responden a decisiones, o conectados a Bronce o Plata. | Sin informes, o informes conectados a archivos o que no corresponden al DW entregado. |
| **7\. Decisiones y despliegue** | 5 | Cada decisión de la matriz termina con una recomendación accionable, su impacto esperado, el plan de puesta en marcha y el monitoreo (actualización de las capas y reentrenamiento). | Recomendaciones correctas pero genéricas o sin plan de monitoreo. | Se describen salidas técnicas sin traducirlas a decisiones. |
| **8\. Repositorio GitHub, documento y reproducibilidad** | 7 | Repositorio con la estructura pedida, README completo, historial de commits con aportes de todos los integrantes y etiqueta de entrega; informe con la plantilla, figuras comentadas y referencias APA; las tres capas se reconstruyen en una base vacía y los notebooks se ejecutan de principio a fin. | Repositorio incompleto o con commits de un solo integrante; informe incompleto; se ejecuta con ajustes menores. | Repositorio que no corresponde a lo presentado, o la solución no se puede ejecutar. |
| **9\. Defensa oral (individual)** | 5 | Exposición clara y en tiempo; responde con seguridad sobre cualquier parte, incluido el código SQL y Python y el funcionamiento de Prophet; ejecuta en vivo lo que se le pide. | Exposición correcta; respuestas parciales. | No puede explicar el trabajo que entregó. |

## **8.1 Descuentos y reglas**

| Situación | Consecuencia |
| :---- | :---- |
| **Sin repositorio de GitHub, o sin acceso para el docente en la fecha de entrega** | El criterio 8 vale 0 y −10 puntos |
| **Etiqueta entrega-final creada fuera de plazo** | −10 puntos por día de retraso (máximo dos días; después no se califica) |
| **Integrante sin commits en el repositorio** | Su criterio 9 (defensa) no puede superar el nivel «Suficiente» |
| **Uso de un DW ya construido o de un conjunto de datos de las lecciones** | Los criterios 2 y 3 no se califican |
| **Sin Prophet** | 30 PUNTOS DE DESCUENTO |
| **Sin ARIMA** | 10 PUNTOS DE DESCUENTO |
| **Menos de dos algoritmos además de Prophet y ARIMA** | El criterio 5c no puede superar el nivel «Suficiente» (con uno) o vale 0 (con ninguno) |
| **Sin las tres capas separadas (Bronce, Plata y Oro)** | Los criterios 2 y 3 no pueden superar el nivel «Suficiente» |
| **Menos de cinco páginas de informe, o informes conectados a Bronce, a Plata o a archivos** | El criterio 6 no puede superar el nivel «Suficiente» |
| **Requisito técnico mínimo no cumplido (R1 a R9)** | El criterio correspondiente no puede superar el nivel «Suficiente» |
| **Las capas no se reconstruyen con los scripts del repositorio o los notebooks no se ejecutan** | Criterio 8 \= 0 y −5 puntos si los resultados del informe no se pueden verificar |
| **Copia entre grupos o de trabajos publicados** | Se aplica la normativa de la asignatura: la evaluación queda invalidada |

# **9\. Integridad académica y uso de inteligencia artificial**

Pueden consultar las lecciones, la documentación de SQL Server, Power BI y las librerías de Python, notebooks públicos y asistentes de inteligencia artificial, con tres condiciones:

1. **Declararlo** en el anexo «Declaración de uso de IA y fuentes» del informe: qué herramientas usaron, para qué y qué partes adaptaron.

2. **Citar** los notebooks, scripts o artículos de los que tomen ideas o fragmentos de código.

3. **Entender todo lo que entregan**: en la defensa, cualquier integrante debe poder explicar cualquier línea de SQL o Python, cualquier gráfico y cualquier conclusión.

# **Anexo A. Ficha del proyecto**

Completen esta ficha y súbanla al aula virtual para que el docente apruebe el tema antes de empezar.

| Número de grupo |  |
| :---- | :---- |
| **Integrantes (hasta 3; nombre completo y registro)** | 1\. 2\. 3\. |
| **Rubro y organización o escenario** |  |
| **Base de datos elegida (nombre, enlace o autorización)** |  |
| **Enlace al repositorio de GitHub** |  |
| **Decisión 1 (decisor, frecuencia, KPI)** |  |
| **Decisión 2 (decisor, frecuencia, KPI)** |  |
| **Decisión 3 (decisor, frecuencia, KPI)** |  |
| **Fuentes de datos (enlace, formato, filas, período)** |  |
| **Serie para Prophet y ARIMA (variable, nivel de agregación, n.º de períodos)** |  |
| **Otros dos algoritmos y la decisión que apoya cada uno** |  |
| **Aprobación del docente** | ☐ Aprobado   ☐ Aprobado con ajustes   ☐ Rehacer Observaciones: |

# **Anexo B. Lista de verificación antes de entregar**

☐ La matriz de decisiones tiene al menos tres decisiones, cada una con decisor, frecuencia y KPI.

☐ Hay al menos dos fuentes integradas, citadas en formato APA, sin datos personales identificables.

☐ Existen las tres capas en esquemas separados y cada una se carga con su propio procedimiento almacenado.

☐ Bronce guarda las fuentes sin cambios; la limpieza está en Plata y las filas inválidas quedan registradas.

☐ La capa Oro tiene al menos 5 a 10 hechos y 12 a 15 dimensiones (con la dimensión de fechas), claves sustitutas y grano documentado.

☐ La carga completa se ejecuta dos veces seguidas sin duplicar datos y registra sus cifras de control.

☐ Las cifras de control cuadran de Bronce a Plata y de Plata a Oro.

☐ Hay al menos 5 consultas analíticas con subtotales y funciones de ventana.

☐ Prophet y ARIMA se aplicaron a la misma serie y se compararon; el informe explica Prophet con fuentes citadas.

☐ Se aplicaron otros dos algoritmos del curso, con sus métricas.

☐ Los resultados de la minería están guardados en la capa Oro y se ven en Power BI.

☐ Los informes de Power BI tienen al menos 5 páginas, están conectados solo a la capa Oro y cada página indica la decisión que apoya.

☐ Cada decisión termina con una recomendación, su impacto esperado y su plan de monitoreo.

☐ Las capas se reconstruyen en una base vacía y los notebooks se ejecutan de principio a fin.

☐ El repositorio tiene la estructura pedida, README, commits de todos los integrantes y la etiqueta entrega-final.

[image1]: <data:image/png;base64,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>
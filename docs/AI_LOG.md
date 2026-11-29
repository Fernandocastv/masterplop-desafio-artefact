# Registro de uso de IA

Los siguientes prompts son versiones estructuradas de las consultas y revisiones realizadas con Codex durante el desafío.

## 1. Revisar la limpieza y el cashback

**Contexto.** Estoy analizando transacciones de Masterplop en DuckDB. La campaña ofrece 7 % de cashback con un máximo de USD 50 por tarjeta de crédito chilena para compras de mayo de 2024 en comercios fuera de Chile.

**Tarea.** Revisa el SQL de limpieza y campaña. Comprueba cómo trato las variantes de tipo de tarjeta, los formatos de fecha y el filtro por país del comercio. Verifica que el tope se aplique después de sumar las compras elegibles por tarjeta.

**Resultado esperado.** Indica qué filtros o agrupaciones pueden cambiar el total y qué consultas puedo usar para comprobarlo en DBeaver.

**Qué comprobé.** En DBeaver aparecían `Credit` y `Crédito` como tipos distintos. Unifiqué las etiquetas, volví a ejecutar el cálculo y comprobé el resultado final de la campaña.

## 2. Auditar el informe de Power BI

**Contexto.** El informe usa seis tablas agregadas de DuckDB. La matriz regional muestra el ticket promedio por transacción de crédito, desglosado por país y producto.

**Tarea.** Revisa las capturas y la estructura del informe. Comprueba si los totales de la matriz se pueden interpretar correctamente y si el modelo necesita cargar el detalle de transacciones para responder las preguntas del desafío.

**Resultado esperado.** Señala los problemas observados, explica su efecto en la lectura del informe y propone un ajuste concreto para cada uno. Si no hay mediciones de rendimiento, limita la revisión a la estructura del modelo.

**Qué comprobé.** La matriz sumaba promedios en sus totales, así que desactivé esos totales. La revisión del modelo confirmó que contiene los seis resultados agregados y que el detalle de 2,4 millones de transacciones queda en DuckDB.

## 3. Verificar el SQL de entrega

**Contexto.** El evaluador recibirá el SQL y el informe. Para reproducir el análisis puede usar los dos archivos originales del desafío.

**Tarea.** Ejecuta el script completo en DuckDB con `db_transac.csv` y `mcg_list.xlsx`. Comprueba que se generen los seis CSV y compara el resumen de cashback con el dashboard.

**Resultado esperado.** Reporta los archivos generados, las tarjetas impactadas y el costo total. Indica si algún paso requiere una extensión de DuckDB.

**Qué comprobé.** La ejecución generó los seis CSV y devolvió 4.029 tarjetas impactadas y USD 178.471,60 de cashback. El script usa la extensión `excel` para leer el maestro de categorías.

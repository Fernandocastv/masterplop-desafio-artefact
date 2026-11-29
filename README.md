# Masterplop | Informe ejecutivo de transacciones

Analicé 2.400.000 transacciones de enero a junio de 2024 en DuckDB y preparé el informe en Power BI. La campaña de mayo costó **USD 178.471,60** e impactó a **4.029 tarjetas**. Las compras elegibles sumaron USD 7.319.379,70 y 2.676 tarjetas llegaron al tope de USD 50.

## Cómo abrir el informe

Clona el repositorio y abre [Masterplop_Ejecutivo.pbip](Masterplop_Ejecutivo.pbip) en Power BI Desktop. Las seis tablas agregadas están incorporadas en el modelo. Si los gráficos aparecen vacíos la primera vez, pulsa **Actualizar**. Para ver el informe basta con Power BI Desktop.

## Cómo calculé los indicadores

| Indicador | Cálculo |
| --- | --- |
| Tarjetas activas | Tarjetas únicas con transacciones por trimestre y tipo. Una tarjeta puede aparecer en ambos trimestres. |
| Ticket trimestral | Gasto de crédito del trimestre dividido entre las tarjetas únicas de crédito activas en ese trimestre. |
| Ticket regional | Monto promedio por transacción de crédito, desglosado por producto y país de emisión en Sudamérica. |
| Top 10 MCG | Dividí el gasto de cada categoría entre el total de las categorías con coincidencia en el maestro. Después ordené por gasto y tomé las diez primeras. |
| Adopción contactless | Gasto contactless dividido entre gasto total del país de emisión. |

Para el cashback filtré las compras de mayo hechas con tarjetas de crédito emitidas en Chile. Usé el país del comercio para identificar las compras fuera de Chile.

Sumé las compras elegibles de cada tarjeta, calculé el 7 % y apliqué el tope de USD 50 al acumulado mensual de esa tarjeta. Redondeé cada premio a centavos y luego sumé los premios para obtener el costo de la campaña. El total de tarjetas corresponde al número de registros del cálculo agrupado por tarjeta.

## Reproducir los cálculos

Usa `db_transac.csv` y `mcg_list.xlsx`, los archivos originales del desafío. Ejecuta [masterplop_analisis.sql](sql/masterplop_analisis.sql) en DuckDB desde la carpeta donde están esos archivos. Si DBeaver usa otro directorio, pon las rutas completas de ambos archivos en el script.

En la revisión inicial aparecían `Credit`, `Credito` y `Crédito` como tipos distintos. Unifiqué esas etiquetas y las de débito antes de calcular los indicadores. También corregí variantes de países como `Brazil` y `Brasil`, y convertí las fechas que venían con barras o guiones.

Puedes consultar el [registro de uso de IA](docs/AI_LOG.md).

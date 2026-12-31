# Ajuste según el despliegue observado · 31/12/2026

Región us-east-1 configurada en App. Tipos de instancia observados en los hosts y dos discos raíz de 20 GiB. Estimación bajo demanda para Linux, sin créditos. No es una factura.

|Partida|Cantidad|Tarifa USD|USD/mes|
|---|---:|---:|---:|
|EC2 App t3a.medium|730 h|0,0376/h|27,45|
|EC2 MongoDB t3.small|730 h|0,0208/h|15,18|
|EBS si ambos discos son gp3|40 GB-mes|0,08|3,20|
|IPv4 pública supuesta en App|730 h|0,005/h|3,65|
|**Subtotal condicionado**|||**49,48**|

Fuente [catálogo regional EC2 y EBS](https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonEC2/current/us-east-1/index.csv) y tarifas de IPv4 del anexo. Falta confirmar tipo de discos, cantidad de direcciones facturadas, tráfico, snapshots y CloudWatch en consola. La ejecución usa imágenes transferidas directamente. No se imputó almacenamiento ECR sin evidencia de uso. El escenario de dos máquinas siguiente corresponde a la estimación previa, con otra clase de App y otro almacenamiento.

# Comparación de alternativas · us-east-1 · 31/12/2026

Escenarios propuestos en USD antes de créditos e impuestos, 730 h. Sin facturación observada. Base común de 35,718 USD antes de redondear. Incluye EC2 t3.medium de aplicación (30,368), EBS gp3 de 20 GB (1,60), una IPv4 (3,65) y ECR de 1 GB estimado (0,10). Desglose y fuentes comunes al final.

|Motor|Cómputo adicional|Almacenamiento adicional|Operaciones|Total mensual USD|
|---|---:|---:|---:|---:|
|MongoDB 7 en EC2 t3.micro privada, 1 GiB|730 × 0,0104|10 GB raíz + 20 GB datos a 0,08|gp3 base|**45,71**|
|MongoDB 7 en EC2 t3.small privada, 2 GiB|730 × 0,0208|30 GB a 0,08|gp3 base|**53,30**|
|DocumentDB Standard, un db.t4g.medium|730 × 0,07566|20 GB a 0,10|1 millón de E/S × 0,20 por millón|**93,15**|
|RDS PostgreSQL Single-AZ db.t4g.micro|730 × 0,016|20 GB a 0,115|gp3 base|**49,70**|

Precios de cómputo y disco contrastados con [AWS EC2](https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonEC2/current/us-east-1/index.csv), [AWS DocumentDB](https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonDocDB/current/us-east-1/index.csv) y [AWS RDS](https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonRDS/current/us-east-1/index.csv). La cantidad de E/S de DocumentDB es un supuesto, no una medición. Totales calculados antes de redondear.

En los cuatro escenarios se suponen tráfico facturable adicional cero, misma AZ para cómputo y escritor, métricas EC2 básicas, sin agente ni logs de pago, sin NAT, sin IPv4 pública para datos y sin snapshots facturables adicionales. No incluye CPU en ráfaga excedente, AMI adicional, discos de respaldo, dominios ni horas de administración. Cada GB adicional de ECR estándar suma 0,10 USD/mes. Recalcular con consumo real y servicios auxiliares autorizados.

La t3.micro minimiza el presupuesto y evita cambios de código. Validar presión de memoria y OOM con MongoDB, Docker y SO antes de elegirla. Para más margen se plantea t3.small, 3,60 USD por encima de RDS. Ambas exigen parches, respaldos y recuperación a cargo del equipo. DocumentDB ofrece operación administrada con mayor costo y pruebas de equivalencia pendientes. RDS satisface el motor académico pero exige la migración no autorizada. MongoDB y DocumentDB requieren aceptación docente.

## Desglose de referencia para PostgreSQL

# Presupuesto mensual orientativo

Escenario propuesto para Virginia del Norte, USD, 730 h, Linux bajo demanda y PostgreSQL Single-AZ. Consulta el 31/12/2026 según el entorno. Se verificaron las seis tarifas con costo positivo en los CSV regionales de [EC2 y EBS](https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonEC2/current/us-east-1/index.csv), [RDS](https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonRDS/current/us-east-1/index.csv), [IPv4](https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonVPC/current/us-east-1/index.csv) y [ECR](https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonECR/current/us-east-1/index.csv). Las cantidades y tarifas de partidas con consumo cero son supuestos para validar en Calculator. No hay cargos observados.

|Servicio|Región|Configuración|Cantidad|Precio unitario|Costo mensual USD|
|---|---|---|---:|---:|---:|
|EC2|us-east-1|t3.medium Linux|730 h|0,0416/h|30,37|
|EBS|us-east-1|gp3 base|20 GB-mes|0,08|1,60|
|RDS|us-east-1|db.t4g.micro PostgreSQL|730 h|0,016/h|11,68|
|Disco RDS|us-east-1|gp3|20 GB-mes|0,115|2,30|
|Backups|us-east-1|exceso facturable|0 GB-mes|0,095|0,00|
|ECR privado|us-east-1|capas comprimidas estimadas|1 GB-mes|0,10|0,10|
|IPv4 pública|us-east-1|1 dirección|730 h|0,005/h|3,65|
|Transferencia|us-east-1|salida facturable adicional|0 GB|0,09|0,00|
|CloudWatch|us-east-1|métricas básicas, sin logs remotos ni alarmas|1 conjunto incluido|0|0,00|
|VPC, SG, IGW|us-east-1|sin NAT administrado|1|0|0,00|
|**Total**|||||**49,70**|

Sin créditos académicos, impuestos ni promociones. Se presupone EC2 y RDS en la misma AZ, certificado y dominio disponibles, tráfico bajo, sin CPU excedente ni soporte extendido. Medir almacenamiento real en ECR y tráfico facturable agregado de la cuenta. Cada GB adicional facturable de salida suma aproximadamente 0,09 USD en el primer tramo supuesto. No descontar créditos sin consultar Billing.

En [Calculator](https://calculator.aws/) crear estimación, añadir cada servicio, seleccionar región y tamaños reales, exportar y adjuntar como figura 18. Revisar Billing → Cost Explorer por servicio. Configurar aviso presupuestario autorizado, limitar retención de imágenes y snapshots, apagar recursos de laboratorio fuera de horario con permiso. EBS, snapshots e IPv4 reservadas pueden seguir generando cargos. Revisar el reinicio automático de RDS tras una parada temporal.

Fuentes oficiales consultadas para conceptos y tarifas [EC2](https://aws.amazon.com/ec2/pricing/on-demand/), [T3](https://aws.amazon.com/ec2/instance-types/t3/), [EBS](https://aws.amazon.com/ebs/pricing/), [RDS PostgreSQL](https://aws.amazon.com/rds/postgresql/pricing/), [VPC e IPv4](https://aws.amazon.com/vpc/pricing/), [ECR](https://aws.amazon.com/ecr/pricing/) y [CloudWatch](https://aws.amazon.com/cloudwatch/pricing/).

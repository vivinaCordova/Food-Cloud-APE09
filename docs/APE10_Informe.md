# APE N.º 10 · Laboratorio integrador

## 1. Portada
Universidad Nacional de Loja · Computación en la Nube · Unidad 02 · Hito 2 ABP

Proyecto SkyDish · Rama ape10-cordova · Borrador

Integrantes [completar] · Docente [completar] · Paralelo [completar] · Fecha de defensa [completar]

## 2. Introducción
SkyDish integra los menús de varios locales en un carrito y divide el pedido por cocina. La APE 9 resolvió el empaquetado y la red local. Esta práctica estudia cómo trasladar el sistema a una máquina virtual con datos administrados y cómo demostrar que una petición pública llega a almacenamiento privado.

## 3. Objetivo general
Demostrar en AWS un pedido persistente de extremo a extremo y justificar aislamiento, costo y topología. El requisito literal de RDS sigue pendiente. MongoDB y DocumentDB requieren una excepción docente.

## 4. Objetivos específicos
Reproducir seis imágenes versionadas, aislar MongoDB 7 en una segunda EC2 privada con EBS, validar autenticación y pedidos tras reinicio y registrar métricas comparables durante la demostración.

## 5. Marco teórico
EC2 virtualiza el servidor. Docker comparte su núcleo y aísla procesos. Compose expresa dependencias y redes. Una VPC delimita direcciones y rutas. Un grupo de seguridad controla tráfico con estado. RDS administra un motor relacional, por lo que el modelo documental necesita traducción de consultas, restricciones e índices. TLS valida la identidad del servidor y cifra el tráfico.

## 6. Herramientas utilizadas
Se utilizaron Git, PowerShell, Git Bash, Python, Docker Desktop 29.9.3 (motor), Compose v5.7.0, Node, React, Nginx y MongoDB 7. La comprobación remota utilizó dos EC2, OpenSSH, Chrome y Playwright. ECR y CloudWatch no se verificaron.

[Insertar figura 1]

## 7. Metodología
Se comprobó la rama, se revisaron las dependencias de persistencia, se compiló el frontend con origen dinámico y se ensayó una transacción en una red temporal con claves aleatorias. Se conservó Mongoose sin migración. El segundo ensayo separó los dos proyectos Compose y recreó la aplicación y MongoDB con el mismo volumen.

## 8. Arquitectura del sistema
React llama a Nginx por el mismo origen. El gateway distribuye las solicitudes. Order obtiene precios de restaurant y payment consulta order. Las actualizaciones llegan mediante Socket.IO. El diseño AWS y sus supuestos se detallan en [Arquitectura](APE10_Arquitectura.md).

[Insertar figuras 2 y 19]

## 9. Configuración de infraestructura
Se reutilizaron App t3a.medium y Mongo t3.small, con 20 GiB raíz por host. Región configurada us-east-1. Completar VPC [ ], subredes [ ], IGW [ ], tablas [ ] y SG [ ] desde consola.

[Insertar figuras 4, 5 y 6]

## 10. Publicación de imágenes
Se compilaron seis imágenes y una imagen de inicialización de 234.387.065 bytes linux/amd64 con etiqueta ape10-local. La web usa dos etapas. Como referencia histórica aportada para APE 9, el frontend pasó de 2304,79 a 91,72 MiB, reducción del 96,02 %. La compilación actual mide 96.174.045 bytes. Publicación ECR y digests remotos pendientes.

[Insertar figura 3]

## 11. Despliegue en EC2
El despliegue existente en ~/ape10 usa imágenes transferidas con etiqueta ape10-local. Los seis contenedores de aplicación quedaron healthy. La web se comprobó por SSH al puerto 3000 de loopback. Sin URL pública verificada.

[Insertar figuras 9, 11 y 12]

## 12. Conexión MongoDB y requisito pendiente de RDS
Las cuatro instancias de Mongoose en App demostraron TLS, sesión autenticada y lectura real de locals, platos, usuarios y pedidos en MongoDB 7.0.50. No se reprodujo el error inicial. El Compose utiliza MONGO_PASSWORD, no la variable adicional MONGO_PASS. No se rotaron contraseñas. La causa histórica queda indeterminada. MongoDB no equivale a RDS.

[Insertar figura 13]

## 13. Seguridad y aislamiento
Se limitó el puerto web de Compose a loopback y se separaron redes. Falta verificar HTTPS, subred privada sin IP pública, EBS cifrado y SG Mongo con 27017 solo desde SG App.

[Insertar figuras 7, 8 y 10]

## 14. Validación de extremo a extremo

### Prueba real en AWS · 31/12/2026 UTC

|Etapa|Observación|
|---|---|
|Antes de la recuperación|Siete colecciones vacías, seis contenedores saludables, 17 archivos de imagen|
|Seed original comprobado por SHA-256|3 restaurantes, 15 platos y 5 usuarios de demostración|
|Imágenes|Se habilitó escritura al propietario del directorio, se añadieron 21 archivos con creación exclusiva y se verificaron los 38 por SHA-256 y decodificación en Chrome|
|Catálogo|Jugos del Valle, Pizzería Napoli y Sabor Lojano, cinco platos cada uno. Los menús referencian 17 imágenes del seed|
|Registro y login|HTTP 201 para un usuario de prueba y 200 para cliente de demostración, administrador y cocina|
|Carrito|Se conservó al recargar con total de 7,50 USD|
|Pedido|Turno 1 en Napoli, HTTP 201, cobro de laboratorio en caja HTTP 200. Sin Stripe ni cobro monetario real|
|Cocina|Recibido, preparando, listo y entregado. Tres PATCH 200 y tres eventos WebSocket observados por el cliente|
|Persistencia|Se reiniciaron MongoDB y los seis contenedores. Chrome volvió a mostrar el turno 1 completado y entregado, total 7,50 USD|
|Estado final|6 servicios healthy, cuatro endpoints health HTTP 200, 3 locales, 15 platos, 6 usuarios incluido el registro de prueba, 1 pedido, 38 archivos idénticos a los originales|

El primer intento de interacción con cocina agotó el tiempo por la flecha del botón. Se continuó el mismo turno sin duplicar pedidos. La prueba se realizó sobre EC2 por túnel SSH. Faltan validación pública, reglas de AWS y evidencias de consola.

### Antecedente local independiente
Ensayo del 31/12/2026. Ejecutar python deploy/test-local.py y python deploy/test-external.py después de construir las imágenes de ensayo. El primer script usa tmpfs. El segundo utiliza dos proyectos aislados y un volumen temporal de datos. No realiza pagos Stripe.

|Comprobación|Resultado observado|
|---|---|
|Docker Desktop APE 9|7 healthy|
|Pruebas unitarias Node con red desactivada|21 aprobadas de 21, auth 4, order 3, restaurant 5, payment 4, common 5|
|Nginx web temporal contra gateway APE 9|nginx -t correcto, HTTP 200 en index, cuatro health, locales y negociación inicial Socket.IO|
|Registro y login en ensayo aislado|201 y 200|
|Lectura de locales y platos|200 y 200|
|Creación en caja y lectura después de reiniciar order|201 y 200, mismo ID y precio del plato|
|MongoDB 7 externo, TLS|Lectura anónima rechazada, acceso autenticado correcto|
|Socket.IO por polling con JWT mediante Nginx|Suscripción al pedido, cancelación HTTP 200 y recepción de pedido:actualizado|
|Recreación de la aplicación y de MongoDB externo|HTTP 200, mismo ID, precio y estado cancelado|
|Alcance local|No demuestra disponibilidad pública ni aislamiento de VPC|

Los ensayos no prueban recuperación ante pérdida de EBS ni alta disponibilidad. No se tocaron los datos de APE 9.

[Insertar figuras 14 y 15]

## 15. Monitoreo y consumo de recursos
Muestra puntual de docker stats --no-stream en los contenedores APE 9 existentes. La última columna corresponde a las imágenes recién compiladas de APE 10. La CPU instantánea puede incluir healthchecks y no representa una media.

|Servicio|CPU %|RAM MiB|Red entrada/salida kB|Imagen local APE 10 en bytes|
|---|---:|---:|---:|---:|
|web|5,21|11,93|2,72 / 1,39|96174045|
|gateway|5,93|11,28|6,12 / 5,34|73600583|
|auth|61,70|28,07|113 / 39,9|314000061|
|restaurant|0,17|29,74|116 / 42,4|315535095|
|order|3,16|36,74|116 / 42,6|320417721|
|payment|57,87|29,43|116 / 42,9|324900829|
|mongo|1,48|198,20|164 / 449|No aplica|

### Medición de las EC2 · 17:13 UTC, 31/12/2026

|Contenedor|CPU %|RAM MiB|
|---|---:|---:|
|Web|0,08|5,926|
|Gateway|0,44|3,469|
|Restaurant|0,14|35,52|
|Auth|13,00|32,16|
|Payment|0,14|29,27|
|Order|5,30|33,87|
|MongoDB|0,48|88,88|

App tenía 819 de 3844 MiB utilizados y 14 GiB libres en raíz. Datos tenía 562 de 1905 MiB utilizados y 15 GiB libres. Son muestras puntuales de docker stats, free y df. Pendientes las series de CloudWatch.

[Insertar figuras 16 y 17]

## 16. Estimación de costos mensuales
El [subtotal estimado](APE10_Costos.md) según los tipos observados es 49,48 USD en 730 horas, bajo los supuestos de gp3 y una IPv4. No es un cargo observado.

[Insertar figura 18]

## 17. Resultados
El ciclo de pedido se completó en EC2 y persistió después de reiniciar. Quedan pendientes la auditoría de AWS, la publicación HTTPS si se exige y la aceptación docente de la alternativa a RDS.

[Insertar figura 20 después de publicar con autorización]

## 18. Conclusiones
La compilación por etapas y el enrutamiento por origen permiten reutilizar la aplicación en otro host. Conservar MongoDB reduce cambios pero el equipo asume mantenimiento y respaldo. Para R3, la solidaridad se concreta en compartir procedimientos reproducibles, la transparencia en separar mediciones y supuestos, la responsabilidad en limitar permisos y costos, y la honestidad en reconocer pruebas pendientes. Incorporar el enunciado institucional exacto de R3 [ ].

## 19. Recomendaciones
Verificar la paridad de datos y las operaciones concurrentes antes del corte. Respaldar los archivos subidos y ensayar la recuperación. Registrar el costo real y detener recursos autorizados al finalizar.

## 20. Referencias bibliográficas
- AWS. [RDS en una VPC](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/USER_VPC.WorkingWithRDSInstanceinaVPC.html).
- AWS. [TLS en PostgreSQL](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/PostgreSQL.Concepts.General.SSL.html).
- AWS. [Precios de RDS](https://aws.amazon.com/rds/postgresql/pricing/) y catálogos regionales citados en el presupuesto.
- SkyDish. Código fuente, Dockerfiles, pruebas y Compose de esta rama.

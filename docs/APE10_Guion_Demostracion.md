# Defensa técnica · 10 minutos

Abrir terminales en la raíz. Explicar que MongoDB y DocumentDB no son RDS y que la excepción está pendiente. En App preparar la función dc indicada en Operación. Acceder por el túnel SSH a http://127.0.0.1:13000. Mostrar la evidencia del turno 1 existente sin duplicar pedidos.

|Tiempo|Pantalla y acción|Explicación|
|---|---|---|
|0:00–0:50|README y git status -sb en PowerShell|Explicar qué resuelve el carrito multilocal y el objetivo de R3.|
|0:50–1:50|VS Code, frontend/src/config.js, gateway/default.conf.template y backend/order-service/routes/pedidosRoutes.js|Seguir la solicitud desde el navegador hasta la validación del precio por restaurant.|
|1:50–2:40|Comparar frontend/Dockerfile.baseline y frontend/Dockerfile. Ejecutar docker image ls --filter reference=skydish-web:ape10-local|Explicar qué se copia a Nginx y diferenciar medidas históricas de las actuales.|
|2:40–3:30|Abrir docker-compose.prod.mongodb.yml y ECR si hay publicación. Mostrar etiquetas y digest.|Explicar healthchecks, redes, puerto loopback, volumen y versión.|
|3:30–4:40|Mermaid, VPC Resource map, tablas y SG de figuras 4–8|Seguir la ruta pública y justificar por qué MongoDB solo admite al SG EC2.|
|4:40–5:40|EC2 Details, uname -m, dc ps y EC2 datos → Networking y Storage|Contrastar CPU e imagen, comprobar sin puertos de datos publicados y ejecutar el verificador de la figura 13 y mostrar el resultado de figura 13.|
|5:40–7:40|Navegador, túnel SSH, login, local, plato, carrito, pago en caja y Mis pedidos|Registrar turno y precio. Mostrar cambios desde cocina si está disponible. No usar tarjeta. Alternativa local en PowerShell con python deploy/test-external.py.|
|7:40–8:30|EC2, dc ps y figura 13|Recargar el pedido tras recuperar salud. Explicar qué demuestra el reinicio y mostrar el pedido recuperado y el evento de Socket.IO del ensayo.|
|8:30–9:20|sudo docker stats --no-stream y CloudWatch, ventana de 30 minutos|Comparar CPU, memoria, tráfico y conexiones. Distinguir una muestra local de las series de la nube.|
|9:20–10:00|APE10_Costos.md y conclusiones|Explicar los 49,48 USD estimados del entorno activo frente a 49,70 USD de RDS y 93,15 USD de DocumentDB, control de gastos y los límites de la evidencia. Cerrar con los cuatro principios de R3.|

Durante la defensa evitar reconstrucciones largas. Preparar antes los resultados reales y comprobar que el reinicio está permitido en el entorno de laboratorio.

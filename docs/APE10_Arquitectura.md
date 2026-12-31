# Topología observada por SSH · 31/12/2026

```mermaid
flowchart LR
  browser[Chrome del operador] -->|HTTP en loopback| ssh[Túnel SSH]
  subgraph App[EC2 App · t3a.medium · disco raíz 20 GiB]
    ssh -->|127.0.0.1:3000| web[Nginx y React]
    web -->|HTTP y WebSocket| gw[Gateway Nginx]
    gw --> a[Auth 5001]
    gw --> r[Restaurant 5002]
    gw --> o[Order 5005]
    gw --> p[Payment 5004]
    o --> r
    p --> o
    r --- files[Volumen uploads · 38 imágenes]
    a & r & o & p --> driver[Mongoose en cada servicio]
  end
  subgraph Mongo[EC2 datos · t3.small · disco raíz 20 GiB]
    driver -->|TLS y autenticación por red privada 27017| server[(MongoDB 7.0.50)]
    server --- volume[Volumen skydish-mongo-data en /data/db]
  end
```

Se verificaron tipos de instancia mediante DMI, discos mediante lsblk y montajes mediante Docker. El puerto 27017 se enlaza solo a la IPv4 privada. No se auditó el plano de control de AWS. Quedan pendientes los ID de VPC y subredes, rutas, reglas de todos los SG, cifrado y política de retención. El volumen Docker mantiene datos al reiniciar, pero no demuestra recuperación tras perder la instancia. No se observó un disco aparte montado en /srv/skydish. Las imágenes cargadas tienen etiquetas locales ape10-local. La aplicación no está publicada en 80 ni 443.

La siguiente sección conserva la propuesta original para comparación. ECR, Nginx HTTPS de host y el disco independiente son mejoras previstas, no recursos verificados.

# Decisión vigente · MongoDB 7 en EC2 privada

Se conservan Mongoose 8, ObjectId, contratos HTTP, modelos, índices, seed y lógica. La unidad de despliegue web contiene seis servicios y una tarea opcional de inicialización. La segunda máquina ejecuta exclusivamente MongoDB. **Ni MongoDB en EC2 ni DocumentDB equivalen a RDS. La sustitución académica necesita aprobación del docente.** Ninguna de las tres topologías se ha verificado en la cuenta.

```mermaid
flowchart TB
  internet[Clientes] -->|HTTPS 443| igw
  subgraph VPC
    igw[IGW] --- pub[Tabla pública con ruta por defecto]
    subgraph A[Subred pública AZ A]
      subgraph APP[EC2 aplicación · SG App]
        tls[Nginx TLS] -->|127.0.0.1:3000| web[Web Nginx y React]
        web -->|80 red api| gw[Gateway]
        gw --> au[Auth 5001]
        gw --> re[Restaurant 5002]
        gw --> ordr[Order 5005]
        gw --> pa[Payment 5004]
        pa --> ordr --> re
        au & re & ordr & pa --> out[Salida privada de EC2 App]
        re --- uploads[Uploads en EBS]
      end
    end
    pub --- APP
    subgraph B[Subred privada AZ A · tabla local sin IGW]
      subgraph DB[EC2 sin IPv4 pública ni IPv6 · SG Mongo]
        m[(MongoDB 7 con autenticación)] --- ebs[EBS gp3 cifrado en /srv/skydish]
      end
    end
    out -->|TLS 27017 solo SG App| m
  end
  APP -->|HTTPS pull| ecr[ECR privado]
  APP & DB -. métricas EC2 .-> cw[CloudWatch]
```

Solo el SG dedicado a la aplicación origina tráfico TCP 27017. No adjuntar ese grupo a otras cargas. TLS autentica el servidor, SCRAM autentica al usuario y readWrite limita su alcance a skydish. El disco de datos independiente requiere montaje antes de Docker, retención al terminar y respaldos probados. Un solo nodo implica interrupción ante fallo. No se presupone alta disponibilidad. Usar una misma AZ evita transferencias entre zonas.

## Evaluación de DocumentDB

```mermaid
flowchart LR
  web[EC2 pública con seis servicios] -->|TLS 27017 desde SG App| cluster
  subgraph private[Grupo privado en dos AZ]
    cluster[Endpoint de clúster DocumentDB] --> writer[Instancia escritora]
    writer --> storage[Almacenamiento administrado]
  end
```

La revisión es documental. Los lockfiles usan Mongoose 8.13.0 y 8.24.12. DocumentDB implementa un subconjunto de API MongoDB. Revisar las versiones exactas del driver y del motor antes de una prueba autorizada.

|Uso observado|Evaluación y prueba necesaria|
|---|---|
|Auth findOne, exists, create y correo único|Operaciones CRUD disponibles. Verificar normalización y error por duplicado.|
|Restaurant populate de Local y $in, altas y bajas|populate realiza consultas desde Mongoose. Probar referencias y deleteMany sin asumir atomicidad conjunta.|
|Order findOneAndUpdate, $inc y upsert en contador, consultas de subpedidos|findAndModify está documentado. Contrastar turnos concurrentes, filtro por local y fecha, índices multikey y actualizaciones de arreglos.|
|Payment índice unique sparse de stripePaymentIntentId y evento único|Probar varios pagos sin intent y rechazo de duplicados. Para aprovechar índice sparse puede requerirse $exists. Verificar planes y reintentos sin cobrar.|
|Semilla updateOne con $setOnInsert|Ejecutar dos veces sobre clúster de prueba y comparar conteos.|

Usar endpoint de clúster, CA de AWS, TLS, replicaSet=rs0 y lectura primaria para consistencia. Evitar directConnection del nodo único. Para motores anteriores a 8.0.2 usar retryWrites=false. En versiones posteriores comprobar planificador y restricciones. No usar la plantilla Mongo standalone para DocumentDB. Compatibilidad integral sin demostrar. Por costo y riesgo se prioriza MongoDB nativo.

Fuentes AWS [operaciones](https://docs.aws.amazon.com/documentdb/latest/developerguide/mongo-apis.html), [diferencias funcionales](https://docs.aws.amazon.com/documentdb/latest/developerguide/functional-differences.html) y [reintentos](https://docs.aws.amazon.com/documentdb/latest/devguide/retryable-writes.html).

---

**Anexo histórico. La siguiente propuesta PostgreSQL está suspendida y no autorizada.**

# SkyDish | Arquitectura de la APE 10

## Inventario al 31 de diciembre de 2026

Rama ape10-cordova, 199 archivos versionados en la revisión inicial, sin cambios previos. Se observaron siete contenedores sanos en Docker Desktop, además del trabajo puntual seed. Compose de desarrollo enlaza web 3000, gateway 18081 efectivo (8080 por defecto en YAML), Mongo 27017 y cuatro API a loopback. mongo-data y restaurant-uploads conservan datos. El Dockerfile convencional conserva Node y la compilación. El multi-stage copia solo el resultado CRA a Nginx sin privilegios. Los scripts infra y los flujos existentes se orientan a Azure. Sin Terraform ni CloudFormation identificados. No se consultó ninguna cuenta AWS. No hay topología AWS verificada.

## Diseño propuesto, pendiente de cotejar en consola

```mermaid
flowchart TB
  client[Navegador] -->|HTTPS y WSS 443| igw
  ops[IP autorizada /32] -->|SSH 22| igw
  build[Estación de construcción] -->|push HTTPS| ecr[ECR privado]
  subgraph vpc[VPC con DNS]
    igw[Internet Gateway]
    igw --- rt[Tabla pública 0.0.0.0/0 a IGW]
    subgraph pub[Subred pública AZ A]
      subgraph host[EC2 con IPv4 pública y SG EC2]
        nginx[Nginx TLS] -->|loopback 3000 a 8080| web[Web React y Nginx]
        subgraph api[Bridge interna api]
          web -->|HTTP 80| gw[Gateway Nginx]
          gw -->|auth 5001| a[Usuarios y JWT]
          gw -->|restaurant 5002| r[Locales y platos]
          gw -->|order 5005 y Socket.IO| o[Pedidos y cocina]
          gw -->|payment 5004| p[Pagos y eventos]
          p -->|orden interna| o
          o -->|precios internos| r
        end
        r --- vol[Volumen uploads en EBS]
        a & r & o & p --> out[Bridge outbound y SNAT del host]
      end
    end
    rt --- host
    subgraph dbgroup[Grupo de subredes RDS con SG RDS]
      subgraph privA[Privada AZ A]
        db[(RDS PostgreSQL Single-AZ propuesto)]
      end
      privB[Privada AZ B disponible]
    end
    local[Tablas privadas solo ruta local] --- privA & privB
    out -->|TLS TCP 5432| db
  end
  host -->|pull HTTPS 443 vía IGW| ecr
  host -. métricas .-> cw[CloudWatch]
  db -. métricas .-> cw
```

Solo 443 y, si se requiere, 22 desde la IP autorizada. SG RDS admite únicamente 5432 desde SG EC2. La segunda subred permite seleccionar otra zona, sin réplica contratada. El gateway impide publicar /internal y conserva el upgrade de Socket.IO. El bridge api es interno. Los procesos Node necesitan salida hacia RDS, por eso también usan outbound. Web publica en loopback mediante edge. La salida del host requiere DNS y HTTPS para ECR, S3 y actualizaciones. No requiere NAT Gateway. Un fallo de EC2 interrumpe los seis servicios. Respaldar uploads por separado de RDS.

Para cerrar el diagrama sustituir zonas y rótulos por los IDs comprobados, anotar región, rutas, motor, AZ primaria, etiqueta y digest. Revisar figuras 4 a 13. Si el despliegue difiere, editar enlaces antes de presentar.

## Decisión de persistencia pendiente de autorización

No hay repositorios desacoplados. Los controladores y rutas llaman directamente a Mongoose. Las conexiones están en config/db.js de auth, payment y order, y src/server.js de restaurant. La variable MONGO_URI no admite un endpoint SQL. DB_ENGINE y PG* son el contrato propuesto, aún sin consumidor. Los healthchecks actuales prueban HTTP, no una consulta SQL.

|Servicio|Datos actuales|Adaptación propuesta con pg y SQL parametrizado|
|---|---|---|
|auth|Usuario, exists, findOne, findById, filtros por rol|usuarios con email normalizado único, hash bcrypt intacto, restaurante opcional, proyección sin hash y mismos JWT|
|restaurant|Local y Plato con referencia, populate, $in, save y deleteMany|locales y platos con FK e índice, JOIN y ANY, transacción de borrado, conservar rutas de archivos|
|order|Pedido con subpedidos e items, filtros por cliente, local y fecha, select para sockets, Contador|pedidos con JSONB e índice GIN, importes NUMERIC, fecha con zona, índices de cliente y fecha, bloqueo al cambiar estado, UPSERT RETURNING para turno diario en America/Guayaquil|
|payment|Pago por pedido, intent único sparse y Evento por webhook|restricciones únicas por pedido, intent nullable y evento, transacciones e idempotencia al reintentar|

Mantener _id hexadecimal de 24 caracteres y serialización de fechas, importes y errores. Conservar validaciones de roles y estados. Referencias entre servicios por IDs lógicos y API interna. Limitar pools por proceso. PostgreSQL facilita consultas sobre arreglos JSONB. MySQL también es viable con JSON_TABLE y otra estrategia de índices y contadores. DocumentDB es un producto distinto y no satisface el requisito RDS.

Tras aprobación, separar adaptadores para módulos CommonJS y ESM, añadir pg y lockfile en common, versionar migraciones y semilla idempotente, usar usuario migrador separado del usuario de ejecución, verificar TLS y SELECT 1 por servicio. El seed actual en scripts solo habla Mongo. Si se autoriza importar, exportar copia consistente, transformar ObjectId y fechas, cargar locales antes de platos, cotejar conteos, precios, turnos, eventos y hashes sin imprimirlos. Probar concurrencia, duplicados y permisos antes del cambio. Mantener Mongo intacto para retorno. No mezclar escrituras durante el corte.

Fuentes de diseño [VPC y RDS](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/USER_VPC.WorkingWithRDSInstanceinaVPC.html) y [TLS PostgreSQL](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/PostgreSQL.Concepts.General.SSL.html).

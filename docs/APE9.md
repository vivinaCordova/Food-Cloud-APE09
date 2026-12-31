# APE 9 · Unidad 02 · Manejo de recursos en la nube

## Arquitectura de SkyDish

Rama de entrega `ape9-limpio`. La revisión inicial partió del commit `4788e78` con el árbol limpio. El repositorio separa el cliente, los servicios, el gateway y la carga inicial. Los scripts de Azure en `infra/` y los flujos de GitHub Actions conservan su despliegue independiente.

| Servicio | Puerto local → contenedor | Responsabilidad y dependencias |
| --- | --- | --- |
| web | 3000 → 8080 | React 19, CRA, React Router, Bootstrap, Axios, Socket.IO, Stripe y jsPDF. Nginx sirve la SPA. |
| gateway | 8080 (local 18081) → 80 | Nginx enruta solicitudes hacia las cuatro API. |
| auth | 5001 → 5001 | Usuarios, bcryptjs y JWT |
| restaurant | 5002 → 5002 | Restaurantes, platos y archivos con Multer |
| payment | 5004 → 5004 | Pagos con Stripe y consulta del total a order |
| order | 5005 → 5005 | Pedidos, Socket.IO y consulta de precios a restaurant |
| mongo | 27017 → 27017 | MongoDB 7 con datos en el volumen mongo-data |
| seed | Sin puerto | Carga idempotente de demostración con Mongoose y bcryptjs |

Las API usan Node.js, Express, CORS, dotenv y Mongoose. Comparten middleware de `backend/common`. El volumen `restaurant-uploads` conserva las imágenes. Compose crea una red bridge con el nombre del proyecto y el sufijo `_skydish`. Dentro de ella se usan nombres DNS como `mongo`. El navegador usa la URL pública local del gateway.

## Reproducción desde la raíz en PowerShell

En este equipo, AgentService ocupa 8080. El archivo local `.env` contiene `GATEWAY_PORT=18081`. Compose calcula automáticamente la URL de React salvo que se defina REACT_APP_API_URL. La plantilla también utiliza 18081. Sin GATEWAY_PORT, Compose usa 8080. Ajusta también el puerto de reenvío de Stripe si usas su CLI.

Docker Desktop debe usar contenedores Linux. Para instalaciones nuevas genera el archivo local como se indica abajo. Los puertos se publican únicamente en 127.0.0.1. Para tarjeta se requieren claves de prueba válidas de Stripe. El pago en caja funciona sin ellas.

```powershell
powershell -NoProfile -ExecutionPolicy RemoteSigned -File ./scripts/Preparar-Entorno.ps1
docker compose config --quiet
docker compose -f docker-compose.yml -f compose.baseline.yml build web
docker compose up -d --build
docker compose ps -a
docker compose logs seed | Select-String "Seed completado"
$puerto = (docker compose port gateway 80).Split(":")[-1]
Invoke-RestMethod "http://localhost:$puerto/health"
Start-Process http://localhost:3000
```

MongoDB debe responder al ping antes de iniciar las API y la carga inicial. El gateway espera los cuatro controles de salud y web espera al gateway. Los servicios persistentes usan `unless-stopped`. Es normal que seed termine con código 0. Usa `docker compose down` para detener y retirar los contenedores conservando los volúmenes. Al volver a levantar el mismo proyecto se reutilizan.

## Comparación del frontend

Se eligió la capa que requiere compilación. El archivo adicional de Compose sustituye el Dockerfile y la etiqueta solo para construir la referencia. Ambas variantes usan el mismo package-lock, argumentos públicos de React, código y configuración de rutas SPA.

* `frontend/Dockerfile.baseline` conserva Node 22, Debian, herramientas, fuentes y dependencias junto con Nginx. ENTRYPOINT ejecuta nginx y CMD proporciona sus argumentos predeterminados.
* `frontend/Dockerfile` instala con npm ci en Node 22 slim. Copiar primero los manifiestos permite reutilizar la instalación al editar React. BuildKit conserva la caché de npm. El contexto excluye archivos de entorno, dependencias locales y pruebas mediante `frontend/.dockerignore`.
* La etapa final usa Nginx Alpine con UID 101 y puerto 8080. Recibe solo el resultado compilado y la configuración. ENTRYPOINT inicia el script de la imagen, que prepara Nginx y ejecuta el CMD reemplazable. La opción `daemon off;` mantiene el servidor en primer plano.
* REACT_APP_API_URL y REACT_APP_STRIPE_PUBLISHABLE_KEY quedan en el JavaScript al compilar. Reconstruye web si cambian. Mantén las claves privadas en el entorno del backend.

```powershell
$web = docker compose images -q web
$base = [long](docker image inspect skydish-web:baseline --format '{{.Size}}')
$opt = [long](docker image inspect $web --format '{{.Size}}')
'Base {0:N2} MiB | Optimizada {1:N2} MiB | Reducción {2:P2}' -f ($base/1MB), ($opt/1MB), (1-$opt/$base)
```

La medida corresponde al tamaño lógico de cada imagen. Las capas compartidas, la caché de construcción y la compresión cambian el espacio físico y el tráfico de descarga. La comparación incluye también el cambio de distribución y de imagen base.

## Evidencia de ejecución local

| Imagen | Bytes | MiB |
| --- | ---: | ---: |
| Convencional | 2416744162 | 2304,79 |
| Multi-stage | 96179894 | 91,72 |

Reducción del 96,02 %. Ambas imágenes generaron main.8eaceae4.js con la URL local del puerto 18081 y el mismo SHA-256 de index.html. Nginx validó la configuración convencional con `nginx -t`.

Los siete servicios permanentes registraron estado healthy. Seed terminó con código 0. El frontend optimizado ejecutó Nginx con UID 101. Las rutas / y /login devolvieron HTTP 200, al igual que /health en el gateway y en las cuatro API a través de sus prefijos. Estas comprobaciones cubren arranque y conectividad. No se realizaron transacciones de Stripe.

## Interpretación y alcance

El ahorro del frontend fue de **2213,07 MiB** al restar los tamaños publicados. Si se restan primero los bytes (2 416 744 162 − 96 179 894) y se redondea al final se obtienen **2213,06 MiB**. La reducción es (1 − tamaño optimizado / tamaño convencional) × 100. Docker informa bytes y se divide entre 1 048 576 para obtener MiB. Estas cifras excluyen gateway, API, seed, MongoDB y volúmenes.

La construcción convencional mantiene en capas Node.js, npm, el sistema Debian completo, las herramientas de construcción, metadatos de apt, la caché de npm, package.json, el lockfile, src, public, node_modules y el directorio build además de los estáticos servidos. En la versión multi-stage, react-scripts, Webpack, Babel, ESLint y las herramientas de pruebas quedan en la etapa de construcción. El navegador sigue recibiendo el código empaquetado de React y de las bibliotecas usadas por la interfaz. Se copia todo build, incluidos los mapas de código fuente que genere CRA. El ahorro incluye el cambio de base a Alpine. Las exclusiones de .dockerignore reducen el contexto de construcción y la caché acelera posteriores builds.

En los cuatro servicios Node, CMD selecciona el archivo de arranque y se hereda el ENTRYPOINT de Node. Seed ejecuta node seed.js una vez. El gateway hereda el inicio de Nginx, que procesa su plantilla con las direcciones de los servicios. En web, la forma ejecutable de ENTRYPOINT recibe CMD como argumentos. Al sustituir el comando de web por nginx -t se comprueba la configuración sin iniciar otro servidor.

## Comprobación posterior al reinicio

Se reiniciaron los siete servicios sin incluir seed. MongoDB 7 devolvió el mismo dbHash antes y después (fb9c808cf89e37b3ad53eb9db5f45d25). Se conservaron 3 locales, 15 platos y 5 usuarios. Se verificaron los montajes de mongo-data y restaurant-uploads y siete contenedores en la red bridge. El reinicio acredita continuidad de datos en esos contenedores. No se simuló pérdida del host ni recuperación desde una copia.

Desde payment se consultó order y desde order se consultó restaurant mediante las URL internas. Ambos controles de salud devolvieron 200. Se comprobó la presencia de PORT, MONGO_URI, JWT_SECRET e INTERNAL_API_KEY en las cuatro API sin imprimir valores. En las últimas 100 líneas disponibles por servicio, incluido seed, no hubo coincidencias con los patrones de error de la guía. Esto limita el alcance de la revisión a esa muestra.

## Revisión según la rúbrica

| Criterio | Peso | Evidencia |
| --- | ---: | --- |
| Multi-stage funcional y optimizado | 4 | Dos imágenes medidas, mismo index.html, Nginx UID 101 y rutas HTTP |
| Compose, red y volúmenes | 3 | Siete servicios saludables, seed finalizado, DNS, montajes y dbHash |
| Reproducibilidad | 2 | README, plantilla y generador verificados en carpeta temporal con ambas configuraciones. Pendiente publicar y repetir desde un clon remoto |
| Contenedores y VM | 1 | [Comparativa y principios](APE9_Analisis.md) |

Los pesos son los de la rúbrica. La calificación corresponde al docente.

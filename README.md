# SkyDish — Patio de comidas

Sistema de pedidos para un **patio de comidas** con varios locales, construido con
microservicios Node.js y desplegable en **Azure for Students**. Proyecto de la
asignatura Computación en la Nube (UNL), Unidad 2.

Un cliente arma un solo carrito con platos de **varios locales**, paga una vez
(tarjeta con Stripe o en caja) y recibe un **número de turno**. El pedido se divide
en **subpedidos**, uno por local: cada cocina ve y prepara solo lo suyo, y el
cliente sigue el avance en tiempo real hasta que su comida está **lista para
retirar**. No hay entregas a domicilio.

## Roles

| Rol | Puede |
|---|---|
| `cliente` | Ver locales y menús, armar el carrito, pagar, ver sus pedidos y su estado en tiempo real, cancelar un pedido sin pagar. |
| `local` | Cocina de un local (`restauranteId`): editar su menú y disponibilidad, abrir/cerrar el local, ver y avanzar **sus** subpedidos. |
| `admin` | Administrar locales y sus usuarios, ver los pedidos del día y el total vendido, cobrar en caja, cancelar pedidos sin pagar. |

Un solo JWT, emitido por `auth`, con `{ id, nombre, email, rol, restauranteId? }`,
validado en todos los servicios con el middleware común `verificarToken`.

## Flujo

1. El cliente elige platos de uno o varios locales y confirma el pedido.
2. `order` pide a `restaurant` los **precios reales** (nunca se usan los del navegador),
   agrupa por local, calcula subtotales y total, y asigna el turno del día (`#001`, `#002`…).
3. Pago:
   - **Tarjeta:** `payment` cobra el total real con Stripe; el webhook confirma el pago.
   - **Caja:** el admin marca el pedido como pagado.
4. Los subpedidos pasan a **recibido** y aparecen en la cocina de cada local, que los
   avanza: *recibido → preparando → listo → entregado*.
5. El cliente ve cada cambio al instante (Socket.IO) y el aviso
   «Listo para retirar en …». Cuando todo está entregado, el pedido queda **completado**.

Diagramas de estados del pedido y del subpedido: [`docs/flujo.md`](docs/flujo.md).

## Arquitectura

```mermaid
flowchart TB
  B["Navegador"]
  subgraph net["Red bridge · proyecto_skydish"]
    W["web · Nginx + React · 3000 → 8080"]
    G["gateway · Nginx · 18081 → 80"]
    A["auth · 5001 → 5001"]
    R["restaurant · 5002 → 5002"]
    P["payment · 5004 → 5004"]
    O["order · 5005 → 5005"]
    M[("mongo · MongoDB 7 · 27017 → 27017")]
    S["seed · tarea puntual"]
    G -->|/auth/| A
    G -->|/restaurant/| R
    G -->|/order/ y Socket.IO| O
    G -->|/payment/| P
    P -->|total y pago| O
    O -->|precios| R
    A & R & P & O --> M
    S -.-> M
  end
  B -->|HTML y JS| W
  B -->|API y eventos| G
  M --- D[("mongo-data · /data/db")]
  R --- U[("restaurant-uploads · /app/restaurant-service/uploads")]
```

| Prefijo del gateway | Servicio |
|---|---|
| `/auth/` | auth-service |
| `/restaurant/` | restaurant-service (incluye `/restaurant/uploads/` con las imágenes) |
| `/order/` | order-service (incluye Socket.IO en `/order/socket.io/`) |
| `/payment/` | payment-service (incluye el webhook `/payment/api/payment/webhook`) |
| `/<servicio>/internal/…` | **bloqueado (404)**: solo se usa dentro de la red |

```
backend/
  common/              verificarToken (JWT y roles) y verificarInterno (x-internal-key)
  auth-service/        Usuario { nombre, email, passwordHash, rol, restauranteId? }
  restaurant-service/  Local, Plato, validador interno de precios, guardarImagen()
  order-service/       Pedido con subpedidos, turnos, Socket.IO
  payment-service/     Pago, Evento (idempotencia del webhook)
frontend/              React (CRA)
gateway/               Nginx: único punto de entrada
scripts/seed.js        datos de demostración
infra/                 scripts de Azure CLI
```

## Levantar en local (Docker Compose)

Se necesita Git, PowerShell y Docker Desktop con contenedores Linux y Compose v2 o posterior. La rama `ape9-cordova` debe estar publicada para clonar esta entrega. Si ya tienes la carpeta de trabajo, abre la terminal en su raíz y omite el primer bloque.

```powershell
git clone --branch ape9-cordova https://github.com/vivinaCordova/Food-Cloud-APE09.git Food-Cloud-APE09
Set-Location Food-Cloud-APE09
```

```powershell
docker version
docker compose version
powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\scripts\Preparar-Entorno.ps1
docker compose config --quiet
docker compose -f docker-compose.yml -f compose.baseline.yml build web
docker compose up -d --build
docker compose ps -a
```

El script genera `.env` desde `.env.example` con tres valores aleatorios independientes para JWT_SECRET, INTERNAL_API_KEY y SEED_PASSWORD. Conserva cualquier archivo existente. Si usas una copia previa, verifica que las tres variables estén definidas. No copies la plantilla sobre el archivo local. Mantén las claves privadas fuera de React, Git y las capturas. Para Azure, consulta `infra/config.env.example`.

Los puertos del diagrama indican host → contenedor. Solo se publican en 127.0.0.1. La plantilla define GATEWAY_PORT=18081. Si omites esa variable Compose usa 8080. La URL del gateway se calcula durante la compilación salvo que definas REACT_APP_API_URL. Si cambias el puerto, reconstruye web. CORS_ORIGIN debe coincidir con http://localhost:3000. MONGO_URI usa el nombre DNS mongo. ORDER_URL y RESTAURANT_URL usan los nombres internos de Compose.

Cuando los siete servicios estén saludables y `seed` haya terminado con código 0, comprueba el gateway y abre la web.

```powershell
Invoke-RestMethod http://localhost:18081/health
Start-Process http://localhost:3000
```

Para pausar y reanudar sin repetir la carga inicial, usa `docker compose stop` y después `docker compose start mongo auth restaurant order payment gateway web`. Conserva el nombre del proyecto para reutilizar los volúmenes. Si ya hay una base con usuarios, conserva la contraseña original.

### Comparación exclusiva del frontend

| Imagen | Tamaño |
| --- | ---: |
| Node 22 Debian con compilación y Nginx | 2304,79 MiB |
| Nginx Alpine con la salida de React | 91,72 MiB |
| Ahorro | 2213,07 MiB (96,02 %) |

El ahorro de la tabla usa las cifras redondeadas. La diferencia directa en bytes equivale a 2213,06 MiB. Consulta el [informe técnico](docs/APE9.md), el [análisis de virtualización](docs/APE9_Analisis.md) y la [guía de capturas y PDF](docs/APE9_Evidencias.md).

### Usuarios de demostración

La contraseña inicial corresponde a SEED_PASSWORD en el archivo local .env.

| Usuario | Rol |
|---|---|
| `admin@skydish.com` | admin del patio |
| `local@saborlojano.com` | cocina de *Sabor Lojano* |
| `local@napoli.com` | cocina de *Pizzería Napoli* |
| `local@jugosdelvalle.com` | cocina de *Jugos del Valle* |
| `cliente@demo.com` | cliente |

Para ver el tiempo real, abre el cliente y la cocina en dos navegadores (o una
ventana privada).

### Pagos con tarjeta (opcional)

Para la APE usa el pago en caja. Deja las tres variables STRIPE vacías. Una integración opcional en modo de prueba requiere STRIPE_PUBLISHABLE_KEY y STRIPE_SECRET_KEY de la misma cuenta y STRIPE_WEBHOOK_SECRET. El destino local del webhook es http://localhost:18081/payment/api/payment/webhook. Reconstruye web y actualiza payment si cambias su configuración.

## Pruebas

```bash
cd backend/order-service && npm ci && npm test     # igual en common, auth, restaurant y payment
```

En GitHub Actions, [`ci.yml`](.github/workflows/ci.yml) corre las pruebas de cada
servicio, compila el frontend y valida `docker-compose.yml` en cada push y pull request.

## Desplegar en Azure

La misma arquitectura de red de la Unidad 1 (VNet con `snet-aca` y `snet-data`, NSG,
rutas, Container Apps con escala a cero, Cosmos DB free tier, Key Vault, Azure Policy)
con un solo gateway público. Paso a paso en [`infra/README.md`](infra/README.md)
(scripts de Azure CLI) o [`docs/guia-portal.md`](docs/guia-portal.md) (portal).

1. GitHub Actions publica las imágenes en ghcr.io (`build-images.yml`).
2. En Cloud Shell: `infra/01` a `infra/04` crean la infraestructura, las apps y cargan
   los datos de demostración con un job de Container Apps.
3. GitHub Actions publica la web en Azure Storage (`deploy-frontends.yml`).
4. `infra/pruebas.sh` recorre el flujo completo y revisa la red y la seguridad.

## Origen

Basado en el proyecto *SkyDish – Food Delivery Microservices* (créditos del equipo
original en [`members.md`](members.md) y [`submission.txt`](submission.txt)),
reorganizado como patio de comidas: sin repartidores, con todos los módulos
conectados en un solo flujo.

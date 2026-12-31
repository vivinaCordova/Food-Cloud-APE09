# Operación del entorno existente · 31/12/2026

**No reinstalar ni inicializar las instancias actuales.** La variante en ~/ape10 de App usa etiquetas locales ape10-local en lugar del registro ECR. No sustituir ese Compose por la plantilla del repositorio. No ejecutar deploy.sh ni start-mongo.sh de la propuesta sobre estos hosts. La instalación real de MongoDB ya está autenticada y su volumen es skydish-mongo-data.

## Acceso desde PowerShell

En una terminal mantener activo el túnel con el alias configurado. Elegir otro puerto local libre si 13000 está ocupado. El 3000 local ya corresponde a APE 9.

```powershell
ssh -o ExitOnForwardFailure=yes -N -L 127.0.0.1:13000:127.0.0.1:3000 skydish-app
```

En otra terminal, desde la raíz del repositorio

```powershell
Start-Process 'http://127.0.0.1:13000'
$OutputEncoding=[Text.UTF8Encoding]::new($false)
Get-Content -Raw -Encoding UTF8 deploy/verify-ec2.sh | ssh skydish-app "cd ~/ape10 && tr -d '\r' | bash -s"
ssh skydish-app
```

El túnel accede al host AWS, aunque el navegador muestre loopback. Cerrar con Ctrl+C. HTTP directo a Internet y HTTPS público no se han habilitado.

## SSH App · comprobaciones sin escrituras

```bash
cd ~/ape10
dc() { sudo -n docker compose --env-file .env.mongodb -f docker-compose.prod.mongodb.yml "$@"; }
dc ps
dc config --services
dc exec -T restaurant stat -c '%a %U' uploads
dc exec -T restaurant sh -c 'ls -1 uploads | wc -l'
sudo docker stats --no-stream
free -m
df -h /
```

No imprimir el archivo de variables, la URI ni la configuración expandida. El archivo de producción contiene tanto MONGO_PASS como MONGO_PASSWORD. El manifiesto activo consume MONGO_PASSWORD. El login actual funcionó tanto con el entorno activo como con un contenedor nuevo de auth y con seed. MONGO_PASS no intervino. No se demostró la causa histórica del error. Ante un nuevo fallo separar autenticación rechazada (18), permisos (13), DNS y validación de CA. Comparar configuración de arranque y usuario autorizado con el administrador sin probar claves alternativas ni desactivar TLS. El modelo Local usa físicamente locals, no locales.

## Recuperación realizada

Se comprobaron las siete colecciones vacías y se comparó SHA-256 del seed original con /app/seed.js de la imagen en EC2. El digest coincidió, 8aa18a56cff811d8c15b534357d1cc626bac0765f939c8f89ba1f96e677747b7. El proceso recibió la clave de demostración existente mediante entrada estándar por SSH. No se modificaron las credenciales de MongoDB. Se usaron las inserciones originales con $setOnInsert. No volver a correr el seed para comprobar datos.

Se cotejaron 17 archivos preexistentes. La primera escritura devolvió EACCES porque uploads tenía modo 0555. Se aplicó chmod u+w solo al directorio propiedad de node. Se añadieron 21 archivos con apertura exclusiva, sin reemplazos. Se comprobaron los 38 SHA-256 y las respuestas binarias por Nginx. Las 17 imágenes referenciadas por el seed corresponden al catálogo. Los otros 21 archivos quedan disponibles en /restaurant/uploads/ sin inventar asociaciones.

## SSH Mongo · persistencia y escucha

```bash
sudo docker port skydish-data-mongo-1
sudo docker inspect skydish-data-mongo-1 --format '{{range .Mounts}}{{.Destination}} {{.Type}} {{.Name}}{{println}}{{end}}'
sudo docker exec skydish-data-mongo-1 mongod --version | head -1
sudo docker stats --no-stream
lsblk -o NAME,SIZE,MOUNTPOINT
```

Para el ensayo se reinició ordenadamente MongoDB con 60 s de gracia, se verificó ping TLS y después lectura autenticada de pedidos. En App se ejecutó dc restart -t 30 auth restaurant order payment gateway web. Tras esperar los seis estados healthy se repitieron conteos, lectura del pedido y comparación HTTP de los archivos. No se necesita otro reinicio para inspeccionar la evidencia.

---

**Anexo de aprovisionamiento para una instalación nueva. No aplicar sobre el despliegue ya recuperado.**

# Ruta vigente · MongoDB 7 en EC2 privada

**Propuesta sin ejecutar en AWS.** Obtener primero aceptación docente de la alternativa a RDS y autorización para gastos, configuración, publicación y escritura de datos. No migrar datos de APE 9. Los comandos de inventario del apartado 1 del anexo son de lectura y se ejecutan primero.

## A. AWS CloudShell · inventario y selección

Seleccionar la región de las prácticas anteriores en la consola, abrir CloudShell y ejecutar el apartado 1 del anexo para obtener VPC, subredes, rutas, IGW, EC2, SG, RDS y ECR. Completar con

```bash
read -rp 'VPC real: ' VPC
aws ec2 describe-route-tables --filters Name=vpc-id,Values="$VPC" --query 'RouteTables[].[RouteTableId,Associations,Routes]'
aws ec2 describe-instances --filters Name=vpc-id,Values="$VPC" --query 'Reservations[].Instances[].[InstanceId,ImageId,Architecture,PrivateDnsName,PrivateIpAddress,PublicIpAddress,SubnetId,SecurityGroups]'
aws ec2 describe-volumes --query 'Volumes[].[VolumeId,AvailabilityZone,Encrypted,Size,Attachments]'
aws docdb describe-db-clusters --query 'DBClusters[].[DBClusterIdentifier,EngineVersion,DBSubnetGroup]'
```

Si no hay asociación explícita de subred, consultar la tabla principal. Registrar IDs, AZ y recursos reutilizables. No asumir que una subred es privada por su nombre. Si faltan permisos solicitar solo lectura al administrador del laboratorio.

## B. Consola AWS · solo tras autorización

1. VPC → Subnets y Route tables. Reutilizar VPC con DNS activo, subred pública con ruta 0.0.0.0/0 al IGW y privada preferiblemente en la misma AZ con solo ruta local. Deshabilitar IPv4 pública automática y no asignar IPv6 en la privada.
2. EC2 → Security Groups. SG App dedicado con TCP 443 y 22 desde IP del operador /32 para SSH. SG Mongo solo TCP 27017 desde SG App. Para administrar por ProxyJump usar SG de gestión temporal separado con 22 únicamente desde SG App, retirarlo al terminar. Sin 27017 en SG App ni CIDR públicos en SG Mongo. Revisar todas las reglas acumuladas. Permitir salida de App a la IP privada de datos, HTTPS y DNS.
3. EC2 → Instances. Reutilizar hosts compatibles o, con permiso, elegir Ubuntu Server 24.04 LTS amd64 en ambas máquinas. App con IP pública y perfil ECR de lectura y CloudWatch GetMetricStatistics. Datos sin IP pública, con imagen de sistema que ya tenga Docker, Compose v2, Python 3 y OpenSSL. Sin salida a Internet, no ejecutar apt ni pull en datos. Si se prepara una AMI base con acceso a repositorios, ejecutar ROLE=data bash deploy/install-docker.sh durante su preparación. Sin AMI ni repositorio interno, solicitar una vía de instalación autorizada antes de continuar. No añadir NAT al presupuesto sin aprobación.
4. EC2 → Volumes → seleccionar EBS de datos dedicado cifrado gp3 en la AZ de datos, con sistema de archivos ext4 ya preparado y vacío → Attach volume. Mantener Delete on termination desactivado y respaldos autorizados. No formatear discos existentes. Si el disco es nuevo y está en blanco, solicitar autorización para inicializarlo una vez tras comprobar ID y dispositivo.
5. ECR → Private registry → Repositories → verificar repositorios skydish-auth, skydish-restaurant, skydish-order, skydish-payment, skydish-gateway, skydish-web y skydish-seed con etiquetas inmutables. DNS público y certificado para la IP de App. No abrir 3000, 18081 ni puertos de Node.

## C. PowerShell · construcción y publicación

Usar revisión limpia aprobada con todos los archivos presentes, AWS CLI v2 autenticado y Git Bash. No publicar imágenes de prueba. Verificar huellas de los dos hosts por canal confiable. Estos comandos suponen una misma clave autorizada en ambos hosts. Para claves distintas definir Identidades en el archivo SSH local y usar alias.

```powershell
if ((git branch --show-current) -ne 'ape10-cordova' -or (git status --porcelain)) { throw 'Revisar rama y cambios pendientes' }
$env:TARGET='mongodb'
$env:PLATFORM='linux/amd64'
$env:AWS_REGION=Read-Host 'Región AWS'
$account=aws sts get-caller-identity --query Account --output text
$env:REGISTRY="$account.dkr.ecr.$($env:AWS_REGION).amazonaws.com"
$env:IMAGE_TAG="mongo7-$(git rev-parse --short=12 HEAD)"
$bash='C:\Program Files\Git\bin\bash.exe'
& $bash deploy/build-images.sh
if ($LASTEXITCODE) { throw 'Revisar build' }
docker image ls --filter "reference=skydish-*:$env:IMAGE_TAG"
$env:ECR_PUBLISH=$env:IMAGE_TAG
& $bash deploy/publish-images.sh
if ($LASTEXITCODE) { throw 'Revisar ECR' }
Remove-Item Env:ECR_PUBLISH
New-Item -ItemType Directory -Force .release | Out-Null
git archive -o .release/app.tar HEAD deploy docker-compose.prod.mongodb.yml .env.mongodb.example
docker pull --platform linux/amd64 mongo:7
docker image inspect mongo:7 --format '{{.Id}} {{.Architecture}} {{.RepoDigests}}'
docker save -o .release/mongo.tar mongo:7
Get-FileHash .release/mongo.tar
$key=Read-Host 'Ruta privada de la clave SSH'
$app=Read-Host 'DNS o IP pública App'
$db=Read-Host 'DNS privado EC2 Mongo'
ssh-add "$key"
scp -i "$key" .release/app.tar "ubuntu@${app}:~/"
ssh -i "$key" -J "ubuntu@$app" "ubuntu@$db" 'mkdir -p ~/data/secrets'
scp -i "$key" -J "ubuntu@$app" .release/mongo.tar deploy/mongo-host.yml deploy/init-mongo.js deploy/start-mongo.sh "ubuntu@${db}:~/data/"
ssh -i "$key" -J "ubuntu@$app" "ubuntu@$db"
```

ProxyJump usa el agente SSH local para el salto. No copiar claves SSH a App ni activar agent forwarding. No se publica la imagen oficial mongo en ECR. Se transfiere por SSH para conservar la subred sin salida.

## D. SSH datos · volumen y TLS

```bash
cd ~/data
cat /etc/os-release
uname -m
sudo docker compose version
sha256sum mongo.tar
sudo docker load -i mongo.tar
sudo docker image inspect mongo:7 --format '{{.Id}} {{.Architecture}}'
lsblk -o NAME,SERIAL,SIZE,FSTYPE,UUID,MOUNTPOINTS
read -rp 'UUID ext4 de EBS dedicado verificado: ' DATA_UUID
export DATA_UUID
sudo mkdir -p /srv/skydish
sudoedit /etc/fstab
```

Comparar SHA256 e ID con la estación. En fstab añadir una única línea sustituyendo UUID_REAL por el valor verificado, solo si el volumen no está ya montado.

```text
UUID=UUID_REAL /srv/skydish ext4 defaults 0 2
```

```bash
sudo systemctl daemon-reload
sudo mount /srv/skydish
findmnt /srv/skydish
sudo ls -la /srv/skydish
sudo mkdir /srv/skydish/db
sudo systemctl edit docker
```

Para que Docker espere al volumen, guardar en la sección editable del archivo de systemd

```ini
[Unit]
RequiresMountsFor=/srv/skydish
```

Solo para nueva instalación vacía, generar una solicitud de certificado. No sobrescribir claves. Usar el nombre privado de EC2 que resolverá App.

```bash
sudo systemctl daemon-reload
umask 077
read -rp 'DNS privado de datos: ' DB_DNS
openssl req -new -newkey rsa:3072 -nodes -keyout server.key -out server.csr -subj "/CN=$DB_DNS" -addext "subjectAltName=DNS:$DB_DNS,DNS:localhost,IP:127.0.0.1"
```

Solicitar a la CA privada autorizada la firma de server.csr con esos SAN y uso serverAuth y clientAuth. La clave CA permanece fuera de ambas EC2. Copiar el certificado firmado y cadena pública mediante PowerShell desde una carpeta externa al repositorio.

```powershell
scp -i "$key" -J "ubuntu@$app" server.crt ca.pem "ubuntu@${db}:~/data/"
scp -i "$key" ca.pem "ubuntu@${app}:~/mongo-ca.pem"
```

Volver a SSH datos. La opción tlsAllowConnectionsWithoutCertificates permite autenticación SCRAM sin certificado de cliente. El servidor sigue exigiendo TLS y credenciales.

```bash
cd ~/data
openssl verify -CAfile ca.pem -verify_hostname "$DB_DNS" server.crt
sudo install -m 644 ca.pem secrets/ca.pem
cat server.key server.crt | sudo tee secrets/server.pem >/dev/null
uidmongo=$(sudo docker run --rm --network none --entrypoint id mongo:7 -u mongodb)
sudo chown "$uidmongo" secrets/server.pem
sudo chmod 400 secrets/server.pem
ip -4 -o addr show
read -rp 'IPv4 privada de esta EC2: ' PRIVATE_IP
export PRIVATE_IP MONGO_IMAGE=mongo:7
sudo install -m 644 init-mongo.js secrets/init.js
sudo env PRIVATE_IP="$PRIVATE_IP" DATA_UUID="$DATA_UUID" MONGO_IMAGE="$MONGO_IMAGE" bash start-mongo.sh
sudo docker compose -f mongo-host.yml exec mongo mongosh --quiet --host 127.0.0.1 --tls --tlsCAFile /tls/ca.pem
```

En la consola mongosh ejecutar solo una vez en base vacía. Antes de abrir el SG a App, introducir en los dos avisos ocultos el secreto administrativo de al menos 32 caracteres y otro distinto de 64 hexadecimales minúsculos generado por un gestor seguro. El usuario operador solo se usa para administración.

```javascript
load('/tls/init.js')
db.getSiblingDB('admin').serverStatus().connections
exit
```

Si existe usuario o información previa detener la inicialización. No ejecutar seed sobre la base anterior. Conservar las claves en un gestor seguro, sin capturas.

## E. SSH App · arranque

```bash
mkdir -m 700 ~/ape10 && cd ~/ape10
tar -xf ~/app.tar
export TARGET=mongodb
bash deploy/install-docker.sh
sudo usermod -aG docker "$USER"
exit
```

Reconectar desde PowerShell mediante ssh -i "$key" "ubuntu@$app". El grupo docker requiere confianza administrativa. En la nueva sesión

```bash
cd ~/ape10
export TARGET=mongodb
umask 077
mkdir -p secrets
install -m 644 ~/mongo-ca.pem secrets/mongo-ca.pem
cp -n .env.mongodb.example .env.mongodb
chmod 600 .env.mongodb
nano .env.mongodb
source deploy/common.sh
settings
validate_mongo
getent ahostsv4 "$MONGO_HOST"
openssl s_client -connect "$MONGO_HOST:27017" -servername "$MONGO_HOST" -verify_hostname "$MONGO_HOST" -verify_return_error -CAfile secrets/mongo-ca.pem </dev/null
compose config -q
registry
compose pull
bash deploy/check-mongo.sh
bash deploy/deploy.sh
compose ps
bash deploy/monitoring.sh
```

Completar .env.mongodb sin comillas, con REGISTRY sin protocolo, región, etiqueta publicada, plataforma, los dos IDs EC2, PUBLIC_ORIGIN HTTPS sin barra final, MONGO_HOST igual al DNS privado del certificado, MONGO_PASSWORD del rol skydish, JWT_SECRET e INTERNAL_API_KEY independientes y aleatorios. No exportar los secretos. Configurar en App certificado público y Nginx según el bloque HTTPS del anexo 4 antes de habilitar acceso. No ejecutar las instrucciones SQL. Repetir export TARGET=mongodb antes de cada nueva sesión.

Solo con permiso de carga inicial en base vacía, desde la sesión anterior

```bash
compose --profile init pull seed
read -rsp 'Clave semilla de laboratorio: ' SEED_PASSWORD
export SEED_PASSWORD
compose --profile init run --rm -T seed
unset SEED_PASSWORD
bash deploy/healthcheck.sh "$PUBLIC_ORIGIN"
```

Desde otra red abrir PUBLIC_ORIGIN, comprobar login, menú, pedido en caja y actualización en vivo. En ventana autorizada ejecutar compose restart order, esperar compose up -d --wait y verificar Mis pedidos. Para detener App ejecutar compose stop. Para retorno de imágenes usar bash deploy/rollback.sh solo si existe .release/mongodb/previous y actualizar IMAGE_TAG según .release/mongodb/current. No borrar volúmenes.

## F. Comprobación y evidencias

CloudShell, con los identificadores del inventario

```bash
read -rp 'ID instancia datos: ' DATA_ID
read -rp 'ID SG Mongo: ' SG_MONGO
aws ec2 describe-instances --instance-ids "$DATA_ID" --query 'Reservations[].Instances[].[PrivateIpAddress,PublicIpAddress,Ipv6Address,SubnetId,SecurityGroups]'
aws ec2 describe-security-groups --group-ids "$SG_MONGO" --query 'SecurityGroups[].IpPermissions'
aws ec2 describe-volumes --filters Name=attachment.instance-id,Values="$DATA_ID" --query 'Volumes[].[Encrypted,VolumeId,Size,Attachments[].DeleteOnTermination]'
```

Verificar ausencia de IP pública, ruta local, reglas agregadas, SG de origen y EBS cifrado. En SSH datos ejecutar sudo docker stats --no-stream, free -h, df -h /srv/skydish y sudo docker port skydish-data-mongo-1. En mongosh autenticado como operador consultar db.serverStatus().connections. CloudWatch básico incluye CPU y tráfico de ambas EC2. RAM, disco usado y conexiones requieren consulta local o agente adicional. No hay métricas reales de AWS todavía.

---

**Anexo previo. Usar solo inventario y configuración HTTPS para la ruta vigente. PostgreSQL sigue suspendido.**

# Procedimiento de operación y validación

## 1. Inventario sin cambios

No se encontró AWS CLI en Windows. No hay IDs, AMI ni permisos verificados. En la consola seleccionar la región de la unidad y abrir CloudShell en la barra superior. Ejecutar en Bash con identidad autorizada de solo lectura. No compartir credenciales, salidas completas ni identificadores de cuenta innecesarios.

```bash
aws sts get-caller-identity --query Arn
aws configure list | grep region
aws ec2 describe-vpcs --query 'Vpcs[].[VpcId,CidrBlock]'
aws ec2 describe-subnets --query 'Subnets[].[VpcId,SubnetId,AvailabilityZone,CidrBlock]'
aws ec2 describe-internet-gateways --query 'InternetGateways[].[InternetGatewayId,Attachments]'
aws ec2 describe-route-tables --query 'RouteTables[].[VpcId,Associations,Routes]'
aws ec2 describe-security-groups --query 'SecurityGroups[].[GroupId,VpcId,IpPermissions]'
aws ec2 describe-instances --query 'Reservations[].Instances[].[InstanceId,State.Name,ImageId,Architecture,SubnetId,SecurityGroups,PublicIpAddress]'
aws rds describe-db-instances --query 'DBInstances[].[DBInstanceIdentifier,Engine,EngineVersion,PubliclyAccessible,DBSubnetGroup.VpcId,Endpoint,VpcSecurityGroups]'
aws ecr describe-repositories --query 'repositories[].[repositoryName,imageTagMutability]'
```

## 2. Consola AWS

Reutilizar recursos compatibles. Los siguientes cambios requieren autorización previa. Si el laboratorio restringe IAM, solicitar el rol de la unidad.

1. VPC → Your VPCs → seleccionar VPC. Verificar DNS resolution y DNS hostnames. En Subnets elegir una pública y dos privadas en AZ distintas, sin solapar CIDR. Si faltan, Create subnet, seleccionar VPC y rangos libres confirmados.
2. Internet gateways → comprobar adjunto a la VPC. Route tables → Subnet associations. Asociar únicamente la pública a la tabla con ruta 0.0.0.0/0 al IGW. Privadas con ruta local sin salida directa a Internet ni IPv6 pública.
3. EC2 → Security Groups. En el SG dedicado a EC2 permitir TCP 443 público y 22 solo desde My IP /32 si se usa SSH. Con Session Manager omitir 22 y comprobar agente SSM, rol y salida HTTPS. En SG dedicado a RDS permitir TCP 5432 con origen el ID del SG EC2. Revisar todos los SG adjuntos para evitar permisos acumulados. Mantener salida de EC2 hacia RDS, DNS y HTTPS.
4. RDS → Subnet groups → Create DB subnet group con ambas privadas. Databases → Create database → Standard create → PostgreSQL, versión con soporte vigente, Single-AZ, clase y disco del presupuesto si se aprueban. Connectivity → VPC y grupo privado, Public access No, solo SG RDS. Activar cifrado, backups y TLS obligatorio con rds.force_ssl. Registrar endpoint DNS y base inicial. Guardar contraseña maestra en gestor autorizado. No reutilizarla en los servicios.
5. EC2 → Instances → seleccionar instancia → Networking y Security. Para una nueva, Launch instance → Ubuntu Server 24.04 LTS, x86_64, t3.medium, almacenamiento cifrado, subred pública y dirección pública, SG EC2, IMDSv2 obligatorio y perfil con lectura de ECR y métricas CloudWatch. No agregar claves AWS al servidor. Si es ARM64 compilar linux/arm64. Si el SO es distinto, detenerse antes del instalador y adaptar al SO identificado.
6. ECR → Private registry → Repositories. Validar o crear, previa autorización, skydish-auth, skydish-restaurant, skydish-order, skydish-payment, skydish-gateway y skydish-web. Seleccionar etiquetas inmutables. Limitar escritura al publicador. La instancia solo descarga. Configurar DNS del dominio al IPv4 real y obtener certificado válido para el nombre mediante el proveedor autorizado.

## 3. Construcción y transporte desde Windows

Faltan autorización SQL, adaptación, revisión de versión, permiso de publicación y autenticación. Usar AWS CLI v2 con el perfil SSO autorizado. Si se usa una cuenta académica seguir su mecanismo de sesión temporal. No escribir claves en comandos. En PowerShell, desde una revisión limpia y autorizada que incluya estos archivos, ejecutar lo siguiente.

```powershell
git branch --show-current
git status --short
$env:AWS_REGION=Read-Host 'Región real'
$account=aws sts get-caller-identity --query Account --output text
$env:REGISTRY="$account.dkr.ecr.$($env:AWS_REGION).amazonaws.com"
$env:IMAGE_TAG="ape10-$(git rev-parse --short=12 HEAD)"
$env:PLATFORM='linux/amd64'
$bash='C:\Program Files\Git\bin\bash.exe'
& $bash deploy/build-images.sh
if ($LASTEXITCODE) { throw 'Falló la compilación' }
docker image ls --filter "reference=skydish-*:$env:IMAGE_TAG"
git status --ignored --short backend frontend gateway
& $bash deploy/publish-images.sh
if ($LASTEXITCODE) { throw 'Falló la publicación' }
New-Item -ItemType Directory -Force .release | Out-Null
git archive --format=tar -o .release/ape10.tar HEAD deploy docker-compose.prod.yml .env.production.example
$key=Read-Host 'Ruta de la clave privada fuera del repositorio'
$server=Read-Host 'DNS o IPv4 pública de EC2'
scp -i "$key" .release/ape10.tar "ubuntu@${server}:~/ape10.tar"
ssh -i "$key" "ubuntu@$server"
```

Verificar huella SSH antes de aceptar. Usuario ubuntu solo para la AMI propuesta. Alternativa de sesión en EC2 → Instances → Connect → Session Manager → Connect. Con SSM y sin SSH obtener el paquete desde una revisión aprobada mediante git clone --branch ape10-cordova --single-branch con la URL real del repositorio y permisos de lectura. No incrustar tokens en la URL.

El build usa los contextos backend, gateway y frontend con sus propios .dockerignore. Revisar archivos ignorados que puedan entrar por COPY, construir en un checkout limpio y revisar historial de imagen en privado. No publicar la etiqueta de ensayo. El script itera los seis nombres y aplica estos comandos Bash por servicio, con las variables anteriores exportadas.

```bash
aws ecr get-login-password --region "$AWS_REGION" | docker login --username AWS --password-stdin "$REGISTRY"
s=web
ref="skydish-$s:$IMAGE_TAG"
docker image inspect "$ref" --format '{{.Size}} {{.Architecture}} {{.Id}}'
docker tag "$ref" "$REGISTRY/$ref"
docker push "$REGISTRY/$ref"
aws ecr describe-images --region "$AWS_REGION" --repository-name "skydish-$s" --image-ids imageTag="$IMAGE_TAG" --query 'imageDetails[].imageDigest'
```

## 4. Preparación en EC2, Bash

Sobre un directorio nuevo. Revisar el origen del paquete antes de ejecutar.

```bash
cat /etc/os-release
uname -m
mkdir -m 700 ~/ape10 && cd ~/ape10
tar -xf ~/ape10.tar
bash deploy/install-docker.sh
sudo usermod -aG docker "$USER"
exit
```

El grupo docker equivale a acceso de administrador. Usar solo con operador autorizado. Reconectar y ejecutar lo siguiente.

```bash
cd ~/ape10
docker version
docker compose version
umask 077
cp -n .env.production.example .env.production
chmod 600 .env.production
mkdir -p secrets
curl -fsS https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem -o secrets/rds.pem
chmod 644 secrets/rds.pem
nano .env.production
```

Completar REGISTRY sin protocolo ni repositorio, AWS_REGION, IMAGE_TAG, PLATFORM y PUBLIC_ORIGIN con HTTPS sin barra final. EC2_ID y RDS_ID son los identificadores de instancia. PGHOST es solo el DNS RDS. PGUSER es un rol de aplicación con permisos mínimos y PGDATABASE la base real. Usar valores simples sin comillas para metadatos. Para secretos usar comillas simples de Compose si contienen dólares. Generar JWT_SECRET e INTERNAL_API_KEY independientes con el gestor de secretos. Evitar exportar otras variables homónimas. No ejecutar source .env.production ni mostrar compose config sin -q. No se necesita Stripe para el flujo en caja.

Instalar en /etc/skydish/fullchain.pem y /etc/skydish/privkey.pem el certificado y clave del dominio desde el almacén autorizado. Restringir la clave a root, programar renovación y recarga. En un host dedicado sin otro virtual host 443 en conflicto ejecutar

```bash
sudo chmod 600 /etc/skydish/privkey.pem
sudo install -m 644 deploy/https.conf /etc/nginx/conf.d/skydish.conf
sudo nginx -t && sudo systemctl reload nginx
sudo ss -lntp
```

No abrir 80 en el SG aunque la configuración predeterminada de Ubuntu escuche en ese puerto. Sin dominio o certificado, limitar las pruebas al túnel SSH y no enviar credenciales por HTTP público.

## 5. Comprobación SQL y operación tras la migración autorizada

```bash
cd ~/ape10
source deploy/common.sh
settings
getent ahostsv4 "$PGHOST"
pg_isready -h "$PGHOST" -p "$PGPORT" -d "$PGDATABASE" -U "$PGUSER"
export PGSSLMODE=verify-full PGSSLROOTCERT="$PWD/secrets/rds.pem"
psql -X -W -v ON_ERROR_STOP=1 -c 'SELECT current_database(), current_user, ssl, version FROM pg_stat_ssl WHERE pid=pg_backend_pid()'
compose config -q
registry
compose pull
compose images
bash deploy/deploy.sh
compose ps
compose logs --tail 40 gateway order
bash deploy/healthcheck.sh
bash deploy/healthcheck.sh "$PUBLIC_ORIGIN"
bash deploy/monitoring.sh | tee "metricas-$(date +%F-%H%M).log"
```

El comando source se ejecuta desde la raíz. pg_isready solo prueba disponibilidad. Verificar dirección privada y ssl verdadero. deploy.sh exige backend/common/postgres.js y deploy/migrate.sh todavía pendientes. El segundo deberá aplicar migraciones transaccionales con rol aparte y semilla idempotente explícita para laboratorio. No crear archivos vacíos para saltar la protección. No hay comandos reales de migración ni resultados de RDS todavía.

Validar desde otra red abriendo PUBLIC_ORIGIN, registro, login, local abierto, plato disponible, carrito, checkout en caja y Mis pedidos. Registrar turno y total sin datos personales. Con cuentas de laboratorio comprobar pago en caja y estados de cocina hasta entrega, actualización en vivo y lectura del mismo pedido tras reinicio autorizado. En EC2 comprobar sesiones TLS con la consulta de abajo y cotejar la fila del pedido con el esquema final. En CloudShell contrastar PubliclyAccessible=false, pertenencia al grupo privado y reglas efectivas.

```bash
psql -X -W -c 'SELECT usename, ssl, count(*) FROM pg_stat_activity JOIN pg_stat_ssl USING(pid) WHERE datname=current_database() GROUP BY usename,ssl'
compose restart order
bash deploy/healthcheck.sh
compose stop
compose start --wait
```

Si aparece 502, revisar compose ps y compose logs --tail 40 web gateway. Revisar nombres DNS y reiniciar gateway y web después de recrear backends. Si falla el certificado verificar DNS, reloj y CA sin desactivar verify-full. Sin métricas revisar rol, región y periodo. Con versión anterior válida y esquema compatible ejecutar bash deploy/rollback.sh y actualizar IMAGE_TAG en .env.production al valor de  .release/postgres/current. El retorno cambia imágenes, nunca restaura datos. Ante incompatibilidad detener el cambio y preparar restauración autorizada desde respaldo. Conservar .release en actualizaciones. No ejecutar down -v en producción. Revisar logs antes de compartirlos.

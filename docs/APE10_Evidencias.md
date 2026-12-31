# Guía de capturas reales

F corresponde al flujo funcional (4 puntos), A al aislamiento (2), T a topología (2) y C a consumo y costos (2). Cada criterio se valora en conjunto. MongoDB no satisface RDS. Solicitar aceptación docente. Definir DATA_ID y SG_MONGO según Operación F. Se guardaron capturas reales del catálogo, menú y pedido completado en .release/evidencias-1798737409. Las restantes requieren captura. Ejecutar en la región correcta. Ocultar cuentas, IP personal, usuarios, tokens, cookies, datos de clientes y secretos. No capturar archivos privados. Anotar hora UTC, región y etiqueta.

PC indica PowerShell. Preparar el túnel y la función dc de [Operación](APE10_Operacion.md) en SSH App. CloudShell requiere la región del laboratorio.

### Figura 1. Estructura del proyecto

PC · Criterio T

```powershell
git status -sb; git ls-files | Select-Object -First 35
```

Rama y servicios identificados. Ubica el código de los cuatro dominios.

### Figura 2. Configuración Docker de producción

PC · Criterio A

```powershell
Get-Content docker-compose.prod.mongodb.yml
```

Seis imágenes sin servicio de base local. Mostrar redes, healthchecks y puerto de loopback sin expandir secretos.

### Figura 3. Imágenes transferidas

SSH App · Criterio F

```bash
sudo docker image ls --filter reference=skydish-*:ape10-local
```

Mostrar seis imágenes y la semilla. No presentar la transferencia como una publicación en ECR.

### Figura 4. Configuración de Amazon VPC

AWS CloudShell · VPC → Your VPCs → Resource map · Criterio T

```bash
aws ec2 describe-vpcs --query "Vpcs[].[VpcId,CidrBlock]"
```

VPC y rango reales. Identifica el límite de red.

### Figura 5. Subred pública y subredes privadas

AWS CloudShell · VPC → Subnets · Criterio A

```bash
aws ec2 describe-subnets --query "Subnets[].[VpcId,SubnetId,AvailabilityZone,CidrBlock]"
```

Subred pública y privada de datos. Comprobar pertenencia y separación.

### Figura 6. Tablas de enrutamiento

AWS CloudShell · VPC → Route tables → Routes · Criterio A

```bash
aws ec2 describe-route-tables --query "RouteTables[].[Associations,Routes]"
```

Ruta por IGW solo en la pública. Relacionar asociaciones y destinos efectivos.

### Figura 7. Security Group de EC2

AWS CloudShell · EC2 → Security Groups → Inbound rules · Criterio A

```bash
aws ec2 describe-security-groups --query "SecurityGroups[].[GroupId,IpPermissions]"
```

443 y SSH restringido o SSM. Justifica la superficie pública mínima.

### Figura 8. Security Group de MongoDB

AWS CloudShell · EC2 → Security Groups → Inbound rules · Criterio A

```bash
aws ec2 describe-security-groups --query 'SecurityGroups[].[GroupId,IpPermissions[?FromPort==`27017`]]'
```

27017 solo desde SG EC2. Mostrar también ausencia de otras reglas de entrada.

### Figura 9. Instancia EC2 activa

AWS CloudShell · EC2 → Instances → Details · Criterio T

```bash
aws ec2 describe-instances --query "Reservations[].Instances[].[InstanceId,State.Name,Architecture,SubnetId]"
```

Running y arquitectura compatible. Comparar con arquitectura de las imágenes.

### Figura 10. Base de datos MongoDB privada

AWS CloudShell · EC2 → Instances → Networking y Storage · Criterio A

```bash
aws ec2 describe-instances --instance-ids "$DATA_ID" --query 'Reservations[].Instances[].[PrivateIpAddress,PublicIpAddress,SubnetId,SecurityGroups]'
aws ec2 describe-volumes --filters Name=attachment.instance-id,Values="$DATA_ID" --query 'Volumes[].[Encrypted,Size,Attachments]'
```

Sin IP pública y con EBS cifrado. Cotejar con las figuras 6 y 8.

### Figura 11. Conexión SSH a EC2

PC · Criterio F

```powershell
ssh skydish-app
```

Terminal remota y uname -m. Identificar el host sin mostrar la clave.

### Figura 12. Contenedores desplegados

EC2 Bash · Criterio F

```bash
dc ps
```

Seis servicios healthy. Mostrar estado y publicación limitada.

### Figura 13. Autenticación y TLS

PowerShell en la raíz · F

```powershell
$OutputEncoding=[Text.UTF8Encoding]::new($false)
Get-Content -Raw -Encoding UTF8 deploy/verify-ec2.sh | ssh skydish-app "cd ~/ape10 && tr -d '\r' | bash -s"
```

Mostrar cuatro lecturas autenticadas y el conteo de imágenes. No imprimir el archivo de variables.

### Figura 14. SkyDish en EC2 mediante túnel

PowerShell con el túnel activo · F

```powershell
Start-Process 'http://127.0.0.1:13000'
```

Mostrar el catálogo y menú reales. No presentarlos como acceso público sin túnel.

### Figura 15. Persistencia del pedido

PowerShell con el túnel activo · F

```powershell
Start-Process 'http://127.0.0.1:13000/pedidos'
```

Iniciar sesión con el cliente de demostración y abrir turno 1. Mostrar total 7,50 USD y entrega tras reinicio. En SSH Mongo mostrar además sudo docker port skydish-data-mongo-1 y el montaje del volumen indicado en Operación.

### Figura 16. Consumo de CPU y memoria

EC2 Bash · Criterio C

```bash
sudo docker stats --no-stream; free -h; df -h /
```

CPU, RAM y disco con unidades. Distinguir host y contenedores.

### Figura 17. Métricas de CloudWatch

EC2 Bash · CloudWatch → Metrics → All metrics → ambas EC2 · Criterio C

```bash
sudo docker stats --no-stream
```

Contrastar la muestra del host con CPUUtilization, NetworkIn y NetworkOut de ambas EC2 en consola. No atribuir docker stats a CloudWatch.

### Figura 18. Estimación de costos

PC · AWS Pricing Calculator → My estimate · Criterio C

```powershell
Get-Content docs/APE10_Costos.md
```

Tabla y estimación recalculada. Comparar 730 horas con uso real.

### Figura 19. Topología final

PC · Criterio T

```powershell
Get-Content docs/APE10_Arquitectura.md
```

Mermaid renderizado y cotejado con inventario. Seguir un pedido hasta la capa privada.

### Figura 20. Repositorio GitHub

PC · Criterio T

```powershell
git branch --show-current; git log -1 --oneline
```

Rama publicada y revisión coincidente solo tras autorización. Mostrar GitHub → Code → ape10-cordova sin datos sensibles.

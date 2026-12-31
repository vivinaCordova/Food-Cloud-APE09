# Guía de evidencias · APE 9

Abre PowerShell en la raíz del proyecto con Docker Desktop activo. Ejecuta los bloques en orden. Las imágenes y contenedores ya existen en este equipo. Para otra instalación sigue primero el [README](../README.md). Si el comando code no está en PATH, abre los archivos desde el explorador de VS Code. La figura 12 interrumpe brevemente la aplicación. Evita escrituras entre las figuras 11 y 12.

No captures archivos de entorno, pestañas Inspect o Env completas, tokens, registros crudos ni la salida de docker compose config sin filtros. Las figuras siguientes son instrucciones para tomar tus propias capturas. Registra cualquier diferencia observada.

## Figura 1. Entorno y archivos excluidos

**Vista** · Terminal de VS Code

```powershell
git status -sb
git check-ignore .env frontend/.env infra/config.env
git ls-files -- .env frontend/.env infra/config.env
docker compose version
```

**Resultado esperado** · La rama de trabajo y los tres nombres ignorados. El tercer comando no devuelve rutas.

**Descripción técnica** · Las bajas D del índice pendientes se refieren al seguimiento. Los archivos permanecen en el equipo.

## Figura 2. Construcción por etapas

**Vista** · VS Code

```powershell
code -d frontend/Dockerfile.baseline frontend/Dockerfile
```

**Resultado esperado** · La vista comparativa muestra una etapa frente a dos, COPY --from, USER, ENTRYPOINT y CMD.

**Descripción técnica** · Resalta cómo el servidor final recibe los estáticos del compilador y arranca como UID 101.

## Figura 3. Arquitectura

**Vista** · Vista previa de README.md en VS Code

```powershell
code README.md
```

**Resultado esperado** · Pulsa Ctrl+Shift+V y busca Arquitectura. Si la extensión de vista previa no interpreta Mermaid, captura el bloque de código y usa el diagrama renderizado en un visor compatible local.

**Descripción técnica** · El navegador carga la web y consulta al gateway. La tarea seed termina después de preparar la base.

## Figura 4. Validación de Compose y puertos

**Vista** · PowerShell

```powershell
docker compose config --quiet
"Salida de validacion = $LASTEXITCODE"
docker compose config --services
docker compose port web 8080
docker compose port gateway 80
```

**Resultado esperado** · Código 0, ocho nombres incluyendo seed, 127.0.0.1:3000 y 127.0.0.1:18081.

**Descripción técnica** · El puerto de escucha dentro del contenedor puede diferir del publicado.

## Figura 5. Tamaños del frontend

**Vista** · PowerShell

```powershell
$web = docker compose images -q web
$base = [long](docker image inspect skydish-web:baseline --format '{{.Size}}')
$opt = [long](docker image inspect $web --format '{{.Size}}')
'Base {0:N2} MiB | Multi-stage {1:N2} MiB | Ahorro {2:N2} MiB ({3:P2})' -f ($base/1MB), ($opt/1MB), (($base-$opt)/1MB), (1-$opt/$base)
'Ahorro con cifras publicadas = {0:N2} MiB' -f ([math]::Round($base/1MB,2)-[math]::Round($opt/1MB,2))
```

**Resultado esperado** · 2304,79 y 91,72 MiB. Reducción del 96,02 %. Ahorro de 2213,06 MiB desde bytes y 2213,07 MiB desde las cifras publicadas.

**Descripción técnica** · El cálculo usa únicamente las imágenes web. Las etiquetas base, la plataforma y la configuración pueden cambiar los resultados de nuevas compilaciones.

## Figura 6. Estado del proyecto

**Vista** · Docker Desktop → Containers

```powershell
docker compose ps -a --format "{{.Service}} {{.Status}}"
```

**Resultado esperado** · Expande food-cloud-ape9. Captura los siete contenedores activos con sus puertos y seed detenido con salida 0. Confirma healthy en terminal.

**Descripción técnica** · El proceso de inicialización finaliza por diseño. Mantén cerrados los detalles de variables.

## Figura 7. Red interna

**Vista** · PowerShell

```powershell
$red = docker inspect (docker compose ps -q web) --format '{{range $n, $v := .NetworkSettings.Networks}}{{$n}}{{end}}'
docker network inspect $red --format '{{.Name}} {{.Driver}} {{range .Containers}}{{println .Name .IPv4Address}}{{end}}'
```

**Resultado esperado** · Red food-cloud-ape9_skydish, driver bridge y siete nombres con IP.

**Descripción técnica** · Las direcciones son dinámicas. Las llamadas utilizan nombres DNS de servicio.

## Figura 8. Volúmenes y destinos

**Vista** · Docker Desktop → Volumes y terminal

```powershell
docker volume inspect food-cloud-ape9_mongo-data food-cloud-ape9_restaurant-uploads --format '{{.Name}} {{.Driver}}'
docker inspect (docker compose ps -q mongo) (docker compose ps -q restaurant) --format '{{range .Mounts}}{{.Name}} {{.Destination}}{{println}}{{end}}'
```

**Resultado esperado** · Filtra por food-cloud-ape9. Deben verse mongo-data en /data/db y restaurant-uploads en /app/restaurant-service/uploads. Puede aparecer además un volumen anónimo en /data/configdb.

**Descripción técnica** · Los dos volúmenes nombrados conservan datos e imágenes fuera de la capa de escritura de cada contenedor.

## Figura 9. Ejecución y entorno

**Vista** · PowerShell

```powershell
docker compose exec -T web id
docker compose exec -T web nginx -t
foreach($s in 'auth','restaurant','order','payment'){
  Write-Output $s
  docker compose exec -T $s node -e "for(const k of ['PORT','MONGO_URI','JWT_SECRET','INTERNAL_API_KEY'])console.log(k,Boolean(process.env[k]))"}
```

**Resultado esperado** · UID 101, configuración válida y cuatro indicadores true por API.

**Descripción técnica** · Se comprueba la presencia de las variables sin imprimir sus contenidos.

## Figura 10. Comunicación entre servicios

**Vista** · PowerShell

```powershell
docker compose exec -T payment node -e "fetch(process.env.ORDER_URL+'/health').then(r=>console.log('payment -> order',r.status))"
docker compose exec -T order node -e "fetch(process.env.RESTAURANT_URL+'/health').then(r=>console.log('order -> restaurant',r.status))"
```

**Resultado esperado** · payment → order 200 y order → restaurant 200.

**Descripción técnica** · Las dos consultas de salud se originan dentro de los contenedores y usan las URL internas. No generan pedidos ni cobros.

## Figura 11. Estado inicial de MongoDB

**Vista** · PowerShell

```powershell
docker compose exec -T mongo mongosh skydish --quiet --eval 'print(db.runCommand({dbHash:1}).md5);db.getCollectionNames().sort().forEach(c=>print(c,db[c].countDocuments()))'
```

**Resultado esperado** · Una huella y recuentos por colección. En la validación había 3 locales, 15 platos y 5 usuarios.

**Descripción técnica** · Anota la huella de tu sesión. No muestres documentos, identificadores ni contraseñas.

## Figura 12. Persistencia después del reinicio

**Vista** · La misma terminal

```powershell
docker compose restart mongo auth restaurant order payment gateway web
docker compose ps -a --format "{{.Service}} {{.Status}}"
docker compose exec -T mongo mongosh skydish --quiet --eval 'print(db.runCommand({dbHash:1}).md5);db.getCollectionNames().sort().forEach(c=>print(c,db[c].countDocuments()))'
```

**Resultado esperado** · Espera a que los siete aparezcan healthy. Si alguno sigue en starting, repite solo las dos últimas líneas. La huella y los conteos deben coincidir con la figura 11 si no hubo escrituras.

**Descripción técnica** · No se incluye seed en el reinicio. Compara los dos estados antes de concluir que los datos permanecieron.

## Figura 13. Revisión de registros

**Vista** · PowerShell

```powershell
foreach($s in 'web','gateway','auth','restaurant','order','payment','mongo','seed'){
  $l=@(docker compose logs --no-color --tail 100 $s)
  "$s lineas=$($l.Count) alertas=$(@($l | Select-String -Pattern 'fatal|exception|\berror\b|\[emerg\]|\[crit\]').Count)"
}
docker compose logs seed | Select-String 'Seed completado'
```

**Resultado esperado** · Una fila por servicio, con el tamaño de la muestra y el número de coincidencias. En la ejecución revisada hubo cero alertas y seed informó 5 usuarios, 3 locales y 15 platos.

**Descripción técnica** · El filtro cuenta líneas con fatal, exception, error, emerg o crit. Si aparecen incidencias, revísalas en privado antes de informar.

## Figura 14. Rutas públicas de salud

**Vista** · PowerShell

```powershell
foreach($u in '3000/','18081/health','18081/auth/health','18081/order/health','18081/restaurant/health','18081/payment/health'){
  curl.exe -s -o NUL -w "$u %{http_code}\n" "http://localhost:$u"
}
```

**Resultado esperado** · HTTP 200 para la web, gateway y las cuatro rutas reenviadas.

**Descripción técnica** · Comprueba el acceso desde Windows y el enrutamiento por prefijos de Nginx.

## Figura 15. Interfaz de SkyDish

**Vista** · Navegador

```powershell
Start-Process http://localhost:3000
```

**Resultado esperado** · Captura la interfaz cargada con la dirección visible, preferiblemente en una ventana sin sesión iniciada.

**Descripción técnica** · La interfaz se sirve desde Nginx en el puerto publicado 3000. Evita mostrar autocompletado o datos personales.

## Elaboración del PDF

1. Crea un documento en Word o LibreOffice Writer con portada, autor, asignatura, unidad, fecha y objetivo.
2. Resume la arquitectura y el método de construcción a partir de [APE9.md](APE9.md). Incluye la tabla del frontend, la fórmula y el efecto del redondeo.
3. Inserta tus capturas en orden. Escribe el número y el título debajo de cada imagen y adapta la descripción a lo que observaste. Recorta datos personales antes de insertar. Mantén legibles las salidas.
4. Incorpora la [comparativa y los cuatro principios](APE9_Analisis.md), las limitaciones, la revisión de la rúbrica y tus conclusiones. Distingue las pruebas realizadas de las pendientes.
5. En Word usa Archivo → Guardar como → PDF. En Writer usa Archivo → Exportar como → Exportar como PDF. Guarda el informe en Documentos con el nombre APE9_SkyDish.pdf. Comprueba las páginas y los márgenes con este comando.

```powershell
Start-Process (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'APE9_SkyDish.pdf')
```

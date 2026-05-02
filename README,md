# 🔐 Password Cracking — Escenario Tectonic

Guía completa para desplegar, testear y operar el escenario de **Password Cracking** sobre la plataforma Tectonic con Docker y monitoreo Elastic Stack.

---

## 📋 Tabla de contenidos

1. [Descripción del escenario](#descripción-del-escenario)
2. [Requisitos previos](#requisitos-previos)
3. [Estructura del proyecto](#estructura-del-proyecto)
4. [Configuración inicial](#configuración-inicial)
5. [Ejecución del test completo (automatizado)](#ejecución-del-test-completo-automatizado)
6. [Ejecución paso a paso (manual)](#ejecución-paso-a-paso-manual)
7. [Referencia de comandos](#referencia-de-comandos)

---

## Descripción del escenario

El escenario simula una **red interna de empresa** compuesta por dos máquinas:

| Máquina    | Rol                                              | IP         |
|------------|--------------------------------------------------|------------|
| `attacker` | Máquina comprometida con herramientas de ataque  | 10.0.1.4   |
| `victim`   | Estación de trabajo objetivo del ataque          | 10.0.1.5   |

**Objetivo del participante:** obtener acceso SSH a la víctima y leer el archivo `flag.txt` en el home del usuario comprometido.

**Herramientas disponibles en el atacante:**

- `nmap` — reconocimiento de red
- `hydra` — fuerza bruta FTP/SSH
- `john` (John the Ripper) — cracking de hashes
- `ftp` — cliente FTP

**Servicios expuestos por la víctima:**

- Puerto 21 — FTP (vsftpd, mal configurado, sin chroot)
- Puerto 22 — SSH (autenticación por contraseña habilitada)

---

## Requisitos previos

Antes de comenzar, asegúrate de tener instalado en tu máquina:

```bash
# Verificar Docker
docker --version        # >= 20.x

# Verificar Python
python3 --version       # >= 3.10

# Verificar que Docker está corriendo
docker ps
```

También necesitas:

- Claves SSH generadas en `~/.ssh/id_ed25519` y `~/.ssh/id_ed25519.pub`
- Al menos **12 GB de RAM disponible** (Elastic consume ~8 GB solo)
- Al menos **30 GB de espacio en disco** libre

```bash
# Verificar RAM disponible
free -h

# Verificar espacio en disco
df -h .
```

---

## Estructura del proyecto

```
.
├── tectonic.local.ini                  # Configuración local de Tectonic
├── requirements.txt                    # Dependencias Python (incluye tectonic)
├── test/
│   └── run_test.sh                     # Script de test automatizado completo
│   └── test-cruzado.sh                 # Test de validación del escenario
├── scenarios/
│   └── password_cracking.yml           # Lab edition: parámetros de este despliegue
└── examples/
    └── password_cracking/
        ├── description.yml             # Definición del escenario (máquinas, red, servicios)
        ├── employees.html              # Página web con empleados (recurso del escenario)
        ├── ansible/
        │   ├── base_config.yml         # Playbook: configuración base (con internet)
        │   ├── after_clone.yml         # Playbook: configuración por instancia (sin internet)
        │   └── parameters/
        │       ├── ftp_users.ndjson    # Usuarios FTP posibles (parametrización aleatoria)
        │       ├── shell_users.ndjson  # Usuarios SSH posibles
        │       └── flags.ndjson        # Flags posibles para cada instancia
        └── elastic/
            └── endpoint/
                └── kibana/
                    └── security_rules/
                        └── rules_export.ndjson  # Reglas SIEM pre-configuradas
```

---

## Configuración inicial

### 1. Clonar y ubicarse en el proyecto

```bash
cd /ruta/a/TectonicUIDE
```

### 2. Revisar `tectonic.local.ini`

Verifica que estos valores sean correctos para tu entorno:

```ini
[config]
platform = docker
lab_repo_uri = /home/tu-usuario/ruta/a/scenarios  # ← ajustar

[config]
ssh_public_key_file = ~/.ssh/id_ed25519.pub        # ← debe existir

[elastic]
version = 9.1.0
external_port = 5601                               # ← puerto de Kibana
```

### 3. Revisar `scenarios/password_cracking.yml`

Confirma que Elastic esté habilitado:

```yaml
elastic_settings:
  enable: yes    # ← debe ser "yes"

caldera_settings:
  enable: no

guacamole_settings:
  enable: no

moodle_settings:
  enable: no
```

### 4. Revisar `requirements.txt`

Debe contener el paquete `tectonic`. Si no tienes este archivo, créalo:

```bash
echo "tectonic" > requirements.txt
```

---

## Ejecución del test completo (automatizado)

El script `test/run_test.sh` ejecuta **todo el flujo de forma automática**:
gestión del entorno, despliegue, test y limpieza final.

### Ejecutar

```bash
chmod +x test/run_test.sh
./test/run_test.sh
```

### ¿Qué hace internamente?

```
1. Verifica o crea ~/.tectonic (venv con tectonic instalado)
2. Valida que existan tectonic.local.ini, el escenario y el test
3. Verifica imágenes Docker (elastic, bastion_host)
   └── Si faltan → ejecuta create-images automáticamente
4. Destruye cualquier despliegue previo (destroy)
5. Despliega el escenario (deploy)
6. Ejecuta test/test-cruzado.sh
7. Destruye la infraestructura al finalizar (incluso si hay error)
8. Guarda un log con timestamp: tectonic_test_YYYYMMDD_HHMMSS.log
```

### Salida esperada exitosa

```
[05:10:01] 🐍 Verificando entorno Tectonic (~/.tectonic)...
[05:10:01] Entorno ~/.tectonic ya existe, activando...
[05:10:01] ✅ Tectonic listo: /home/user/.tectonic/bin/tectonic
[05:10:01] 🔍 Validando archivos del proyecto...
[05:10:01] ✅ Archivos del proyecto validados
[05:10:01] 🐳 Verificando imágenes Docker...
[05:10:01] Todas las imágenes Docker están presentes
[05:10:01] 🚀 Iniciando flujo Tectonic...
...
[05:35:22] ✅ Test completado correctamente
[05:35:40] ✅ Infraestructura destruida
[05:35:40] ✅ 🏁 Proceso finalizado correctamente. Log: tectonic_test_20260502_051001.log
```

> ⚠️ **Primera ejecución:** el paso `create-images` puede tardar entre **15 y 30 minutos** porque descarga y construye las imágenes de Elastic, Ubuntu y las máquinas del escenario.

---

## Ejecución paso a paso (manual)

Para mayor control, puedes ejecutar cada paso individualmente.

### Paso 0 — Activar el entorno Tectonic

Siempre debes hacer esto antes de cualquier comando tectonic:

```bash
source ~/.tectonic/bin/activate

# Verificar que funciona
tectonic --version
```

### Paso 1 — Crear imágenes base

Solo necesario la primera vez, o cuando cambies la configuración de `elastic_settings`.

```bash
tectonic -c ./tectonic.local.ini ./scenarios/password_cracking.yml create-images
```

Responde `y` cuando pregunte. Este paso:

- Construye la imagen base de cada máquina (attacker, victim)
- Construye la imagen de Elastic Stack
- Construye la imagen de bastion_host

Verificar que las imágenes quedaron creadas:

```bash
docker images | grep -E "elastic|bastion|attacker|victim"
```

### Paso 2 — Destruir despliegue previo (si existe)

```bash
tectonic -c ./tectonic.local.ini ./scenarios/password_cracking.yml destroy
```

Responde `y`. Es seguro correrlo aunque no haya nada desplegado.

### Paso 3 — Desplegar el escenario

```bash
tectonic -c ./tectonic.local.ini ./scenarios/password_cracking.yml deploy
```

Responde `y`. Este paso:

- Levanta los contenedores Docker (attacker, victim, elastic, bastion)
- Ejecuta los playbooks Ansible de configuración
- Crea los usuarios, instala la flag, configura FTP/SSH
- Importa las reglas de detección en Kibana

### Paso 4 — Ejecutar el test manualmente

```bash
chmod +x ./test/test-cruzado.sh
./test/test-cruzado.sh
```

### Paso 5 — Destruir al terminar

```bash
tectonic -c ./tectonic.local.ini ./scenarios/password_cracking.yml destroy
```

---

## Referencia de comandos

```bash
# Activar entorno tectonic
source ~/.tectonic/bin/activate

# Construir imágenes (solo primera vez o al cambiar config)
tectonic -c ./tectonic.local.ini ./scenarios/password_cracking.yml create-images

# Destruir despliegue actual
tectonic -c ./tectonic.local.ini ./scenarios/password_cracking.yml destroy

# Desplegar escenario
tectonic -c ./tectonic.local.ini ./scenarios/password_cracking.yml deploy

# Ejecutar test completo automatizado
./test/run_test.sh

# Ver imágenes Docker disponibles
docker images | grep -E "elastic|bastion|attacker|victim|tectonic"

# Ver contenedores activos del escenario
docker ps | grep -E "elastic|attacker|victim|bastion"

# Ver logs de un contenedor
docker logs <container_name> --tail 100 -f

# Limpiar todo Docker (⚠️ elimina TODAS las imágenes y contenedores)
docker system prune -a --volumes
```

# syntax=docker/dockerfile:1
#
# Entorno reproducible de la suite de verificación (`R6-36`, rec. #13 del
# informe de 2026-11-02).
#
# Qué es: una forma de correr *los mismos bytes* que corre CI en una máquina que
# no es la del autor. Instala las dos dependencias por hash
# (`verification/requirements.lock`, `R6-13`/`R6-31`), copia el árbol y ejecuta
# el gate sellado. No sustituye al gate, no re-ancla nada y no añade checks: es
# el mismo comando, otro entorno.
#
# Imagen base fijada por digest, no por tag: `python:3.10-slim-bookworm` es un
# tag móvil (se mueve con cada parche de Debian), y un contenedor que dice
# "reproducible" no puede empezar por un `latest` con nombre bonito.
#   docker image inspect python:3.10-slim-bookworm --format '{{index .RepoDigests 0}}'
#   -> sha256:5be5aaecb962a41567bc8041f1e9e3432cb085b037fe057f9a562630b2e4b370
FROM python:3.10-slim-bookworm@sha256:5be5aaecb962a41567bc8041f1e9e3432cb085b037fe057f9a562630b2e4b370

# git no es opcional: G10 comprueba que el commit anclado es ancestro del HEAD
# (`git merge-base --is-ancestor`) y G11 re-deriva el ancla con `fase0_anchor.sh`.
# Sin `.git` en la imagen, G10 no puede responder — y un gate que no puede
# responder no debe poder decir PASS.
RUN apt-get update \
 && apt-get install -y --no-install-recommends git ca-certificates \
 && rm -rf /var/lib/apt/lists/*

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /opt/diamond-framework

# El lock primero, solo: la capa de dependencias se cachea y no se invalida cada
# vez que cambia un script de `verification/`.
COPY verification/requirements.lock /tmp/requirements.lock
RUN pip install --no-cache-dir --require-hashes -r /tmp/requirements.lock

COPY . /opt/diamond-framework

# Mismo comando que el workflow sellado. Sin envoltorio que lo ablande: si el
# gate falla, el contenedor sale distinto de cero.
CMD ["bash", "verification/audit-gate.sh"]

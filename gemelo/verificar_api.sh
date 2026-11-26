#!/bin/bash
# verificar_api.sh - Verifica todos los endpoints con todos los escenarios

echo "=== Iniciando servidor en segundo plano ==="
swipl servidor.pl > /dev/null 2>&1 &
PID=$!
sleep 4

ESCENARIOS="s0_normal s1a s1b s2 s3 s4a s4b s4c s5"
ENDPOINTS=(
    "/api/estado"
    "/api/demanda"
    "/api/que_falta?entidad=ventana"
    "/api/hipotesis?motor=compresor&retraso=600"
    "/api/situaciones"
    "/api/caida?piso=piso1"
    "/api/reparto"
)

echo "Escenario       | estado | demanda | que_falta | hipotesis | situaciones | caida | reparto"
echo "----------------|--------|---------|-----------|-----------|-------------|-------|--------"

for ESC in $ESCENARIOS; do
    # Cambiar escenario
    curl -s "http://localhost:8080/api/escenario?nombre=$ESC" > /dev/null
    sleep 0.2
    
    printf "%-15s |" "$ESC"
    
    for EP in "${ENDPOINTS[@]}"; do
        CODE=$(curl -s -o /dev/null -w "%{http_code}" "http://localhost:8080$EP")
        printf " %6s |" "$CODE"
    done
    echo
done

echo -e "\n=== Deteniendo servidor ==="
kill $PID 2>/dev/null
echo "Verificación completada"

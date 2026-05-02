#!/bin/bash
G='\033[0;32m'
R='\033[0;31m'
NC='\033[0m'

test_ping() {
    docker exec $1 ping -c 1 $2 > /dev/null 2>&1
    if [ $? -eq 0 ]; then
        echo -e "$1 -> $2: ${G}CONECTADO ✔${NC}"
    else
        echo -e "$1 -> $2: ${R}FALLO ✘${NC}"
    fi
}

echo "Analizando comunicación del Cyber Range..."
test_ping "tectonicuide-passwordcracking2024-1-attacker" "10.0.1.5"
test_ping "tectonicuide-passwordcracking2024-1-victim" "10.0.1.4"

echo -e "\nIdentidad de los nodos:"
echo -n "Atacante: " && docker exec tectonicuide-passwordcracking2024-1-attacker hostname -I
echo -n "Víctima:  " && docker exec tectonicuide-passwordcracking2024-1-victim hostname -I

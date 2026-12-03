
#!/bin/bash

# ==========================================
# PROJET SYSDASH
# Tableau de bord systeme
# ==========================================

# Codes de retour :
#   0   = execution normale (quitter, --help)
#   1   = option inconnue
#   130 = interruption Ctrl+C (SIGINT)
#   143 = arret par SIGTERM

# Gestion de l'option --help
if [[ "$1" == "--help" ]]; then
    echo "===================================="
    echo "          AIDE - SYSDASH"
    echo "===================================="
    echo "Utilisation : ./sysdash.sh [--help]"
    echo ""
    echo "Menu interactif :"
    echo "1 : Surveillance du systeme"
    echo "2 : Analyse des logs"
    echo "3 : Audit des permissions"
    echo "4 : Quitter"
    exit 0
fi
# Gestion des arguments invalides
if [[ $# -gt 0 ]]; then
    echo "Erreur : option inconnue '$1'." >&2
    echo "Utilisez ./sysdash.sh --help pour afficher l'aide." >&2
    exit 1
fi
# ==========================================
# 1. CALCUL DE L'UTILISATION DU CPU
# ==========================================

calcul_cpu() {

    read cpu user nice system idle iowait irq softirq steal rest < /proc/stat

    total1=$((user + nice + system + idle + iowait + irq + softirq + steal))
    idle1=$((idle + iowait))

    sleep 1

    read cpu user nice system idle iowait irq softirq steal rest < /proc/stat

    total2=$((user + nice + system + idle + iowait + irq + softirq + steal))
    idle2=$((idle + iowait))

    total_diff=$((total2 - total1))
    idle_diff=$((idle2 - idle1))

    if (( total_diff > 0 )); then
        cpu_usage=$(( (100 * (total_diff - idle_diff)) / total_diff ))
    else
        cpu_usage=0
    fi

    echo "Utilisation CPU : ${cpu_usage}%"
}

# ==========================================
# 2. SURVEILLANCE DU SYSTEME
# ==========================================

moniteur_systeme() {

    clear

    echo "===================================="
    echo "       MONITEUR SYSTEME"
    echo "===================================="

    echo ""
    echo "---- PROCESSEUR (CPU) ----"

    grep -m 1 "model name" /proc/cpuinfo
    calcul_cpu

    echo ""
    echo "---- MEMOIRE RAM ----"

    awk '
    /MemTotal/ {
        printf "Memoire totale : %.2f MB\n", $2/1024
    }
    /MemAvailable/ {
        printf "Memoire disponible : %.2f MB\n", $2/1024
    }
    ' /proc/meminfo

    echo ""
    echo "---- CHARGE DU SYSTEME ----"

    cat /proc/loadavg

    echo ""
    echo "---- PROCESSUS EN COURS ----"

    ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -n 11

    echo ""
    read -p "Appuyez sur Entree pour revenir au menu..."
}

# ==========================================
# 3. ANALYSE DES LOGS
# ==========================================

analyse_logs() {

    clear

    echo "===================================="
    echo "          ANALYSE DES LOGS"
    echo "===================================="

    echo ""
    echo "1. Afficher les erreurs"
    echo "2. Afficher les avertissements"
    echo "3. Afficher les dernieres lignes"
    echo "4. Rechercher un mot"
    echo "5. Retour au menu"

    echo ""
    read -p "Votre choix : " choix_log

    # Recherche dans les journaux systeme
    if [[ -f /var/log/syslog ]]; then
        fichier="/var/log/syslog"
    elif [[ -f /var/log/messages ]]; then
        fichier="/var/log/messages"
    else
        fichier=""
    fi

    case $choix_log in

        1)
            echo ""
            echo "---- ERREURS ----"

            if [[ -n "$fichier" && -r "$fichier" ]]; then
                resultat=$(grep -iE "error|fail|critical" "$fichier" | tail -n 20)

                if [[ -n "$resultat" ]]; then
                    echo "$resultat"
                else
                    echo "Aucune erreur trouvee dans les logs."
                fi
            else
                echo "Fichier de logs indisponible ou non lisible."
            fi            
            ;;

        2)
            echo ""
            echo "---- AVERTISSEMENTS ----"

            if [[ -n "$fichier" && -r "$fichier" ]]; then
                grep -iE "warning|warn" "$fichier" | tail -n 20
            else
                echo "Fichier de logs indisponible ou non lisible."
            fi
            ;;

        3)
            echo ""
            echo "---- DERNIERES LIGNES ----"

            if [[ -n "$fichier" && -r "$fichier" ]]; then
                tail -n 20 "$fichier"
            else
                echo "Fichier de logs indisponible ou non lisible."
            fi
            ;;

        4)
            read -p "Mot a rechercher : " mot

            if [[ -z "$mot" ]]; then
                echo "Le mot recherche ne doit pas etre vide."
            elif [[ -n "$fichier" && -r "$fichier" ]]; then
                grep -in -- "$mot" "$fichier" | tail -n 20
            else
                echo "Fichier de logs indisponible ou non lisible."
            fi
            ;;

        5)
            return 0
            ;;

        *)
            echo "Choix invalide !"
            ;;
    esac

    echo ""
    read -p "Appuyez sur Entree pour continuer..."
}

# ==========================================
# 4. AUDIT DES PERMISSIONS
# ==========================================

audit_permissions() {

    clear

    echo "===================================="
    echo "       AUDIT DES PERMISSIONS"
    echo "===================================="

    echo ""
    echo "1. Afficher les permissions d'un dossier"
    echo "2. Rechercher les fichiers accessibles en ecriture par tous"
    echo "3. Afficher les fichiers executables"
    echo "4. Retour au menu"

    echo ""
    read -p "Votre choix : " choix_perm

    case $choix_perm in

        1)
            read -p "Chemin du dossier : " dossier

            if [[ -d "$dossier" ]]; then
                echo ""
                echo "---- PERMISSIONS ----"
                ls -l "$dossier"
            else
                echo "Dossier inexistant !"
            fi
            ;;

        2)
            read -p "Dossier a analyser : " dossier

            if [[ -d "$dossier" ]]; then
                echo ""
                echo "---- FICHIERS ACCESSIBLES EN ECRITURE PAR TOUS ----"

                find "$dossier" -type f -perm -0002 -print 2>/dev/null

                echo ""
                echo "Analyse terminee."
            else
                echo "Dossier inexistant !"
            fi
            ;;

        3)
            read -p "Dossier a analyser : " dossier

            if [[ -d "$dossier" ]]; then
                echo ""
                echo "---- FICHIERS EXECUTABLES ----"

                find "$dossier" -type f -executable -print 2>/dev/null
            else
                echo "Dossier inexistant !"
            fi
            ;;

        4)
            return 0
            ;;

        *)
            echo "Choix invalide !"
            ;;
    esac

    echo ""
    read -p "Appuyez sur Entree pour continuer..."
}

# ==========================================
# ==========================================
# 5. MENU PRINCIPAL
# ==========================================
# Sortie propre sur Ctrl+C ou arret du processus

trap 'echo; echo "Arret de SYSDASH. Au revoir !"; exit 130' INT
trap 'exit 143' TERM

while true
do
    clear

    echo "===================================="
    echo "              SYSDASH"
    echo "       TABLEAU DE BORD SYSTEME"
    echo "===================================="

    echo ""
    echo "1. Surveillance du systeme"
    echo "2. Analyse des logs"
    echo "3. Audit des permissions"
    echo "4. Quitter"
    echo ""

    if ! read -r -p "Votre choix : " choix; then
        echo ""
        echo "Fin de la saisie. Fermeture de SYSDASH."
        exit 0
    fi

    case "$choix" in
        1)
            moniteur_systeme
            ;;
        2)
            analyse_logs
            ;;
        3)
            audit_permissions
            ;;
        4)
            echo ""
            echo "Merci d'avoir utilise SYSDASH !"
            exit 0
            ;;
        *)
            echo ""
            echo "Choix invalide !"
            read -r -p "Appuyez sur Entree pour recommencer..." || exit 0
            ;;
    esac
done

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

    if [[ ! -r /proc/stat ]]; then
        echo "Informations CPU indisponibles."
        return 1
    fi
    if ! read -r cpu user nice system idle iowait irq softirq steal rest < /proc/stat; then
       echo "Erreur lors de la lecture des informations CPU."
       return 1
    fi

    total1=$((user + nice + system + idle + iowait + irq + softirq + steal))
    idle1=$((idle + iowait))

    if command -v sleep >/dev/null 2>&1; then
        sleep 1
    else
        echo "Commande sleep indisponible."
        return 1
    fi

    if ! read -r cpu user nice system idle iowait irq softirq steal rest < /proc/stat; then
       echo "Erreur lors de la deuxième lecture des informations CPU."
       return 1
    fi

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
# 2. MONITEUR SYSTEME
# ==========================================

moniteur_systeme() {

    local tri touche

    tri=""

    echo "Choisissez le type de tri :"
    echo "1. Trier par CPU"
    echo "2. Trier par RAM"

    while [[ "$tri" != "1" && "$tri" != "2" ]]; do
        read -r -p "Votre choix (1 ou 2) : " tri
    done

    while true
    do
    if command -v clear >/dev/null 2>&1; then
        clear
    else
        echo "Commande clear indisponible."
    fi

        echo "===================================="
        echo "       MONITEUR SYSTEME"
        echo "===================================="

        echo ""
        echo "---- PROCESSEUR (CPU) ----"

        if [[ -r /proc/cpuinfo ]]; then
            if command -v grep >/dev/null 2>&1; then
               grep -m 1 "model name" /proc/cpuinfo
            else
               echo "Commande grep indisponible."
            fi
            if ! calcul_cpu; then
                 echo "Utilisation CPU indisponible."
            fi
        else
            echo "Informations CPU indisponibles."
        fi
        echo ""
        echo "---- MEMOIRE RAM ----"

        if [[ -r /proc/meminfo ]]; then

            if command -v awk >/dev/null 2>&1; then
                if ! total=$(awk '/MemTotal/ {print $2}' /proc/meminfo) ||
                   ! available=$(awk '/MemAvailable/ {print $2}' /proc/meminfo); then
                   echo "Erreur lors de la lecture des informations RAM."
                   total=""
                   available=""
                fi
            else
                echo "Commande awk indisponible."
                total=""
                available=""
            fi

            if [[ "$total" =~ ^[0-9]+$ && "$available" =~ ^[0-9]+$ ]] && (( total > 0 )); then

                used=$((total - available))
                ram_percent=$((used * 100 / total))

                echo "RAM totale : $((total / 1024)) MB"
                echo "RAM utilisee : $((used / 1024)) MB"
                echo "RAM disponible : $((available / 1024)) MB"
                echo "Pourcentage RAM utilisee : ${ram_percent}%"

            else
                echo "Informations RAM invalides."
            fi

        else
            echo "Fichier meminfo inaccessible."
        fi

        echo ""
        echo "---- LOAD AVERAGE ----"

        if [[ -r /proc/loadavg ]]; then
            if command -v cat >/dev/null 2>&1; then
                if ! cat /proc/loadavg; then
                    echo "Erreur lors de la lecture du Load Average."
                fi
            else
                echo "Commande cat indisponible."
            fi
        else
            echo "Charge systeme indisponible."
        fi

        echo ""
        echo "---- PROCESSUS ACTIFS ----"

        if command -v ps >/dev/null 2>&1; then
             if ! command -v head >/dev/null 2>&1; then
                 echo "Commande head indisponible."
             else

                 if [[ "$tri" == "1" ]]; then
                     echo "Tri par CPU :"
                     ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -n 6
                     statuts=("${PIPESTATUS[@]}")                 
                 else
                     echo "Tri par RAM :"
                     ps -eo pid,comm,%cpu,%mem --sort=-%mem | head -n 6
                     statuts=("${PIPESTATUS[@]}")                 
                 fi

                 if (( statuts[0] != 0 || statuts[1] != 0 )); then
                     echo "Erreur : impossible d'afficher les processus actifs."
                 fi

            fi
        else
            echo "Commande ps indisponible."
        fi

        echo ""
        echo "==================================="
        echo "Actualisation toutes les 2 secondes"
        echo "Appuyez sur q pour revenir au menu"

        touche=""
        read -r -t 1 -n 1 touche

        if [[ "$touche" == "q" || "$touche" == "Q" ]]; then
            break
        fi

    done
}

# ==========================================
# 3. ANALYSE DES LOGS
# ==========================================

analyse_logs() {

    # Verification des commandes necessaires
    for cmd in clear grep tail; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            echo "Erreur : la commande $cmd est indisponible."
            return 1
        fi
    done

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
                grep -iE "error|fail|critical" "$fichier" | tail -n 20
                statuts=("${PIPESTATUS[@]}")

                if (( statuts[1] != 0 )); then
                    echo "Erreur : impossible de lire les resultats avec tail."
                elif (( statuts[0] > 1 )); then
                    echo "Erreur : probleme lors de la recherche dans les logs."
                elif (( statuts[0] == 1 )); then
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
                statuts=("${PIPESTATUS[@]}")

                if (( statuts[1] != 0 )); then
                    echo "Erreur : impossible de lire les resultats avec tail."
                elif (( statuts[0] > 1 )); then
                    echo "Erreur : probleme lors de la recherche dans les logs."
                elif (( statuts[0] == 1 )); then
                    echo "Aucun avertissement trouve dans les logs."
                fi
            else
               echo "Fichier de logs indisponible ou non lisible."
            fi
            ;;

        3)
            echo ""
            echo "---- DERNIERES LIGNES ----"

            if [[ -n "$fichier" && -r "$fichier" ]]; then
                if ! tail -n 20 "$fichier"; then
                    echo "Erreur : impossible de lire les dernieres lignes du fichier."
                fi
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
                statuts=("${PIPESTATUS[@]}")

                if (( statuts[1] != 0 )); then
                    echo "Erreur : impossible de lire les resultats avec tail."
                elif (( statuts[0] > 1 )); then
                    echo "Erreur : probleme lors de la recherche dans les logs."
                elif (( statuts[0] == 1 )); then
                    echo "Aucun resultat trouve pour ce mot."
                fi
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

    # Verification des commandes necessaires
    for cmd in clear ls find; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            echo "Erreur : la commande $cmd est indisponible."
            return 1
        fi
    done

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

                if ! ls -l "$dossier"; then
                    echo "Erreur : impossible d'afficher les permissions de ce dossier."
                fi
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
                statut=$?

                echo ""

                if (( statut == 0 )); then
                     echo "Analyse terminee."
                else
                     echo "Attention : analyse incomplete, certains dossiers sont inaccessibles."
                fi
            else
                echo "Dossier inexistant !"
            fi
            ;;

        3)
            read -p "Dossier a analyser : " dossier

            if [[ -d "$dossier" ]]; then
                echo ""
                echo "---- FICHIERS EXECUTABLES ----"

                if find -L "$dossier" -type f -executable -print 2>/dev/null; then
                    echo ""
                    echo "Analyse terminee."
                else
                    echo "Erreur : impossible de rechercher les fichiers executables."
                fi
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


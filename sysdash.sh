
#!/bin/bash

# ==========================================
# PROJET SYSDASH
# Tableau de bord systeme
# ==========================================

# Gestion de l'aide
if [[ "$1" == "--help" ]]; then
    echo "===================================="
    echo "          AIDE - SYSDASH"
    echo "===================================="
    echo "Utilisation : ./sysdash.sh [option]"
    echo ""
    echo "Options disponibles :"
    echo "1 : Surveillance du systeme"
    echo "2 : Analyse des logs"
    echo "3 : Audit des permissions"
    echo "4 : Quitter"
    exit 0
fi

# Gestion des arguments invalides
if [[ $# -gt 0 ]]; then
    echo "Erreur : option inconnue '$1'."
    echo "Utilisez ./sysdash.sh --help pour afficher l'aide."
    exit 1
fi

# ==========================================
# MENU PRINCIPAL
# ==========================================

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
            if declare -F moniteur_systeme > /dev/null; then
                moniteur_systeme
            else
                echo "Module de surveillance non disponible."
            fi
            ;;
        2)
            if declare -F analyse_logs > /dev/null; then
                analyse_logs
            else
                echo "Module logs non disponible."
            fi
            ;;
        3)
            if declare -F audit_permissions > /dev/null; then
                audit_permissions
            else
                echo "Module audit non disponible."
            fi
            ;;
        4)
            echo "Merci d'avoir utilise SYSDASH !"
            exit 0
            ;;
        *)
            echo "Erreur : choix invalide !"
            ;;
    esac

    echo ""
    read -r -p "Appuyez sur Entree pour revenir au menu..." || exit 0
done


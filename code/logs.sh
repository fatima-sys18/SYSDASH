
#!/bin/bash

# ==========================================
# SYSDASH - Module d'analyse des logs
# Responsable : Membre 3
# ==========================================


analyse_logs() {
    local choix

    while true; do
        echo ""
        echo "================================"
        echo "       ANALYSE DES LOGS"
        echo "================================"
        echo "1. Top IP"
        echo "2. Erreurs HTTP 404"
        echo "3. Echecs d'authentification"
        echo "4. Retour au menu principal"
        echo "================================"

        read -r -p "Votre choix : " choix || return 1

        case "$choix" in
            1)
                top_ip
                ;;
            2)
                erreurs_404
                ;;
            3)
                echecs_auth
                ;;
            4)
                return 0
                ;;
            *)
                echo "Erreur : choix invalide."
                ;;
        esac

        read -r -p "Appuyez sur Entree pour continuer..." _
    done
}


# Fonction 1 : afficher les IP les plus fréquentes
top_ip() {
    local fichier="tests/access.log"

    if [[ ! -r "$fichier" ]]; then
        fichier="/var/log/apache2/access.log"
    fi

    if [[ ! -r "$fichier" ]]; then
        fichier="/var/log/nginx/access.log"
    fi

    if [[ ! -r "$fichier" ]]; then
        echo "Erreur : aucun journal d'acces web disponible."
        return 1
    fi

    echo ""
    echo "Top 10 des adresses IP :"

    awk 'NF > 0 {print $1}' "$fichier" |
        sort |
        uniq -c |
        sort -nr |
        head -10
}

# Fonction 2 : rechercher les erreurs HTTP 404

erreurs_404() {
    local fichier="tests/access.log"

    if [[ ! -r "$fichier" ]]; then
        fichier="/var/log/apache2/access.log"
    fi

    if [[ ! -r "$fichier" ]]; then
        fichier="/var/log/nginx/access.log"
    fi

    if [[ ! -r "$fichier" ]]; then
        echo "Erreur : aucun journal d'acces web disponible."
        return 1
    fi

    echo ""
    echo "Requetes ayant retourne une erreur 404 :"

    if ! awk '$8 == 404 {print}' "$fichier" | head -20; then
        echo "Erreur lors de la lecture du journal."
        return 1
    fi
}


# Fonction 3 : rechercher les echecs d'authentification


echecs_auth() {
    local fichier="/var/log/auth.log"
    local resultats

    if [[ ! -r "$fichier" ]]; then
        echo "Erreur : fichier de logs inaccessible : $fichier"
        return 1
    fi

    echo ""
    echo "Echecs d'authentification :"

    resultats=$(grep -iE "failed password|authentication failure|invalid user" "$fichier")

    if [[ -n "$resultats" ]]; then
        printf '%s\n' "$resultats" | head -20
    else
        echo "Aucun echec d'authentification detecte dans ce journal."
    fi
}


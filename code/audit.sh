
#!/bin/bash

# ==========================================
# SYSDASH - Module d'audit des permissions
# Responsable : Membre 3
# ==========================================

audit_permissions() {
    local choix

    while true; do
        echo ""
        echo "================================"
        echo "      AUDIT DES PERMISSIONS"
        echo "================================"
        echo "1. Analyser les comptes (/etc/passwd)"
        echo "2. Rechercher les permissions faibles"
        echo "3. Detecter les fichiers SUID/SGID"
        echo "4. Afficher le umask"
        echo "5. Retour au menu principal"
        echo "================================"

        read -r -p "Votre choix : " choix || return 1

        case "$choix" in
            1) analyser_passwd ;;
            2) permissions_faibles ;;
            3) detecter_suid_sgid ;;
            4) afficher_umask ;;
            5) return 0 ;;
            *) echo "Erreur : choix invalide." ;;
        esac

        read -r -p "Appuyez sur Entree pour continuer..." _
    done
}

# Fonction 1 : analyser /etc/passwd
analyser_passwd() {
    local fichier="/etc/passwd"

    if [[ ! -r "$fichier" ]]; then
        echo "Erreur : impossible de lire $fichier"
        return 1
    fi

    echo ""
    echo "Comptes utilisateurs :"
    awk -F: '{
        printf "Utilisateur : %-20s UID : %-6s GID : %-6s Repertoire : %s\n", $1, $3, $4, $6
    }' "$fichier"

    echo ""
    echo "Nombre total de comptes :"
    wc -l < "$fichier"
}

# Fonction 2 : rechercher les fichiers accessibles en ecriture par tous
permissions_faibles() {
    local dossier="/home"

    if [[ ! -d "$dossier" || ! -r "$dossier" ]]; then
        echo "Erreur : dossier inaccessible : $dossier"
        return 1
    fi

    echo ""
    echo "Fichiers accessibles en ecriture par tous :"

    find "$dossier" -type f -perm -0002 -print 2>/dev/null
}

# Fonction 3 : detecter les fichiers SUID et SGID
detecter_suid_sgid() {
    local dossiers=("/usr/bin" "/usr/sbin" "/bin" "/sbin")
    local dossier

    echo ""
    echo "Fichiers avec le bit SUID :"

    for dossier in "${dossiers[@]}"; do
        if [[ -d "$dossier" && -r "$dossier" ]]; then
            find "$dossier" -type f -perm -4000 -print 2>/dev/null
        fi
    done

    echo ""
    echo "Fichiers avec le bit SGID :"

    for dossier in "${dossiers[@]}"; do
        if [[ -d "$dossier" && -r "$dossier" ]]; then
            find "$dossier" -type f -perm -2000 -print 2>/dev/null
        fi
    done
}

# Fonction 4 : afficher le umask
afficher_umask() {
    echo ""
    echo "Valeur actuelle du umask :"
    umask

    echo ""
    echo "Le umask determine les permissions retirees"
    echo "aux nouveaux fichiers et dossiers."
}

#!/bin/bash
# Mise à jour du système Debian et installation de MariaDB

set -e  # arrête le script à la première erreur

# Vérifier qu'on est root
if [ "$EUID" -ne 0 ]; then
    echo "Lance ce script avec sudo ou en root."
    exit 1
fi

echo "Mise à jour pour une bonne installation de Mariadb"
apt update
apt upgrade -y
apt autoremove -y
echo "Installation de Mariadb"
apt install mariadb-server mariadb-client -y
echo "Configuration de l'utilisateur"

read -r -p "Nom de la base de données (Fromagerie) : " BASE
BASE=${BASE:-Fromagerie}
read -r -p "Nom de l'utilisateur pour la base de données : " USER_DB
read -r -p "IP dont l'utilisateur $USER_DB est autorisé à se connecter : " IP
read -r -s -p "Mot de passe pour $USER_DB : " PASS
echo

# Échappement des \ et ' du mot de passe pour le SQL
PASS_SQL=${PASS//\\/\\\\}
PASS_SQL=${PASS_SQL//\'/\\\'}

mariadb <<EOF
CREATE DATABASE IF NOT EXISTS \`$BASE\` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
CREATE USER IF NOT EXISTS '$USER_DB'@'$IP' IDENTIFIED BY '$PASS_SQL';
GRANT ALL PRIVILEGES ON \`$BASE\`.* TO '$USER_DB'@'$IP';
FLUSH PRIVILEGES;
EOF

# ---------- Création des tables ----------
echo "Création des tables dans $BASE"
mariadb --default-character-set=utf8mb4 "$BASE" <<'SQL'
CREATE TABLE IF NOT EXISTS Role (
   id INT AUTO_INCREMENT,
   libelle VARCHAR(50),
   permission VARCHAR(50),
   PRIMARY KEY (id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS TypeFromage (
   id DECIMAL(15,2),
   libelle VARCHAR(50),
   PRIMARY KEY (id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Permission (
   id INT,
   libelle VARCHAR(50),
   PRIMARY KEY (id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Statut (
   id INT AUTO_INCREMENT,
   Statut VARCHAR(50),
   PRIMARY KEY (id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Animal (
   id INT,
   libelle VARCHAR(50),
   PRIMARY KEY (id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Ville (
   id_ville INT,
   Nom VARCHAR(50),
   PRIMARY KEY (id_ville)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Utilisateur (
   id INT AUTO_INCREMENT,
   nom VARCHAR(50),
   mdp VARCHAR(255),
   id_1 INT NOT NULL,
   PRIMARY KEY (id),
   FOREIGN KEY (id_1) REFERENCES Role(id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Producteur (
   id INT,
   Nom VARCHAR(50),
   Telephone VARCHAR(50),
   Adresse VARCHAR(50),
   id_ville INT NOT NULL,
   PRIMARY KEY (id),
   FOREIGN KEY (id_ville) REFERENCES Ville(id_ville)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Entrepot (
   id INT,
   nom VARCHAR(50),
   nombre_zone VARCHAR(50),
   id_ville INT NOT NULL,
   PRIMARY KEY (id),
   FOREIGN KEY (id_ville) REFERENCES Ville(id_ville)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Zone (
   id INT,
   nom VARCHAR(50),
   id_1 INT NOT NULL,
   PRIMARY KEY (id),
   FOREIGN KEY (id_1) REFERENCES Entrepot(id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Log_utilisateur (
   id INT,
   Date_ DATETIME,
   id_1 INT NOT NULL,
   PRIMARY KEY (id),
   FOREIGN KEY (id_1) REFERENCES Utilisateur(id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Commande (
   id INT,
   prix_total DECIMAL(15,2),
   id_1 INT NOT NULL,
   id_2 INT NOT NULL,
   id_3 INT NOT NULL,
   id_4 INT NOT NULL,
   PRIMARY KEY (id),
   FOREIGN KEY (id_1) REFERENCES Utilisateur(id),
   FOREIGN KEY (id_2) REFERENCES Statut(id),
   FOREIGN KEY (id_3) REFERENCES Utilisateur(id),
   FOREIGN KEY (id_4) REFERENCES Utilisateur(id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Fromage (
   id INT,
   nom VARCHAR(50),
   Poids DECIMAL(15,2),
   prix_kg DECIMAL(15,2),
   id_1 DECIMAL(15,2) NOT NULL,
   id_2 INT NOT NULL,
   PRIMARY KEY (id),
   FOREIGN KEY (id_1) REFERENCES TypeFromage(id),
   FOREIGN KEY (id_2) REFERENCES Producteur(id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Emplacement (
   id INT,
   code VARCHAR(50),
   CapaciteMax DECIMAL(15,2),
   id_1 INT NOT NULL,
   PRIMARY KEY (id),
   FOREIGN KEY (id_1) REFERENCES Zone(id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Mouvement (
   id INT,
   date_ DATETIME,
   quantite INT,
   id_1 INT NOT NULL,
   id_2 INT NOT NULL,
   id_3 INT NOT NULL,
   id_4 INT NOT NULL,
   id_5 INT NOT NULL,
   PRIMARY KEY (id),
   FOREIGN KEY (id_1) REFERENCES Commande(id),
   FOREIGN KEY (id_2) REFERENCES Utilisateur(id),
   FOREIGN KEY (id_3) REFERENCES Fromage(id),
   FOREIGN KEY (id_4) REFERENCES Emplacement(id),
   FOREIGN KEY (id_5) REFERENCES Emplacement(id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Achat (
   id INT,
   id_1 INT,
   Quantite DECIMAL(15,2),
   PRIMARY KEY (id, id_1),
   FOREIGN KEY (id) REFERENCES Commande(id),
   FOREIGN KEY (id_1) REFERENCES Fromage(id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS permission_des_roles (
   id INT,
   id_1 INT,
   PRIMARY KEY (id, id_1),
   FOREIGN KEY (id) REFERENCES Role(id),
   FOREIGN KEY (id_1) REFERENCES Permission(id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Type_lait (
   id DECIMAL(15,2),
   id_1 INT,
   PRIMARY KEY (id, id_1),
   FOREIGN KEY (id) REFERENCES TypeFromage(id),
   FOREIGN KEY (id_1) REFERENCES Animal(id)
) ENGINE=InnoDB;


-- Agrandit mdp si la table existait déjà
ALTER TABLE Utilisateur MODIFY mdp VARCHAR(255);

-- Données initiales (IGNORE : pas de doublons si on relance le script)
INSERT IGNORE INTO Statut (id, Statut) VALUES
   (1, 'En cours de préparation'),
   (2, 'Préparé'),
   (3, 'En cours de livraison'),
   (4, 'livre');

INSERT IGNORE INTO Role (id, libelle) VALUES
   (1, 'Acheteur'),
   (2, 'Vendeur'),
   (3, 'Livreur'),
   (4, 'Admin');

INSERT IGNORE INTO Utilisateur (id, nom, mdp, id_1) VALUES
   (1, 'a', '$12$KkcUxb4PltHMkMOd7pjsNeK54IiAMvgDQuGt.DQ8rvQO1.YzK8fJy', 4);

-- ---------- Procédure AjouterUtilisateur ----------
DROP PROCEDURE IF EXISTS AjouterUtilisateur;

DELIMITER //

CREATE PROCEDURE AjouterUtilisateur(
    IN p_nom VARCHAR(100),
    IN p_mdp VARCHAR(255),
    IN p_role INT
)
BEGIN
    IF EXISTS (
        SELECT 1
        FROM Utilisateur
        WHERE nom = p_nom
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ce nom utilisateur existe déjà';
    ELSE
        INSERT INTO Utilisateur(nom, mdp, id_1)
        VALUES (p_nom, p_mdp, p_role);
    END IF;
END //

DELIMITER ;

-- ---------- Trigger verificationpoids ----------
DROP TRIGGER IF EXISTS verificationpoids;

DELIMITER $$

CREATE TRIGGER verificationpoids
BEFORE INSERT ON Achat
FOR EACH ROW
BEGIN
    DECLARE poids_dispo DECIMAL(15,2);

    SELECT Poids INTO poids_dispo
    FROM Fromage
    WHERE id = NEW.id_1;

    IF poids_dispo IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Fromage introuvable';
    END IF;

    IF poids_dispo < NEW.Quantite THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Quantité demandée supérieure au poids de fromage disponible';
    END IF;
END$$

DELIMITER ;

SQL

# ---------- Configuration de bind-address ----------
CONF="/etc/mysql/mariadb.conf.d/99-bind.cnf"
IP_DEFAUT=$(hostname -I | awk '{print $1}')

read -r -p "IP sur laquelle MariaDB doit écouter [$IP_DEFAUT] (0.0.0.0 = toutes) : " BIND_IP
BIND_IP=${BIND_IP:-$IP_DEFAUT}

# Vérification du format IPv4
if ! [[ "$BIND_IP" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
    echo "ERREUR : '$BIND_IP' n'est pas une adresse IPv4 valide."
    exit 1
fi

cat > "$CONF" <<EOF
[mysqld]
bind-address = $BIND_IP
EOF

systemctl restart mariadb
echo "Installation terminée."

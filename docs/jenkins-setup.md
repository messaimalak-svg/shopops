# Jenkins Server Setup – ShopOps

## 1. Création de l'instance EC2

Une instance Amazon EC2 a été créée pour héberger le serveur Jenkins.

| Paramètre | Valeur |
|---|---|
| Instance name | shopops-jenkins |
| Instance type | t3.small |
| Operating system | Amazon Linux 2023 |
| AWS Region | us-east-1 |
| IAM Role | LabRole |

## 2. Installation de Java

Jenkins utilise Java pour fonctionner.

Version installée : OpenJDK 21.

Vérification :

```bash
java -version
```

## 3. Installation de Jenkins

Jenkins a été installé sur le serveur EC2 et configuré comme service Linux.

Vérification :

```bash
sudo systemctl status jenkins
```

Le service Jenkins est actif.

L'interface web est accessible sur le port 8080.

## 4. Installation de Docker

Docker Engine a été installé et démarré.

Vérification :

```bash
docker --version
sudo systemctl status docker
```

L'utilisateur Jenkins a également été autorisé à utiliser Docker.

Test :

```bash
sudo -u jenkins docker ps
```

## 5. Installation des outils complémentaires

Les outils suivants ont été installés :

- Git : gestion du code source.
- Trivy : analyse de sécurité des images Docker.
- AWS CLI : interaction avec les services AWS.

Commandes de vérification :

```bash
git --version
trivy --version
aws --version
```

## 6. Configuration IAM

L'instance EC2 utilise le rôle IAM `LabRole` pour accéder aux services AWS.

Vérification :

```bash
aws sts get-caller-identity
```

Aucune clé AWS statique n'est nécessaire dans le dépôt GitHub.

## 7. Sécurité

- L'accès SSH est limité à l'adresse IP autorisée dans le groupe de sécurité.
- L'interface Jenkins utilise le port 8080.
- La clé privée SSH reste sur la machine du propriétaire.
- Les mots de passe et les identifiants ne sont pas publiés sur GitHub.

## 8. État du travail

Jenkins, Java, Docker, Git, Trivy et AWS CLI sont installés.

La configuration du pipeline CI/CD et son exécution restent à finaliser et à tester.
<img width="1917" height="1021" alt="image" src="https://github.com/user-attachments/assets/dfa5fcaf-ebd4-4cae-a9cd-1763e9dab512" />
<img width="1915" height="1056" alt="image" src="https://github.com/user-attachments/assets/41db0760-aed7-4ed5-b99b-109e63351857" />
<img width="1790" height="922" alt="image" src="https://github.com/user-attachments/assets/46b0a2a8-4574-457b-9000-37435fda0448" />


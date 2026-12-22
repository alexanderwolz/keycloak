# Keycloak - Customized Docker container

![GitHub release (latest by date)](https://img.shields.io/github/v/release/alexanderwolz/keycloak)
![GitHub](https://img.shields.io/badge/keycloak-26.8.4-orange)
![GitHub code size in bytes](https://img.shields.io/github/languages/code-size/alexanderwolz/keycloak)
![GitHub all releases](https://img.shields.io/github/downloads/alexanderwolz/keycloak/total?color=informational)

## 🧑‍💻 About

This repository provides a customized Docker container of Keycloak integrating metrics spi and docker groups role mapper. See also [Keycloak Registry Mapper](https://github.com/alexanderwolz/keycloak-registry-mapper) and [Keycloak Metrics SPI](https://github.com/aerogear/keycloak-metrics-spi) 


## 🛠️ Build
1. ```cd build```
2. ```docker build -t alexanderwolz/keycloak .``` (PostgreSQL, default)
3. ```docker build --build-arg DB_VENDOR=mariadb -t alexanderwolz/keycloak:mariadb .```

The database vendor is a Keycloak build-time option, so each image supports exactly one database.

## ⚙️ Execute local deployment
1. Create a self-signed keystore once: ```./certs/make_certs.sh```
2. PostgreSQL: ```docker compose -f docker-compose.postgres.yml down -v && docker compose -f docker-compose.postgres.yml up -d```
3. MariaDB: ```docker compose -f docker-compose.mariadb.yml down -v && docker compose -f docker-compose.mariadb.yml up -d```

## 🧪 Test
```./test.sh [postgres|mariadb|all]``` builds the image locally, starts the compose stack and runs smoke tests against the Keycloak API.

## 🐳 Dockerhub
1. ```docker pull alexanderwolz/keycloak:26.8.4-postgres```
2. ```docker pull alexanderwolz/keycloak:26.8.4-mariadb```

Add `-otel` for the OpenTelemetry variants, e.g. `26.8.4-postgres-otel`.



- - -

Made with ❤️ in Bavaria
<br>
© 2025, <a href="https://www.alexanderwolz.de"> Alexander Wolz

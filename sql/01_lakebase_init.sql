-- Execute UMA ÚNICA VEZ no editor SQL do Lakebase (projeto: ontos-db, branch: production)
-- Menu: Lakebase -> Projects -> Ontos Metadata DB -> branch production -> ⋮ -> Query

CREATE DATABASE app_ontos;
GRANT ALL ON DATABASE app_ontos TO PUBLIC;

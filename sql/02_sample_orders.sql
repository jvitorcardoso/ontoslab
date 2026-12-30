-- DDL de referência da tabela de exemplo usada nos testes do Ontos no Unity Catalog
CREATE OR REPLACE TABLE dev.ontos_app.orders AS
SELECT * FROM samples.tpch.orders LIMIT 100000;

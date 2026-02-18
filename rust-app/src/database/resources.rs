use serde::{Deserialize, Serialize};
use sqlx::{Error, FromRow, query, query_as, query_scalar};

use crate::{
    database::{
        Database, DatabaseConnection, participated::DatabaseParticipated,
        promo_code::DatabasePromoCode,
    },
    utils::time::get_time_i64,
};

pub async fn create_table(connection: &DatabaseConnection) {
    sqlx::raw_sql(
        "CREATE TABLE IF NOT EXISTS resources(id SERIAL PRIMARY KEY, resource TEXT NOT NULL, account TEXT NOT NULL, amount INT8 NOT NULL, description TEXT NOT NULL, date INT8 NOT NULL, tx_id: TEXT NOT NULL, expire: INT8)",
    )
    .execute(connection)
    .await
    .unwrap_or_else(|e| panic!("Could not create resources table: {e}"));

    sqlx::raw_sql(
        "CREATE OR REPLACE FUNCTION check_sum_resources_before_insert()
RETURNS TRIGGER AS $$
DECLARE
    current_sum INT8;
BEGIN
    SELECT COALESCE(SUM(amount), 0)
    INTO current_sum
    FROM credits
    WHERE account = NEW.account AND resource = NEW.resource AND (expire IS NULL OR expire < currentdate());

    IF current_sum + NEW.amount < 0 THEN
        RAISE EXCEPTION 'Insert would cause SUM(amount) of \"%\" for account \"%\" to be less than 0', NEW.resource, NEW.account;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql",
    )
    .execute(connection)
    .await
    .unwrap_or_else(|e| panic!("Could not create check_sum_resources_before_insert function: {e}"));

    sqlx::raw_sql(
        "CREATE OR REPLACE TRIGGER trg_check_sum_resources
BEFORE INSERT ON credits
FOR EACH ROW
EXECUTE FUNCTION check_sum_resources_before_insert()",
    )
    .execute(connection)
    .await
    .unwrap_or_else(|e| panic!("Could not create trg_check_sum_resources trigger: {e}"));
}

#[derive(Debug, FromRow, Serialize, Deserialize)]
pub struct DatabaseResources {
    pub resource: String,
    pub account: String,
    pub amount: i64,
    pub description: String,
    pub date: i64,
    pub tx_id: String,
    pub expire: Option<i64>
}

impl DatabaseResources {
    #[allow(dead_code)]
    pub async fn get_all(database: &Database) -> Result<Vec<Self>, Error> {
        query_as("SELECT resource, account, credits, description, date, tx_id, expire FROM resources")
            .fetch_all(&database.connection)
            .await
    }

    pub async fn get_all_by_account(
        database: &Database,
        account: &str,
    ) -> Result<Vec<Self>, Error> {
        query_as("SELECT resource, account, credits, description, date, tx_id, expire FROM resources WHERE account = $1")
            .bind(account)
            .fetch_all(&database.connection)
            .await
    }

    pub async fn get_all_by_account_by_resource(
        database: &Database,
        account: &str,
        resource: &str
    ) -> Result<Vec<Self>, Error> {
        query_as("SELECT resource, account, credits, description, date, tx_id, expire FROM resources WHERE account = $1 AND resource = $2")
            .bind(account)
            .bind(resource)
            .fetch_all(&database.connection)
            .await
    }

    pub async fn get_total_amount_by_account_by_resource(
        database: &Database,
        account: &str,
        resource: &str
    ) -> Result<Option<i64>, Error> {
        query_scalar("SELECT SUM(amount)::INT8 FROM resources WHERE account = $1 AND resource = $2 AND (expire IS NULL OR expire < currentdate())")
            .bind(account)
            .bind(resource)
            .fetch_one(&database.connection)
            .await
    }

    pub async fn insert(&self, database: &Database) -> Result<(), Error> {
        let Self {
            resource,
            account,
            amount,
            description,
            date,
            tx_id,
            expire
        } = self;

        query("INSERT INTO resources(resource, account, credits, description, date, tx_id, expire) VALUES ($1, $2, $3, $4, $5, $6, $7);")
            .bind(resource)
            .bind(account)
            .bind(credits)
            .bind(description)
            .bind(date)
            .bind(tx_id)
            .bind(expire)
            .execute(&database.connection)
            .await?;

        Ok(())
    }
}
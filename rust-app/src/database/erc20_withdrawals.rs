use serde::{Deserialize, Serialize};
use sqlx::{Error, FromRow, query, query_as};

use crate::database::{Database, DatabaseConnection};

pub async fn create_table(connection: &DatabaseConnection) {
    sqlx::raw_sql(
        "CREATE TABLE IF NOT EXISTS erc20_withdrawals(chain_id INT8 NOT NULL, token TEXT NOT NULL, account TEXT NOT NULL, amount INT8 NOT NULL, resources_id TEXT NOT NULL, PRIMARY KEY (tx_id))"
    )
    .execute(connection)
    .await
    .unwrap_or_else(|e| panic!("Could not create erc20_withdrawals table: {e}"));
}

#[derive(Debug, FromRow, Serialize, Deserialize)]
pub struct DatabaseErc20Withdrawals {
    pub chain_id: i64,
    pub token: String,
    pub account: String,
    pub amount: i64,
    pub tx_id: String,
}

impl DatabaseErc20Withdrawals {
    #[allow(dead_code)]
    pub async fn get_all(database: &Database) -> Result<Vec<Self>, Error> {
        query_as("SELECT chain_id, token, account, amount, tx_id FROM erc20_withdrawals")
            .fetch_all(&database.connection)
            .await
    }

    pub async fn get_all_by_account(
        database: &Database,
        account: &str,
    ) -> Result<Vec<Self>, Error> {
        query_as("SELECT chain_id, token, account, amount, tx_id FROM erc20_withdrawals WHERE account = $1")
            .bind(account)
            .fetch_all(&database.connection)
            .await
    }

    pub async fn get_all_by_account_by_token(
        database: &Database,
        account: &str,
        token: &str
    ) -> Result<Vec<Self>, Error> {
        query_as("SELECT chain_id, token, account, amount, tx_id FROM erc20_withdrawals WHERE account = $1 AND token = $2")
            .bind(account)
            .bind(token)
            .fetch_all(&database.connection)
            .await
    }

    pub async fn get_total_amount_by_account_by_token(
        database: &Database,
        account: &str,
        token: &str
    ) -> Result<Option<i64>, Error> {
        query_scalar("SELECT SUM(amount)::INT8 FROM erc20_withdrawals WHERE account = $1 AND token = $2")
            .bind(account)
            .bind(token)
            .fetch_one(&database.connection)
            .await
    }

    pub async fn insert(&self, database: &Database) -> Result<(), Error> {
        let Self {
            chain_id,
            token,
            account,
            amount,
            tx_id
        } = self;

        query("INSERT INTO erc20_withdrawals(chain_id, token, account, amount, tx_id) VALUES ($1, $2, $3, $4, $5);")
        .bind(chain_id)
        .bind(token)
        .bind(account)
        .bind(amount)
        .bind(tx_id)
        .execute(&database.connection)
        .await?;

        Ok(())
    }
}

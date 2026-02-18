use std::collections::HashMap;

use alloy::providers::{ProviderBuilder, WsConnect};
use tokio::{spawn, try_join};

use crate::{database::Database, utils::env::{config, wsrpc}};

pub mod erc20_deposits;

pub async fn start_event_listeners(database: Database) {
    let config = config();
    let mut providers = HashMap::new();
    for (chain_id, eth_config) in config.eth.iter() {
        let provider = ProviderBuilder::new()
            .connect_ws(WsConnect::new(eth_config.rpc).with_max_retries(u32::MAX))
            .await
            .unwrap_or_else(|e| panic!("Could not connect to WS rpc provider: {e}"));
        providers.insert(chain_id, provider);
    }

    if let Err(e) = try_join!(
        spawn(erc20_deposits::event_listeners(providers.clone(), database.clone())),
    ) {
        panic!("Event listener error: {e}");
    }
}
